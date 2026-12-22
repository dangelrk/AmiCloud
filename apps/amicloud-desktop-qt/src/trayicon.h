// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Ronny Krueger
//
// trayicon.h — the status icon, drawn in code: a cloud with the Amiga "A"
// in it, or the state instead (arrows while syncing, bars when paused, "!"
// on errors); outlined or grey when offline or not set up. The user picks
// one of several looks (settings, "Darstellung"). "Automatisch" is a
// template image (mask) on macOS, so the menu bar colours it; elsewhere
// nobody does that, so it is white or black after platformTrayDark().
#pragma once

#include "synccontroller.h"

#include <QIcon>
#include <QPixmap>
#include <QString>
#include <QVector>

enum class TrayStyle { Auto, White, Black, Color, Outlined, Boing };

struct TrayStyleInfo
{
    TrayStyle style;
    QString id;      // in the settings file
    QString label;
};

QVector<TrayStyleInfo> trayStyles();
TrayStyle trayStyleFromId(const QString &id);   // unknown or empty = Auto

QIcon makeTrayIcon(SyncController::State state, TrayStyle style);
// the icon on a light and on a dark bar, side by side (settings dialog)
QPixmap trayStylePreview(TrayStyle style, int height, qreal dpr);
