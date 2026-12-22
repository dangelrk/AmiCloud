// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Ronny Krueger
//
// AmiCloud Desktop — background folder sync with the AmiCloud server
// (docs/design/desktop-sync-plan.md, section 6). Phase 5: setup wizard,
// selection tree, sync on demand and by interval, status menu, activity,
// pause. Phase 6: FSEvents, autostart and the .dmg.
//
// --autostart: started by the system at login (platform.h). Then a second
// start stays silent, and the notification area may still be missing.
#include "appsettings.h"
#include "corebridge.h"
#include "coreworker.h"
#include "platform.h"
#include "synccontroller.h"
#include "trayapp.h"

#include <QApplication>
#include <QIcon>
#include <QLockFile>
#include <QMessageBox>
#include <QSystemTrayIcon>
#include <QThread>

#ifdef Q_OS_LINUX
#include <unistd.h>
#endif

extern "C" {
#include "amicloud.h"
}

// At login the panel may come up after us: wait up to a minute.
static void waitForTray(char **argv)
{
#ifdef Q_OS_LINUX
    // Qt asks for the D-Bus tray only once per process: start over
    int tries = qEnvironmentVariableIntValue("AMICLOUD_TRAY_TRIES");
    if (!QSystemTrayIcon::isSystemTrayAvailable() && tries < 30) {
        qputenv("AMICLOUD_TRAY_TRIES", QByteArray::number(tries + 1));
        QThread::sleep(2);
        execv("/proc/self/exe", argv);
    }
    qunsetenv("AMICLOUD_TRAY_TRIES");
#else
    Q_UNUSED(argv)
    for (int i = 0; i < 120 && !QSystemTrayIcon::isSystemTrayAvailable(); i++)
        QThread::msleep(500);
#endif
}

int main(int argc, char **argv)
{
    QApplication app(argc, argv);
    QApplication::setOrganizationName(QStringLiteral("AmiCloud"));
    QApplication::setApplicationName(QStringLiteral("AmiCloud Desktop"));
    QApplication::setApplicationVersion(QStringLiteral(AC_VERSION));
    // macOS takes it from the bundle; setting it here would replace that one
#ifndef Q_OS_MACOS
    QIcon icon;
    for (int s : {16, 24, 32, 48, 64, 128, 256})
        icon.addFile(QStringLiteral(":/icons/%1.png").arg(s), QSize(s, s));
    QApplication::setWindowIcon(icon);
    QGuiApplication::setDesktopFileName(QStringLiteral("amicloud-desktop"));   // Linux: amicloud-desktop.desktop
#endif
    QApplication::setQuitOnLastWindowClosed(false);   // lives in the menu bar

    const bool autostart = QApplication::arguments().contains(QStringLiteral("--autostart"));
    if (autostart) waitForTray(argv);

    // one instance per user: two would sync the same folder at once
    QLockFile lock(AppSettings::configDir() + QStringLiteral("/amicloud-desktop.lock"));
    lock.setStaleLockTime(0);
    if (!lock.tryLock(100)) {
        if (autostart) return 0;
        platformActivate();
        QMessageBox::information(nullptr, QStringLiteral("AmiCloud Desktop"),
                                 QObject::tr("AmiCloud Desktop läuft bereits (Symbol in der Menüleiste)."));
        return 0;
    }

    if (!QSystemTrayIcon::isSystemTrayAvailable()) {
        QMessageBox::critical(nullptr, QStringLiteral("AmiCloud Desktop"),
                              QObject::tr("Keine Menüleiste bzw. kein Infobereich verfügbar."));
        return 1;
    }

    qRegisterMetaType<Account>();
    qRegisterMetaType<SyncRequest>();
    qRegisterMetaType<SyncResult>();
    qRegisterMetaType<AccountInfo>();

    CoreBridge::install();
    SyncController ctl;
    TrayApp tray(&ctl);
    CoreBridge::instance()->setConfirmTarget(&tray);
    ctl.start();
    tray.show();

    int rc = app.exec();
    CoreBridge::instance()->setConfirmTarget(nullptr);
    ctl.stop();
    return rc;
}
