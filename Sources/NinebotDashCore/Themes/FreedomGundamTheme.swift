// Copyright (c) 2026 Fancy (zyfzsi) <https://github.com/zyfzsi/NinebotDash>
// SPDX-License-Identifier: GPL-3.0-only
// Licensed under the GNU General Public License v3.0 with additional terms under Section 7 (see NOTICE).
// Fan-Made Tribute Notice: GPL-3.0-only applies solely to the original rendering, animation, and HUD source
// code in this file. Mecha concepts/designations ("Freedom Gundam" / "ZGMF-X10A" / "ZAFT" /
// "G.U.N.D.A.M. Complex" / "SEED") belong to SOTSU / SUNRISE / Bandai Namco Filmworks for non-commercial
// fan tribute only (see NOTICE).

import Foundation

// @ninebot-theme
// id: freedom
// swiftCase: freedom
// kotlinCase: FREEDOM
// tier: official
// order: 145
// name: 自由高达 · X10A
// shortTag: SEED 全弹爆发
// subtitle: SEED OS 经典开机 · 分层自由高达机甲 · 机甲字体与多重锁定氮气
// description: ZGMF-X10A 自由高达战备座舱 V2：还原经典 ZAFT G.U.N.D.A.M. Complex 四阶段开机自检，搭载高精度分层自由高达本体与独立展开十翼贴图、高达切角机甲字体、SEED 环形游标光学瞄准环、全弹爆发五色光束齐射、氘核动能回充汇流及专属 SEED 爆种碎裂氮气特效。（非商业同人致敬二创）
// author: @Fancy
// authorUrl: https://github.com/zyfzsi
// appearance: dark
// brands: all
// screens: all
// tags: scifi, mechanical, racing
// entry: drawFreedomGundamTheme
// nitroEntry: drawFreedomNitroEffect
// nitroOpaqueTakeover: true
// reactive: true
// navigation: true
// mapBackdrop: true
// continuousDynamic: true
// usesGear: true

// MARK: - Official Dynamic Theme: ZGMF-X10A FREEDOM GUNDAM V2 (Authentic Gundam SEED Cockpit)
// Auto-synced to Android Kotlin via `Tools/sync_themes.py`.
//
// Core Interactive Choreography (100% Authentic Gundam SEED / ZGMF-X10A Visual Grammar):
//   1) Faithful 4-Phase Gundam SEED OS Boot Sequence (0.00 .. 2.85s):
//      - Phase 1 (0.00..0.55s): Deep indigo radial rays + ZAFT crest + `MOBILE SUIT NEO OPERATION SYSTEM`
//      - Phase 2 (0.55..1.85s): Yellow double-line OS frame + translucent royal-blue glass + faint ZAFT watermark +
//        Serif red `G U N D A M` with left-to-right clipRect sweep converting dark lowercase into glowing neon-red ALL-CAPS
//      - Phase 3 (1.85..2.35s): Solid white top banner slam `G.U.N.D.A.M Complex` + glowing red `COMPLEX`
//      - Phase 4 (2.35..2.85s): Panoramic emerald/amber notched circular reticle iris open + golden core flash
//   2) Layered High-Detail ZGMF-X10A Freedom Gundam Mecha Rig (`freedom_wing_l`, `freedom_wing_r`, `freedom_body`):
//      - Placed heroically & unobstructed in the right-center stage (never covered by giant speed digits)
//      - Independent HiMAT left/right wing flare driven by speed, gear mode, and reactor output + additive plasma bloom
//      - Subtle thruster hover, G-force body tilt, twin emerald eye glow, and Phase-Shift-Down gunmetal standby fold
//   3) Authentic Gundam SEED Avionics HUD (ChakraPetch-Bold Mecha Typography):
//      - SEED circular notched optical reticle with stepped rectangular caliper teeth & cardinal `+` crosshairs
//      - Left-center primary `.mecha` speedometer with optical speed caliper arc
//      - Chamfered rectangular ZAFT OS-MODE gear plate + stepped Hyper-Deuterion reactor gauge
//      - Bottom Spec v3.3 TPMS (`17pt`, no `bar`) + ZAFT Optical Azimuth Compass Tape + TRIP
//      - Royal-blue ZAFT OS sub-monitor on gear shift, 5-color Full Burst beam rays + circular Multi-Lock-On reticles,
//        inward Deuterion recharge rings, and full-bleed SEED crystal shatter + HiMAT blazing rig Nitro takeover!

// MARK: - Stateful Motion Bus

public final class FreedomFXState {
    public var lastStamp: Double = -1.0
    public var lastScreenId: String = ""
    public var hasBootedOnce: Bool = false
    public var bootActive: Bool = false
    public var bootElapsedSec: Double = 99.0
    public var psSweepElapsed: Double = 99.0
    public var lastMainPowerOn: Bool = true
    public var standbyMix: Double = 0.0
    public var syncBannerElapsed: Double = 99.0
    public var prevSpeed: Double = 0.0
    public var hadStandstill: Bool = false

    public var wingSpread: Double = 0.45
    public var overdriveMix: Double = 0.0
    public var regenMix: Double = 0.0
    public var eyeGlow: Double = 0.68

    // Strictly dt-integrated continuous phases
    public var animTime: Double = 0.0
    public var scanPhase: Double = 0.0
    public var scrollPhase: Double = 0.0
    public var regenWavePhase: Double = 0.0
    public var lockPhase: Double = 0.0
    public var wingBreath: Double = 0.0

    public init() {}
}

private struct FreedomPalette {
    let spaceDeep: DashColor
    let spaceNavy: DashColor
    let zaftBlue: DashColor
    let zaftIndigo: DashColor
    let osYellow: DashColor
    let osCrimson: DashColor
    let panelFill: DashColor
    let panelStroke: DashColor
    let armorWhite: DashColor
    let royalBlue: DashColor
    let plasmaCyan: DashColor
    let vfinGold: DashColor
    let wingRed: DashColor
    let opticMint: DashColor
    let seedViolet: DashColor
    let gunmetal: DashColor
    let slateMuted: DashColor
    let textSub: DashColor
}

private struct FreedomModeDomain {
    let key: String
    let code: String
    let englishTag: String
    let chineseTag: String
    let primary: DashColor
    let secondary: DashColor
    let wingBaseSpread: Double
}

private func fgMakePalette() -> FreedomPalette {
    return FreedomPalette(
        spaceDeep: rgba(4.0, 8.0, 20.0),
        spaceNavy: rgba(10.0, 22.0, 52.0),
        zaftBlue: rgba(34.0, 52.0, 166.0),
        zaftIndigo: rgba(10.0, 16.0, 52.0),
        osYellow: rgba(246.0, 230.0, 68.0),
        osCrimson: rgba(255.0, 34.0, 54.0),
        panelFill: rgba(8.0, 16.0, 36.0, 0.82),
        panelStroke: rgba(58.0, 174.0, 255.0, 0.56),
        armorWhite: rgba(244.0, 249.0, 255.0),
        royalBlue: rgba(36.0, 128.0, 255.0),
        plasmaCyan: rgba(46.0, 228.0, 255.0),
        vfinGold: rgba(255.0, 204.0, 62.0),
        wingRed: rgba(255.0, 54.0, 76.0),
        opticMint: rgba(48.0, 244.0, 168.0),
        seedViolet: rgba(168.0, 92.0, 255.0),
        gunmetal: rgba(24.0, 30.0, 40.0),
        slateMuted: rgba(132.0, 150.0, 182.0),
        textSub: rgba(186.0, 214.0, 246.0)
    )
}

private func fgToDashPalette(_ p: FreedomPalette, accent: DashColor) -> DashThemePalette {
    return DashThemePalette(
        isDark: true,
        bgPrimary: p.spaceDeep,
        surfaceFill: p.panelFill,
        surfaceStroke: withAlpha(accent, 0.56),
        trackFill: rgba(255.0, 255.0, 255.0, 0.10),
        textPrimary: p.armorWhite,
        textSecondary: p.textSub,
        textMuted: p.slateMuted,
        accentPrimary: accent,
        accentSecondary: p.plasmaCyan,
        accentWarn: p.vfinGold,
        accentDanger: p.wingRed,
        accentRegen: p.opticMint
    )
}

private func fgResolveModeDomain(label: String, speedKmh: Double, hasGear: Bool) -> FreedomModeDomain {
    let key: String
    if hasGear && strLen(label) > 0 {
        key = label
    } else if speedKmh >= 54.0 {
        key = "X2"
    } else if speedKmh >= 34.0 {
        key = "S"
    } else if speedKmh >= 12.0 {
        key = "D"
    } else {
        key = "D"
    }

    if key == "A" || key == "N" {
        return FreedomModeDomain(
            key: key, code: "OS-00", englishTag: "DOCK ASSIST", chineseTag: "格纳助力",
            primary: rgba(176.0, 212.0, 248.0), secondary: rgba(96.0, 174.0, 255.0),
            wingBaseSpread: 0.18
        )
    } else if key == "R" {
        return FreedomModeDomain(
            key: key, code: "OS-R0", englishTag: "REVERSE", chineseTag: "倒车姿态",
            primary: rgba(255.0, 196.0, 62.0), secondary: rgba(255.0, 128.0, 56.0),
            wingBaseSpread: 0.22
        )
    } else if key == "E" || key == "1" {
        return FreedomModeDomain(
            key: key, code: "OS-01", englishTag: "CRUISE ECO", chineseTag: "巡航节能",
            primary: rgba(48.0, 244.0, 168.0), secondary: rgba(46.0, 224.0, 238.0),
            wingBaseSpread: 0.30
        )
    } else if key == "D" || key == "2" {
        return FreedomModeDomain(
            key: key, code: "OS-02", englishTag: "FREEDOM", chineseTag: "自由巡航",
            primary: rgba(46.0, 156.0, 255.0), secondary: rgba(46.0, 228.0, 255.0),
            wingBaseSpread: 0.50
        )
    } else if key == "S" || key == "3" {
        return FreedomModeDomain(
            key: key, code: "OS-03", englishTag: "HiMAT", chineseTag: "高机动",
            primary: rgba(255.0, 74.0, 88.0), secondary: rgba(255.0, 204.0, 62.0),
            wingBaseSpread: 0.80
        )
    } else if key == "4" || key == "X1" {
        return FreedomModeDomain(
            key: key, code: "OS-04", englishTag: "MULTI LOCK", chineseTag: "多重锁定",
            primary: rgba(168.0, 92.0, 255.0), secondary: rgba(48.0, 228.0, 255.0),
            wingBaseSpread: 0.90
        )
    } else if key == "X2" {
        return FreedomModeDomain(
            key: key, code: "OS-05", englishTag: "FULL BURST", chineseTag: "全弹发射",
            primary: rgba(255.0, 204.0, 62.0), secondary: rgba(255.0, 56.0, 82.0),
            wingBaseSpread: 1.00
        )
    } else {
        return FreedomModeDomain(
            key: key, code: "OS-03", englishTag: "HiMAT", chineseTag: "高机动",
            primary: rgba(255.0, 120.0, 58.0), secondary: rgba(255.0, 204.0, 62.0),
            wingBaseSpread: 0.74
        )
    }
}

private func fgEaseOutCubic(_ t: Double) -> Double {
    let u = 1.0 - dClamp(t, 0.0, 1.0)
    return 1.0 - u * u * u
}

private func fgEaseOutQuart(_ t: Double) -> Double {
    let u = 1.0 - dClamp(t, 0.0, 1.0)
    let u2 = u * u
    return 1.0 - u2 * u2
}

private func fgDesaturatePS(_ c: DashColor, _ psAmount: Double) -> DashColor {
    let k = dClamp(psAmount, 0.0, 1.0)
    if k >= 0.99 {
        return c
    }
    let lum = c.r * 0.28 + c.g * 0.56 + c.b * 0.16
    let gray = rgba(lum * 0.90 + 14.0, lum * 0.95 + 16.0, lum * 1.06 + 20.0, c.a)
    return mixColor(gray, c, k)
}

// MARK: - State Stepping (Testable & Deterministic)

public func stepFreedomFX(
    fx: FreedomFXState,
    ctx: DashThemeContext
) {
    let s = ctx.s
    let rfx = ctx.fx
    let now = ctx.now
    let screenChanged = strLen(fx.lastScreenId) > 0 && fx.lastScreenId != ctx.screen.id
    let rawDt = (fx.lastStamp > 0.0) ? (now - fx.lastStamp) : -1.0

    // Exact duplicate timestamp (dt == 0 on same screen): keep ongoing boot / shift / overdrive state intact
    if !screenChanged && fx.lastStamp > 0.0 && dAbs(rawDt) < 0.0001 {
        return
    }

    let isFirstOrJump = screenChanged || fx.lastStamp < 0.0 || rawDt < 0.0 || rawDt > 2.0
    let dt = isFirstOrJump ? 0.0 : rawDt
    fx.lastStamp = now
    fx.lastScreenId = ctx.screen.id

    let mode = fgResolveModeDomain(
        label: ctx.effectiveGear.label,
        speedKmh: s.speedKmh,
        hasGear: ctx.signals.hasVehicleGear && rfx.gearMix > 0.15
    )

    let mainPowerOn = s.vehicleMainPowerOn ?? true
    let isStandby = (s.vehicleMainPowerOn == false)
    let liveWatts = s.vehiclePowerWatts ?? 0.0
    let isRegenNow = (ctx.signals.hasPower && (rfx.loadRegenFrac > 0.04 || liveWatts < -40.0))
        || (!ctx.signals.hasPower && s.longitudinalG < -0.16)
    let isOverdriveNow = !isStandby && (
        (ctx.signals.hasPower && (liveWatts >= 2600.0 || (liveWatts >= 2200.0 && rfx.loadOutFrac >= 0.78) || rfx.speedFrac >= 0.86))
        || (!ctx.signals.hasPower && (s.longitudinalG >= 0.48 || rfx.speedFrac >= 0.86))
    )

    let targetWing = dClamp(
        mode.wingBaseSpread * 0.56 + rfx.speedFrac * 0.34 + rfx.loadOutFrac * 0.28 + (isOverdriveNow ? 0.20 : 0.0) - (isStandby ? 0.36 : 0.0),
        0.10,
        1.0
    )
    let targetOverdrive = isOverdriveNow ? 1.0 : 0.0
    let targetRegen = isRegenNow ? dClamp(dMax(rfx.loadRegenFrac * 1.35, 0.35), 0.0, 1.0) : 0.0
    let targetStandby = isStandby ? 1.0 : 0.0
    let targetEye = isStandby ? 0.14 : dClamp(0.62 + rfx.speedFrac * 0.24 + rfx.loadOutFrac * 0.22, 0.48, 1.0)

    if isFirstOrJump {
        // Static single-frame snapshot / gallery preview / first frame before live clock:
        // render the crisp live Freedom Gundam cockpit immediately (never a blank boot screen).
        fx.hasBootedOnce = false
        fx.bootActive = false
        fx.bootElapsedSec = 99.0
        fx.psSweepElapsed = 99.0
        fx.lastMainPowerOn = mainPowerOn
        fx.standbyMix = targetStandby
        fx.syncBannerElapsed = 99.0
        fx.prevSpeed = s.speedKmh
        fx.hadStandstill = s.speedKmh < 0.8
        fx.wingSpread = targetWing
        fx.overdriveMix = targetOverdrive
        fx.regenMix = targetRegen
        fx.eyeGlow = targetEye
        let seed = dAbs(s.displayedTripDistanceKm * 2.71 + s.speedKmh * 0.043 + dAbs(now) * 0.11)
        fx.animTime = dRem(seed, 60.0)
        fx.scanPhase = dRem(seed * 0.73, 1.0)
        fx.scrollPhase = dRem(seed * 1.19, 1.0)
        fx.regenWavePhase = dRem(seed * 0.89, 1.0)
        fx.lockPhase = dRem(seed * 0.61, 1.0)
        fx.wingBreath = dRem(seed * 0.37, 1.0)
        return
    }

    // Trigger Gundam SEED OS boot sequence on:
    //   1) First live continuous frame after theme selection (when simulated or low-speed safe < 8 km/h)
    //   2) Vehicle main power transitioning OFF -> ON
    let powerWokeUp = (!fx.lastMainPowerOn && mainPowerOn)
    if !fx.hasBootedOnce {
        fx.hasBootedOnce = true
        if s.isSimulated || s.speedKmh < 8.0 {
            fx.bootActive = true
            fx.bootElapsedSec = 0.0
        } else {
            // Mid-ride live theme switch: never obscure speed; run non-blocking optical sweep
            fx.bootActive = false
            fx.bootElapsedSec = 99.0
            fx.psSweepElapsed = 0.0
        }
    } else if powerWokeUp {
        fx.bootActive = true
        fx.bootElapsedSec = 0.0
        fx.syncBannerElapsed = 0.0
    }
    fx.lastMainPowerOn = mainPowerOn

    if fx.bootActive {
        fx.bootElapsedSec += dt
        if fx.bootElapsedSec >= 2.85 {
            fx.bootActive = false
            fx.bootElapsedSec = 99.0
            fx.syncBannerElapsed = 0.0
        }
    }

    if fx.psSweepElapsed < 2.0 {
        fx.psSweepElapsed += dt
    }

    // Post-standstill wake optical sync strip
    if s.speedKmh < 0.8 {
        fx.hadStandstill = true
    } else if fx.hadStandstill && s.speedKmh >= 2.4 && !fx.bootActive {
        fx.hadStandstill = false
        fx.syncBannerElapsed = 0.0
    }
    fx.prevSpeed = s.speedKmh

    if fx.syncBannerElapsed < 5.0 {
        fx.syncBannerElapsed += dt
    }

    fx.standbyMix = reactiveExpEase(fx.standbyMix, targetStandby, dt, 0.16)
    fx.wingSpread = reactiveExpEase(fx.wingSpread, targetWing, dt, targetWing >= fx.wingSpread ? 0.13 : 0.22)
    fx.overdriveMix = reactiveExpEase(fx.overdriveMix, targetOverdrive, dt, isOverdriveNow ? 0.12 : 0.22)
    fx.regenMix = reactiveExpEase(fx.regenMix, targetRegen, dt, isRegenNow ? 0.10 : 0.18)
    fx.eyeGlow = reactiveExpEase(fx.eyeGlow, targetEye, dt, 0.14)

    fx.animTime += dt
    fx.scanPhase = dRem(fx.scanPhase + dt * (0.24 + rfx.speedFrac * 0.36), 1.0)
    fx.scrollPhase = dRem(fx.scrollPhase + dt * (0.30 + fx.overdriveMix * 0.48), 1.0)
    fx.regenWavePhase = dRem(fx.regenWavePhase + dt * (0.70 + fx.regenMix * 0.80), 1.0)
    fx.lockPhase = dRem(fx.lockPhase + dt * (0.28 + rfx.speedFrac * 0.24 + fx.overdriveMix * 0.46), 1.0)
    fx.wingBreath = dRem(fx.wingBreath + dt * (0.24 + rfx.speedFrac * 0.32), 1.0)
}

// MARK: - Authentic Gundam SEED Aerospace Geometry Helpers (Zero Hexagons / Zero Zebra Tape)

private func fgChamferRectPath(rect: DashRect, cut: Double) -> DashPath {
    let c = dMin(cut, dMin(rect.width * 0.40, rect.height * 0.40))
    let p = DashPath()
    p.moveTo(rect.minX + c, rect.minY)
    p.lineTo(rect.maxX - c, rect.minY)
    p.lineTo(rect.maxX, rect.minY + c)
    p.lineTo(rect.maxX, rect.maxY - c)
    p.lineTo(rect.maxX - c, rect.maxY)
    p.lineTo(rect.minX + c, rect.maxY)
    p.lineTo(rect.minX, rect.maxY - c)
    p.lineTo(rect.minX, rect.minY + c)
    p.close()
    return p
}

private func fgDrawCrosshairPlus(
    canvas: DashCanvas,
    cx: Double,
    cy: Double,
    arm: Double,
    color: DashColor,
    lineW: Double
) {
    canvas.drawLine(x1: cx - arm, y1: cy, x2: cx + arm, y2: cy, color: color, width: lineW, cap: DashLineCap.square)
    canvas.drawLine(x1: cx, y1: cy - arm, x2: cx, y2: cy + arm, color: color, width: lineW, cap: DashLineCap.square)
}

