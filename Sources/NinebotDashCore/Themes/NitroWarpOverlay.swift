// Copyright (c) 2026 Fancy (zyfzsi) <https://github.com/zyfzsi/NinebotDash>
// SPDX-License-Identifier: GPL-3.0-only
// Licensed under the GNU General Public License v3.0 with additional terms under Section 7 (see NOTICE).

import Foundation

// MARK: - Full-Screen Pure Nitro Takeover HUD & Reserved 3-State NOS Tank Widget
// Auto-synced to Android Kotlin via `Tools/sync_themes.py`.
//
// 1) `drawNitroWarpOverlay`: When Nitro Mode activates (`s.nitro.isEnabled && s.nitro.isActive`),
//    forcibly switches to a pure full-bleed (`0..sp.width x 0..sp.height`, ignoring keepouts)
//    Nitro overdrive view:
//      - True leftmost (`x = 0`) & rightmost (`x = sp.width`) full-height (`y = 0..sp.height`) purple strobe bars
//      - Full-screen 3D radial purple speed-shuttle streaks (zero boxes / zero borders)
//      - Centered giant speed numeral + centered smaller power readout ONLY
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
    let isNowActive = s.nitro.isEnabled && s.nitro.isActive
    let targetActive = isNowActive ? 1.0 : 0.0
    let rawIntensity = isNowActive ? dClamp(s.nitro.intensity, 0.75, 1.0) : fx.smoothedIntensity

    let dt = (fx.lastStamp > 0.0 && now > fx.lastStamp) ? (now - fx.lastStamp) : -1.0
    if dt <= 0.0 || dt > 2.0 {
        if fx.lastStamp < 0.0 || isNowActive != fx.wasActive || dt > 2.0 {
            fx.activeMix = targetActive
            fx.ignitionFlash = isNowActive ? 0.65 : 0.0
            fx.smoothedIntensity = isNowActive ? dClamp(s.nitro.intensity, 0.75, 1.0) : 1.0
            fx.wasActive = isNowActive
        }
        fx.lastStamp = now
        return
    }

    if isNowActive {
        if !fx.wasActive {
            fx.ignitionFlash = 1.0
        }
        // Immediate hard takeover on Nitro entry ("强行切到纯氮气的渲染")
        fx.activeMix = 1.0
    } else {
        let aMix = 1.0 - dExp(-dt / 0.14)
        fx.activeMix += (0.0 - fx.activeMix) * aMix
        if fx.activeMix < 0.006 {
            fx.activeMix = 0.0
        }
    }
    fx.wasActive = isNowActive

    let aFlash = 1.0 - dExp(-dt / 0.20)
    fx.ignitionFlash += (0.0 - fx.ignitionFlash) * aFlash

    let aInt = 1.0 - dExp(-dt / 0.12)
    fx.smoothedIntensity += (rawIntensity - fx.smoothedIntensity) * aInt

    if fx.activeMix > 0.004 {
        let shuttleRate = 2.05 + 1.35 * fx.smoothedIntensity + 0.60 * fx.ignitionFlash
        fx.shuttlePhase = dRem(fx.shuttlePhase + shuttleRate * dt, 1.0)
        fx.strobePhase = dRem(fx.strobePhase + 7.8 * dt, 1.0)
        fx.surgePhase = dRem(fx.surgePhase + 2.8 * dt, 1.0)
    }

    fx.lastStamp = now
}

