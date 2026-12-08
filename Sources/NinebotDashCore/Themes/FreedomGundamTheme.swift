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
// shortTag: 光翼壁纸·五彩大炮
// subtitle: 3/4 电影级光翼动态壁纸 · 常驻炫光粒子 · 第一视角五彩大炮氮气
// description: ZGMF-X10A 自由高达电影级动态壁纸 V3：采用高张力 3/4 侧身光之翼 3D CG 满幅壁纸构图，叠加常驻光之翼呼吸辉光、变形宽银幕双目炫光、三层景深光斑与战火余烬流光、极简无框高达机甲字排版、经典 SEED OS 四阶段开机自检，以及第一视角驾驶舱「多重锁定 → 五彩大炮齐射扫射」氮气全屏接管特效。（非商业同人致敬二创）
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

// MARK: - Official Dynamic Theme: ZGMF-X10A FREEDOM GUNDAM V3 (Live Wallpaper + 1st-Person Rainbow Cannon Nitro)
// Auto-synced to Android Kotlin via `Tools/sync_themes.py`.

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
    public var eyeGlow: Double = 0.72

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
    let zaftBlue: DashColor
    let zaftIndigo: DashColor
    let osYellow: DashColor
    let osCrimson: DashColor
    let armorWhite: DashColor
    let royalBlue: DashColor
    let plasmaCyan: DashColor
    let wingMagenta: DashColor
    let vfinGold: DashColor
    let emberOrange: DashColor
    let wingRed: DashColor
    let opticMint: DashColor
    let seedViolet: DashColor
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
        spaceDeep: rgba(4.0, 9.0, 22.0),
        zaftBlue: rgba(34.0, 52.0, 166.0),
        zaftIndigo: rgba(10.0, 16.0, 52.0),
        osYellow: rgba(246.0, 230.0, 68.0),
        osCrimson: rgba(255.0, 34.0, 54.0),
        armorWhite: rgba(246.0, 250.0, 255.0),
        royalBlue: rgba(44.0, 136.0, 255.0),
        plasmaCyan: rgba(58.0, 232.0, 255.0),
        wingMagenta: rgba(255.0, 64.0, 148.0),
        vfinGold: rgba(255.0, 208.0, 72.0),
        emberOrange: rgba(255.0, 152.0, 64.0),
        wingRed: rgba(255.0, 58.0, 82.0),
        opticMint: rgba(54.0, 246.0, 172.0),
        seedViolet: rgba(168.0, 94.0, 255.0),
        slateMuted: rgba(148.0, 166.0, 198.0),
        textSub: rgba(204.0, 224.0, 252.0)
    )
}

private func fgToDashPalette(_ p: FreedomPalette, accent: DashColor) -> DashThemePalette {
    return DashThemePalette(
        isDark: true,
        bgPrimary: p.spaceDeep,
        surfaceFill: rgba(8.0, 16.0, 38.0, 0.78),
        surfaceStroke: withAlpha(accent, 0.48),
        trackFill: rgba(255.0, 255.0, 255.0, 0.12),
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
    } else {
        key = "D"
    }

    if key == "A" || key == "N" {
        return FreedomModeDomain(
            key: key, code: "OS-00", englishTag: "ASSIST", chineseTag: "格纳助力",
            primary: rgba(186.0, 218.0, 252.0), secondary: rgba(96.0, 174.0, 255.0),
            wingBaseSpread: 0.22
        )
    } else if key == "R" {
        return FreedomModeDomain(
            key: key, code: "OS-R0", englishTag: "REVERSE", chineseTag: "倒车姿态",
            primary: rgba(255.0, 198.0, 68.0), secondary: rgba(255.0, 128.0, 56.0),
            wingBaseSpread: 0.25
        )
    } else if key == "E" || key == "1" {
        return FreedomModeDomain(
            key: key, code: "OS-01", englishTag: "CRUISE", chineseTag: "巡航节能",
            primary: rgba(54.0, 246.0, 172.0), secondary: rgba(54.0, 228.0, 242.0),
            wingBaseSpread: 0.34
        )
    } else if key == "D" || key == "2" {
        return FreedomModeDomain(
            key: key, code: "OS-02", englishTag: "FREEDOM", chineseTag: "自由巡航",
            primary: rgba(68.0, 212.0, 255.0), secondary: rgba(52.0, 144.0, 255.0),
            wingBaseSpread: 0.52
        )
    } else if key == "S" || key == "3" {
        return FreedomModeDomain(
            key: key, code: "OS-03", englishTag: "HiMAT", chineseTag: "高机动",
            primary: rgba(255.0, 82.0, 118.0), secondary: rgba(255.0, 206.0, 68.0),
            wingBaseSpread: 0.80
        )
    } else if key == "4" || key == "X1" {
        return FreedomModeDomain(
            key: key, code: "OS-04", englishTag: "MULTI LOCK", chineseTag: "多重锁定",
            primary: rgba(182.0, 112.0, 255.0), secondary: rgba(58.0, 232.0, 255.0),
            wingBaseSpread: 0.90
        )
    } else if key == "X2" {
        return FreedomModeDomain(
            key: key, code: "OS-05", englishTag: "FULL BURST", chineseTag: "全弹发射",
            primary: rgba(255.0, 208.0, 72.0), secondary: rgba(255.0, 64.0, 132.0),
            wingBaseSpread: 1.00
        )
    } else {
        return FreedomModeDomain(
            key: key, code: "OS-03", englishTag: "HiMAT", chineseTag: "高机动",
            primary: rgba(255.0, 124.0, 68.0), secondary: rgba(255.0, 208.0, 72.0),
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
    let targetEye = isStandby ? 0.16 : dClamp(0.66 + rfx.speedFrac * 0.22 + rfx.loadOutFrac * 0.22, 0.52, 1.0)

    if isFirstOrJump {
        // Static single-frame snapshot / gallery preview / first frame before live clock:
        // render the crisp live Freedom Gundam dynamic wallpaper immediately.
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
            // Mid-ride live theme switch: never obscure speed; run brief non-blocking optical flare sweep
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
    fx.scanPhase = dRem(fx.scanPhase + dt * (0.24 + rfx.speedFrac * 0.42), 1.0)
    fx.scrollPhase = dRem(fx.scrollPhase + dt * (0.30 + fx.overdriveMix * 0.48), 1.0)
    fx.regenWavePhase = dRem(fx.regenWavePhase + dt * (0.70 + fx.regenMix * 0.80), 1.0)
    fx.lockPhase = dRem(fx.lockPhase + dt * (0.28 + rfx.speedFrac * 0.24 + fx.overdriveMix * 0.46), 1.0)
    fx.wingBreath = dRem(fx.wingBreath + dt * (0.22 + rfx.speedFrac * 0.30), 1.0)
}

// MARK: - Precision Gundam Optical Geometry & Minimal Icons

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

/// Authentic Gundam SEED Notched Circular Optical Reticle (used for SEED OS Boot Phase 4 & 1st-Person Multi-Lock-On!).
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
    if alpha <= 0.02 || radius < 7.0 {
        return
    }
    let rotDeg = rotPhase * 360.0
    let counterDeg = -rotPhase * 216.0

    let rOut = radius
    for i in 0..<4 {
        let a0 = rotDeg + toDouble(i) * 90.0 + 10.0
        let a1 = a0 + 70.0
        canvas.drawArc(
            cx: cx, cy: cy, radius: rOut,
            startDeg: a0, endDeg: a1,
            color: withAlpha(outerCol, 0.72 * alpha),
            lineWidth: lineW * 1.15, cap: DashLineCap.butt
        )
    }

    let toothCount = detailed ? 12 : 8
    let toothLen = radius * (detailed ? 0.08 : 0.14)
    for i in 0..<toothCount {
        let deg = rotDeg + toDouble(i) * (360.0 / toDouble(toothCount))
        let rad = deg * DASH_PI / 180.0
        let isMajor = (i % 2 == 0)
        let r0 = isMajor ? (rOut - toothLen * 1.15) : (rOut - toothLen * 0.55)
        let r1 = isMajor ? (rOut + toothLen * 0.70) : (rOut + toothLen * 0.25)
        canvas.drawLine(
            x1: cx + dCos(rad) * r0, y1: cy + dSin(rad) * r0,
            x2: cx + dCos(rad) * r1, y2: cy + dSin(rad) * r1,
            color: withAlpha(isMajor ? outerCol : innerCol, (isMajor ? 0.85 : 0.45) * alpha),
            width: isMajor ? (lineW * 1.45) : lineW,
            cap: DashLineCap.butt
        )
    }

    let rIn = radius * 0.72
    for i in 0..<4 {
        let a0 = counterDeg + toDouble(i) * 90.0 + 16.0
        let a1 = a0 + 54.0
        canvas.drawArc(
            cx: cx, cy: cy, radius: rIn,
            startDeg: a0, endDeg: a1,
            color: withAlpha(innerCol, 0.74 * alpha),
            lineWidth: lineW * 1.30, cap: DashLineCap.butt
        )
    }

    fgDrawCrosshairPlus(
        canvas: canvas, cx: cx, cy: cy,
        arm: dClamp(radius * (detailed ? 0.12 : 0.26), 3.5, 10.0),
        color: withAlpha(crossCol, 0.92 * alpha),
        lineW: lineW * 1.15
    )
}

/// Minimalist Nuclear Core Micro-Icon for bottom whisper bar.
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
            x2: cx + dCos(ang) * r * 1.20, y2: cy + dSin(ang) * r * 1.20,
            color: withAlpha(color, 0.90 * alpha), width: lineW * 1.1, cap: DashLineCap.square
        )
    }
}

/// Piercing Cinema Anamorphic Horizontal Lens Flare (like Freedom Ascension key art!).
private func fgDrawAnamorphicFlare(
    canvas: DashCanvas,
    cx: Double,
    cy: Double,
    halfSpan: Double,
    coreRadius: Double,
    coreCol: DashColor,
    streakCol: DashColor,
    alpha: Double
) {
    if alpha <= 0.02 || halfSpan < 4.0 {
        return
    }
    // Outer soft optical bloom
    canvas.drawRadialGlow(
        cx: cx, cy: cy, radius: coreRadius * 2.4,
        innerColor: withAlpha(streakCol, 0.44 * alpha),
        outerColor: withAlpha(streakCol, 0.0)
    )
    // Wide horizontal anamorphic cyan/gold streak (left + right symmetric falloff)
    let streakH = dMax(2.2, coreRadius * 0.42)
    let leftRect = DashRect(x: cx - halfSpan, y: cy - streakH * 0.5, width: halfSpan, height: streakH)
    canvas.fillLinearGradient(
        rect: leftRect, x1: cx - halfSpan, y1: cy, x2: cx, y2: cy,
        colors: [withAlpha(streakCol, 0.0), withAlpha(streakCol, 0.55 * alpha), withAlpha(coreCol, 0.92 * alpha)],
        locations: [0.0, 0.65, 1.0]
    )
    let rightRect = DashRect(x: cx, y: cy - streakH * 0.5, width: halfSpan, height: streakH)
    canvas.fillLinearGradient(
        rect: rightRect, x1: cx, y1: cy, x2: cx + halfSpan, y2: cy,
        colors: [withAlpha(coreCol, 0.92 * alpha), withAlpha(streakCol, 0.55 * alpha), withAlpha(streakCol, 0.0)],
        locations: [0.0, 0.35, 1.0]
    )
    // Crisp razor-thin white central optical spike
    let thinSpan = halfSpan * 0.62
    canvas.drawLine(
        x1: cx - thinSpan, y1: cy, x2: cx + thinSpan, y2: cy,
        color: withAlpha(rgba(255.0, 255.0, 255.0), 0.78 * alpha),
        width: dMax(1.0, coreRadius * 0.14), cap: DashLineCap.round
    )
    // Radiant pure-white sensor core
    canvas.drawRadialGlow(
        cx: cx, cy: cy, radius: coreRadius,
        innerColor: withAlpha(rgba(255.0, 255.0, 255.0), 0.95 * alpha),
        outerColor: withAlpha(coreCol, 0.0)
    )
}