/// Authentic Gundam SEED Notched Circular Optical Reticle (matches 00:08–00:11 of SEED OS reference):
/// Concentric emerald-mint & amber-gold circular rings with stepped rectangular inward/outward caliper teeth
/// and crisp `+` optical crosshairs.
private func fgDrawSeedOpticalReticle(
    canvas: DashCanvas,
    cx: Double,
    cy: Double,
    radius: Double,
    rotPhase: Double,
    outerCol: DashColor,
    innerCol: DashColor,
    crossCol: DashColor,
    alpha: Double,
    lineW: Double,
    detailed: Bool
) {
    if alpha <= 0.02 || radius < 8.0 {
        return
    }
    let rotDeg = rotPhase * 360.0
    let counterDeg = -rotPhase * 216.0

    // Outer segmented emerald-mint circular ring (4 precision quadrant arcs)
    let rOut = radius
    for i in 0..<4 {
        let a0 = rotDeg + toDouble(i) * 90.0 + 10.0
        let a1 = a0 + 70.0
        canvas.drawArc(
            cx: cx, cy: cy, radius: rOut,
            startDeg: a0, endDeg: a1,
            color: withAlpha(outerCol, 0.42 * alpha),
            lineWidth: lineW * 1.15, cap: DashLineCap.butt
        )
    }

    // Stepped rectangular caliper teeth hugging the outer ring (12 inward/outward notches)
    let toothCount = detailed ? 12 : 8
    let toothLen = radius * (detailed ? 0.075 : 0.11)
    for i in 0..<toothCount {
        let deg = rotDeg + toDouble(i) * (360.0 / toDouble(toothCount))
        let rad = deg * DASH_PI / 180.0
        let isMajor = (i % 3 == 0)
        let r0 = isMajor ? (rOut - toothLen * 1.15) : (rOut - toothLen * 0.55)
        let r1 = isMajor ? (rOut + toothLen * 0.72) : (rOut + toothLen * 0.25)
        canvas.drawLine(
            x1: cx + dCos(rad) * r0, y1: cy + dSin(rad) * r0,
            x2: cx + dCos(rad) * r1, y2: cy + dSin(rad) * r1,
            color: withAlpha(isMajor ? outerCol : innerCol, (isMajor ? 0.68 : 0.36) * alpha),
            width: isMajor ? (lineW * 1.5) : lineW,
            cap: DashLineCap.butt
        )
    }

    // Inner counter-rotating amber-gold stepped arc ring
    let rIn = radius * 0.74
    for i in 0..<4 {
        let a0 = counterDeg + toDouble(i) * 90.0 + 16.0
        let a1 = a0 + 54.0
        canvas.drawArc(
            cx: cx, cy: cy, radius: rIn,
            startDeg: a0, endDeg: a1,
            color: withAlpha(innerCol, 0.50 * alpha),
            lineWidth: lineW * 1.35, cap: DashLineCap.butt
        )
        // Stepped rectangular caliper block at arc start
        let bRad = (a0 + 27.0) * DASH_PI / 180.0
        canvas.drawLine(
            x1: cx + dCos(bRad) * (rIn - radius * 0.05),
            y1: cy + dSin(bRad) * (rIn - radius * 0.05),
            x2: cx + dCos(bRad) * (rIn + radius * 0.04),
            y2: cy + dSin(bRad) * (rIn + radius * 0.04),
            color: withAlpha(innerCol, 0.64 * alpha),
            width: lineW * 2.2, cap: DashLineCap.butt
        )
    }

    // Faint innermost calibration ring + cardinal `+` optical crosshairs
    if detailed {
        canvas.drawArc(
            cx: cx, cy: cy, radius: radius * 0.52,
            startDeg: 0.0, endDeg: 360.0,
            color: withAlpha(outerCol, 0.18 * alpha),
            lineWidth: lineW * 0.75, cap: DashLineCap.butt
        )
        let plusR = radius * 1.12
        let arm = dClamp(radius * 0.048, 3.0, 8.0)
        fgDrawCrosshairPlus(canvas: canvas, cx: cx - plusR, cy: cy, arm: arm, color: withAlpha(crossCol, 0.58 * alpha), lineW: lineW)
        fgDrawCrosshairPlus(canvas: canvas, cx: cx + plusR, cy: cy, arm: arm, color: withAlpha(crossCol, 0.58 * alpha), lineW: lineW)
        fgDrawCrosshairPlus(canvas: canvas, cx: cx, cy: cy - plusR * 0.82, arm: arm, color: withAlpha(crossCol, 0.52 * alpha), lineW: lineW)
        fgDrawCrosshairPlus(canvas: canvas, cx: cx, cy: cy + plusR * 0.82, arm: arm, color: withAlpha(crossCol, 0.52 * alpha), lineW: lineW)
    } else {
        fgDrawCrosshairPlus(
            canvas: canvas, cx: cx, cy: cy,
            arm: dClamp(radius * 0.24, 3.5, 8.0),
            color: withAlpha(crossCol, 0.84 * alpha),
            lineW: lineW * 1.15
        )
    }
}

/// Sleek Gundam SEED Double-Hairline Tactical Frame (thin yellow or cyan/gold double border like SEED OS monitor).
private func fgDrawSeedDoubleFrame(
    canvas: DashCanvas,
    rect: DashRect,
    fillCol: DashColor,
    outerCol: DashColor,
    innerCol: DashColor,
    cut: Double,
    lineW: Double,
    alpha: Double
) {
    let outer = fgChamferRectPath(rect: rect, cut: cut)
    canvas.fillPath(path: outer, color: withAlpha(fillCol, fillCol.a * alpha))
    canvas.strokePath(path: outer, color: withAlpha(outerCol, 0.90 * alpha), lineWidth: lineW * 1.2)

    let inset = dMax(2.5, lineW * 2.3)
    if rect.width > inset * 4.0 && rect.height > inset * 4.0 {
        let innerRect = rect.insetBy(dx: inset, dy: inset)
        let inner = fgChamferRectPath(rect: innerRect, cut: dMax(1.5, cut - inset * 0.6))
        canvas.strokePath(path: inner, color: withAlpha(innerCol, 0.48 * alpha), lineWidth: lineW * 0.75)
    }
}

/// Sleek Gundam Aerospace Divider Rail with precision double hairlines & end ticks.
private func fgDrawAerospaceRail(
    canvas: DashCanvas,
    x0: Double,
    x1: Double,
    y: Double,
    accent: DashColor,
    alpha: Double,
    lineW: Double
) {
    if alpha <= 0.02 || x1 - x0 < 30.0 {
        return
    }
    let span = x1 - x0
    canvas.drawLine(x1: x0, y1: y, x2: x1, y2: y, color: withAlpha(accent, 0.38 * alpha), width: lineW)
    canvas.drawLine(x1: x0, y1: y, x2: x0 + span * 0.16, y2: y, color: withAlpha(accent, 0.86 * alpha), width: lineW * 1.7)
    canvas.drawLine(x1: x1 - span * 0.16, y1: y, x2: x1, y2: y, color: withAlpha(accent, 0.86 * alpha), width: lineW * 1.7)
    let tickH = lineW * 2.8
    canvas.drawLine(x1: x0, y1: y - tickH * 0.5, x2: x0, y2: y + tickH * 0.5, color: withAlpha(accent, 0.85 * alpha), width: lineW * 1.3)
    canvas.drawLine(x1: x1, y1: y - tickH * 0.5, x2: x1, y2: y + tickH * 0.5, color: withAlpha(accent, 0.85 * alpha), width: lineW * 1.3)
}

// MARK: - Bespoke Gundam Vector Micro-Icons (Pure Gundam SEED Hardware)

/// Neutron Jammer Canceller (NJC) Nuclear Core Icon (double containment ring + 4 cardinal flux bars).
private func fgDrawNuclearCoreIcon(
    canvas: DashCanvas,
    cx: Double,
    cy: Double,
    r: Double,
    color: DashColor,
    alpha: Double,
    lineW: Double
) {
    canvas.drawArc(cx: cx, cy: cy, radius: r, startDeg: 0.0, endDeg: 360.0, color: withAlpha(color, 0.88 * alpha), lineWidth: lineW, cap: DashLineCap.butt)
    canvas.fillCircle(cx: cx, cy: cy, radius: r * 0.34, color: withAlpha(lightenColor(color, 0.35), 0.96 * alpha))
    for i in 0..<4 {
        let ang = (toDouble(i) * 90.0 + 45.0) * DASH_PI / 180.0
        canvas.drawLine(
            x1: cx + dCos(ang) * r * 0.56, y1: cy + dSin(ang) * r * 0.56,
            x2: cx + dCos(ang) * r * 1.22, y2: cy + dSin(ang) * r * 1.22,
            color: withAlpha(color, 0.90 * alpha), width: lineW * 1.15, cap: DashLineCap.square
        )
    }
}

/// Vernier Thruster Bell Icon (Freedom backpack thruster nozzle + ion plume).
private func fgDrawVernierIcon(
    canvas: DashCanvas,
    cx: Double,
    cy: Double,
    r: Double,
    color: DashColor,
    alpha: Double,
    lineW: Double
) {
    let bell = DashPath()
    bell.moveTo(cx - r * 0.55, cy - r * 0.82)
    bell.lineTo(cx + r * 0.55, cy - r * 0.82)
    bell.lineTo(cx + r * 0.92, cy + r * 0.26)
    bell.lineTo(cx - r * 0.92, cy + r * 0.26)
    bell.close()
    canvas.fillPath(path: bell, color: withAlpha(color, 0.24 * alpha))
    canvas.strokePath(path: bell, color: withAlpha(color, 0.90 * alpha), lineWidth: lineW)
    canvas.drawLine(x1: cx, y1: cy + r * 0.38, x2: cx, y2: cy + r * 1.05, color: withAlpha(lightenColor(color, 0.35), 0.95 * alpha), width: lineW * 1.3)
    canvas.drawLine(x1: cx - r * 0.44, y1: cy + r * 0.38, x2: cx - r * 0.62, y2: cy + r * 0.86, color: withAlpha(color, 0.72 * alpha), width: lineW)
    canvas.drawLine(x1: cx + r * 0.44, y1: cy + r * 0.38, x2: cx + r * 0.62, y2: cy + r * 0.86, color: withAlpha(color, 0.72 * alpha), width: lineW)
}

/// SEED Factor Diamond Crystal Micro-Icon.
private func fgDrawSeedCrystalIcon(
    canvas: DashCanvas,
    cx: Double,
    cy: Double,
    r: Double,
    color: DashColor,
    highlight: Bool,
    alpha: Double,
    lineW: Double
) {
    let d = DashPath()
    d.moveTo(cx, cy - r)
    d.lineTo(cx + r * 0.68, cy)
    d.lineTo(cx, cy + r)
    d.lineTo(cx - r * 0.68, cy)
    d.close()
    canvas.fillPath(path: d, color: withAlpha(color, (highlight ? 0.58 : 0.26) * alpha))
    canvas.strokePath(path: d, color: withAlpha(lightenColor(color, 0.30), 0.95 * alpha), lineWidth: lineW)
    if highlight {
        canvas.drawLine(x1: cx - r * 1.18, y1: cy, x2: cx + r * 1.18, y2: cy, color: withAlpha(lightenColor(color, 0.50), 0.78 * alpha), width: lineW * 0.9)
    }
}

/// ZAFT Orbital Comm Radar Bars Icon.
private func fgDrawZaftSignalIcon(
    canvas: DashCanvas,
    x: Double,
    cy: Double,
    h: Double,
    activeBars: Int,
    color: DashColor,
    alpha: Double
) {
    let bw = h * 0.22
    let gap = h * 0.16
    for i in 0..<4 {
        let frac = 0.34 + 0.22 * toDouble(i)
        let bh = h * frac
        let bx = x + toDouble(i) * (bw + gap)
        let by = cy + h * 0.5 - bh
        let lit = i < activeBars
        canvas.fillRect(
            rect: DashRect(x: bx, y: by, width: bw, height: bh),
            color: lit ? withAlpha(color, 0.92 * alpha) : rgba(255.0, 255.0, 255.0, 0.16 * alpha)
        )
    }
}

// MARK: - Full-Bleed Cosmic Era Backdrop & 5-Color Freedom Full-Burst Beam Convergence

private func fgDrawCosmicEraBackdrop(
    canvas: DashCanvas,
    sp: DashScreenProfile,
    m: DashScaleMetrics,
    pal: FreedomPalette,
    mechaCx: Double,
    mechaCy: Double,
    accent: DashColor,
    overdriveMix: Double,
    psFactor: Double,
    animTime: Double
) {
    let w = sp.width
    let h = sp.height

    // 1. Deep Cosmic Era Space Gradient (shifts subtly toward crimson-indigo under Full Burst, gunmetal in Standby)
    let topCol = fgDesaturatePS(mixColor(pal.spaceNavy, rgba(46.0, 12.0, 28.0), overdriveMix * 0.78), psFactor)
    let botCol = fgDesaturatePS(mixColor(pal.spaceDeep, rgba(16.0, 5.0, 14.0), overdriveMix * 0.70), psFactor)
    canvas.fillLinearGradient(
        rect: DashRect(x: 0.0, y: 0.0, width: w, height: h),
        x1: w * 0.5, y1: 0.0, x2: w * 0.5, y2: h,
        colors: [topCol, botCol],
        locations: [0.0, 1.0]
    )

    // 2. Luminous Aura behind Freedom Gundam Mecha Stage
    let auraR = dMax(w, h) * 0.44
    let auraCol = fgDesaturatePS(mixColor(pal.royalBlue, pal.wingRed, overdriveMix * 0.65), psFactor)
    canvas.drawRadialGradient(
        cx: mechaCx, cy: mechaCy, radius: auraR,
        colors: [
            withAlpha(lightenColor(auraCol, 0.25), (0.34 + 0.18 * overdriveMix) * (0.45 + 0.55 * psFactor)),
            withAlpha(pal.plasmaCyan, 0.10 * psFactor),
            withAlpha(botCol, 0.0)
        ],
        locations: [0.0, 0.46, 1.0]
    )

    // 3. Subtle Cosmic Era Orbital Atmospheric Horizon Rim
    let planetR = dMax(w, h) * 1.15
    canvas.drawArc(
        cx: mechaCx + w * 0.12,
        cy: h + planetR * 0.84,
        radius: planetR,
        startDeg: 220.0,
        endDeg: 320.0,
        color: withAlpha(fgDesaturatePS(pal.plasmaCyan, psFactor), 0.22),
        lineWidth: mLine(m, 2.2),
        cap: DashLineCap.round
    )

    // 4. Deterministic Starlight Field (36 crisp Cosmic Era stars with gentle twinkle)
    for i in 0..<36 {
        let sx = hashUnit(i, 7101) * w
        let sy = hashUnit(i, 7202) * h
        let size = 0.8 + hashUnit(i, 7303) * 1.35
        let tw = 0.55 + 0.45 * dSin(animTime * (1.2 + hashUnit(i, 7404) * 2.2) + toDouble(i) * 1.7)
        let sCol = (i % 5 == 0) ? pal.plasmaCyan : ((i % 7 == 0) ? pal.vfinGold : pal.armorWhite)
        canvas.fillCircle(
            cx: sx, cy: sy, radius: mPx(m, size),
            color: withAlpha(fgDesaturatePS(sCol, psFactor), (0.18 + 0.36 * tw))
        )
    }

    // 5. Full Burst 5-Color Beam Convergence Rays behind Freedom Gundam when Overdrive engages!
    if overdriveMix > 0.04 {
        let beamAlpha = smoothstep(overdriveMix)
        let maxBeamR = dMax(w, h) * 0.82
        let beamAngles: [Double] = [-154.0, -138.0, -32.0, -18.0, 14.0, 28.0, 148.0, 162.0]
        let beamCols: [DashColor] = [
            pal.plasmaCyan, pal.wingRed, pal.vfinGold, pal.plasmaCyan,
            pal.opticMint, pal.vfinGold, pal.wingRed, pal.plasmaCyan
        ]
        for i in 0..<8 {
            let jitter = dSin(animTime * 9.0 + toDouble(i) * 1.4) * 1.4
            let rad = (beamAngles[i] + jitter) * DASH_PI / 180.0
            let bx0 = mechaCx + dCos(rad) * mPx(m, 28.0)
            let by0 = mechaCy + dSin(rad) * mPx(m, 28.0)
            let bx1 = mechaCx + dCos(rad) * maxBeamR
            let by1 = mechaCy + dSin(rad) * maxBeamR
            let c = beamCols[i]
            canvas.drawLine(
                x1: bx0, y1: by0, x2: bx1, y2: by1,
                color: withAlpha(c, 0.34 * beamAlpha),
                width: mLine(m, 9.0), cap: DashLineCap.round
            )
            canvas.drawLine(
                x1: bx0, y1: by0, x2: bx1, y2: by1,
                color: withAlpha(lightenColor(c, 0.62), 0.72 * beamAlpha),
                width: mLine(m, 2.4), cap: DashLineCap.round
            )
        }
    }
}

/// Deuterion Beam Recharge FX: Concentric emerald optical rings & luminous particles converging into Freedom's chest reactor.
private func fgDrawDeuterionRechargeFX(
    canvas: DashCanvas,
    cx: Double,
    cy: Double,
    maxR: Double,
    regenMix: Double,
    regenPhase: Double,
    pal: FreedomPalette,
    m: DashScaleMetrics
) {
    if regenMix <= 0.03 {
        return
    }
    let a = smoothstep(regenMix)
    // Soft emerald chest reactor absorption glow
    canvas.drawRadialGlow(
        cx: cx, cy: cy, radius: maxR * 0.44,
        innerColor: withAlpha(pal.opticMint, 0.36 * a),
        outerColor: withAlpha(pal.opticMint, 0.0)
    )

    // 3. Contracting emerald optical rings (crisp Deuterion beam convergence!)
    for i in 0..<3 {
        let p = dRem(regenPhase + toDouble(i) * 0.333, 1.0)
        let r = maxR * (1.0 - p * 0.84)
        let ringA = dClamp(p * (1.0 - p) * 4.2, 0.0, 1.0) * a
        if r > 12.0 && ringA > 0.02 {
            canvas.drawArc(
                cx: cx, cy: cy, radius: r, startDeg: 0.0, endDeg: 360.0,
                color: withAlpha(pal.opticMint, 0.78 * ringA),
                lineWidth: mLine(m, 1.8 + 1.4 * p), cap: DashLineCap.butt
            )
            // Subtle stepped caliper ticks along each inward Deuterion ring
            for t in 0..<4 {
                let rad = (toDouble(t) * 90.0 + p * 60.0) * DASH_PI / 180.0
                canvas.drawLine(
                    x1: cx + dCos(rad) * (r - 5.0), y1: cy + dSin(rad) * (r - 5.0),
                    x2: cx + dCos(rad) * (r + 5.0), y2: cy + dSin(rad) * (r + 5.0),
                    color: withAlpha(lightenColor(pal.opticMint, 0.35), 0.72 * ringA),
                    width: mLine(m, 2.0), cap: DashLineCap.butt
                )
            }
        }
    }

    // 20 inward-converging Deuterion beam energy streams
    for i in 0..<20 {
        let ang = hashUnit(i, 9101) * DASH_PI * 2.0
        let p = dRem(regenPhase * 1.2 + hashUnit(i, 9102), 1.0)
        let r0 = maxR * (1.0 - p * 0.86)
        let r1 = dMax(8.0, r0 - maxR * 0.13)
        let pa = dClamp(p * (1.08 - p) * 3.4, 0.0, 1.0) * a
        canvas.drawLine(
            x1: cx + dCos(ang) * r0, y1: cy + dSin(ang) * r0,
            x2: cx + dCos(ang) * r1, y2: cy + dSin(ang) * r1,
            color: withAlpha(i % 3 == 0 ? pal.armorWhite : pal.opticMint, 0.90 * pa),
            width: mLine(m, 2.2), cap: DashLineCap.round
        )
    }
}

// MARK: - Layered Studio-Grade ZGMF-X10A Freedom Gundam Sprite Rig (`drawImage`)

private func fgDrawFreedomMechaRig(
    canvas: DashCanvas,
    cx: Double,
    cy: Double,
    bodyH: Double,
    wingSpread: Double,
    breathPhase: Double,
    gLean: Double,
    plasmaCharge: Double,
    overdriveMix: Double,
    shiftPulse: Double,
    eyeGlow: Double,
    standbyMix: Double,
    alpha: Double,
    pal: FreedomPalette
) {
    if alpha <= 0.02 || bodyH < 40.0 {
        return
    }
    let bodyW = bodyH * (420.0 / 405.0)
    let wingScale = 0.92 + 0.14 * wingSpread + 0.05 * shiftPulse + 0.06 * overdriveMix
    let wingH = bodyH * 1.36 * wingScale
    let wingW = wingH * (368.0 / 420.0)

    let breath = dSin(breathPhase * DASH_PI * 2.0)
    let hoverY = breath * bodyH * 0.015 * (1.0 - standbyMix * 0.8)
    let baseCy = cy + hoverY
    let bodyRotDeg = -dClamp(gLean, -0.8, 0.8) * 2.4 * (1.0 - standbyMix)

    // Wing articulation angle: folded back (-13 deg) in standby/eco, heroic spread (0 deg) in cruise, blazing HiMAT (+12 deg) in Full Burst!
    let flareDeg = dLerp(-13.5, 11.5, dClamp(wingSpread, 0.0, 1.0)) + breath * 1.4 + shiftPulse * 4.8 + overdriveMix * 3.5

    // Exact shoulder-socket offsets matching verified composite (`freedom_wing_l` anchor 0.86/0.72, `freedom_wing_r` anchor 0.14/0.72)
    let mountDx = bodyH * 0.138
    let mountDy = bodyH * 0.050
    let rigAlpha = alpha * (1.0 - standbyMix * 0.42)
    let bloomPower = dClamp((plasmaCharge - 0.18) / 0.82, 0.0, 1.0) * 0.52 + overdriveMix * 0.56 + shiftPulse * 0.42
    let activeBloom = dClamp(bloomPower, 0.0, 0.92) * (1.0 - standbyMix * 0.90) * alpha

    // 1. Left HiMAT 5-Blade Wing Binder (+ additive Wing-of-Light plasma bloom when energized)
    canvas.drawImage(
        name: "freedom_wing_l",
        cx: cx - mountDx,
        cy: baseCy + mountDy,
        width: wingW,
        height: wingH,
        anchorX: 0.86,
        anchorY: 0.72,
        rotationDeg: -flareDeg + bodyRotDeg * 0.55,
        scaleX: 1.0,
        scaleY: 1.0,
        alpha: rigAlpha,
        additive: false
    )
    if activeBloom > 0.04 {
        canvas.drawImage(
            name: "freedom_wing_l",
            cx: cx - mountDx,
            cy: baseCy + mountDy,
            width: wingW * 1.03,
            height: wingH * 1.03,
            anchorX: 0.86,
            anchorY: 0.72,
            rotationDeg: -flareDeg - 1.0 + bodyRotDeg * 0.55,
            scaleX: 1.0,
            scaleY: 1.0,
            alpha: activeBloom * 0.65,
            additive: true
        )
    }

    // 2. Right HiMAT 5-Blade Wing Binder (+ additive plasma bloom)
    canvas.drawImage(
        name: "freedom_wing_r",
        cx: cx + mountDx,
        cy: baseCy + mountDy,
        width: wingW,
        height: wingH,
        anchorX: 0.14,
        anchorY: 0.72,
        rotationDeg: flareDeg + bodyRotDeg * 0.55,
        scaleX: 1.0,
        scaleY: 1.0,
        alpha: rigAlpha,
        additive: false
    )
    if activeBloom > 0.04 {
        canvas.drawImage(
            name: "freedom_wing_r",
            cx: cx + mountDx,
            cy: baseCy + mountDy,
            width: wingW * 1.03,
            height: wingH * 1.03,
            anchorX: 0.14,
            anchorY: 0.72,
            rotationDeg: flareDeg + 1.0 + bodyRotDeg * 0.55,
            scaleX: 1.0,
            scaleY: 1.0,
            alpha: activeBloom * 0.65,
            additive: true
        )
    }

    // 3. Freedom Gundam Hero Bust & Shoulders (`freedom_body`)
    canvas.drawImage(
        name: "freedom_body",
        cx: cx,
        cy: baseCy,
        width: bodyW,
        height: bodyH,
        anchorX: 0.50,
        anchorY: 0.50,
        rotationDeg: bodyRotDeg,
        scaleX: 1.0,
        scaleY: 1.0,
        alpha: rigAlpha,
        additive: false
    )

    // 4. Living Twin Emerald Gundam Eyes & Forehead Main Camera Optical Glow
    let sensorGlow = dClamp(eyeGlow, 0.0, 1.0) * (1.0 - standbyMix * 0.86) * alpha
    if sensorGlow > 0.05 {
        let eyeY = baseCy - bodyH * 0.165
        let eyeDx = bodyH * 0.036
        let eyeR = bodyH * 0.055
        canvas.drawRadialGlow(
            cx: cx - eyeDx, cy: eyeY, radius: eyeR,
            innerColor: withAlpha(pal.opticMint, 0.55 * sensorGlow),
            outerColor: withAlpha(pal.opticMint, 0.0)
        )
        canvas.drawRadialGlow(
            cx: cx + eyeDx, cy: eyeY, radius: eyeR,
            innerColor: withAlpha(pal.opticMint, 0.55 * sensorGlow),
            outerColor: withAlpha(pal.opticMint, 0.0)
        )
        // Forehead emerald main camera sensor glint
        canvas.drawRadialGlow(
            cx: cx, cy: baseCy - bodyH * 0.258, radius: bodyH * 0.046,
            innerColor: withAlpha(lightenColor(pal.opticMint, 0.35), 0.58 * sensorGlow),
            outerColor: withAlpha(pal.opticMint, 0.0)
        )
    }
}

