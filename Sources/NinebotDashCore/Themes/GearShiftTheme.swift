// Copyright (c) 2026 Fancy (zyfzsi) <https://github.com/zyfzsi/NinebotDash>
// SPDX-License-Identifier: GPL-3.0-only
// Licensed under the GNU General Public License v3.0 with additional terms under Section 7 (see NOTICE).

import Foundation

// @ninebot-theme
// id: gearshift
// swiftCase: gearShift
// kotlinCase: GEAR_SHIFT
// tier: official
// order: 140
// name: 脉冲档域
// shortTag: 全屏换挡变色
// subtitle: 九号蓝牙实时档位 · 换挡巨字爆发 · 全屏冲击波变色
// description: 九号蓝牙专属动态换挡座舱：为 A/E/D/S/X1/X2 打造独立霓虹色域，检测到实车切档瞬间在仪表盘居中覆盖超大档位光徽，随后以全屏径向冲击波、光刃与边缘能量流动画展开并切换全局配色。仅支持九号车型，需配对蓝牙凭证读取实时档位。
// author: @Fancy
// authorUrl: https://github.com/zyfzsi
// appearance: dark
// brands: ninebot
// screens: 4.3inch, 5inch, 7inch
// tags: racing, scifi
// entry: drawGearShiftTheme
// reactive: true
// navigation: true
// mapBackdrop: true
// continuousDynamic: true
// requiresNinebotBLE: true

// MARK: - Official Dynamic Theme: GEAR SHIFT 脉冲档域 (Ninebot BLE Exclusive Full-Screen Shift FX)
// Auto-synced to Android Kotlin via `Tools/sync_themes.py`.
//
// Visual Architecture (Spec v3.4):
//   - Pass 1 (Unclipped 0..W x 0..H): Gear-colored nocturnal plasma cockpit + receding hyper-horizon
//     energy grid + speed-coupled radial streaks + true geometric radial color-wipe iris transitioning
//     from the previous gear's color world to the new gear's color world along a blazing shockwave ring.
//   - Pass 2 (Inside clipOutKeepouts): Frameless high-contrast HUD — pluggable Amap navigation viewport,
//     twin plasma wing arcs framing giant speed digits, live Ninebot gear ladder rail (0px hidden when
//     no gear source), shared integer-Watt Power <-> ±G energy blade, clock, battery/voltage, and
//     priority frameless TPMS (zero 'bar').
//   - Pass 3 (Shift Takeover Overlay, t = 0.00..1.30s):
//       3a (Unclipped vector FX only, zero text): cinematic radial scrim, ignition light-blade slash,
//          expanding twin shockwave rings, kinetic plasma shards, and full-bleed 4-border edge surge.
//       3b (Inside clipOutKeepouts): giant centered gradient gear emblem with spring-pop & dissolve,
//          rotating cyber portal arcs, directional up/down shift chevrons, and bilingual mode callout.

private struct GearDomainTheme {
    let key: String
    let englishTag: String
    let chineseTag: String
    let bgTop: DashColor
    let bgMid: DashColor
    let bgBot: DashColor
    let primary: DashColor
    let secondary: DashColor
    let core: DashColor
    let gridTint: DashColor
}

private struct GearShiftAnim {
    let isShifting: Bool
    let elapsed: Double
    let waveFrac: Double
    let waveFade: Double
    let hudColorMix: Double
    let scrimAlpha: Double
    let heroAlpha: Double
    let heroScale: Double
    let slashAlpha: Double
    let edgeFlash: Double
    let afterglow: Double
    let shiftDir: Int
    let prevLabel: String
    let activeLabel: String
    let shiftCx: Double
    let shiftCy: Double
    let maxDiagR: Double
}

private func gsPeriodicRad(now: Double, periodSec: Double) -> Double {
    let cyc = dRem(dAbs(now), periodSec)
    return (cyc / periodSec) * DASH_PI * 2.0
}

private func gsEaseOutCubic(_ t: Double) -> Double {
    let u = 1.0 - dClamp(t, 0.0, 1.0)
    return 1.0 - u * u * u
}

private func resolveGearDomain(label: String) -> GearDomainTheme {
    if label == "A" {
        return GearDomainTheme(
            key: "A",
            englishTag: "ASSIST",
            chineseTag: "助力推行",
            bgTop: rgba(9.0, 18.0, 34.0),
            bgMid: rgba(4.0, 9.0, 18.0),
            bgBot: rgba(7.0, 14.0, 26.0),
            primary: rgba(148.0, 214.0, 255.0),
            secondary: rgba(104.0, 152.0, 255.0),
            core: rgba(236.0, 248.0, 255.0),
            gridTint: rgba(128.0, 188.0, 255.0)
        )
    } else if label == "E" {
        return GearDomainTheme(
            key: "E",
            englishTag: "ECO",
            chineseTag: "节能续航",
            bgTop: rgba(4.0, 28.0, 22.0),
            bgMid: rgba(3.0, 12.0, 11.0),
            bgBot: rgba(4.0, 20.0, 16.0),
            primary: rgba(34.0, 242.0, 174.0),
            secondary: rgba(20.0, 214.0, 232.0),
            core: rgba(226.0, 255.0, 244.0),
            gridTint: rgba(38.0, 228.0, 178.0)
        )
    } else if label == "D" {
        return GearDomainTheme(
            key: "D",
            englishTag: "DRIVE",
            chineseTag: "城市巡航",
            bgTop: rgba(4.0, 20.0, 40.0),
            bgMid: rgba(3.0, 9.0, 20.0),
            bgBot: rgba(5.0, 14.0, 30.0),
            primary: rgba(0.0, 228.0, 255.0),
            secondary: rgba(58.0, 134.0, 255.0),
            core: rgba(226.0, 252.0, 255.0),
            gridTint: rgba(24.0, 198.0, 255.0)
        )
    } else if label == "S" {
        return GearDomainTheme(
            key: "S",
            englishTag: "SPORT",
            chineseTag: "运动狂飙",
            bgTop: rgba(38.0, 10.0, 6.0),
            bgMid: rgba(16.0, 4.0, 4.0),
            bgBot: rgba(28.0, 7.0, 5.0),
            primary: rgba(255.0, 82.0, 38.0),
            secondary: rgba(255.0, 188.0, 28.0),
            core: rgba(255.0, 240.0, 222.0),
            gridTint: rgba(255.0, 108.0, 48.0)
        )
    } else if label == "4" {
        return GearDomainTheme(
            key: "4",
            englishTag: "TURBO",
            chineseTag: "狂暴四档",
            bgTop: rgba(38.0, 6.0, 18.0),
            bgMid: rgba(16.0, 3.0, 9.0),
            bgBot: rgba(26.0, 5.0, 14.0),
            primary: rgba(255.0, 42.0, 112.0),
            secondary: rgba(255.0, 118.0, 42.0),
            core: rgba(255.0, 232.0, 240.0),
            gridTint: rgba(255.0, 66.0, 128.0)
        )
    } else if label == "X1" {
        return GearDomainTheme(
            key: "X1",
            englishTag: "CUSTOM X1",
            chineseTag: "极客一档",
            bgTop: rgba(24.0, 8.0, 44.0),
            bgMid: rgba(10.0, 4.0, 20.0),
            bgBot: rgba(18.0, 6.0, 32.0),
            primary: rgba(186.0, 88.0, 255.0),
            secondary: rgba(248.0, 64.0, 214.0),
            core: rgba(246.0, 232.0, 255.0),
            gridTint: rgba(196.0, 102.0, 255.0)
        )
    } else if label == "X2" {
        return GearDomainTheme(
            key: "X2",
            englishTag: "CUSTOM X2",
            chineseTag: "极客二档",
            bgTop: rgba(36.0, 18.0, 4.0),
            bgMid: rgba(16.0, 7.0, 5.0),
            bgBot: rgba(26.0, 11.0, 6.0),
            primary: rgba(255.0, 204.0, 38.0),
            secondary: rgba(255.0, 62.0, 146.0),
            core: rgba(255.0, 248.0, 220.0),
            gridTint: rgba(255.0, 188.0, 48.0)
        )
    } else if label == "R" {
        return GearDomainTheme(
            key: "R",
            englishTag: "REVERSE",
            chineseTag: "倒车模式",
            bgTop: rgba(34.0, 12.0, 10.0),
            bgMid: rgba(14.0, 5.0, 6.0),
            bgBot: rgba(22.0, 8.0, 8.0),
            primary: rgba(255.0, 96.0, 96.0),
            secondary: rgba(255.0, 176.0, 64.0),
            core: rgba(255.0, 238.0, 236.0),
            gridTint: rgba(255.0, 112.0, 104.0)
        )
    } else if label == "N" {
        return GearDomainTheme(
            key: "N",
            englishTag: "NEUTRAL",
            chineseTag: "驻车空挡",
            bgTop: rgba(8.0, 18.0, 30.0),
            bgMid: rgba(4.0, 8.0, 16.0),
            bgBot: rgba(6.0, 12.0, 22.0),
            primary: rgba(148.0, 184.0, 220.0),
            secondary: rgba(88.0, 144.0, 224.0),
            core: rgba(238.0, 246.0, 255.0),
            gridTint: rgba(128.0, 168.0, 212.0)
        )
    } else if label == "1" {
        return resolveGearDomain(label: "E")
    } else if label == "2" {
        return resolveGearDomain(label: "D")
    } else if label == "3" {
        return resolveGearDomain(label: "S")
    } else if strLen(label) > 0 {
        return GearDomainTheme(
            key: label,
            englishTag: "GEAR \(label)",
            chineseTag: "动力档位",
            bgTop: rgba(24.0, 10.0, 40.0),
            bgMid: rgba(10.0, 4.0, 18.0),
            bgBot: rgba(18.0, 6.0, 28.0),
            primary: rgba(168.0, 92.0, 255.0),
            secondary: rgba(56.0, 214.0, 255.0),
            core: rgba(244.0, 236.0, 255.0),
            gridTint: rgba(154.0, 118.0, 255.0)
        )
    }

    // Standby domain when BLE gear is absent (clean deep cyber cyan, zero fake gears drawn)
    return GearDomainTheme(
        key: "",
        englishTag: "STANDBY",
        chineseTag: "待连蓝牙档位",
        bgTop: rgba(5.0, 16.0, 32.0),
        bgMid: rgba(3.0, 8.0, 16.0),
        bgBot: rgba(4.0, 12.0, 24.0),
        primary: rgba(42.0, 206.0, 248.0),
        secondary: rgba(102.0, 134.0, 255.0),
        core: rgba(232.0, 248.0, 255.0),
        gridTint: rgba(54.0, 182.0, 238.0)
    )
}

