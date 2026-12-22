// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Ronny Krueger
//
// platform.h — the little bit that differs per system. macOS: a status
// menu app (LSUIElement) is not brought to the front by showing a
// window, it has to activate itself; start at login via SMAppService.
#pragma once

#include <QString>

#include <functional>

class QObject;

void platformActivate();

// start at login (macOS: SMAppService.mainApp; elsewhere not yet)
bool platformAutostartSupported();
bool platformAutostartEnabled();
// false with a message in *error
bool platformSetAutostart(bool on, QString *error);

// Is the bar with the status icons dark? (macOS colours the icon itself.)
bool platformTrayDark();
// calls "changed" when that may have changed, as long as ctx lives
void platformWatchTray(QObject *ctx, std::function<void()> changed);
