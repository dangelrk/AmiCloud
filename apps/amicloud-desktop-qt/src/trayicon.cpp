// SPDX-License-Identifier: GPL-3.0-or-later
// Copyright (C) 2026 Ronny Krueger
#include "trayicon.h"
#include "platform.h"

#include <QCoreApplication>
#include <QPainter>
#include <QPainterPath>
#include <QPixmap>
#include <QPolygonF>

#include <cmath>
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

// the "A" or the state inside the cloud; an invalid ink cuts it out
static void drawState(QPainter &g, SyncController::State st, qreal s, const QColor &color)
{
    if (!color.isValid()) g.setCompositionMode(QPainter::CompositionMode_Clear);
    const QColor ink = color.isValid() ? color : QColor(Qt::black);
    QPen pen(ink, 1.6 * s, Qt::SolidLine, Qt::RoundCap, Qt::RoundJoin);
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
        g.setBrush(ink);
        g.drawRect(QRectF(9 * s, 8.5 * s, 1.8 * s, 6 * s));
        g.drawRect(QRectF(12.4 * s, 8.5 * s, 1.8 * s, 6 * s));
        break;
    case SyncController::AuthError:
    case SyncController::Error:
        g.setPen(Qt::NoPen);
        g.setBrush(ink);
        g.drawRoundedRect(QRectF(10.6 * s, 7.5 * s, 1.8 * s, 5 * s), 0.8 * s, 0.8 * s);
        g.drawEllipse(QRectF(10.6 * s, 13.2 * s, 1.8 * s, 1.8 * s));
        break;
    default:
        g.setPen(Qt::NoPen);
        g.setBrush(ink);
        g.drawPath(amigaAPath(s));
        break;
    }
}

static bool isOff(SyncController::State st)
{
    return st == SyncController::Offline || st == SyncController::NotConfigured;
}

static bool isError(SyncController::State st)
{
    return st == SyncController::AuthError || st == SyncController::Error;
}

// one colour, works as a mask too
static void drawMono(QPainter &g, SyncController::State st, qreal s, const QColor &c)
{
    if (isOff(st)) {
        g.setPen(QPen(c, 1.1 * s));
        g.setBrush(Qt::NoBrush);
        g.drawPath(cloudPath(s));
        g.setPen(Qt::NoPen);
        g.setBrush(c);
        g.drawPath(amigaAPath(s));
        return;
    }
    g.setPen(Qt::NoPen);
    g.setBrush(c);
    g.drawPath(cloudPath(s));
    drawState(g, st, s, QColor());
}

// filled cloud, the symbol in "ink"; optional rim around the cloud
static void drawFilled(QPainter &g, SyncController::State st, qreal s, const QColor &fill,
                       const QColor &ink, const QColor &rim)
{
    const QPainterPath cloud = cloudPath(s);
    if (rim.isValid()) {
        g.setPen(QPen(rim, 1.8 * s, Qt::SolidLine, Qt::RoundCap, Qt::RoundJoin));
        g.setBrush(rim);
        g.drawPath(cloud);
    }
    g.setPen(Qt::NoPen);
    g.setBrush(fill);
    g.drawPath(cloud);
    drawState(g, st, s, ink);
}

static const QColor kTeal(0x12, 0xa3, 0x96), kRed(0xe0, 0x35, 0x50), kGrey(0x80, 0x86, 0x90),
    kNavy(0x16, 0x21, 0x3e);

// the Amiga ball; the state is a badge in the corner
static void drawBoing(QPainter &g, SyncController::State st, qreal s)
{
    g.save();
    if (isOff(st)) g.setOpacity(0.55);
    g.translate(11 * s, 11 * s);
    g.rotate(16);
    const qreal r = 10 * s, pi = std::acos(-1.0);
    g.setPen(QPen(kNavy, 0.8 * s));
    g.setBrush(QColor(0xf6, 0xf6, 0xf6));
    g.drawEllipse(QPointF(0, 0), r, r);
    g.setPen(Qt::NoPen);
    g.setBrush(kRed);
    const int bands = 6, steps = 6;   // coarser than the original: 16 px wide
    for (int la = 0; la < bands; la++)
        for (int lo = (la % 2); lo < bands; lo += 2) {
            QPolygonF f;
            auto add = [&](qreal u, qreal v) {
                qreal lat = (u / bands - 0.5) * pi, lon = (v / bands - 0.5) * pi;
                f << QPointF(r * std::cos(lat) * std::sin(lon), r * std::sin(lat));
            };
            for (int k = 0; k <= steps; k++) add(la + qreal(k) / steps, lo);
            for (int k = steps; k >= 0; k--) add(la + qreal(k) / steps, lo + 1);
            g.drawPolygon(f);
        }
    g.restore();
    if (st == SyncController::Idle) return;

    const QPointF c(15.6 * s, 15.6 * s);
    g.setPen(QPen(Qt::white, 1.0 * s));
    g.setBrush(isError(st) ? kRed.darker(125) : st == SyncController::Syncing ? kTeal : kGrey);
    g.drawEllipse(c, 5.6 * s, 5.6 * s);
    g.setPen(QPen(Qt::white, 1.5 * s, Qt::SolidLine, Qt::RoundCap, Qt::RoundJoin));
    auto line = [&](qreal x1, qreal y1, qreal x2, qreal y2) {
        g.drawLine(c + QPointF(x1, y1) * s, c + QPointF(x2, y2) * s);
    };
    if (isError(st)) {
        line(0, -2.8, 0, 0.6);
        line(0, 2.8, 0, 2.9);
    } else if (st == SyncController::Syncing) {
        line(-1.7, 2.4, -1.7, -2.4);
        line(-3.1, -0.9, -1.7, -2.4);
        line(1.7, -2.4, 1.7, 2.4);
        line(3.1, 0.9, 1.7, 2.4);
    } else if (st == SyncController::Paused) {
        line(-1.4, -2.1, -1.4, 2.1);
        line(1.4, -2.1, 1.4, 2.1);
    } else {
        line(-2.4, 0, 2.4, 0);
    }
}

