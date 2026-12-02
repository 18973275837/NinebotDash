// Copyright (c) 2026 Fancy (zyfzsi) <https://github.com/zyfzsi/NinebotDash>
// SPDX-License-Identifier: GPL-3.0-only
// Licensed under the GNU General Public License v3.0 with additional terms under Section 7 (see NOTICE).

import Foundation

// MARK: - Shared Nitro Boost Global Overlay & Reserved 3-State NOS Tank Widget
// Auto-synced to Android Kotlin via `Tools/sync_themes.py`.
//
// 1) `drawNitroWarpOverlay`: Drawn by BOTH `DashboardRenderer` and `AndroidDashboardRenderer`
//    across all themes when Nitro Mode is active (`s.nitro.isActive`). Renders pure frameless
//    3D radial purple speed-shuttle streaks + dual left/right screen-edge strobe bars, strictly
//    respecting `clipOutKeepouts()` and keeping a clear central sanctuary for speed readability.
// 2) `drawNitroGaugeWidget`: Reserved frameless 3-state NOS progress bar widget (disabled gray /
//    accumulating / active-or-full highlight) ready for future themes without modifying existing themes.

public final class NitroOverlayFXState {
    public var lastStamp: Double = -1.0
    public var activeMix: Double = 0.0
    public var ignitionFlash: Double = 0.0
    public var shuttlePhase: Double = 0.37
    public var strobePhase: Double = 0.18
    public var surgePhase: Double = 0.42
    public var smoothedIntensity: Double = 1.0
    public var wasActive: Bool = false

    public init() {}
}

public func updateNitroOverlayFX(fx: NitroOverlayFXState, s: TelemetrySnapshot) {
    let now = snapshotClockSec(s)
    let dt = (fx.lastStamp > 0.0 && now > fx.lastStamp) ? (now - fx.lastStamp) : -1.0
    let snap = (dt <= 0.0 || dt > 2.0)

    let targetActive = (s.nitro.isEnabled && s.nitro.isActive) ? 1.0 : 0.0
    let rawIntensity = s.nitro.isActive ? dClamp(s.nitro.intensity, 0.72, 1.0) : fx.smoothedIntensity

    if snap {
        fx.activeMix = targetActive
        fx.ignitionFlash = s.nitro.isActive ? 0.65 : 0.0
        fx.smoothedIntensity = s.nitro.isActive ? dClamp(s.nitro.intensity, 0.72, 1.0) : 1.0
        fx.shuttlePhase = 0.37
        fx.strobePhase = 0.18
        fx.surgePhase = 0.42
        fx.wasActive = s.nitro.isActive
        fx.lastStamp = now
        return
    }

    if s.nitro.isActive && !fx.wasActive {
        fx.ignitionFlash = 1.0
    }
    fx.wasActive = s.nitro.isActive

    let mixTau = targetActive > fx.activeMix ? 0.075 : 0.18
    let aMix = 1.0 - dExp(-dt / mixTau)
    fx.activeMix += (targetActive - fx.activeMix) * aMix
    if fx.activeMix < 0.004 && targetActive == 0.0 {
        fx.activeMix = 0.0
    }

    let aFlash = 1.0 - dExp(-dt / 0.20)
    fx.ignitionFlash += (0.0 - fx.ignitionFlash) * aFlash

    let aInt = 1.0 - dExp(-dt / 0.12)
    fx.smoothedIntensity += (rawIntensity - fx.smoothedIntensity) * aInt

    if fx.activeMix > 0.004 {
        let shuttleRate = 1.95 + 1.25 * fx.smoothedIntensity + 0.55 * fx.ignitionFlash
        fx.shuttlePhase = dRem(fx.shuttlePhase + shuttleRate * dt, 1.0)
        fx.strobePhase = dRem(fx.strobePhase + 7.5 * dt, 1.0)
        fx.surgePhase = dRem(fx.surgePhase + 2.6 * dt, 1.0)
    }

    fx.lastStamp = now
}