// MARK: - HUD Module: Top Aerospace Header Rail

private func fgDrawHeaderStrip(
    canvas: DashCanvas,
    rect: DashRect,
    ctx: DashThemeContext,
    pal: FreedomPalette,
    domain: FreedomModeDomain,
    isStandby: Bool,
    psFactor: Double,
    alpha: Double
) {
    if alpha <= 0.02 || rect.width < 110.0 || rect.height < 12.0 {
        return
    }
    let m = ctx.metrics
    let s = ctx.s
    let cy = rect.midY
    let info = sourceIndicator(s: s, darkStyle: true)

    let showLeftCluster = rect.width >= 260.0
    if showLeftCluster {
        canvas.drawText(
            text: snapshotClockText(s),
            x: rect.minX + mWx(m, 2.0),
            y: cy,
            size: mSp(m, 11.5),
            weight: DashFontWeight.bold,
            color: withAlpha(fgDesaturatePS(pal.vfinGold, psFactor), 0.94 * alpha),
            align: DashTextAlign.left,
            monoDigits: true
        )
        let bars = s.bleConnected ? 4 : (s.hasGPSFix ? 3 : (s.isSimulated ? 4 : 1))
        fgDrawZaftSignalIcon(
            canvas: canvas,
            x: rect.minX + mWx(m, 48.0),
            cy: cy,
            h: mHy(m, 10.5),
            activeBars: bars,
            color: fgDesaturatePS(pal.opticMint, psFactor),
            alpha: alpha
        )
        if rect.width >= 390.0 {
            canvas.drawText(
                text: "ZGMF-X10A · FREEDOM",
                x: rect.minX + mWx(m, 76.0),
                y: cy,
                size: mSp(m, 10.5),
                weight: DashFontWeight.bold,
                color: withAlpha(pal.armorWhite, 0.88 * alpha),
                align: DashTextAlign.left,
                kern: 1.0
            )
        }
    }

    // Right status indicator: PS Armor Active / Standby + Telemetry Source
    let psStatus = isStandby ? "PS-DOWN" : "PS-ACTIVE"
    let psCol = fgDesaturatePS(isStandby ? pal.slateMuted : pal.opticMint, psFactor)
    canvas.drawText(
        text: info.label,
        x: rect.maxX - mWx(m, 2.0),
        y: cy,
        size: mSp(m, 10.0),
        weight: DashFontWeight.bold,
        color: withAlpha(fgDesaturatePS(info.color, psFactor), 0.92 * alpha),
        align: DashTextAlign.right
    )
    if rect.width >= 210.0 {
        let dotX = rect.maxX - mWx(m, 70.0)
        canvas.drawText(
            text: psStatus,
            x: dotX,
            y: cy,
            size: mSp(m, 9.8),
            weight: DashFontWeight.bold,
            color: withAlpha(psCol, 0.88 * alpha),
            align: DashTextAlign.right,
            kern: 0.6
        )
    }
}

// MARK: - HUD Module: Nuclear Core & Range / SEED NOS Deck (Strict Spec v3.3)

private func fgDrawLeftCoreDeck(
    canvas: DashCanvas,
    rect: DashRect,
    ctx: DashThemeContext,
    pal: FreedomPalette,
    accent: DashColor,
    psFactor: Double,
    alpha: Double,
    compact: Bool
) {
    if alpha <= 0.02 || rect.width < 76.0 || rect.height < 64.0 {
        return
    }
    let m = ctx.metrics
    let s = ctx.s
    let bat = ctx.battery
    let padX = mWx(m, 4.0)
    let x0 = rect.minX + padX
    let usableW = dMax(64.0, rect.width - padX * 2.0)

    // 1. Nuclear Core / Battery (strictly never leak phone battery when !bat.hasData)
    let topY = rect.minY + mHy(m, 8.0)
    let pctVal = bat.percent
    let batColor: DashColor
    if let p = pctVal {
        batColor = p <= 15 ? pal.wingRed : pal.vfinGold
    } else {
        batColor = pal.plasmaCyan
    }
    let cBat = fgDesaturatePS(batColor, psFactor)

    fgDrawNuclearCoreIcon(
        canvas: canvas,
        cx: x0 + mPx(m, 5.5), cy: topY, r: mPx(m, 5.0),
        color: cBat, alpha: alpha, lineW: mLine(m, 1.1)
    )
    canvas.drawText(
        text: bat.hasData ? (compact ? "核能 CORE" : "核能电池 NUCLEAR") : "电源 CORE",
        x: x0 + mPx(m, 14.0),
        y: topY,
        size: mSp(m, compact ? 8.8 : 9.6),
        weight: DashFontWeight.bold,
        color: withAlpha(pal.textSub, 0.86 * alpha),
        align: DashTextAlign.left
    )

    let bigY = topY + mHy(m, compact ? 22.0 : 26.0)
    let batMainStr: String
    let batUnitStr: String
    if let p = pctVal {
        batMainStr = "\(p)"
        batUnitStr = "%"
    } else {
        if let vt = bat.voltageText {
            batMainStr = vt
            batUnitStr = ""
        } else {
            batMainStr = "--"
            batUnitStr = ""
        }
    }

    let numSz = mSp(m, compact ? 27.0 : 34.0)
    canvas.drawText(
        text: batMainStr,
        x: x0,
        y: bigY,
        size: numSz,
        weight: DashFontWeight.heavy,
        color: withAlpha(cBat, 0.96 * alpha),
        align: DashTextAlign.left,
        monoDigits: true,
        glowColor: withAlpha(cBat, 0.30 * alpha)
    )
    if strLen(batUnitStr) > 0 {
        let unitX = x0 + numSz * (strLen(batMainStr) >= 3 ? 1.88 : (strLen(batMainStr) == 2 ? 1.28 : 0.72))
        canvas.drawText(
            text: batUnitStr,
            x: unitX,
            y: bigY + mHy(m, 4.0),
            size: mSp(m, compact ? 12.5 : 15.0),
            weight: DashFontWeight.bold,
            color: withAlpha(cBat, 0.84 * alpha),
            align: DashTextAlign.left
        )
    }
    if pctVal != nil {
        if let vt = bat.voltageText {
            canvas.drawText(
                text: vt,
                x: x0 + usableW,
                y: bigY + mHy(m, 4.0),
                size: mSp(m, compact ? 9.5 : 10.5),
                weight: DashFontWeight.bold,
                color: withAlpha(pal.plasmaCyan, 0.86 * alpha),
                align: DashTextAlign.right,
                monoDigits: true
            )
        }
    }

    // 10-cell precision rectangular Gundam armor charge bar (no slanted EVA wedges)
    let barY = bigY + mHy(m, compact ? 17.0 : 21.0)
    let barH = mHy(m, compact ? 8.0 : 10.0)
    let cells = 10
    let gap = mWx(m, 2.2)
    let cellW = dMax(2.5, (usableW - gap * toDouble(cells - 1)) / toDouble(cells))
    let exactBat = dClamp(ctx.fx.batFrac, 0.0, 1.0) * toDouble(cells)
    let barLitCol = fgDesaturatePS(
        ctx.fx.batFrac <= 0.16 ? pal.wingRed : (ctx.fx.batFrac <= 0.30 ? pal.vfinGold : pal.opticMint),
        psFactor
    )
    for i in 0..<cells {
        let cx = x0 + toDouble(i) * (cellW + gap)
        let fill = dClamp(exactBat - toDouble(i), 0.0, 1.0)
        let rCell = DashRect(x: cx, y: barY, width: cellW, height: barH)
        if fill > 0.04 {
            canvas.fillRect(rect: rCell, color: withAlpha(barLitCol, (0.36 + 0.64 * fill) * alpha))
        } else {
            canvas.fillRect(rect: rCell, color: rgba(255.0, 255.0, 255.0, 0.10 * alpha))
        }
    }

    // 2. Range / Trip Readout with Vernier Thruster Icon
    let rngY = barY + barH + mHy(m, compact ? 16.0 : 20.0)
    fgDrawVernierIcon(
        canvas: canvas,
        cx: x0 + mPx(m, 5.0), cy: rngY, r: mPx(m, 4.8),
        color: fgDesaturatePS(pal.plasmaCyan, psFactor), alpha: alpha, lineW: mLine(m, 1.1)
    )
    let rngLabel: String
    let rngVal: String
    if let rng = s.vehicleRangeKm {
        rngLabel = "续航"
        rngVal = "\(fmt0(dMax(0.0, rng))) km"
    } else {
        rngLabel = "里程"
        rngVal = "\(fmt1(dMax(0.0, s.displayedTripDistanceKm))) km"
    }
    canvas.drawText(
        text: rngLabel,
        x: x0 + mPx(m, 14.0),
        y: rngY,
        size: mSp(m, compact ? 9.8 : 11.0),
        weight: DashFontWeight.bold,
        color: withAlpha(pal.textSub, 0.82 * alpha),
        align: DashTextAlign.left
    )
    canvas.drawText(
        text: rngVal,
        x: x0 + usableW,
        y: rngY,
        size: mSp(m, compact ? 12.8 : 15.0),
        weight: DashFontWeight.heavy,
        color: withAlpha(pal.armorWhite, 0.96 * alpha),
        align: DashTextAlign.right,
        monoDigits: true
    )

    // 3. SEED NOS Charge Tank (when available) OR Peak/Avg Speed
    let nosY = rngY + mHy(m, compact ? 20.0 : 24.0)
    if nosY + mHy(m, 14.0) <= rect.maxY + mHy(m, 6.0) {
        if hasNitroTankWidget(s: s) {
            let nosOpen = s.nitro.isOpen
            let nosHigh = nosOpen && (s.nitro.isActive || s.nitro.levelPercent >= 99.5)
            let nosCol = fgDesaturatePS(nosOpen ? (nosHigh ? pal.plasmaCyan : pal.seedViolet) : pal.slateMuted, psFactor)
            fgDrawSeedCrystalIcon(
                canvas: canvas,
                cx: x0 + mPx(m, 5.0), cy: nosY, r: mPx(m, 5.0),
                color: nosCol, highlight: nosHigh, alpha: alpha, lineW: mLine(m, 1.0)
            )
            canvas.drawText(
                text: "SEED",
                x: x0 + mPx(m, 14.0),
                y: nosY,
                size: mSp(m, compact ? 9.2 : 10.2),
                weight: DashFontWeight.bold,
                color: withAlpha(nosCol, 0.94 * alpha),
                align: DashTextAlign.left
            )
            canvas.drawText(
                text: "\(iClamp(roundInt(s.nitro.levelPercent), 0, 100))%",
                x: x0 + usableW,
                y: nosY,
                size: mSp(m, compact ? 12.0 : 13.5),
                weight: DashFontWeight.heavy,
                color: withAlpha(nosOpen ? pal.armorWhite : pal.slateMuted, 0.94 * alpha),
                align: DashTextAlign.right,
                monoDigits: true
            )
            let nBarY = nosY + mHy(m, 10.0)
            let nBarH = mHy(m, 6.0)
            let exactNos = dClamp(s.nitro.levelPercent / 100.0, 0.0, 1.0) * toDouble(cells)
            for i in 0..<cells {
                let cx = x0 + toDouble(i) * (cellW + gap)
                let fill = dClamp(exactNos - toDouble(i), 0.0, 1.0)
                let rCell = DashRect(x: cx, y: nBarY, width: cellW, height: nBarH)
                if fill > 0.04 {
                    let t = toDouble(i + 1) / toDouble(cells)
                    let segC = fgDesaturatePS(nosOpen ? mixColor(pal.seedViolet, pal.plasmaCyan, t) : pal.slateMuted, psFactor)
                    canvas.fillRect(rect: rCell, color: withAlpha(segC, (0.36 + 0.64 * fill) * alpha))
                } else {
                    canvas.fillRect(rect: rCell, color: rgba(255.0, 255.0, 255.0, 0.09 * alpha))
                }
            }
        } else {
            fgDrawSeedCrystalIcon(
                canvas: canvas,
                cx: x0 + mPx(m, 5.0), cy: nosY, r: mPx(m, 4.6),
                color: fgDesaturatePS(accent, psFactor), highlight: false, alpha: alpha * 0.85, lineW: mLine(m, 1.0)
            )
            canvas.drawText(
                text: "极速",
                x: x0 + mPx(m, 14.0),
                y: nosY,
                size: mSp(m, compact ? 9.5 : 10.2),
                weight: DashFontWeight.bold,
                color: withAlpha(pal.textSub, 0.80 * alpha),
                align: DashTextAlign.left
            )
            canvas.drawText(
                text: "\(fmt1(dMax(0.0, s.maxSpeedKmh)))",
                x: x0 + usableW,
                y: nosY,
                size: mSp(m, compact ? 12.2 : 13.5),
                weight: DashFontWeight.heavy,
                color: withAlpha(fgDesaturatePS(pal.vfinGold, psFactor), 0.94 * alpha),
                align: DashTextAlign.right,
                monoDigits: true
            )
            let avgY = nosY + mHy(m, 15.0)
            if avgY + mHy(m, 6.0) <= rect.maxY + mHy(m, 6.0) {
                canvas.drawText(
                    text: "均速",
                    x: x0 + mPx(m, 14.0),
                    y: avgY,
                    size: mSp(m, compact ? 9.5 : 10.2),
                    weight: DashFontWeight.bold,
                    color: withAlpha(pal.textSub, 0.72 * alpha),
                    align: DashTextAlign.left
                )
                canvas.drawText(
                    text: "\(fmt1(dMax(0.0, s.avgSpeedKmh)))",
                    x: x0 + usableW,
                    y: avgY,
                    size: mSp(m, compact ? 12.0 : 13.0),
                    weight: DashFontWeight.bold,
                    color: withAlpha(pal.plasmaCyan, 0.90 * alpha),
                    align: DashTextAlign.right,
                    monoDigits: true
                )
            }
        }
    }
}

// MARK: - HUD Module: Primary Mecha Flight Speedometer (ChakraPetch-Bold + SEED Optical Speed Caliper)

private func fgDrawHeroSpeedometer(
    canvas: DashCanvas,
    rect: DashRect,
    ctx: DashThemeContext,
    pal: FreedomPalette,
    accent: DashColor,
    overdriveMix: Double,
    psFactor: Double,
    alpha: Double,
    compactMode: Bool
) {
    if alpha <= 0.02 || rect.width < 74.0 || rect.height < 60.0 {
        return
    }
    let m = ctx.metrics
    let speedInt = iClamp(roundInt(dMax(0.0, ctx.s.speedKmh)), 0, 999)
    let speedStr = "\(speedInt)"
    let digits = strLen(speedStr)
    let leadZeros = digits == 1 ? "00" : (digits == 2 ? "0" : "")

    // Subtle dark readability backing glow (keeps ChakraPetch numerals razor sharp without boxing)
    canvas.drawRadialGradient(
        cx: rect.midX, cy: rect.midY,
        radius: dMax(rect.width, rect.height) * 0.62,
        colors: [
            rgba(4.0, 10.0, 24.0, 0.52 * alpha),
            rgba(4.0, 10.0, 24.0, 0.0)
        ],
        locations: [0.0, 1.0]
    )

    // Left-edge Gundam SEED Optical Velocity Caliper Bracket & Live Speed Bar
    let barX = rect.minX + mWx(m, 4.0)
    let barTop = rect.minY + rect.height * 0.14
    let barBot = rect.maxY - rect.height * 0.14
    let barH = dMax(24.0, barBot - barTop)
    let speedFrac = dClamp(ctx.fx.speedFrac, 0.0, 1.0)
    let calCol = fgDesaturatePS(
        overdriveMix > 0.35 ? pal.wingRed : (speedFrac > 0.72 ? pal.vfinGold : accent),
        psFactor
    )

    canvas.drawLine(x1: barX, y1: barTop, x2: barX, y2: barBot, color: rgba(255.0, 255.0, 255.0, 0.16 * alpha), width: mLine(m, 2.2))
    let litH = barH * speedFrac
    if litH > 1.5 {
        canvas.drawLine(
            x1: barX, y1: barBot, x2: barX, y2: barBot - litH,
            color: withAlpha(calCol, 0.94 * alpha), width: mLine(m, 3.0), cap: DashLineCap.butt
        )
    }
    // Caliper horizontal graduation ticks (6 steps)
    for i in 0...5 {
        let ty = barBot - barH * (toDouble(i) / 5.0)
        let isMaj = (i == 0 || i == 5 || i == 3)
        canvas.drawLine(
            x1: barX + mWx(m, 2.0), y1: ty,
            x2: barX + mWx(m, isMaj ? 9.0 : 5.5), y2: ty,
            color: withAlpha(isMaj ? calCol : pal.textSub, (isMaj ? 0.85 : 0.42) * alpha),
            width: mLine(m, isMaj ? 1.4 : 1.0)
        )
    }

    // Top micro avionics header (`VELOCITY // X10A`)
    let topTagY = rect.minY + mHy(m, compactMode ? 12.0 : 18.0)
    canvas.drawText(
        text: overdriveMix > 0.4 ? "FULL BURST VELOCITY" : "VELOCITY // X10A",
        x: rect.midX + mWx(m, 4.0),
        y: topTagY,
        size: mSp(m, compactMode ? 8.8 : 10.2),
        weight: DashFontWeight.bold,
        color: withAlpha(fgDesaturatePS(mixColor(pal.plasmaCyan, pal.vfinGold, overdriveMix), psFactor), 0.86 * alpha),
        align: DashTextAlign.center,
        kern: 1.2
    )

    // Colossal ChakraPetch-Bold 3-Digit Speedometer (sharp mecha chamfer numerals!)
    let maxFontByH = rect.height * (compactMode ? 0.54 : 0.56)
    let maxFontByW = rect.width * (compactMode ? 0.46 : 0.45)
    let speedSize = dClamp(dMin(maxFontByH, maxFontByW), mSp(m, 44.0), mSp(m, 128.0))
    let speedY = rect.minY + rect.height * 0.52

    let charAdv = speedSize * 0.58
    let rightAnchorX = rect.midX + charAdv * 1.48 + mWx(m, 4.0)

    if strLen(leadZeros) > 0 {
        let ghostRightX = rightAnchorX - toDouble(digits) * charAdv
        canvas.drawText(
            text: leadZeros,
            x: ghostRightX,
            y: speedY,
            size: speedSize,
            weight: DashFontWeight.heavy,
            color: withAlpha(pal.armorWhite, (0.11 + 0.04 * overdriveMix) * alpha),
            align: DashTextAlign.right,
            monoDigits: true,
            skew: -0.08,
            kern: -1.0
        )
    }

    let coreGlow = fgDesaturatePS(mixColor(accent, pal.wingRed, overdriveMix * 0.80), psFactor)
    let numColor = mixColor(pal.armorWhite, rgba(255.0, 246.0, 232.0), overdriveMix * 0.55)
    canvas.drawText(
        text: speedStr,
        x: rightAnchorX,
        y: speedY,
        size: speedSize,
        weight: DashFontWeight.heavy,
        color: withAlpha(numColor, 0.98 * alpha),
        align: DashTextAlign.right,
        monoDigits: true,
        glowColor: withAlpha(coreGlow, (0.40 + 0.36 * overdriveMix) * alpha),
        skew: -0.08,
        kern: -1.0
    )

    // Bottom unit bar: `KM/H` + `时速` + horizontal precision accent rule
    let unitY = dMin(rect.maxY - mHy(m, 10.0), speedY + speedSize * 0.50 + mHy(m, 8.0))
    let unitSz = mSp(m, compactMode ? 12.0 : 14.0)
    canvas.drawText(
        text: "KM/H",
        x: rect.midX - mWx(m, 2.0),
        y: unitY,
        size: unitSz,
        weight: DashFontWeight.heavy,
        color: withAlpha(pal.armorWhite, 0.92 * alpha),
        align: DashTextAlign.right,
        kern: 1.2
    )
    canvas.drawText(
        text: "时速",
        x: rect.midX + mWx(m, 8.0),
        y: unitY,
        size: unitSz * 0.86,
        weight: DashFontWeight.bold,
        color: withAlpha(calCol, 0.92 * alpha),
        align: DashTextAlign.left
    )
}

