// Copyright (c) 2026 Fancy (zyfzsi) <https://github.com/zyfzsi/NinebotDash>
// SPDX-License-Identifier: GPL-3.0-only
// Licensed under the GNU General Public License v3.0 with additional terms under Section 7 (see NOTICE).

import Foundation

// @ninebot-theme
// id: aurorachord
// swiftCase: auroraChord
// kotlinCase: AURORA_CHORD
// tier: official
// order: 120
// name: 极光弦澜
// shortTag: 全屏流体弦波
// subtitle: 全屏极光干涉场 · 随速声纹双翼 · 驻波弦包负载
// description: 全动态流体弦波座舱：多层谐振极光丝带与垂幕光束在全屏无界流动，随车速、转向倾角与电驱/回收方向实时改变波速、色温与光子流向；主车速配动态声纹谐振双翼，中部采用双向驻波弦包一体呈现整瓦功率与纵向 G 值。
// author: @Fancy
// authorUrl: https://github.com/zyfzsi
// appearance: dark
// brands: all
// screens: all
// tags: scifi, minimal
// entry: drawAuroraChordTheme
// reactive: true
// navigation: true
// mapBackdrop: true
// continuousDynamic: true

// MARK: - Official Dynamic Theme: AURORA CHORD 极光弦澜 (Spec v3.3 Full-Screen Continuous Dynamic)
// Auto-synced to Android Kotlin via `Tools/sync_themes.py`.

private struct AuroraChordMotion {
    let idleRad: Double
    let flowRad: Double
    let fastRad: Double
    let pulseRad: Double
    let speedFrac: Double
    let outFrac: Double
    let regFrac: Double
    let holdFrac: Double
    let redline: Double
    let regenMix: Double
    let bankShiftY: Double
}

private func makeAuroraChordPalette(redline: Double) -> DashThemePalette {
    let jade = rgba(32.0, 242.0, 198.0)
    let iris = rgba(98.0, 156.0, 255.0)
    let coral = rgba(255.0, 86.0, 134.0)
    let primary = mixColor(jade, coral, redline * 0.65)
    return DashThemePalette(
        isDark: true,
        bgPrimary: rgba(4.0, 11.0, 20.0),
        surfaceFill: rgba(10.0, 22.0, 36.0),
        surfaceStroke: withAlpha(primary, 0.34),
        trackFill: rgba(118.0, 152.0, 188.0, 0.20),
        textPrimary: rgba(244.0, 250.0, 255.0),
        textSecondary: rgba(182.0, 206.0, 228.0),
        textMuted: rgba(118.0, 146.0, 174.0),
        accentPrimary: primary,
        accentSecondary: iris,
        accentWarn: rgba(255.0, 192.0, 72.0),
        accentDanger: rgba(255.0, 64.0, 104.0),
        accentRegen: rgba(68.0, 244.0, 148.0)
    )
}

private func buildAuroraMotion(ctx: DashThemeContext) -> AuroraChordMotion {
    let wrappedSec = dRem(dAbs(ctx.now), 3600.0)
    let idleRad = wrappedSec * 1.28
    let flowRad = ctx.fx.warpPhase * DASH_PI * 2.0
    let fastRad = ctx.fx.starPhase * DASH_PI * 2.0
    let pulseRad = ctx.fx.railPulsePhase * DASH_PI * 2.0
    let outF = dClamp(ctx.fx.loadOutFrac, 0.0, 1.0)
    let regF = dClamp(ctx.fx.loadRegenFrac, 0.0, 1.0)
    let regenDom = regF > outF + 0.02 ? dClamp((regF - outF) * 1.65, 0.0, 1.0) : 0.0
    let bankY = dClamp(ctx.fx.rollOffset / 14.0, -1.0, 1.0) * ctx.screen.height * 0.055
    return AuroraChordMotion(
        idleRad: idleRad,
        flowRad: flowRad,
        fastRad: fastRad,
        pulseRad: pulseRad,
        speedFrac: dClamp(ctx.fx.speedFrac, 0.0, 1.0),
        outFrac: outF,
        regFrac: regF,
        holdFrac: dClamp(ctx.fx.loadHoldFrac, 0.0, 1.0),
        redline: dClamp(ctx.fx.redlineGlow, 0.0, 1.0),
        regenMix: regenDom,
        bankShiftY: bankY
    )
}

private func auroraSpectrumColor(u: Double, motion: AuroraChordMotion, pal: DashThemePalette) -> DashColor {
    let jade = rgba(32.0, 242.0, 198.0)
    let iris = rgba(98.0, 156.0, 255.0)
    let champagne = rgba(255.0, 220.0, 168.0)
    let coral = rgba(255.0, 74.0, 124.0)
    let base: DashColor
    if u < 0.46 {
        base = mixColor(jade, iris, u / 0.46)
    } else if u < 0.78 {
        base = mixColor(iris, champagne, (u - 0.46) / 0.32)
    } else {
        base = mixColor(champagne, coral, (u - 0.78) / 0.22)
    }
    let heat = dClamp(motion.outFrac * 0.48 + motion.redline * 0.62, 0.0, 1.0)
    let heated = mixColor(base, coral, heat * (0.25 + 0.55 * u))
    return mixColor(heated, pal.accentRegen, motion.regenMix * 0.78)
}

private func auroraRibbonY(
    bandIndex: Int,
    bandCount: Int,
    u: Double,
    sp: DashScreenProfile,
    motion: AuroraChordMotion
) -> Double {
    let bandFrac = (toDouble(bandIndex) + 0.5) / toDouble(iMax(1, bandCount))
    let baseY = sp.height * (0.055 + 0.89 * bandFrac)
    let dirSign = motion.regenMix > 0.5 ? 1.0 : -1.0
    let travel = motion.flowRad * dirSign + motion.idleRad * 0.45
    let seed = toDouble(bandIndex) * 1.17 + hashUnit(bandIndex, 19) * 2.4
    let ampScale = sp.height * (0.020 + 0.032 * motion.speedFrac + 0.022 * (motion.outFrac + motion.regFrac * 0.7))
    let h1 = dSin(u * DASH_PI * 2.15 + travel + seed)
    let h2 = 0.52 * dSin(u * DASH_PI * 4.30 - travel * 1.35 + seed * 1.7)
    let h3 = 0.26 * dCos(u * DASH_PI * 6.10 + motion.fastRad * dirSign + seed * 0.8)
    let tilt = (u - 0.5) * 2.0 * motion.bankShiftY * (1.0 - dAbs(bandFrac - 0.5) * 0.55)
    return baseY + (h1 + h2 + h3) * ampScale + tilt
}