private func drawNitroEdgeStrobeStrip(
    canvas: DashCanvas,
    edgeX: Double,
    y0: Double,
    y1: Double,
    inwardSign: Double,
    bloomW: Double,
    coreW: Double,
    strobe: Double,
    surgePhase: Double,
    mix: Double,
    isLightTheme: Bool
) {
    let spanH = y1 - y0
    if spanH < 24.0 || mix <= 0.01 {
        return
    }

    let deepViolet = isLightTheme ? rgba(108.0, 28.0, 218.0) : rgba(132.0, 38.0, 255.0)
    let neonPurple = isLightTheme ? rgba(168.0, 24.0, 224.0) : rgba(206.0, 58.0, 255.0)
    let hotCore = isLightTheme ? rgba(198.0, 62.0, 255.0) : rgba(248.0, 224.0, 255.0)

    let bloomX = inwardSign > 0.0 ? edgeX : (edgeX - bloomW)
    let bloomRect = DashRect(x: bloomX, y: y0, width: bloomW, height: spanH)
    let innerEdgeX = edgeX + inwardSign * bloomW

    let bloomA0 = dClamp((isLightTheme ? 0.46 : 0.62) * strobe * mix, 0.0, 0.92)
    let bloomA1 = dClamp((isLightTheme ? 0.20 : 0.26) * strobe * mix, 0.0, 0.60)
    canvas.fillLinearGradient(
        rect: bloomRect,
        x1: edgeX, y1: bloomRect.midY,
        x2: innerEdgeX, y2: bloomRect.midY,
        colors: [
            withAlpha(neonPurple, bloomA0),
            withAlpha(deepViolet, bloomA1),
            withAlpha(deepViolet, 0.0)
        ],
        locations: [0.0, 0.38, 1.0]
    )

    // Tapered frameless neon core rail right on the screen boundary (no rectangular border)
    let coreX = inwardSign > 0.0 ? edgeX : (edgeX - coreW)
    let coreRect = DashRect(x: coreX, y: y0, width: coreW, height: spanH)
    let railAlpha = dClamp((0.52 + 0.48 * strobe) * mix, 0.0, 0.98)
    canvas.fillLinearGradient(
        rect: coreRect,
        x1: coreRect.midX, y1: y0,
        x2: coreRect.midX, y2: y1,
        colors: [
            withAlpha(neonPurple, 0.0),
            withAlpha(neonPurple, railAlpha * 0.86),
            withAlpha(hotCore, railAlpha),
            withAlpha(neonPurple, railAlpha * 0.86),
            withAlpha(neonPurple, 0.0)
        ],
        locations: [0.0, 0.10, 0.50, 0.90, 1.0]
    )

    // High-velocity vertical strobe bolts racing upward along the side light strip
    let lineX = edgeX + inwardSign * (coreW * 0.45)
    for b in 0..<3 {
        let u = dRem(surgePhase + toDouble(b) / 3.0, 1.0)
        let boltLen = dClamp(spanH * 0.24, 28.0, 110.0)
        let cy = y1 - u * (spanH + boltLen) + boltLen * 0.5
        let by0 = dMax(y0, cy - boltLen * 0.5)
        let by1 = dMin(y1, cy + boltLen * 0.5)
        if by1 - by0 > 6.0 {
            let env = dClamp(u / 0.14, 0.0, 1.0) * dClamp((1.0 - u) / 0.14, 0.0, 1.0)
            let ba = dClamp(env * (0.55 + 0.45 * strobe) * mix, 0.0, 1.0)
            canvas.drawLine(
                x1: lineX, y1: by0,
                x2: lineX, y2: by1,
                color: withAlpha(hotCore, ba),
                width: dMax(2.0, coreW * 0.68),
                cap: DashLineCap.round
            )
        }
    }
}