private func blendGearDomain(_ a: GearDomainTheme, _ b: GearDomainTheme, _ k: Double) -> GearDomainTheme {
    let t = dClamp(k, 0.0, 1.0)
    return GearDomainTheme(
        key: b.key,
        englishTag: b.englishTag,
        chineseTag: b.chineseTag,
        bgTop: mixColor(a.bgTop, b.bgTop, t),
        bgMid: mixColor(a.bgMid, b.bgMid, t),
        bgBot: mixColor(a.bgBot, b.bgBot, t),
        primary: mixColor(a.primary, b.primary, t),
        secondary: mixColor(a.secondary, b.secondary, t),
        core: mixColor(a.core, b.core, t),
        gridTint: mixColor(a.gridTint, b.gridTint, t)
    )
}

private func makeGearShiftPalette(dom: GearDomainTheme) -> DashThemePalette {
    return DashThemePalette(
        isDark: true,
        bgPrimary: dom.bgMid,
        surfaceFill: mixColor(dom.bgMid, dom.bgTop, 0.55),
        surfaceStroke: withAlpha(dom.primary, 0.34),
        trackFill: rgba(164.0, 186.0, 214.0, 0.16),
        textPrimary: rgba(248.0, 251.0, 255.0),
        textSecondary: rgba(190.0, 208.0, 228.0),
        textMuted: rgba(124.0, 144.0, 172.0),
        accentPrimary: dom.primary,
        accentSecondary: dom.secondary,
        accentWarn: rgba(255.0, 188.0, 56.0),
        accentDanger: rgba(255.0, 62.0, 88.0),
        accentRegen: rgba(42.0, 238.0, 174.0)
    )
}

private func buildGearShiftAnim(ctx: DashThemeContext, stage: ResponsiveStage) -> GearShiftAnim {
    let sp = ctx.screen
    let activeLbl = strLen(ctx.fx.activeGearLabel) > 0 ? ctx.fx.activeGearLabel : ctx.effectiveGear.label
    let prevLbl = strLen(ctx.fx.previousGearLabel) > 0 ? ctx.fx.previousGearLabel : activeLbl
    let t = ctx.fx.gearShiftElapsedSec
    let hasGear = ctx.fx.gearMix > 0.05 && strLen(activeLbl) > 0
    let isShifting = hasGear && t >= 0.0 && t < 1.32

    // Center the dramatic shift explosion horizontally on the full screen & vertically inside the safe work area
    let shiftCx = sp.width * 0.5
    let shiftCy = stage.workRect.midY
    // Tight upper bound slightly above exact center-to-corner distance so wave visibly sweeps the full screen
    let maxDiagR = sp.width * 0.54 + sp.height * 0.18

    if !isShifting {
        return GearShiftAnim(
            isShifting: false,
            elapsed: 99.0,
            waveFrac: 1.0,
            waveFade: 0.0,
            hudColorMix: 1.0,
            scrimAlpha: 0.0,
            heroAlpha: 0.0,
            heroScale: 1.0,
            slashAlpha: 0.0,
            edgeFlash: 0.0,
            afterglow: 0.0,
            shiftDir: 0,
            prevLabel: prevLbl,
            activeLabel: activeLbl,
            shiftCx: shiftCx,
            shiftCy: shiftCy,
            maxDiagR: maxDiagR
        )
    }

    // Beat 1 & 2 (0.04..0.60s): Full-screen radial color-expansion shockwave iris (paced so mid-sweep is dramatic!)
    let rawWave = dClamp((t - 0.04) / 0.56, 0.0, 1.0)
    let waveFrac = rawWave * 0.58 + smoothstep(rawWave) * 0.42
    let waveFadeIn = smoothstep(dClamp(t / 0.06, 0.0, 1.0))
    let waveFadeOut = 1.0 - smoothstep(dClamp((t - 0.50) / 0.22, 0.0, 1.0))
    let waveFade = waveFadeIn * waveFadeOut

    // HUD palette smoothly morphs as the expanding shockwave crosses the cockpit
    let hudColorMix = smoothstep(dClamp((t - 0.12) / 0.44, 0.0, 1.0))

    // Focused dark vignette behind giant emblem rises swiftly for crystal contrast, then lifts cleanly
    let scrimIn = smoothstep(dClamp(t / 0.08, 0.0, 1.0))
    let scrimOut = 1.0 - smoothstep(dClamp((t - 0.62) / 0.34, 0.0, 1.0))
    let scrimAlpha = 0.92 * scrimIn * scrimOut

    // Giant centered gear emblem: crisp spring-pop -> heroic hold -> zoom-expand dissolve
    let heroIn = smoothstep(dClamp(t / 0.08, 0.0, 1.0))
    let heroOut = 1.0 - smoothstep(dClamp((t - 0.64) / 0.34, 0.0, 1.0))
    let heroAlpha = heroIn * heroOut

    let heroScale: Double
    if t < 0.11 {
        let p = gsEaseOutCubic(t / 0.11)
        heroScale = dLerp(0.42, 1.15, p)
    } else if t < 0.22 {
        let p = smoothstep((t - 0.11) / 0.11)
        heroScale = dLerp(1.15, 1.00, p)
    } else if t < 0.64 {
        let p = (t - 0.22) / 0.42
        heroScale = dLerp(1.00, 1.04, p)
    } else {
        let p = gsEaseOutCubic(dClamp((t - 0.64) / 0.34, 0.0, 1.0))
        heroScale = dLerp(1.04, 1.42, p)
    }

    // Crisp ignition light-blade slash across full width right at shift trigger (0.00..0.22s, zero lingering hairline)
    let slashIn = smoothstep(dClamp(t / 0.035, 0.0, 1.0))
    let slashOut = 1.0 - smoothstep(dClamp((t - 0.06) / 0.16, 0.0, 1.0))
    let slashAlpha = slashIn * slashOut

    // Full-bleed edge surge fires when the shockwave slams into the 4 borders (0.42..1.02s)
    let edgeIn = smoothstep(dClamp((t - 0.42) / 0.14, 0.0, 1.0))
    let edgeOut = 1.0 - smoothstep(dClamp((t - 0.60) / 0.42, 0.0, 1.0))
    let edgeFlash = edgeIn * edgeOut

    // Subtle trailing luminous afterglow on HUD rings & energy bar
    let afterglow = (1.0 - smoothstep(dClamp((t - 0.55) / 0.72, 0.0, 1.0))) * smoothstep(dClamp(t / 0.18, 0.0, 1.0))

    return GearShiftAnim(
        isShifting: true,
        elapsed: t,
        waveFrac: waveFrac,
        waveFade: waveFade,
        hudColorMix: hudColorMix,
        scrimAlpha: scrimAlpha,
        heroAlpha: heroAlpha,
        heroScale: heroScale,
        slashAlpha: slashAlpha,
        edgeFlash: edgeFlash,
        afterglow: afterglow,
        shiftDir: ctx.fx.gearShiftDirection,
        prevLabel: prevLbl,
        activeLabel: activeLbl,
        shiftCx: shiftCx,
        shiftCy: shiftCy,
        maxDiagR: maxDiagR
    )
}

private func makeCirclePath(cx: Double, cy: Double, radius: Double, segments: Int) -> DashPath {
    let p = DashPath()
    let seg = iMax(12, segments)
    for i in 0..<seg {
        let ang = (toDouble(i) / toDouble(seg)) * DASH_PI * 2.0
        let px = cx + dCos(ang) * radius
        let py = cy + dSin(ang) * radius
        if i == 0 {
            p.moveTo(px, py)
        } else {
            p.lineTo(px, py)
        }
    }
    p.close()
    return p
}

// MARK: - Pass 1: Full-Screen Dynamic Gear Domain Backdrop (0..W x 0..H, Unclipped)