// MARK: - Live-Wallpaper Layer: 3D-CG Freedom Gundam + Always-On Wallpaper Engine VFX

private func fgDrawFreedomLiveWallpaper(
    canvas: DashCanvas,
    sp: DashScreenProfile,
    m: DashScaleMetrics,
    ctx: DashThemeContext,
    fx: FreedomFXState,
    pal: FreedomPalette
) {
    let w = sp.width
    let h = sp.height
    let s = ctx.s
    let rfx = ctx.fx
    let breath = dSin(fx.wingBreath * DASH_PI * 2.0)
    let psActive = 1.0 - fx.standbyMix * 0.80

    // 1. Dynamic Cinema Camera (`cover` aspect-fill -> zero letterbox on 5", 7", 4.3", ZEEHO 6.2", AE3!)
    let zoom = 1.038 + 0.026 * rfx.speedFrac + 0.022 * fx.overdriveMix + 0.008 * breath
    let coverScale = dMax(w / 960.0, h / 540.0) * zoom
    let drawW = 960.0 * coverScale
    let drawH = 540.0 * coverScale

    let gShift = dClamp(s.longitudinalG, -0.8, 0.8) * (1.0 - fx.standbyMix)
    let camCx = w * 0.50 + dSin(fx.animTime * 0.68) * mWx(m, 4.2) - gShift * mWx(m, 8.5)
    let camCy = h * 0.42 + breath * mHy(m, 3.0)

    // Base 3D-CG studio wallpaper (`960x540`)
    canvas.drawImage(
        name: "freedom_wallpaper",
        cx: camCx, cy: camCy,
        width: drawW, height: drawH,
        anchorX: 0.50, anchorY: 0.42,
        rotationDeg: 0.0, scaleX: 1.0, scaleY: 1.0,
        alpha: 1.0, additive: false
    )

    // Exact mapped feature anchors on screen (matching `process_freedom_v3_wallpaper.py` sub-pixel output!)
    let eyeSx = camCx + (0.4236 - 0.50) * drawW
    let eyeSy = camCy + (0.3505 - 0.42) * drawH
    let camSx = camCx + (0.3886 - 0.50) * drawW
    let camSy = camCy + (0.2633 - 0.42) * drawH
    let wingRootX = camCx + (0.58 - 0.50) * drawW
    let wingRootY = camCy + (0.38 - 0.42) * drawH
    let chestX = camCx + (0.46 - 0.50) * drawW
    let chestY = camCy + (0.54 - 0.42) * drawH

    // 2. Always-On VFX 1: Living Additive Wings-of-Light Surge (`freedom_wing_glow`, plusLighter)
    let wingPulse = 0.5 + 0.5 * dSin(fx.animTime * 3.1)
    let glowAlpha = dClamp(
        (0.28 + 0.34 * rfx.speedFrac + 0.28 * rfx.loadOutFrac + 0.38 * fx.overdriveMix + 0.14 * wingPulse + 0.25 * rfx.gearShiftPulse) * psActive,
        0.08,
        0.96
    )
    canvas.drawImage(
        name: "freedom_wing_glow",
        cx: camCx, cy: camCy,
        width: drawW, height: drawH,
        anchorX: 0.50, anchorY: 0.42,
        rotationDeg: 0.0, scaleX: 1.0, scaleY: 1.0,
        alpha: glowAlpha, additive: true
    )

    // 3. Always-On VFX 2: Sleek Wispy Volumetric Wing-of-Light Energy Streams fanning out-right
    let ribbonIntensity = (0.34 + 0.38 * rfx.speedFrac + 0.36 * fx.overdriveMix) * psActive
    if ribbonIntensity > 0.05 {
        let rayAngles: [Double] = [-34.0, -22.0, -10.0, 2.0, 14.0, 28.0, 42.0, 56.0]
        let rayLen = dMax(w, h) * 0.62
        for i in 0..<8 {
            let phase = dRem(fx.scanPhase * 1.15 + toDouble(i) * 0.17, 1.0)
            let wave = dSin(fx.animTime * 2.4 + toDouble(i) * 1.1) * 1.8
            let rad = (rayAngles[i] + wave) * DASH_PI / 180.0
            let rStart = mPx(m, 22.0) + phase * rayLen * 0.28
            let rEnd = rStart + rayLen * (0.32 + 0.32 * phase)
            let ra = dClamp(phase * (1.0 - phase) * 3.8, 0.0, 1.0) * ribbonIntensity
            let col = (i % 3 == 0) ? pal.wingMagenta : ((i % 2 == 0) ? pal.plasmaCyan : pal.royalBlue)
            canvas.drawLine(
                x1: wingRootX + dCos(rad) * rStart,
                y1: wingRootY + dSin(rad) * rStart,
                x2: wingRootX + dCos(rad) * rEnd,
                y2: wingRootY + dSin(rad) * rEnd,
                color: withAlpha(col, 0.22 * ra),
                width: mLine(m, 4.6 + 2.4 * fx.overdriveMix),
                cap: DashLineCap.round
            )
            canvas.drawLine(
                x1: wingRootX + dCos(rad) * rStart,
                y1: wingRootY + dSin(rad) * rStart,
                x2: wingRootX + dCos(rad) * (rStart + (rEnd - rStart) * 0.68),
                y2: wingRootY + dSin(rad) * (rStart + (rEnd - rStart) * 0.68),
                color: withAlpha(lightenColor(col, 0.65), 0.58 * ra),
                width: mLine(m, 1.25),
                cap: DashLineCap.round
            )
        }
    }

    // 4. Deuterion Recharge Inward Emerald Aurora Stream (when regen braking!)
    if fx.regenMix > 0.04 {
        let rg = smoothstep(fx.regenMix)
        canvas.drawRadialGlow(
            cx: chestX, cy: chestY, radius: mPx(m, 110.0),
            innerColor: withAlpha(pal.opticMint, 0.42 * rg),
            outerColor: withAlpha(pal.opticMint, 0.0)
        )
        for i in 0..<18 {
            let ang = hashUnit(i, 9201) * DASH_PI * 2.0
            let p = dRem(fx.regenWavePhase * 1.15 + hashUnit(i, 9202), 1.0)
            let maxR = dMax(w, h) * 0.46
            let r0 = maxR * (1.0 - p * 0.88)
            let r1 = dMax(8.0, r0 - maxR * 0.12)
            let pa = dClamp(p * (1.05 - p) * 3.6, 0.0, 1.0) * rg
            canvas.drawLine(
                x1: chestX + dCos(ang) * r0, y1: chestY + dSin(ang) * r0,
                x2: chestX + dCos(ang) * r1, y2: chestY + dSin(ang) * r1,
                color: withAlpha(i % 3 == 0 ? pal.armorWhite : pal.opticMint, 0.86 * pa),
                width: mLine(m, 2.2), cap: DashLineCap.round
            )
        }
    }

    // 5. Always-On VFX 3: Piercing Anamorphic Cinema Eye & Forehead Camera Lens Flare!
    let eyeIntensity = dClamp(fx.eyeGlow + rfx.gearShiftPulse * 0.75 + fx.overdriveMix * 0.55, 0.14, 1.45) * (1.0 - fx.standbyMix * 0.84)
    let eyeHalfSpan = mWx(m, 34.0 + 48.0 * eyeIntensity + 44.0 * rfx.gearShiftPulse + 32.0 * fx.overdriveMix)
    let eyeStreakCol = fx.overdriveMix > 0.35
        ? mixColor(pal.plasmaCyan, pal.vfinGold, fx.overdriveMix * 0.75)
        : (fx.regenMix > 0.35 ? pal.opticMint : pal.plasmaCyan)
    fgDrawAnamorphicFlare(
        canvas: canvas,
        cx: eyeSx, cy: eyeSy,
        halfSpan: eyeHalfSpan,
        coreRadius: mPx(m, 9.0 + 5.0 * eyeIntensity),
        coreCol: pal.opticMint,
        streakCol: eyeStreakCol,
        alpha: dClamp(0.62 + 0.36 * eyeIntensity, 0.0, 1.0) * (1.0 - fx.standbyMix * 0.78)
    )
    // Forehead main camera emerald glint
    fgDrawAnamorphicFlare(
        canvas: canvas,
        cx: camSx, cy: camSy,
        halfSpan: eyeHalfSpan * 0.42,
        coreRadius: mPx(m, 5.5 + 3.0 * eyeIntensity),
        coreCol: pal.opticMint,
        streakCol: pal.plasmaCyan,
        alpha: dClamp(0.45 + 0.30 * eyeIntensity, 0.0, 0.90) * (1.0 - fx.standbyMix * 0.82)
    )

    // 6. Always-On VFX 4: 3-Layer Wallpaper Engine Ambient Particles (Bokeh + Golden Embers + Space Debris)
    // Layer A: 14 soft out-of-focus cinematic bokeh light orbs drifting gently upward-right (like Ref 2)
    let speedMul = (1.0 + rfx.speedFrac * 1.4 + fx.overdriveMix * 1.2) * (1.0 - fx.standbyMix * 0.72)
    for i in 0..<14 {
        let bx0 = hashUnit(i, 3101)
        let by0 = hashUnit(i, 3102)
        let spF = 0.032 + hashUnit(i, 3103) * 0.045
        let t = dRem(by0 - fx.animTime * spF * (0.65 + 0.35 * speedMul) + 100.0, 1.0)
        let px = dRem(bx0 + fx.animTime * spF * 0.32 + dSin(fx.animTime * 0.9 + toDouble(i)) * 0.015 + 100.0, 1.0) * w
        let py = t * h
        let br = mPx(m, 5.5 + hashUnit(i, 3104) * 13.5)
        let edgeFade = dClamp(t * (1.0 - t) * 5.0, 0.0, 1.0)
        let bCol: DashColor
        if fx.regenMix > 0.45 {
            bCol = pal.opticMint
        } else if i % 4 == 0 {
            bCol = pal.wingMagenta
        } else if i % 3 == 0 {
            bCol = pal.plasmaCyan
        } else {
            bCol = pal.armorWhite
        }
        canvas.drawRadialGlow(
            cx: px, cy: py, radius: br,
            innerColor: withAlpha(bCol, (0.28 + 0.16 * rfx.speedFrac) * edgeFade * psActive),
            outerColor: withAlpha(bCol, 0.0)
        )
    }

    // Layer B: 26 glowing warm golden-orange & plasma-cyan battlefield ember sparks streaming diagonally (like Ref 1)
    for i in 0..<26 {
        let sx0 = hashUnit(i, 3201)
        let sy0 = hashUnit(i, 3202)
        let spd = 0.09 + hashUnit(i, 3203) * 0.16
        let u = dRem(sy0 - fx.animTime * spd * speedMul + 200.0, 1.0)
        let vx = -0.38 - hashUnit(i, 3204) * 0.24
        let px = dRem(sx0 + (1.0 - u) * vx + 200.0, 1.0) * w
        let py = u * h
        let tailLen = mPx(m, (5.0 + 11.0 * rfx.speedFrac + 10.0 * fx.overdriveMix) * (0.6 + hashUnit(i, 3205) * 0.8))
        let fade = dClamp(u * (1.0 - u) * 5.2, 0.0, 1.0)
        let sCol: DashColor
        if fx.regenMix > 0.45 {
            sCol = (i % 2 == 0) ? pal.opticMint : pal.armorWhite
        } else if i % 3 == 0 {
            sCol = pal.plasmaCyan
        } else if i % 5 == 0 {
            sCol = pal.wingMagenta
        } else {
            sCol = (i % 2 == 0) ? pal.vfinGold : pal.emberOrange
        }
        let sAlpha = (0.48 + 0.36 * fx.overdriveMix) * fade * psActive
        canvas.drawLine(
            x1: px, y1: py,
            x2: px - vx * tailLen * 1.15, y2: py + tailLen,
            color: withAlpha(sCol, sAlpha),
            width: mLine(m, 1.3 + hashUnit(i, 3206) * 1.1),
            cap: DashLineCap.round
        )
        canvas.fillCircle(
            cx: px, cy: py, radius: mPx(m, 1.3 + hashUnit(i, 3206) * 0.9),
            color: withAlpha(lightenColor(sCol, 0.55), 0.92 * sAlpha)
        )
    }

    // 7. Phase Shift Down Nocturnal Hangar Veil (when vehicleMainPowerOn == false)
    if fx.standbyMix > 0.02 {
        canvas.fillRect(
            rect: DashRect(x: 0.0, y: 0.0, width: w, height: h),
            color: rgba(4.0, 8.0, 20.0, 0.62 * smoothstep(fx.standbyMix))
        )
    }
}

