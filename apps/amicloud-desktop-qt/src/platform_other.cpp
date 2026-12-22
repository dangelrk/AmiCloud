// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Ronny Krueger
#include "platform.h"

#include <QGuiApplication>
#include <QObject>
#include <QPalette>
#include <QStyleHints>

#ifdef Q_OS_WIN
#include <QWinEventNotifier>
#include <windows.h>
#endif

void platformActivate()
{
}

// Windows (Run key) and Linux (~/.config/autostart) follow in phase 7/8
bool platformAutostartSupported() { return false; }
bool platformAutostartEnabled() { return false; }

bool platformSetAutostart(bool, QString *error)
{
    if (error) *error = QStringLiteral("Auf diesem System noch nicht möglich.");
    return false;
}

#ifdef Q_OS_WIN

static const wchar_t kThemeKey[] =
    L"Software\\Microsoft\\Windows\\CurrentVersion\\Themes\\Personalize";

// The taskbar has a setting of its own ("Windows mode"), Qt's colorScheme()
// only knows the one for apps.
bool platformTrayDark()
{
    DWORD light = 0, size = sizeof(light);
    if (RegGetValueW(HKEY_CURRENT_USER, kThemeKey, L"SystemUsesLightTheme", RRF_RT_REG_DWORD,
                     nullptr, &light, &size) != ERROR_SUCCESS)
        return true;   // Windows 10 before 1903: always dark
    return light == 0;
}

void platformWatchTray(QObject *ctx, std::function<void()> changed)
{
    HKEY key;
    if (RegOpenKeyExW(HKEY_CURRENT_USER, kThemeKey, 0, KEY_NOTIFY, &key) != ERROR_SUCCESS) return;
    HANDLE ev = CreateEventW(nullptr, FALSE, FALSE, nullptr);
    if (!ev) { RegCloseKey(key); return; }
    auto arm = [key, ev] {
        RegNotifyChangeKeyValue(key, FALSE, REG_NOTIFY_CHANGE_LAST_SET, ev, TRUE);
    };
    auto *n = new QWinEventNotifier(ev, ctx);
    QObject::connect(n, &QWinEventNotifier::activated, ctx, [arm, changed] {
        arm();   // one shot; first, so no change in between is missed
        changed();
    });
    QObject::connect(n, &QObject::destroyed, [key, ev] { RegCloseKey(key); CloseHandle(ev); });
    arm();
}

#else

bool platformTrayDark()
{
    // GNOME's top bar is dark in the light theme too
    if (qgetenv("XDG_CURRENT_DESKTOP").toUpper().contains("GNOME")) return true;
#if QT_VERSION >= QT_VERSION_CHECK(6, 5, 0)
    Qt::ColorScheme cs = QGuiApplication::styleHints()->colorScheme();
    if (cs != Qt::ColorScheme::Unknown) return cs == Qt::ColorScheme::Dark;
#endif
    return QGuiApplication::palette().color(QPalette::Window).lightness() < 128;
}

void platformWatchTray(QObject *ctx, std::function<void()> changed)
{
#if QT_VERSION >= QT_VERSION_CHECK(6, 5, 0)
    QObject::connect(QGuiApplication::styleHints(), &QStyleHints::colorSchemeChanged, ctx,
                     [changed] { changed(); });
#else
    Q_UNUSED(ctx)
    Q_UNUSED(changed)
#endif
}

#endif