private func drawSingleDomainBackdrop(
    canvas: DashCanvas,
    ctx: DashThemeContext,
    dom: GearDomainTheme,
    slowA: Double,
    slowB: Double,
    breathRad: Double,
    edgeBoost: Double
) {
    let sp = ctx.screen
    let m = ctx.metrics
    let w = sp.width
    let h = sp.height
    let fullRect = DashRect(x: 0.0, y: 0.0, width: w, height: h)
    let speedFrac = dClamp(ctx.fx.speedFrac, 0.0, 1.0)
    let outFrac = dClamp(ctx.fx.loadOutFrac, 0.0, 1.0)
    let warpPhase = ctx.fx.warpPhase
    let starPhase = ctx.fx.starPhase
    let rollShift = dClamp(ctx.fx.rollOffset / 14.0, -1.0, 1.0) * mWx(m, 22.0)

    // 1. Deep gear-tinted nocturnal void gradient
    canvas.fillLinearGradient(
        rect: fullRect,
        x1: w * 0.5, y1: 0.0,
        x2: w * 0.5, y2: h,
        colors: [dom.bgTop, dom.bgMid, dom.bgBot],
        locations: [0.0, 0.56, 1.0]
    )

    // 2. Twin breathing atmospheric plasma domes (spread cleanly across keepouts too)
    let breath = 0.86 + 0.14 * dSin(breathRad)
    let dome1X = w * (0.30 + 0.10 * dSin(slowA)) + rollShift * 0.5
    let dome1Y = h * (0.14 + 0.05 * dCos(slowB))
    canvas.drawRadialGlow(
        cx: dome1X,
        cy: dome1Y,
        radius: dMax(w, h) * 0.54,
        innerColor: withAlpha(dom.primary, (0.20 + 0.09 * speedFrac + 0.08 * edgeBoost) * breath),
        outerColor: withAlpha(dom.primary, 0.0)
    )
    let dome2X = w * (0.76 + 0.08 * dCos(slowB)) - rollShift * 0.4
    let dome2Y = h * (0.82 + 0.05 * dSin(slowA))
    canvas.drawRadialGlow(
        cx: dome2X,
        cy: dome2Y,
        radius: dMax(w, h) * 0.48,
        innerColor: withAlpha(dom.secondary, (0.18 + 0.08 * outFrac + 0.08 * edgeBoost) * breath),
        outerColor: withAlpha(dom.secondary, 0.0)
    )

    // 3. Subtle perspective energy horizon grid along lower cockpit floor (speed-reactive scroll)
    let horizonY = h * 0.67
    let floorH = h - horizonY
    let vpX = w * 0.5 + rollShift
    let gridAlpha = 0.14 + 0.10 * speedFrac + 0.08 * edgeBoost

    // Soft horizon glow ribbon
    canvas.fillLinearGradient(
        rect: DashRect(x: 0.0, y: horizonY - mHy(m, 14.0), width: w, height: mHy(m, 28.0)),
        x1: w * 0.5, y1: horizonY - mHy(m, 14.0),
        x2: w * 0.5, y2: horizonY + mHy(m, 14.0),
        colors: [
            withAlpha(dom.primary, 0.0),
            withAlpha(dom.primary, 0.16 + 0.08 * edgeBoost),
            withAlpha(dom.primary, 0.0)
        ],
        locations: [0.0, 0.5, 1.0]
    )

    // Perspective converging rays
    let rayCount = 10
    for i in 0...rayCount {
        let u = (toDouble(i) / toDouble(rayCount)) * 2.0 - 1.0
        let topX = vpX + u * w * 0.24
        let botX = vpX + u * w * 0.96
        let distFade = 1.0 - dAbs(u) * 0.42
        canvas.drawLine(
            x1: topX, y1: horizonY,
            x2: botX, y2: h,
            color: withAlpha(dom.gridTint, gridAlpha * 0.72 * distFade),
            width: mLine(m, 1.4),
            cap: DashLineCap.butt
        )
    }

    // Scrolling perspective depth lines (exact 1x warpPhase cycle)
    let depthLines = 5
    for i in 0..<depthLines {
        let zRaw = dRem(toDouble(i) / toDouble(depthLines) + warpPhase, 1.0)
        let zDepth = zRaw * zRaw
        let ly = horizonY + floorH * zDepth
        let lineAlpha = gridAlpha * (0.28 + 0.72 * zRaw)
        canvas.drawLine(
            x1: 0.0, y1: ly,
            x2: w, y2: ly,
            color: withAlpha(dom.gridTint, lineAlpha),
            width: mLine(m, 1.4 + 0.8 * zRaw),
            cap: DashLineCap.butt
        )
    }

    // 4. Full-screen radial kinetic velocity streaks (spreads smoothly through keepouts too!)
    let streakCount = 28
    let originX = w * 0.48 + rollShift * 0.6
    let originY = h * 0.42
    let maxSpan = dMax(w, h) * 0.76
    for i in 0..<streakCount {
        let ang = hashUnit(i, 19) * DASH_PI * 2.0
        let seed = hashUnit(i, 47)
        let depth = dRem(seed + starPhase, 1.0)
        let r0 = maxSpan * (0.14 + 0.84 * depth * depth)
        let len = mPx(m, 12.0 + (26.0 + 38.0 * speedFrac) * depth)
        let r1 = r0 + len
        let dx = dCos(ang)
        let dy = dSin(ang) * 0.72
        let x0 = originX + dx * r0
        let y0 = originY + dy * r0
        let x1 = originX + dx * r1
        let y1 = originY + dy * r1
        let streakCol = (i % 3 == 0) ? dom.secondary : dom.primary
        let fadeIn = smoothstep(dClamp(depth / 0.20, 0.0, 1.0))
        let fadeOut = 1.0 - smoothstep(dClamp((depth - 0.80) / 0.20, 0.0, 1.0))
        let sAlpha = (0.16 + 0.28 * speedFrac + 0.14 * outFrac) * fadeIn * fadeOut
        if sAlpha > 0.02 {
            canvas.drawLine(
                x1: x0, y1: y0,
                x2: x1, y2: y1,
                color: withAlpha(streakCol, sAlpha),
                width: mLine(m, 1.4 + 1.2 * depth),
                cap: DashLineCap.round
            )
        }
    }

    // 5. Ambient full-height twin side plasma edge filaments (steady gentle energy frame)
    let edgeW = mWx(m, 42.0)
    let edgeA = (0.15 + 0.12 * speedFrac + 0.14 * edgeBoost) * breath
    canvas.fillLinearGradient(
        rect: DashRect(x: 0.0, y: 0.0, width: edgeW, height: h),
        x1: 0.0, y1: h * 0.5, x2: edgeW, y2: h * 0.5,
        colors: [withAlpha(dom.primary, edgeA), withAlpha(dom.primary, 0.0)],
        locations: [0.0, 1.0]
    )
    canvas.fillLinearGradient(
        rect: DashRect(x: w - edgeW, y: 0.0, width: edgeW, height: h),
        x1: w, y1: h * 0.5, x2: w - edgeW, y2: h * 0.5,
        colors: [withAlpha(dom.secondary, edgeA), withAlpha(dom.secondary, 0.0)],
        locations: [0.0, 1.0]
    )
    let railW = mLine(m, 2.8)
    canvas.drawLine(
        x1: railW * 0.5, y1: 0.0, x2: railW * 0.5, y2: h,
        color: withAlpha(dom.primary, 0.42 + 0.34 * edgeBoost),
        width: railW,
        cap: DashLineCap.butt
    )
    canvas.drawLine(
        x1: w - railW * 0.5, y1: 0.0, x2: w - railW * 0.5, y2: h,
        color: withAlpha(dom.secondary, 0.42 + 0.34 * edgeBoost),
        width: railW,
        cap: DashLineCap.butt
    )
}

private func drawFullScreenGearBackdropPass(
    canvas: DashCanvas,
    ctx: DashThemeContext,
    prevDom: GearDomainTheme,
    nextDom: GearDomainTheme,
    anim: GearShiftAnim
) {
    let slowA = gsPeriodicRad(now: ctx.now, periodSec: 15.0)
    let slowB = gsPeriodicRad(now: ctx.now, periodSec: 21.0)
    let breathRad = gsPeriodicRad(now: ctx.now, periodSec: 5.0)

    if anim.isShifting && anim.waveFrac < 0.995 {
        // Outside expanding shockwave circle: still glows in the previous gear's color world
        drawSingleDomainBackdrop(
            canvas: canvas,
            ctx: ctx,
            dom: prevDom,
            slowA: slowA,
            slowB: slowB,
            breathRad: breathRad,
            edgeBoost: 0.0
        )

        // Inside expanding shockwave circle: morphs live into the new gear's color world!
        let waveR = dMax(4.0, anim.waveFrac * anim.maxDiagR)
        let irisPath = makeCirclePath(cx: anim.shiftCx, cy: anim.shiftCy, radius: waveR, segments: 44)
        canvas.save()
        canvas.clipPath(path: irisPath, evenOdd: false)
        drawSingleDomainBackdrop(
            canvas: canvas,
            ctx: ctx,
            dom: nextDom,
            slowA: slowA,
            slowB: slowB,
            breathRad: breathRad,
            edgeBoost: 0.65 * anim.waveFade + anim.edgeFlash
        )
        canvas.restore()
    } else {
        drawSingleDomainBackdrop(
            canvas: canvas,
            ctx: ctx,
            dom: nextDom,
            slowA: slowA,
            slowB: slowB,
            breathRad: breathRad,
            edgeBoost: anim.edgeFlash + 0.35 * anim.afterglow
        )
    }
}

// MARK: - Pass 2: Clipped Crisp HUD (Hero Speed, Gear Ladder Rail, Power/G Blade, Lower Deck)