// MARK: - Minimalist Wallpaper Floating Typography Modules (ZERO Boxes / ZERO Wireframe Clutter)

private func fgDrawMinimalTopWhisper(
    canvas: DashCanvas,
    headerRect: DashRect,
    ctx: DashThemeContext,
    pal: FreedomPalette,
    hasNavLeft: Bool,
    isStandby: Bool,
    psFactor: Double,
    alpha: Double
) {
    if alpha <= 0.02 || headerRect.width < 100.0 {
        return
    }
    let m = ctx.metrics
    let s = ctx.s
    let y = headerRect.minY + mHy(m, 11.0)
    let info = sourceIndicator(s: s, darkStyle: true)

    // Keep status whisper cleanly anchored in the dark-cobalt upper-left sky (leaves right Wings of Light 100% pure!)
    if !hasNavLeft && headerRect.width >= 200.0 {
        let titleTag = isStandby ? "ZGMF-X10A · STANDBY" : "ZGMF-X10A · FREEDOM"
        canvas.drawText(
            text: titleTag,
            x: headerRect.minX + mWx(m, 6.0),
            y: y,
            size: mSp(m, 10.0),
            weight: DashFontWeight.bold,
            color: withAlpha(pal.armorWhite, 0.76 * alpha),
            align: DashTextAlign.left,
            glowColor: rgba(4.0, 10.0, 26.0, 0.80 * alpha),
            kern: 1.4
        )
        canvas.drawText(
            text: "·  \(info.label)",
            x: headerRect.minX + mWx(m, 168.0),
            y: y,
            size: mSp(m, 9.6),
            weight: DashFontWeight.bold,
            color: withAlpha(fgDesaturatePS(info.color, psFactor), 0.90 * alpha),
            align: DashTextAlign.left,
            glowColor: rgba(4.0, 10.0, 26.0, 0.85 * alpha)
        )
    } else {
        canvas.drawText(
            text: info.label,
            x: headerRect.minX + mWx(m, 4.0),
            y: y,
            size: mSp(m, 9.8),
            weight: DashFontWeight.bold,
            color: withAlpha(fgDesaturatePS(info.color, psFactor), 0.90 * alpha),
            align: DashTextAlign.left,
            glowColor: rgba(4.0, 10.0, 26.0, 0.85 * alpha)
        )
    }
}

private func fgDrawWallpaperSpeedSignature(
    canvas: DashCanvas,
    anchorX: Double,
    speedY: Double,
    maxWidth: Double,
    ctx: DashThemeContext,
    fx: FreedomFXState,
    pal: FreedomPalette,
    domain: FreedomModeDomain,
    psFactor: Double,
    compactNav: Double,
    alpha: Double
) {
    if alpha <= 0.02 {
        return
    }
    let m = ctx.metrics
    let s = ctx.s
    let speedInt = iClamp(roundInt(dMax(0.0, s.speedKmh)), 0, 999)
    let speedStr = "\(speedInt)"

    let baseSz = dLerp(mSp(m, 92.0), mSp(m, 62.0), compactNav)
    let speedSz = dClamp(dMin(baseSz, maxWidth * 0.56), mSp(m, 44.0), mSp(m, 114.0))

    // Edge-less subtle atmospheric backdrop glow so white digits stay razor-legible on any lighting
    canvas.drawRadialGradient(
        cx: anchorX + speedSz * 0.85, cy: speedY + mHy(m, 8.0),
        radius: speedSz * 1.45,
        colors: [
            rgba(4.0, 10.0, 28.0, 0.46 * alpha),
            rgba(4.0, 10.0, 28.0, 0.0)
        ],
        locations: [0.0, 1.0]
    )

    // Sleek frameless micro-overline when Full Burst or Regen activates
    let overY = speedY - speedSz * 0.56 - mHy(m, 6.0)
    if fx.overdriveMix > 0.14 {
        let oa = smoothstep(fx.overdriveMix) * alpha
        canvas.drawText(
            text: "FULL BURST // HIGH OUTPUT",
            x: anchorX, y: overY,
            size: mSp(m, 9.5), weight: DashFontWeight.heavy,
            color: withAlpha(pal.vfinGold, 0.96 * oa),
            align: DashTextAlign.left,
            glowColor: withAlpha(pal.wingRed, 0.65 * oa),
            kern: 1.4
        )
    } else if fx.regenMix > 0.20 {
        let ra = smoothstep(fx.regenMix) * alpha
        canvas.drawText(
            text: "DEUTERION RECHARGE",
            x: anchorX, y: overY,
            size: mSp(m, 9.5), weight: DashFontWeight.heavy,
            color: withAlpha(pal.opticMint, 0.95 * ra),
            align: DashTextAlign.left,
            glowColor: withAlpha(pal.opticMint, 0.45 * ra),
            kern: 1.4
        )
    }

    // Colossal frameless ChakraPetch-Bold Speedometer (no leading `000` ghost clutter!)
    let activeAccent = fgDesaturatePS(
        fx.regenMix > 0.35 ? pal.opticMint : mixColor(domain.primary, pal.vfinGold, fx.overdriveMix * 0.85),
        psFactor
    )
    canvas.drawText(
        text: speedStr,
        x: anchorX,
        y: speedY,
        size: speedSz,
        weight: DashFontWeight.heavy,
        color: withAlpha(pal.armorWhite, 0.98 * alpha),
        align: DashTextAlign.left,
        monoDigits: true,
        glowColor: withAlpha(activeAccent, (0.42 + 0.38 * fx.overdriveMix) * alpha),
        skew: -0.07,
        kern: -1.2
    )

    // Clean `KM/H` right beside digit baseline
    let digitCount = strLen(speedStr)
    let unitX = anchorX + speedSz * (digitCount >= 3 ? 1.74 : (digitCount == 2 ? 1.18 : 0.64))
    let unitY = speedY + speedSz * 0.24
    canvas.drawText(
        text: "KM/H",
        x: unitX, y: unitY,
        size: dClamp(speedSz * 0.165, mSp(m, 11.0), mSp(m, 16.0)),
        weight: DashFontWeight.bold,
        color: withAlpha(pal.textSub, 0.88 * alpha),
        align: DashTextAlign.left,
        glowColor: rgba(4.0, 10.0, 26.0, 0.72 * alpha),
        kern: 1.0
    )

    // Slim Glowing Wing-of-Light Accent Underline (replaces bulky stepped reactor grid!)
    let lineY = speedY + speedSz * 0.46 + mHy(m, 8.0)
    let lineW = dClamp(maxWidth * 0.86, mWx(m, 116.0), mWx(m, 178.0))
    let lineH = mHy(m, 2.8)
    canvas.fillRect(
        rect: DashRect(x: anchorX, y: lineY, width: lineW, height: lineH),
        color: rgba(255.0, 255.0, 255.0, 0.18 * alpha)
    )
    let fillFrac = fx.regenMix > 0.25
        ? dClamp(ctx.fx.loadRegenFrac, 0.18, 1.0)
        : dClamp(dMax(ctx.fx.speedFrac, ctx.fx.loadOutFrac), 0.08, 1.0)
    let litW = lineW * fillFrac
    canvas.fillLinearGradient(
        rect: DashRect(x: anchorX, y: lineY, width: litW, height: lineH),
        x1: anchorX, y1: lineY, x2: anchorX + litW, y2: lineY,
        colors: [
            withAlpha(activeAccent, 0.96 * alpha),
            withAlpha(lightenColor(activeAccent, 0.42), 0.98 * alpha)
        ],
        locations: [0.0, 1.0]
    )
    // Bright plasma tip spark at end of underline
    canvas.drawRadialGlow(
        cx: anchorX + litW, cy: lineY + lineH * 0.5, radius: mPx(m, 7.0),
        innerColor: withAlpha(pal.armorWhite, 0.88 * alpha),
        outerColor: withAlpha(activeAccent, 0.0)
    )

    // Frameless Mode & Live Power / G-Force Whisper directly below the accent underline
    let subY = lineY + mHy(m, 16.0)
    let shiftSec = ctx.fx.gearShiftElapsedSec
    let isShifting = (shiftSec >= 0.0 && shiftSec < 0.95)
    let pwrText: String
    let pwrCol: DashColor
    if ctx.signals.hasPower {
        let wVal = s.vehiclePowerWatts ?? ctx.fx.lastValidPowerWatts
        let isReg = wVal < -40.0
        pwrText = isReg ? "\(fmt1(wVal / 1000.0)) kW CHG" : "\(fmt1(wVal / 1000.0)) kW"
        pwrCol = fgDesaturatePS(isReg ? pal.opticMint : (fx.overdriveMix > 0.35 ? pal.vfinGold : pal.armorWhite), psFactor)
    } else {
        let g = s.longitudinalG
        pwrText = "\(dAbs(g) < 0.03 ? "0.00" : fmtSigned2(g)) G"
        pwrCol = fgDesaturatePS(g < -0.05 ? pal.opticMint : pal.armorWhite, psFactor)
    }

    if isShifting {
        let inT = fgEaseOutQuart(dClamp(shiftSec / 0.14, 0.0, 1.0))
        let outT = 1.0 - smoothstep(dClamp((shiftSec - 0.65) / 0.30, 0.0, 1.0))
        let shA = inT * outT * alpha
        let prevG = strLen(ctx.fx.previousGearLabel) > 0 ? ctx.fx.previousGearLabel : "D"
        // Sleek horizontal anamorphic flash behind the mode-shift line (subtle glow so text pops razor-sharp!)
        fgDrawAnamorphicFlare(
            canvas: canvas,
            cx: anchorX + lineW * 0.42, cy: subY,
            halfSpan: lineW * (0.55 + 0.35 * inT),
            coreRadius: mPx(m, 7.0),
            coreCol: domain.primary, streakCol: pal.vfinGold,
            alpha: shA * 0.42
        )
        canvas.drawText(
            text: "MODE SHIFT  \(prevG) >>> \(domain.key) · \(domain.englishTag)",
            x: anchorX, y: subY,
            size: mSp(m, 11.6), weight: DashFontWeight.heavy,
            color: withAlpha(pal.armorWhite, 0.98 * alpha),
            align: DashTextAlign.left,
            glowColor: withAlpha(domain.primary, 0.78 * alpha),
            kern: 0.8
        )
    } else {
        let modeStr = "\(domain.key)  \(domain.englishTag)"
        canvas.drawText(
            text: modeStr,
            x: anchorX, y: subY,
            size: mSp(m, 12.2), weight: DashFontWeight.heavy,
            color: withAlpha(fgDesaturatePS(domain.primary, psFactor), 0.96 * alpha),
            align: DashTextAlign.left,
            glowColor: withAlpha(domain.primary, 0.42 * alpha),
            kern: 0.8
        )
        canvas.drawText(
            text: pwrText,
            x: anchorX + lineW, y: subY,
            size: mSp(m, 12.2), weight: DashFontWeight.bold,
            color: withAlpha(pwrCol, 0.94 * alpha),
            align: DashTextAlign.right,
            monoDigits: true,
            glowColor: rgba(4.0, 10.0, 26.0, 0.72 * alpha)
        )
    }
}