/// Global frameless purple line-shuttle + dual side strobe overlay drawn on top of any active theme.
/// Zero boxes, zero text, zero progress bar; strictly clipped to `clipOutKeepouts()`.
public func drawNitroWarpOverlay(
    canvas: DashCanvas,
    fx: NitroOverlayFXState,
    s: TelemetrySnapshot,
    isLightTheme: Bool
) {
    updateNitroOverlayFX(fx: fx, s: s)
    let mix = dClamp(fx.activeMix, 0.0, 1.0)
    if mix <= 0.008 {
        return
    }

    let sp = canvas.screen
    let safeLeft = sp.leftInset
    let safeRight = sp.width - sp.rightInset
    let safeTop = sp.topInset
    let safeBottom = sp.height - sp.bottomInset
    let safeW = safeRight - safeLeft
    let safeH = safeBottom - safeTop
    if safeW < 64.0 || safeH < 64.0 {
        return
    }

    let scalePx = dMin(sp.width / 848.0, sp.height / 480.0)
    let lineScale = dMax(0.85, scalePx)
    let intensity = fx.smoothedIntensity

    // Dual-harmonic ~7.5 Hz adrenaline strobe wave + initial ignition flash
    let w1 = 0.5 + 0.5 * dSin(fx.strobePhase * 2.0 * DASH_PI)
    let w2 = 0.5 + 0.5 * dSin(fx.strobePhase * 4.0 * DASH_PI + 0.75)
    let strobe = dClamp(0.40 + 0.60 * (w1 * 0.72 + w2 * 0.28) + 0.35 * fx.ignitionFlash, 0.0, 1.25)

    // Vanishing point aligned with the visible cockpit center (nudged clear of upper-right/left keepouts)
    var vpX = safeLeft + safeW * 0.50
    if let fk = sp.floatingKeepout {
        if fk.height > safeH * 0.32 {
            if fk.midX > sp.width * 0.5 {
                vpX = safeLeft + safeW * 0.44
            } else {
                vpX = safeLeft + safeW * 0.56
            }
        }
    }
    let vpY = safeTop + safeH * 0.48
    let clearR = dMin(safeW, safeH) * 0.23

    let navActive = isNavigationSessionActive(s.navigation)
    let navShieldRight = safeLeft + safeW * 0.32
    let navShieldLeft = safeRight - safeW * 0.32
    let navOnRight = (sp.floatingAnchor == KeepoutAnchor.topLeft)

    let violetGlow = isLightTheme ? rgba(116.0, 34.0, 222.0) : rgba(138.0, 43.0, 255.0)
    let magentaStreak = isLightTheme ? rgba(178.0, 28.0, 218.0) : rgba(217.0, 70.0, 239.0)
    let electricPurple = isLightTheme ? rgba(132.0, 42.0, 236.0) : rgba(172.0, 92.0, 255.0)
    let coreLavender = isLightTheme ? rgba(154.0, 32.0, 232.0) : rgba(246.0, 226.0, 255.0)

    canvas.save()
    canvas.clipOutKeepouts()

    // 1. Dual Left & Right Screen-Edge Strobe Light Strips (contoured cleanly around native keepouts)
    let bloomW = dClamp(56.0 * scalePx, 32.0, 76.0)
    let coreW = dClamp(6.5 * scalePx, 4.0, 9.0)

    // Left screen edge
    var drewLeftKeepoutContour = false
    if let fk = sp.floatingKeepout {
        if fk.minX <= safeLeft + 16.0 {
            drewLeftKeepoutContour = true
            if fk.minY - safeTop > 28.0 {
                drawNitroEdgeStrobeStrip(
                    canvas: canvas, edgeX: safeLeft, y0: safeTop, y1: fk.minY - 2.0,
                    inwardSign: 1.0, bloomW: bloomW, coreW: coreW,
                    strobe: strobe, surgePhase: fx.surgePhase, mix: mix, isLightTheme: isLightTheme
                )
            }
            if fk.maxY - fk.minY > 28.0 && fk.maxX < safeRight - 80.0 {
                drawNitroEdgeStrobeStrip(
                    canvas: canvas, edgeX: fk.maxX + 1.0, y0: dMax(safeTop, fk.minY), y1: dMin(safeBottom, fk.maxY),
                    inwardSign: 1.0, bloomW: bloomW * 0.82, coreW: coreW * 0.90,
                    strobe: strobe, surgePhase: fx.surgePhase, mix: mix, isLightTheme: isLightTheme
                )
            }
            if safeBottom - fk.maxY > 28.0 {
                drawNitroEdgeStrobeStrip(
                    canvas: canvas, edgeX: safeLeft, y0: fk.maxY + 2.0, y1: safeBottom,
                    inwardSign: 1.0, bloomW: bloomW, coreW: coreW,
                    strobe: strobe, surgePhase: fx.surgePhase, mix: mix, isLightTheme: isLightTheme
                )
            }
        }
    }
    if !drewLeftKeepoutContour {
        drawNitroEdgeStrobeStrip(
            canvas: canvas, edgeX: safeLeft, y0: safeTop, y1: safeBottom,
            inwardSign: 1.0, bloomW: bloomW, coreW: coreW,
            strobe: strobe, surgePhase: fx.surgePhase, mix: mix, isLightTheme: isLightTheme
        )
    }

    // Right screen edge
    var drewRightKeepoutContour = false
    if let fk = sp.floatingKeepout {
        if fk.maxX >= safeRight - 16.0 {
            drewRightKeepoutContour = true
            if fk.minY - safeTop > 28.0 {
                drawNitroEdgeStrobeStrip(
                    canvas: canvas, edgeX: safeRight, y0: safeTop, y1: fk.minY - 2.0,
                    inwardSign: -1.0, bloomW: bloomW, coreW: coreW,
                    strobe: strobe, surgePhase: dRem(fx.surgePhase + 0.5, 1.0), mix: mix, isLightTheme: isLightTheme
                )
            }
            if fk.maxY - fk.minY > 28.0 && fk.minX > safeLeft + 80.0 {
                drawNitroEdgeStrobeStrip(
                    canvas: canvas, edgeX: fk.minX - 1.0, y0: dMax(safeTop, fk.minY), y1: dMin(safeBottom, fk.maxY),
                    inwardSign: -1.0, bloomW: bloomW * 0.82, coreW: coreW * 0.90,
                    strobe: strobe, surgePhase: dRem(fx.surgePhase + 0.5, 1.0), mix: mix, isLightTheme: isLightTheme
                )
            }
            if safeBottom - fk.maxY > 28.0 {
                drawNitroEdgeStrobeStrip(
                    canvas: canvas, edgeX: safeRight, y0: fk.maxY + 2.0, y1: safeBottom,
                    inwardSign: -1.0, bloomW: bloomW, coreW: coreW,
                    strobe: strobe, surgePhase: dRem(fx.surgePhase + 0.5, 1.0), mix: mix, isLightTheme: isLightTheme
                )
            }
        }
    }
    if !drewRightKeepoutContour {
        drawNitroEdgeStrobeStrip(
            canvas: canvas, edgeX: safeRight, y0: safeTop, y1: safeBottom,
            inwardSign: -1.0, bloomW: bloomW, coreW: coreW,
            strobe: strobe, surgePhase: dRem(fx.surgePhase + 0.5, 1.0), mix: mix, isLightTheme: isLightTheme
        )
    }

    // 2. 68 Coherent 3D Radial Purple Shuttle Streaks (frameless speed lines)
    let streakCount = 68
    for i in 0..<streakCount {
        let baseAngle = (toDouble(i) + (hashUnit(i, 19) - 0.5) * 0.72) / toDouble(streakCount) * 2.0 * DASH_PI
        let laneSpeed = 0.66 + 0.68 * hashUnit(i, 31)
        let u = dRem(hashUnit(i, 47) + fx.shuttlePhase * laneSpeed, 1.0)

        let dx = dCos(baseAngle) * 1.44
        let dy = dSin(baseAngle) * 0.94
        let r0 = clearR * dExp(u * 1.96)
        let len = (18.0 + 148.0 * u * u) * scalePx * (0.72 + 0.42 * intensity) * (0.45 + 0.55 * mix)

        let x1 = vpX + dx * r0
        let y1 = vpY + dy * r0
        let x2 = vpX + dx * (r0 + len)
        let y2 = vpY + dy * (r0 + len)

        var navFade = 1.0
        if navActive {
            if navOnRight && x1 > navShieldLeft && y1 < safeTop + safeH * 0.62 {
                navFade = 0.35
            } else if !navOnRight && x1 < navShieldRight && y1 < safeTop + safeH * 0.62 {
                navFade = 0.35
            }
        }

        let fadeIn = dClamp(u / 0.16, 0.0, 1.0)
        let fadeOut = dClamp((1.0 - u) / 0.10, 0.0, 1.0)
        let baseAlpha = fadeIn * fadeOut * (0.34 + 0.64 * u) * mix * navFade

        if baseAlpha > 0.02 {
            let tier = i % 3
            if tier == 0 {
                // Hero laser streak: outer neon purple halo + blazing lavender-white core
                let glowW = dMax(2.4, (2.6 + 2.4 * u) * lineScale)
                let innerW = dMax(1.5, (1.4 + 1.1 * u) * lineScale)
                canvas.drawLine(
                    x1: x1, y1: y1, x2: x2, y2: y2,
                    color: withAlpha(magentaStreak, dMin(0.72, baseAlpha * 0.62)),
                    width: glowW,
                    cap: DashLineCap.round
                )
                canvas.drawLine(
                    x1: x1, y1: y1, x2: x2, y2: y2,
                    color: withAlpha(coreLavender, dMin(0.98, baseAlpha * (0.85 + 0.15 * strobe))),
                    width: innerW,
                    cap: DashLineCap.round
                )
            } else if tier == 1 {
                let w = dMax(1.5, (1.5 + 1.6 * u) * lineScale)
                canvas.drawLine(
                    x1: x1, y1: y1, x2: x2, y2: y2,
                    color: withAlpha(magentaStreak, dMin(0.92, baseAlpha * 0.88)),
                    width: w,
                    cap: DashLineCap.round
                )
            } else {
                let col = (i % 2 == 0) ? electricPurple : violetGlow
                let w = dMax(1.5, (1.4 + 1.3 * u) * lineScale)
                canvas.drawLine(
                    x1: x1, y1: y1, x2: x2, y2: y2,
                    color: withAlpha(col, dMin(0.88, baseAlpha * 0.80)),
                    width: w,
                    cap: DashLineCap.round
                )
            }
        }
    }

    canvas.restore()
}