private func drawGearLadderRail(
    canvas: DashCanvas,
    cx: Double,
    y: Double,
    maxWidth: Double,
    ctx: DashThemeContext,
    dom: GearDomainTheme,
    pal: DashThemePalette,
    pulseBoost: Double
) {
    let gearMix = dClamp(ctx.fx.gearMix, 0.0, 1.0)
    if gearMix < 0.01 {
        return
    }
    let activeLbl = strLen(ctx.fx.activeGearLabel) > 0 ? ctx.fx.activeGearLabel : ctx.effectiveGear.label
    if strLen(activeLbl) == 0 {
        return
    }
    let m = ctx.metrics

    // Determine whether this is a standard Ninebot gear ladder (A/E/D/S/4/X1/X2) or external controller numeric gear
    let isNinebotStyle = (ctx.effectiveGear.source == VehicleGearSource.ninebotBLE || ctx.effectiveGear.source == VehicleGearSource.demo)
        || activeLbl == "A" || activeLbl == "E" || activeLbl == "D" || activeLbl == "S" || activeLbl == "4" || activeLbl == "X1" || activeLbl == "X2"

    if isNinebotStyle {
        var ladder: [String] = []
        if activeLbl == "A" {
            ladder.append("A")
        }
        ladder.append("E")
        ladder.append("D")
        ladder.append("S")
        if activeLbl == "4" {
            ladder.append("4")
        }
        ladder.append("X1")
        ladder.append("X2")

        let count = ladder.count
        let slotW = dMin(mWx(m, 44.0), maxWidth / toDouble(count))
        let totalW = slotW * toDouble(count)
        let startX = cx - totalW * 0.5

        // Subtle baseline track under the entire ladder
        let baseLineY = y + mHy(m, 14.0)
        canvas.drawLine(
            x1: startX + slotW * 0.15,
            y1: baseLineY,
            x2: startX + totalW - slotW * 0.15,
            y2: baseLineY,
            color: rgba(164.0, 188.0, 218.0, 0.14 * gearMix),
            width: mLine(m, 1.6),
            cap: DashLineCap.round
        )

        for idx in 0..<count {
            let item = ladder[idx]
            let ix = startX + (toDouble(idx) + 0.5) * slotW
            let isCur = (item == activeLbl)
            if isCur {
                // Active gear glow + luminous underline bar (frameless!)
                canvas.drawRadialGlow(
                    cx: ix,
                    cy: y,
                    radius: mPx(m, 26.0 + 10.0 * pulseBoost),
                    innerColor: withAlpha(dom.primary, (0.40 + 0.25 * pulseBoost) * gearMix),
                    outerColor: withAlpha(dom.primary, 0.0)
                )
                let activePt = mSp(m, 20.5) * (1.0 + 0.10 * pulseBoost)
                canvas.drawText(
                    text: item,
                    x: ix,
                    y: y - mHy(m, 1.0),
                    size: activePt,
                    weight: DashFontWeight.heavy,
                    color: withAlpha(dom.core, gearMix),
                    align: DashTextAlign.center,
                    monoDigits: true,
                    glowColor: withAlpha(dom.primary, 0.85 * gearMix),
                    skew: -0.08
                )
                let barHalf = slotW * 0.36
                canvas.drawLine(
                    x1: ix - barHalf,
                    y1: baseLineY,
                    x2: ix + barHalf,
                    y2: baseLineY,
                    color: withAlpha(dom.primary, gearMix),
                    width: mLine(m, 3.2),
                    cap: DashLineCap.round
                )
            } else {
                canvas.drawText(
                    text: item,
                    x: ix,
                    y: y + mHy(m, 1.0),
                    size: mSp(m, 13.5),
                    weight: DashFontWeight.bold,
                    color: withAlpha(pal.textMuted, 0.46 * gearMix),
                    align: DashTextAlign.center,
                    monoDigits: true
                )
            }
        }
    } else {
        // External controller numeric/R/N gear readout (clean frameless glow badge)
        let activePt = mSp(m, 20.0) * (1.0 + 0.10 * pulseBoost)
        canvas.drawRadialGlow(
            cx: cx,
            cy: y,
            radius: mPx(m, 28.0),
            innerColor: withAlpha(dom.primary, 0.34 * gearMix),
            outerColor: withAlpha(dom.primary, 0.0)
        )
        canvas.drawText(
            text: "GEAR \(activeLbl)",
            x: cx,
            y: y,
            size: activePt,
            weight: DashFontWeight.heavy,
            color: withAlpha(dom.core, gearMix),
            align: DashTextAlign.center,
            monoDigits: true,
            glowColor: withAlpha(dom.primary, 0.78 * gearMix),
            skew: -0.08
        )
    }
}

private func drawGearShiftHeroCluster(
    canvas: DashCanvas,
    ctx: DashThemeContext,
    stage: ResponsiveStage,
    dom: GearDomainTheme,
    pal: DashThemePalette,
    anim: GearShiftAnim
) {
    let hero = stage.upperHeroSlot.rect
    let m = ctx.metrics
    let s = ctx.s
    let cx = hero.midX
    let hasGearRail = ctx.fx.gearMix > 0.01 && strLen(ctx.effectiveGear.label) > 0
    let speedFrac = dClamp(ctx.fx.speedFrac, 0.0, 1.0)
    let redline = dClamp(ctx.fx.redlineGlow, 0.0, 1.0)
    let afterBoost = anim.afterglow

    // Subtle atmospheric spotlight behind main speed cluster
    let arcRadius = dMin(hero.height * 0.46, hero.width * 0.36)
    let centerY = hero.midY + (hasGearRail ? mHy(m, 12.0) : mHy(m, 2.0))
    canvas.drawRadialGlow(
        cx: cx,
        cy: centerY,
        radius: arcRadius * 1.48,
        innerColor: withAlpha(dom.primary, 0.16 + 0.12 * speedFrac + 0.14 * afterBoost),
        outerColor: withAlpha(dom.primary, 0.0)
    )

    // Twin open sculptural plasma speed arcs flanking the speed digits (left: 146..214 deg, right: 326..394 deg)
    let arcR = dMin(hero.height * 0.44, hero.width * 0.41)
    let trackW = mLine(m, 5.5)
    let activeW = mLine(m, 6.2)

    // Left outer track + speed fill (sweeps bottom-left 146 -> top-left 214)
    canvas.drawArc(
        cx: cx, cy: centerY, radius: arcR,
        startDeg: 144.0, endDeg: 216.0,
        color: rgba(164.0, 188.0, 218.0, 0.15),
        lineWidth: trackW,
        cap: DashLineCap.round
    )
    // Right outer track + speed fill (sweeps bottom-right 36 -> top-right -36 i.e. 324..396)
    canvas.drawArc(
        cx: cx, cy: centerY, radius: arcR,
        startDeg: 324.0, endDeg: 396.0,
        color: rgba(164.0, 188.0, 218.0, 0.15),
        lineWidth: trackW,
        cap: DashLineCap.round
    )

    // Subtle outer hairline accent arcs
    let outerR = arcR + mPx(m, 10.0)
    canvas.drawArc(
        cx: cx, cy: centerY, radius: outerR,
        startDeg: 152.0, endDeg: 208.0,
        color: withAlpha(dom.secondary, 0.24 + 0.22 * afterBoost),
        lineWidth: mLine(m, 1.5),
        cap: DashLineCap.round
    )
    canvas.drawArc(
        cx: cx, cy: centerY, radius: outerR,
        startDeg: 332.0, endDeg: 388.0,
        color: withAlpha(dom.primary, 0.24 + 0.22 * afterBoost),
        lineWidth: mLine(m, 1.5),
        cap: DashLineCap.round
    )

    // Active speed progress fills on both symmetrical plasma wings
    let fillSpan = 72.0 * dMax(0.03, speedFrac)
    let arcAccentL = mixColor(dom.primary, pal.accentDanger, redline * 0.72)
    let arcAccentR = mixColor(dom.secondary, pal.accentDanger, redline * 0.72)

    // Left wing fills upward: 144 -> 144 + fillSpan
    canvas.drawArc(
        cx: cx, cy: centerY, radius: arcR,
        startDeg: 144.0, endDeg: 144.0 + fillSpan,
        color: withAlpha(arcAccentL, 0.30),
        lineWidth: activeW * 2.1,
        cap: DashLineCap.round
    )
    canvas.drawArc(
        cx: cx, cy: centerY, radius: arcR,
        startDeg: 144.0, endDeg: 144.0 + fillSpan,
        color: arcAccentL,
        lineWidth: activeW,
        cap: DashLineCap.round
    )
    // Right wing fills symmetrically upward: 396 - fillSpan -> 396
    canvas.drawArc(
        cx: cx, cy: centerY, radius: arcR,
        startDeg: 396.0 - fillSpan, endDeg: 396.0,
        color: withAlpha(arcAccentR, 0.30),
        lineWidth: activeW * 2.1,
        cap: DashLineCap.round
    )
    canvas.drawArc(
        cx: cx, cy: centerY, radius: arcR,
        startDeg: 396.0 - fillSpan, endDeg: 396.0,
        color: arcAccentR,
        lineWidth: activeW,
        cap: DashLineCap.round
    )

    // Glowing tip sparks at the active speed wing tips
    let tipAngL = (144.0 + fillSpan) * DASH_PI / 180.0
    let tipAngR = (396.0 - fillSpan) * DASH_PI / 180.0
    canvas.fillCircle(
        cx: cx + dCos(tipAngL) * arcR,
        cy: centerY + dSin(tipAngL) * arcR,
        radius: mPx(m, 3.8),
        color: dom.core
    )
    canvas.fillCircle(
        cx: cx + dCos(tipAngR) * arcR,
        cy: centerY + dSin(tipAngR) * arcR,
        radius: mPx(m, 3.8),
        color: dom.core
    )

    // Compact live Ninebot gear ladder rail docked cleanly above speed digits (0px when no gear data)
    if hasGearRail {
        let railY = hero.minY + mHy(m, 20.0)
        drawGearLadderRail(
            canvas: canvas,
            cx: cx,
            y: railY,
            maxWidth: hero.width * 0.86,
            ctx: ctx,
            dom: dom,
            pal: pal,
            pulseBoost: ctx.fx.gearShiftPulse
        )
    }

    // L1 Giant Sculptural Speed Readout
    let speedInt = iMax(0, roundInt(s.speedKmh))
    let speedStr = "\(speedInt)"
    let isThreeDigits = strLen(speedStr) >= 3
    let targetBasePt = isThreeDigits ? 104.0 : 126.0
    let maxByWidth = hero.width * (isThreeDigits ? 0.36 : 0.46)
    let maxByHeight = hero.height * (hasGearRail ? 0.56 : 0.64)
    let speedPt = dMin(mSp(m, targetBasePt), dMin(maxByWidth, maxByHeight))
    let speedY = centerY - mHy(m, 3.0)

    let speedTopCol = rgba(255.0, 255.0, 255.0)
    let speedBotCol = mixColor(dom.core, pal.accentDanger, redline * 0.55)
    canvas.drawGradientText(
        text: speedStr,
        x: cx,
        y: speedY,
        size: speedPt,
        colors: [speedTopCol, speedTopCol, speedBotCol],
        glowColor: withAlpha(mixColor(dom.primary, pal.accentDanger, redline * 0.7), 0.52 + 0.25 * afterBoost),
        skew: -0.08,
        align: DashTextAlign.center,
        kern: isThreeDigits ? -3.0 : -2.0,
        horizontal: false
    )

    // Clean unit + subtle active gear mode whisper right under speed
    let unitY = speedY + speedPt * 0.47
    canvas.drawText(
        text: "km/h",
        x: cx,
        y: unitY,
        size: mSp(m, 14.0),
        weight: DashFontWeight.bold,
        color: withAlpha(dom.primary, 0.92),
        align: DashTextAlign.center,
        skew: -0.06
    )
}