private func drawNitroEdgeStrobeStrip(
    canvas: DashCanvas,
    edgeX: Double,
    height: Double,
    inwardSign: Double,
    bloomW: Double,
    auraW: Double,
    coreW: Double,
    strobe: Double,
    surgePhase: Double,
    mix: Double
) {
    if height < 24.0 || mix <= 0.01 {
        return
    }

    let deepViolet = rgba(124.0, 28.0, 248.0)
    let neonPurple = rgba(208.0, 54.0, 255.0)
    let hotMagenta = rgba(236.0, 72.0, 248.0)
    let hotCore = rgba(250.0, 228.0, 255.0)

    // 1. Wide inward purple plasma bloom spanning full 0..height
    let bloomX = inwardSign > 0.0 ? edgeX : (edgeX - bloomW)
    let bloomRect = DashRect(x: bloomX, y: 0.0, width: bloomW, height: height)
    let innerBloomX = edgeX + inwardSign * bloomW
    let bloomA0 = dClamp(0.66 * strobe * mix, 0.0, 0.94)
    let bloomA1 = dClamp(0.28 * strobe * mix, 0.0, 0.62)
    canvas.fillLinearGradient(
        rect: bloomRect,
        x1: edgeX, y1: height * 0.5,
        x2: innerBloomX, y2: height * 0.5,
        colors: [
            withAlpha(neonPurple, bloomA0),
            withAlpha(deepViolet, bloomA1),
            withAlpha(deepViolet, 0.0)
        ],
        locations: [0.0, 0.36, 1.0]
    )

    // 2. Tight high-energy magenta edge aura spanning full 0..height
    let auraX = inwardSign > 0.0 ? edgeX : (edgeX - auraW)
    let auraRect = DashRect(x: auraX, y: 0.0, width: auraW, height: height)
    let innerAuraX = edgeX + inwardSign * auraW
    let auraAlpha = dClamp(0.76 * strobe * mix, 0.0, 0.96)
    canvas.fillLinearGradient(
        rect: auraRect,
        x1: edgeX, y1: height * 0.5,
        x2: innerAuraX, y2: height * 0.5,
        colors: [
            withAlpha(hotMagenta, auraAlpha),
            withAlpha(hotMagenta, 0.0)
        ],
        locations: [0.0, 1.0]
    )

    // 3. Full-height blazing neon core strip right on leftmost/rightmost edge (0..height, top & bottom filled!)
    let coreX = inwardSign > 0.0 ? edgeX : (edgeX - coreW)
    let coreRect = DashRect(x: coreX, y: 0.0, width: coreW, height: height)
    let railAlpha = dClamp((0.58 + 0.42 * strobe) * mix, 0.0, 1.0)
    canvas.fillLinearGradient(
        rect: coreRect,
        x1: coreRect.midX, y1: 0.0,
        x2: coreRect.midX, y2: height,
        colors: [
            withAlpha(neonPurple, railAlpha * 0.88),
            withAlpha(hotCore, railAlpha),
            withAlpha(neonPurple, railAlpha * 0.88)
        ],
        locations: [0.0, 0.50, 1.0]
    )

    // 4. High-velocity vertical strobe bolts surging from bottom (height) to top (0)
    let lineX = edgeX + inwardSign * (coreW * 0.46)
    for b in 0..<4 {
        let u = dRem(surgePhase + toDouble(b) / 4.0, 1.0)
        let boltLen = dClamp(height * 0.26, 36.0, 140.0)
        let cy = height - u * (height + boltLen) + boltLen * 0.5
        let by0 = dMax(0.0, cy - boltLen * 0.5)
        let by1 = dMin(height, cy + boltLen * 0.5)
        if by1 - by0 > 6.0 {
            let env = dClamp(u / 0.12, 0.0, 1.0) * dClamp((1.0 - u) / 0.12, 0.0, 1.0)
            let ba = dClamp(env * (0.62 + 0.38 * strobe) * mix, 0.0, 1.0)
            canvas.drawLine(
                x1: lineX, y1: by0,
                x2: lineX, y2: by1,
                color: withAlpha(hotCore, ba),
                width: dMax(2.2, coreW * 0.72),
                cap: DashLineCap.round
            )
        }
    }
}