/// Frameless Single-Row Bottom Whisper Strip (Spec v3.3 Battery/Voltage + Spec v3.3 17pt TPMS without "bar" + TRIP).
private func fgDrawMinimalBottomStrip(
    canvas: DashCanvas,
    rect: DashRect,
    ctx: DashThemeContext,
    pal: FreedomPalette,
    psFactor: Double,
    alpha: Double
) {
    if alpha <= 0.02 || rect.width < 120.0 {
        return
    }
    let m = ctx.metrics
    let s = ctx.s
    let bat = ctx.battery
    let cy = rect.midY

    // Left: Nuclear Battery % + Voltage (strictly never leaks phone battery when !bat.hasData) + Range + SEED NOS
    let pctVal = bat.percent
    let batCol: DashColor
    if let p = pctVal {
        batCol = p <= 15 ? pal.wingRed : (p <= 28 ? pal.vfinGold : pal.opticMint)
    } else {
        batCol = pal.plasmaCyan
    }
    let cBat = fgDesaturatePS(batCol, psFactor)

    let lx = rect.minX + mWx(m, 6.0)
    fgDrawNuclearCoreIcon(canvas: canvas, cx: lx + mPx(m, 5.0), cy: cy, r: mPx(m, 5.0), color: cBat, alpha: alpha, lineW: mLine(m, 1.1))

    let batStr: String
    if let p = pctVal {
        if let vt = bat.voltageText {
            batStr = "\(p)%  \(vt)"
        } else {
            batStr = "\(p)%"
        }
    } else {
        if let vt = bat.voltageText {
            batStr = vt
        } else {
            batStr = "--"
        }
    }

    let batX = lx + mPx(m, 15.0)
    canvas.drawText(
        text: batStr,
        x: batX, y: cy,
        size: mSp(m, 13.0), weight: DashFontWeight.heavy,
        color: withAlpha(cBat, 0.96 * alpha),
        align: DashTextAlign.left, monoDigits: true,
        glowColor: rgba(4.0, 10.0, 26.0, 0.75 * alpha)
    )

    // Range & SEED NOS compact whisper right after battery (on non-tiny screens)
    if rect.width >= 440.0 {
        let auxX = batX + mWx(m, strLen(batStr) >= 8 ? 104.0 : 62.0)
        var auxText = ""
        if let rng = s.vehicleRangeKm {
            auxText = "续航 \(fmt0(dMax(0.0, rng))) km"
        } else {
            auxText = "极速 \(fmt0(dMax(0.0, s.maxSpeedKmh)))"
        }
        if hasNitroTankWidget(s: s) && rect.width >= 560.0 {
            auxText = "\(auxText)  ·  SEED \(iClamp(roundInt(s.nitro.levelPercent), 0, 100))%"
        }
        canvas.drawText(
            text: auxText,
            x: auxX, y: cy,
            size: mSp(m, 10.8), weight: DashFontWeight.bold,
            color: withAlpha(pal.textSub, 0.86 * alpha),
            align: DashTextAlign.left, monoDigits: true,
            glowColor: rgba(4.0, 10.0, 26.0, 0.72 * alpha)
        )
    }

    // Center-Right (only when TPMS has samples): Frameless Spec v3.3 TPMS (`17pt` pressure, ZERO "bar" text!)
    if ctx.fx.tireMix > 0.05 && rect.width >= 360.0 {
        let t = ctx.effectiveTires
        let tAlpha = alpha * dClamp(ctx.fx.tireMix, 0.0, 1.0)
        let tx0 = rect.midX + mWx(m, 12.0)

        var fWarn = false
        var fBarStr = "--"
        if let b = t.frontPressureBar {
            if b < 1.8 || b > 3.2 {
                fWarn = true
            }
            fBarStr = fmt1(b)
        }
        var rWarn = false
        var rBarStr = "--"
        if let b = t.rearPressureBar {
            if b < 1.8 || b > 3.2 {
                rWarn = true
            }
            rBarStr = fmt1(b)
        }

        canvas.drawText(
            text: "前",
            x: tx0, y: cy,
            size: mSp(m, 10.5), weight: DashFontWeight.bold,
            color: withAlpha(fgDesaturatePS(fWarn ? pal.wingRed : pal.vfinGold, psFactor), 0.90 * tAlpha),
            align: DashTextAlign.left
        )
        canvas.drawText(
            text: fBarStr,
            x: tx0 + mWx(m, 14.0), y: cy,
            size: mSp(m, 17.0), weight: DashFontWeight.heavy,
            color: withAlpha(fWarn ? pal.wingRed : pal.armorWhite, 0.96 * tAlpha),
            align: DashTextAlign.left, monoDigits: true,
            glowColor: rgba(4.0, 10.0, 26.0, 0.75 * tAlpha)
        )
        if let ft = t.frontTemperatureC {
            canvas.drawText(
                text: "\(fmt0(ft))°C",
                x: tx0 + mWx(m, 48.0), y: cy + mHy(m, 1.0),
                size: mSp(m, 9.5), weight: DashFontWeight.bold,
                color: withAlpha(pal.textSub, 0.78 * tAlpha),
                align: DashTextAlign.left, monoDigits: true
            )
        }

        let tx1 = tx0 + mWx(m, 88.0)
        canvas.drawText(
            text: "后",
            x: tx1, y: cy,
            size: mSp(m, 10.5), weight: DashFontWeight.bold,
            color: withAlpha(fgDesaturatePS(rWarn ? pal.wingRed : pal.vfinGold, psFactor), 0.90 * tAlpha),
            align: DashTextAlign.left
        )
        canvas.drawText(
            text: rBarStr,
            x: tx1 + mWx(m, 14.0), y: cy,
            size: mSp(m, 17.0), weight: DashFontWeight.heavy,
            color: withAlpha(rWarn ? pal.wingRed : pal.armorWhite, 0.96 * tAlpha),
            align: DashTextAlign.left, monoDigits: true,
            glowColor: rgba(4.0, 10.0, 26.0, 0.75 * tAlpha)
        )
        if let rt = t.rearTemperatureC {
            canvas.drawText(
                text: "\(fmt0(rt))°C",
                x: tx1 + mWx(m, 48.0), y: cy + mHy(m, 1.0),
                size: mSp(m, 9.5), weight: DashFontWeight.bold,
                color: withAlpha(pal.textSub, 0.78 * tAlpha),
                align: DashTextAlign.left, monoDigits: true
            )
        }
    }

    // Far-Right: TRIP + Clock
    let tripKm = fmt1(dMax(0.0, s.displayedTripDistanceKm))
    canvas.drawText(
        text: "TRIP \(tripKm) km  ·  \(snapshotClockText(s))",
        x: rect.maxX - mWx(m, 6.0), y: cy,
        size: mSp(m, 11.2), weight: DashFontWeight.bold,
        color: withAlpha(pal.armorWhite, 0.90 * alpha),
        align: DashTextAlign.right, monoDigits: true,
        glowColor: rgba(4.0, 10.0, 26.0, 0.76 * alpha)
    )
}