private func drawGearShiftLoadBlade(
    canvas: DashCanvas,
    ctx: DashThemeContext,
    stage: ResponsiveStage,
    dom: GearDomainTheme,
    pal: DashThemePalette,
    anim: GearShiftAnim
) {
    let slot = stage.midLoadSlot
    guard slot.isVisible else { return }
    let r = slot.rect
    let m = ctx.metrics
    let pm = dClamp(ctx.fx.powerMix, 0.0, 1.0)
    let gm = dClamp(1.0 - ctx.fx.powerMix, 0.0, 1.0)
    let outF = dClamp(ctx.fx.loadOutFrac, 0.0, 1.0)
    let regF = dClamp(ctx.fx.loadRegenFrac, 0.0, 1.0)
    let holdF = dClamp(ctx.fx.loadHoldFrac, 0.0, 1.0)
    let redHot = dClamp((outF - 0.74) / 0.26, 0.0, 1.0)

    // Upper row of midLoadSlot: crisp integer-Watt Power <-> ±G readout
    let readoutY = r.minY + r.height * 0.34
    let subY = readoutY + mHy(m, 4.0)

    if pm > 0.02 {
        let wVal = ctx.s.vehiclePowerWatts ?? ctx.fx.lastValidPowerWatts
        let rw = roundInt(wVal)
        let isRegen = wVal < -40.0
        let valCol = isRegen
            ? lightenColor(pal.accentRegen, 0.20)
            : mixColor(mixColor(pal.textPrimary, dom.core, 0.35), pal.accentDanger, redHot)
        let glowCol = isRegen ? pal.accentRegen : mixColor(dom.primary, pal.accentDanger, redHot)
        let valPt = mSp(m, 34.0)
        let unitPt = mSp(m, 16.0)

        // Left-anchored integer watts, right-anchored peak power summary (clean horizontal rhythm!)
        canvas.drawText(
            text: "\(rw)",
            x: r.minX,
            y: readoutY,
            size: valPt,
            weight: DashFontWeight.heavy,
            color: withAlpha(valCol, pm),
            align: DashTextAlign.left,
            monoDigits: true,
            glowColor: withAlpha(glowCol, 0.36 * pm),
            skew: -0.06
        )
        let digitW = toDouble(strLen("\(rw)")) * valPt * 0.64
        canvas.drawText(
            text: "W",
            x: r.minX + digitW + mWx(m, 9.0),
            y: readoutY + valPt * 0.14,
            size: unitPt,
            weight: DashFontWeight.bold,
            color: withAlpha(dom.primary, 0.90 * pm),
            align: DashTextAlign.left
        )

        let peakW = roundInt(dMax(ctx.s.peakPowerWatts, dMax(0.0, wVal)))
        let rightLabel = isRegen ? "动能回收" : (peakW >= 50 ? "峰值 \(peakW) W" : "实时功率")
        canvas.drawText(
            text: rightLabel,
            x: r.maxX,
            y: subY,
            size: mSp(m, 14.0),
            weight: DashFontWeight.bold,
            color: withAlpha(isRegen ? pal.accentRegen : pal.textSecondary, 0.92 * pm),
            align: DashTextAlign.right,
            monoDigits: true
        )
    }

    if gm > 0.02 {
        let gVal = ctx.s.longitudinalG
        let gStr = dAbs(gVal) < 0.03 ? "0.00" : fmtSigned2(gVal)
        let isBrk = gVal < -0.04
        let valCol = isBrk ? lightenColor(pal.accentDanger, 0.22) : pal.textPrimary
        let glowCol = isBrk ? pal.accentDanger : dom.primary
        let valPt = mSp(m, 32.0)
        let unitPt = mSp(m, 16.0)

        canvas.drawText(
            text: gStr,
            x: r.minX,
            y: readoutY,
            size: valPt,
            weight: DashFontWeight.heavy,
            color: withAlpha(valCol, gm),
            align: DashTextAlign.left,
            monoDigits: true,
            glowColor: withAlpha(glowCol, 0.36 * gm),
            skew: -0.06
        )
        let digitW = toDouble(strLen(gStr)) * valPt * 0.60
        canvas.drawText(
            text: "G",
            x: r.minX + digitW + mWx(m, 9.0),
            y: readoutY + valPt * 0.14,
            size: unitPt,
            weight: DashFontWeight.bold,
            color: withAlpha(dom.primary, 0.90 * gm),
            align: DashTextAlign.left
        )

        let gSub = isBrk
            ? "制动 · 峰值 \(fmt2(ctx.fx.gPeak))G"
            : (ctx.fx.gPeak >= 0.05 ? "加速 · 峰值 \(fmt2(ctx.fx.gPeak))G" : "纵向加速度")
        canvas.drawText(
            text: gSub,
            x: r.maxX,
            y: subY,
            size: mSp(m, 14.0),
            weight: DashFontWeight.bold,
            color: withAlpha(pal.textSecondary, 0.92 * gm),
            align: DashTextAlign.right,
            monoDigits: true
        )
    }

    // Lower row of midLoadSlot: 26-segment slanted neon plasma blade (left 22% regen/brake + right 78% drive/accel)
    let bladeY = r.minY + r.height * 0.76
    let bladeH = dClamp(mHy(m, 13.0), 7.0, r.height * 0.26)
    let regenZoneW = r.width * 0.22
    let zeroX = r.minX + regenZoneW
    let driveZoneW = r.width - regenZoneW
    let slant = mWx(m, 4.5)

    // 6 regen segments (growing right-to-left from zeroX)
    let regenSegs = 6
    let regenGap = mWx(m, 3.0)
    let regenSegW = dMax(2.5, (regenZoneW - mWx(m, 6.0) - regenGap * toDouble(regenSegs - 1)) / toDouble(regenSegs))
    for i in 0..<regenSegs {
        let fracEnd = toDouble(i + 1) / toDouble(regenSegs)
        let fracStart = toDouble(i) / toDouble(regenSegs)
        let lit = dClamp((regF - fracStart) / dMax(0.01, fracEnd - fracStart), 0.0, 1.0)
        let xRight = zeroX - mWx(m, 4.0) - toDouble(i) * (regenSegW + regenGap)
        let xLeft = xRight - regenSegW
        let segCol = lit > 0.02
            ? mixColor(rgba(164.0, 188.0, 218.0, 0.14), pal.accentRegen, lit)
            : rgba(164.0, 188.0, 218.0, 0.14)
        let segP = DashPath()
        segP.moveTo(xLeft + slant, bladeY - bladeH * 0.5)
        segP.lineTo(xRight + slant, bladeY - bladeH * 0.5)
        segP.lineTo(xRight, bladeY + bladeH * 0.5)
        segP.lineTo(xLeft, bladeY + bladeH * 0.5)
        segP.close()
        canvas.fillPath(path: segP, color: segCol)
    }

    // 20 drive segments (growing left-to-right from zeroX, colored in active gear gradient -> danger redline)
    let driveSegs = 20
    let driveGap = mWx(m, 3.0)
    let driveStartX = zeroX + mWx(m, 4.0)
    let driveAvailW = dMax(20.0, driveZoneW - mWx(m, 4.0) - slant)
    let driveSegW = dMax(2.5, (driveAvailW - driveGap * toDouble(driveSegs - 1)) / toDouble(driveSegs))
    for i in 0..<driveSegs {
        let u = toDouble(i) / toDouble(driveSegs - 1)
        let fracStart = toDouble(i) / toDouble(driveSegs)
        let fracEnd = toDouble(i + 1) / toDouble(driveSegs)
        let lit = dClamp((outF - fracStart) / dMax(0.01, fracEnd - fracStart), 0.0, 1.0)
        let xLeft = driveStartX + toDouble(i) * (driveSegW + driveGap)
        let xRight = xLeft + driveSegW

        let activeCol: DashColor
        if u < 0.62 {
            activeCol = mixColor(dom.primary, dom.secondary, u / 0.62)
        } else if u < 0.84 {
            activeCol = mixColor(dom.secondary, pal.accentWarn, (u - 0.62) / 0.22)
        } else {
            activeCol = mixColor(pal.accentWarn, pal.accentDanger, (u - 0.84) / 0.16)
        }
        let trackCol = rgba(164.0, 188.0, 218.0, 0.14 + 0.06 * anim.afterglow)
        let segCol = lit > 0.02 ? mixColor(trackCol, activeCol, lit) : trackCol

        let segP = DashPath()
        segP.moveTo(xLeft + slant, bladeY - bladeH * 0.5)
        segP.lineTo(xRight + slant, bladeY - bladeH * 0.5)
        segP.lineTo(xRight, bladeY + bladeH * 0.5)
        segP.lineTo(xLeft, bladeY + bladeH * 0.5)
        segP.close()
        canvas.fillPath(path: segP, color: segCol)
    }

    // Crisp zero-datum divider tick
    canvas.drawLine(
        x1: zeroX + slant * 0.5,
        y1: bladeY - bladeH * 0.72,
        x2: zeroX,
        y2: bladeY + bladeH * 0.72,
        color: rgba(255.0, 255.0, 255.0, 0.72),
        width: mLine(m, 2.0),
        cap: DashLineCap.round
    )

    // Glowing peak-hold marker along the drive blade
    if holdF > 0.04 {
        let holdX = driveStartX + driveAvailW * holdF
        canvas.drawRadialGlow(
            cx: holdX + slant * 0.5,
            cy: bladeY,
            radius: mPx(m, 14.0),
            innerColor: withAlpha(dom.core, 0.55),
            outerColor: withAlpha(dom.primary, 0.0)
        )
        canvas.drawLine(
            x1: holdX + slant,
            y1: bladeY - bladeH * 0.68,
            x2: holdX,
            y2: bladeY + bladeH * 0.68,
            color: rgba(255.0, 255.0, 255.0, 0.95),
            width: mLine(m, 2.4),
            cap: DashLineCap.round
        )
    }
}