private func drawAuroraFullScreenField(
    canvas: DashCanvas,
    ctx: DashThemeContext,
    stage: ResponsiveStage,
    pal: DashThemePalette,
    motion: AuroraChordMotion
) {
    let sp = ctx.screen
    let m = ctx.metrics
    let fullRect = DashRect(x: 0.0, y: 0.0, width: sp.width, height: sp.height)

    // 1. Living dichroic sky base across full 0..W x 0..H (guarantees rich borealis depth in all edge/keepout zones)
    let topSky = mixColor(
        rgba(6.0, 18.0, 30.0),
        mixColor(rgba(26.0, 12.0, 28.0), rgba(6.0, 26.0, 24.0), motion.regenMix),
        dClamp(motion.redline * 0.75 + motion.regenMix * 0.65, 0.0, 1.0)
    )
    let midSky = rgba(4.0, 10.0, 18.0)
    let botSky = mixColor(
        rgba(5.0, 15.0, 26.0),
        rgba(8.0, 24.0, 22.0),
        motion.regenMix * 0.7
    )
    canvas.fillLinearGradient(
        rect: fullRect,
        x1: sp.width * 0.35,
        y1: 0.0,
        x2: sp.width * 0.65,
        y2: sp.height,
        colors: [topSky, midSky, botSky],
        locations: [0.0, 0.54, 1.0]
    )

    // 2. Three wandering full-screen borealis nebulae (drifting seamlessly through top bar & floating overlays)
    let nebAx = sp.width * (0.24 + 0.10 * dSin(motion.idleRad * 0.72))
    let nebAy = sp.height * (0.16 + 0.08 * dCos(motion.idleRad * 0.58))
    let nebACol = auroraSpectrumColor(u: 0.12, motion: motion, pal: pal)
    canvas.drawRadialGlow(
        cx: nebAx,
        cy: nebAy,
        radius: dMax(sp.width, sp.height) * 0.48,
        innerColor: withAlpha(nebACol, 0.19 + 0.06 * motion.speedFrac),
        outerColor: withAlpha(nebACol, 0.0)
    )

    let nebBx = sp.width * (0.78 + 0.09 * dCos(motion.idleRad * 0.64 + 1.2))
    let nebBy = sp.height * (0.22 + 0.09 * dSin(motion.idleRad * 0.81 + 0.6))
    let nebBCol = auroraSpectrumColor(u: 0.68, motion: motion, pal: pal)
    canvas.drawRadialGlow(
        cx: nebBx,
        cy: nebBy,
        radius: dMax(sp.width, sp.height) * 0.46,
        innerColor: withAlpha(nebBCol, 0.18 + 0.08 * (motion.outFrac + motion.redline * 0.5)),
        outerColor: withAlpha(nebBCol, 0.0)
    )

    let nebCx = sp.width * (0.52 + 0.14 * dSin(motion.idleRad * 0.51 + 2.4))
    let nebCy = sp.height * (0.78 + 0.06 * dCos(motion.idleRad * 0.69))
    let nebCCol = auroraSpectrumColor(u: 0.36, motion: motion, pal: pal)
    canvas.drawRadialGlow(
        cx: nebCx,
        cy: nebCy,
        radius: dMax(sp.width, sp.height) * 0.42,
        innerColor: withAlpha(nebCCol, 0.13 + 0.07 * (motion.regFrac + motion.outFrac * 0.5)),
        outerColor: withAlpha(nebCCol, 0.0)
    )

    // 3. Seven slanted high-altitude borealis curtain rays descending from y = 0 across the full width
    let curtainCount = 7
    for cIdx in 0..<curtainCount {
        let baseU = (toDouble(cIdx) + 0.5) / toDouble(curtainCount)
        let sway = 0.055 * dSin(motion.idleRad * 0.85 + toDouble(cIdx) * 1.13 + motion.flowRad * 0.25)
        let topCx = sp.width * (baseU + sway)
        let curtainW = sp.width * (0.075 + 0.035 * hashUnit(cIdx, 31))
        let slantX = sp.width * 0.065 + motion.bankShiftY * 0.9
        let reachY = sp.height * (0.48 + 0.20 * hashUnit(cIdx, 47))
        let shimmer = 0.55 + 0.45 * dSin(motion.idleRad * 1.6 + toDouble(cIdx) * 1.9 + motion.pulseRad * 0.5)
        let rayAlpha = (0.042 + 0.052 * shimmer) * (0.85 + 0.35 * motion.speedFrac)
        let rayCol = auroraSpectrumColor(u: baseU, motion: motion, pal: pal)

        let rayPath = DashPath()
        rayPath.moveTo(topCx - curtainW * 0.5, 0.0)
        rayPath.lineTo(topCx + curtainW * 0.5, 0.0)
        rayPath.lineTo(topCx + curtainW * 0.95 + slantX, reachY)
        rayPath.lineTo(topCx - curtainW * 0.35 + slantX, reachY)
        rayPath.close()

        canvas.save()
        canvas.clipPath(path: rayPath, evenOdd: false)
        let minRx = dMin(topCx - curtainW, topCx - curtainW + slantX)
        let maxRx = dMax(topCx + curtainW, topCx + curtainW + slantX)
        canvas.fillLinearGradient(
            rect: DashRect(x: minRx, y: 0.0, width: dMax(8.0, maxRx - minRx), height: reachY),
            x1: topCx,
            y1: 0.0,
            x2: topCx + slantX,
            y2: reachY,
            colors: [
                withAlpha(rayCol, rayAlpha * 0.92),
                withAlpha(rayCol, rayAlpha * 0.48),
                withAlpha(rayCol, 0.0)
            ],
            locations: [0.0, 0.46, 1.0]
        )
        canvas.restore()
    }

    // 4. Seven full-screen multi-harmonic laminar silk ribbons (0..W across full 0..H) + traveling photon gliders
    let bandCount = 7
    let segs = 16
    let navFade = dClamp(stage.navSlot.alpha, 0.0, 1.0)
    let deckTopY = stage.lowerLeftSlot.rect.minY - mHy(m, 6.0)

    for bIdx in 0..<bandCount {
        let bandNorm = toDouble(bIdx) / toDouble(bandCount - 1)
        let ribbonCol = auroraSpectrumColor(u: bandNorm, motion: motion, pal: pal)
        var xs: [Double] = []
        var ys: [Double] = []
        for sIdx in 0...segs {
            let u = toDouble(sIdx) / toDouble(segs)
            let px = sp.width * u
            let py = auroraRibbonY(bandIndex: bIdx, bandCount: bandCount, u: u, sp: sp, motion: motion)
            xs.append(px)
            ys.append(py)
        }

        // Soften lower-deck ribbons slightly so subordinate numbers stay razor-sharp while keeping continuous flow
        let avgY = ys[segs / 2]
        let deckAtten = avgY > deckTopY ? 0.56 : 1.0
        let navAtten = (navFade > 0.05 && bIdx >= 1 && bIdx <= 3) ? (1.0 - 0.32 * navFade) : 1.0
        let gain = deckAtten * navAtten

        let crestPath = DashPath()
        let veilPath = DashPath()
        let veilThickness = mHy(m, 14.0 + 10.0 * hashUnit(bIdx, 73)) * (0.85 + 0.45 * motion.speedFrac)

        crestPath.moveTo(xs[0], ys[0])
        veilPath.moveTo(xs[0], ys[0])
        for sIdx in 0..<segs {
            let mx = (xs[sIdx] + xs[sIdx + 1]) * 0.5
            let my = (ys[sIdx] + ys[sIdx + 1]) * 0.5
            if sIdx == segs - 1 {
                crestPath.quadTo(xs[sIdx], ys[sIdx], xs[sIdx + 1], ys[sIdx + 1])
                veilPath.quadTo(xs[sIdx], ys[sIdx], xs[sIdx + 1], ys[sIdx + 1])
            } else {
                crestPath.quadTo(xs[sIdx], ys[sIdx], mx, my)
                veilPath.quadTo(xs[sIdx], ys[sIdx], mx, my)
            }
        }
        var revIdx = segs
        while revIdx >= 0 {
            let uRev = toDouble(revIdx) / toDouble(segs)
            let taper = 0.45 + 0.55 * dSin(uRev * DASH_PI)
            veilPath.lineTo(xs[revIdx], ys[revIdx] + veilThickness * taper)
            revIdx -= 1
        }
        veilPath.close()

        let veilAlpha = (0.048 + 0.036 * motion.speedFrac + 0.026 * motion.outFrac) * gain
        canvas.fillPath(path: veilPath, color: withAlpha(ribbonCol, veilAlpha))

        let strokeAlpha = (0.20 + 0.16 * motion.speedFrac + 0.10 * (motion.outFrac + motion.regFrac)) * gain
        let strokeW = mLine(m, bIdx % 2 == 0 ? 2.0 : 1.5)
        canvas.strokePath(
            path: crestPath,
            color: withAlpha(lightenColor(ribbonCol, 0.22), strokeAlpha),
            lineWidth: strokeW,
            cap: DashLineCap.round,
            join: DashLineJoin.round,
            dash: nil
        )

        // Two traveling photon gliders riding along each laminar wave string
        let gliderSpanU = 0.055 + 0.095 * motion.speedFrac + 0.055 * (motion.outFrac + motion.regFrac)
        for gIdx in 0..<2 {
            let phaseSeed = hashUnit(bIdx * 7 + gIdx, 91)
            let rawCycle = dRem(ctx.fx.starPhase * (0.72 + 0.18 * toDouble(bIdx % 3)) + phaseSeed, 1.0)
            let headU = motion.regenMix > 0.5 ? (1.0 - rawCycle) : rawCycle
            let tailSign = motion.regenMix > 0.5 ? 1.0 : -1.0
            let tailU = dClamp(headU + tailSign * gliderSpanU, 0.0, 1.0)
            if dAbs(headU - tailU) > 0.012 {
                let midU = (headU + tailU) * 0.5
                let hx = sp.width * headU
                let hy = auroraRibbonY(bandIndex: bIdx, bandCount: bandCount, u: headU, sp: sp, motion: motion)
                let mx = sp.width * midU
                let my = auroraRibbonY(bandIndex: bIdx, bandCount: bandCount, u: midU, sp: sp, motion: motion)
                let tx = sp.width * tailU
                let ty = auroraRibbonY(bandIndex: bIdx, bandCount: bandCount, u: tailU, sp: sp, motion: motion)

                let edgeFade = dSin(dClamp(headU, 0.0, 1.0) * DASH_PI)
                let gliderA = (0.34 + 0.38 * motion.speedFrac + 0.22 * (motion.outFrac + motion.regFrac)) * edgeFade * gain
                if gliderA > 0.04 {
                    let gPath = DashPath()
                    gPath.moveTo(tx, ty)
                    gPath.quadTo(mx, my, hx, hy)
                    canvas.strokePath(
                        path: gPath,
                        color: withAlpha(lightenColor(ribbonCol, 0.52), gliderA),
                        lineWidth: mLine(m, 2.7),
                        cap: DashLineCap.round,
                        join: DashLineJoin.round,
                        dash: nil
                    )
                    canvas.fillCircle(
                        cx: hx,
                        cy: hy,
                        radius: mPx(m, 2.3),
                        color: rgba(248.0, 252.0, 255.0, dMin(0.95, gliderA * 1.25))
                    )
                }
            }
        }
    }
}