static QPixmap drawTray(SyncController::State st, TrayStyle style, int px, bool darkBar)
{
    const qreal s = px / 22.0;
    QPixmap pm(px, px);
    pm.fill(Qt::transparent);
    QPainter g(&pm);
    g.setRenderHint(QPainter::Antialiasing);
    if (style == TrayStyle::Boing) {
        drawBoing(g, st, s);
        return pm;
    }
    // the cloud spans 3..20 x 4..16 of the grid: enlarge it, so the "A"
    // stays readable at menu bar size
    g.translate(11 * s, 11 * s);
    g.scale(1.16, 1.16);
    g.translate(-11.5 * s, -10 * s);
    const bool grey = isOff(st) || st == SyncController::Paused;
    switch (style) {
    case TrayStyle::White: drawMono(g, st, s, Qt::white); break;
    case TrayStyle::Black: drawMono(g, st, s, Qt::black); break;
    case TrayStyle::Color:
        drawFilled(g, st, s, isError(st) ? kRed : grey ? kGrey : kTeal, Qt::white, QColor());
        break;
    case TrayStyle::Outlined:
        drawFilled(g, st, s, isOff(st) ? QColor(0xb8, 0xbd, 0xc6) : QColor(Qt::white), kNavy, kNavy);
        break;
    default: drawMono(g, st, s, darkBar ? Qt::white : Qt::black); break;
    }
    return pm;
}

QVector<TrayStyleInfo> trayStyles()
{
    auto tr = [](const char *t) { return QCoreApplication::translate("TrayIcon", t); };
    return {
        {TrayStyle::Auto, QStringLiteral("auto"), tr("Automatisch (passend zur Leiste)")},
        {TrayStyle::White, QStringLiteral("white"), tr("Weiß")},
        {TrayStyle::Black, QStringLiteral("black"), tr("Schwarz")},
        {TrayStyle::Color, QStringLiteral("color"), tr("Türkis")},
        {TrayStyle::Outlined, QStringLiteral("outlined"), tr("Weiß mit dunklem Rand")},
        {TrayStyle::Boing, QStringLiteral("boing"), tr("Boing-Ball")},
    };
}

TrayStyle trayStyleFromId(const QString &id)
{
    for (const TrayStyleInfo &i : trayStyles())
        if (i.id == id) return i.style;
    return TrayStyle::Auto;
}

QIcon makeTrayIcon(SyncController::State st, TrayStyle style)
{
    QIcon icon;
    const bool dark = platformTrayDark();
#ifdef Q_OS_MACOS
    for (int scale : {1, 2}) {
        QPixmap pm = drawTray(st, style, 22 * scale, dark);
        pm.setDevicePixelRatio(scale);
        icon.addPixmap(pm);
    }
    icon.setIsMask(style == TrayStyle::Auto);
#else
    // the sizes the bars ask for at 100 ... 300 %: drawn, not scaled
    for (int px : {16, 20, 22, 24, 32, 40, 44, 48, 64})
        icon.addPixmap(drawTray(st, style, px, dark));
#endif
    return icon;
}

QPixmap trayStylePreview(TrayStyle style, int height, qreal dpr)
{
    const int h = qRound(height * dpr), icon = qRound(h * 0.75), pad = (h - icon) / 2;
    QPixmap pm(2 * h, h);
    QPainter g(&pm);
    g.fillRect(0, 0, h, h, QColor(0xee, 0xee, 0xee));
    g.fillRect(h, 0, h, h, QColor(0x20, 0x20, 0x20));
    g.drawPixmap(pad, pad, drawTray(SyncController::Idle, style, icon, false));
    g.drawPixmap(h + pad, pad, drawTray(SyncController::Idle, style, icon, true));
    g.end();
    pm.setDevicePixelRatio(dpr);
    return pm;
}