private func drawGearShiftLowerDeck(
    canvas: DashCanvas,
    ctx: DashThemeContext,
    stage: ResponsiveStage,
    dom: GearDomainTheme,
    pal: DashThemePalette
) {
    let leftR = stage.lowerLeftSlot.rect
    let rightR = stage.lowerRightSlot.rect
    let m = ctx.metrics
    let s = ctx.s
    let bat = ctx.battery

    // Open-cockpit hairline horizon accent dividing mid load from lower deck
    let divY = dMin(leftR.minY, rightR.minY) - mHy(m, 2.0)
    canvas.fillLinearGradient(
        rect: DashRect(x: leftR.minX, y: divY, width: rightR.maxX - leftR.minX, height: mLine(m, 1.5)),
        x1: leftR.minX, y1: divY, x2: rightR.maxX, y2: divY,
        colors: [
            withAlpha(dom.primary, 0.0),
            withAlpha(dom.primary, 0.36),
            withAlpha(dom.secondary, 0.36),
            withAlpha(dom.secondary, 0.0)
        ],
        locations: [0.0, 0.22, 0.78, 1.0]
    )

    let row1Y = leftR.minY + leftR.height * 0.30
    let row2Y = leftR.minY + leftR.height * 0.76
    let mainPt = mSp(m, 19.0)
    let subPt = mSp(m, 13.0)

    // --- LOWER LEFT: Mandatory Clock + Trip Distance + Priority Frameless TPMS ---
    let clockText = snapshotClockText(s)
    let tripKm = fmt1(dMax(0.0, s.displayedTripDistanceKm))
    canvas.drawText(
        text: clockText,
        x: leftR.minX,
        y: row1Y,
        size: mainPt,
        weight: DashFontWeight.heavy,
        color: pal.textPrimary,
        align: DashTextAlign.left,
        monoDigits: true
    )

    let tripX = leftR.minX + mainPt * 3.45
    canvas.drawText(
        text: "\(tripKm) km",
        x: tripX,
        y: row1Y,
        size: mSp(m, 18.0),
        weight: DashFontWeight.bold,
        color: pal.textSecondary,
        align: DashTextAlign.left,
        monoDigits: true
    )

    // Right edge of left wing: active gear mode tag when BLE gear live, otherwise Max Speed
    if ctx.fx.gearMix > 0.05 && strLen(dom.key) > 0 {
        canvas.drawText(
            text: dom.englishTag,
            x: leftR.maxX,
            y: row1Y,
            size: subPt,
            weight: DashFontWeight.heavy,
            color: withAlpha(dom.primary, 0.92 * ctx.fx.gearMix),
            align: DashTextAlign.right,
            skew: -0.06
        )
    } else {
        canvas.drawText(
            text: "极速 \(fmt1(dMax(0.0, s.maxSpeedKmh)))",
            x: leftR.maxX,
            y: row1Y,
            size: subPt,
            weight: DashFontWeight.bold,
            color: pal.textSecondary,
            align: DashTextAlign.right,
            monoDigits: true
        )
    }

    if hasPriorityTirePressure(ctx) {
        let tpH = dMin(mHy(m, 25.0), leftR.height * 0.44)
        let tpRect = DashRect(
            x: leftR.minX,
            y: leftR.maxY - tpH,
            width: leftR.width,
            height: tpH
        )
        drawTirePressureWidget(canvas: canvas, rect: tpRect, ctx: ctx, pal: pal, showFrame: false)
    } else {
        let maxStr = fmt1(dMax(0.0, s.maxSpeedKmh))
        let avgStr = fmt1(dMax(0.0, s.avgSpeedKmh))
        canvas.drawText(
            text: "极速 \(maxStr)  ·  均速 \(avgStr) km/h",
            x: leftR.minX,
            y: row2Y,
            size: subPt,
            weight: DashFontWeight.bold,
            color: pal.textMuted,
            align: DashTextAlign.left,
            monoDigits: true
        )
    }

    // --- LOWER RIGHT: Vehicle Battery + Mandatory Live Voltage + Range (or GPS Compass + Sparkline) ---
    if bat.hasData {
        let batCol: DashColor
        if let pct = bat.percent {
            batCol = pct <= 15 ? pal.accentDanger : (pct <= 28 ? pal.accentWarn : pal.accentRegen)
        } else {
            batCol = dom.primary
        }

        // Left side of right wing: Battery SOC (or Voltage when only voltage exists)
        let primaryBatText: String
        if bat.percent != nil {
            primaryBatText = "\(bat.tag) \(bat.percentText)"
        } else {
            if let vt = bat.voltageText {
                primaryBatText = "电压 \(vt)"
            } else {
                primaryBatText = "电量 --"
            }
        }
        canvas.drawText(
            text: primaryBatText,
            x: rightR.minX,
            y: row1Y,
            size: mSp(m, 18.5),
            weight: DashFontWeight.heavy,
            color: batCol,
            align: DashTextAlign.left,
            monoDigits: true
        )

        // Right side of right wing: Live Voltage (mandatory when present!) and/or Remaining Range
        if let vt = bat.voltageText {
            if bat.percent != nil {
                let rightMeta: String
                if let rng = s.vehicleRangeKm {
                    rightMeta = "\(vt)  ·  \(fmt0(dMax(0.0, rng)))km"
                } else {
                    rightMeta = vt
                }
                canvas.drawText(
                    text: rightMeta,
                    x: rightR.maxX,
                    y: row1Y,
                    size: mSp(m, 17.5),
                    weight: DashFontWeight.bold,
                    color: dom.core,
                    align: DashTextAlign.right,
                    monoDigits: true
                )
            } else {
                if let rng = s.vehicleRangeKm {
                    canvas.drawText(
                        text: "续航 \(fmt1(dMax(0.0, rng))) km",
                        x: rightR.maxX,
                        y: row1Y,
                        size: mSp(m, 16.5),
                        weight: DashFontWeight.bold,
                        color: pal.textSecondary,
                        align: DashTextAlign.right,
                        monoDigits: true
                    )
                }
            }
        } else {
            if let rng = s.vehicleRangeKm {
                canvas.drawText(
                    text: "续航 \(fmt1(dMax(0.0, rng))) km",
                    x: rightR.maxX,
                    y: row1Y,
                    size: mSp(m, 17.0),
                    weight: DashFontWeight.bold,
                    color: pal.textSecondary,
                    align: DashTextAlign.right,
                    monoDigits: true
                )
            }
        }

        // Sleek luminous battery energy filament
        let barY = row2Y
        let barW = rightR.width
        let lineW = mLine(m, 3.8)
        canvas.drawLine(
            x1: rightR.minX, y1: barY,
            x2: rightR.maxX, y2: barY,
            color: rgba(164.0, 188.0, 218.0, 0.16),
            width: lineW,
            cap: DashLineCap.round
        )
        let fillW = barW * dClamp(ctx.fx.batFrac, 0.0, 1.0)
        if fillW > 2.0 {
            let tipX = rightR.minX + fillW
            canvas.drawLine(
                x1: rightR.minX, y1: barY,
                x2: tipX, y2: barY,
                color: batCol,
                width: lineW,
                cap: DashLineCap.round
            )
            canvas.fillCircle(cx: tipX, cy: barY, radius: mPx(m, 3.0), color: rgba(255.0, 255.0, 255.0, 0.94))
        }
    } else {
        // Pure GPS-only mode: zero phone battery leak! Clean compass heading + velocity ribbon
        let deg = iMax(0, roundInt(s.headingDegrees)) % 360
        canvas.drawText(
            text: "\(s.compassLabel) \(fmtDeg3(toDouble(deg)))°",
            x: rightR.minX,
            y: row1Y,
            size: mSp(m, 18.0),
            weight: DashFontWeight.heavy,
            color: pal.textPrimary,
            align: DashTextAlign.left,
            monoDigits: true
        )
        let src = sourceIndicator(s: s, darkStyle: true)
        canvas.drawText(
            text: src.label,
            x: rightR.maxX,
            y: row1Y,
            size: subPt,
            weight: DashFontWeight.bold,
            color: src.color,
            align: DashTextAlign.right,
            monoDigits: true
        )

        // Subtle live speed history ribbon
        let hist = s.speedHistory
        let hCount = hist.count
        let maxS = dMax(40.0, s.maxScaleKmh)
        let waveTop = row2Y - dMin(mHy(m, 8.0), rightR.height * 0.16)
        let waveBot = row2Y + dMin(mHy(m, 5.0), rightR.height * 0.10)
        let waveH = dMax(6.0, waveBot - waveTop)
        canvas.drawLine(
            x1: rightR.minX, y1: waveBot,
            x2: rightR.maxX, y2: waveBot,
            color: rgba(164.0, 188.0, 218.0, 0.16),
            width: mLine(m, 1.5),
            cap: DashLineCap.round
        )
        if hCount >= 2 {
            let ribbon = DashPath()
            var lastX = rightR.minX
            var lastY = waveBot
            for idx in 0..<hCount {
                let u = toDouble(idx) / toDouble(hCount - 1)
                let px = rightR.minX + rightR.width * u
                let py = waveBot - waveH * dClamp(hist[idx] / maxS, 0.0, 1.0)
                if idx == 0 {
                    ribbon.moveTo(px, py)
                } else {
                    ribbon.lineTo(px, py)
                }
                lastX = px
                lastY = py
            }
            canvas.strokePath(
                path: ribbon,
                color: withAlpha(dom.primary, 0.82),
                lineWidth: mLine(m, 2.2),
                cap: DashLineCap.round,
                join: DashLineJoin.round,
                dash: nil
            )
            canvas.fillCircle(cx: lastX, cy: lastY, radius: mPx(m, 2.6), color: dom.core)
        }
    }
}