private func drawHarmonicDiamond(
    canvas: DashCanvas,
    cx: Double,
    cy: Double,
    rx: Double,
    ry: Double,
    color: DashColor
) {
    let p = DashPath()
    p.moveTo(cx, cy - ry)
    p.lineTo(cx + rx, cy)
    p.lineTo(cx, cy + ry)
    p.lineTo(cx - rx, cy)
    p.close()
    canvas.fillPath(path: p, color: color)
}

private func drawAuroraHeroStage(
    canvas: DashCanvas,
    ctx: DashThemeContext,
    stage: ResponsiveStage,
    pal: DashThemePalette,
    motion: AuroraChordMotion
) {
    let hero = stage.upperHeroSlot.rect
    let m = ctx.metrics
    let s = ctx.s

    // 1. Frameless upper whisper strip: Live telemetry source/compass on left + Mandatory Clock (HH:mm) on right
    let headerY = hero.minY + hero.height * 0.125
    let src = sourceIndicator(s: s, darkStyle: true)
    let pulseBeat = 0.65 + 0.35 * dSin(motion.idleRad * 2.4)
    let diaR = mPx(m, 4.2)
    drawHarmonicDiamond(
        canvas: canvas,
        cx: hero.minX + diaR,
        cy: headerY,
        rx: diaR,
        ry: diaR * 1.18,
        color: withAlpha(src.color, 0.78 + 0.22 * pulseBeat)
    )

    let deg = iMax(0, roundInt(s.headingDegrees)) % 360
    let srcLabelText: String
    if hero.width >= mWx(m, 330.0) {
        srcLabelText = "\(src.label)  ·  \(s.compassLabel) \(fmtDeg3(toDouble(deg)))°"
    } else {
        srcLabelText = truncateLabel(src.label, 9)
    }
    let headerTagPt = dMin(mSp(m, 13.0), hero.height * 0.105)
    canvas.drawText(
        text: srcLabelText,
        x: hero.minX + diaR * 2.0 + mWx(m, 7.0),
        y: headerY,
        size: headerTagPt,
        weight: DashFontWeight.bold,
        color: pal.textSecondary,
        align: DashTextAlign.left,
        monoDigits: true
    )

    let clockStr = snapshotClockText(s)
    let clockPt = dClamp(dMin(mSp(m, 20.5), hero.height * 0.135), m.isCompactScreen ? 10.5 : 17.5, mSp(m, 24.0))
    canvas.drawText(
        text: clockStr,
        x: hero.maxX,
        y: headerY,
        size: clockPt,
        weight: DashFontWeight.heavy,
        color: pal.textPrimary,
        align: DashTextAlign.right,
        monoDigits: true
    )

    if s.weather.hasData && hero.width >= mWx(m, 420.0) {
        if let tempC = s.weather.temperatureC {
            let wStr = "\(s.weather.conditionText) \(roundInt(tempC))°"
            canvas.drawText(
                text: wStr,
                x: hero.maxX - clockPt * 3.15,
                y: headerY + mHy(m, 0.5),
                size: headerTagPt,
                weight: DashFontWeight.semibold,
                color: pal.textMuted,
                align: DashTextAlign.right,
                monoDigits: true
            )
        }
    }

    // 2. Sculptural L1 Hero Speed Numerals with dichroic vertical gradient & soft borealis aura
    let speedVal = iMax(0, roundInt(s.speedKmh))
    let speedText = "\(speedVal)"
    let isThreeDigit = strLen(speedText) >= 3
    let baseSpeedPt = isThreeDigit ? 114.0 : 144.0
    let speedPt = dMin(
        mSp(m, baseSpeedPt),
        dMin(hero.height * 0.64, hero.width * (isThreeDigit ? 0.42 : 0.48))
    )
    let speedCx = hero.midX
    let speedCy = hero.minY + hero.height * 0.535

    let auraCol = auroraSpectrumColor(u: 0.25 + 0.65 * motion.speedFrac, motion: motion, pal: pal)
    canvas.drawRadialGlow(
        cx: speedCx,
        cy: speedCy,
        radius: speedPt * 0.92,
        innerColor: withAlpha(auraCol, 0.14 + 0.14 * motion.speedFrac),
        outerColor: withAlpha(auraCol, 0.0)
    )

    let gradTop = rgba(252.0, 254.0, 255.0)
    let gradMid = mixColor(rgba(222.0, 248.0, 244.0), rgba(255.0, 224.0, 232.0), motion.redline)
    let gradBot = mixColor(
        mixColor(rgba(130.0, 240.0, 218.0), rgba(146.0, 188.0, 255.0), 0.45),
        rgba(255.0, 112.0, 150.0),
        motion.redline * 0.85
    )
    canvas.drawGradientText(
        text: speedText,
        x: speedCx,
        y: speedCy,
        size: speedPt,
        colors: [gradTop, gradMid, gradBot],
        glowColor: withAlpha(auraCol, 0.42 + 0.25 * motion.redline),
        skew: 0.0,
        align: DashTextAlign.center,
        kern: isThreeDigit ? -2.2 : -1.4,
        horizontal: false
    )

    // 3. Unit baseline & dynamic harmonic tuning whiskers
    let unitY = hero.maxY - hero.height * 0.105
    let unitPt = dMin(mSp(m, 13.5), hero.height * 0.095)
    canvas.drawText(
        text: "km/h",
        x: speedCx,
        y: unitY,
        size: unitPt,
        weight: DashFontWeight.heavy,
        color: pal.accentPrimary,
        align: DashTextAlign.center,
        kern: 1.6
    )

    let whiskerGap = unitPt * 2.45
    let whiskerSpan = dClamp(hero.width * (0.10 + 0.12 * motion.speedFrac), mWx(m, 18.0), hero.width * 0.28)
    if whiskerGap + whiskerSpan < hero.width * 0.48 {
        let wCol = withAlpha(pal.accentPrimary, 0.48 + 0.32 * motion.speedFrac)
        canvas.drawLine(
            x1: speedCx - whiskerGap - whiskerSpan,
            y1: unitY,
            x2: speedCx - whiskerGap,
            y2: unitY,
            color: wCol,
            width: mLine(m, 1.8),
            cap: DashLineCap.round
        )
        canvas.drawLine(
            x1: speedCx + whiskerGap,
            y1: unitY,
            x2: speedCx + whiskerGap + whiskerSpan,
            y2: unitY,
            color: wCol,
            width: mLine(m, 1.8),
            cap: DashLineCap.round
        )
    }

    // 4. Symmetric Flanking "Harmonic Resonance Wings" (voiceprint reeds reactive to speed + live phase)
    let digitHalfSpan = speedPt * (isThreeDigit ? 0.96 : (strLen(speedText) == 1 ? 0.42 : 0.68)) + mWx(m, 16.0)
    let wingAvail = hero.width * 0.5 - digitHalfSpan - mWx(m, 4.0)
    let reedStep = dMax(6.2, mWx(m, 10.5))
    if wingAvail >= reedStep * 2.6 {
        let reedCount = iClamp(floorInt(wingAvail / reedStep), 3, 13)
        let maxHalfH = hero.height * 0.285
        let minHalfH = mHy(m, 5.0)
        let reedW = mLine(m, 3.0)

        for rIdx in 0..<reedCount {
            let u = reedCount > 1 ? (toDouble(rIdx) / toDouble(reedCount - 1)) : 0.0
            let dx = digitHalfSpan + toDouble(rIdx) * reedStep
            let lx = speedCx - dx
            let rx = speedCx + dx

            let thresh = 0.035 + u * 0.885
            let activeMix = dClamp((motion.speedFrac - thresh) / 0.085, 0.0, 1.0)
            let idleWave = 0.20 + 0.12 * dSin(motion.idleRad * 2.2 - toDouble(rIdx) * 0.62)
            let liveWave = 0.72 + 0.28 * dSin(motion.fastRad - toDouble(rIdx) * 0.66 + motion.idleRad)
            let archEnvelope = dSin((1.0 - u * 0.68) * DASH_PI * 0.5)

            let blendedLevel = idleWave * (1.0 - activeMix) + activeMix * liveWave
            let halfH = minHalfH + maxHalfH * archEnvelope * blendedLevel
            let reedCol = auroraSpectrumColor(u: u, motion: motion, pal: pal)
            let alpha = 0.24 + 0.68 * activeMix

            canvas.drawLine(
                x1: lx,
                y1: speedCy - halfH,
                x2: lx,
                y2: speedCy + halfH,
                color: withAlpha(reedCol, alpha),
                width: reedW,
                cap: DashLineCap.round
            )
            canvas.drawLine(
                x1: rx,
                y1: speedCy - halfH,
                x2: rx,
                y2: speedCy + halfH,
                color: withAlpha(reedCol, alpha),
                width: reedW,
                cap: DashLineCap.round
            )

            // Floating harmonic overtone beads off the tips of energized reeds
            if activeMix > 0.35 {
                let beadGap = mHy(m, 5.5) + mHy(m, 2.5) * dSin(motion.pulseRad + toDouble(rIdx) * 0.8)
                let beadR = mPx(m, 1.8)
                let beadCol = withAlpha(lightenColor(reedCol, 0.45), 0.68 * activeMix)
                canvas.fillCircle(cx: lx, cy: speedCy - halfH - beadGap, radius: beadR, color: beadCol)
                canvas.fillCircle(cx: rx, cy: speedCy - halfH - beadGap, radius: beadR, color: beadCol)
            }
        }
    }
}