// MARK: - Reserved Frameless 3-State NOS Tank Widget (For Future Theme Opt-In)

/// Returns true when the snapshot exposes a valid NOS tank state for optional theme display.
public func hasNitroTankWidget(s: TelemetrySnapshot) -> Bool {
    return s.nitro.isEnabled && s.nitro.hasTank
}

/// Reserved frameless 3-state NOS progress bar widget implementing the official Ninebot dashboard states:
/// - `s.nitro.isOpen == false` -> Disabled / cooling slate-gray cells
/// - `s.nitro.isOpen && (s.nitro.isActive || s.nitro.levelPercent >= 99.5)` -> Highlighted neon purple-magenta cells
/// - Otherwise -> Standard violet-cyan accumulation cells
/// Strictly frameless per Spec v3.2 (zero card border or pill outline). Not mounted in existing themes yet.
public func drawNitroGaugeWidget(
    canvas: DashCanvas,
    rect: DashRect,
    m: DashScaleMetrics,
    pal: DashThemePalette,
    s: TelemetrySnapshot,
    showLabel: Bool
) {
    if !hasNitroTankWidget(s: s) || rect.width < 48.0 || rect.height < 8.0 {
        return
    }

    let frac = dClamp(s.nitro.levelPercent / 100.0, 0.0, 1.0)
    let isOpen = s.nitro.isOpen
    let isHighlight = isOpen && (s.nitro.isActive || s.nitro.levelPercent >= 99.5)

    let labelReserve = showLabel ? mWx(m, 42.0) : 0.0
    let pctReserve = showLabel ? mWx(m, 40.0) : 0.0
    let barX = rect.minX + labelReserve
    let barW = dMax(24.0, rect.width - labelReserve - pctReserve)
    let barH = dClamp(rect.height * 0.56, mHy(m, 6.0), mHy(m, 14.0))
    let barY = rect.midY - barH * 0.5

    let activeViolet = pal.isDark ? rgba(168.0, 85.0, 255.0) : rgba(124.0, 58.0, 237.0)
    let activeMagenta = pal.isDark ? rgba(232.0, 68.0, 248.0) : rgba(192.0, 38.0, 211.0)
    let accumStart = pal.isDark ? rgba(96.0, 118.0, 255.0) : rgba(79.0, 70.0, 229.0)
    let disabledGray = withAlpha(pal.textMuted, pal.isDark ? 0.36 : 0.45)
    let emptyTrack = pal.isDark ? rgba(255.0, 255.0, 255.0, 0.10) : rgba(15.0, 23.0, 42.0, 0.10)

    if showLabel {
        let tagCol = !isOpen ? pal.textMuted : (isHighlight ? activeMagenta : activeViolet)
        canvas.drawText(
            text: "NOS",
            x: rect.minX,
            y: rect.midY,
            size: mSp(m, 11.5),
            weight: DashFontWeight.heavy,
            color: tagCol,
            align: DashTextAlign.left
        )
        let pctStr = "\(iClamp(roundInt(s.nitro.levelPercent), 0, 100))%"
        canvas.drawText(
            text: pctStr,
            x: rect.maxX,
            y: rect.midY,
            size: mSp(m, 12.0),
            weight: DashFontWeight.heavy,
            color: !isOpen ? pal.textMuted : pal.textPrimary,
            align: DashTextAlign.right,
            monoDigits: true
        )
    }

    let cells = 12
    let gap = mWx(m, 2.5)
    let cellW = dMax(2.0, (barW - gap * toDouble(cells - 1)) / toDouble(cells))
    let exactCells = frac * toDouble(cells)

    for i in 0..<cells {
        let cx = barX + toDouble(i) * (cellW + gap)
        let cRect = DashRect(x: cx, y: barY, width: cellW, height: barH)
        let p = DashPath()
        p.addRoundedRect(cRect, mPx(m, 1.8))

        let fill = dClamp(exactCells - toDouble(i), 0.0, 1.0)
        if fill > 0.02 {
            let t = toDouble(i + 1) / toDouble(cells)
            let col: DashColor
            if !isOpen {
                col = disabledGray
            } else if isHighlight {
                col = mixColor(activeViolet, activeMagenta, t)
            } else {
                col = mixColor(accumStart, activeViolet, t)
            }
            canvas.fillPath(path: p, color: withAlpha(col, 0.35 + 0.65 * fill))
        } else {
            canvas.fillPath(path: p, color: emptyTrack)
        }
    }

    if isHighlight && frac > 0.04 {
        let headX = barX + frac * barW
        canvas.drawRadialGlow(
            cx: headX,
            cy: rect.midY,
            radius: dMax(8.0, barH * 1.5),
            innerColor: withAlpha(activeMagenta, 0.65),
            outerColor: withAlpha(activeMagenta, 0.0)
        )
    }
}