// MARK: - Faithful 4-Phase Gundam SEED OS Boot Sequence (0.00 .. 2.85s)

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

    let bgAlpha: Double
    if bootSec < 2.35 {
        bgAlpha = 1.0
    } else {
        bgAlpha = 1.0 - smoothstep(dClamp((bootSec - 2.35) / 0.34, 0.0, 1.0))
    }
    if bgAlpha <= 0.01 {
        return
    }

    canvas.fillRect(rect: DashRect(x: 0.0, y: 0.0, width: w, height: h), color: withAlpha(pal.zaftIndigo, bgAlpha))
    canvas.drawRadialGradient(
        cx: cx, cy: cy, radius: dMax(w, h) * 0.72,
        colors: [
            withAlpha(rgba(44.0, 74.0, 210.0), 0.52 * bgAlpha),
            withAlpha(pal.zaftIndigo, 0.0)
        ],
        locations: [0.0, 1.0]
    )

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

    // PHASE 1 (0.00 .. 0.55s): ZAFT Crest + "MOBILE SUIT NEO OPERATION SYSTEM"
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

    // PHASE 2 (0.55 .. 1.85s) & PHASE 3 (1.85 .. 2.35s)
    if bootSec < 2.48 {
        let fadeOut = bootSec < 2.35 ? 1.0 : (1.0 - smoothstep(dClamp((bootSec - 2.35) / 0.13, 0.0, 1.0)))
        let frameOpen = fgEaseOutCubic(dClamp((bootSec - 0.55) / 0.18, 0.0, 1.0))
        let panelDrop = fgEaseOutQuart(dClamp((bootSec - 0.58) / 0.22, 0.0, 1.0))

        let frameW = osBounds.width * (0.25 + 0.75 * frameOpen)
        let frameRect = DashRect(x: osBounds.midX - frameW * 0.5, y: osBounds.minY, width: frameW, height: osBounds.height)
        let lw = mLine(m, 1.4)
        canvas.strokePath(path: fgChamferRectPath(rect: frameRect, cut: 2.0), color: withAlpha(pal.osYellow, 0.90 * fadeOut), lineWidth: lw)
        let innerF = frameRect.insetBy(dx: mPx(m, 4.0), dy: mPx(m, 4.0))
        canvas.strokePath(path: fgChamferRectPath(rect: innerF, cut: 1.0), color: withAlpha(pal.osYellow, 0.45 * fadeOut), lineWidth: lw * 0.7)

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

                canvas.drawText(
                    text: initials[i],
                    x: initX, y: ry,
                    size: initSz, weight: DashFontWeight.heavy,
                    color: withAlpha(pal.osCrimson, 0.98 * fadeOut),
                    align: DashTextAlign.left,
                    glowColor: withAlpha(pal.osCrimson, 0.68 * fadeOut)
                )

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

                if sweep > 0.02 && sweep < 0.98 {
                    canvas.drawLine(
                        x1: splitX, y1: ry - rowStep * 0.42,
                        x2: splitX, y2: ry + rowStep * 0.42,
                        color: withAlpha(pal.armorWhite, 0.90 * fadeOut), width: mLine(m, 2.2)
                    )
                }
            }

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

    // PHASE 4 (2.35 .. 2.85s): Panoramic Cockpit Optical Reticle Iris revealing the V3 3D-CG Wallpaper!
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

        let flash = dClamp(1.0 - dAbs(p4 - 0.22) * 3.8, 0.0, 1.0)
        if flash > 0.02 {
            canvas.drawRadialGlow(
                cx: icx, cy: icy, radius: irisR * 0.65,
                innerColor: withAlpha(pal.osYellow, 0.48 * flash),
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
    let activeAccent = fgDesaturatePS(mixColor(domain.primary, pal.vfinGold, fx.overdriveMix * 0.60), psFactor)
    let stage = resolveResponsiveStage(ctx: ctx, policy: UpperLayoutPolicy.swapUpperLeftWidget)
    let work = stage.workRect
    let navMix = stage.navMixEase

    let hasTopLeftKeepout = (sp.floatingAnchor == KeepoutAnchor.topLeft && sp.floatingKeepout != nil)
    let hasBottomRightKeepout = (sp.floatingAnchor == KeepoutAnchor.bottomRight && sp.floatingKeepout != nil)

    // =========================================================================
    // LAYER 1 (FULL-BLEED, BEFORE clipOutKeepouts):
    // 3D-CG Live Wallpaper + Additive Wings-of-Light + Anamorphic Eye Flare + 3-Layer Ambient Particles
    // =========================================================================
    fgDrawFreedomLiveWallpaper(canvas: canvas, sp: sp, m: m, ctx: ctx, fx: fx, pal: pal)

    if fx.bootActive {
        fgDrawSeedBootBackdropFullBleed(canvas: canvas, sp: sp, pal: pal, bootSec: fx.bootElapsedSec)
    }

    // =========================================================================
    // LAYER 2 (STRICTLY INSIDE clipOutKeepouts + Minimalist Wallpaper Typography):
    // =========================================================================
    canvas.save()
    canvas.clipOutKeepouts()
    canvas.setFontDesign(design: DashFontDesign.mecha)

    let hudBootAlpha = fx.bootActive ? smoothstep(dClamp((fx.bootElapsedSec - 2.35) / 0.36, 0.0, 1.0)) : 1.0

    if hudBootAlpha > 0.02 {
        // 1. Minimalist Top Whisper Corners (clear of any keepout & Nav)
        let headerH = mHy(m, 24.0)
        let hdrFull = DashRect(
            x: stage.upperFreeRect.minX + mWx(m, 14.0),
            y: work.minY + mHy(m, 2.0),
            width: dMax(100.0, stage.upperFreeRect.width - mWx(m, 24.0)),
            height: headerH
        )
        let hdrNavX0 = stage.navDockedLeft ? (stage.navSlot.rect.maxX + mWx(m, 10.0)) : (stage.upperFreeRect.minX + mWx(m, 14.0))
        let hdrNavX1 = stage.navDockedLeft ? (stage.upperFreeRect.maxX - mWx(m, 10.0)) : (stage.navSlot.rect.minX - mWx(m, 10.0))
        let hdrNav = DashRect(x: hdrNavX0, y: work.minY + mHy(m, 2.0), width: dMax(100.0, hdrNavX1 - hdrNavX0), height: headerH)
        let headerRect = lerpRect(hdrFull, hdrNav, navMix)

        fgDrawMinimalTopWhisper(
            canvas: canvas, headerRect: headerRect, ctx: ctx, pal: pal,
            hasNavLeft: (stage.navSlot.isVisible && stage.navDockedLeft) || hasTopLeftKeepout,
            isStandby: fx.standbyMix > 0.5, psFactor: psFactor, alpha: hudBootAlpha
        )

        // 2. Pluggable Seamless Navigation Viewport (dissolves smoothly into left sky when active!)
        if stage.navSlot.isVisible {
            let navPal = fgToDashPalette(pal, accent: activeAccent)
            drawNavViewportWidget(
                canvas: canvas,
                slot: stage.navSlot,
                slideOffsetX: stage.navSlideOffsetX,
                ctx: ctx,
                pal: navPal,
                frameStyle: NavFrameStyle.seamlessVignette
            )
        }

        // 3. Left Negative-Space Floating Speed & Mode Signature (ZERO boxes, glides cleanly under Nav if mounted!)
        let speedAnchorX: Double
        let speedCenterY: Double
        let speedMaxW: Double
        if hasTopLeftKeepout {
            speedAnchorX = work.minX + mWx(m, 24.0)
            speedCenterY = dMin(work.maxY - mHy(m, 92.0), stage.upperFreeRect.maxY + mHy(m, 54.0))
            speedMaxW = dClamp(work.width * 0.28, mWx(m, 150.0), mWx(m, 240.0))
        } else {
            let baseAnchorX = work.minX + mWx(m, 24.0)
            let cruiseY = work.minY + work.height * 0.44
            let navY = dMin(work.maxY - mHy(m, 84.0), dMax(stage.navSlot.rect.maxY + mHy(m, 48.0), work.minY + work.height * 0.67))
            speedAnchorX = baseAnchorX
            speedCenterY = dLerp(cruiseY, navY, navMix)
            speedMaxW = dClamp(work.width * 0.28, mWx(m, 154.0), mWx(m, 250.0))
        }

        fgDrawWallpaperSpeedSignature(
            canvas: canvas,
            anchorX: speedAnchorX,
            speedY: speedCenterY,
            maxWidth: speedMaxW,
            ctx: ctx,
            fx: fx,
            pal: pal,
            domain: domain,
            psFactor: psFactor,
            compactNav: navMix,
            alpha: dClamp(1.0 - fx.standbyMix * 1.40, 0.0, 1.0) * hudBootAlpha
        )

        // 4. Frameless Standby Movie-Title Whisper (when vehicleMainPowerOn == false)
        if fx.standbyMix > 0.06 {
            let stA = smoothstep(fx.standbyMix) * hudBootAlpha
            let stX = speedAnchorX
            let stY = work.minY + work.height * 0.44
            canvas.drawText(
                text: "ZGMF-X10A // STANDBY",
                x: stX, y: stY - mHy(m, 18.0),
                size: mSp(m, 10.5), weight: DashFontWeight.bold,
                color: withAlpha(pal.plasmaCyan, 0.86 * stA),
                align: DashTextAlign.left, kern: 1.6
            )
            canvas.drawText(
                text: "PHASE SHIFT STANDBY",
                x: stX, y: stY + mHy(m, 4.0),
                size: mSp(m, 20.0), weight: DashFontWeight.heavy,
                color: withAlpha(pal.armorWhite, 0.94 * stA),
                align: DashTextAlign.left,
                glowColor: withAlpha(pal.royalBlue, 0.45 * stA),
                kern: 0.8
            )
            canvas.drawText(
                text: "装甲待机 · 请开启车辆电源启动系统",
                x: stX, y: stY + mHy(m, 26.0),
                size: mSp(m, 10.5), weight: DashFontWeight.bold,
                color: withAlpha(pal.textSub, 0.80 * stA),
                align: DashTextAlign.left
            )
        }

        // 5. Mid-Ride Live Switch Brief Optical Sweep (non-blocking)
        if fx.psSweepElapsed >= 0.0 && fx.psSweepElapsed < 0.85 {
            let p = dClamp(fx.psSweepElapsed / 0.85, 0.0, 1.0)
            let sy = work.minY + work.height * p
            let beamH = mHy(m, 16.0)
            let a = (1.0 - p) * 0.78 * hudBootAlpha
            let r = DashRect(x: work.minX, y: sy - beamH, width: work.width, height: beamH * 2.0)
            canvas.fillLinearGradient(
                rect: r, x1: r.midX, y1: r.minY, x2: r.midX, y2: r.maxY,
                colors: [
                    withAlpha(pal.plasmaCyan, 0.0),
                    withAlpha(pal.plasmaCyan, 0.45 * a),
                    withAlpha(pal.armorWhite, 0.78 * a),
                    withAlpha(pal.wingMagenta, 0.0)
                ],
                locations: [0.0, 0.44, 0.52, 1.0]
            )
        }

        // 6. Frameless Single-Row Bottom Whisper Strip (Battery + Voltage + Range + TPMS + TRIP)
        let botH = mHy(m, 28.0)
        let botW: Double
        if hasBottomRightKeepout {
            if let fk = sp.floatingKeepout {
                botW = dMax(120.0, fk.minX - work.minX - mWx(m, 20.0))
            } else {
                botW = dMax(120.0, work.width - mWx(m, 20.0))
            }
        } else {
            botW = dMax(120.0, work.width - mWx(m, 20.0))
        }
        let botRect = DashRect(x: work.minX + mWx(m, 10.0), y: work.maxY - botH - mHy(m, 4.0), width: botW, height: botH)
        fgDrawMinimalBottomStrip(canvas: canvas, rect: botRect, ctx: ctx, pal: pal, psFactor: psFactor, alpha: hudBootAlpha)
    }

    // 7. Faithful 4-Phase Gundam SEED OS Boot Overlay (when active)
    if fx.bootActive {
        fgDrawSeedOSBootOverlay(
            canvas: canvas, workRect: work, safeUpperRect: stage.upperFreeRect,
            sp: sp, m: m, pal: pal, bootSec: fx.bootElapsedSec
        )
    }

    canvas.restore()
}

// MARK: - First-Person Cockpit "五彩大炮" (HiMAT Full Burst) Lock-On & Rainbow Sweep Helpers

private func fgSqrt(_ v: Double) -> Double {
    if v <= 0.0 {
        return 0.0
    }
    var x = dMax(1.0, v * 0.5)
    for iter in 0..<8 {
        if iter >= 0 {
            x = 0.5 * (x + v / x)
        }
    }
    return x
}

/// Draws an angled first-person Freedom peripheral weapon barrel protruding from a cockpit screen edge.
private func fgDrawFirstPersonCannonBarrel(
    canvas: DashCanvas,
    baseX: Double,
    baseY: Double,
    muzzleX: Double,
    muzzleY: Double,
    halfWidth: Double,
    accentCol: DashColor,
    chargeGlow: Double,
    alpha: Double,
    lineW: Double
) {
    let dx = muzzleX - baseX
    let dy = muzzleY - baseY
    let dist = dMax(1.0, fgSqrt(dx * dx + dy * dy))
    let nx = -dy / dist
    let ny = dx / dist

    let p = DashPath()
    p.moveTo(baseX + nx * halfWidth * 1.45, baseY + ny * halfWidth * 1.45)
    p.lineTo(muzzleX + nx * halfWidth * 0.78, muzzleY + ny * halfWidth * 0.78)
    p.lineTo(muzzleX - nx * halfWidth * 0.78, muzzleY - ny * halfWidth * 0.78)
    p.lineTo(baseX - nx * halfWidth * 1.45, baseY - ny * halfWidth * 1.45)
    p.close()

    canvas.fillPath(path: p, color: rgba(16.0, 24.0, 44.0, 0.92 * alpha))
    canvas.strokePath(path: p, color: withAlpha(lightenColor(accentCol, 0.35), 0.76 * alpha), lineWidth: lineW)

    // Glowing plasma cooling channel along the barrel spine
    canvas.drawLine(
        x1: baseX + dx * 0.25, y1: baseY + dy * 0.25,
        x2: muzzleX - dx * 0.08, y2: muzzleY - dy * 0.08,
        color: withAlpha(accentCol, (0.45 + 0.55 * chargeGlow) * alpha),
        width: dMax(2.0, halfWidth * 0.36), cap: DashLineCap.round
    )

    // Intense charging/firing muzzle energy core
    if chargeGlow > 0.04 {
        canvas.drawRadialGlow(
            cx: muzzleX, cy: muzzleY, radius: halfWidth * (2.6 + 2.4 * chargeGlow),
            innerColor: withAlpha(accentCol, 0.72 * chargeGlow * alpha),
            outerColor: withAlpha(accentCol, 0.0)
        )
        canvas.drawRadialGlow(
            cx: muzzleX, cy: muzzleY, radius: halfWidth * (1.2 + 0.9 * chargeGlow),
            innerColor: withAlpha(rgba(255.0, 255.0, 255.0), 0.96 * chargeGlow * alpha),
            outerColor: withAlpha(accentCol, 0.0)
        )
    }
}

/// Draws a blazing multi-layered Freedom Full-Burst Rainbow Cannon beam + ionized sweeping plasma wake!
private func fgDrawRainbowSweepBeam(
    canvas: DashCanvas,
    muzzleX: Double,
    muzzleY: Double,
    aimX: Double,
    aimY: Double,
    prevAimX: Double,
    prevAimY: Double,
    outerCol: DashColor,
    midCol: DashColor,
    beamWidth: Double,
    railgunRings: Bool,
    alpha: Double
) {
    if alpha <= 0.02 {
        return
    }
    // 1. Translucent sweeping ionized plasma wake fan trailing behind the moving beam!
    let wake = DashPath()
    wake.moveTo(muzzleX, muzzleY)
    wake.lineTo(aimX, aimY)
    wake.lineTo(prevAimX, prevAimY)
    wake.close()
    canvas.fillPath(path: wake, color: withAlpha(outerCol, 0.20 * alpha))

    // 2. Three-layer super-heated plasma beam blast (outer bloom -> vivid chroma -> searing white core)
    canvas.drawLine(
        x1: muzzleX, y1: muzzleY, x2: aimX, y2: aimY,
        color: withAlpha(outerCol, 0.36 * alpha),
        width: beamWidth * 2.5, cap: DashLineCap.round
    )
    canvas.drawLine(
        x1: muzzleX, y1: muzzleY, x2: aimX, y2: aimY,
        color: withAlpha(midCol, 0.88 * alpha),
        width: beamWidth * 1.15, cap: DashLineCap.round
    )
    canvas.drawLine(
        x1: muzzleX, y1: muzzleY, x2: aimX, y2: aimY,
        color: withAlpha(rgba(255.0, 255.0, 255.0), 0.98 * alpha),
        width: dMax(2.2, beamWidth * 0.42), cap: DashLineCap.round
    )

    // 3. Optional Xiphias Railgun electromagnetic shockwave rings along the beam
    if railgunRings {
        for rIdx in 1...3 {
            let f = 0.14 * toDouble(rIdx)
            let rx = dLerp(muzzleX, aimX, f)
            let ry = dLerp(muzzleY, aimY, f)
            canvas.drawArc(
                cx: rx, cy: ry, radius: beamWidth * (0.9 + 0.35 * toDouble(rIdx)),
                startDeg: 0.0, endDeg: 360.0,
                color: withAlpha(lightenColor(midCol, 0.40), 0.72 * alpha),
                lineWidth: 1.6, cap: DashLineCap.butt
            )
        }
    }

    // 4. Blazing plasma impact flare at beam endpoint
    canvas.drawRadialGlow(
        cx: aimX, cy: aimY, radius: beamWidth * 2.6,
        innerColor: withAlpha(rgba(255.0, 255.0, 255.0), 0.94 * alpha),
        outerColor: withAlpha(outerCol, 0.0)
    )
}

/// Draws a multi-ring plasma explosion + starburst flare when a sweeping rainbow cannon hits a locked target!
private func fgDrawTargetExplosion(
    canvas: DashCanvas,
    cx: Double,
    cy: Double,
    progress: Double,
    color: DashColor,
    baseR: Double,
    alpha: Double,
    lineW: Double
) {
    if progress <= 0.0 || progress >= 1.0 || alpha <= 0.02 {
        return
    }
    let fade = 1.0 - smoothstep(dClamp((progress - 0.25) / 0.75, 0.0, 1.0))
    let r = baseR * (0.45 + 2.2 * fgEaseOutQuart(progress))

    canvas.drawRadialGlow(
        cx: cx, cy: cy, radius: r * 1.15,
        innerColor: withAlpha(rgba(255.0, 255.0, 255.0), 0.92 * fade * alpha),
        outerColor: withAlpha(color, 0.0)
    )
    canvas.drawArc(
        cx: cx, cy: cy, radius: r, startDeg: 0.0, endDeg: 360.0,
        color: withAlpha(color, 0.88 * fade * alpha),
        lineWidth: lineW * (1.8 * fade + 0.6), cap: DashLineCap.round
    )
    canvas.drawArc(
        cx: cx, cy: cy, radius: r * 0.62, startDeg: 0.0, endDeg: 360.0,
        color: withAlpha(rgba(255.0, 248.0, 210.0), 0.75 * fade * alpha),
        lineWidth: lineW, cap: DashLineCap.round
    )
    // 8-ray impact starburst
    for i in 0..<8 {
        let ang = (toDouble(i) * 45.0 + 22.5) * DASH_PI / 180.0
        let r0 = r * 0.22
        let r1 = r * (i % 2 == 0 ? 1.38 : 0.95)
        canvas.drawLine(
            x1: cx + dCos(ang) * r0, y1: cy + dSin(ang) * r0,
            x2: cx + dCos(ang) * r1, y2: cy + dSin(ang) * r1,
            color: withAlpha(i % 2 == 0 ? rgba(255.0, 255.0, 255.0) : color, 0.86 * fade * alpha),
            width: lineW * 1.3, cap: DashLineCap.round
        )
    }
}

// MARK: - Custom Full-Bleed Nitro Effect (`nitroEntry: drawFreedomNitroEffect`)
// 100% First-Person Panoramic Cockpit POV:
//   Beat 1 (0.00..0.68s): Multi-Lock-On Cascade (`LOCK 01..08` SEED notched green/amber reticles snapping sequentially!)
//   Beat 2 (0.68..2.35s): "五彩大炮" HiMAT Full-Burst 5-Color Rainbow Cannon Firing & Sweeping Barrage with chain explosions!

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
    if scheme.isPrism {
        primaryBeam = nitroPrismColor(hueTurn: prismHue, sat: 0.92, bri: 1.0)
        secondaryBeam = nitroPrismColor(hueTurn: prismHue + 0.30, sat: 0.88, bri: 1.0)
    } else {
        primaryBeam = scheme.streakPriDark
        secondaryBeam = scheme.streakSecDark
    }

    // 2.60s repeating tactical Multi-Lock -> Rainbow Cannon Sweep cycle driven by continuous `fx.effectTime`!
    // Subtract `strobeDelaySec` so Beat 1 (Multi-Lock Cascade) begins right as Stage-2/3 takeover starts,
    // while static single-frame snapshots (`didSnap`, where effectTime = strobeDelay + 1.22) land right in peak 5-color sweep!
    let strobeHold = dClamp(ctx.s.nitro.strobeDelaySec, 0.0, 3.0)
    let rawT = dMax(0.0, fx.effectTime - strobeHold)
    let cycleT = dRem(rawT, 2.60)
    let isFiring = (cycleT >= 0.68 && cycleT < 2.38)
    let fireP = isFiring ? dClamp((cycleT - 0.68) / 1.55, 0.0, 1.0) : 0.0
    let chargeGlow = cycleT < 0.68 ? smoothstep(cycleT / 0.68) : (isFiring ? 1.0 : dClamp(1.0 - (cycleT - 2.38) / 0.22, 0.0, 1.0))

    // 8 forward battle-space target positions (upper/mid panoramic canopy zone, well above lower speed readout)
    let tgtXs: [Double] = [0.18, 0.29, 0.38, 0.47, 0.56, 0.66, 0.76, 0.84]
    let tgtYs: [Double] = [0.24, 0.43, 0.21, 0.36, 0.28, 0.42, 0.22, 0.37]
    let tgtLabels: [String] = ["TGT 01", "TGT 02", "TGT 03", "TGT 04", "TGT 05", "TGT 06", "TGT 07", "TGT 08"]
    let tgtHitP: [Double] = [0.10, 0.16, 0.38, 0.58, 0.74, 0.28, 0.20, 0.12]
    let tgtCols: [DashColor] = [
        pal.wingMagenta, pal.vfinGold, pal.opticMint, pal.plasmaCyan,
        pal.wingMagenta, pal.opticMint, pal.emberOrange, pal.plasmaCyan
    ]

    canvas.save()
    canvas.setFontDesign(design: DashFontDesign.mecha)

    // =========================================================================
    // STAGE 2–3: OPAQUE FIRST-PERSON PANORAMIC COCKPIT "五彩大炮" TAKEOVER
    // =========================================================================
    let voidAlpha = smoothstep(dClamp(tMix / 0.64, 0.0, 1.0))
    if voidAlpha > 0.008 {
        // High-frequency cockpit recoil shake during rainbow beam firing!
        let shakeMag = isFiring ? (1.0 - fireP * 0.35) * voidAlpha : 0.0
        let shakeX = dSin(rawT * 58.0) * mWx(m, 2.8) * shakeMag
        let shakeY = dCos(rawT * 67.0) * mHy(m, 2.2) * shakeMag

        // 1. Deep Cosmic Era Battle-Space Void
        canvas.fillRect(rect: DashRect(x: 0.0, y: 0.0, width: w, height: h), color: withAlpha(rgba(4.0, 7.0, 18.0), voidAlpha))
        canvas.drawRadialGradient(
            cx: cx + shakeX, cy: h * 0.36 + shakeY, radius: dMax(w, h) * 0.75,
            colors: [
                withAlpha(rgba(22.0, 42.0, 108.0), (0.50 + 0.22 * chargeGlow) * voidAlpha),
                withAlpha(rgba(4.0, 7.0, 18.0), 0.0)
            ],
            locations: [0.0, 1.0]
        )

        // 2. Curved Panoramic Cockpit Monitor Optical Grid Lines (authentic Gundam SEED 1st-person HUD!)
        let gridCol = withAlpha(pal.opticMint, 0.18 * voidAlpha)
        let panCy = h * 0.36 + shakeY
        canvas.drawLine(x1: 0.0, y1: panCy, x2: w, y2: panCy, color: gridCol, width: 1.0)
        canvas.drawLine(x1: cx + shakeX, y1: mHy(m, 24.0), x2: cx + shakeX, y2: h * 0.62, color: gridCol, width: 1.0)
        canvas.drawArc(cx: cx + shakeX, cy: panCy, radius: dMin(w, h) * 0.30, startDeg: 0.0, endDeg: 360.0, color: withAlpha(pal.opticMint, 0.20 * voidAlpha), lineWidth: 1.1, cap: DashLineCap.butt)
        canvas.drawArc(cx: cx + shakeX, cy: panCy, radius: dMin(w, h) * 0.56, startDeg: 195.0, endDeg: 345.0, color: withAlpha(pal.vfinGold, 0.22 * voidAlpha), lineWidth: 1.1, cap: DashLineCap.butt)

        // 3. 56 First-Person Radial Warp Starlight Streaks rushing past the pilot canopy!
        let maxR = dMax(w, h) * 0.76
        for i in 0..<56 {
            let ang = hashUnit(i, 5401) * DASH_PI * 2.0
            let phase = dRem(fx.shuttlePhase + hashUnit(i, 5402), 1.0)
            let r0 = maxR * (0.08 + phase * phase * 0.76)
            let len = maxR * (0.05 + phase * 0.22 * intensity)
            let r1 = r0 + len
            let sAlpha = dClamp(phase * (1.15 - phase) * 2.2, 0.0, 1.0) * voidAlpha * sMix
            let col = i % 3 == 0 ? pal.armorWhite : (i % 2 == 0 ? pal.plasmaCyan : primaryBeam)
            canvas.drawLine(
                x1: cx + shakeX + dCos(ang) * r0, y1: panCy + dSin(ang) * r0,
                x2: cx + shakeX + dCos(ang) * r1, y2: panCy + dSin(ang) * r1,
                color: withAlpha(col, 0.72 * sAlpha),
                width: mLine(m, 1.0 + phase * 1.9), cap: DashLineCap.round
            )
        }

        // 4. BEAT 1 & ONGOING: 8 Cascading SEED Multi-Lock-On Target Reticles + Optical Fire-Control Links!
        let lockBaseR = mPx(m, 18.0)
        for i in 0..<8 {
            let snapStart = toDouble(i) * 0.072
            if cycleT >= snapStart {
                let lockT = dClamp((cycleT - snapStart) / 0.16, 0.0, 1.0)
                let panDrift = isFiring ? dSin(fireP * DASH_PI + toDouble(i)) * mWx(m, 10.0) : 0.0
                let tx = tgtXs[i] * w + shakeX + panDrift
                let ty = tgtYs[i] * h + shakeY
                let isHit = isFiring && (fireP >= tgtHitP[i])
                let curR = lockBaseR * (2.35 - 1.35 * fgEaseOutQuart(lockT))
                let retCol = isHit ? pal.osCrimson : (i % 2 == 0 ? pal.opticMint : pal.vfinGold)
                let retFade = isHit ? dClamp(1.0 - (fireP - tgtHitP[i]) * 2.2, 0.28, 1.0) : 1.0

                // Thin curved emerald fire-control link from cockpit center cross to each locked target!
                let linkPath = DashPath()
                linkPath.moveTo(cx + shakeX, panCy)
                linkPath.quadTo((cx + tx) * 0.5, dMin(panCy, ty) - mHy(m, 18.0), tx, ty)
                canvas.strokePath(
                    path: linkPath,
                    color: withAlpha(isHit ? pal.vfinGold : pal.opticMint, 0.28 * lockT * retFade * voidAlpha),
                    lineWidth: 1.0
                )

                // SEED circular notched target-lock caliper
                fgDrawSeedOpticalReticle(
                    canvas: canvas, cx: tx, cy: ty, radius: curR,
                    rotPhase: dRem(rawT * 0.75 + toDouble(i) * 0.13, 1.0),
                    outerCol: retCol, innerCol: pal.vfinGold, crossCol: pal.osCrimson,
                    alpha: 0.92 * lockT * retFade * voidAlpha, lineW: mLine(m, 1.4), detailed: false
                )

                canvas.drawText(
                    text: isHit ? "HIT" : tgtLabels[i],
                    x: tx, y: ty - curR - mHy(m, 7.0),
                    size: mSp(m, 8.6), weight: DashFontWeight.heavy,
                    color: withAlpha(isHit ? pal.vfinGold : retCol, 0.94 * lockT * retFade * voidAlpha),
                    align: DashTextAlign.center, monoDigits: true
                )
            }
        }

        // 5. BEAT 2: "五彩大炮" 5-COLOR RAINBOW CANNON FIRING & SWEEPING BARRAGE FROM 1ST-PERSON EDGES!
        let m1X = w * 0.07 + shakeX
        let m1Y = h * 0.13 + shakeY
        let m2X = w * 0.93 + shakeX
        let m2Y = h * 0.13 + shakeY
        let m3X = w * 0.06 + shakeX
        let m3Y = h * 0.76 + shakeY
        let m4X = w * 0.94 + shakeX
        let m4Y = h * 0.76 + shakeY
        let m5X = w * 0.80 + shakeX
        let m5Y = h * 0.90 + shakeY

        if isFiring {
            let beamFade = dClamp(fireP / 0.08, 0.0, 1.0) * dClamp((1.0 - fireP) / 0.16, 0.0, 1.0) * voidAlpha
            let prevP = dMax(0.0, fireP - 0.14)
            let bwHeavy = mLine(m, 9.5)
            let bwRail = mLine(m, 6.2)
            let bwRifle = mLine(m, 5.4)

            // Beam 1 (Top-Left M100 Balaena): MAGENTA-PINK heavy plasma beam sweeping TGT 01 -> TGT 05!
            let b1X = dLerp(tgtXs[0] * w, tgtXs[4] * w + mWx(m, 40.0), smoothstep(fireP)) + shakeX
            let b1Y = dLerp(tgtYs[0] * h, tgtYs[4] * h - mHy(m, 12.0), smoothstep(fireP)) + shakeY
            let b1Px = dLerp(tgtXs[0] * w, tgtXs[4] * w + mWx(m, 40.0), smoothstep(prevP)) + shakeX
            let b1Py = dLerp(tgtYs[0] * h, tgtYs[4] * h - mHy(m, 12.0), smoothstep(prevP)) + shakeY
            fgDrawRainbowSweepBeam(
                canvas: canvas, muzzleX: m1X, muzzleY: m1Y,
                aimX: b1X, aimY: b1Y, prevAimX: b1Px, prevAimY: b1Py,
                outerCol: pal.wingMagenta, midCol: rgba(255.0, 120.0, 200.0),
                beamWidth: bwHeavy, railgunRings: false, alpha: beamFade
            )

            // Beam 2 (Top-Right M100 Balaena): ELECTRIC PLASMA-CYAN heavy plasma beam sweeping TGT 08 -> TGT 04!
            let b2X = dLerp(tgtXs[7] * w, tgtXs[3] * w - mWx(m, 34.0), smoothstep(fireP)) + shakeX
            let b2Y = dLerp(tgtYs[7] * h, tgtYs[3] * h - mHy(m, 10.0), smoothstep(fireP)) + shakeY
            let b2Px = dLerp(tgtXs[7] * w, tgtXs[3] * w - mWx(m, 34.0), smoothstep(prevP)) + shakeX
            let b2Py = dLerp(tgtYs[7] * h, tgtYs[3] * h - mHy(m, 10.0), smoothstep(prevP)) + shakeY
            fgDrawRainbowSweepBeam(
                canvas: canvas, muzzleX: m2X, muzzleY: m2Y,
                aimX: b2X, aimY: b2Y, prevAimX: b2Px, prevAimY: b2Py,
                outerCol: pal.royalBlue, midCol: pal.plasmaCyan,
                beamWidth: bwHeavy, railgunRings: false, alpha: beamFade
            )

            // Beam 3 (Lower-Left MMI-M15 Xiphias Railgun): AMBER-GOLD railgun sweeping TGT 02 -> TGT 04!
            let b3X = dLerp(tgtXs[1] * w, tgtXs[3] * w + mWx(m, 26.0), smoothstep(fireP)) + shakeX
            let b3Y = dLerp(tgtYs[1] * h, tgtYs[3] * h + mHy(m, 8.0), smoothstep(fireP)) + shakeY
            let b3Px = dLerp(tgtXs[1] * w, tgtXs[3] * w + mWx(m, 26.0), smoothstep(prevP)) + shakeX
            let b3Py = dLerp(tgtYs[1] * h, tgtYs[3] * h + mHy(m, 8.0), smoothstep(prevP)) + shakeY
            fgDrawRainbowSweepBeam(
                canvas: canvas, muzzleX: m3X, muzzleY: m3Y,
                aimX: b3X, aimY: b3Y, prevAimX: b3Px, prevAimY: b3Py,
                outerCol: pal.emberOrange, midCol: pal.vfinGold,
                beamWidth: bwRail, railgunRings: true, alpha: beamFade
            )

            // Beam 4 (Lower-Right MMI-M15 Xiphias Railgun): CRIMSON-GOLD railgun sweeping TGT 07 -> TGT 05!
            let b4X = dLerp(tgtXs[6] * w, tgtXs[4] * w - mWx(m, 22.0), smoothstep(fireP)) + shakeX
            let b4Y = dLerp(tgtYs[6] * h, tgtYs[4] * h + mHy(m, 14.0), smoothstep(fireP)) + shakeY
            let b4Px = dLerp(tgtXs[6] * w, tgtXs[4] * w - mWx(m, 22.0), smoothstep(prevP)) + shakeX
            let b4Py = dLerp(tgtYs[6] * h, tgtYs[4] * h + mHy(m, 14.0), smoothstep(prevP)) + shakeY
            fgDrawRainbowSweepBeam(
                canvas: canvas, muzzleX: m4X, muzzleY: m4Y,
                aimX: b4X, aimY: b4Y, prevAimX: b4Px, prevAimY: b4Py,
                outerCol: pal.wingRed, midCol: pal.vfinGold,
                beamWidth: bwRail, railgunRings: true, alpha: beamFade
            )

            // Beam 5 (Right-Flank MA-M20 Lupus Beam Rifle): EMERALD-GREEN beam sweeping TGT 06 -> TGT 03!
            let b5X = dLerp(tgtXs[5] * w, tgtXs[2] * w, smoothstep(fireP)) + shakeX
            let b5Y = dLerp(tgtYs[5] * h, tgtYs[2] * h, smoothstep(fireP)) + shakeY
            let b5Px = dLerp(tgtXs[5] * w, tgtXs[2] * w, smoothstep(prevP)) + shakeX
            let b5Py = dLerp(tgtYs[5] * h, tgtYs[2] * h, smoothstep(prevP)) + shakeY
            fgDrawRainbowSweepBeam(
                canvas: canvas, muzzleX: m5X, muzzleY: m5Y,
                aimX: b5X, aimY: b5Y, prevAimX: b5Px, prevAimY: b5Py,
                outerCol: pal.opticMint, midCol: rgba(140.0, 255.0, 200.0),
                beamWidth: bwRifle, railgunRings: false, alpha: beamFade
            )

            // Chain-Reaction Multi-Point Target Explosions as the rainbow beams sweep across targets!
            for i in 0..<8 {
                let hitAge = (fireP - tgtHitP[i]) / 0.36
                if hitAge > 0.0 && hitAge < 1.0 {
                    let panDrift = dSin(fireP * DASH_PI + toDouble(i)) * mWx(m, 10.0)
                    fgDrawTargetExplosion(
                        canvas: canvas,
                        cx: tgtXs[i] * w + shakeX + panDrift,
                        cy: tgtYs[i] * h + shakeY,
                        progress: hitAge,
                        color: tgtCols[i],
                        baseR: mPx(m, 22.0),
                        alpha: voidAlpha,
                        lineW: mLine(m, 1.8)
                    )
                }
            }
        }

        // 6. Five First-Person Peripheral Freedom Weapon Barrels protruding from screen edges!
        let bW = mPx(m, 11.0)
        let bLw = mLine(m, 1.3)
        fgDrawFirstPersonCannonBarrel(canvas: canvas, baseX: -mWx(m, 18.0), baseY: -mHy(m, 12.0), muzzleX: m1X, muzzleY: m1Y, halfWidth: bW, accentCol: pal.wingMagenta, chargeGlow: chargeGlow, alpha: voidAlpha, lineW: bLw)
        fgDrawFirstPersonCannonBarrel(canvas: canvas, baseX: w + mWx(m, 18.0), baseY: -mHy(m, 12.0), muzzleX: m2X, muzzleY: m2Y, halfWidth: bW, accentCol: pal.plasmaCyan, chargeGlow: chargeGlow, alpha: voidAlpha, lineW: bLw)
        fgDrawFirstPersonCannonBarrel(canvas: canvas, baseX: -mWx(m, 18.0), baseY: h * 0.90, muzzleX: m3X, muzzleY: m3Y, halfWidth: bW * 0.85, accentCol: pal.vfinGold, chargeGlow: chargeGlow, alpha: voidAlpha, lineW: bLw)
        fgDrawFirstPersonCannonBarrel(canvas: canvas, baseX: w + mWx(m, 18.0), baseY: h * 0.90, muzzleX: m4X, muzzleY: m4Y, halfWidth: bW * 0.85, accentCol: pal.emberOrange, chargeGlow: chargeGlow, alpha: voidAlpha, lineW: bLw)
        fgDrawFirstPersonCannonBarrel(canvas: canvas, baseX: w * 0.90, baseY: h + mHy(m, 16.0), muzzleX: m5X, muzzleY: m5Y, halfWidth: bW * 0.72, accentCol: pal.opticMint, chargeGlow: chargeGlow, alpha: voidAlpha, lineW: bLw)

        // 7. Panoramic First-Person Top Fire-Control Whisper Status
        let statusText = isFiring
            ? "HiMAT FULL BURST // FIVE-COLOR BARRAGE"
            : "FCS MULTI LOCK-ON // ACQUIRING TARGETS"
        canvas.drawText(
            text: statusText,
            x: cx, y: mHy(m, 18.0),
            size: mSp(m, 11.2), weight: DashFontWeight.heavy,
            color: withAlpha(isFiring ? pal.vfinGold : pal.opticMint, 0.96 * voidAlpha),
            align: DashTextAlign.center,
            glowColor: withAlpha(isFiring ? pal.wingMagenta : pal.opticMint, 0.55 * voidAlpha),
            kern: 1.6
        )

        // 8. Clean Lower-Center Cockpit Speed & Power Console (leaves upper 65% panoramic window wide open for beams!)
        let speedY = h * 0.68
        canvas.drawRadialGradient(
            cx: cx, cy: speedY + mHy(m, 10.0), radius: dMin(w * 0.36, h * 0.32),
            colors: [
                rgba(4.0, 8.0, 22.0, 0.82 * voidAlpha),
                rgba(4.0, 8.0, 22.0, 0.0)
            ],
            locations: [0.0, 1.0]
        )

        let speedInt = iClamp(roundInt(dMax(0.0, ctx.s.speedKmh)), 0, 999)
        let speedStr = "\(speedInt)"
        let speedSz = dClamp(dMin(h * 0.28, w * 0.18), mSp(m, 60.0), mSp(m, 132.0))
        canvas.drawGradientText(
            text: speedStr,
            x: cx, y: speedY,
            size: speedSz,
            colors: [pal.armorWhite, lightenColor(isFiring ? pal.plasmaCyan : pal.opticMint, 0.42), pal.armorWhite],
            glowColor: withAlpha(isFiring ? pal.wingMagenta : pal.plasmaCyan, 0.82 * voidAlpha),
            skew: -0.08, align: DashTextAlign.center, kern: -1.0, horizontal: false
        )

        let subY = speedY + speedSz * 0.44 + mHy(m, 10.0)
        canvas.drawText(
            text: "KM/H  ·  FULL BURST",
            x: cx, y: subY,
            size: mSp(m, 12.2), weight: DashFontWeight.heavy,
            color: withAlpha(pal.plasmaCyan, 0.95 * voidAlpha),
            align: DashTextAlign.center, kern: 1.5
        )

        if let watts = ctx.s.vehiclePowerWatts {
            let pwrY = subY + mHy(m, 18.0)
            canvas.drawText(
                text: "\(fmt1(watts / 1000.0)) kW  (\(roundInt(watts)) W)",
                x: cx, y: pwrY,
                size: mSp(m, 13.5), weight: DashFontWeight.heavy,
                color: withAlpha(watts < -40.0 ? pal.opticMint : pal.vfinGold, 0.96 * voidAlpha),
                align: DashTextAlign.center, monoDigits: true,
                glowColor: withAlpha(pal.vfinGold, 0.35 * voidAlpha)
            )
        }

        if hasNitroTankWidget(s: ctx.s) {
            let gW = dClamp(w * 0.34, mWx(m, 164.0), mWx(m, 300.0))
            let gRect = DashRect(x: cx - gW * 0.5, y: h - mHy(m, 24.0), width: gW, height: mHy(m, 13.0))
            let nPal = fgToDashPalette(pal, accent: isFiring ? pal.wingMagenta : primaryBeam)
            drawNitroGaugeWidget(canvas: canvas, rect: gRect, m: m, pal: nPal, s: ctx.s, showLabel: true)
        }
    }

    // =========================================================================
    // STAGE 1 & PRE-TAKEOVER: Edge Charge Rails + Early Multi-Lock Snaps + SEED Crystal Flash
    // =========================================================================
    let strobeOn = fx.strobePhase < 0.48
    let pulseMix = dClamp((strobeOn ? stMix : 0.0) + edgeSteady * 0.92, 0.0, 1.0)
    if pulseMix > 0.02 {
        let bloomW = mWx(m, 64.0)
        let coreW = mWx(m, 7.0)
        canvas.fillLinearGradient(
            rect: DashRect(x: 0.0, y: 0.0, width: bloomW, height: h),
            x1: 0.0, y1: cy, x2: bloomW, y2: cy,
            colors: [withAlpha(pal.wingMagenta, 0.68 * pulseMix), withAlpha(primaryBeam, 0.22 * pulseMix), withAlpha(primaryBeam, 0.0)],
            locations: [0.0, 0.36, 1.0]
        )
        canvas.fillRect(rect: DashRect(x: 0.0, y: 0.0, width: coreW, height: h), color: withAlpha(lightenColor(pal.wingMagenta, 0.50), 0.92 * pulseMix))

        canvas.fillLinearGradient(
            rect: DashRect(x: w - bloomW, y: 0.0, width: bloomW, height: h),
            x1: w, y1: cy, x2: w - bloomW, y2: cy,
            colors: [withAlpha(pal.plasmaCyan, 0.68 * pulseMix), withAlpha(secondaryBeam, 0.22 * pulseMix), withAlpha(secondaryBeam, 0.0)],
            locations: [0.0, 0.36, 1.0]
        )
        canvas.fillRect(rect: DashRect(x: w - coreW, y: 0.0, width: coreW, height: h), color: withAlpha(lightenColor(pal.plasmaCyan, 0.50), 0.92 * pulseMix))
    }

    // Early Stage-1 Multi-Lock Preview Reticles snapping right onto the live wallpaper before full takeover!
    if stMix > 0.05 && voidAlpha < 0.55 {
        let preA = stMix * (1.0 - voidAlpha)
        let preR = mPx(m, 16.0)
        for i in 0..<4 {
            let idx = i * 2
            fgDrawSeedOpticalReticle(
                canvas: canvas, cx: tgtXs[idx] * w, cy: tgtYs[idx] * h, radius: preR,
                rotPhase: dRem(fx.effectTime * 0.9 + toDouble(i) * 0.25, 1.0),
                outerCol: pal.opticMint, innerCol: pal.vfinGold, crossCol: pal.osCrimson,
                alpha: 0.80 * preA, lineW: mLine(m, 1.4), detailed: false
            )
        }
    }

    // Brief SEED Crystal Awakening Flash on Nitro ignition
    if fx.ignitionFlash > 0.03 {
        let f = dClamp(fx.ignitionFlash, 0.0, 1.0)
        let prog = 1.0 - f
        let crystalH = dMin(w, h) * (0.20 + prog * 0.34)
        let crystalW = crystalH * (260.0 / 202.0)
        canvas.drawImage(
            name: "freedom_seed_crystal",
            cx: cx, cy: h * 0.36,
            width: crystalW, height: crystalH,
            anchorX: 0.5, anchorY: 0.5,
            rotationDeg: prog * 14.0, scaleX: 1.0, scaleY: 1.0,
            alpha: 0.94 * f, additive: true
        )
        canvas.drawArc(
            cx: cx, cy: h * 0.36, radius: dMin(w, h) * (0.12 + prog * 0.52),
            startDeg: 0.0, endDeg: 360.0,
            color: withAlpha(lightenColor(pal.plasmaCyan, 0.45), 0.82 * f),
            lineWidth: mLine(m, 2.5 + 3.5 * f), cap: DashLineCap.round
        )
    }

    canvas.restore()
}