private func drawStandingWavePacket(
    canvas: DashCanvas,
    xStart: Double,
    xEnd: Double,
    centerY: Double,
    maxAmp: Double,
    fillFrac: Double,
    phaseRad: Double,
    cNear: DashColor,
    cFar: DashColor,
    m: DashScaleMetrics
) {
    let span = xEnd - xStart
    if dAbs(span) < 3.0 || fillFrac <= 0.006 {
        return
    }
    let samples = 14
    let amp = maxAmp * (0.28 + 0.72 * dClamp(fillFrac, 0.0, 1.0))

    var xs: [Double] = []
    var envYs: [Double] = []
    for idx in 0...samples {
        let u = toDouble(idx) / toDouble(samples)
        let px = xStart + span * u
        let bell = dSin(u * DASH_PI)
        let breathe = 0.90 + 0.10 * dSin(phaseRad + u * DASH_PI * 2.0)
        xs.append(px)
        envYs.append(amp * bell * breathe)
    }

    let upperPath = DashPath()
    let lowerPath = DashPath()
    let packetPath = DashPath()

    upperPath.moveTo(xs[0], centerY - envYs[0])
    lowerPath.moveTo(xs[0], centerY + envYs[0])
    packetPath.moveTo(xs[0], centerY - envYs[0])

    for idx in 0..<samples {
        let mx = (xs[idx] + xs[idx + 1]) * 0.5
        let upMy = centerY - (envYs[idx] + envYs[idx + 1]) * 0.5
        let loMy = centerY + (envYs[idx] + envYs[idx + 1]) * 0.5
        if idx == samples - 1 {
            upperPath.quadTo(xs[idx], centerY - envYs[idx], xs[idx + 1], centerY - envYs[idx + 1])
            lowerPath.quadTo(xs[idx], centerY + envYs[idx], xs[idx + 1], centerY + envYs[idx + 1])
            packetPath.quadTo(xs[idx], centerY - envYs[idx], xs[idx + 1], centerY - envYs[idx + 1])
        } else {
            upperPath.quadTo(xs[idx], centerY - envYs[idx], mx, upMy)
            lowerPath.quadTo(xs[idx], centerY + envYs[idx], mx, loMy)
            packetPath.quadTo(xs[idx], centerY - envYs[idx], mx, upMy)
        }
    }

    var rev = samples
    while rev >= 0 {
        packetPath.lineTo(xs[rev], centerY + envYs[rev])
        rev -= 1
    }
    packetPath.close()

    let leftX = dMin(xStart, xEnd)
    let rightX = dMax(xStart, xEnd)
    canvas.save()
    canvas.clipPath(path: packetPath, evenOdd: false)
    canvas.fillLinearGradient(
        rect: DashRect(x: leftX, y: centerY - amp - 2.0, width: dMax(4.0, rightX - leftX), height: amp * 2.0 + 4.0),
        x1: xStart,
        y1: centerY,
        x2: xEnd,
        y2: centerY,
        colors: [withAlpha(cNear, 0.16), withAlpha(mixColor(cNear, cFar, 0.55), 0.34), withAlpha(cFar, 0.46)],
        locations: [0.0, 0.62, 1.0]
    )
    canvas.restore()

    // Internal vibrating harmonic strings inside the wave spindle
    for hMode in 0..<2 {
        let freq = hMode == 0 ? 2.0 : 3.0
        let hSign = hMode == 0 ? 1.0 : -0.72
        let hPath = DashPath()
        for idx in 0...samples {
            let u = toDouble(idx) / toDouble(samples)
            let osc = dSin(u * DASH_PI * freq - phaseRad * (1.2 + 0.5 * toDouble(hMode)))
            let py = centerY + envYs[idx] * 0.72 * osc * hSign
            if idx == 0 {
                hPath.moveTo(xs[idx], py)
            } else {
                hPath.lineTo(xs[idx], py)
            }
        }
        canvas.strokePath(
            path: hPath,
            color: withAlpha(lightenColor(cFar, 0.35), hMode == 0 ? 0.52 : 0.34),
            lineWidth: mLine(m, 1.5),
            cap: DashLineCap.round,
            join: DashLineJoin.round,
            dash: nil
        )
    }

    let rimCol = withAlpha(lightenColor(cFar, 0.25), 0.88)
    let rimW = mLine(m, 2.0)
    canvas.strokePath(path: upperPath, color: rimCol, lineWidth: rimW, cap: DashLineCap.round, join: DashLineJoin.round, dash: nil)
    canvas.strokePath(path: lowerPath, color: rimCol, lineWidth: rimW, cap: DashLineCap.round, join: DashLineJoin.round, dash: nil)

    canvas.drawRadialGlow(
        cx: xEnd,
        cy: centerY,
        radius: mPx(m, 14.0),
        innerColor: withAlpha(cFar, 0.52),
        outerColor: withAlpha(cFar, 0.0)
    )
    canvas.fillCircle(cx: xEnd, cy: centerY, radius: mPx(m, 3.4), color: rgba(250.0, 253.0, 255.0, 0.96))
}

