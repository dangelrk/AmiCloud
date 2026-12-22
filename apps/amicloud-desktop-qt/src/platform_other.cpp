// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Ronny Krueger
#include "platform.h"

#include <QDir>
#include <QFile>
#include <QFileInfo>
#include <QGuiApplication>
#include <QObject>
#include <QPalette>
#include <QSaveFile>
#include <QStandardPaths>
#include <QStyleHints>

#include <string>
#include <utility>

#ifdef Q_OS_WIN
#include <QWinEventNotifier>
#include <windows.h>
#endif

void platformActivate()
{
}

#ifdef Q_OS_WIN

// The installer writes the same value (install/windows/AmiCloud.iss), into
// HKLM when it installs for all users.
static const wchar_t kRunKey[] = L"Software\\Microsoft\\Windows\\CurrentVersion\\Run";
// Task Manager and Settings switch entries off here and leave them in Run
static const wchar_t kApprovedKey[] =
    L"Software\\Microsoft\\Windows\\CurrentVersion\\Explorer\\StartupApproved\\Run";
static const wchar_t kRunValue[] = L"AmiCloud Desktop";

static bool runEnabled(HKEY root)
{
    wchar_t cmd[2048];
    DWORD size = sizeof(cmd);
    if (RegGetValueW(root, kRunKey, kRunValue, RRF_RT_REG_SZ, nullptr, cmd, &size) != ERROR_SUCCESS)
        return false;
    // left over from a copy that is gone: starts nothing
    QString exe = QString::fromWCharArray(cmd).trimmed();
    if (exe.startsWith(QLatin1Char('"'))) exe = exe.section(QLatin1Char('"'), 1, 1);
    if (!QFileInfo::exists(exe)) return false;
    BYTE state[64];
    size = sizeof(state);
    if (RegGetValueW(root, kApprovedKey, kRunValue, RRF_RT_REG_BINARY, nullptr, state, &size) !=
            ERROR_SUCCESS || size == 0)
        return true;
    return (state[0] & 1) == 0;   // odd: switched off
}

bool platformAutostartEnabled()
{
    return runEnabled(HKEY_CURRENT_USER) || runEnabled(HKEY_LOCAL_MACHINE);
}

bool platformSetAutostart(bool on, QString *error)
{
    if (!on && runEnabled(HKEY_LOCAL_MACHINE)) {
        if (error)
            *error = QStringLiteral("Der Start ist für alle Benutzer eingerichtet. Abschalten "
                                    "lässt er sich im Setup oder in den Windows-Einstellungen "
                                    "unter „Apps → Autostart“.");
        return false;
    }
    LSTATUS rc;
    if (on) {
        std::wstring cmd = QStringLiteral("\"%1\" --autostart")
            .arg(QDir::toNativeSeparators(QCoreApplication::applicationFilePath())).toStdWString();
        rc = RegSetKeyValueW(HKEY_CURRENT_USER, kRunKey, kRunValue, REG_SZ, cmd.c_str(),
                             DWORD((cmd.size() + 1) * sizeof(wchar_t)));
    } else {
        rc = RegDeleteKeyValueW(HKEY_CURRENT_USER, kRunKey, kRunValue);
        if (rc == ERROR_FILE_NOT_FOUND) rc = ERROR_SUCCESS;
    }
    if (rc != ERROR_SUCCESS) {
        if (error) *error = qt_error_string(int(rc));
        return false;
    }
    // otherwise a switch-off in Task Manager would outlive the new choice
    RegDeleteKeyValueW(HKEY_CURRENT_USER, kApprovedKey, kRunValue);
    return true;
}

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

static QString autostartFile()
{
    return QStandardPaths::writableLocation(QStandardPaths::GenericConfigLocation) +
           QStringLiteral("/autostart/amicloud-desktop.desktop");
}

bool platformAutostartEnabled()
{
    QFile f(autostartFile());
    if (!f.open(QIODevice::ReadOnly)) return false;
    // desktop settings programs switch entries off with these
    for (const QByteArray &raw : f.readAll().split('\n')) {
        QByteArray l = raw.simplified().replace(" ", "").toLower();
        if (l == "hidden=true" || l == "x-gnome-autostart-enabled=false") return false;
    }
    return true;
}

bool platformSetAutostart(bool on, QString *error)
{
    const QString path = autostartFile();
    if (!on) {
        QFile f(path);
        if (!f.exists() || f.remove()) return true;
        if (error) *error = f.errorString();
        return false;
    }
    // an AppImage runs from a mount point that is gone after the next start
    QString exe = qEnvironmentVariable("APPIMAGE");
    if (exe.isEmpty()) exe = QCoreApplication::applicationFilePath();
    // Desktop Entry spec: quoted argument, then the escapes of a string value
    QString arg;
    for (QChar c : std::as_const(exe)) {
        if (QStringLiteral("\"`$\\").contains(c)) arg += QLatin1Char('\\');
        if (c == QLatin1Char('%')) arg += c;
        arg += c;
    }
    arg.replace(QLatin1Char('\\'), QStringLiteral("\\\\"));
    QDir().mkpath(QFileInfo(path).path());
    QSaveFile f(path);
    if (f.open(QIODevice::WriteOnly)) {
        f.write("[Desktop Entry]\nType=Application\nName=AmiCloud Desktop\n"
                "Icon=amicloud-desktop\nTerminal=false\nExec=\"" + arg.toUtf8() +
                "\" --autostart\n");
        if (f.commit()) return true;
    }
    if (error) *error = f.errorString();
    return false;
}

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