// MARK: - HUD Module: Chamfered Rectangular ZAFT OS-MODE Badge (Zero Hexagons!)

private func fgDrawModePlateBadge(
    canvas: DashCanvas,
    rect: DashRect,
    domain: FreedomModeDomain,
    shiftPulse: Double,
    psFactor: Double,
    alpha: Double,
    m: DashScaleMetrics
) {
    if alpha <= 0.02 || rect.width < 46.0 || rect.height < 36.0 {
        return
    }
    let col = fgDesaturatePS(domain.primary, psFactor)
    let cut = mPx(m, 7.0)
    let pulseScale = 1.0 + 0.04 * shiftPulse
    let drawRect = DashRect(
        x: rect.midX - rect.width * 0.5 * pulseScale,
        y: rect.midY - rect.height * 0.5 * pulseScale,
        width: rect.width * pulseScale,
        height: rect.height * pulseScale
    )

    fgDrawSeedDoubleFrame(
        canvas: canvas,
        rect: drawRect,
        fillCol: mixColor(rgba(10.0, 20.0, 48.0, 0.84), withAlpha(col, 0.30), 0.25 + 0.35 * shiftPulse),
        outerCol: col,
        innerCol: lightenColor(col, 0.36),
        cut: cut,
        lineW: mLine(m, 1.3),
        alpha: alpha
    )

    // Left vertical mode status bar inside the plate
    let barW = mWx(m, 3.5)
    canvas.fillRect(
        rect: DashRect(x: drawRect.minX + mWx(m, 5.5), y: drawRect.minY + mHy(m, 6.0), width: barW, height: dMax(8.0, drawRect.height - mHy(m, 12.0))),
        color: withAlpha(col, 0.92 * alpha)
    )

    let isWide = drawRect.width >= drawRect.height * 1.45
    if isWide {
        // Horizontal plate (Ninebot keepout Mid Command Deck): Gear letter on left + OS code & tag on right
        let letterX = drawRect.minX + drawRect.width * 0.30
        let letterSz = dClamp(drawRect.height * 0.64, mSp(m, 20.0), mSp(m, 34.0))
        canvas.drawText(
            text: domain.key,
            x: letterX,
            y: drawRect.midY,
            size: letterSz,
            weight: DashFontWeight.heavy,
            color: withAlpha(lightenColor(col, 0.28), 0.98 * alpha),
            align: DashTextAlign.center,
            glowColor: withAlpha(col, 0.45 * alpha)
        )
        let infoX = drawRect.minX + drawRect.width * 0.50
        canvas.drawText(
            text: domain.code,
            x: infoX,
            y: drawRect.midY - mHy(m, 9.0),
            size: mSp(m, 8.8),
            weight: DashFontWeight.bold,
            color: withAlpha(col, 0.92 * alpha),
            align: DashTextAlign.left,
            monoDigits: true
        )
        canvas.drawText(
            text: domain.englishTag,
            x: infoX,
            y: drawRect.midY + mHy(m, 7.0),
            size: mSp(m, 10.0),
            weight: DashFontWeight.heavy,
            color: withAlpha(rgba(242.0, 248.0, 255.0), 0.94 * alpha),
            align: DashTextAlign.left
        )
    } else {
        // Vertical plate (Full-Width Right Column): OS code top, large gear key center, tag bottom
        canvas.drawText(
            text: domain.code,
            x: drawRect.midX,
            y: drawRect.minY + mHy(m, 11.0),
            size: mSp(m, 8.8),
            weight: DashFontWeight.bold,
            color: withAlpha(col, 0.90 * alpha),
            align: DashTextAlign.center,
            monoDigits: true
        )
        let letterSz = dClamp(drawRect.height * 0.46, mSp(m, 22.0), mSp(m, 40.0))
        canvas.drawText(
            text: domain.key,
            x: drawRect.midX,
            y: drawRect.midY + mHy(m, 1.0),
            size: letterSz,
            weight: DashFontWeight.heavy,
            color: withAlpha(lightenColor(col, 0.30), 0.98 * alpha),
            align: DashTextAlign.center,
            glowColor: withAlpha(col, 0.48 * alpha)
        )
        canvas.drawText(
            text: domain.englishTag,
            x: drawRect.midX,
            y: drawRect.maxY - mHy(m, 10.0),
            size: mSp(m, 8.8),
            weight: DashFontWeight.bold,
            color: withAlpha(rgba(242.0, 248.0, 255.0), 0.92 * alpha),
            align: DashTextAlign.center
        )
    }
}

// MARK: - HUD Module: Stepped Hyper-Deuterion Reactor Bar (Horizontal & Vertical)

private func fgDrawReactorBarHorizontal(
    canvas: DashCanvas,
    rect: DashRect,
    outFrac: Double,
    regenFrac: Double,
    holdFrac: Double,
    pal: FreedomPalette,
    psFactor: Double,
    alpha: Double,
    m: DashScaleMetrics
) {
    if alpha <= 0.02 || rect.width < 60.0 || rect.height < 22.0 {
        return
    }
    let headerY = rect.minY + mHy(m, 6.0)
    canvas.drawText(
        text: "HYPER-DEUTERION REACTOR",
        x: rect.minX,
        y: headerY,
        size: mSp(m, 8.8),
        weight: DashFontWeight.bold,
        color: withAlpha(fgDesaturatePS(pal.plasmaCyan, psFactor), 0.86 * alpha),
        align: DashTextAlign.left,
        kern: 0.8
    )
    canvas.drawText(
        text: regenFrac > 0.04 ? "CHG // 动能回充" : "OUT // 核能推进",
        x: rect.maxX,
        y: headerY,
        size: mSp(m, 8.8),
        weight: DashFontWeight.bold,
        color: withAlpha(fgDesaturatePS(regenFrac > 0.04 ? pal.opticMint : pal.vfinGold, psFactor), 0.88 * alpha),
        align: DashTextAlign.right
    )

    let barY = headerY + mHy(m, 10.0)
    let barH = dClamp(rect.maxY - barY - mHy(m, 4.0), mHy(m, 12.0), mHy(m, 22.0))
    let totalSegs = 24
    let regenSegs = 5
    let outSegs = totalSegs - regenSegs
    let gap = mWx(m, 2.5)
    let segW = dMax(3.0, (rect.width - gap * toDouble(totalSegs - 1)) / toDouble(totalSegs))

    let exactRegen = dClamp(regenFrac, 0.0, 1.0) * toDouble(regenSegs)
    let exactOut = dClamp(outFrac, 0.0, 1.0) * toDouble(outSegs)
    let holdIdx = iClamp(roundInt(dClamp(holdFrac, 0.0, 1.0) * toDouble(outSegs)) - 1, -1, outSegs - 1)

    for i in 0..<totalSegs {
        let sx = rect.minX + toDouble(i) * (segW + gap)
        let isRegenSide = (i < regenSegs)
        let stepH = isRegenSide
            ? barH * (0.64 + 0.36 * (toDouble(i + 1) / toDouble(regenSegs)))
            : barH * (0.68 + 0.32 * (toDouble(i - regenSegs + 1) / toDouble(outSegs)))
        let sy = barY + (barH - stepH)
        let rSeg = DashRect(x: sx, y: sy, width: segW, height: stepH)

        if isRegenSide {
            let revIdx = regenSegs - 1 - i
            let fill = dClamp(exactRegen - toDouble(revIdx), 0.0, 1.0)
            if fill > 0.04 {
                canvas.fillRect(rect: rSeg, color: withAlpha(fgDesaturatePS(pal.opticMint, psFactor), (0.40 + 0.60 * fill) * alpha))
            } else {
                canvas.fillRect(rect: rSeg, color: rgba(48.0, 244.0, 168.0, 0.12 * alpha))
            }
        } else {
            let outIdx = i - regenSegs
            let t = toDouble(outIdx + 1) / toDouble(outSegs)
            let rawCol: DashColor
            if t > 0.80 {
                rawCol = pal.wingRed
            } else if t > 0.56 {
                rawCol = pal.vfinGold
            } else {
                rawCol = mixColor(pal.royalBlue, pal.plasmaCyan, t / 0.56)
            }
            let segCol = fgDesaturatePS(rawCol, psFactor)
            let fill = dClamp(exactOut - toDouble(outIdx), 0.0, 1.0)
            if fill > 0.04 {
                canvas.fillRect(rect: rSeg, color: withAlpha(segCol, (0.40 + 0.60 * fill) * alpha))
            } else if outIdx == holdIdx && holdFrac > 0.08 {
                canvas.fillRect(rect: rSeg, color: withAlpha(pal.armorWhite, 0.82 * alpha))
            } else {
                canvas.fillRect(rect: rSeg, color: rgba(255.0, 255.0, 255.0, 0.09 * alpha))
            }
        }
    }

    // Precision divider tick between Regen & Output
    let zeroX = rect.minX + toDouble(regenSegs) * (segW + gap) - gap * 0.5
    canvas.drawLine(
        x1: zeroX, y1: barY - mHy(m, 2.0),
        x2: zeroX, y2: barY + barH + mHy(m, 2.0),
        color: withAlpha(pal.armorWhite, 0.78 * alpha), width: mLine(m, 1.4)
    )
}

private func fgDrawReactorColumnVertical(
    canvas: DashCanvas,
    rect: DashRect,
    outFrac: Double,
    regenFrac: Double,
    holdFrac: Double,
    pal: FreedomPalette,
    psFactor: Double,
    alpha: Double,
    m: DashScaleMetrics
) {
    if alpha <= 0.02 || rect.width < 12.0 || rect.height < 60.0 {
        return
    }
    let totalSegs = 22
    let regenSegs = 5
    let outSegs = totalSegs - regenSegs
    let gap = mHy(m, 2.4)
    let segH = dMax(3.0, (rect.height - gap * toDouble(totalSegs - 1)) / toDouble(totalSegs))

    let exactRegen = dClamp(regenFrac, 0.0, 1.0) * toDouble(regenSegs)
    let exactOut = dClamp(outFrac, 0.0, 1.0) * toDouble(outSegs)
    let holdIdx = iClamp(roundInt(dClamp(holdFrac, 0.0, 1.0) * toDouble(outSegs)) - 1, -1, outSegs - 1)

    for i in 0..<totalSegs {
        // Bottom -> Top
        let sy = rect.maxY - segH - toDouble(i) * (segH + gap)
        let rSeg = DashRect(x: rect.minX, y: sy, width: rect.width, height: segH)
        if i < regenSegs {
            let revIdx = regenSegs - 1 - i
            let fill = dClamp(exactRegen - toDouble(revIdx), 0.0, 1.0)
            if fill > 0.04 {
                canvas.fillRect(rect: rSeg, color: withAlpha(fgDesaturatePS(pal.opticMint, psFactor), (0.40 + 0.60 * fill) * alpha))
            } else {
                canvas.fillRect(rect: rSeg, color: rgba(48.0, 244.0, 168.0, 0.13 * alpha))
            }
        } else {
            let outIdx = i - regenSegs
            let t = toDouble(outIdx + 1) / toDouble(outSegs)
            let rawCol = t > 0.80 ? pal.wingRed : (t > 0.56 ? pal.vfinGold : mixColor(pal.royalBlue, pal.plasmaCyan, t / 0.56))
            let segCol = fgDesaturatePS(rawCol, psFactor)
            let fill = dClamp(exactOut - toDouble(outIdx), 0.0, 1.0)
            if fill > 0.04 {
                canvas.fillRect(rect: rSeg, color: withAlpha(segCol, (0.42 + 0.58 * fill) * alpha))
            } else if outIdx == holdIdx && holdFrac > 0.08 {
                canvas.fillRect(rect: rSeg, color: withAlpha(pal.armorWhite, 0.85 * alpha))
            } else {
                canvas.fillRect(rect: rSeg, color: rgba(255.0, 255.0, 255.0, 0.09 * alpha))
            }
        }
    }

    let zeroY = rect.maxY - toDouble(regenSegs) * (segH + gap) + gap * 0.5
    canvas.drawLine(
        x1: rect.minX - mWx(m, 3.0), y1: zeroY,
        x2: rect.maxX + mWx(m, 3.0), y2: zeroY,
        color: withAlpha(pal.armorWhite, 0.80 * alpha), width: mLine(m, 1.4)
    )
}

// MARK: - HUD Module: Power / G-Force Readout

private func fgDrawPowerReadoutCompact(
    canvas: DashCanvas,
    rect: DashRect,
    ctx: DashThemeContext,
    pal: FreedomPalette,
    psFactor: Double,
    alpha: Double,
    align: DashTextAlign
) {
    if alpha <= 0.02 || rect.width < 56.0 {
        return
    }
    let m = ctx.metrics
    let s = ctx.s
    let hasP = ctx.signals.hasPower
    let ax = align == DashTextAlign.center ? rect.midX : (align == DashTextAlign.right ? rect.maxX : rect.minX)
    let valSz = dClamp(rect.height * 0.40, mSp(m, 17.0), mSp(m, 26.0))
    let centerY = rect.midY
    let topY = dMax(rect.minY + mHy(m, 5.0), centerY - valSz * 0.72 - mHy(m, 6.0))
    let botY = dMin(rect.maxY - mHy(m, 5.0), centerY + valSz * 0.68 + mHy(m, 6.0))

    if hasP {
        let w = s.vehiclePowerWatts ?? ctx.fx.lastValidPowerWatts
        let isReg = w < -40.0
        let kw = w / 1000.0
        let valStr = fmt1(kw)
        let peakKw = dMax(s.peakPowerWatts, dMax(0.0, w)) / 1000.0
        let valCol = fgDesaturatePS(
            isReg ? pal.opticMint : (ctx.fx.loadOutFrac >= 0.78 ? pal.wingRed : pal.armorWhite),
            psFactor
        )
        let tagCol = fgDesaturatePS(isReg ? pal.opticMint : pal.vfinGold, psFactor)

        canvas.drawText(
            text: isReg ? "回充 CHG" : "输出 OUT",
            x: ax, y: topY,
            size: mSp(m, 9.0), weight: DashFontWeight.bold,
            color: withAlpha(tagCol, 0.90 * alpha), align: align
        )
        canvas.drawText(
            text: "\(valStr) kW",
            x: ax, y: centerY,
            size: valSz, weight: DashFontWeight.heavy,
            color: withAlpha(valCol, 0.98 * alpha), align: align,
            monoDigits: true,
            glowColor: withAlpha(isReg ? pal.opticMint : pal.plasmaCyan, 0.34 * alpha)
        )
        canvas.drawText(
            text: "PEAK \(fmt1(peakKw)) kW",
            x: ax, y: botY,
            size: mSp(m, 9.2), weight: DashFontWeight.bold,
            color: withAlpha(pal.textSub, 0.78 * alpha), align: align, monoDigits: true
        )
    } else {
        let g = s.longitudinalG
        let isBrk = g < -0.05
        let valStr = dAbs(g) < 0.03 ? "0.00" : fmtSigned2(g)
        let valCol = fgDesaturatePS(isBrk ? pal.opticMint : pal.armorWhite, psFactor)

        canvas.drawText(
            text: isBrk ? "减速 G-BRK" : "过载 G-ACC",
            x: ax, y: topY,
            size: mSp(m, 9.0), weight: DashFontWeight.bold,
            color: withAlpha(fgDesaturatePS(pal.plasmaCyan, psFactor), 0.90 * alpha), align: align
        )
        canvas.drawText(
            text: "\(valStr) G",
            x: ax, y: centerY,
            size: valSz * 0.94, weight: DashFontWeight.heavy,
            color: withAlpha(valCol, 0.98 * alpha), align: align,
            monoDigits: true,
            glowColor: withAlpha(pal.plasmaCyan, 0.30 * alpha)
        )
        canvas.drawText(
            text: "PEAK \(fmt2(ctx.fx.gPeak)) G",
            x: ax, y: botY,
            size: mSp(m, 9.2), weight: DashFontWeight.bold,
            color: withAlpha(pal.textSub, 0.78 * alpha), align: align, monoDigits: true
        )
    }
}

// MARK: - HUD Module: Bottom Telemetry Deck (Spec v3.3 TPMS + ZAFT Optical Compass Tape + TRIP)

private func fgDrawTireArmorBadge(
    canvas: DashCanvas,
    x: Double,
    cy: Double,
    tag: String,
    bar: Double?,
    tempC: Double?,
    pal: FreedomPalette,
    psFactor: Double,
    alpha: Double,
    m: DashScaleMetrics
) {
    let boxW = mWx(m, 20.0)
    let boxH = mHy(m, 26.0)
    let boxRect = DashRect(x: x, y: cy - boxH * 0.5, width: boxW, height: boxH)
    var warn = false
    var barStr = "--"
    if let b = bar {
        if b < 1.8 || b > 3.2 {
            warn = true
        }
        barStr = fmt1(b)
    }
    var tmpStr = "--°C"
    if let t = tempC {
        if t > 58.0 {
            warn = true
        }
        tmpStr = "\(fmt0(t))°C"
    }
    let frameCol = fgDesaturatePS(warn ? pal.wingRed : pal.vfinGold, psFactor)

    let boxPath = fgChamferRectPath(rect: boxRect, cut: mPx(m, 4.0))
    canvas.fillPath(path: boxPath, color: rgba(8.0, 16.0, 34.0, 0.78 * alpha))
    canvas.strokePath(path: boxPath, color: withAlpha(frameCol, 0.86 * alpha), lineWidth: mLine(m, 1.25))
    canvas.drawText(
        text: tag,
        x: boxRect.midX, y: boxRect.midY,
        size: mSp(m, 11.0), weight: DashFontWeight.heavy,
        color: withAlpha(frameCol, 0.96 * alpha), align: DashTextAlign.center
    )

    let tx = boxRect.maxX + mWx(m, 8.0)
    // Spec v3.3: TPMS pressure MUST use 16..19pt and omit "bar"
    canvas.drawText(
        text: barStr,
        x: tx, y: cy - mHy(m, 6.0),
        size: mSp(m, 17.0), weight: DashFontWeight.heavy,
        color: withAlpha(warn ? pal.wingRed : pal.armorWhite, 0.96 * alpha),
        align: DashTextAlign.left, monoDigits: true
    )
    canvas.drawText(
        text: tmpStr,
        x: tx, y: cy + mHy(m, 9.0),
        size: mSp(m, 9.8), weight: DashFontWeight.bold,
        color: withAlpha(pal.textSub, 0.80 * alpha),
        align: DashTextAlign.left, monoDigits: true
    )
}