// MARK: - Pass 3a: Unclipped Full-Screen Shift Shockwave & Edge Surge (Pure Vector FX, ZERO Text)

private func drawGearShiftShockwaveUnclipped(
    canvas: DashCanvas,
    ctx: DashThemeContext,
    stage: ResponsiveStage,
    nextDom: GearDomainTheme,
    anim: GearShiftAnim
) {
    guard anim.isShifting else { return }
    let sp = ctx.screen
    let m = ctx.metrics
    let w = sp.width
    let h = sp.height
    let cx = anim.shiftCx
    let cy = anim.shiftCy
    let workH = stage.workRect.height
    let ha = anim.heroAlpha
    let sc = anim.heroScale
    let ringR = dMin(workH * 0.33, stage.workRect.width * 0.21) * sc

    // 1. Focused radial dark focus-vignette behind the giant emblem (feathers cleanly to 0 at edges so
    //    the live prevDom -> nextDom shockwave color wipe remains 100% vivid across the outer canvas!)
    if anim.scrimAlpha > 0.01 {
        let focusR = dMax(ringR * 2.15, mPx(m, 235.0))
        canvas.drawRadialGradient(
            cx: cx,
            cy: cy,
            radius: focusR,
            colors: [
                withAlpha(nextDom.bgMid, anim.scrimAlpha * 0.96),
                rgba(2.0, 4.0, 10.0, anim.scrimAlpha * 0.86),
                rgba(2.0, 4.0, 10.0, anim.scrimAlpha * 0.36),
                rgba(0.0, 0.0, 0.0, 0.0)
            ],
            locations: [0.0, 0.46, 0.74, 1.0]
        )
    }

    // 2. Intense centered neon plasma aura + rotating cyber portal arcs (unclipped = ZERO rectangular keepout cut!)
    if ha > 0.01 {
        let auraR = dMin(stage.workRect.width * 0.32, workH * 0.52) * sc
        canvas.drawRadialGlow(
            cx: cx,
            cy: cy,
            radius: auraR * 1.38,
            innerColor: withAlpha(nextDom.primary, 0.52 * ha),
            outerColor: withAlpha(nextDom.primary, 0.0)
        )
        canvas.drawRadialGlow(
            cx: cx,
            cy: cy,
            radius: auraR * 0.74,
            innerColor: withAlpha(nextDom.secondary, 0.42 * ha),
            outerColor: withAlpha(nextDom.secondary, 0.0)
        )

        let spinDeg = anim.elapsed * 95.0
        canvas.drawArc(
            cx: cx, cy: cy, radius: ringR,
            startDeg: 20.0 + spinDeg, endDeg: 145.0 + spinDeg,
            color: withAlpha(nextDom.primary, 0.86 * ha),
            lineWidth: mLine(m, 4.2),
            cap: DashLineCap.round
        )
        canvas.drawArc(
            cx: cx, cy: cy, radius: ringR,
            startDeg: 200.0 + spinDeg, endDeg: 325.0 + spinDeg,
            color: withAlpha(nextDom.secondary, 0.86 * ha),
            lineWidth: mLine(m, 4.2),
            cap: DashLineCap.round
        )
        canvas.drawArc(
            cx: cx, cy: cy, radius: ringR + mPx(m, 11.0) * sc,
            startDeg: 110.0 - spinDeg * 0.7, endDeg: 245.0 - spinDeg * 0.7,
            color: withAlpha(nextDom.core, 0.46 * ha),
            lineWidth: mLine(m, 1.8),
            cap: DashLineCap.round
        )
        canvas.drawArc(
            cx: cx, cy: cy, radius: ringR + mPx(m, 11.0) * sc,
            startDeg: 290.0 - spinDeg * 0.7, endDeg: 425.0 - spinDeg * 0.7,
            color: withAlpha(nextDom.core, 0.46 * ha),
            lineWidth: mLine(m, 1.8),
            cap: DashLineCap.round
        )

        // Directional shift chevrons (pure vector strokes, unclipped so never sliced near top/bottom!)
        if anim.shiftDir != 0 {
            let chevBaseY = anim.shiftDir > 0
                ? (cy - ringR - mPx(m, 12.0))
                : (cy + ringR + mPx(m, 14.0))
            drawShiftDirectionChevrons(
                canvas: canvas,
                cx: cx,
                baseY: chevBaseY,
                dir: anim.shiftDir,
                scale: sc,
                alpha: ha,
                elapsed: anim.elapsed,
                m: m,
                color: nextDom.core
            )
        }

        // Expanding luminous accent hairline beneath giant glyph
        let barY = cy + ringR * 0.68
        let barHalfW = mWx(m, 112.0) * gsEaseOutCubic(dClamp(anim.elapsed / 0.22, 0.0, 1.0)) * sc
        if barHalfW > 4.0 {
            canvas.fillLinearGradient(
                rect: DashRect(x: cx - barHalfW, y: barY - mLine(m, 1.3), width: barHalfW * 2.0, height: mLine(m, 2.6)),
                x1: cx - barHalfW, y1: barY, x2: cx + barHalfW, y2: barY,
                colors: [
                    withAlpha(nextDom.primary, 0.0),
                    withAlpha(nextDom.primary, 0.90 * ha),
                    withAlpha(nextDom.core, 0.96 * ha),
                    withAlpha(nextDom.secondary, 0.90 * ha),
                    withAlpha(nextDom.secondary, 0.0)
                ],
                locations: [0.0, 0.25, 0.50, 0.75, 1.0]
            )
        }
    }

    // 3. Crisp ignition full-width horizontal energy light-blade slash (0.00..0.22s)
    if anim.slashAlpha > 0.01 {
        let sa = anim.slashAlpha
        let bladeHalfH = mHy(m, 28.0) * sa
        canvas.fillLinearGradient(
            rect: DashRect(x: 0.0, y: cy - bladeHalfH, width: w, height: dMax(2.0, bladeHalfH * 2.0)),
            x1: w * 0.5, y1: cy - bladeHalfH,
            x2: w * 0.5, y2: cy + bladeHalfH,
            colors: [
                withAlpha(nextDom.primary, 0.0),
                withAlpha(nextDom.primary, 0.62 * sa),
                withAlpha(nextDom.core, 0.94 * sa),
                withAlpha(nextDom.primary, 0.62 * sa),
                withAlpha(nextDom.primary, 0.0)
            ],
            locations: [0.0, 0.36, 0.50, 0.64, 1.0]
        )
        canvas.drawLine(
            x1: 0.0, y1: cy,
            x2: w, y2: cy,
            color: rgba(255.0, 255.0, 255.0, 0.94 * sa),
            width: mLine(m, 3.2 * sa),
            cap: DashLineCap.butt
        )
    }

    // 4. Expanding primary & echo shockwave rings + 24 outward-exploding plasma shards
    if anim.waveFade > 0.01 {
        let wf = anim.waveFade
        let waveR = dMax(8.0, anim.waveFrac * anim.maxDiagR)

        // Wide outer plasma bloom ring
        canvas.drawArc(
            cx: cx, cy: cy, radius: waveR,
            startDeg: 0.0, endDeg: 360.0,
            color: withAlpha(nextDom.primary, 0.34 * wf),
            lineWidth: mLine(m, 30.0 * (0.45 + 0.55 * wf)),
            cap: DashLineCap.butt
        )
        // Vivid secondary-primary plasma core ring
        canvas.drawArc(
            cx: cx, cy: cy, radius: waveR,
            startDeg: 0.0, endDeg: 360.0,
            color: withAlpha(nextDom.secondary, 0.88 * wf),
            lineWidth: mLine(m, 7.8),
            cap: DashLineCap.butt
        )
        // White-hot leading razor shock front
        canvas.drawArc(
            cx: cx, cy: cy, radius: waveR + mPx(m, 1.5),
            startDeg: 0.0, endDeg: 360.0,
            color: withAlpha(nextDom.core, 0.96 * wf),
            lineWidth: mLine(m, 2.8),
            cap: DashLineCap.butt
        )

        // Secondary trailing harmonic echo ring
        let echoR = waveR * 0.78
        if echoR > mPx(m, 24.0) {
            canvas.drawArc(
                cx: cx, cy: cy, radius: echoR,
                startDeg: 0.0, endDeg: 360.0,
                color: withAlpha(nextDom.primary, 0.48 * wf),
                lineWidth: mLine(m, 3.4),
                cap: DashLineCap.butt
            )
        }

        // 24 kinetic plasma shards erupting right off the expanding wave boundary
        let shardCount = 24
        for i in 0..<shardCount {
            let ang = (toDouble(i) / toDouble(shardCount)) * DASH_PI * 2.0 + hashUnit(i, 73) * 0.16
            let jitter = 0.88 + 0.24 * hashUnit(i, 91)
            let sr0 = dMax(6.0, waveR * jitter - mPx(m, 16.0))
            let shardLen = mPx(m, 24.0 + 36.0 * hashUnit(i, 37)) * (0.55 + 0.45 * anim.waveFrac)
            let sr1 = sr0 + shardLen
            let dx = dCos(ang)
            let dy = dSin(ang)
            let col = (i % 2 == 0) ? nextDom.core : nextDom.primary
            canvas.drawLine(
                x1: cx + dx * sr0,
                y1: cy + dy * sr0,
                x2: cx + dx * sr1,
                y2: cy + dy * sr1,
                color: withAlpha(col, 0.86 * wf),
                width: mLine(m, 2.4 + 1.2 * hashUnit(i, 13)),
                cap: DashLineCap.round
            )
        }
    }

    // 5. Full-bleed 4-edge plasma surge when shockwave locks into the screen perimeter
    if anim.edgeFlash > 0.01 {
        let ef = anim.edgeFlash
        let sideSpan = mWx(m, 76.0)
        let vertSpan = mHy(m, 46.0)

        canvas.fillLinearGradient(
            rect: DashRect(x: 0.0, y: 0.0, width: sideSpan, height: h),
            x1: 0.0, y1: h * 0.5, x2: sideSpan, y2: h * 0.5,
            colors: [withAlpha(nextDom.primary, 0.68 * ef), withAlpha(nextDom.primary, 0.0)],
            locations: [0.0, 1.0]
        )
        canvas.fillLinearGradient(
            rect: DashRect(x: w - sideSpan, y: 0.0, width: sideSpan, height: h),
            x1: w, y1: h * 0.5, x2: w - sideSpan, y2: h * 0.5,
            colors: [withAlpha(nextDom.secondary, 0.68 * ef), withAlpha(nextDom.secondary, 0.0)],
            locations: [0.0, 1.0]
        )
        canvas.fillLinearGradient(
            rect: DashRect(x: 0.0, y: 0.0, width: w, height: vertSpan),
            x1: w * 0.5, y1: 0.0, x2: w * 0.5, y2: vertSpan,
            colors: [withAlpha(nextDom.primary, 0.48 * ef), withAlpha(nextDom.primary, 0.0)],
            locations: [0.0, 1.0]
        )
        canvas.fillLinearGradient(
            rect: DashRect(x: 0.0, y: h - vertSpan, width: w, height: vertSpan),
            x1: w * 0.5, y1: h, x2: w * 0.5, y2: h - vertSpan,
            colors: [withAlpha(nextDom.secondary, 0.48 * ef), withAlpha(nextDom.secondary, 0.0)],
            locations: [0.0, 1.0]
        )
    }
}

