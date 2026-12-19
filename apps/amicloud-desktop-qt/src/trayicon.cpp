// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Ronny Krueger
#include "trayicon.h"

#include <QPainter>
#include <QPainterPath>
#include <QPixmap>
#include <QPolygonF>

#include <initializer_list>

static QPainterPath cloudPath(qreal s)
{
    // in a 22x22 grid, scaled by s
    QPainterPath p;
    p.setFillRule(Qt::WindingFill);
    p.addEllipse(QRectF(3 * s, 8 * s, 8 * s, 8 * s));
    p.addEllipse(QRectF(7 * s, 4 * s, 10 * s, 10 * s));
    p.addEllipse(QRectF(12.5 * s, 8.5 * s, 7.5 * s, 7.5 * s));
    p.addRoundedRect(QRectF(6 * s, 11 * s, 11 * s, 5 * s), 1 * s, 1 * s);
    return p.simplified();
}

// the slanted serif "A" of the Amiga lettering: hairline on the left, heavy
// stem on the right; same grid as the cloud
static QPainterPath amigaAPath(qreal s)
{
    auto poly = [s](std::initializer_list<QPointF> pts) {
        QPolygonF f;
        for (const QPointF &pt : pts)
            f << pt * s;
        QPainterPath one;
        one.addPolygon(f);
        one.closeSubpath();
        return one;
    };
    QPainterPath p = poly({{11.9, 5.6}, {13.9, 5.2}, {15.9, 14.0}, {13.3, 14.0}});   // stem
    p = p.united(poly({{11.9, 5.6}, {12.9, 6.6}, {8.5, 14.0}, {7.2, 14.0}}));         // hairline
    p = p.united(poly({{9.4, 10.5}, {13.6, 10.5}, {13.8, 11.6}, {8.8, 11.6}}));       // bar
    p = p.united(poly({{6.2, 13.6}, {9.6, 13.6}, {9.4, 14.6}, {6.0, 14.6}}));         // serifs
    p = p.united(poly({{12.4, 13.6}, {17.0, 13.6}, {16.8, 14.6}, {12.2, 14.6}}));
    return p;
}

static void drawState(QPainter &g, SyncController::State st, qreal s)
{
    g.setCompositionMode(QPainter::CompositionMode_Clear);
    QPen pen(Qt::black, 1.6 * s, Qt::SolidLine, Qt::RoundCap, Qt::RoundJoin);
    switch (st) {
    case SyncController::Syncing: {
        // up arrow left, down arrow right
        g.setPen(pen);
        g.setBrush(Qt::NoBrush);
        g.drawLine(QPointF(9 * s, 14.5 * s), QPointF(9 * s, 8.5 * s));
        g.drawLine(QPointF(7 * s, 10.5 * s), QPointF(9 * s, 8.5 * s));
        g.drawLine(QPointF(11 * s, 10.5 * s), QPointF(9 * s, 8.5 * s));
        g.drawLine(QPointF(14 * s, 8.5 * s), QPointF(14 * s, 14.5 * s));
        g.drawLine(QPointF(12 * s, 12.5 * s), QPointF(14 * s, 14.5 * s));
        g.drawLine(QPointF(16 * s, 12.5 * s), QPointF(14 * s, 14.5 * s));
        break;
    }
    case SyncController::Paused:
        g.setPen(Qt::NoPen);
        g.setBrush(Qt::black);
        g.drawRect(QRectF(9 * s, 8.5 * s, 1.8 * s, 6 * s));
        g.drawRect(QRectF(12.4 * s, 8.5 * s, 1.8 * s, 6 * s));
        break;
    case SyncController::AuthError:
    case SyncController::Error:
        g.setPen(Qt::NoPen);
        g.setBrush(Qt::black);
        g.drawRoundedRect(QRectF(10.6 * s, 7.5 * s, 1.8 * s, 5 * s), 0.8 * s, 0.8 * s);
        g.drawEllipse(QRectF(10.6 * s, 13.2 * s, 1.8 * s, 1.8 * s));
        break;
    default:
        g.setPen(Qt::NoPen);
        g.setBrush(Qt::black);
        g.drawPath(amigaAPath(s));
        break;
    }
}

QIcon makeTrayIcon(SyncController::State st)
{
    QIcon icon;
    for (int scale : {1, 2}) {
        const qreal s = scale;
        QPixmap pm(int(22 * s), int(22 * s));
        pm.fill(Qt::transparent);
        QPainter g(&pm);
        g.setRenderHint(QPainter::Antialiasing);
        // the cloud spans 3..20 x 4..16 of the grid: enlarge it, so the "A"
        // stays readable at menu bar size
        g.translate(11 * s, 11 * s);
        g.scale(1.16, 1.16);
        g.translate(-11.5 * s, -10 * s);
        QPainterPath cloud = cloudPath(s);
        bool outline = st == SyncController::Offline || st == SyncController::NotConfigured;
        if (outline) {
            g.setPen(QPen(Qt::black, 1.1 * s));
            g.setBrush(Qt::NoBrush);
            g.drawPath(cloud);
            g.setPen(Qt::NoPen);
            g.setBrush(Qt::black);
            g.drawPath(amigaAPath(s));
        } else {
            g.setPen(Qt::NoPen);
            g.setBrush(Qt::black);
            g.drawPath(cloud);
            drawState(g, st, s);
        }
        g.end();
        pm.setDevicePixelRatio(s);
        icon.addPixmap(pm);
    }
    icon.setIsMask(true);
    return icon;
}