/// Authentic ZAFT Cockpit Optical Azimuth & Heading Tape (replaces EVA sine-wave monitor!).
private func fgDrawZaftCompassTape(
    canvas: DashCanvas,
    rect: DashRect,
    ctx: DashThemeContext,
    pal: FreedomPalette,
    accent: DashColor,
    psFactor: Double,
    alpha: Double
) {
    if alpha <= 0.02 || rect.width < 80.0 || rect.height < 20.0 {
        return
    }
    let m = ctx.metrics
    let s = ctx.s
    let frameCol = fgDesaturatePS(accent, psFactor)
    let mintCol = fgDesaturatePS(pal.opticMint, psFactor)
    let goldCol = fgDesaturatePS(pal.vfinGold, psFactor)

    let frame = fgChamferRectPath(rect: rect, cut: mPx(m, 5.0))
    canvas.fillPath(path: frame, color: rgba(6.0, 14.0, 32.0, 0.78 * alpha))
    canvas.strokePath(path: frame, color: withAlpha(frameCol, 0.50 * alpha), lineWidth: mLine(m, 1.1))

    // Clip sliding heading tape neatly inside the frame
    canvas.save()
    canvas.clipRect(rect: rect.insetBy(dx: mWx(m, 3.0), dy: 1.0))

    let hdgRaw = dRem(s.headingDegrees, 360.0)
    let hdg = hdgRaw < 0.0 ? (hdgRaw + 360.0) : hdgRaw
    let pxPerDeg = rect.width / 120.0
    let baseDeg = floorInt(hdg / 15.0) * 15
    let tickBaseY = rect.maxY - mHy(m, 4.0)

    let hdgBoxW = mWx(m, 46.0)
    let hdgBoxH = mHy(m, 14.0)

    for step in -5...5 {
        let degVal = baseDeg + step * 15
        let diff = toDouble(degVal) - hdg
        let tx = rect.midX + diff * pxPerDeg
        if tx >= rect.minX - 10.0 && tx <= rect.maxX + 10.0 {
            let normDeg = ((degVal % 360) + 360) % 360
            let isCardinal = (normDeg % 90 == 0)
            let isInter = (normDeg % 45 == 0)
            let tickH = mHy(m, isCardinal ? 9.0 : (isInter ? 6.5 : 4.2))
            canvas.drawLine(
                x1: tx, y1: tickBaseY - tickH, x2: tx, y2: tickBaseY,
                color: withAlpha(isCardinal ? goldCol : mintCol, (isCardinal ? 0.90 : 0.45) * alpha),
                width: mLine(m, isCardinal ? 1.5 : 1.0)
            )
            // Keep cardinal/intercardinal text cleanly outside the central digital degree badge
            if isInter && dAbs(tx - rect.midX) >= hdgBoxW * 0.64 {
                let lbl: String
                if normDeg == 0 {
                    lbl = "N"
                } else if normDeg == 45 {
                    lbl = "NE"
                } else if normDeg == 90 {
                    lbl = "E"
                } else if normDeg == 135 {
                    lbl = "SE"
                } else if normDeg == 180 {
                    lbl = "S"
                } else if normDeg == 225 {
                    lbl = "SW"
                } else if normDeg == 270 {
                    lbl = "W"
                } else {
                    lbl = "NW"
                }
                canvas.drawText(
                    text: lbl,
                    x: tx, y: rect.minY + mHy(m, 9.5),
                    size: mSp(m, isCardinal ? 9.5 : 8.2),
                    weight: DashFontWeight.bold,
                    color: withAlpha(isCardinal ? pal.armorWhite : pal.textSub, (isCardinal ? 0.92 : 0.72) * alpha),
                    align: DashTextAlign.center
                )
            }
        }
    }

    // Center optical caret + digital heading badge
    let caret = DashPath()
    let cw = mWx(m, 4.2)
    let ch = mHy(m, 4.5)
    caret.moveTo(rect.midX - cw, rect.minY + 1.5)
    caret.lineTo(rect.midX + cw, rect.minY + 1.5)
    caret.lineTo(rect.midX, rect.minY + 1.5 + ch)
    caret.close()
    canvas.fillPath(path: caret, color: withAlpha(goldCol, 0.96 * alpha))

    let hdgBox = DashRect(x: rect.midX - hdgBoxW * 0.5, y: rect.midY - hdgBoxH * 0.5 + mHy(m, 1.0), width: hdgBoxW, height: hdgBoxH)
    canvas.fillRect(rect: hdgBox, color: rgba(6.0, 14.0, 32.0, 0.92 * alpha))
    canvas.strokePath(path: fgChamferRectPath(rect: hdgBox, cut: 2.5), color: withAlpha(mintCol, 0.72 * alpha), lineWidth: 1.0)
    canvas.drawText(
        text: "\(fmtDeg3(hdg))°",
        x: rect.midX, y: rect.midY,
        size: mSp(m, 9.5), weight: DashFontWeight.heavy,
        color: withAlpha(mintCol, 0.96 * alpha), align: DashTextAlign.center, monoDigits: true
    )

    canvas.restore()
}

private func fgDrawBottomDeck(
    canvas: DashCanvas,
    rect: DashRect,
    ctx: DashThemeContext,
    pal: FreedomPalette,
    accent: DashColor,
    psFactor: Double,
    alpha: Double
) {
    if alpha <= 0.02 || rect.width < 120.0 || rect.height < 26.0 {
        return
    }
    let m = ctx.metrics
    let s = ctx.s
    let cy = rect.midY

    // Left Zone: Armor TPMS badges (or clean GPS fallback Max/Avg when no TPMS)
    if ctx.fx.tireMix > 0.05 {
        let t = ctx.effectiveTires
        let tAlpha = alpha * dClamp(ctx.fx.tireMix, 0.0, 1.0)
        fgDrawTireArmorBadge(
            canvas: canvas, x: rect.minX, cy: cy, tag: "前",
            bar: t.frontPressureBar, tempC: t.frontTemperatureC,
            pal: pal, psFactor: psFactor, alpha: tAlpha, m: m
        )
        fgDrawTireArmorBadge(
            canvas: canvas, x: rect.minX + mWx(m, 108.0), cy: cy, tag: "后",
            bar: t.rearPressureBar, tempC: t.rearTemperatureC,
            pal: pal, psFactor: psFactor, alpha: tAlpha, m: m
        )
    } else {
        let slot1 = resolveMetricSlot(blePrimary: MetricKind.maxSpeed, gpsFallback: MetricKind.maxSpeed, ctx: ctx, pal: fgToDashPalette(pal, accent: accent))
        let slot2 = resolveMetricSlot(blePrimary: MetricKind.avgSpeed, gpsFallback: MetricKind.avgSpeed, ctx: ctx, pal: fgToDashPalette(pal, accent: accent))
        canvas.drawText(
            text: slot1.label, x: rect.minX, y: cy - mHy(m, 7.5),
            size: mSp(m, 9.0), weight: DashFontWeight.bold, color: withAlpha(pal.textSub, 0.78 * alpha), align: DashTextAlign.left
        )
        canvas.drawText(
            text: "\(slot1.value) \(slot1.unit)", x: rect.minX, y: cy + mHy(m, 7.0),
            size: mSp(m, 12.8), weight: DashFontWeight.heavy, color: withAlpha(fgDesaturatePS(pal.vfinGold, psFactor), 0.94 * alpha), align: DashTextAlign.left, monoDigits: true
        )
        let x2 = rect.minX + mWx(m, 108.0)
        canvas.drawText(
            text: slot2.label, x: x2, y: cy - mHy(m, 7.5),
            size: mSp(m, 9.0), weight: DashFontWeight.bold, color: withAlpha(pal.textSub, 0.78 * alpha), align: DashTextAlign.left
        )
        canvas.drawText(
            text: "\(slot2.value) \(slot2.unit)", x: x2, y: cy + mHy(m, 7.0),
            size: mSp(m, 12.8), weight: DashFontWeight.heavy, color: withAlpha(fgDesaturatePS(pal.plasmaCyan, psFactor), 0.94 * alpha), align: DashTextAlign.left, monoDigits: true
        )
    }

    // Center Zone: ZAFT Optical Azimuth Compass Tape
    let tapeW = dClamp(rect.width * 0.28, mWx(m, 118.0), mWx(m, 236.0))
    let tapeH = dClamp(rect.height * 0.72, mHy(m, 22.0), mHy(m, 34.0))
    let tapeRect = DashRect(x: rect.midX - tapeW * 0.5, y: cy - tapeH * 0.5, width: tapeW, height: tapeH)
    fgDrawZaftCompassTape(
        canvas: canvas, rect: tapeRect, ctx: ctx, pal: pal, accent: accent, psFactor: psFactor, alpha: alpha
    )

    // Right Zone: Trip Distance + Duration (plus battery compact label when Nav hides Left Core Deck)
    let tripKm = fmt1(dMax(0.0, s.displayedTripDistanceKm))
    let isCompact = m.isCompactScreen || rect.width < 520.0
    if !isCompact {
        canvas.drawText(
            text: "TRIP",
            x: rect.maxX - mWx(m, 110.0),
            y: cy - mHy(m, 5.0),
            size: mSp(m, 9.2), weight: DashFontWeight.heavy,
            color: withAlpha(fgDesaturatePS(pal.vfinGold, psFactor), 0.84 * alpha),
            align: DashTextAlign.right
        )
    }
    canvas.drawText(
        text: isCompact ? "TRIP \(tripKm)km" : "\(tripKm) km",
        x: rect.maxX,
        y: cy - mHy(m, 6.0),
        size: mSp(m, isCompact ? 12.5 : 15.0),
        weight: DashFontWeight.heavy,
        color: withAlpha(pal.armorWhite, 0.96 * alpha),
        align: DashTextAlign.right, monoDigits: true
    )
    let subRight: String
    if ctx.fx.navMix > 0.35 && ctx.battery.hasData {
        subRight = "\(ctx.battery.compactLabel) · \(s.formattedDuration)"
    } else {
        subRight = "\(s.formattedDuration) · \(snapshotClockText(s))"
    }
    canvas.drawText(
        text: subRight,
        x: rect.maxX,
        y: cy + mHy(m, 9.0),
        size: mSp(m, 9.2), weight: DashFontWeight.bold,
        color: withAlpha(pal.textSub, 0.78 * alpha),
        align: DashTextAlign.right, monoDigits: true
    )
}

// MARK: - Tactical State Overlay 1: Full Burst Multi-Lock-On (Zero Zebra Stripes!)

private func fgDrawSeedTelemetryBar(
    canvas: DashCanvas,
    rect: DashRect,
    label: String,
    accentCol: DashColor,
    textCol: DashColor,
    scrollPhase: Double,
    alpha: Double,
    m: DashScaleMetrics
) {
    if alpha <= 0.02 || rect.width < 80.0 || rect.height < 14.0 {
        return
    }
    canvas.fillRect(rect: rect, color: rgba(10.0, 8.0, 24.0, 0.86 * alpha))
    let lw = mLine(m, 1.3)
    // Crisp aerospace double-hairline border
    canvas.drawLine(x1: rect.minX, y1: rect.minY + 1.0, x2: rect.maxX, y2: rect.minY + 1.0, color: withAlpha(accentCol, 0.92 * alpha), width: lw)
    canvas.drawLine(x1: rect.minX, y1: rect.maxY - 1.0, x2: rect.maxX, y2: rect.maxY - 1.0, color: withAlpha(accentCol, 0.92 * alpha), width: lw)

    // Subtle moving optical pulse pips on left & right wings of the bar
    let pipSpan = rect.width * 0.14
    for i in 0..<4 {
        let p = dRem(scrollPhase + toDouble(i) * 0.25, 1.0)
        let lx = rect.minX + mWx(m, 10.0) + p * pipSpan
        let rx = rect.maxX - mWx(m, 10.0) - p * pipSpan
        let pa = dClamp(p * (1.0 - p) * 4.0, 0.0, 1.0) * alpha
        canvas.fillRect(rect: DashRect(x: lx, y: rect.midY - 2.0, width: mWx(m, 6.0), height: 4.0), color: withAlpha(accentCol, 0.85 * pa))
        canvas.fillRect(rect: DashRect(x: rx - mWx(m, 6.0), y: rect.midY - 2.0, width: mWx(m, 6.0), height: 4.0), color: withAlpha(accentCol, 0.85 * pa))
    }

    canvas.drawText(
        text: label,
        x: rect.midX, y: rect.midY,
        size: dClamp(rect.height * 0.48, mSp(m, 9.5), mSp(m, 13.5)),
        weight: DashFontWeight.heavy,
        color: withAlpha(textCol, 0.96 * alpha),
        align: DashTextAlign.center,
        glowColor: withAlpha(accentCol, 0.42 * alpha),
        kern: 1.6
    )
}

private func fgDrawMultiLockTarget(
    canvas: DashCanvas,
    cx: Double,
    cy: Double,
    radius: Double,
    rotPhase: Double,
    label: String,
    labelLeft: Bool,
    ringCol: DashColor,
    crossCol: DashColor,
    alpha: Double,
    lineW: Double,
    fontSz: Double
) {
    if alpha <= 0.02 || radius < 8.0 {
        return
    }
    fgDrawSeedOpticalReticle(
        canvas: canvas, cx: cx, cy: cy, radius: radius,
        rotPhase: rotPhase, outerCol: ringCol, innerCol: lightenColor(ringCol, 0.30),
        crossCol: crossCol, alpha: alpha, lineW: lineW, detailed: false
    )
    let tx = labelLeft ? (cx - radius - 8.0) : (cx + radius + 8.0)
    canvas.drawText(
        text: label,
        x: tx, y: cy,
        size: fontSz, weight: DashFontWeight.bold,
        color: withAlpha(ringCol, 0.94 * alpha),
        align: labelLeft ? DashTextAlign.right : DashTextAlign.left,
        monoDigits: true
    )
}

private func fgDrawFullBurstOverlay(
    canvas: DashCanvas,
    workRect: DashRect,
    topBarBounds: DashRect,
    mechaCx: Double,
    mechaBodyH: Double,
    fx: FreedomFXState,
    pal: FreedomPalette,
    m: DashScaleMetrics
) {
    if fx.overdriveMix <= 0.04 {
        return
    }
    let a = smoothstep(fx.overdriveMix)

    // Sleek thin-rule aerospace alert bars (replacing header/bottom safely during Full Burst)
    fgDrawSeedTelemetryBar(
        canvas: canvas, rect: topBarBounds,
        label: "MULTI LOCK-ON // ZGMF-X10A FULL BURST",
        accentCol: pal.vfinGold, textCol: pal.vfinGold,
        scrollPhase: fx.scrollPhase, alpha: a * 0.96, m: m
    )

    let botH = dClamp(workRect.height * 0.068, mHy(m, 20.0), mHy(m, 28.0))
    let botBar = DashRect(x: workRect.minX + mWx(m, 12.0), y: workRect.maxY - botH - mHy(m, 2.0), width: workRect.width - mWx(m, 24.0), height: botH)
    fgDrawSeedTelemetryBar(
        canvas: canvas, rect: botBar,
        label: "M100 BALAENA + MMI-M15 XIPHIAS // HIGH OUTPUT",
        accentCol: pal.wingRed, textCol: pal.armorWhite,
        scrollPhase: dRem(1.0 - fx.scrollPhase, 1.0), alpha: a * 0.94, m: m
    )

    // 4 Circular SEED Multi-Lock-On Calipers:
    // Top pair symmetrically frames Freedom Gundam's head (zero collision with Left Core Deck!),
    // Bottom pair anchors cleanly in lower-left & lower-right corners where TPMS/TRIP yield.
    let r = mPx(m, 16.0)
    let lw = mLine(m, 1.4)
    let fz = mSp(m, 8.8)
    let topDx = dClamp(mechaBodyH * 0.54, mWx(m, 64.0), mWx(m, 124.0))
    let xT1 = dClamp(mechaCx - topDx, topBarBounds.minX + mWx(m, 190.0), topBarBounds.maxX - mWx(m, 130.0))
    let xT2 = dClamp(mechaCx + topDx, xT1 + mWx(m, 84.0), topBarBounds.maxX - mWx(m, 28.0))
    let xL = workRect.minX + mWx(m, 38.0)
    let yT = topBarBounds.maxY + mHy(m, 24.0)
    let yB = botBar.minY - mHy(m, 24.0)
    fgDrawMultiLockTarget(canvas: canvas, cx: xT1, cy: yT, radius: r, rotPhase: fx.lockPhase, label: "TGT 01", labelLeft: false, ringCol: pal.opticMint, crossCol: pal.wingRed, alpha: a * 0.90, lineW: lw, fontSz: fz)
    fgDrawMultiLockTarget(canvas: canvas, cx: xT2, cy: yT, radius: r, rotPhase: dRem(fx.lockPhase + 0.25, 1.0), label: "TGT 02", labelLeft: true, ringCol: pal.vfinGold, crossCol: pal.wingRed, alpha: a * 0.90, lineW: lw, fontSz: fz)
    fgDrawMultiLockTarget(canvas: canvas, cx: xL, cy: yB, radius: r, rotPhase: dRem(fx.lockPhase + 0.50, 1.0), label: "TGT 03", labelLeft: false, ringCol: pal.plasmaCyan, crossCol: pal.wingRed, alpha: a * 0.90, lineW: lw, fontSz: fz)
    fgDrawMultiLockTarget(canvas: canvas, cx: workRect.maxX - mWx(m, 38.0), cy: yB, radius: r, rotPhase: dRem(fx.lockPhase + 0.75, 1.0), label: "TGT 04", labelLeft: true, ringCol: pal.wingRed, crossCol: pal.vfinGold, alpha: a * 0.90, lineW: lw, fontSz: fz)
}

// MARK: - Tactical State Overlay 2: Gear Shift ZAFT Royal-Blue OS Sub-Monitor + Optical Pulse

private func fgDrawGearShiftOverlay(
    canvas: DashCanvas,
    safeRect: DashRect,
    mechaCx: Double,
    mechaCy: Double,
    ctx: DashThemeContext,
    pal: FreedomPalette
) {
    let elapsed = ctx.fx.gearShiftElapsedSec
    if elapsed < 0.0 || elapsed >= 0.95 {
        return
    }
    let m = ctx.metrics
    let targetDomain = fgResolveModeDomain(label: ctx.effectiveGear.label, speedKmh: ctx.s.speedKmh, hasGear: true)
    let prevLabel = strLen(ctx.fx.previousGearLabel) > 0 ? ctx.fx.previousGearLabel : "D"
    let inT = fgEaseOutQuart(dClamp(elapsed / 0.14, 0.0, 1.0))
    let outT = 1.0 - smoothstep(dClamp((elapsed - 0.66) / 0.29, 0.0, 1.0))
    let alpha = inT * outT
    if alpha <= 0.02 {
        return
    }

    // 1. Expanding SEED Notched Circular Lock Ring around Freedom Gundam
    let waveT = fgEaseOutCubic(dClamp(elapsed / 0.75, 0.0, 1.0))
    let waveR = dMin(safeRect.width, safeRect.height) * (0.18 + 0.62 * waveT)
    fgDrawSeedOpticalReticle(
        canvas: canvas, cx: mechaCx, cy: mechaCy, radius: waveR,
        rotPhase: waveT * 0.35, outerCol: targetDomain.primary, innerCol: pal.osYellow,
        crossCol: pal.osCrimson, alpha: alpha * (1.0 - waveT * 0.65),
        lineW: mLine(m, 1.8), detailed: false
    )

    // 2. Royal-Blue Translucent ZAFT OS Sub-Monitor anchored in lower command zone (keeps Speedometer & Gundam unobstructed!)
    let boxW = dClamp(safeRect.width * 0.56, mWx(m, 204.0), mWx(m, 312.0))
    let boxH = dClamp(safeRect.height * 0.28, mHy(m, 62.0), mHy(m, 86.0))
    let slideY = (1.0 - inT) * mHy(m, 14.0)
    let baseBoxY = dMin(safeRect.maxY - boxH - mHy(m, 6.0), safeRect.midY + safeRect.height * 0.17)
    let box = DashRect(x: safeRect.midX - boxW * 0.5, y: baseBoxY + slideY, width: boxW, height: boxH)

    fgDrawSeedDoubleFrame(
        canvas: canvas, rect: box,
        fillCol: withAlpha(pal.zaftBlue, 0.90),
        outerCol: pal.osYellow,
        innerCol: pal.plasmaCyan,
        cut: mPx(m, 7.0), lineW: mLine(m, 1.4), alpha: alpha
    )

    // Crisp top header strip
    let hdrH = mHy(m, 16.0)
    canvas.fillRect(
        rect: DashRect(x: box.minX + mWx(m, 6.0), y: box.minY + mHy(m, 4.0), width: box.width - mWx(m, 12.0), height: hdrH),
        color: withAlpha(pal.armorWhite, 0.92 * alpha)
    )
    canvas.drawText(
        text: "TACTICAL OS // MODE SHIFT",
        x: box.midX, y: box.minY + mHy(m, 4.0) + hdrH * 0.5,
        size: mSp(m, 9.2), weight: DashFontWeight.heavy,
        color: withAlpha(pal.osCrimson, 0.98 * alpha),
        align: DashTextAlign.center, kern: 1.2
    )

    // Gear transition `PREV >>> NEXT`
    let midY = box.minY + hdrH + (box.height - hdrH) * 0.43
    canvas.drawText(
        text: prevLabel,
        x: box.midX - mWx(m, 48.0), y: midY,
        size: mSp(m, 22.0), weight: DashFontWeight.bold,
        color: withAlpha(pal.armorWhite, 0.54 * alpha), align: DashTextAlign.center
    )
    canvas.drawText(
        text: ">>>",
        x: box.midX - mWx(m, 8.0), y: midY,
        size: mSp(m, 14.0), weight: DashFontWeight.heavy,
        color: withAlpha(pal.osYellow, 0.95 * alpha), align: DashTextAlign.center
    )
    canvas.drawText(
        text: targetDomain.key,
        x: box.midX + mWx(m, 42.0), y: midY,
        size: mSp(m, 29.0), weight: DashFontWeight.heavy,
        color: withAlpha(lightenColor(targetDomain.primary, 0.35), 0.98 * alpha),
        align: DashTextAlign.center,
        glowColor: withAlpha(targetDomain.primary, 0.62 * alpha)
    )

    canvas.drawText(
        text: "\(targetDomain.code) · \(targetDomain.englishTag) · \(targetDomain.chineseTag)",
        x: box.midX, y: box.maxY - mHy(m, 10.0),
        size: mSp(m, 9.5), weight: DashFontWeight.bold,
        color: withAlpha(pal.armorWhite, 0.92 * alpha),
        align: DashTextAlign.center, kern: 0.6
    )
}

// MARK: - Tactical State Overlay 3: Phase Shift Down Standby & Wake Optical Lock Strip