// MARK: - Pass 3b: Clipped Giant Centered Gear Emblem & Mode Callout (Strictly inside clipOutKeepouts)

private func drawShiftDirectionChevrons(
    canvas: DashCanvas,
    cx: Double,
    baseY: Double,
    dir: Int,
    scale: Double,
    alpha: Double,
    elapsed: Double,
    m: DashScaleMetrics,
    color: DashColor
) {
    if dir == 0 || alpha <= 0.01 {
        return
    }
    let sign = dir > 0 ? -1.0 : 1.0
    let wHalf = mPx(m, 22.0) * scale
    let chevH = mPx(m, 10.0) * scale
    let spacing = mPx(m, 14.0) * scale
    let drift = dClamp(elapsed * 2.4, 0.0, 1.0) * mPx(m, 14.0)

    for i in 0..<2 {
        let cy = baseY + sign * (toDouble(i) * spacing + drift)
        let tipY = cy + sign * chevH
        let p = DashPath()
        p.moveTo(cx - wHalf, cy)
        p.lineTo(cx, tipY)
        p.lineTo(cx + wHalf, cy)
        let layerAlpha = alpha * (i == 0 ? 0.92 : 0.48)
        canvas.strokePath(
            path: p,
            color: withAlpha(color, layerAlpha),
            lineWidth: mLine(m, 3.2),
            cap: DashLineCap.round,
            join: DashLineJoin.round,
            dash: nil
        )
    }
}

private func drawGiantCenteredGearEmblem(
    canvas: DashCanvas,
    ctx: DashThemeContext,
    stage: ResponsiveStage,
    nextDom: GearDomainTheme,
    anim: GearShiftAnim
) {
    guard anim.isShifting && anim.heroAlpha > 0.01 else { return }
    let m = ctx.metrics
    let ha = anim.heroAlpha
    let sc = anim.heroScale
    let cx = anim.shiftCx
    let cy = anim.shiftCy
    let workH = stage.workRect.height
    let ringR = dMin(workH * 0.33, stage.workRect.width * 0.21) * sc

    // 1. Compact transition trail right above giant glyph (e.g. "D  ▸  S")
    if strLen(anim.prevLabel) > 0 && anim.prevLabel != anim.activeLabel {
        let trailY = cy - ringR * 0.72
        canvas.drawText(
            text: "\(anim.prevLabel)  ▸  \(anim.activeLabel)",
            x: cx,
            y: trailY,
            size: mSp(m, 18.0) * (0.92 + 0.08 * sc),
            weight: DashFontWeight.heavy,
            color: withAlpha(nextDom.core, 0.90 * ha),
            align: DashTextAlign.center,
            monoDigits: true,
            glowColor: withAlpha(nextDom.primary, 0.68 * ha),
            skew: -0.08
        )
    }

    // 2. GIANT CENTERED GEAR LETTER (Hero focal explosion!)
    let isWideGlyph = strLen(anim.activeLabel) >= 2
    let baseGlyphPt = isWideGlyph ? 154.0 : 194.0
    let glyphPt = dMin(mSp(m, baseGlyphPt), workH * (isWideGlyph ? 0.39 : 0.47)) * sc
    canvas.drawGradientText(
        text: anim.activeLabel,
        x: cx,
        y: cy - mHy(m, 8.0),
        size: glyphPt,
        colors: [
            rgba(255.0, 255.0, 255.0, ha),
            withAlpha(nextDom.core, ha),
            withAlpha(nextDom.primary, ha),
            withAlpha(nextDom.secondary, ha)
        ],
        glowColor: withAlpha(nextDom.primary, 0.92 * ha),
        skew: -0.10,
        align: DashTextAlign.center,
        kern: isWideGlyph ? -4.0 : 0.0,
        horizontal: false
    )

    // 3. Bilingual Mode Callout cleanly tucked beneath accent hairline (stays above lower deck!)
    let modeTitleY = cy + ringR * 0.68 + mHy(m, 18.0)
    canvas.drawText(
        text: "\(nextDom.englishTag)  ·  \(nextDom.chineseTag)",
        x: cx,
        y: modeTitleY,
        size: mSp(m, 19.5) * (0.94 + 0.06 * sc),
        weight: DashFontWeight.heavy,
        color: withAlpha(nextDom.core, 0.96 * ha),
        align: DashTextAlign.center,
        glowColor: withAlpha(nextDom.primary, 0.74 * ha),
        skew: -0.06
    )
}

// MARK: - Registered Theme Entry

public func drawGearShiftTheme(
    canvas: DashCanvas,
    powerFX: PowerFXState,
    reactiveFX: ReactiveThemeState,
    s: TelemetrySnapshot
) {
    let ctx = beginReactiveThemeFrame(
        themeKey: "gearshift",
        canvas: canvas,
        state: reactiveFX,
        powerFX: powerFX,
        s: s
    )
    let stage = resolveResponsiveStage(ctx: ctx, policy: UpperLayoutPolicy.expandHeroWhenNoNav)
    let anim = buildGearShiftAnim(ctx: ctx, stage: stage)

    let activeGearLabel = ctx.fx.gearMix > 0.01 ? anim.activeLabel : ""
    let nextDom = resolveGearDomain(label: activeGearLabel)
    let prevDom = anim.isShifting ? resolveGearDomain(label: anim.prevLabel) : nextDom
    let hudDom = anim.isShifting ? blendGearDomain(prevDom, nextDom, anim.hudColorMix) : nextDom
    let pal = makeGearShiftPalette(dom: hudDom)

    // Pass 1 (Spec v3.4): Unclipped full-screen dynamic backdrop + radial color-expansion iris (`0..W x 0..H`)
    drawFullScreenGearBackdropPass(
        canvas: canvas,
        ctx: ctx,
        prevDom: prevDom,
        nextDom: nextDom,
        anim: anim
    )

    // Pass 2 (Spec v3.4): Clipped HUD readouts & pluggable navigation viewport
    canvas.save()
    canvas.clipOutKeepouts()

    drawNavViewportWidget(
        canvas: canvas,
        slot: stage.navSlot,
        slideOffsetX: stage.navSlideOffsetX,
        ctx: ctx,
        pal: pal,
        frameStyle: NavFrameStyle.seamlessVignette
    )

    drawGearShiftHeroCluster(
        canvas: canvas,
        ctx: ctx,
        stage: stage,
        dom: hudDom,
        pal: pal,
        anim: anim
    )

    drawGearShiftLoadBlade(
        canvas: canvas,
        ctx: ctx,
        stage: stage,
        dom: hudDom,
        pal: pal,
        anim: anim
    )

    drawGearShiftLowerDeck(
        canvas: canvas,
        ctx: ctx,
        stage: stage,
        dom: hudDom,
        pal: pal
    )

    canvas.restore()

    // Pass 3a (Unclipped full-screen vector FX only — ZERO text calls): scrim + aura + portal arcs + light-blade + shockwaves + edge surge
    if anim.isShifting {
        drawGearShiftShockwaveUnclipped(
            canvas: canvas,
            ctx: ctx,
            stage: stage,
            nextDom: nextDom,
            anim: anim
        )

        // Pass 3b (Clipped): Giant centered gear emblem & mode callout strictly inside clipOutKeepouts()
        canvas.save()
        canvas.clipOutKeepouts()
        drawGiantCenteredGearEmblem(
            canvas: canvas,
            ctx: ctx,
            stage: stage,
            nextDom: nextDom,
            anim: anim
        )
        canvas.restore()
    }
}