/// Full-bleed pure Nitro Boost takeover renderer (`0..sp.width x 0..sp.height`, ignoring all keepouts).
/// Renders leftmost/rightmost full-height strobe bars + 3D radial purple shuttle streaks + centered giant speed & smaller power ONLY.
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
    let W = sp.width
    let H = sp.height
    if W < 64.0 || H < 64.0 {
        return
    }

    let isNowActive = s.nitro.isEnabled && s.nitro.isActive
    let scalePx = dMin(W / 848.0, H / 480.0)
    let lineScale = dMax(0.85, scalePx)
    let intensity = fx.smoothedIntensity

    // Dual-harmonic ~7.8 Hz adrenaline strobe wave + initial ignition flash
    let w1 = 0.5 + 0.5 * dSin(fx.strobePhase * 2.0 * DASH_PI)
    let w2 = 0.5 + 0.5 * dSin(fx.strobePhase * 4.0 * DASH_PI + 0.75)
    let strobeWave = w1 * 0.72 + w2 * 0.28
    let strobe = dClamp(0.44 + 0.56 * strobeWave + 0.35 * fx.ignitionFlash, 0.0, 1.25)

    let vpX = W * 0.5
    let vpY = H * 0.46
    let clearR = dMin(W, H) * 0.27

    canvas.save()
    canvas.clipRect(rect: DashRect(x: 0.0, y: 0.0, width: W, height: H))

    // 0. Pure Nitro Abyssal-Violet Full-Screen Backdrop (100% opaque while active, smooth fade on exit)
    let bgAlpha = isNowActive ? 1.0 : dClamp(mix * mix * 0.94, 0.0, 1.0)
    canvas.fillRect(
        rect: DashRect(x: 0.0, y: 0.0, width: W, height: H),
        color: rgba(4.0, 2.0, 11.0, bgAlpha)
    )
    canvas.drawRadialGlow(
        cx: vpX,
        cy: vpY,
        radius: dMax(W, H) * 0.56,
        innerColor: rgba(96.0, 20.0, 196.0, dClamp((0.22 + 0.10 * strobeWave) * mix, 0.0, 0.42)),
        outerColor: rgba(4.0, 2.0, 11.0, 0.0)
    )

    // 1. True Leftmost (`x = 0`) & Rightmost (`x = W`) Full-Height (`0..H`) Strobe Light Strips
    let bloomW = dClamp(92.0 * scalePx, 52.0, 128.0)
    let auraW = dClamp(24.0 * scalePx, 14.0, 34.0)
    let coreW = dClamp(8.0 * scalePx, 5.0, 11.5)

    drawNitroEdgeStrobeStrip(
        canvas: canvas,
        edgeX: 0.0,
        height: H,
        inwardSign: 1.0,
        bloomW: bloomW,
        auraW: auraW,
        coreW: coreW,
        strobe: strobe,
        surgePhase: fx.surgePhase,
        mix: mix
    )
    drawNitroEdgeStrobeStrip(
        canvas: canvas,
        edgeX: W,
        height: H,
        inwardSign: -1.0,
        bloomW: bloomW,
        auraW: auraW,
        coreW: coreW,
        strobe: strobe,
        surgePhase: dRem(fx.surgePhase + 0.5, 1.0),
        mix: mix
    )

    // 2. 80 Full-Screen 3D Radial Purple Shuttle Streaks (frameless speed lines across entire 0..W x 0..H)
    let violetGlow = rgba(138.0, 43.0, 255.0)
    let electricPurple = rgba(176.0, 92.0, 255.0)
    let magentaStreak = rgba(220.0, 68.0, 244.0)
    let coreLavender = rgba(248.0, 228.0, 255.0)

    let aspectStretchX = dClamp((W / H) * 0.84, 1.20, 1.85)
    let streakCount = 96
    for i in 0..<streakCount {
        let baseAngle = (toDouble(i) + (hashUnit(i, 19) - 0.5) * 0.72) / toDouble(streakCount) * 2.0 * DASH_PI
        let laneSpeed = 0.66 + 0.68 * hashUnit(i, 31)
        let u = dRem(hashUnit(i, 47) + fx.shuttlePhase * laneSpeed, 1.0)

        let dx = dCos(baseAngle) * aspectStretchX
        let dy = dSin(baseAngle) * 0.96
        let r0 = clearR * dExp(u * 1.42)
        let len = (20.0 + 136.0 * u * u) * scalePx * (0.76 + 0.42 * intensity) * (0.45 + 0.55 * mix)

        let x1 = vpX + dx * r0
        let y1 = vpY + dy * r0
        let x2 = vpX + dx * (r0 + len)
        let y2 = vpY + dy * (r0 + len)

        let fadeIn = dClamp(u / 0.15, 0.0, 1.0)
        let fadeOut = dClamp((1.0 - u) / 0.10, 0.0, 1.0)
        let baseAlpha = fadeIn * fadeOut * (0.38 + 0.62 * u) * mix

        if baseAlpha > 0.02 {
            let tier = i % 3
            if tier == 0 {
                let glowW = dMax(2.6, (2.8 + 2.6 * u) * lineScale)
                let innerW = dMax(1.6, (1.5 + 1.2 * u) * lineScale)
                canvas.drawLine(
                    x1: x1, y1: y1, x2: x2, y2: y2,
                    color: withAlpha(magentaStreak, dMin(0.76, baseAlpha * 0.66)),
                    width: glowW,
                    cap: DashLineCap.round
                )
                canvas.drawLine(
                    x1: x1, y1: y1, x2: x2, y2: y2,
                    color: withAlpha(coreLavender, dMin(0.98, baseAlpha * (0.86 + 0.14 * strobe))),
                    width: innerW,
                    cap: DashLineCap.round
                )
            } else if tier == 1 {
                let w = dMax(1.6, (1.6 + 1.7 * u) * lineScale)
                canvas.drawLine(
                    x1: x1, y1: y1, x2: x2, y2: y2,
                    color: withAlpha(magentaStreak, dMin(0.94, baseAlpha * 0.90)),
                    width: w,
                    cap: DashLineCap.round
                )
            } else {
                let col = (i % 2 == 0) ? electricPurple : violetGlow
                let w = dMax(1.5, (1.5 + 1.4 * u) * lineScale)
                canvas.drawLine(
                    x1: x1, y1: y1, x2: x2, y2: y2,
                    color: withAlpha(col, dMin(0.90, baseAlpha * 0.84)),
                    width: w,
                    cap: DashLineCap.round
                )
            }
        }
    }

    // 3. Minimalist Pure Nitro Center HUD: Giant Speed + Smaller Power ONLY (frameless, centered)
    let hudAlpha = isNowActive ? 1.0 : dClamp(mix * mix * 1.15, 0.0, 1.0)
    if hudAlpha > 0.02 {
        let speedInt = iClamp(roundInt(dMax(0.0, s.speedKmh)), 0, 999)
        let speedText = "\(speedInt)"
        let cx = W * 0.5
        let speedGlowAlpha = dClamp((0.56 + 0.24 * strobeWave) * hudAlpha, 0.0, 0.95)

        if let rawWatts = s.vehiclePowerWatts {
            let speedSize = (speedInt >= 100 ? 164.0 : 192.0) * scalePx
            let speedY = H * 0.43
            canvas.drawText(
                text: speedText,
                x: cx,
                y: speedY,
                size: speedSize,
                weight: DashFontWeight.heavy,
                color: rgba(253.0, 249.0, 255.0, hudAlpha),
                align: DashTextAlign.center,
                monoDigits: true,
                glowColor: rgba(198.0, 64.0, 255.0, speedGlowAlpha)
            )

            let powerText = "\(roundInt(rawWatts)) W"
            let powerSize = 40.0 * scalePx
            let powerY = H * 0.70
            let powerCol = rawWatts < -20.0
                ? rgba(112.0, 242.0, 198.0, hudAlpha)
                : rgba(232.0, 184.0, 255.0, hudAlpha)
            let powerGlow = rawWatts < -20.0
                ? rgba(52.0, 211.0, 153.0, 0.45 * hudAlpha)
                : rgba(182.0, 52.0, 255.0, 0.52 * hudAlpha)
            canvas.drawText(
                text: powerText,
                x: cx,
                y: powerY,
                size: powerSize,
                weight: DashFontWeight.heavy,
                color: powerCol,
                align: DashTextAlign.center,
                monoDigits: true,
                glowColor: powerGlow
            )
        } else {
            let speedSize = (speedInt >= 100 ? 170.0 : 198.0) * scalePx
            canvas.drawText(
                text: speedText,
                x: cx,
                y: H * 0.48,
                size: speedSize,
                weight: DashFontWeight.heavy,
                color: rgba(253.0, 249.0, 255.0, hudAlpha),
                align: DashTextAlign.center,
                monoDigits: true,
                glowColor: rgba(198.0, 64.0, 255.0, speedGlowAlpha)
            )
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