private func fgDrawStandbyAndSyncOverlay(
    canvas: DashCanvas,
    workRect: DashRect,
    safeUpperRect: DashRect,
    fx: FreedomFXState,
    pal: FreedomPalette,
    m: DashScaleMetrics
) {
    // 1. Phase Shift Armor Deactivated Standby Monitor (when vehicleMainPowerOn == false)
    if fx.standbyMix > 0.06 {
        let a = smoothstep(fx.standbyMix)
        let boxW = dClamp(safeUpperRect.width * 0.72, mWx(m, 230.0), mWx(m, 360.0))
        let boxH = dClamp(workRect.height * 0.24, mHy(m, 76.0), mHy(m, 108.0))
        let box = DashRect(x: safeUpperRect.midX - boxW * 0.5, y: workRect.midY - boxH * 0.5, width: boxW, height: boxH)

        fgDrawSeedDoubleFrame(
            canvas: canvas, rect: box,
            fillCol: rgba(14.0, 18.0, 28.0, 0.90),
            outerCol: pal.slateMuted, innerCol: pal.plasmaCyan,
            cut: mPx(m, 8.0), lineW: mLine(m, 1.3), alpha: a
        )
        canvas.drawText(
            text: "ZAFT HANGAR OS // STANDBY",
            x: box.midX, y: box.minY + mHy(m, 16.0),
            size: mSp(m, 9.5), weight: DashFontWeight.bold,
            color: withAlpha(pal.slateMuted, 0.92 * a), align: DashTextAlign.center, kern: 1.4
        )
        canvas.drawText(
            text: "PHASE SHIFT ARMOR: DEACTIVATED",
            x: box.midX, y: box.midY + mHy(m, 1.0),
            size: mSp(m, 14.5), weight: DashFontWeight.heavy,
            color: withAlpha(pal.armorWhite, 0.95 * a), align: DashTextAlign.center, kern: 0.8
        )
        canvas.drawText(
            text: "装甲待机 · 请开启车辆电源启动系统",
            x: box.midX, y: box.maxY - mHy(m, 15.0),
            size: mSp(m, 10.5), weight: DashFontWeight.bold,
            color: withAlpha(pal.plasmaCyan, 0.84 * a), align: DashTextAlign.center
        )
    }

    // 2. Non-Blocking Optical Sync Confirmation Strip after Boot / Launch (2.2s)
    if fx.syncBannerElapsed >= 0.0 && fx.syncBannerElapsed < 2.2 && !fx.bootActive && fx.standbyMix < 0.3 {
        let t = fx.syncBannerElapsed
        let inA = smoothstep(dClamp(t / 0.18, 0.0, 1.0))
        let outA = 1.0 - smoothstep(dClamp((t - 1.65) / 0.55, 0.0, 1.0))
        let a = inA * outA
        if a > 0.02 {
            let stripW = dClamp(safeUpperRect.width * 0.78, mWx(m, 220.0), mWx(m, 380.0))
            let stripH = mHy(m, 24.0)
            let strip = DashRect(x: safeUpperRect.midX - stripW * 0.5, y: workRect.minY + mHy(m, 30.0), width: stripW, height: stripH)
            fgDrawSeedDoubleFrame(
                canvas: canvas, rect: strip,
                fillCol: withAlpha(pal.zaftBlue, 0.86),
                outerCol: pal.opticMint, innerCol: pal.osYellow,
                cut: mPx(m, 5.0), lineW: mLine(m, 1.1), alpha: a
            )
            let prog = fgEaseOutCubic(dClamp(t / 1.10, 0.0, 1.0))
            canvas.fillRect(
                rect: DashRect(x: strip.minX + 4.0, y: strip.maxY - 3.5, width: (strip.width - 8.0) * prog, height: 2.0),
                color: withAlpha(pal.opticMint, 0.94 * a)
            )
            canvas.drawText(
                text: "PS ARMOR ACTIVE · NEUTRON JAMMER CANCELLER ONLINE",
                x: strip.midX, y: strip.midY - 1.0,
                size: mSp(m, 9.2), weight: DashFontWeight.heavy,
                color: withAlpha(pal.armorWhite, 0.96 * a), align: DashTextAlign.center, kern: 0.7
            )
        }
    }

    // 3. Mid-Ride Live Theme Switch Non-Blocking Optical Sweep (never hides speed!)
    if fx.psSweepElapsed >= 0.0 && fx.psSweepElapsed < 0.85 {
        let p = dClamp(fx.psSweepElapsed / 0.85, 0.0, 1.0)
        let sy = workRect.minY + workRect.height * p
        let beamH = mHy(m, 16.0)
        let a = (1.0 - p) * 0.82
        let r = DashRect(x: workRect.minX, y: sy - beamH, width: workRect.width, height: beamH * 2.0)
        canvas.fillLinearGradient(
            rect: r, x1: r.midX, y1: r.minY, x2: r.midX, y2: r.maxY,
            colors: [
                withAlpha(pal.opticMint, 0.0),
                withAlpha(pal.opticMint, 0.45 * a),
                withAlpha(pal.armorWhite, 0.75 * a),
                withAlpha(pal.plasmaCyan, 0.0)
            ],
            locations: [0.0, 0.44, 0.52, 1.0]
        )
    }
}

// MARK: - Faithful 4-Phase Gundam SEED OS Boot Sequence (0.00 .. 2.85s)
// Directly choreographed from `/Users/fancy/Downloads/SEED启动界面_剪辑 · Video 2 720p.mp4`!

private func fgDrawSeedBootBackdropFullBleed(
    canvas: DashCanvas,
    sp: DashScreenProfile,
    pal: FreedomPalette,
    bootSec: Double
) {
    let w = sp.width
    let h = sp.height
    let cx = w * 0.5
    let cy = h * 0.5

    // Phase 4 iris fade reveals live Freedom Gundam cockpit underneath
    let bgAlpha: Double
    if bootSec < 2.35 {
        bgAlpha = 1.0
    } else {
        bgAlpha = 1.0 - smoothstep(dClamp((bootSec - 2.35) / 0.34, 0.0, 1.0))
    }
    if bgAlpha <= 0.01 {
        return
    }

    // Deep Gundam SEED Royal Indigo (#0A1033)
    canvas.fillRect(rect: DashRect(x: 0.0, y: 0.0, width: w, height: h), color: withAlpha(pal.zaftIndigo, bgAlpha))
    canvas.drawRadialGradient(
        cx: cx, cy: cy, radius: dMax(w, h) * 0.72,
        colors: [
            withAlpha(rgba(44.0, 74.0, 210.0), 0.52 * bgAlpha),
            withAlpha(pal.zaftIndigo, 0.0)
        ],
        locations: [0.0, 1.0]
    )

    // Phase 1 & 2 signature radial blue-white light rays shooting outward (`00:00` of video)
    let rayFade = bootSec < 0.55 ? 1.0 : dClamp(1.0 - (bootSec - 0.55) / 1.40, 0.22, 1.0)
    let rayCount = 24
    let rayR = dMax(w, h) * 0.85
    for i in 0..<rayCount {
        let ang = (toDouble(i) * (360.0 / toDouble(rayCount)) + bootSec * 6.0) * DASH_PI / 180.0
        let isBright = (i % 3 == 0)
        canvas.drawLine(
            x1: cx, y1: cy,
            x2: cx + dCos(ang) * rayR, y2: cy + dSin(ang) * rayR,
            color: withAlpha(isBright ? pal.armorWhite : pal.plasmaCyan, (isBright ? 0.16 : 0.08) * rayFade * bgAlpha),
            width: isBright ? 3.0 : 1.5, cap: DashLineCap.butt
        )
    }
}

private func fgDrawSeedOSBootOverlay(
    canvas: DashCanvas,
    workRect: DashRect,
    safeUpperRect: DashRect,
    sp: DashScreenProfile,
    m: DashScaleMetrics,
    pal: FreedomPalette,
    bootSec: Double
) {
    let hasTopRightKeepout = (sp.floatingAnchor == KeepoutAnchor.topRight && sp.floatingKeepout != nil)
    let hasTopLeftKeepout = (sp.floatingAnchor == KeepoutAnchor.topLeft && sp.floatingKeepout != nil)

    // Choose unobstructed OS viewport that stays 100% clear of native floating keepouts!
    let osBounds: DashRect
    if hasTopRightKeepout {
        osBounds = DashRect(
            x: workRect.minX + mWx(m, 20.0),
            y: workRect.minY + mHy(m, 10.0),
            width: dMax(240.0, safeUpperRect.maxX - workRect.minX - mWx(m, 34.0)),
            height: dMax(180.0, workRect.height - mHy(m, 22.0))
        )
    } else if hasTopLeftKeepout {
        osBounds = DashRect(
            x: safeUpperRect.minX + mWx(m, 14.0),
            y: workRect.minY + mHy(m, 10.0),
            width: dMax(240.0, workRect.maxX - safeUpperRect.minX - mWx(m, 30.0)),
            height: dMax(180.0, workRect.height - mHy(m, 22.0))
        )
    } else {
        let bw = dMin(workRect.width - mWx(m, 48.0), workRect.height * 1.48)
        osBounds = DashRect(
            x: workRect.midX - bw * 0.5,
            y: workRect.minY + mHy(m, 14.0),
            width: bw,
            height: dMax(180.0, workRect.height - mHy(m, 28.0))
        )
    }

    // -------------------------------------------------------------------------
    // PHASE 1 (0.00 .. 0.55s): ZAFT Crest + "MOBILE SUIT NEO OPERATION SYSTEM"
    // -------------------------------------------------------------------------
    if bootSec < 0.55 {
        let inT = fgEaseOutQuart(dClamp(bootSec / 0.16, 0.0, 1.0))
        let outT = 1.0 - smoothstep(dClamp((bootSec - 0.42) / 0.13, 0.0, 1.0))
        let a = inT * outT
        let crestH = dClamp(osBounds.height * 0.52, mHy(m, 110.0), mHy(m, 220.0)) * (0.86 + 0.14 * inT)
        let crestW = crestH * (276.0 / 300.0)
        let crestCy = osBounds.minY + osBounds.height * 0.42

        canvas.drawRadialGlow(
            cx: osBounds.midX, cy: crestCy, radius: crestH * 0.72,
            innerColor: withAlpha(pal.plasmaCyan, 0.42 * a),
            outerColor: withAlpha(pal.zaftBlue, 0.0)
        )
        canvas.drawImage(
            name: "freedom_zaft_crest",
            cx: osBounds.midX, cy: crestCy,
            width: crestW, height: crestH,
            anchorX: 0.5, anchorY: 0.5,
            rotationDeg: 0.0, scaleX: 1.0, scaleY: 1.0,
            alpha: 0.96 * a, additive: false
        )

        canvas.save()
        canvas.setFontDesign(design: DashFontDesign.serifOS)
        let titleY = osBounds.minY + osBounds.height * 0.79
        let titleSz = dClamp(osBounds.width * 0.036, mSp(m, 12.0), mSp(m, 23.0))
        canvas.drawText(
            text: "MOBILE SUIT NEO OPERATION SYSTEM",
            x: osBounds.midX, y: titleY,
            size: titleSz, weight: DashFontWeight.heavy,
            color: withAlpha(pal.armorWhite, 0.98 * a),
            align: DashTextAlign.center,
            glowColor: withAlpha(pal.plasmaCyan, 0.72 * a),
            kern: 1.0
        )
        canvas.restore()
        return
    }

    // -------------------------------------------------------------------------
    // PHASE 2 (0.55 .. 1.85s) & PHASE 3 (1.85 .. 2.35s):
    // Translucent Royal-Blue SEED OS Box + Yellow Double Border + Serif G.U.N.D.A.M
    // Left-to-Right Sweep + Solid White Top Banner Slam `G.U.N.D.A.M Complex`!
    // -------------------------------------------------------------------------
    if bootSec < 2.48 {
        let fadeOut = bootSec < 2.35 ? 1.0 : (1.0 - smoothstep(dClamp((bootSec - 2.35) / 0.13, 0.0, 1.0)))
        let frameOpen = fgEaseOutCubic(dClamp((bootSec - 0.55) / 0.18, 0.0, 1.0))
        let panelDrop = fgEaseOutQuart(dClamp((bootSec - 0.58) / 0.22, 0.0, 1.0))

        // 1. Yellow Double-Line OS Frame (`#F5E642`) surrounding the viewport
        let frameW = osBounds.width * (0.25 + 0.75 * frameOpen)
        let frameRect = DashRect(x: osBounds.midX - frameW * 0.5, y: osBounds.minY, width: frameW, height: osBounds.height)
        let lw = mLine(m, 1.4)
        canvas.strokePath(path: fgChamferRectPath(rect: frameRect, cut: 2.0), color: withAlpha(pal.osYellow, 0.90 * fadeOut), lineWidth: lw)
        let innerF = frameRect.insetBy(dx: mPx(m, 4.0), dy: mPx(m, 4.0))
        canvas.strokePath(path: fgChamferRectPath(rect: innerF, cut: 1.0), color: withAlpha(pal.osYellow, 0.45 * fadeOut), lineWidth: lw * 0.7)

        // 2. Royal-Blue Translucent OS Glass Panel dropping down from top
        let footerH = mHy(m, 26.0)
        let boxInsetX = mWx(m, 18.0)
        let boxTop = innerF.minY + mHy(m, 10.0)
        let boxFullH = dMax(110.0, innerF.height - footerH - mHy(m, 16.0))
        let boxRect = DashRect(
            x: innerF.minX + boxInsetX,
            y: boxTop,
            width: dMax(160.0, innerF.width - boxInsetX * 2.0),
            height: boxFullH * panelDrop
        )

        canvas.fillRect(rect: boxRect, color: withAlpha(pal.zaftBlue, 0.86 * fadeOut))
        canvas.strokePath(path: fgChamferRectPath(rect: boxRect, cut: 0.0), color: withAlpha(pal.osYellow, 0.82 * fadeOut), lineWidth: lw)

        // Faint ZAFT crest watermark behind the royal-blue OS glass
        if panelDrop > 0.35 {
            canvas.save()
            canvas.clipRect(rect: boxRect)
            let wmH = boxFullH * 0.78
            let wmW = wmH * (276.0 / 300.0)
            canvas.drawImage(
                name: "freedom_zaft_crest",
                cx: boxRect.midX + boxRect.width * 0.14,
                cy: boxTop + boxFullH * 0.52,
                width: wmW, height: wmH,
                anchorX: 0.5, anchorY: 0.5,
                rotationDeg: 0.0, scaleX: 1.0, scaleY: 1.0,
                alpha: 0.22 * panelDrop * fadeOut, additive: false
            )
            canvas.restore()
        }

        // Bottom crimson horizontal rule + `Series  ZGMF-X10A  Freedom  OS-X10A`
        let ruleY = innerF.maxY - footerH
        canvas.drawLine(
            x1: innerF.minX + mWx(m, 12.0), y1: ruleY,
            x2: innerF.maxX - mWx(m, 12.0), y2: ruleY,
            color: withAlpha(pal.osCrimson, 0.90 * fadeOut), width: mLine(m, 1.8)
        )
        canvas.drawText(
            text: "Series   ZGMF-X10A   Freedom   OS-X10A",
            x: innerF.midX, y: ruleY + footerH * 0.52,
            size: mSp(m, 10.5), weight: DashFontWeight.bold,
            color: withAlpha(pal.osCrimson, 0.95 * fadeOut),
            align: DashTextAlign.center, kern: 1.2
        )

        // 3. Classic Serif Vertical `G U N D A M` + Left-to-Right Lowercase -> Neon-Red ALL-CAPS Sweep!
        if panelDrop > 0.70 {
            let hdrH = dClamp(boxFullH * 0.175, mHy(m, 26.0), mHy(m, 44.0))
            let rowsTop = boxTop + hdrH + mHy(m, 12.0)
            let rowsAvailH = dMax(72.0, boxFullH - hdrH - mHy(m, 34.0))
            let rowStep = rowsAvailH / 6.0
            let initSz = dClamp(rowStep * 0.86, mSp(m, 16.0), mSp(m, 34.0))
            let wordSz = dClamp(rowStep * 0.68, mSp(m, 13.0), mSp(m, 26.0))
            let initX = boxRect.minX + mWx(m, 24.0)

            let initials = ["G", "U", "N", "D", "A", "M"]
            let lowerWords = ["eneration", "nsubdued", "uclear", "rive", "ssault", "odule"]
            let upperWords = ["ENERATION", "NSUBDUED", "UCLEAR", "RIVE", "SSAULT", "ODULE"]

            canvas.save()
            canvas.setFontDesign(design: DashFontDesign.serifOS)

            for i in 0..<6 {
                let ry = rowsTop + toDouble(i) * rowStep + rowStep * 0.36
                let tStart = 0.72 + toDouble(i) * 0.145
                let sweep = dClamp((bootSec - tStart) / 0.20, 0.0, 1.0)
                let letterAdv = (i == 5) ? (initSz * 1.04) : ((i == 0 || i == 2) ? (initSz * 0.88) : (initSz * 0.82))
                let wordX = initX + letterAdv
                let wordMaxW = dMax(100.0, boxRect.maxX - wordX - mWx(m, 16.0))
                let splitX = wordX + wordMaxW * sweep

                // Iconic glowing crimson serif capital on the left column
                canvas.drawText(
                    text: initials[i],
                    x: initX, y: ry,
                    size: initSz, weight: DashFontWeight.heavy,
                    color: withAlpha(pal.osCrimson, 0.98 * fadeOut),
                    align: DashTextAlign.left,
                    glowColor: withAlpha(pal.osCrimson, 0.68 * fadeOut)
                )

                // Right side (unconverted): dark navy-black lowercase
                if sweep < 0.995 {
                    canvas.save()
                    canvas.clipRect(rect: DashRect(x: splitX, y: ry - rowStep * 0.60, width: dMax(1.0, boxRect.maxX - splitX), height: rowStep * 1.25))
                    canvas.drawText(
                        text: lowerWords[i],
                        x: wordX, y: ry + mHy(m, 2.0),
                        size: wordSz, weight: DashFontWeight.bold,
                        color: rgba(8.0, 12.0, 28.0, 0.90 * fadeOut),
                        align: DashTextAlign.left, kern: 0.6
                    )
                    canvas.restore()
                }

                // Left side (converted): glowing neon-red ALL-CAPS
                if sweep > 0.005 {
                    canvas.save()
                    canvas.clipRect(rect: DashRect(x: wordX - 4.0, y: ry - rowStep * 0.60, width: dMax(1.0, splitX - wordX + 4.0), height: rowStep * 1.25))
                    canvas.drawText(
                        text: upperWords[i],
                        x: wordX, y: ry + mHy(m, 2.0),
                        size: wordSz, weight: DashFontWeight.heavy,
                        color: withAlpha(pal.osCrimson, 0.98 * fadeOut),
                        align: DashTextAlign.left,
                        glowColor: withAlpha(pal.osCrimson, 0.60 * fadeOut),
                        kern: 1.0
                    )
                    canvas.restore()
                }

                // Active vertical crimson-white sweep beam while converting
                if sweep > 0.02 && sweep < 0.98 {
                    canvas.drawLine(
                        x1: splitX, y1: ry - rowStep * 0.42,
                        x2: splitX, y2: ry + rowStep * 0.42,
                        color: withAlpha(pal.armorWhite, 0.90 * fadeOut), width: mLine(m, 2.2)
                    )
                }
            }

            // Bottom-right `Complex` -> glowing red `COMPLEX`
            let compSweep = dClamp((bootSec - 1.62) / 0.18, 0.0, 1.0)
            let compY = boxTop + boxFullH - mHy(m, 14.0)
            let compX = boxRect.maxX - mWx(m, 18.0)
            let compIsRed = compSweep >= 0.45
            canvas.drawText(
                text: compIsRed ? "COMPLEX" : "Complex",
                x: compX, y: compY,
                size: wordSz * 0.96, weight: DashFontWeight.heavy,
                color: compIsRed ? withAlpha(pal.osCrimson, 0.98 * fadeOut) : rgba(8.0, 12.0, 28.0, 0.88 * fadeOut),
                align: DashTextAlign.right,
                glowColor: compIsRed ? withAlpha(pal.osCrimson, 0.62 * fadeOut) : nil,
                kern: compIsRed ? 1.4 : 0.6
            )

            // 4. PHASE 3 (1.85 .. 2.35s): Solid White Top Banner Slam `G.U.N.D.A.M Complex` (`00:06` of video!)
            if bootSec >= 1.85 {
                let slamT = fgEaseOutQuart(dClamp((bootSec - 1.85) / 0.14, 0.0, 1.0))
                let hdrW = boxRect.width * slamT
                let hdrRect = DashRect(x: boxRect.midX - hdrW * 0.5, y: boxTop, width: hdrW, height: hdrH)
                canvas.fillRect(rect: hdrRect, color: withAlpha(pal.armorWhite, 0.97 * fadeOut))
                if slamT > 0.45 {
                    let hdrSz = dClamp(hdrH * 0.64, mSp(m, 15.0), mSp(m, 30.0))
                    canvas.drawText(
                        text: "G.U.N.D.A.M Complex",
                        x: boxRect.midX, y: hdrRect.midY,
                        size: hdrSz, weight: DashFontWeight.heavy,
                        color: withAlpha(pal.osCrimson, 0.98 * fadeOut),
                        align: DashTextAlign.center,
                        glowColor: withAlpha(pal.osCrimson, 0.55 * fadeOut),
                        kern: 1.5
                    )
                }
            }

            canvas.restore()
        }
    }

    // -------------------------------------------------------------------------
    // PHASE 4 (2.35 .. 2.85s): Panoramic Cockpit Optical Reticle Iris Open (`00:07–00:11`!)
    // -------------------------------------------------------------------------
    if bootSec >= 2.35 {
        let p4 = dClamp((bootSec - 2.35) / 0.50, 0.0, 1.0)
        let irisR = dMax(workRect.width, workRect.height) * (0.14 + 0.56 * fgEaseOutQuart(p4))
        let irisA = (1.0 - smoothstep(dClamp((p4 - 0.52) / 0.48, 0.0, 1.0)))
        let icx = osBounds.midX
        let icy = osBounds.midY

        fgDrawSeedOpticalReticle(
            canvas: canvas, cx: icx, cy: icy, radius: irisR,
            rotPhase: p4 * 0.42, outerCol: pal.opticMint, innerCol: pal.osYellow,
            crossCol: pal.osCrimson, alpha: irisA * 0.96, lineW: mLine(m, 2.0), detailed: true
        )

        // Central crimson `+` optical lock & golden-white iris flash
        fgDrawCrosshairPlus(
            canvas: canvas, cx: icx, cy: icy, arm: mPx(m, 16.0),
            color: withAlpha(pal.osCrimson, 0.92 * irisA), lineW: mLine(m, 2.0)
        )
        let flash = dClamp(1.0 - dAbs(p4 - 0.22) * 3.8, 0.0, 1.0)
        if flash > 0.02 {
            canvas.drawRadialGlow(
                cx: icx, cy: icy, radius: irisR * 0.65,
                innerColor: withAlpha(pal.osYellow, 0.52 * flash),
                outerColor: withAlpha(pal.opticMint, 0.0)
            )
        }
    }
}