private func drawAuroraSharedLoadString(
    canvas: DashCanvas,
    ctx: DashThemeContext,
    stage: ResponsiveStage,
    pal: DashThemePalette,
    motion: AuroraChordMotion
) {
    let midR = stage.midLoadSlot.rect
    let m = ctx.metrics
    let pm = dClamp(ctx.fx.powerMix, 0.0, 1.0)
    let gm = dClamp(1.0 - ctx.fx.powerMix, 0.0, 1.0)

    let readoutW = dClamp(midR.width * 0.275, mWx(m, 144.0), mWx(m, 226.0))
    let stringX0 = midR.minX
    let stringX1 = dMax(stringX0 + mWx(m, 90.0), midR.maxX - readoutW - mWx(m, 18.0))
    let stringW = stringX1 - stringX0
    let stringY = midR.minY + midR.height * 0.46
    let originX = stringX0 + stringW * 0.30
    let leftSpan = originX - stringX0
    let rightSpan = stringX1 - originX
    let maxAmp = dMax(mHy(m, 10.0), midR.height * 0.36)

    // 1. Taut baseline reference string + subtle idle carrier hum + harmonic scale nodes
    canvas.drawLine(
        x1: stringX0,
        y1: stringY,
        x2: stringX1,
        y2: stringY,
        color: rgba(154.0, 188.0, 222.0, 0.24),
        width: mLine(m, 1.5),
        cap: DashLineCap.round
    )

    let idleHumFade = dClamp(1.0 - (motion.outFrac + motion.regFrac) * 5.0, 0.0, 1.0)
    if idleHumFade > 0.04 {
        let humPath = DashPath()
        let humSegs = 20
        let humAmp = mHy(m, 3.4) * idleHumFade
        for hIdx in 0...humSegs {
            let u = toDouble(hIdx) / toDouble(humSegs)
            let hx = stringX0 + stringW * u
            let taper = dSin(u * DASH_PI)
            let hy = stringY + humAmp * taper * dSin(u * DASH_PI * 3.0 - motion.idleRad * 2.6)
            if hIdx == 0 {
                humPath.moveTo(hx, hy)
            } else {
                humPath.lineTo(hx, hy)
            }
        }
        canvas.strokePath(
            path: humPath,
            color: withAlpha(pal.accentPrimary, 0.34 * idleHumFade),
            lineWidth: mLine(m, 1.5),
            cap: DashLineCap.round,
            join: DashLineJoin.round,
            dash: nil
        )
    }

    for nIdx in 1...3 {
        let nx = originX + rightSpan * (toDouble(nIdx) / 4.0)
        canvas.drawLine(
            x1: nx,
            y1: stringY - mHy(m, 3.2),
            x2: nx,
            y2: stringY + mHy(m, 3.2),
            color: rgba(154.0, 188.0, 222.0, 0.24),
            width: mLine(m, 1.4),
            cap: DashLineCap.round
        )
    }

    // 2. Drive Output / +G Standing-Wave Envelope (originX -> right)
    if motion.outFrac > 0.006 {
        let actX = originX + rightSpan * motion.outFrac
        let outFarCol = mixColor(
            mixColor(pal.accentPrimary, pal.accentSecondary, dClamp(motion.outFrac * 1.1, 0.0, 1.0)),
            pal.accentDanger,
            dClamp((motion.outFrac - 0.68) / 0.32, 0.0, 1.0)
        )
        drawStandingWavePacket(
            canvas: canvas,
            xStart: originX,
            xEnd: actX,
            centerY: stringY,
            maxAmp: maxAmp,
            fillFrac: motion.outFrac,
            phaseRad: motion.fastRad,
            cNear: rgba(32.0, 242.0, 198.0),
            cFar: outFarCol,
            m: m
        )
    }

    // 3. Regen / -G Braking Standing-Wave Envelope (originX -> left)
    if motion.regFrac > 0.006 {
        let regX = originX - leftSpan * motion.regFrac
        let regCol = pm >= 0.5 ? pal.accentRegen : pal.accentWarn
        drawStandingWavePacket(
            canvas: canvas,
            xStart: originX,
            xEnd: regX,
            centerY: stringY,
            maxAmp: maxAmp * 0.92,
            fillFrac: motion.regFrac,
            phaseRad: -motion.fastRad,
            cNear: regCol,
            cFar: lightenColor(regCol, 0.25),
            m: m
        )
    }

    // 4. Zero-node anchor & Peak-Hold harmonic tuning diamond
    let zeroPulse = 0.72 + 0.28 * dSin(motion.idleRad * 2.0)
    drawHarmonicDiamond(
        canvas: canvas,
        cx: originX,
        cy: stringY,
        rx: mPx(m, 3.8),
        ry: mPx(m, 6.2),
        color: withAlpha(pal.textPrimary, 0.75 * zeroPulse)
    )

    if motion.holdFrac > 0.03 {
        let holdX = originX + rightSpan * motion.holdFrac
        drawHarmonicDiamond(
            canvas: canvas,
            cx: holdX,
            cy: stringY,
            rx: mPx(m, 3.4),
            ry: mPx(m, 7.6),
            color: withAlpha(pal.accentWarn, 0.88)
        )
    }

    // Subordinate scale hints below the taut string
    let scaleY = midR.maxY - mHy(m, 6.0)
    let scalePt = dMin(mSp(m, 11.2), midR.height * 0.16)
    let leftHint = pm >= 0.5 ? "回收" : "制动"
    let rightHint = pm >= 0.5 ? "\(roundInt(ctx.fx.scaleKW * 1000.0))W" : "+0.6G"
    canvas.drawText(text: leftHint, x: stringX0, y: scaleY, size: scalePt, weight: DashFontWeight.semibold, color: pal.textMuted, align: DashTextAlign.left)
    canvas.drawText(text: "0", x: originX, y: scaleY, size: scalePt, weight: DashFontWeight.bold, color: pal.textMuted, align: DashTextAlign.center, monoDigits: true)
    canvas.drawText(text: rightHint, x: stringX1, y: scaleY, size: scalePt, weight: DashFontWeight.semibold, color: pal.textMuted, align: DashTextAlign.right, monoDigits: true)

    // 5. Shared Focal Readout Bay: Integer Watts (W) <-> Longitudinal G-Force (±G) seamless crossfade
    let valY = midR.minY + midR.height * 0.40
    let subY = midR.maxY - mHy(m, 6.0)
    let subPt = dMin(mSp(m, 12.2), midR.height * 0.17)

    if pm > 0.02 {
        let liveW = ctx.s.vehiclePowerWatts ?? ctx.fx.lastValidPowerWatts
        let rw = roundInt(liveW)
        let wStr = "\(rw)"
        let isWide = strLen(wStr) >= 4
        let numPt = dMin(mSp(m, isWide ? 38.0 : 44.0), midR.height * 0.50)
        let unitPt = dMin(mSp(m, 17.5), midR.height * 0.24)
        let numRightX = midR.maxX - unitPt * 1.24

        let redHot = liveW < -40.0 ? 0.0 : dClamp((motion.outFrac - 0.70) / 0.30, 0.0, 1.0)
        let wCol = liveW < -40.0
            ? lightenColor(pal.accentRegen, 0.18)
            : mixColor(mixColor(pal.textPrimary, pal.accentWarn, dClamp((motion.outFrac - 0.45) / 0.30, 0.0, 1.0)), pal.accentDanger, redHot)
        let wGlow = liveW < -40.0 ? pal.accentRegen : mixColor(pal.accentPrimary, pal.accentDanger, redHot)

        canvas.drawText(
            text: wStr,
            x: numRightX,
            y: valY,
            size: numPt,
            weight: DashFontWeight.heavy,
            color: withAlpha(wCol, pm),
            align: DashTextAlign.right,
            monoDigits: true,
            glowColor: withAlpha(wGlow, 0.34 * pm),
            kern: -0.8
        )
        canvas.drawText(
            text: "W",
            x: midR.maxX,
            y: valY + numPt * 0.15,
            size: unitPt,
            weight: DashFontWeight.bold,
            color: withAlpha(pal.textSecondary, pm),
            align: DashTextAlign.right
        )

        let peakW = roundInt(dMax(ctx.s.peakPowerWatts, dMax(0.0, liveW)))
        let subText = liveW < -40.0 ? "动能回收" : (peakW >= 50 ? "峰值 \(peakW)W" : "实时功率")
        canvas.drawText(
            text: subText,
            x: midR.maxX,
            y: subY,
            size: subPt,
            weight: DashFontWeight.bold,
            color: withAlpha(pal.textMuted, pm),
            align: DashTextAlign.right,
            monoDigits: true
        )
    }

    if gm > 0.02 {
        let gVal = ctx.s.longitudinalG
        let gStr = dAbs(gVal) < 0.03 ? "0.00" : fmtSigned2(gVal)
        let numPt = dMin(mSp(m, 38.0), midR.height * 0.48)
        let unitPt = dMin(mSp(m, 17.5), midR.height * 0.24)
        let numRightX = midR.maxX - unitPt * 1.18

        let gCol = gVal < -0.04
            ? lightenColor(pal.accentWarn, 0.18)
            : mixColor(pal.textPrimary, pal.accentPrimary, dClamp(motion.outFrac, 0.0, 1.0))

        canvas.drawText(
            text: gStr,
            x: numRightX,
            y: valY,
            size: numPt,
            weight: DashFontWeight.heavy,
            color: withAlpha(gCol, gm),
            align: DashTextAlign.right,
            monoDigits: true,
            glowColor: withAlpha(pal.accentPrimary, 0.30 * gm),
            kern: -0.6
        )
        canvas.drawText(
            text: "G",
            x: midR.maxX,
            y: valY + numPt * 0.15,
            size: unitPt,
            weight: DashFontWeight.bold,
            color: withAlpha(pal.textSecondary, gm),
            align: DashTextAlign.right
        )

        let gSub = gVal < -0.04
            ? "制动峰值 \(fmt2(ctx.fx.gPeak))G"
            : (ctx.fx.gPeak >= 0.05 ? "加速峰值 \(fmt2(ctx.fx.gPeak))G" : "纵向加速度")
        canvas.drawText(
            text: gSub,
            x: midR.maxX,
            y: subY,
            size: subPt,
            weight: DashFontWeight.bold,
            color: withAlpha(pal.textMuted, gm),
            align: DashTextAlign.right,
            monoDigits: true
        )
    }
}