// MARK: - Main Registered Theme Entry (`entry: drawFreedomGundamTheme`)

public func drawFreedomGundamTheme(
    canvas: DashCanvas,
    powerFX: PowerFXState,
    reactiveFX: ReactiveThemeState,
    s: TelemetrySnapshot
) {
    let ctx = beginReactiveThemeFrame(
        themeKey: "freedom",
        canvas: canvas,
        state: reactiveFX,
        powerFX: powerFX,
        s: s
    )
    let fx = reactiveFX.freedomFX
    stepFreedomFX(fx: fx, ctx: ctx)

    let sp = ctx.screen
    let m = ctx.metrics
    let pal = fgMakePalette()
    let domain = fgResolveModeDomain(
        label: ctx.effectiveGear.label,
        speedKmh: s.speedKmh,
        hasGear: ctx.signals.hasVehicleGear && ctx.fx.gearMix > 0.15
    )
    let psFactor = 1.0 - fx.standbyMix * 0.78
    let activeAccent = fgDesaturatePS(mixColor(domain.primary, pal.wingRed, fx.overdriveMix * 0.65), psFactor)
    let stage = resolveResponsiveStage(ctx: ctx, policy: UpperLayoutPolicy.swapUpperLeftWidget)
    let work = stage.workRect

    let hasTopRightKeepout = (sp.floatingAnchor == KeepoutAnchor.topRight && sp.floatingKeepout != nil)
    let hasTopLeftKeepout = (sp.floatingAnchor == KeepoutAnchor.topLeft && sp.floatingKeepout != nil)
    let hasBottomRightKeepout = (sp.floatingAnchor == KeepoutAnchor.bottomRight && sp.floatingKeepout != nil)
    let hasAnyUpperKeepout = hasTopRightKeepout || hasTopLeftKeepout
    let navMix = stage.navMixEase

    // Header & Bottom Dock Geometry
    let headerH = dClamp(work.height * 0.064, mHy(m, 18.0), mHy(m, 26.0))
    let headerFullRect = DashRect(
        x: stage.upperFreeRect.minX + mWx(m, 10.0),
        y: work.minY + mHy(m, 2.0),
        width: dMax(100.0, stage.upperFreeRect.width - mWx(m, 20.0)),
        height: headerH
    )
    let hdrNavX0 = stage.navDockedLeft ? (stage.navSlot.rect.maxX + mWx(m, 8.0)) : (stage.upperFreeRect.minX + mWx(m, 10.0))
    let hdrNavX1 = stage.navDockedLeft ? (stage.upperFreeRect.maxX - mWx(m, 10.0)) : (stage.navSlot.rect.minX - mWx(m, 8.0))
    let headerNavRect = DashRect(
        x: hdrNavX0, y: work.minY + mHy(m, 2.0),
        width: dMax(100.0, hdrNavX1 - hdrNavX0), height: headerH
    )
    let headerRect = lerpRect(headerFullRect, headerNavRect, navMix)
    let topRailY = headerRect.maxY + mHy(m, 2.0)

    let botDockH = dClamp(work.height * 0.140, mHy(m, 40.0), mHy(m, 58.0))
    let botRailY = work.maxY - botDockH - mHy(m, 5.0)
    let botDockWidth: Double
    if hasBottomRightKeepout {
        if let fk = sp.floatingKeepout {
            botDockWidth = dMax(120.0, fk.minX - work.minX - mWx(m, 24.0))
        } else {
            botDockWidth = dMax(120.0, work.width - mWx(m, 32.0))
        }
    } else {
        botDockWidth = dMax(120.0, work.width - mWx(m, 32.0))
    }
    let botDockRect = DashRect(
        x: work.minX + mWx(m, 14.0),
        y: botRailY + mHy(m, 5.0),
        width: botDockWidth,
        height: botDockH
    )

    let upperTopY = topRailY + mHy(m, 5.0)
    let upperBotY = stage.upperFreeRect.maxY
    let mainAreaH = dMax(80.0, botRailY - upperTopY)

    // Compute Heroic Non-Overlapping Zones:
    // Primary Speedometer & Left Nuclear Core sit cleanly beside Freedom Gundam — NEVER covering the Gundam's head/torso!
    let leftDeckRect: DashRect
    let speedRect: DashRect
    let midDeckRect: DashRect
    let rightColumnRect: DashRect
    let powerColRect: DashRect
    let mechaCx: Double
    let mechaCy: Double
    let mechaBodyH: Double

    if hasAnyUpperKeepout {
        // Keepout-Aware Cockpit (Ninebot 5" 848x480 / 4.3" 480x272 / 7" 1024x600 / Top-Left Dock 960x540):
        // Upper unobstructed span divides cleanly into:
        //   [Nuclear Core] | [Mecha Speedometer] | [UNOBSTRUCTED Freedom Gundam Sprite Rig]
        // Mid Command Deck directly beneath the keepout hosts:
        //   [24-Seg Hyper-Deuterion Reactor Bar] | [Chamfered ZAFT OS-MODE Plate] | [Output kW]
        let midH = dClamp(mainAreaH * 0.27, mHy(m, 54.0), mHy(m, 88.0))
        let upH = dMax(84.0, mainAreaH - midH - mHy(m, 4.0))
        let safeW = stage.upperFreeRect.width
        let safeX0 = stage.upperFreeRect.minX
        let safeX1 = stage.upperFreeRect.maxX

        if hasTopLeftKeepout {
            // Mirror cleanly: Freedom Gundam on inner-left (`safeX0 + 22%`), Speedometer center-right, Core/Nav far-right
            let coreW = dClamp(safeW * 0.24, mWx(m, 126.0), mWx(m, 178.0))
            leftDeckRect = DashRect(x: safeX1 - mWx(m, 10.0) - coreW, y: upperTopY + mHy(m, 4.0), width: coreW, height: dMax(64.0, upH - mHy(m, 8.0)))

            let spdW = dClamp(safeW * 0.30, mWx(m, 146.0), mWx(m, 210.0))
            let spdCruise = DashRect(x: leftDeckRect.minX - mWx(m, 8.0) - spdW, y: upperTopY, width: spdW, height: upH)
            let spdNav = DashRect(x: stage.navSlot.rect.minX - mWx(m, 8.0) - spdW, y: upperTopY, width: spdW, height: upH)
            speedRect = lerpRect(spdCruise, spdNav, navMix)

            let mCxCruise = safeX0 + dMax(mWx(m, 92.0), (spdCruise.minX - safeX0) * 0.52)
            let mCxNav = safeX0 + dMax(mWx(m, 80.0), (spdNav.minX - safeX0) * 0.50)
            mechaCx = dLerp(mCxCruise, mCxNav, navMix)
            mechaCy = upperTopY + upH * 0.54
            mechaBodyH = dClamp(upH * 0.94 * (1.0 - 0.14 * navMix), mHy(m, 105.0), mHy(m, 218.0))
        } else {
            // Ninebot 5" / 4.3" / 7" (Top-Right Keepout):
            let coreW = dClamp(safeW * 0.24, mWx(m, 126.0), mWx(m, 162.0))
            leftDeckRect = DashRect(x: safeX0 + mWx(m, 12.0), y: upperTopY + mHy(m, 4.0), width: coreW, height: dMax(64.0, upH - mHy(m, 8.0)))

            let spdW = dClamp(safeW * 0.30, mWx(m, 146.0), mWx(m, 194.0))
            let spdCruise = DashRect(x: leftDeckRect.maxX + mWx(m, 6.0), y: upperTopY, width: spdW, height: upH)
            let spdNav = DashRect(x: stage.navSlot.rect.maxX + mWx(m, 8.0), y: upperTopY, width: dClamp(spdW * 0.96, mWx(m, 134.0), mWx(m, 186.0)), height: upH)
            speedRect = lerpRect(spdCruise, spdNav, navMix)

            // Freedom Gundam heroically occupies the open right-center stage clear of both Speedometer & Keepout!
            let mCxCruise = (spdCruise.maxX + safeX1) * 0.52
            let mCxNav = dMin(safeX1 - mWx(m, 76.0), (spdNav.maxX + safeX1) * 0.54)
            mechaCx = dLerp(mCxCruise, mCxNav, navMix)
            mechaCy = upperTopY + upH * 0.54
            mechaBodyH = dClamp(upH * 0.96 * (1.0 - 0.14 * navMix), mHy(m, 105.0), mHy(m, 224.0))
        }

        let midY = dMax(upperBotY + mHy(m, 4.0), upperTopY + upH + mHy(m, 2.0))
        midDeckRect = DashRect(
            x: work.minX + mWx(m, 14.0),
            y: midY,
            width: dMax(120.0, work.width - mWx(m, 28.0)),
            height: dMax(44.0, botRailY - midY - mHy(m, 4.0))
        )
        rightColumnRect = DashRect(x: 0.0, y: 0.0, width: 0.0, height: 0.0)
        powerColRect = DashRect(x: 0.0, y: 0.0, width: 0.0, height: 0.0)
    } else {
        // Grand Full-Width Gundam Cockpit (ZEEHO 6.2" / AE3 / Clean Full / Phone / Ultra-Wide / Bottom-Right Card):
        //   [Nuclear Core / Nav] | [Mecha Speedometer] | [GRAND Freedom Gundam Sprite Rig] | [OS-MODE + kW + Reactor Col]
        let pColW = mWx(m, 22.0)
        let rightEdgeX = work.maxX - mWx(m, 14.0)
        let colH: Double
        if hasBottomRightKeepout {
            if let fk = sp.floatingKeepout {
                colH = dMax(72.0, fk.minY - upperTopY - mHy(m, 12.0))
            } else {
                colH = dMax(80.0, mainAreaH - mHy(m, 6.0))
            }
        } else {
            colH = dMax(80.0, mainAreaH - mHy(m, 6.0))
        }
        powerColRect = DashRect(x: rightEdgeX - pColW, y: upperTopY + mHy(m, 2.0), width: pColW, height: colH)

        let rightDeckW = dClamp(work.width * 0.145, mWx(m, 114.0), mWx(m, 168.0))
        rightColumnRect = DashRect(x: powerColRect.minX - mWx(m, 10.0) - rightDeckW, y: upperTopY + mHy(m, 4.0), width: rightDeckW, height: colH)

        let leftDeckW = dClamp(work.width * 0.205, mWx(m, 152.0), mWx(m, 214.0))
        leftDeckRect = DashRect(x: work.minX + mWx(m, 16.0), y: upperTopY + mHy(m, 12.0), width: leftDeckW, height: dMax(80.0, mainAreaH - mHy(m, 24.0)))

        let midX0Cruise = leftDeckRect.maxX + mWx(m, 10.0)
        let midX0Nav = stage.navSlot.rect.maxX + mWx(m, 10.0)
        let midX1 = rightColumnRect.minX - mWx(m, 10.0)
        let midSpanCruise = dMax(180.0, midX1 - midX0Cruise)
        let midSpanNav = dMax(160.0, midX1 - midX0Nav)

        let spdCruise = DashRect(x: midX0Cruise, y: upperTopY + mHy(m, 10.0), width: midSpanCruise * 0.44, height: dMax(80.0, mainAreaH - mHy(m, 20.0)))
        let spdNav = DashRect(x: midX0Nav, y: upperTopY + mHy(m, 10.0), width: midSpanNav * 0.45, height: dMax(80.0, mainAreaH - mHy(m, 20.0)))
        speedRect = lerpRect(spdCruise, spdNav, navMix)

        let mCxCruise = spdCruise.maxX + (midX1 - spdCruise.maxX) * 0.54
        let mCxNav = spdNav.maxX + (midX1 - spdNav.maxX) * 0.54
        mechaCx = dLerp(mCxCruise, mCxNav, navMix)
        mechaCy = upperTopY + mainAreaH * (hasBottomRightKeepout ? 0.42 : 0.52)
        mechaBodyH = dClamp(dMin(mainAreaH * 0.84, (midX1 - speedRect.maxX) * 0.92), mHy(m, 130.0), mHy(m, 290.0))
        midDeckRect = DashRect(x: 0.0, y: 0.0, width: 0.0, height: 0.0)
    }

    // =========================================================================
    // LAYER 1 (FULL-BLEED, BEFORE clipOutKeepouts):
    // Cosmic Era Backdrop + SEED Notched Circular Optical Reticle + Deuterion FX + Layered Freedom Gundam Rig
    // =========================================================================
    fgDrawCosmicEraBackdrop(
        canvas: canvas, sp: sp, m: m, pal: pal,
        mechaCx: mechaCx, mechaCy: mechaCy,
        accent: activeAccent, overdriveMix: fx.overdriveMix,
        psFactor: psFactor, animTime: fx.animTime
    )

    let reticleR = dMin(mechaBodyH * 0.78, dMin(sp.width, sp.height) * 0.34)
    fgDrawSeedOpticalReticle(
        canvas: canvas,
        cx: mechaCx, cy: mechaCy,
        radius: reticleR,
        rotPhase: fx.lockPhase,
        outerCol: fgDesaturatePS(mixColor(pal.opticMint, pal.wingRed, fx.overdriveMix * 0.85), psFactor),
        innerCol: fgDesaturatePS(pal.vfinGold, psFactor),
        crossCol: fgDesaturatePS(pal.osCrimson, psFactor),
        alpha: (0.72 + 0.22 * fx.overdriveMix) * (1.0 - fx.standbyMix * 0.55),
        lineW: mLine(m, 1.35),
        detailed: true
    )

    fgDrawDeuterionRechargeFX(
        canvas: canvas, cx: mechaCx, cy: mechaCy, maxR: reticleR * 1.18,
        regenMix: fx.regenMix, regenPhase: fx.regenWavePhase, pal: pal, m: m
    )

    fgDrawFreedomMechaRig(
        canvas: canvas,
        cx: mechaCx, cy: mechaCy, bodyH: mechaBodyH,
        wingSpread: fx.wingSpread,
        breathPhase: fx.wingBreath,
        gLean: s.longitudinalG,
        plasmaCharge: dClamp(ctx.fx.loadOutFrac, 0.0, 1.0),
        overdriveMix: fx.overdriveMix,
        shiftPulse: ctx.fx.gearShiftPulse,
        eyeGlow: fx.eyeGlow,
        standbyMix: fx.standbyMix,
        alpha: 0.98,
        pal: pal
    )

    // Subtle emerald chest reactor pulse over the torso seam during Deuterion Recharge
    if fx.regenMix > 0.04 {
        let rgA = smoothstep(fx.regenMix) * (0.55 + 0.35 * dSin(fx.regenWavePhase * DASH_PI * 2.0))
        canvas.drawRadialGlow(
            cx: mechaCx, cy: mechaCy - mechaBodyH * 0.02, radius: mechaBodyH * 0.24,
            innerColor: withAlpha(pal.opticMint, 0.42 * rgA),
            outerColor: withAlpha(pal.opticMint, 0.0)
        )
    }

    // Full-bleed SEED OS indigo backdrop during Boot Phases 1..4
    if fx.bootActive {
        fgDrawSeedBootBackdropFullBleed(canvas: canvas, sp: sp, pal: pal, bootSec: fx.bootElapsedSec)
    }

    // =========================================================================
    // LAYER 2 (STRICTLY INSIDE clipOutKeepouts + Gundam Mecha Typography):
    // =========================================================================
    canvas.save()
    canvas.clipOutKeepouts()
    canvas.setFontDesign(design: DashFontDesign.mecha)

    // Keep Boot Phases 1..3 100% pure cinematic SEED OS (zero HUD text bleeding behind ZAFT crest / royal-blue OS box!);
    // smoothly reveal live cockpit HUD during Phase 4 optical iris opening (`2.35..2.85s`)!
    let hudBootAlpha = fx.bootActive ? smoothstep(dClamp((fx.bootElapsedSec - 2.35) / 0.36, 0.0, 1.0)) : 1.0

    if hudBootAlpha > 0.02 {
        let sideHudAlpha = (1.0 - fx.overdriveMix * 0.36) * hudBootAlpha
        let edgeStripAlpha = (1.0 - smoothstep(dClamp(fx.overdriveMix * 1.45, 0.0, 1.0))) * hudBootAlpha

        // 1. Top Aerospace Header & Divider Rails
        fgDrawHeaderStrip(
            canvas: canvas, rect: headerRect, ctx: ctx, pal: pal, domain: domain,
            isStandby: fx.standbyMix > 0.5, psFactor: psFactor, alpha: edgeStripAlpha
        )
        fgDrawAerospaceRail(canvas: canvas, x0: headerRect.minX, x1: headerRect.maxX, y: topRailY, accent: activeAccent, alpha: edgeStripAlpha, lineW: mLine(m, 1.1))
        fgDrawAerospaceRail(canvas: canvas, x0: botDockRect.minX, x1: botDockRect.maxX, y: botRailY, accent: activeAccent, alpha: edgeStripAlpha, lineW: mLine(m, 1.1))

        // 2. Left Nuclear Core Deck (smoothly yields to Navigation when mounted)
        let leftDeckAlpha = dClamp(1.0 - navMix * 1.25, 0.0, 1.0) * sideHudAlpha
        if leftDeckAlpha > 0.02 {
            fgDrawLeftCoreDeck(
                canvas: canvas, rect: leftDeckRect, ctx: ctx, pal: pal,
                accent: activeAccent, psFactor: psFactor, alpha: leftDeckAlpha,
                compact: hasAnyUpperKeepout
            )
        }

        // 3. Pluggable Navigation Viewport with SEED Optical Corner Calipers
        if stage.navSlot.isVisible {
            let navPal = fgToDashPalette(pal, accent: activeAccent)
            drawNavViewportWidget(
                canvas: canvas,
                slot: stage.navSlot,
                slideOffsetX: stage.navSlideOffsetX,
                ctx: ctx,
                pal: navPal,
                frameStyle: NavFrameStyle.sportBezel
            )
            let nb = stage.navSlot.rect
            let bLen = mPx(m, 13.0)
            let bCol = withAlpha(pal.opticMint, 0.88 * stage.navSlot.alpha * hudBootAlpha)
            let bw = mLine(m, 1.7)
            canvas.drawLine(x1: nb.minX, y1: nb.minY, x2: nb.minX + bLen, y2: nb.minY, color: bCol, width: bw)
            canvas.drawLine(x1: nb.minX, y1: nb.minY, x2: nb.minX, y2: nb.minY + bLen, color: bCol, width: bw)
            canvas.drawLine(x1: nb.maxX, y1: nb.minY, x2: nb.maxX - bLen, y2: nb.minY, color: bCol, width: bw)
            canvas.drawLine(x1: nb.maxX, y1: nb.minY, x2: nb.maxX, y2: nb.minY + bLen, color: bCol, width: bw)
            canvas.drawLine(x1: nb.minX, y1: nb.maxY, x2: nb.minX + bLen, y2: nb.maxY, color: bCol, width: bw)
            canvas.drawLine(x1: nb.minX, y1: nb.maxY, x2: nb.minX, y2: nb.maxY - bLen, color: bCol, width: bw)
            canvas.drawLine(x1: nb.maxX, y1: nb.maxY, x2: nb.maxX - bLen, y2: nb.maxY, color: bCol, width: bw)
            canvas.drawLine(x1: nb.maxX, y1: nb.maxY, x2: nb.maxX, y2: nb.maxY - bLen, color: bCol, width: bw)
        }

        // 4. Primary Mecha Flight Speedometer (Always crisp & clear of Freedom Gundam!)
        fgDrawHeroSpeedometer(
            canvas: canvas, rect: speedRect, ctx: ctx, pal: pal, accent: domain.primary,
            overdriveMix: fx.overdriveMix, psFactor: psFactor,
            alpha: (1.0 - fx.standbyMix * 0.72) * hudBootAlpha, compactMode: hasAnyUpperKeepout
        )

        // 5. Mode Plate + Reactor Gauge + Power Output (Adaptive by Keepout Topology)
        if hasAnyUpperKeepout {
            let modePlateW = dClamp(midDeckRect.width * 0.195, mWx(m, 126.0), mWx(m, 168.0))
            let pwrW = dClamp(midDeckRect.width * 0.145, mWx(m, 92.0), mWx(m, 134.0))
            let barW = dMax(80.0, midDeckRect.width - modePlateW - pwrW - mWx(m, 26.0))

            let barRect = DashRect(x: midDeckRect.minX, y: midDeckRect.minY + mHy(m, 4.0), width: barW, height: dMax(28.0, midDeckRect.height - mHy(m, 8.0)))
            fgDrawReactorBarHorizontal(
                canvas: canvas, rect: barRect,
                outFrac: ctx.fx.loadOutFrac, regenFrac: ctx.fx.loadRegenFrac, holdFrac: ctx.fx.loadHoldFrac,
                pal: pal, psFactor: psFactor, alpha: sideHudAlpha, m: m
            )

            let modeRect = DashRect(x: barRect.maxX + mWx(m, 12.0), y: midDeckRect.minY + mHy(m, 3.0), width: modePlateW, height: dMax(34.0, midDeckRect.height - mHy(m, 6.0)))
            fgDrawModePlateBadge(
                canvas: canvas, rect: modeRect, domain: domain,
                shiftPulse: ctx.fx.gearShiftPulse, psFactor: psFactor, alpha: sideHudAlpha, m: m
            )

            let pwrRect = DashRect(x: modeRect.maxX + mWx(m, 12.0), y: midDeckRect.minY + mHy(m, 2.0), width: dMax(64.0, midDeckRect.maxX - (modeRect.maxX + mWx(m, 12.0))), height: dMax(36.0, midDeckRect.height - mHy(m, 4.0)))
            fgDrawPowerReadoutCompact(
                canvas: canvas, rect: pwrRect, ctx: ctx, pal: pal,
                psFactor: psFactor, alpha: sideHudAlpha, align: DashTextAlign.right
            )
        } else {
            let modeH = dClamp(rightColumnRect.height * 0.36, mHy(m, 68.0), mHy(m, 118.0))
            let modeRect = DashRect(x: rightColumnRect.minX, y: rightColumnRect.minY + mHy(m, 4.0), width: rightColumnRect.width, height: modeH)
            fgDrawModePlateBadge(
                canvas: canvas, rect: modeRect, domain: domain,
                shiftPulse: ctx.fx.gearShiftPulse, psFactor: psFactor, alpha: sideHudAlpha, m: m
            )

            let pwrTop = modeRect.maxY + mHy(m, 14.0)
            let pwrRect = DashRect(
                x: rightColumnRect.minX, y: pwrTop,
                width: rightColumnRect.width,
                height: dMax(48.0, rightColumnRect.maxY - pwrTop - mHy(m, 6.0))
            )
            fgDrawPowerReadoutCompact(
                canvas: canvas, rect: pwrRect, ctx: ctx, pal: pal,
                psFactor: psFactor, alpha: sideHudAlpha, align: DashTextAlign.center
            )

            fgDrawReactorColumnVertical(
                canvas: canvas, rect: powerColRect,
                outFrac: ctx.fx.loadOutFrac, regenFrac: ctx.fx.loadRegenFrac, holdFrac: ctx.fx.loadHoldFrac,
                pal: pal, psFactor: psFactor, alpha: sideHudAlpha, m: m
            )
        }

        // 6. Bottom Telemetry Deck (Spec v3.3 TPMS + ZAFT Optical Compass Tape + TRIP)
        fgDrawBottomDeck(
            canvas: canvas, rect: botDockRect, ctx: ctx, pal: pal,
            accent: activeAccent, psFactor: psFactor, alpha: edgeStripAlpha
        )

        // 7. Full Burst Multi-Lock-On Overlay
        let topBarBounds = DashRect(
            x: headerRect.minX - mWx(m, 6.0),
            y: work.minY,
            width: headerRect.width + mWx(m, 12.0),
            height: headerRect.height
        )
        fgDrawFullBurstOverlay(
            canvas: canvas, workRect: work, topBarBounds: topBarBounds,
            mechaCx: mechaCx, mechaBodyH: mechaBodyH,
            fx: fx, pal: pal, m: m
        )

        // 8. Gear Shift Royal-Blue ZAFT OS Sub-Monitor + Optical Lock Ring
        let shiftSafe = hasAnyUpperKeepout
            ? DashRect(x: stage.upperFreeRect.minX + mWx(m, 12.0), y: upperTopY, width: stage.upperFreeRect.width - mWx(m, 24.0), height: botRailY - upperTopY)
            : work
        fgDrawGearShiftOverlay(
            canvas: canvas, safeRect: shiftSafe, mechaCx: mechaCx, mechaCy: mechaCy, ctx: ctx, pal: pal
        )

        // 9. Phase Shift Down Standby Monitor & Post-Boot Wake Lock Strip
        fgDrawStandbyAndSyncOverlay(
            canvas: canvas, workRect: work, safeUpperRect: stage.upperFreeRect,
            fx: fx, pal: pal, m: m
        )
    }

    // 10. Faithful 4-Phase Gundam SEED OS Boot Overlay (when active)
    if fx.bootActive {
        fgDrawSeedOSBootOverlay(
            canvas: canvas, workRect: work, safeUpperRect: stage.upperFreeRect,
            sp: sp, m: m, pal: pal, bootSec: fx.bootElapsedSec
        )
    }

    canvas.restore()
}

// MARK: - Custom Full-Bleed SEED Nitro Effect (`nitroEntry: drawFreedomNitroEffect`)
// Stage 1: SEED Factor Crystal (`freedom_seed_crystal`) Shatter Awakening + Edge Plasma Rails
// Stage 2–3 (opaque at tMix >= 0.64): Cosmic Era Star-Warp + Full-Stage Blazing Freedom Gundam Sprite Rig
//   with Double Additive Wing-of-Light Bloom + 5-Color Full-Burst Beams + SEED Circular Notched Reticle +
//   4 Corner Multi-Lock Calipers + Sleek Aerospace Telemetry Bars + Colossal `.mecha` Speedometer!

public func drawFreedomNitroEffect(
    canvas: DashCanvas,
    ctx: NitroEffectContext
) {
    let fx = ctx.fx
    if !isNitroOverlayFXVisible(fx) {
        return
    }

    let sp = ctx.screen
    let m = ctx.metrics
    let w = sp.width
    let h = sp.height
    let cx = w * 0.5
    let cy = h * 0.5
    let pal = fgMakePalette()
    let scheme = ctx.scheme
    let tMix = dClamp(fx.takeoverMix, 0.0, 1.0)
    let sMix = dClamp(fx.shuttleMix, 0.0, 1.0)
    let stMix = dClamp(fx.strobeMix, 0.0, 1.0)
    let edgeSteady = dClamp(fx.edgeSteadyMix, 0.0, 1.0)
    let intensity = dClamp(fx.smoothedIntensity, 0.45, 1.0)

    let prismHue = dRem(fx.effectTime * 0.42, 1.0)
    let primaryBeam: DashColor
    let secondaryBeam: DashColor
    let voidCore: DashColor
    if scheme.isPrism {
        primaryBeam = nitroPrismColor(hueTurn: prismHue, sat: 0.92, bri: 1.0)
        secondaryBeam = nitroPrismColor(hueTurn: prismHue + 0.28, sat: 0.88, bri: 1.0)
        voidCore = rgba(5.0, 7.0, 22.0)
    } else {
        primaryBeam = scheme.streakPriDark
        secondaryBeam = scheme.streakSecDark
        voidCore = rgba(dClamp(scheme.voidR, 3.0, 18.0), dClamp(scheme.voidG, 4.0, 18.0), dClamp(scheme.voidB + 10.0, 14.0, 36.0))
    }

    canvas.save()
    canvas.setFontDesign(design: DashFontDesign.mecha)

    // STAGE 2–3: Opaque Cosmic Era SEED Overload Takeover Backdrop (`nitroOpaqueTakeover: true` safe at tMix >= 0.64)
    let voidAlpha = smoothstep(dClamp(tMix / 0.64, 0.0, 1.0))
    if voidAlpha > 0.008 {
        let fullRect = DashRect(x: 0.0, y: 0.0, width: w, height: h)
        canvas.fillRect(rect: fullRect, color: withAlpha(voidCore, voidAlpha))
        canvas.drawRadialGradient(
            cx: cx, cy: cy * 0.86, radius: dMax(w, h) * 0.72,
            colors: [
                withAlpha(mixColor(scheme.nebulaInner, pal.royalBlue, 0.40), 0.56 * voidAlpha),
                withAlpha(voidCore, 0.0)
            ],
            locations: [0.0, 1.0]
        )

        // 1. 64 Hyper-Velocity Cosmic Era Star-Warp Beams
        let streakCount = 64
        let maxR = dMax(w, h) * 0.74
        for i in 0..<streakCount {
            let h1 = hashUnit(i, 5010)
            let h2 = hashUnit(i, 5020)
            let ang = h1 * DASH_PI * 2.0
            let phase = dRem(fx.shuttlePhase + h2, 1.0)
            let r0 = maxR * (0.10 + phase * phase * 0.74)
            let len = maxR * (0.06 + phase * 0.24 * intensity)
            let r1 = r0 + len
            let sAlpha = dClamp(phase * (1.15 - phase) * 2.2, 0.0, 1.0) * voidAlpha * sMix
            let col = i % 3 == 0 ? pal.armorWhite : (i % 2 == 0 ? primaryBeam : secondaryBeam)
            canvas.drawLine(
                x1: cx + dCos(ang) * r0, y1: cy * 0.88 + dSin(ang) * r0,
                x2: cx + dCos(ang) * r1, y2: cy * 0.88 + dSin(ang) * r1,
                color: withAlpha(col, 0.84 * sAlpha),
                width: mLine(m, 1.2 + phase * 2.2), cap: DashLineCap.round
            )
        }

        // 2. 5-Color Full Burst Beam Convergence Rays radiating from behind Freedom Gundam!
        let nitroBeams: [Double] = [-156.0, -140.0, -124.0, -56.0, -40.0, -24.0, 18.0, 162.0]
        let nitroCols: [DashColor] = [
            primaryBeam, pal.wingRed, pal.vfinGold, pal.vfinGold,
            pal.wingRed, primaryBeam, secondaryBeam, secondaryBeam
        ]
        for i in 0..<8 {
            let rad = (nitroBeams[i] + dSin(fx.effectTime * 11.0 + toDouble(i)) * 1.2) * DASH_PI / 180.0
            let bx0 = cx + dCos(rad) * mPx(m, 34.0)
            let by0 = cy * 0.84 + dSin(rad) * mPx(m, 34.0)
            let bx1 = cx + dCos(rad) * maxR
            let by1 = cy * 0.84 + dSin(rad) * maxR
            let c = nitroCols[i]
            canvas.drawLine(x1: bx0, y1: by0, x2: bx1, y2: by1, color: withAlpha(c, 0.36 * voidAlpha), width: mLine(m, 11.0), cap: DashLineCap.round)
            canvas.drawLine(x1: bx0, y1: by0, x2: bx1, y2: by1, color: withAlpha(lightenColor(c, 0.65), 0.78 * voidAlpha), width: mLine(m, 2.8), cap: DashLineCap.round)
        }

        // 3. Giant Counter-Rotating SEED Notched Circular Optical Reticle
        let nitroReticleR = dMin(w, h) * 0.42
        fgDrawSeedOpticalReticle(
            canvas: canvas, cx: cx, cy: cy * 0.88, radius: nitroReticleR,
            rotPhase: dRem(fx.effectTime * 0.45, 1.0),
            outerCol: primaryBeam, innerCol: pal.vfinGold, crossCol: pal.osCrimson,
            alpha: 0.78 * voidAlpha, lineW: mLine(m, 1.8), detailed: true
        )

        // 4. Full-Stage Blazing ZGMF-X10A Freedom Gundam Sprite Rig (Elevated heroically in upper-center behind lower-center Speedometer!)
        let rigH = dClamp(h * 0.62, mHy(m, 150.0), mHy(m, 340.0))
        let rigCy = h * 0.42
        fgDrawFreedomMechaRig(
            canvas: canvas,
            cx: cx, cy: rigCy, bodyH: rigH,
            wingSpread: 0.94 + 0.06 * dSin(fx.effectTime * 6.0),
            breathPhase: dRem(fx.effectTime * 0.85, 1.0),
            gLean: 0.0,
            plasmaCharge: 1.0,
            overdriveMix: 1.0,
            shiftPulse: 0.55 + 0.35 * dSin(fx.effectTime * 8.0),
            eyeGlow: 1.0,
            standbyMix: 0.0,
            alpha: 0.92 * voidAlpha,
            pal: pal
        )

        // Subtle luminous SEED crystal crown high above Freedom's V-fin
        let crH = dClamp(h * 0.14, mHy(m, 34.0), mHy(m, 68.0))
        let crW = crH * (260.0 / 202.0)
        canvas.drawImage(
            name: "freedom_seed_crystal",
            cx: cx, cy: h * 0.145,
            width: crW, height: crH,
            anchorX: 0.5, anchorY: 0.5,
            rotationDeg: 0.0, scaleX: 1.0, scaleY: 1.0,
            alpha: (0.72 + 0.22 * dSin(fx.effectTime * 7.0)) * voidAlpha,
            additive: true
        )

        // 5. Sleek Aerospace Top & Bottom Telemetry Bars (ZERO zebra tape!)
        let ribH = dClamp(h * 0.072, mHy(m, 22.0), mHy(m, 32.0))
        let scrollP = dRem(fx.effectTime * 0.65, 1.0)
        fgDrawSeedTelemetryBar(
            canvas: canvas, rect: DashRect(x: 0.0, y: 0.0, width: w, height: ribH),
            label: "SEED FACTOR AWAKENED // ZGMF-X10A FREEDOM",
            accentCol: pal.vfinGold, textCol: pal.vfinGold,
            scrollPhase: scrollP, alpha: voidAlpha * 0.96, m: m
        )
        fgDrawSeedTelemetryBar(
            canvas: canvas, rect: DashRect(x: 0.0, y: h - ribH, width: w, height: ribH),
            label: "HiMAT FULL BURST // MULTI LOCK-ON OVERDRIVE",
            accentCol: primaryBeam, textCol: pal.armorWhite,
            scrollPhase: dRem(1.0 - scrollP, 1.0), alpha: voidAlpha * 0.96, m: m
        )

        // 6. Four Corner SEED Circular Multi-Lock-On Calipers
        let lockR = mPx(m, 20.0)
        let lockP = dRem(fx.effectTime * 0.85, 1.0)
        let lockW = mLine(m, 1.5)
        let lockF = mSp(m, 9.2)
        fgDrawMultiLockTarget(canvas: canvas, cx: w * 0.12, cy: h * 0.26, radius: lockR, rotPhase: lockP, label: "LOCK 01", labelLeft: false, ringCol: primaryBeam, crossCol: pal.osCrimson, alpha: voidAlpha * 0.90, lineW: lockW, fontSz: lockF)
        fgDrawMultiLockTarget(canvas: canvas, cx: w * 0.88, cy: h * 0.26, radius: lockR, rotPhase: dRem(lockP + 0.25, 1.0), label: "LOCK 02", labelLeft: true, ringCol: pal.vfinGold, crossCol: pal.osCrimson, alpha: voidAlpha * 0.90, lineW: lockW, fontSz: lockF)
        fgDrawMultiLockTarget(canvas: canvas, cx: w * 0.12, cy: h * 0.74, radius: lockR, rotPhase: dRem(lockP + 0.50, 1.0), label: "LOCK 03", labelLeft: false, ringCol: secondaryBeam, crossCol: pal.osCrimson, alpha: voidAlpha * 0.90, lineW: lockW, fontSz: lockF)
        fgDrawMultiLockTarget(canvas: canvas, cx: w * 0.88, cy: h * 0.74, radius: lockR, rotPhase: dRem(lockP + 0.75, 1.0), label: "LOCK 04", labelLeft: true, ringCol: pal.wingRed, crossCol: pal.vfinGold, alpha: voidAlpha * 0.90, lineW: lockW, fontSz: lockF)

        // 7. Clean Lower-Center Cockpit Readout Stage (dark radial vignette ensures 10/10 legibility while Freedom Gundam's head & wings shine above!)
        let speedY = h * 0.64
        canvas.drawRadialGradient(
            cx: cx, cy: speedY, radius: dMin(w * 0.40, h * 0.36),
            colors: [
                rgba(4.0, 8.0, 22.0, 0.76 * voidAlpha),
                rgba(4.0, 8.0, 22.0, 0.0)
            ],
            locations: [0.0, 1.0]
        )

        let speedInt = iClamp(roundInt(dMax(0.0, ctx.s.speedKmh)), 0, 999)
        let speedStr = "\(speedInt)"
        let digits = strLen(speedStr)
        let leadZeros = digits == 1 ? "00" : (digits == 2 ? "0" : "")
        let speedSz = dClamp(dMin(h * 0.30, w * 0.19), mSp(m, 64.0), mSp(m, 146.0))
        let charAdv = speedSz * 0.58
        let rightX = cx + charAdv * 1.48

        if strLen(leadZeros) > 0 {
            canvas.drawText(
                text: leadZeros,
                x: rightX - toDouble(digits) * charAdv, y: speedY,
                size: speedSz, weight: DashFontWeight.heavy,
                color: withAlpha(pal.armorWhite, 0.14 * voidAlpha),
                align: DashTextAlign.right, monoDigits: true, skew: -0.08, kern: -1.0
            )
        }
        canvas.drawGradientText(
            text: speedStr,
            x: rightX, y: speedY,
            size: speedSz,
            colors: [pal.armorWhite, lightenColor(primaryBeam, 0.45), pal.armorWhite],
            glowColor: withAlpha(primaryBeam, 0.85 * voidAlpha),
            skew: -0.08, align: DashTextAlign.right, kern: -1.0, horizontal: false
        )

        let subY = speedY + speedSz * 0.46 + mHy(m, 12.0)
        canvas.drawText(
            text: "KM/H  ·  SEED OVERDRIVE",
            x: cx, y: subY,
            size: mSp(m, 13.0), weight: DashFontWeight.heavy,
            color: withAlpha(lightenColor(primaryBeam, 0.35), 0.96 * voidAlpha),
            align: DashTextAlign.center, kern: 1.6
        )

        if let watts = ctx.s.vehiclePowerWatts {
            let pwrY = subY + mHy(m, 20.0)
            let kwStr = "\(fmt1(watts / 1000.0)) kW  (\(roundInt(watts)) W)"
            canvas.drawText(
                text: kwStr,
                x: cx, y: pwrY,
                size: mSp(m, 14.5), weight: DashFontWeight.heavy,
                color: withAlpha(watts < -40.0 ? pal.opticMint : pal.vfinGold, 0.96 * voidAlpha),
                align: DashTextAlign.center, monoDigits: true,
                glowColor: withAlpha(primaryBeam, 0.40 * voidAlpha)
            )
        }

        if hasNitroTankWidget(s: ctx.s) {
            let gW = dClamp(w * 0.36, mWx(m, 170.0), mWx(m, 320.0))
            let gRect = DashRect(x: cx - gW * 0.5, y: h - ribH - mHy(m, 20.0), width: gW, height: mHy(m, 14.0))
            let nPal = fgToDashPalette(pal, accent: primaryBeam)
            drawNitroGaugeWidget(canvas: canvas, rect: gRect, m: m, pal: nPal, s: ctx.s, showLabel: true)
        }
    }

    // STAGE 1 & STEADY EDGE RAILS: Freedom Plasma Edge Beams
    let strobeOn = fx.strobePhase < 0.48
    let pulseMix = dClamp((strobeOn ? stMix : 0.0) + edgeSteady * 0.92, 0.0, 1.0)
    if pulseMix > 0.02 {
        let bloomW = mWx(m, 72.0)
        let coreW = mWx(m, 8.0)
        canvas.fillLinearGradient(
            rect: DashRect(x: 0.0, y: 0.0, width: bloomW, height: h),
            x1: 0.0, y1: cy, x2: bloomW, y2: cy,
            colors: [withAlpha(primaryBeam, 0.72 * pulseMix), withAlpha(secondaryBeam, 0.24 * pulseMix), withAlpha(secondaryBeam, 0.0)],
            locations: [0.0, 0.36, 1.0]
        )
        canvas.fillRect(rect: DashRect(x: 0.0, y: 0.0, width: coreW, height: h), color: withAlpha(lightenColor(primaryBeam, 0.55), 0.94 * pulseMix))

        canvas.fillLinearGradient(
            rect: DashRect(x: w - bloomW, y: 0.0, width: bloomW, height: h),
            x1: w, y1: cy, x2: w - bloomW, y2: cy,
            colors: [withAlpha(primaryBeam, 0.72 * pulseMix), withAlpha(secondaryBeam, 0.24 * pulseMix), withAlpha(secondaryBeam, 0.0)],
            locations: [0.0, 0.36, 1.0]
        )
        canvas.fillRect(rect: DashRect(x: w - coreW, y: 0.0, width: coreW, height: h), color: withAlpha(lightenColor(primaryBeam, 0.55), 0.94 * pulseMix))
    }

    // STAGE 1 SEED CRYSTAL SHATTER AWAKENING (`freedom_seed_crystal` + shockwave ring + radial shards!)
    if fx.ignitionFlash > 0.03 {
        let f = dClamp(fx.ignitionFlash, 0.0, 1.0)
        let prog = 1.0 - f
        let crystalH = dMin(w, h) * (0.22 + prog * 0.38)
        let crystalW = crystalH * (260.0 / 202.0)
        canvas.drawImage(
            name: "freedom_seed_crystal",
            cx: cx, cy: cy,
            width: crystalW, height: crystalH,
            anchorX: 0.5, anchorY: 0.5,
            rotationDeg: prog * 18.0, scaleX: 1.0, scaleY: 1.0,
            alpha: 0.96 * f, additive: true
        )

        let ringR = dMin(w, h) * (0.14 + prog * 0.56)
        canvas.drawArc(
            cx: cx, cy: cy, radius: ringR, startDeg: 0.0, endDeg: 360.0,
            color: withAlpha(lightenColor(primaryBeam, 0.45), 0.88 * f),
            lineWidth: mLine(m, 2.8 + 4.0 * f), cap: DashLineCap.round
        )

        // 12 radial crystal shatter shards bursting outward
        for i in 0..<12 {
            let ang = (toDouble(i) * 30.0 + hashUnit(i, 6101) * 14.0) * DASH_PI / 180.0
            let sr = ringR * (0.68 + hashUnit(i, 6102) * 0.38)
            let sx = cx + dCos(ang) * sr
            let sy = cy + dSin(ang) * sr
            let sl = mPx(m, 10.0 + 12.0 * f)
            canvas.drawLine(
                x1: sx, y1: sy,
                x2: sx + dCos(ang) * sl, y2: sy + dSin(ang) * sl,
                color: withAlpha(i % 2 == 0 ? pal.armorWhite : pal.seedViolet, 0.85 * f),
                width: mLine(m, 2.2), cap: DashLineCap.butt
            )
        }
    }

    canvas.restore()
}