private func auroraTireAlertLevel(pressure: Double?, tempC: Double?) -> Int {
    let p = pressure ?? 2.4
    let t = tempC ?? 25.0
    if (pressure != nil && (p < 1.55 || p > 3.35)) || (tempC != nil && t >= 62.0) {
        return 2
    }
    if (pressure != nil && (p < 1.85 || p > 3.10)) || (tempC != nil && t >= 52.0) {
        return 1
    }
    return 0
}

private func drawAuroraWheelTire(
    canvas: DashCanvas,
    x0: Double,
    cy: Double,
    wheelTag: String,
    pressure: Double?,
    tempC: Double?,
    m: DashScaleMetrics,
    pal: DashThemePalette,
    alpha: Double
) {
    let alert = auroraTireAlertLevel(pressure: pressure, tempC: tempC)
    let markCol: DashColor
    let valCol: DashColor
    if alert == 2 {
        markCol = pal.accentDanger
        valCol = pal.accentDanger
    } else if alert == 1 {
        markCol = pal.accentWarn
        valCol = pal.accentWarn
    } else {
        markCol = pal.accentPrimary
        valCol = pal.textPrimary
    }

    let pStr = pressure != nil ? fmt1(pressure ?? 0.0) : "--"
    let tStr = tempC != nil ? "\(roundInt(tempC ?? 0.0))°C" : "--°C"

    // Spec v3.3: Frameless, zero `bar` unit, enlarged subordinate value (~17.5pt on 5", strictly inside 16.0..19.0pt)
    let valPt = m.isCompactScreen ? dClamp(mSp(m, 17.5), 10.5, 15.0) : dClamp(mSp(m, 17.5), 16.5, 18.5)
    let tagPt = m.isCompactScreen ? mSp(m, 13.0) : dClamp(mSp(m, 13.5), 12.5, 14.5)
    let diaRx = mPx(m, 3.2)
    let diaRy = mPx(m, 4.6)

    drawHarmonicDiamond(
        canvas: canvas,
        cx: x0 + diaRx,
        cy: cy,
        rx: diaRx,
        ry: diaRy,
        color: withAlpha(markCol, (alert > 0 ? 1.0 : 0.88) * alpha)
    )

    let tagX = x0 + diaRx * 2.0 + mWx(m, 4.5)
    canvas.drawText(
        text: wheelTag,
        x: tagX,
        y: cy,
        size: tagPt,
        weight: DashFontWeight.heavy,
        color: withAlpha(alert > 0 ? markCol : pal.textMuted, alpha),
        align: DashTextAlign.left,
        monoDigits: true
    )

    let valX = tagX + tagPt * 0.98
    canvas.drawText(
        text: pStr,
        x: valX,
        y: cy,
        size: valPt,
        weight: DashFontWeight.heavy,
        color: withAlpha(valCol, alpha),
        align: DashTextAlign.left,
        monoDigits: true
    )

    let tempX = valX + valPt * 1.98
    let tempHot = alert > 0 && (tempC ?? 25.0) >= 52.0
    canvas.drawText(
        text: tStr,
        x: tempX,
        y: cy + mHy(m, 0.5),
        size: tagPt,
        weight: DashFontWeight.bold,
        color: withAlpha(tempHot ? markCol : pal.textSecondary, 0.92 * alpha),
        align: DashTextAlign.left,
        monoDigits: true
    )
}

private func drawAuroraMetricPair(
    canvas: DashCanvas,
    x: Double,
    y: Double,
    label: String,
    value: String,
    unit: String,
    valPt: Double,
    subPt: Double,
    valColor: DashColor,
    pal: DashThemePalette,
    m: DashScaleMetrics,
    rightAligned: Bool
) {
    if rightAligned {
        let unitCharFactor = strLen(unit) <= 2 ? 0.76 : 0.62
        let unitW = strLen(unit) > 0 ? (subPt * toDouble(strLen(unit)) * unitCharFactor + mWx(m, 5.0)) : 0.0
        if strLen(unit) > 0 {
            canvas.drawText(
                text: unit,
                x: x,
                y: y + valPt * 0.12,
                size: subPt,
                weight: DashFontWeight.semibold,
                color: pal.textMuted,
                align: DashTextAlign.right
            )
        }
        let valRightX = x - unitW
        canvas.drawText(
            text: value,
            x: valRightX,
            y: y,
            size: valPt,
            weight: DashFontWeight.heavy,
            color: valColor,
            align: DashTextAlign.right,
            monoDigits: true
        )
        let approxValW = valPt * toDouble(iMax(2, strLen(value))) * 0.60 + mWx(m, 5.5)
        canvas.drawText(
            text: label,
            x: valRightX - approxValW,
            y: y + valPt * 0.10,
            size: subPt,
            weight: DashFontWeight.bold,
            color: pal.textMuted,
            align: DashTextAlign.right
        )
    } else {
        canvas.drawText(
            text: label,
            x: x,
            y: y + valPt * 0.10,
            size: subPt,
            weight: DashFontWeight.bold,
            color: pal.textMuted,
            align: DashTextAlign.left
        )
        let valX = x + subPt * toDouble(strLen(label)) * 1.05 + mWx(m, 5.5)
        canvas.drawText(
            text: value,
            x: valX,
            y: y,
            size: valPt,
            weight: DashFontWeight.heavy,
            color: valColor,
            align: DashTextAlign.left,
            monoDigits: true
        )
        if strLen(unit) > 0 {
            let unitX = valX + valPt * toDouble(strLen(value)) * 0.62 + mWx(m, 3.5)
            canvas.drawText(
                text: unit,
                x: unitX,
                y: y + valPt * 0.12,
                size: subPt,
                weight: DashFontWeight.semibold,
                color: pal.textMuted,
                align: DashTextAlign.left
            )
        }
    }
}

private func drawAuroraLowerDeck(
    canvas: DashCanvas,
    ctx: DashThemeContext,
    stage: ResponsiveStage,
    pal: DashThemePalette,
    motion: AuroraChordMotion
) {
    let leftR = stage.lowerLeftSlot.rect
    let rightR = stage.lowerRightSlot.rect
    let m = ctx.metrics
    let s = ctx.s

    // Subtle single-edge open-cockpit hairline whispers (zero boxes)
    let whisperW = leftR.width * 0.42
    canvas.drawLine(
        x1: leftR.minX,
        y1: leftR.minY,
        x2: leftR.minX + whisperW,
        y2: leftR.minY,
        color: withAlpha(pal.accentPrimary, 0.30),
        width: mLine(m, 1.5),
        cap: DashLineCap.round
    )
    canvas.drawLine(
        x1: rightR.maxX - whisperW,
        y1: rightR.minY,
        x2: rightR.maxX,
        y2: rightR.minY,
        color: withAlpha(pal.accentSecondary, 0.30),
        width: mLine(m, 1.5),
        cap: DashLineCap.round
    )

    let row1Y = leftR.minY + leftR.height * 0.29
    let row2Y = leftR.minY + leftR.height * 0.76
    let valPt = dMin(mSp(m, 20.5), leftR.height * 0.34)
    let subPt = dMin(mSp(m, 12.2), leftR.height * 0.20)

    // Left Wing Row 1: Trip Distance (Gen2-prioritized `displayedTripDistanceKm`) + Range / Max Speed
    let tripKm = fmt1(dMax(0.0, s.displayedTripDistanceKm))
    drawAuroraMetricPair(
        canvas: canvas,
        x: leftR.minX,
        y: row1Y,
        label: "里程",
        value: tripKm,
        unit: "km",
        valPt: valPt,
        subPt: subPt,
        valColor: pal.textPrimary,
        pal: pal,
        m: m,
        rightAligned: false
    )

    if let rng = s.vehicleRangeKm {
        drawAuroraMetricPair(
            canvas: canvas,
            x: leftR.maxX,
            y: row1Y,
            label: "续航",
            value: fmt1(dMax(0.0, rng)),
            unit: "km",
            valPt: valPt,
            subPt: subPt,
            valColor: pal.textPrimary,
            pal: pal,
            m: m,
            rightAligned: true
        )
    } else if ctx.signals.hasBLEMode {
        drawAuroraMetricPair(
            canvas: canvas,
            x: leftR.maxX,
            y: row1Y,
            label: "极速",
            value: fmt1(dMax(0.0, s.maxSpeedKmh)),
            unit: "km/h",
            valPt: valPt,
            subPt: subPt,
            valColor: pal.accentWarn,
            pal: pal,
            m: m,
            rightAligned: true
        )
    } else {
        drawAuroraMetricPair(
            canvas: canvas,
            x: leftR.maxX,
            y: row1Y,
            label: "极速",
            value: fmt1(dMax(0.0, s.maxSpeedKmh)),
            unit: "km/h",
            valPt: valPt,
            subPt: subPt,
            valColor: pal.accentWarn,
            pal: pal,
            m: m,
            rightAligned: true
        )
    }

    // Left Wing Row 2: Priority Frameless TPMS (0px collapse when absent -> Average & Max Speed)
    let tpAlpha = dClamp(ctx.fx.tireMix, 0.0, 1.0)
    if tpAlpha > 0.02 {
        let tp = ctx.effectiveTires
        let halfW = leftR.width * 0.5
        drawAuroraWheelTire(
            canvas: canvas,
            x0: leftR.minX,
            cy: row2Y,
            wheelTag: "F",
            pressure: tp.frontPressureBar,
            tempC: tp.frontTemperatureC,
            m: m,
            pal: pal,
            alpha: tpAlpha
        )
        drawAuroraWheelTire(
            canvas: canvas,
            x0: leftR.minX + halfW + mWx(m, 4.0),
            cy: row2Y,
            wheelTag: "R",
            pressure: tp.rearPressureBar,
            tempC: tp.rearTemperatureC,
            m: m,
            pal: pal,
            alpha: tpAlpha
        )
    } else {
        drawAuroraMetricPair(
            canvas: canvas,
            x: leftR.minX,
            y: row2Y,
            label: "均速",
            value: fmt1(dMax(0.0, s.avgSpeedKmh)),
            unit: "km/h",
            valPt: valPt * 0.92,
            subPt: subPt,
            valColor: pal.accentSecondary,
            pal: pal,
            m: m,
            rightAligned: false
        )
        if s.vehicleRangeKm != nil {
            drawAuroraMetricPair(
                canvas: canvas,
                x: leftR.maxX,
                y: row2Y,
                label: "极速",
                value: fmt1(dMax(0.0, s.maxSpeedKmh)),
                unit: "km/h",
                valPt: valPt * 0.92,
                subPt: subPt,
                valColor: pal.accentWarn,
                pal: pal,
                m: m,
                rightAligned: true
            )
        }
    }

    // Right Wing: Vehicle Energy + Mandatory Live Voltage + Harmonic String Gauge (or GPS Velocity Wave when no BLE/battery)
    let bat = ctx.battery
    if bat.hasData || ctx.signals.hasBLEMode {
        let batCol: DashColor
        if let pct = bat.percent {
            batCol = pct <= 15 ? pal.accentDanger : (pct <= 28 ? pal.accentWarn : pal.accentRegen)
        } else if bat.voltageText != nil {
            batCol = pal.accentPrimary
        } else {
            batCol = pal.textMuted
        }

        let primaryBatVal: String
        let primaryBatTag: String
        if bat.percent != nil {
            primaryBatTag = bat.tag
            primaryBatVal = bat.percentText
        } else {
            if let vtOnly = bat.voltageText {
                primaryBatTag = "电压"
                primaryBatVal = vtOnly
            } else {
                primaryBatTag = "电量"
                primaryBatVal = "--"
            }
        }

        drawAuroraMetricPair(
            canvas: canvas,
            x: rightR.minX,
            y: row1Y,
            label: primaryBatTag,
            value: primaryBatVal,
            unit: "",
            valPt: valPt,
            subPt: subPt,
            valColor: batCol,
            pal: pal,
            m: m,
            rightAligned: false
        )

        if let vt = bat.voltageText {
            if bat.percent != nil {
                drawAuroraMetricPair(
                    canvas: canvas,
                    x: rightR.maxX,
                    y: row1Y,
                    label: "电压",
                    value: vt,
                    unit: "",
                    valPt: valPt * 0.96,
                    subPt: subPt,
                    valColor: pal.accentPrimary,
                    pal: pal,
                    m: m,
                    rightAligned: true
                )
            } else {
                drawAuroraMetricPair(
                    canvas: canvas,
                    x: rightR.maxX,
                    y: row1Y,
                    label: "均速",
                    value: fmt1(dMax(0.0, s.avgSpeedKmh)),
                    unit: "km/h",
                    valPt: valPt * 0.92,
                    subPt: subPt,
                    valColor: pal.accentSecondary,
                    pal: pal,
                    m: m,
                    rightAligned: true
                )
            }
        } else {
            drawAuroraMetricPair(
                canvas: canvas,
                x: rightR.maxX,
                y: row1Y,
                label: "均速",
                value: fmt1(dMax(0.0, s.avgSpeedKmh)),
                unit: "km/h",
                valPt: valPt * 0.92,
                subPt: subPt,
                valColor: pal.accentSecondary,
                pal: pal,
                m: m,
                rightAligned: true
            )
        }

        // 18-string Harmonic Energy Array (ripples in reverse Emerald during regenerative braking)
        let stringTicks = 18
        let batFill = bat.hasData ? dClamp(ctx.fx.batFrac, 0.0, 1.0) : 0.0
        let gaugeMaxHalf = dMin(mHy(m, 8.5), rightR.height * 0.16)
        let slant = mWx(m, 2.2)
        for tIdx in 0..<stringTicks {
            let u = toDouble(tIdx) / toDouble(stringTicks - 1)
            let tx = rightR.minX + (rightR.width - slant) * u
            let lit = dClamp((batFill - u * 0.96) / 0.06, 0.0, 1.0)
            let regenWave = motion.regenMix > 0.05
                ? (0.72 + 0.28 * dSin(motion.fastRad * 1.4 + toDouble(tIdx) * 0.55))
                : 1.0
            let contour = 0.62 + 0.38 * dSin(u * DASH_PI)
            let halfH = gaugeMaxHalf * contour * (0.45 + 0.55 * lit) * regenWave
            let tickCol = lit > 0.05
                ? mixColor(batCol, pal.accentPrimary, u * 0.42 * (1.0 - motion.regenMix))
                : rgba(130.0, 158.0, 188.0, 0.22)
            let tickAlpha = lit > 0.05 ? (0.35 + 0.62 * lit) : 0.22
            canvas.drawLine(
                x1: tx + slant,
                y1: row2Y - halfH,
                x2: tx,
                y2: row2Y + halfH,
                color: withAlpha(tickCol, tickAlpha),
                width: mLine(m, 2.8),
                cap: DashLineCap.round
            )
        }
    } else {
        // Pure GPS + IMU mode: zero 99% phone battery leak; show heading + smooth velocity harmonic wave
        let deg = iMax(0, roundInt(s.headingDegrees)) % 360
        drawAuroraMetricPair(
            canvas: canvas,
            x: rightR.minX,
            y: row1Y,
            label: "航向",
            value: "\(s.compassLabel) \(fmtDeg3(toDouble(deg)))°",
            unit: "",
            valPt: valPt * 0.92,
            subPt: subPt,
            valColor: pal.textPrimary,
            pal: pal,
            m: m,
            rightAligned: false
        )

        let gpsInfo = sourceIndicator(s: s, darkStyle: true)
        canvas.drawText(
            text: gpsInfo.label,
            x: rightR.maxX,
            y: row1Y,
            size: subPt * 1.05,
            weight: DashFontWeight.bold,
            color: gpsInfo.color,
            align: DashTextAlign.right,
            monoDigits: true
        )

        // Smooth velocity ribbon along row2
        let waveTop = row2Y - dMin(mHy(m, 11.0), rightR.height * 0.18)
        let waveBot = row2Y + dMin(mHy(m, 7.0), rightR.height * 0.14)
        let waveH = dMax(8.0, waveBot - waveTop)
        canvas.drawLine(
            x1: rightR.minX,
            y1: waveBot,
            x2: rightR.maxX,
            y2: waveBot,
            color: rgba(130.0, 158.0, 188.0, 0.22),
            width: mLine(m, 1.5),
            cap: DashLineCap.round
        )
        let hist = s.speedHistory
        let hCount = hist.count
        let maxS = dMax(40.0, s.maxScaleKmh)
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
                color: withAlpha(pal.accentPrimary, 0.86),
                lineWidth: mLine(m, 2.0),
                cap: DashLineCap.round,
                join: DashLineJoin.round,
                dash: nil
            )
            canvas.fillCircle(cx: lastX, cy: lastY, radius: mPx(m, 2.6), color: pal.textPrimary)
        }
    }
}

public func drawAuroraChordTheme(
    canvas: DashCanvas,
    powerFX: PowerFXState,
    reactiveFX: ReactiveThemeState,
    s: TelemetrySnapshot
) {
    let ctx = beginReactiveThemeFrame(
        themeKey: "aurorachord",
        canvas: canvas,
        state: reactiveFX,
        powerFX: powerFX,
        s: s
    )
    let motion = buildAuroraMotion(ctx: ctx)
    let pal = makeAuroraChordPalette(redline: motion.redline)
    let stage = resolveResponsiveStage(ctx: ctx, policy: UpperLayoutPolicy.expandHeroWhenNoNav)

    // Pass 1 (Spec v3.3): Full-screen continuous dynamic field (`0..screen.width x 0..screen.height`),
    // flowing seamlessly across native keep-out zones without artificial black cutouts.
    drawAuroraFullScreenField(canvas: canvas, ctx: ctx, stage: stage, pal: pal, motion: motion)

    // Pass 2 (Spec v3.3): Strictly clip out native firmware overlays before drawing any HUD readouts or navigation.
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

    drawAuroraHeroStage(canvas: canvas, ctx: ctx, stage: stage, pal: pal, motion: motion)
    drawAuroraSharedLoadString(canvas: canvas, ctx: ctx, stage: stage, pal: pal, motion: motion)
    drawAuroraLowerDeck(canvas: canvas, ctx: ctx, stage: stage, pal: pal, motion: motion)

    canvas.restore()
}
