// Copyright (c) 2026 Fancy (zyfzsi) <https://github.com/zyfzsi/NinebotDash>
// SPDX-License-Identifier: GPL-3.0-only
// Licensed under the GNU General Public License v3.0 with additional terms under Section 7 (see NOTICE).
// Fan-Made Tribute Notice: GPL-3.0-only applies solely to the original procedural rendering, vector icon,
// animation, and HUD source code in this file. Mecha concepts/designations ("Freedom Gundam" / "ZGMF-X10A" /
// "ZAFT" / "G.U.N.D.A.M. Complex") belong to SOTSU / SUNRISE / Bandai Namco Filmworks for non-commercial
// fan tribute only (see NOTICE).

import Foundation

// @ninebot-theme
// id: freedom
// swiftCase: freedom
// kotlinCase: FREEDOM
// tier: official
// order: 145
// name: 自由高达 · X10A
// shortTag: ZAFT 全弹爆发
// subtitle: ZAFT 开机自检 · 十翼光羽展开 · 多重锁定暴走与 SEED 氮气
// description: ZGMF-X10A 自由高达战备座舱：复刻 ZAFT G.U.N.D.A.M. Complex 开机自检与 PS 装甲上色扫频，内置十片高机动翼展、V-Fin 天线双目徽记、切档六角光波切入窗、全弹爆发极限警戒带、氘核动能回充涟漪及专属 SEED 爆种氮气超载特效。（非商业同人致敬二创）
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

// MARK: - Official Dynamic Theme: ZGMF-X10A FREEDOM GUNDAM 自由高达战备座舱
// Auto-synced to Android Kotlin via `Tools/sync_themes.py`.
//
// Core Interactive Choreography:
//   1) ZAFT OS G.U.N.D.A.M. Complex Boot Sequence (on live entry / power-on wake):
//      - Sequential acronym lock-in (`G-U-N-D-A-M Complex`) + live VCU/NJC/BMS/MCU/TPMS/GPS checks
//      - Right-side N-Jammer Canceller 3-Core reactor approval hexagons (`CHECKING -> ACTIVE`)
//      - Phase Shift Armor electric color-sweep + `ZGMF-X10A FREEDOM 起動` hero lock-in
//   2) Living Freedom Gundam Cockpit HUD (100% pure DashPath vector art, zero generic icons):
//      - Articulated 10-blade HiMAT wings fanning dynamically with speed, gear, and power output
//      - ZGMF-X10A double V-Fin antenna crest + crimson forehead sensor + glowing twin emerald eyes
//      - Hexagonal PS Armor energy field with outward gear-shift waves & inward Deuterion regen ripples
//      - Bespoke Gundam vector icons (Nuclear Core, Vernier Range, SEED Crystal, ZAFT Comm, Armor TPMS)
//      - Bottom-center PS-SYNC dual-wave + speedHistory oscilloscope
//   3) High-Drama Tactical State Overlays:
//      - Gear Shift Cut-In Modal (`MODE SHIFT // PREV -> NEXT`) + radial hex wave
//      - Full Burst Overdrive (`WARNING // FULL BURST`) with reverse-scrolling chevron ribbons & Multi-Lock reticles
//      - PS Armor Standby Lock (`vehicleMainPowerOn == false`) & Wake Sync progress sweep
//      - Custom Full-Bleed SEED Nitro Effect (`drawFreedomNitroEffect`): edge plasma strobes, SEED shatter ring,
//        10-wing cosmic burst, Multi-Lock reticles, and overload tactical ribbons.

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

    public var wingSpread: Double = 0.42
    public var overdriveMix: Double = 0.0
    public var regenMix: Double = 0.0
    public var eyeGlow: Double = 0.65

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
    let bgDeep: DashColor
    let bgNavy: DashColor
    let panelFill: DashColor
    let panelStroke: DashColor
    let armorWhite: DashColor
    let royalBlue: DashColor
    let plasmaCyan: DashColor
    let vfinGold: DashColor
    let wingRed: DashColor
    let sensorGreen: DashColor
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
        bgDeep: rgba(4.0, 8.0, 18.0),
        bgNavy: rgba(10.0, 22.0, 48.0),
        panelFill: rgba(8.0, 16.0, 34.0, 0.84),
        panelStroke: rgba(54.0, 164.0, 255.0, 0.56),
        armorWhite: rgba(242.0, 248.0, 255.0),
        royalBlue: rgba(34.0, 128.0, 255.0),
        plasmaCyan: rgba(42.0, 226.0, 255.0),
        vfinGold: rgba(255.0, 206.0, 62.0),
        wingRed: rgba(255.0, 56.0, 78.0),
        sensorGreen: rgba(46.0, 245.0, 162.0),
        seedViolet: rgba(168.0, 88.0, 255.0),
        slateMuted: rgba(132.0, 152.0, 184.0),
        textSub: rgba(182.0, 212.0, 244.0)
    )
}

private func fgToDashPalette(_ p: FreedomPalette, accent: DashColor) -> DashThemePalette {
    return DashThemePalette(
        isDark: true,
        bgPrimary: p.bgDeep,
        surfaceFill: p.panelFill,
        surfaceStroke: withAlpha(accent, 0.55),
        trackFill: rgba(255.0, 255.0, 255.0, 0.10),
        textPrimary: p.armorWhite,
        textSecondary: p.textSub,
        textMuted: p.slateMuted,
        accentPrimary: accent,
        accentSecondary: p.plasmaCyan,
        accentWarn: p.vfinGold,
        accentDanger: p.wingRed,
        accentRegen: p.sensorGreen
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
            key: key, code: "00", englishTag: "DOCK ASSIST", chineseTag: "格纳助力",
            primary: rgba(176.0, 212.0, 248.0), secondary: rgba(96.0, 174.0, 255.0),
            wingBaseSpread: 0.18
        )
    } else if key == "R" {
        return FreedomModeDomain(
            key: key, code: "R0", englishTag: "REVERSE", chineseTag: "倒车姿态",
            primary: rgba(255.0, 196.0, 62.0), secondary: rgba(255.0, 128.0, 56.0),
            wingBaseSpread: 0.22
        )
    } else if key == "E" || key == "1" {
        return FreedomModeDomain(
            key: key, code: "01", englishTag: "CRUISE ECO", chineseTag: "巡航节能",
            primary: rgba(46.0, 245.0, 162.0), secondary: rgba(42.0, 224.0, 236.0),
            wingBaseSpread: 0.30
        )
    } else if key == "D" || key == "2" {
        return FreedomModeDomain(
            key: key, code: "02", englishTag: "FREEDOM", chineseTag: "自由巡航",
            primary: rgba(44.0, 152.0, 255.0), secondary: rgba(42.0, 228.0, 255.0),
            wingBaseSpread: 0.48
        )
    } else if key == "S" || key == "3" {
        return FreedomModeDomain(
            key: key, code: "03", englishTag: "HiMAT", chineseTag: "高机动",
            primary: rgba(255.0, 74.0, 88.0), secondary: rgba(255.0, 204.0, 58.0),
            wingBaseSpread: 0.78
        )
    } else if key == "4" || key == "X1" {
        return FreedomModeDomain(
            key: key, code: "04", englishTag: "MULTI LOCK", chineseTag: "多重锁定",
            primary: rgba(168.0, 92.0, 255.0), secondary: rgba(48.0, 226.0, 255.0),
            wingBaseSpread: 0.88
        )
    } else if key == "X2" {
        return FreedomModeDomain(
            key: key, code: "05", englishTag: "FULL BURST", chineseTag: "全弹发射",
            primary: rgba(255.0, 206.0, 58.0), secondary: rgba(255.0, 58.0, 82.0),
            wingBaseSpread: 1.00
        )
    } else {
        return FreedomModeDomain(
            key: key, code: "03", englishTag: "HiMAT", chineseTag: "高机动",
            primary: rgba(255.0, 118.0, 56.0), secondary: rgba(255.0, 206.0, 62.0),
            wingBaseSpread: 0.72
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
    let gray = rgba(lum * 0.92 + 12.0, lum * 0.96 + 14.0, lum * 1.04 + 18.0, c.a)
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

    // Exact duplicate timestamp (dt == 0 on same screen): keep ongoing boot / shift / overdrive state intact!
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
        mode.wingBaseSpread * 0.58 + rfx.speedFrac * 0.34 + rfx.loadOutFrac * 0.28 + (isOverdriveNow ? 0.18 : 0.0) - (isStandby ? 0.30 : 0.0),
        0.10,
        1.0
    )
    let targetOverdrive = isOverdriveNow ? 1.0 : 0.0
    let targetRegen = isRegenNow ? dClamp(dMax(rfx.loadRegenFrac * 1.35, 0.35), 0.0, 1.0) : 0.0
    let targetStandby = isStandby ? 1.0 : 0.0
    let targetEye = isStandby ? 0.18 : dClamp(0.58 + rfx.speedFrac * 0.28 + rfx.loadOutFrac * 0.24, 0.45, 1.0)

    if isFirstOrJump {
        // Static single-frame snapshot / gallery thumbnail / first frame before live clock:
        // render the crisp live cockpit HUD immediately (never a blank black boot frame).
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

    // Detect ZAFT G.U.N.D.A.M. Complex boot triggers:
    //   1) First live continuous frame after selecting theme (if simulated or low-speed safe < 8 km/h)
    //   2) Vehicle main power transitioning OFF -> ON
    let powerWokeUp = (!fx.lastMainPowerOn && mainPowerOn)
    if !fx.hasBootedOnce {
        fx.hasBootedOnce = true
        if s.isSimulated || s.speedKmh < 8.0 {
            fx.bootActive = true
            fx.bootElapsedSec = 0.0
        } else {
            // Mid-ride live theme switch: never obscure speed, run non-blocking PS Armor sweep instead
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
        if fx.bootElapsedSec >= 2.48 {
            fx.bootActive = false
            fx.bootElapsedSec = 99.0
            fx.syncBannerElapsed = 0.0
        }
    }

    if fx.psSweepElapsed < 2.0 {
        fx.psSweepElapsed += dt
    }

    // Wake sync banner when launching from prolonged standstill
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
    fx.wingSpread = reactiveExpEase(fx.wingSpread, targetWing, dt, targetWing >= fx.wingSpread ? 0.14 : 0.24)
    fx.overdriveMix = reactiveExpEase(fx.overdriveMix, targetOverdrive, dt, isOverdriveNow ? 0.12 : 0.22)
    fx.regenMix = reactiveExpEase(fx.regenMix, targetRegen, dt, isRegenNow ? 0.10 : 0.18)
    fx.eyeGlow = reactiveExpEase(fx.eyeGlow, targetEye, dt, 0.14)

    fx.animTime += dt
    fx.scanPhase = dRem(fx.scanPhase + dt * (0.28 + rfx.speedFrac * 0.42), 1.0)
    fx.scrollPhase = dRem(fx.scrollPhase + dt * (0.34 + fx.overdriveMix * 0.56), 1.0)
    fx.regenWavePhase = dRem(fx.regenWavePhase + dt * (0.72 + fx.regenMix * 0.85), 1.0)
    fx.lockPhase = dRem(fx.lockPhase + dt * (0.48 + fx.overdriveMix * 0.65), 1.0)
    fx.wingBreath = dRem(fx.wingBreath + dt * (0.26 + rfx.speedFrac * 0.35), 1.0)
}

// MARK: - Precision Gundam Vector Geometry Helpers

private func fgChamferRectPath(rect: DashRect, cut: Double) -> DashPath {
    let c = dMin(cut, dMin(rect.width * 0.42, rect.height * 0.42))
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

private func fgHexPath(cx: Double, cy: Double, radius: Double, pointyTop: Bool) -> DashPath {
    let p = DashPath()
    let baseAngle = pointyTop ? (-DASH_PI * 0.5) : 0.0
    for i in 0..<6 {
        let a = baseAngle + toDouble(i) * (DASH_PI / 3.0)
        let px = cx + dCos(a) * radius
        let py = cy + dSin(a) * radius
        if i == 0 {
            p.moveTo(px, py)
        } else {
            p.lineTo(px, py)
        }
    }
    p.close()
    return p
}

private func fgSlantedCellPath(x: Double, y: Double, w: Double, h: Double, slant: Double) -> DashPath {
    let p = DashPath()
    p.moveTo(x + slant, y)
    p.lineTo(x + w + slant, y)
    p.lineTo(x + w, y + h)
    p.lineTo(x, y + h)
    p.close()
    return p
}

private func fgTrapezoidPath(rect: DashRect, topInset: Double) -> DashPath {
    let ins = dMin(topInset, rect.width * 0.35)
    let p = DashPath()
    p.moveTo(rect.minX + ins, rect.minY)
    p.lineTo(rect.maxX - ins, rect.minY)
    p.lineTo(rect.maxX, rect.maxY)
    p.lineTo(rect.minX, rect.maxY)
    p.close()
    return p
}

// MARK: - Background Hexagonal PS-Armor Energy Field (Gear Wave + Regen Ripple + Overdrive)

private func fgDrawHexField(
    canvas: DashCanvas,
    sp: DashScreenProfile,
    m: DashScaleMetrics,
    pal: FreedomPalette,
    accent: DashColor,
    originX: Double,
    originY: Double,
    gearShiftElapsed: Double,
    regenMix: Double,
    regenPhase: Double,
    overdriveMix: Double,
    psFactor: Double,
    animTime: Double,
    alphaScale: Double
) {
    let hexR = mPx(m, 23.0)
    let stepX = hexR * 1.73205
    let stepY = hexR * 1.5
    let cols = iMin(28, ceilInt(sp.width / dMax(10.0, stepX)) + 2)
    let rows = iMin(18, ceilInt(sp.height / dMax(10.0, stepY)) + 2)
    let maxDist = dMax(sp.width, sp.height) * 0.92

    let gearWaveActive = gearShiftElapsed >= 0.0 && gearShiftElapsed < 1.15
    let gearWaveFrac = gearWaveActive ? fgEaseOutCubic(gearShiftElapsed / 1.05) : 0.0
    let gearWaveR = gearWaveFrac * maxDist
    let gearWaveFade = gearWaveActive ? (1.0 - smoothstep((gearShiftElapsed - 0.55) / 0.60)) : 0.0
    let gearWaveBand = maxDist * 0.16

    let regenWaveR1 = (1.0 - regenPhase) * maxDist
    let regenWaveR2 = (1.0 - dRem(regenPhase + 0.5, 1.0)) * maxDist
    let regenBand = maxDist * 0.13

    let baseLineCol = fgDesaturatePS(mixColor(pal.royalBlue, pal.wingRed, overdriveMix * 0.78), psFactor)
    let waveAccent = fgDesaturatePS(accent, psFactor)
    let regenCol = pal.sensorGreen
    let strokeW = mLine(m, 1.0)

    for row in 0..<rows {
        let cy = toDouble(row) * stepY
        let rowShift = (row % 2 == 1) ? (stepX * 0.5) : 0.0
        for col in 0..<cols {
            let cx = toDouble(col) * stepX + rowShift
            let dx = cx - originX
            let dy = cy - originY
            let dist = (dx * dx + dy * dy) > 0.01 ? fgApproxHypot(dx, dy) : 0.0

            let cellHash = hashUnit(row * 37 + col, 1010)
            let pulse = 0.5 + 0.5 * dSin(animTime * (1.2 + cellHash * 1.8) + cellHash * 6.283)

            var fillA = 0.0
            var fillCol = baseLineCol
            var edgeA = (0.075 + 0.055 * overdriveMix) * alphaScale

            // Subtle sparse ambient lit armor cells
            if cellHash > 0.87 {
                fillA = (0.045 + 0.055 * pulse) * alphaScale
                fillCol = mixColor(pal.royalBlue, pal.plasmaCyan, cellHash)
                edgeA = dMax(edgeA, (0.14 + 0.10 * pulse) * alphaScale)
            }

            // Full Burst overdrive hex energy pulse
            if overdriveMix > 0.03 {
                let burstWave = 0.5 + 0.5 * dSin(dist / dMax(24.0, maxDist * 0.18) - animTime * 7.5)
                let bFill = overdriveMix * (0.07 + 0.12 * burstWave) * alphaScale
                if bFill > fillA {
                    fillA = bFill
                    fillCol = mixColor(pal.wingRed, pal.vfinGold, burstWave * 0.42)
                }
                edgeA = dMax(edgeA, overdriveMix * (0.22 + 0.24 * burstWave) * alphaScale)
            }

            // Outward gear-shift hex wave ring
            if gearWaveActive && gearWaveFade > 0.02 {
                let dWave = dAbs(dist - gearWaveR)
                if dWave < gearWaveBand {
                    let k = (1.0 - dWave / gearWaveBand) * gearWaveFade
                    let gFill = 0.26 * k * alphaScale
                    if gFill > fillA {
                        fillA = gFill
                        fillCol = waveAccent
                    }
                    edgeA = dMax(edgeA, 0.62 * k * alphaScale)
                }
            }

            // Inward Deuterion regen emerald hex ripples
            if regenMix > 0.03 {
                let d1 = dAbs(dist - regenWaveR1)
                let d2 = dAbs(dist - regenWaveR2)
                let dBest = dMin(d1, d2)
                if dBest < regenBand {
                    let k = (1.0 - dBest / regenBand) * regenMix
                    let rFill = 0.24 * k * alphaScale
                    if rFill > fillA {
                        fillA = rFill
                        fillCol = mixColor(regenCol, pal.plasmaCyan, 0.22)
                    }
                    edgeA = dMax(edgeA, 0.58 * k * alphaScale)
                }
            }

            let hex = fgHexPath(cx: cx, cy: cy, radius: hexR * 0.94, pointyTop: true)
            if fillA > 0.008 {
                canvas.fillPath(path: hex, color: withAlpha(fgDesaturatePS(fillCol, psFactor), fillA))
            }
            if edgeA > 0.015 {
                let edgeCol = (regenMix > 0.15 && fillCol == mixColor(regenCol, pal.plasmaCyan, 0.22))
                    ? regenCol
                    : (gearWaveActive && fillCol == waveAccent ? waveAccent : baseLineCol)
                canvas.strokePath(path: hex, color: withAlpha(edgeCol, edgeA), lineWidth: strokeW)
            }
        }
    }
}

private func fgApproxHypot(_ dx: Double, _ dy: Double) -> Double {
    let ax = dAbs(dx)
    let ay = dAbs(dy)
    let hi = dMax(ax, ay)
    let lo = dMin(ax, ay)
    if hi <= 0.0001 {
        return 0.0
    }
    // Accurate fast hypotenuse (< 0.4% error, pure arithmetic for Swift & Kotlin)
    let r = lo / hi
    return hi * (1.0 + 0.4142 * r * r / (1.0 + 0.5858 * (1.0 - r)))
}

// MARK: - Freedom Gundam 10-Blade HiMAT Wings (Dynamic Articulated Mecha Silhouette)

private func fgDrawSingleWingBlade(
    canvas: DashCanvas,
    ox: Double,
    oy: Double,
    side: Double,
    angleDeg: Double,
    length: Double,
    width: Double,
    bodyFill: DashColor,
    edgeGlow: DashColor,
    innerTrim: DashColor,
    lineW: Double,
    hasPlasmaRail: Bool,
    plasmaCharge: Double
) {
    let rad = angleDeg * DASH_PI / 180.0
    let dirX = dCos(rad) * side
    let dirY = dSin(rad)
    let normX = -dirY * side
    let normY = dirX * side

    // Crisp angular Freedom Gundam wing blade polygon (notched root -> wide mid-shoulder -> razor swept tip)
    let p0x = ox
    let p0y = oy
    let p1x = ox + dirX * (length * 0.24) + normX * (width * 0.56)
    let p1y = oy + dirY * (length * 0.24) + normY * (width * 0.56)
    let p2x = ox + dirX * (length * 0.72) + normX * (width * 0.42)
    let p2y = oy + dirY * (length * 0.72) + normY * (width * 0.42)
    let p3x = ox + dirX * length + normX * (width * 0.06)
    let p3y = oy + dirY * length + normY * (width * 0.06)
    let p4x = ox + dirX * (length * 0.84) - normX * (width * 0.34)
    let p4y = oy + dirY * (length * 0.84) - normY * (width * 0.34)
    let p5x = ox + dirX * (length * 0.22) - normX * (width * 0.28)
    let p5y = oy + dirY * (length * 0.22) - normY * (width * 0.28)

    let blade = DashPath()
    blade.moveTo(p0x, p0y)
    blade.lineTo(p1x, p1y)
    blade.lineTo(p2x, p2y)
    blade.lineTo(p3x, p3y)
    blade.lineTo(p4x, p4y)
    blade.lineTo(p5x, p5y)
    blade.close()
    canvas.fillPath(path: blade, color: bodyFill)
    canvas.strokePath(path: blade, color: edgeGlow, lineWidth: lineW)

    // Pearl-white / accent inner armor rib
    let ribStartX = ox + dirX * (length * 0.14) + normX * (width * 0.12)
    let ribStartY = oy + dirY * (length * 0.14) + normY * (width * 0.12)
    let ribEndX = ox + dirX * (length * 0.86) + normX * (width * 0.05)
    let ribEndY = oy + dirY * (length * 0.86) + normY * (width * 0.05)
    canvas.drawLine(x1: ribStartX, y1: ribStartY, x2: ribEndX, y2: ribEndY, color: innerTrim, width: lineW * 0.9, cap: DashLineCap.butt)

    // M100 Balaena Plasma Beam Cannon core rail inside upper main wings
    if hasPlasmaRail && plasmaCharge > 0.04 {
        let b0x = ox + dirX * (length * 0.18) - normX * (width * 0.06)
        let b0y = oy + dirY * (length * 0.18) - normY * (width * 0.06)
        let b1x = ox + dirX * (length * 0.96) - normX * (width * 0.04)
        let b1y = oy + dirY * (length * 0.96) - normY * (width * 0.04)
        canvas.drawLine(
            x1: b0x, y1: b0y, x2: b1x, y2: b1y,
            color: withAlpha(rgba(116.0, 242.0, 255.0), 0.78 * plasmaCharge),
            width: lineW * (1.8 + 1.4 * plasmaCharge),
            cap: DashLineCap.round
        )
        canvas.drawLine(
            x1: b0x, y1: b0y, x2: b1x, y2: b1y,
            color: withAlpha(rgba(255.0, 255.0, 255.0), 0.85 * plasmaCharge),
            width: lineW * 0.9,
            cap: DashLineCap.round
        )
    }
}

private func fgDrawHiMATWings(
    canvas: DashCanvas,
    cx: Double,
    cy: Double,
    spanScale: Double,
    spread: Double,
    breathPhase: Double,
    pal: FreedomPalette,
    modePrimary: DashColor,
    modeSecondary: DashColor,
    plasmaCharge: Double,
    overdriveMix: Double,
    psFactor: Double,
    alpha: Double,
    lineW: Double
) {
    if alpha <= 0.01 || spanScale <= 8.0 {
        return
    }
    let s = dClamp(spread, 0.0, 1.0)
    let breath = dSin(breathPhase * DASH_PI * 2.0) * 1.8
    let baseBlue = fgDesaturatePS(mixColor(pal.royalBlue, modePrimary, 0.35 + overdriveMix * 0.35), psFactor)
    let glowCyan = fgDesaturatePS(mixColor(pal.plasmaCyan, modeSecondary, 0.40 + overdriveMix * 0.25), psFactor)
    let redVent = fgDesaturatePS(pal.wingRed, psFactor)
    let goldTrim = fgDesaturatePS(pal.vfinGold, psFactor)

    // Soft central wing-pack halo
    canvas.drawRadialGlow(
        cx: cx, cy: cy, radius: spanScale * (0.95 + 0.32 * s),
        innerColor: withAlpha(glowCyan, (0.14 + 0.14 * overdriveMix) * alpha),
        outerColor: withAlpha(baseBlue, 0.0)
    )

    // Freedom white-and-navy backpack binder shoulder housings at the wing roots
    for sideIdx in 0..<2 {
        let side = sideIdx == 0 ? -1.0 : 1.0
        let rootX = cx + side * spanScale * 0.14
        let rootY = cy + spanScale * 0.02

        let binder = DashPath()
        binder.moveTo(rootX - side * spanScale * 0.02, rootY - spanScale * 0.14)
        binder.lineTo(rootX + side * spanScale * 0.14, rootY - spanScale * 0.22)
        binder.lineTo(rootX + side * spanScale * 0.18, rootY + spanScale * 0.08)
        binder.lineTo(rootX + side * spanScale * 0.04, rootY + spanScale * 0.19)
        binder.lineTo(rootX - side * spanScale * 0.04, rootY + spanScale * 0.06)
        binder.close()
        canvas.fillPath(path: binder, color: withAlpha(mixColor(pal.bgNavy, pal.armorWhite, 0.22), 0.42 * alpha))
        canvas.strokePath(path: binder, color: withAlpha(pal.armorWhite, 0.34 * alpha), lineWidth: lineW * 0.85)

        // Blade 1 (Top Main Blue-Edged Wing + M100 Balaena Plasma Cannon)
        fgDrawSingleWingBlade(
            canvas: canvas,
            ox: rootX, oy: rootY - spanScale * 0.08, side: side,
            angleDeg: dLerp(-22.0, -44.0, s) + breath * 0.6,
            length: spanScale * (1.06 + 0.26 * s),
            width: spanScale * 0.185,
            bodyFill: withAlpha(baseBlue, (0.30 + 0.18 * overdriveMix) * alpha),
            edgeGlow: withAlpha(glowCyan, (0.66 + 0.30 * overdriveMix) * alpha),
            innerTrim: withAlpha(pal.armorWhite, 0.38 * alpha),
            lineW: lineW * 1.22,
            hasPlasmaRail: true,
            plasmaCharge: dClamp(plasmaCharge + overdriveMix * 0.75, 0.0, 1.0) * alpha
        )

        // Blade 2 (Upper Mid Splayed Feather)
        fgDrawSingleWingBlade(
            canvas: canvas,
            ox: rootX + side * spanScale * 0.03, oy: rootY - spanScale * 0.03, side: side,
            angleDeg: dLerp(-8.0, -24.0, s) + breath * 0.8,
            length: spanScale * (1.16 + 0.28 * s),
            width: spanScale * 0.155,
            bodyFill: withAlpha(mixColor(baseBlue, pal.bgNavy, 0.30), (0.30 + 0.16 * overdriveMix) * alpha),
            edgeGlow: withAlpha(mixColor(glowCyan, pal.armorWhite, 0.28), (0.54 + 0.30 * overdriveMix) * alpha),
            innerTrim: withAlpha(redVent, (0.42 + 0.30 * overdriveMix) * alpha),
            lineW: lineW * 1.05,
            hasPlasmaRail: false,
            plasmaCharge: 0.0
        )

        // Blade 3 (Central Wide Feather)
        fgDrawSingleWingBlade(
            canvas: canvas,
            ox: rootX + side * spanScale * 0.05, oy: rootY + spanScale * 0.02, side: side,
            angleDeg: dLerp(4.0, -6.0, s) + breath * 0.5,
            length: spanScale * (1.08 + 0.24 * s),
            width: spanScale * 0.13,
            bodyFill: withAlpha(baseBlue, (0.20 + 0.14 * overdriveMix) * alpha),
            edgeGlow: withAlpha(glowCyan, (0.42 + 0.28 * overdriveMix) * alpha),
            innerTrim: withAlpha(pal.armorWhite, 0.22 * alpha),
            lineW: lineW * 0.95,
            hasPlasmaRail: false,
            plasmaCharge: 0.0
        )

        // Blade 4 (Lower Swept Feather)
        fgDrawSingleWingBlade(
            canvas: canvas,
            ox: rootX + side * spanScale * 0.02, oy: rootY + spanScale * 0.07, side: side,
            angleDeg: dLerp(16.0, 14.0, s) - breath * 0.5,
            length: spanScale * (0.94 + 0.20 * s),
            width: spanScale * 0.115,
            bodyFill: withAlpha(mixColor(baseBlue, pal.bgNavy, 0.45), (0.20 + 0.12 * overdriveMix) * alpha),
            edgeGlow: withAlpha(mixColor(baseBlue, glowCyan, 0.55), (0.36 + 0.25 * overdriveMix) * alpha),
            innerTrim: withAlpha(redVent, (0.26 + 0.24 * overdriveMix) * alpha),
            lineW: lineW * 0.9,
            hasPlasmaRail: false,
            plasmaCharge: 0.0
        )

        // Blade 5 (Lower MMI-M15 Xiphias Railgun Stabilizer Fin)
        fgDrawSingleWingBlade(
            canvas: canvas,
            ox: rootX - side * spanScale * 0.02, oy: rootY + spanScale * 0.13, side: side,
            angleDeg: dLerp(26.0, 32.0, s) - breath * 0.7,
            length: spanScale * (0.78 + 0.22 * s),
            width: spanScale * 0.10,
            bodyFill: withAlpha(pal.bgNavy, 0.28 * alpha),
            edgeGlow: withAlpha(mixColor(glowCyan, goldTrim, 0.35 + overdriveMix * 0.55), (0.40 + 0.38 * overdriveMix) * alpha),
            innerTrim: withAlpha(goldTrim, (0.35 + 0.45 * overdriveMix) * alpha),
            lineW: lineW * 0.9,
            hasPlasmaRail: false,
            plasmaCharge: 0.0
        )
    }
}

// MARK: - ZGMF-X10A Double V-Fin Crest & Twin Emerald Gundam Eyes

private func fgDrawVFinCrest(
    canvas: DashCanvas,
    cx: Double,
    cy: Double,
    scale: Double,
    pal: FreedomPalette,
    eyeGlow: Double,
    psFactor: Double,
    alpha: Double,
    lineW: Double
) {
    if alpha <= 0.01 || scale <= 2.0 {
        return
    }
    let gold = fgDesaturatePS(pal.vfinGold, psFactor)
    let white = pal.armorWhite
    let red = fgDesaturatePS(pal.wingRed, psFactor)
    let green = fgDesaturatePS(pal.sensorGreen, psFactor)

    // Outer wide Freedom gold V-Fin antennas (left & right swept blades)
    for sideIdx in 0..<2 {
        let side = sideIdx == 0 ? -1.0 : 1.0
        let outerFin = DashPath()
        outerFin.moveTo(cx, cy + scale * 0.06)
        outerFin.lineTo(cx + side * scale * 0.38, cy - scale * 0.16)
        outerFin.lineTo(cx + side * scale * 1.18, cy - scale * 0.58)
        outerFin.lineTo(cx + side * scale * 1.02, cy - scale * 0.32)
        outerFin.lineTo(cx + side * scale * 0.34, cy + scale * 0.04)
        outerFin.lineTo(cx, cy + scale * 0.22)
        outerFin.close()
        canvas.fillPath(path: outerFin, color: withAlpha(gold, 0.92 * alpha))
        canvas.strokePath(path: outerFin, color: withAlpha(lightenColor(gold, 0.45), 0.72 * alpha), lineWidth: lineW * 0.65)

        // Inner crisp white Freedom secondary V-Fin blades (distinctive 4-blade Freedom crest!)
        let innerFin = DashPath()
        innerFin.moveTo(cx + side * scale * 0.04, cy - scale * 0.04)
        innerFin.lineTo(cx + side * scale * 0.62, cy - scale * 0.66)
        innerFin.lineTo(cx + side * scale * 0.52, cy - scale * 0.42)
        innerFin.lineTo(cx + side * scale * 0.12, cy + scale * 0.02)
        innerFin.close()
        canvas.fillPath(path: innerFin, color: withAlpha(white, 0.94 * alpha))
    }

    // Central crimson forehead crest diamond (Freedom's iconic red V-Fin centerpiece)
    let crest = DashPath()
    crest.moveTo(cx, cy - scale * 0.34)
    crest.lineTo(cx + scale * 0.15, cy - scale * 0.02)
    crest.lineTo(cx, cy + scale * 0.28)
    crest.lineTo(cx - scale * 0.15, cy - scale * 0.02)
    crest.close()
    canvas.fillPath(path: crest, color: withAlpha(red, 0.96 * alpha))
    canvas.strokePath(path: crest, color: withAlpha(lightenColor(red, 0.40), 0.85 * alpha), lineWidth: lineW * 0.6)

    // Twin glowing emerald optical sensors (Freedom Gundam eyes) right beneath the V-Fin
    let eg = dClamp(eyeGlow, 0.12, 1.0)
    for sideIdx in 0..<2 {
        let side = sideIdx == 0 ? -1.0 : 1.0
        let ex0 = cx + side * scale * 0.14
        let ey0 = cy + scale * 0.38
        let eye = DashPath()
        eye.moveTo(ex0, ey0 + scale * 0.03)
        eye.lineTo(cx + side * scale * 0.48, ey0 - scale * 0.09)
        eye.lineTo(cx + side * scale * 0.42, ey0 + scale * 0.08)
        eye.lineTo(ex0 + side * scale * 0.04, ey0 + scale * 0.13)
        eye.close()

        canvas.drawRadialGlow(
            cx: cx + side * scale * 0.30, cy: ey0 + scale * 0.02, radius: scale * 0.34,
            innerColor: withAlpha(green, 0.48 * eg * alpha),
            outerColor: withAlpha(green, 0.0)
        )
        canvas.fillPath(path: eye, color: withAlpha(lightenColor(green, 0.28 * eg), (0.55 + 0.45 * eg) * alpha))
    }
}

// MARK: - ZAFT Winged Diamond Emblem

private func fgDrawZaftEmblem(
    canvas: DashCanvas,
    cx: Double,
    cy: Double,
    size: Double,
    color: DashColor,
    alpha: Double,
    lineW: Double
) {
    if alpha <= 0.01 {
        return
    }
    let diamond = DashPath()
    diamond.moveTo(cx, cy - size * 0.68)
    diamond.lineTo(cx + size * 0.46, cy)
    diamond.lineTo(cx, cy + size * 0.68)
    diamond.lineTo(cx - size * 0.46, cy)
    diamond.close()
    canvas.strokePath(path: diamond, color: withAlpha(color, 0.85 * alpha), lineWidth: lineW)

    for sideIdx in 0..<2 {
        let side = sideIdx == 0 ? -1.0 : 1.0
        let wing = DashPath()
        wing.moveTo(cx + side * size * 0.30, cy - size * 0.18)
        wing.lineTo(cx + side * size * 1.12, cy - size * 0.46)
        wing.lineTo(cx + side * size * 0.86, cy + size * 0.02)
        wing.lineTo(cx + side * size * 1.00, cy + size * 0.12)
        wing.lineTo(cx + side * size * 0.44, cy + size * 0.34)
        wing.lineTo(cx + side * size * 0.24, cy + size * 0.12)
        wing.close()
        canvas.fillPath(path: wing, color: withAlpha(color, 0.32 * alpha))
        canvas.strokePath(path: wing, color: withAlpha(color, 0.88 * alpha), lineWidth: lineW * 0.85)
    }

    canvas.fillCircle(cx: cx, cy: cy, radius: size * 0.14, color: withAlpha(lightenColor(color, 0.35), 0.90 * alpha))
}

// MARK: - Bespoke Freedom Gundam Vector Icon Suite (Zero Generic Icons!)

private func fgDrawNuclearCoreIcon(
    canvas: DashCanvas,
    cx: Double,
    cy: Double,
    r: Double,
    color: DashColor,
    alpha: Double,
    lineW: Double
) {
    let hex = fgHexPath(cx: cx, cy: cy, radius: r, pointyTop: false)
    canvas.strokePath(path: hex, color: withAlpha(color, 0.86 * alpha), lineWidth: lineW * 0.85)
    canvas.fillCircle(cx: cx, cy: cy, radius: r * 0.24, color: withAlpha(lightenColor(color, 0.35), 0.95 * alpha))
    for i in 0..<3 {
        let a0 = -DASH_PI * 0.5 + toDouble(i) * (DASH_PI * 2.0 / 3.0)
        let a1 = a0 + 0.52
        let a2 = a0 - 0.52
        let fin = DashPath()
        fin.moveTo(cx + dCos(a0) * (r * 0.34), cy + dSin(a0) * (r * 0.34))
        fin.lineTo(cx + dCos(a2) * (r * 0.72), cy + dSin(a2) * (r * 0.72))
        fin.lineTo(cx + dCos(a1) * (r * 0.72), cy + dSin(a1) * (r * 0.72))
        fin.close()
        canvas.fillPath(path: fin, color: withAlpha(color, 0.82 * alpha))
    }
}

private func fgDrawThrusterIcon(
    canvas: DashCanvas,
    cx: Double,
    cy: Double,
    r: Double,
    color: DashColor,
    alpha: Double,
    lineW: Double
) {
    for i in 0..<2 {
        let ox = cx - r * 0.36 + toDouble(i) * r * 0.52
        let chev = DashPath()
        chev.moveTo(ox - r * 0.30, cy - r * 0.55)
        chev.lineTo(ox + r * 0.28, cy)
        chev.lineTo(ox - r * 0.30, cy + r * 0.55)
        canvas.strokePath(path: chev, color: withAlpha(color, (i == 1 ? 0.95 : 0.58) * alpha), lineWidth: lineW)
    }
}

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
    let outer = DashPath()
    outer.moveTo(cx, cy - r)
    outer.lineTo(cx + r * 0.78, cy)
    outer.lineTo(cx, cy + r)
    outer.lineTo(cx - r * 0.78, cy)
    outer.close()
    if highlight {
        canvas.drawRadialGlow(
            cx: cx, cy: cy, radius: r * 1.9,
            innerColor: withAlpha(color, 0.65 * alpha),
            outerColor: withAlpha(color, 0.0)
        )
    }
    canvas.fillPath(path: outer, color: withAlpha(color, (highlight ? 0.90 : 0.42) * alpha))
    canvas.strokePath(path: outer, color: withAlpha(lightenColor(color, 0.45), 0.95 * alpha), lineWidth: lineW * 0.85)
    canvas.drawLine(x1: cx - r * 0.52, y1: cy, x2: cx + r * 0.52, y2: cy, color: withAlpha(rgba(255.0, 255.0, 255.0), 0.72 * alpha), width: lineW * 0.65)
}

private func fgDrawCommRadarIcon(
    canvas: DashCanvas,
    x: Double,
    cy: Double,
    h: Double,
    color: DashColor,
    activeBars: Int,
    alpha: Double
) {
    let barW = h * 0.22
    let gap = h * 0.14
    for i in 0..<4 {
        let bh = h * (0.34 + toDouble(i) * 0.22)
        let bx = x + toDouble(i) * (barW + gap)
        let by = cy + h * 0.5 - bh
        let lit = i < activeBars
        let p = fgSlantedCellPath(x: bx, y: by, w: barW, h: bh, slant: h * 0.10)
        canvas.fillPath(path: p, color: withAlpha(lit ? color : rgba(140.0, 164.0, 198.0), (lit ? 0.92 : 0.24) * alpha))
    }
}

private func fgDrawMultiLockReticle(
    canvas: DashCanvas,
    cx: Double,
    cy: Double,
    r: Double,
    phase: Double,
    label: String,
    labelLeft: Bool,
    color: DashColor,
    alpha: Double,
    lineW: Double,
    fontSz: Double
) {
    if alpha <= 0.02 || r < 6.0 {
        return
    }
    let pulse = 1.0 + 0.09 * dSin(phase * DASH_PI * 2.0)
    let rr = r * pulse
    let ang = phase * DASH_PI * 0.5

    // Rotating tactical diamond reticle
    let dia = DashPath()
    for i in 0..<4 {
        let a = ang + toDouble(i) * (DASH_PI * 0.5)
        let px = cx + dCos(a) * rr
        let py = cy + dSin(a) * rr
        if i == 0 {
            dia.moveTo(px, py)
        } else {
            dia.lineTo(px, py)
        }
    }
    dia.close()
    canvas.strokePath(path: dia, color: withAlpha(color, 0.84 * alpha), lineWidth: lineW)

    // Fixed corner crosshair ticks
    let tickIn = rr * 0.55
    let tickOut = rr * 1.18
    canvas.drawLine(x1: cx - tickOut, y1: cy, x2: cx - tickIn, y2: cy, color: withAlpha(color, 0.72 * alpha), width: lineW * 0.85)
    canvas.drawLine(x1: cx + tickIn, y1: cy, x2: cx + tickOut, y2: cy, color: withAlpha(color, 0.72 * alpha), width: lineW * 0.85)
    canvas.drawLine(x1: cx, y1: cy - tickOut, x2: cx, y2: cy - tickIn, color: withAlpha(color, 0.72 * alpha), width: lineW * 0.85)
    canvas.drawLine(x1: cx, y1: cy + tickIn, x2: cx, y2: cy + tickOut, color: withAlpha(color, 0.72 * alpha), width: lineW * 0.85)

    canvas.fillCircle(cx: cx, cy: cy, radius: dMax(1.8, lineW * 1.25), color: withAlpha(lightenColor(color, 0.45), 0.95 * alpha))

    if strLen(label) > 0 {
        let lx = labelLeft ? (cx - rr * 0.96) : (cx + rr * 0.96)
        canvas.drawText(
            text: label,
            x: lx,
            y: cy - rr * 0.78,
            size: fontSz,
            weight: DashFontWeight.heavy,
            color: withAlpha(lightenColor(color, 0.25), 0.92 * alpha),
            align: labelLeft ? DashTextAlign.right : DashTextAlign.left,
            monoDigits: true
        )
    }
}

private func fgDrawDividerRail(
    canvas: DashCanvas,
    x0: Double,
    x1: Double,
    y: Double,
    height: Double,
    accent: DashColor,
    alpha: Double
) {
    let w = x1 - x0
    if w <= 16.0 || alpha <= 0.01 {
        return
    }
    canvas.drawLine(x1: x0, y1: y, x2: x1, y2: y, color: withAlpha(accent, 0.55 * alpha), width: dMax(1.0, height * 0.20))
    let step = dMax(10.0, height * 2.2)
    let count = iMin(96, floorInt(w / step))
    for i in 0..<count {
        let sx = x0 + toDouble(i) * step
        let cell = fgSlantedCellPath(x: sx, y: y + height * 0.22, w: step * 0.46, h: height * 0.78, slant: height * 0.62)
        canvas.fillPath(path: cell, color: withAlpha(accent, (i % 2 == 0 ? 0.38 : 0.16) * alpha))
    }
}

// MARK: - Reverse-Scrolling Gundam Tactical Alert Ribbon (Full Burst & SEED Overload)

private func fgDrawTacticalAlertRibbon(
    canvas: DashCanvas,
    rect: DashRect,
    label: String,
    scrollPhase: Double,
    direction: Double,
    bgCol: DashColor,
    stripeCol: DashColor,
    textCol: DashColor,
    alpha: Double,
    m: DashScaleMetrics
) {
    if alpha <= 0.02 || rect.width < 60.0 || rect.height < 14.0 {
        return
    }
    canvas.save()
    canvas.clipRect(rect: rect)

    // Solid tactical band backdrop
    canvas.fillRect(rect: rect, color: withAlpha(bgCol, 0.90 * alpha))

    // Top & bottom animated hazard chevron trims
    let trimH = dMax(3.0, rect.height * 0.19)
    let step = dMax(14.0, trimH * 3.8)
    let shift = dRem(scrollPhase * step * 4.0, step) * direction
    let count = iMin(80, ceilInt(rect.width / step) + 4)

    for i in -2..<count {
        let sx = rect.minX + toDouble(i) * step + shift
        let topBar = fgSlantedCellPath(x: sx, y: rect.minY, w: step * 0.50, h: trimH, slant: trimH * 1.1)
        canvas.fillPath(path: topBar, color: withAlpha(stripeCol, 0.94 * alpha))
        let botBar = fgSlantedCellPath(x: sx, y: rect.maxY - trimH, w: step * 0.50, h: trimH, slant: -trimH * 1.1)
        canvas.fillPath(path: botBar, color: withAlpha(stripeCol, 0.94 * alpha))
    }

    // Crisp horizontal scrolling Gundam SEED callout text
    let fontSz = dClamp(rect.height * 0.48, mSp(m, 9.5), mSp(m, 16.5))
    let tileW = dMax(mWx(m, 230.0), toDouble(strLen(label)) * fontSz * 0.72 + mWx(m, 44.0))
    let textShift = dRem(scrollPhase * tileW * 1.5, tileW) * direction
    let tiles = iMin(8, ceilInt(rect.width / tileW) + 3)

    for i in -1..<tiles {
        let tx = rect.minX + toDouble(i) * tileW + textShift
        canvas.drawText(
            text: label,
            x: tx,
            y: rect.midY,
            size: fontSz,
            weight: DashFontWeight.heavy,
            color: withAlpha(textCol, 0.96 * alpha),
            align: DashTextAlign.left,
            monoDigits: true,
            glowColor: withAlpha(stripeCol, 0.40 * alpha),
            skew: -0.10,
            kern: 1.4
        )
    }

    canvas.restore()
}

// MARK: - HUD Module: Mode Hexagon Crest (A/E/D/S/4/X1/X2)

private func fgDrawModeHexBadge(
    canvas: DashCanvas,
    cx: Double,
    cy: Double,
    radius: Double,
    domain: FreedomModeDomain,
    shiftPulse: Double,
    psFactor: Double,
    alpha: Double,
    m: DashScaleMetrics
) {
    if alpha <= 0.02 || radius < 10.0 {
        return
    }
    let pri = fgDesaturatePS(domain.primary, psFactor)
    let sec = fgDesaturatePS(domain.secondary, psFactor)
    let scaleBoost = 1.0 + 0.10 * shiftPulse
    let r = radius * scaleBoost

    // Ambient reactor bloom behind hexagon
    canvas.drawRadialGlow(
        cx: cx, cy: cy, radius: r * 1.65,
        innerColor: withAlpha(pri, (0.28 + 0.34 * shiftPulse) * alpha),
        outerColor: withAlpha(pri, 0.0)
    )

    // Outer double-walled armor hexagon
    let outerHex = fgHexPath(cx: cx, cy: cy, radius: r, pointyTop: false)
    let innerHex = fgHexPath(cx: cx, cy: cy, radius: r * 0.84, pointyTop: false)
    canvas.fillPath(path: outerHex, color: rgba(6.0, 14.0, 30.0, 0.86 * alpha))
    canvas.strokePath(path: outerHex, color: withAlpha(pri, 0.92 * alpha), lineWidth: mLine(m, 2.2))
    canvas.strokePath(path: innerHex, color: withAlpha(sec, 0.56 * alpha), lineWidth: mLine(m, 1.1))

    // Mecha corner brackets around left/right vertices
    let lw = mLine(m, 1.6)
    canvas.drawLine(x1: cx - r * 1.12, y1: cy - r * 0.18, x2: cx - r * 1.12, y2: cy + r * 0.18, color: withAlpha(sec, 0.78 * alpha), width: lw)
    canvas.drawLine(x1: cx + r * 1.12, y1: cy - r * 0.18, x2: cx + r * 1.12, y2: cy + r * 0.18, color: withAlpha(sec, 0.78 * alpha), width: lw)

    // Giant skewed gear glyph inside hexagon
    let isTwoChar = strLen(domain.key) >= 2
    let glyphSz = dClamp(r * (isTwoChar ? 0.78 : 1.04), mSp(m, 14.0), mSp(m, 34.0))
    canvas.drawText(
        text: domain.key,
        x: cx,
        y: cy + r * 0.02,
        size: glyphSz,
        weight: DashFontWeight.heavy,
        color: withAlpha(lightenColor(pri, 0.25), 0.98 * alpha),
        align: DashTextAlign.center,
        monoDigits: true,
        glowColor: withAlpha(pri, 0.55 * alpha),
        skew: -0.14
    )

    // Chinese + English Gundam tactical mode caption beneath hexagon
    let subY = cy + r + mHy(m, 12.0)
    canvas.drawText(
        text: "\(domain.chineseTag) \(domain.englishTag)",
        x: cx,
        y: subY,
        size: dClamp(r * 0.34, mSp(m, 8.8), mSp(m, 11.5)),
        weight: DashFontWeight.bold,
        color: withAlpha(pri, 0.92 * alpha),
        align: DashTextAlign.center
    )
}

// MARK: - HUD Module: Vertical & Horizontal 24-Segment Reactor Output / Deuterion Recharge Column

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
    if alpha <= 0.02 || rect.width < 10.0 || rect.height < 60.0 {
        return
    }
    let outCells = 18
    let regCells = 5
    let totalCells = outCells + regCells
    let topPad = mHy(m, 14.0)
    let botPad = mHy(m, 14.0)
    let usableH = dMax(24.0, rect.height - topPad - botPad)
    let gap = mHy(m, 2.2)
    let cellH = dMax(2.2, (usableH - gap * toDouble(totalCells - 1)) / toDouble(totalCells))
    let zeroY = rect.minY + topPad + toDouble(outCells) * (cellH + gap) - gap * 0.5

    // Top MAX label
    canvas.drawText(
        text: "MAX",
        x: rect.midX,
        y: rect.minY + mHy(m, 5.5),
        size: mSp(m, 8.5),
        weight: DashFontWeight.heavy,
        color: withAlpha(fgDesaturatePS(pal.wingRed, psFactor), 0.88 * alpha),
        align: DashTextAlign.center
    )

    // Output cells (rising from zeroY upward)
    let exactOut = dClamp(outFrac, 0.0, 1.0) * toDouble(outCells)
    let holdIdx = iClamp(floorInt(dClamp(holdFrac, 0.0, 1.0) * toDouble(outCells)) - 1, -1, outCells - 1)
    for i in 0..<outCells {
        let t = toDouble(i + 1) / toDouble(outCells)
        let cyTop = zeroY - gap * 0.5 - toDouble(i + 1) * cellH - toDouble(i) * gap
        let cell = fgSlantedCellPath(x: rect.minX, y: cyTop, w: rect.width * 0.88, h: cellH, slant: rect.width * 0.12)
        let fill = dClamp(exactOut - toDouble(i), 0.0, 1.0)
        let segCol: DashColor
        if t < 0.45 {
            segCol = mixColor(pal.royalBlue, pal.plasmaCyan, t / 0.45)
        } else if t < 0.78 {
            segCol = mixColor(pal.plasmaCyan, pal.vfinGold, (t - 0.45) / 0.33)
        } else {
            segCol = mixColor(pal.vfinGold, pal.wingRed, (t - 0.78) / 0.22)
        }
        let col = fgDesaturatePS(segCol, psFactor)
        if fill > 0.03 {
            canvas.fillPath(path: cell, color: withAlpha(col, (0.36 + 0.62 * fill) * alpha))
        } else if i == holdIdx && holdFrac > 0.06 {
            canvas.fillPath(path: cell, color: withAlpha(pal.armorWhite, 0.72 * alpha))
        } else {
            canvas.fillPath(path: cell, color: withAlpha(col, 0.11 * alpha))
        }
    }

    // Zero datum tick
    canvas.drawLine(
        x1: rect.minX - mWx(m, 3.0), y1: zeroY, x2: rect.maxX + mWx(m, 2.0), y2: zeroY,
        color: withAlpha(pal.vfinGold, 0.75 * alpha), width: mLine(m, 1.3)
    )

    // Deuterion Regen cells (descending below zeroY)
    let exactReg = dClamp(regenFrac, 0.0, 1.0) * toDouble(regCells)
    let regCol = fgDesaturatePS(pal.sensorGreen, psFactor)
    for i in 0..<regCells {
        let cyTop = zeroY + gap * 0.5 + toDouble(i) * (cellH + gap)
        let cell = fgSlantedCellPath(x: rect.minX, y: cyTop, w: rect.width * 0.88, h: cellH, slant: -rect.width * 0.12)
        let fill = dClamp(exactReg - toDouble(i), 0.0, 1.0)
        if fill > 0.03 {
            canvas.fillPath(path: cell, color: withAlpha(regCol, (0.40 + 0.60 * fill) * alpha))
        } else {
            canvas.fillPath(path: cell, color: withAlpha(regCol, 0.10 * alpha))
        }
    }

    // Bottom RECHARGE label
    canvas.drawText(
        text: "回充",
        x: rect.midX,
        y: rect.maxY - mHy(m, 5.0),
        size: mSp(m, 8.5),
        weight: DashFontWeight.heavy,
        color: withAlpha(regCol, (regenFrac > 0.04 ? 0.96 : 0.62) * alpha),
        align: DashTextAlign.center
    )
}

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
    if alpha <= 0.02 || rect.width < 80.0 || rect.height < 14.0 {
        return
    }
    let regCells = 6
    let outCells = 20
    let totalCells = regCells + outCells
    let barY = rect.minY + rect.height * 0.42
    let barH = dClamp(rect.height * 0.42, mHy(m, 9.0), mHy(m, 18.0))
    let gap = mWx(m, 2.4)
    let dividerGap = mWx(m, 6.0)
    let cellW = dMax(3.0, (rect.width - dividerGap - gap * toDouble(totalCells - 2)) / toDouble(totalCells))
    let zeroX = rect.minX + toDouble(regCells) * (cellW + gap) + dividerGap * 0.5 - gap * 0.5

    // Top micro caption row (compact-screen safe!)
    let labelY = rect.minY + mHy(m, 7.0)
    let isCompact = m.isCompactScreen || rect.width < 340.0
    canvas.drawText(
        text: isCompact ? "回充" : "DEUTERION 回充",
        x: rect.minX,
        y: labelY,
        size: mSp(m, 9.0),
        weight: DashFontWeight.bold,
        color: withAlpha(fgDesaturatePS(pal.sensorGreen, psFactor), (regenFrac > 0.04 ? 0.96 : 0.62) * alpha),
        align: DashTextAlign.left
    )
    canvas.drawText(
        text: isCompact ? "核能推进 OUTPUT" : "REACTOR OUTPUT · 核能推进",
        x: zeroX + mWx(m, 6.0),
        y: labelY,
        size: mSp(m, 9.0),
        weight: DashFontWeight.bold,
        color: withAlpha(pal.textSub, 0.82 * alpha),
        align: DashTextAlign.left
    )
    canvas.drawText(
        text: "MAX",
        x: rect.maxX,
        y: labelY,
        size: mSp(m, 9.0),
        weight: DashFontWeight.heavy,
        color: withAlpha(fgDesaturatePS(pal.wingRed, psFactor), 0.90 * alpha),
        align: DashTextAlign.right
    )

    // Regen cells extending LEFT from zeroX
    let exactReg = dClamp(regenFrac, 0.0, 1.0) * toDouble(regCells)
    let regCol = fgDesaturatePS(pal.sensorGreen, psFactor)
    for i in 0..<regCells {
        let cxLeft = zeroX - dividerGap * 0.5 - toDouble(i + 1) * cellW - toDouble(i) * gap
        let cell = fgSlantedCellPath(x: cxLeft, y: barY, w: cellW, h: barH, slant: -barH * 0.24)
        let fill = dClamp(exactReg - toDouble(i), 0.0, 1.0)
        if fill > 0.03 {
            canvas.fillPath(path: cell, color: withAlpha(regCol, (0.42 + 0.58 * fill) * alpha))
        } else {
            canvas.fillPath(path: cell, color: withAlpha(regCol, 0.11 * alpha))
        }
    }

    // Zero datum marker
    canvas.drawLine(
        x1: zeroX, y1: barY - mHy(m, 3.0), x2: zeroX, y2: barY + barH + mHy(m, 3.0),
        color: withAlpha(pal.vfinGold, 0.85 * alpha), width: mLine(m, 1.8)
    )

    // Output cells extending RIGHT from zeroX
    let exactOut = dClamp(outFrac, 0.0, 1.0) * toDouble(outCells)
    let holdIdx = iClamp(floorInt(dClamp(holdFrac, 0.0, 1.0) * toDouble(outCells)) - 1, -1, outCells - 1)
    for i in 0..<outCells {
        let t = toDouble(i + 1) / toDouble(outCells)
        let cxLeft = zeroX + dividerGap * 0.5 + toDouble(i) * (cellW + gap)
        let cell = fgSlantedCellPath(x: cxLeft, y: barY, w: cellW, h: barH, slant: barH * 0.24)
        let fill = dClamp(exactOut - toDouble(i), 0.0, 1.0)
        let segCol: DashColor
        if t < 0.45 {
            segCol = mixColor(pal.royalBlue, pal.plasmaCyan, t / 0.45)
        } else if t < 0.78 {
            segCol = mixColor(pal.plasmaCyan, pal.vfinGold, (t - 0.45) / 0.33)
        } else {
            segCol = mixColor(pal.vfinGold, pal.wingRed, (t - 0.78) / 0.22)
        }
        let col = fgDesaturatePS(segCol, psFactor)
        if fill > 0.03 {
            canvas.fillPath(path: cell, color: withAlpha(col, (0.38 + 0.62 * fill) * alpha))
        } else if i == holdIdx && holdFrac > 0.06 {
            canvas.fillPath(path: cell, color: withAlpha(pal.armorWhite, 0.76 * alpha))
        } else {
            canvas.fillPath(path: cell, color: withAlpha(col, 0.11 * alpha))
        }
    }
}

// MARK: - HUD Module: Left Energy Core (Nuclear Battery + Range + SEED NOS)

private func fgDrawLeftCoreDeck(
    canvas: DashCanvas,
    rect: DashRect,
    ctx: DashThemeContext,
    pal: FreedomPalette,
    accent: DashColor,
    psFactor: Double,
    alpha: Double
) {
    if alpha <= 0.02 || rect.width < 88.0 || rect.height < 76.0 {
        return
    }
    let m = ctx.metrics
    let s = ctx.s
    let bat = ctx.battery
    let padX = mWx(m, 6.0)
    let x0 = rect.minX + padX
    let usableW = dMax(64.0, rect.width - padX * 2.0)

    // 1. Nuclear Core / Battery Header + Percentage
    let topY = rect.minY + mHy(m, 10.0)
    let pctVal = bat.percent
    let batColor: DashColor
    if let p = pctVal {
        batColor = p <= 15 ? pal.wingRed : (p <= 28 ? pal.vfinGold : pal.vfinGold)
    } else {
        batColor = pal.plasmaCyan
    }
    let cBat = fgDesaturatePS(batColor, psFactor)
    fgDrawNuclearCoreIcon(
        canvas: canvas,
        cx: x0 + mPx(m, 7.0), cy: topY, r: mPx(m, 6.5),
        color: cBat, alpha: alpha, lineW: mLine(m, 1.2)
    )
    canvas.drawText(
        text: bat.hasData ? "核能电池 NUCLEAR" : "电源核心 CORE",
        x: x0 + mPx(m, 18.0),
        y: topY,
        size: mSp(m, 9.5),
        weight: DashFontWeight.bold,
        color: withAlpha(pal.textSub, 0.86 * alpha),
        align: DashTextAlign.left
    )

    let bigY = topY + mHy(m, 26.0)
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

    canvas.drawText(
        text: batMainStr,
        x: x0,
        y: bigY,
        size: mSp(m, 34.0),
        weight: DashFontWeight.heavy,
        color: withAlpha(cBat, 0.96 * alpha),
        align: DashTextAlign.left,
        monoDigits: true,
        glowColor: withAlpha(cBat, 0.34 * alpha),
        skew: -0.14
    )
    if strLen(batUnitStr) > 0 {
        let unitX = x0 + mWx(m, strLen(batMainStr) >= 3 ? 62.0 : 44.0)
        canvas.drawText(
            text: batUnitStr,
            x: unitX,
            y: bigY + mHy(m, 6.0),
            size: mSp(m, 15.0),
            weight: DashFontWeight.heavy,
            color: withAlpha(cBat, 0.84 * alpha),
            align: DashTextAlign.left,
            skew: -0.10
        )
    }
    if pctVal != nil {
        if let vt = bat.voltageText {
            canvas.drawText(
                text: vt,
                x: x0 + usableW,
                y: bigY + mHy(m, 6.0),
                size: mSp(m, 10.5),
                weight: DashFontWeight.bold,
                color: withAlpha(pal.plasmaCyan, 0.80 * alpha),
                align: DashTextAlign.right,
                monoDigits: true
            )
        }
    }

    // 10-cell slanted armor energy bar (green/cyan/gold/red by charge)
    let barY = bigY + mHy(m, 22.0)
    let barH = mHy(m, 10.5)
    let cells = 10
    let gap = mWx(m, 2.8)
    let cellW = dMax(3.0, (usableW - gap * toDouble(cells - 1) - mWx(m, 4.0)) / toDouble(cells))
    let exactBat = dClamp(ctx.fx.batFrac, 0.0, 1.0) * toDouble(cells)
    let barLitCol = fgDesaturatePS(
        ctx.fx.batFrac <= 0.16 ? pal.wingRed : (ctx.fx.batFrac <= 0.30 ? pal.vfinGold : pal.sensorGreen),
        psFactor
    )
    for i in 0..<cells {
        let cx = x0 + toDouble(i) * (cellW + gap)
        let p = fgSlantedCellPath(x: cx, y: barY, w: cellW, h: barH, slant: mWx(m, 3.0))
        let fill = dClamp(exactBat - toDouble(i), 0.0, 1.0)
        if fill > 0.04 {
            canvas.fillPath(path: p, color: withAlpha(barLitCol, (0.38 + 0.62 * fill) * alpha))
        } else {
            canvas.fillPath(path: p, color: rgba(255.0, 255.0, 255.0, 0.10 * alpha))
        }
    }

    // 2. Range / Trip Readout with Vernier Thruster Icon
    let rngY = barY + barH + mHy(m, 18.0)
    fgDrawThrusterIcon(
        canvas: canvas,
        cx: x0 + mPx(m, 6.0), cy: rngY, r: mPx(m, 5.5),
        color: fgDesaturatePS(pal.plasmaCyan, psFactor), alpha: alpha, lineW: mLine(m, 1.2)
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
        x: x0 + mPx(m, 16.0),
        y: rngY,
        size: mSp(m, 11.0),
        weight: DashFontWeight.bold,
        color: withAlpha(pal.textSub, 0.82 * alpha),
        align: DashTextAlign.left
    )
    canvas.drawText(
        text: rngVal,
        x: x0 + usableW,
        y: rngY,
        size: mSp(m, 15.0),
        weight: DashFontWeight.heavy,
        color: withAlpha(pal.armorWhite, 0.96 * alpha),
        align: DashTextAlign.right,
        monoDigits: true,
        skew: -0.08
    )

    // 3. SEED / NOS Charge Tank (when Nitro tank available) OR Max/Avg Speed tactical line
    let nosY = rngY + mHy(m, 22.0)
    if nosY + mHy(m, 18.0) <= rect.maxY + mHy(m, 4.0) {
        if hasNitroTankWidget(s: s) {
            let nosOpen = s.nitro.isOpen
            let nosHigh = nosOpen && (s.nitro.isActive || s.nitro.levelPercent >= 99.5)
            let nosCol = fgDesaturatePS(nosOpen ? (nosHigh ? pal.plasmaCyan : pal.seedViolet) : pal.slateMuted, psFactor)
            fgDrawSeedCrystalIcon(
                canvas: canvas,
                cx: x0 + mPx(m, 6.0), cy: nosY, r: mPx(m, 5.8),
                color: nosCol, highlight: nosHigh, alpha: alpha, lineW: mLine(m, 1.1)
            )
            canvas.drawText(
                text: "SEED NOS",
                x: x0 + mPx(m, 16.0),
                y: nosY,
                size: mSp(m, 10.0),
                weight: DashFontWeight.heavy,
                color: withAlpha(nosCol, 0.94 * alpha),
                align: DashTextAlign.left
            )
            canvas.drawText(
                text: "\(iClamp(roundInt(s.nitro.levelPercent), 0, 100))%",
                x: x0 + usableW,
                y: nosY,
                size: mSp(m, 13.5),
                weight: DashFontWeight.heavy,
                color: withAlpha(nosOpen ? pal.armorWhite : pal.slateMuted, 0.94 * alpha),
                align: DashTextAlign.right,
                monoDigits: true,
                skew: -0.10
            )
            let nBarY = nosY + mHy(m, 11.0)
            let nBarH = mHy(m, 7.5)
            let exactNos = dClamp(s.nitro.levelPercent / 100.0, 0.0, 1.0) * toDouble(cells)
            for i in 0..<cells {
                let cx = x0 + toDouble(i) * (cellW + gap)
                let p = fgSlantedCellPath(x: cx, y: nBarY, w: cellW, h: nBarH, slant: mWx(m, 3.2))
                let fill = dClamp(exactNos - toDouble(i), 0.0, 1.0)
                if fill > 0.04 {
                    let t = toDouble(i + 1) / toDouble(cells)
                    let segC = fgDesaturatePS(nosOpen ? mixColor(pal.seedViolet, pal.plasmaCyan, t) : pal.slateMuted, psFactor)
                    canvas.fillPath(path: p, color: withAlpha(segC, (0.36 + 0.64 * fill) * alpha))
                } else {
                    canvas.fillPath(path: p, color: rgba(255.0, 255.0, 255.0, 0.09 * alpha))
                }
            }
        } else {
            // Clean GPS / Non-Nitro tactical fallback: Peak Speed & Avg Speed
            fgDrawSeedCrystalIcon(
                canvas: canvas,
                cx: x0 + mPx(m, 6.0), cy: nosY, r: mPx(m, 5.2),
                color: fgDesaturatePS(accent, psFactor), highlight: false, alpha: alpha * 0.85, lineW: mLine(m, 1.0)
            )
            canvas.drawText(
                text: "极速 MAX",
                x: x0 + mPx(m, 16.0),
                y: nosY,
                size: mSp(m, 10.0),
                weight: DashFontWeight.bold,
                color: withAlpha(pal.textSub, 0.80 * alpha),
                align: DashTextAlign.left
            )
            canvas.drawText(
                text: "\(fmt1(dMax(0.0, s.maxSpeedKmh)))",
                x: x0 + usableW,
                y: nosY,
                size: mSp(m, 13.5),
                weight: DashFontWeight.heavy,
                color: withAlpha(fgDesaturatePS(pal.vfinGold, psFactor), 0.94 * alpha),
                align: DashTextAlign.right,
                monoDigits: true,
                skew: -0.08
            )
            let avgY = nosY + mHy(m, 16.0)
            canvas.drawText(
                text: "均速 AVG",
                x: x0 + mPx(m, 16.0),
                y: avgY,
                size: mSp(m, 10.0),
                weight: DashFontWeight.bold,
                color: withAlpha(pal.textSub, 0.72 * alpha),
                align: DashTextAlign.left
            )
            canvas.drawText(
                text: "\(fmt1(dMax(0.0, s.avgSpeedKmh)))",
                x: x0 + usableW,
                y: avgY,
                size: mSp(m, 13.0),
                weight: DashFontWeight.bold,
                color: withAlpha(pal.plasmaCyan, 0.90 * alpha),
                align: DashTextAlign.right,
                monoDigits: true,
                skew: -0.08
            )
        }
    }
}

// MARK: - HUD Module: Center Hero Speedometer (3-Digit Ghost + V-Fin Crown)

private func fgDrawHeroSpeedometer(
    canvas: DashCanvas,
    rect: DashRect,
    ctx: DashThemeContext,
    pal: FreedomPalette,
    accent: DashColor,
    eyeGlow: Double,
    overdriveMix: Double,
    psFactor: Double,
    alpha: Double,
    compactMode: Bool
) {
    if alpha <= 0.02 || rect.width < 80.0 || rect.height < 64.0 {
        return
    }
    let m = ctx.metrics
    let speedInt = iClamp(roundInt(dMax(0.0, ctx.s.speedKmh)), 0, 999)
    let speedStr = "\(speedInt)"
    let digits = strLen(speedStr)
    let leadZeros = digits == 1 ? "00" : (digits == 2 ? "0" : "")

    // V-Fin Crown + Twin Emerald Gundam Eyes perched cleanly above the speed readout
    let vfinScale = dMin(rect.width * 0.145, rect.height * (compactMode ? 0.14 : 0.165))
    let vfinY = rect.minY + vfinScale * 0.72 + mHy(m, 4.0)
    fgDrawVFinCrest(
        canvas: canvas,
        cx: rect.midX,
        cy: vfinY,
        scale: vfinScale,
        pal: pal,
        eyeGlow: eyeGlow,
        psFactor: psFactor,
        alpha: alpha,
        lineW: mLine(m, 1.4)
    )

    // Monolithic 3-digit skewed Speedometer (with translucent leading zero ghost like reference)
    let maxFontByH = rect.height * (compactMode ? 0.54 : 0.62)
    let maxFontByW = rect.width * 0.44
    let speedSize = dClamp(dMin(maxFontByH, maxFontByW), mSp(m, 44.0), mSp(m, 132.0))
    let speedY = rect.minY + rect.height * 0.56

    // Calculate approximate 3-digit visual width to align ghost "000" seamlessly with active digits
    let charAdv = speedSize * 0.60
    let rightAnchorX = rect.midX + charAdv * 1.50

    if strLen(leadZeros) > 0 {
        let ghostRightX = rightAnchorX - toDouble(digits) * charAdv
        canvas.drawText(
            text: leadZeros,
            x: ghostRightX,
            y: speedY,
            size: speedSize,
            weight: DashFontWeight.heavy,
            color: withAlpha(pal.armorWhite, (0.11 + 0.05 * overdriveMix) * alpha),
            align: DashTextAlign.right,
            monoDigits: true,
            skew: -0.16,
            kern: -1.5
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
        glowColor: withAlpha(coreGlow, (0.36 + 0.34 * overdriveMix) * alpha),
        skew: -0.16,
        kern: -1.5
    )

    // KM/H + 时速 tactical sub-badge
    let unitY = dMin(rect.maxY - mHy(m, 10.0), speedY + speedSize * 0.50 + mHy(m, 8.0))
    let unitSz = mSp(m, compactMode ? 12.5 : 14.5)
    canvas.drawText(
        text: "KM/H",
        x: rect.midX - mWx(m, 6.0),
        y: unitY,
        size: unitSz,
        weight: DashFontWeight.heavy,
        color: withAlpha(pal.armorWhite, 0.90 * alpha),
        align: DashTextAlign.right,
        kern: 1.2
    )
    canvas.drawText(
        text: "时速",
        x: rect.midX + mWx(m, 6.0),
        y: unitY,
        size: unitSz * 0.88,
        weight: DashFontWeight.bold,
        color: withAlpha(fgDesaturatePS(mixColor(pal.plasmaCyan, pal.vfinGold, overdriveMix), psFactor), 0.90 * alpha),
        align: DashTextAlign.left
    )
}

// MARK: - HUD Module: Power / G-Force Numeric Readout (Matches Output & Peak)

private func fgDrawPowerReadoutCompact(
    canvas: DashCanvas,
    rect: DashRect,
    ctx: DashThemeContext,
    pal: FreedomPalette,
    psFactor: Double,
    alpha: Double,
    align: DashTextAlign
) {
    if alpha <= 0.02 || rect.width < 60.0 {
        return
    }
    let m = ctx.metrics
    let s = ctx.s
    let hasP = ctx.signals.hasPower
    let ax = align == DashTextAlign.center ? rect.midX : (align == DashTextAlign.right ? rect.maxX : rect.minX)
    let valSz = dClamp(rect.height * 0.42, mSp(m, 18.0), mSp(m, 28.0))
    let centerY = rect.midY
    let topY = dMax(rect.minY + mHy(m, 6.0), centerY - valSz * 0.72 - mHy(m, 7.0))
    let botY = dMin(rect.maxY - mHy(m, 6.0), centerY + valSz * 0.68 + mHy(m, 7.0))

    if hasP {
        let w = s.vehiclePowerWatts ?? ctx.fx.lastValidPowerWatts
        let isReg = w < -40.0
        let kw = w / 1000.0
        let valStr = fmt1(kw)
        let peakKw = dMax(s.peakPowerWatts, dMax(0.0, w)) / 1000.0
        let valCol = fgDesaturatePS(
            isReg ? pal.sensorGreen : (ctx.fx.loadOutFrac >= 0.78 ? pal.wingRed : pal.armorWhite),
            psFactor
        )
        let tagCol = fgDesaturatePS(isReg ? pal.sensorGreen : pal.vfinGold, psFactor)

        canvas.drawText(
            text: isReg ? "动能回充 RECHARGE" : "推进输出 OUTPUT",
            x: ax,
            y: topY,
            size: mSp(m, 9.2),
            weight: DashFontWeight.bold,
            color: withAlpha(tagCol, 0.90 * alpha),
            align: align
        )
        canvas.drawText(
            text: "\(valStr) kW",
            x: ax,
            y: centerY,
            size: valSz,
            weight: DashFontWeight.heavy,
            color: withAlpha(valCol, 0.98 * alpha),
            align: align,
            monoDigits: true,
            glowColor: withAlpha(isReg ? pal.sensorGreen : pal.plasmaCyan, 0.34 * alpha),
            skew: -0.12
        )
        canvas.drawText(
            text: "峰值 \(fmt1(peakKw)) kW",
            x: ax,
            y: botY,
            size: mSp(m, 9.5),
            weight: DashFontWeight.bold,
            color: withAlpha(pal.textSub, 0.78 * alpha),
            align: align,
            monoDigits: true
        )
    } else {
        let g = s.longitudinalG
        let isBrk = g < -0.05
        let valStr = dAbs(g) < 0.03 ? "0.00" : fmtSigned2(g)
        let valCol = fgDesaturatePS(isBrk ? pal.sensorGreen : pal.armorWhite, psFactor)

        canvas.drawText(
            text: isBrk ? "姿态减速 G-BRK" : "纵向过载 G-ACC",
            x: ax,
            y: topY,
            size: mSp(m, 9.2),
            weight: DashFontWeight.bold,
            color: withAlpha(fgDesaturatePS(pal.plasmaCyan, psFactor), 0.90 * alpha),
            align: align
        )
        canvas.drawText(
            text: "\(valStr) G",
            x: ax,
            y: centerY,
            size: valSz * 0.94,
            weight: DashFontWeight.heavy,
            color: withAlpha(valCol, 0.98 * alpha),
            align: align,
            monoDigits: true,
            glowColor: withAlpha(pal.plasmaCyan, 0.32 * alpha),
            skew: -0.12
        )
        canvas.drawText(
            text: "峰值 \(fmt2(ctx.fx.gPeak)) G",
            x: ax,
            y: botY,
            size: mSp(m, 9.5),
            weight: DashFontWeight.bold,
            color: withAlpha(pal.textSub, 0.78 * alpha),
            align: align,
            monoDigits: true
        )
    }
}

// MARK: - HUD Module: Bottom Dock (Armor TPMS + PS-SYNC Dual Oscilloscope + ODO/Trip)

private func fgDrawTireMechaBadge(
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
    let boxH = mHy(m, 28.0)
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
    canvas.fillPath(path: boxPath, color: rgba(8.0, 16.0, 32.0, 0.78 * alpha))
    canvas.strokePath(path: boxPath, color: withAlpha(frameCol, 0.86 * alpha), lineWidth: mLine(m, 1.3))
    canvas.drawText(
        text: tag,
        x: boxRect.midX,
        y: boxRect.midY,
        size: mSp(m, 11.5),
        weight: DashFontWeight.heavy,
        color: withAlpha(frameCol, 0.96 * alpha),
        align: DashTextAlign.center
    )

    let tx = boxRect.maxX + mWx(m, 8.0)
    canvas.drawText(
        text: barStr,
        x: tx,
        y: cy - mHy(m, 6.5),
        size: mSp(m, 17.0),
        weight: DashFontWeight.heavy,
        color: withAlpha(warn ? pal.wingRed : pal.armorWhite, 0.96 * alpha),
        align: DashTextAlign.left,
        monoDigits: true,
        skew: -0.08
    )
    canvas.drawText(
        text: tmpStr,
        x: tx,
        y: cy + mHy(m, 9.5),
        size: mSp(m, 10.0),
        weight: DashFontWeight.bold,
        color: withAlpha(pal.textSub, 0.80 * alpha),
        align: DashTextAlign.left,
        monoDigits: true
    )
}

private func fgDrawPhaseShiftWaveMonitor(
    canvas: DashCanvas,
    rect: DashRect,
    ctx: DashThemeContext,
    pal: FreedomPalette,
    accent: DashColor,
    scanPhase: Double,
    animTime: Double,
    psFactor: Double,
    alpha: Double
) {
    if alpha <= 0.02 || rect.width < 70.0 || rect.height < 18.0 {
        return
    }
    let m = ctx.metrics
    let frameCol = fgDesaturatePS(accent, psFactor)
    let framePath = fgChamferRectPath(rect: rect, cut: mPx(m, 5.0))
    canvas.fillPath(path: framePath, color: rgba(4.0, 10.0, 24.0, 0.76 * alpha))
    canvas.strokePath(path: framePath, color: withAlpha(frameCol, 0.50 * alpha), lineWidth: mLine(m, 1.1))

    // Center horizon datum line
    canvas.drawLine(
        x1: rect.minX + mWx(m, 4.0), y1: rect.midY,
        x2: rect.maxX - mWx(m, 4.0), y2: rect.midY,
        color: rgba(255.0, 255.0, 255.0, 0.14 * alpha), width: 1.0
    )

    // Micro label
    canvas.drawText(
        text: "PS-SYNC",
        x: rect.minX + mWx(m, 6.0),
        y: rect.minY + mHy(m, 6.5),
        size: mSp(m, 8.2),
        weight: DashFontWeight.bold,
        color: withAlpha(frameCol, 0.80 * alpha),
        align: DashTextAlign.left
    )

    // Dual phase-shifted Freedom harmonic waves + live speed envelope
    let segs = 28
    let padX = mWx(m, 5.0)
    let xStart = rect.minX + padX
    let spanW = dMax(10.0, rect.width - padX * 2.0)
    let amp = rect.height * (0.20 + 0.16 * ctx.fx.speedFrac + 0.10 * ctx.fx.loadOutFrac)
    let wave1 = DashPath()
    let wave2 = DashPath()
    let hist = ctx.s.speedHistory
    let histCount = hist.count
    let maxSc = dMax(40.0, ctx.s.maxScaleKmh)

    for i in 0..<segs {
        let u = toDouble(i) / toDouble(segs - 1)
        let px = xStart + u * spanW
        let env: Double
        if histCount >= 4 {
            let hIdx = iClamp(floorInt(u * toDouble(histCount - 1)), 0, histCount - 1)
            env = 0.45 + 0.55 * dClamp(hist[hIdx] / maxSc, 0.0, 1.0)
        } else {
            env = 0.72
        }
        let y1 = rect.midY + dSin(u * DASH_PI * 4.0 - animTime * 4.2) * amp * env
        let y2 = rect.midY + dCos(u * DASH_PI * 3.4 - animTime * 3.1 + 0.9) * amp * 0.78 * env
        if i == 0 {
            wave1.moveTo(px, y1)
            wave2.moveTo(px, y2)
        } else {
            wave1.lineTo(px, y1)
            wave2.lineTo(px, y2)
        }
    }
    canvas.strokePath(path: wave2, color: withAlpha(fgDesaturatePS(pal.vfinGold, psFactor), 0.74 * alpha), lineWidth: mLine(m, 1.1))
    canvas.strokePath(path: wave1, color: withAlpha(fgDesaturatePS(pal.plasmaCyan, psFactor), 0.92 * alpha), lineWidth: mLine(m, 1.4))

    // Optical vertical scan cursor
    let curX = xStart + scanPhase * spanW
    canvas.drawLine(
        x1: curX, y1: rect.minY + 2.0, x2: curX, y2: rect.maxY - 2.0,
        color: withAlpha(pal.armorWhite, 0.72 * alpha), width: mLine(m, 1.1)
    )
}

private func fgDrawBottomDeck(
    canvas: DashCanvas,
    rect: DashRect,
    ctx: DashThemeContext,
    pal: FreedomPalette,
    accent: DashColor,
    fx: FreedomFXState,
    psFactor: Double,
    alpha: Double
) {
    if alpha <= 0.02 || rect.width < 120.0 || rect.height < 28.0 {
        return
    }
    let m = ctx.metrics
    let s = ctx.s
    let cy = rect.midY

    // Left Zone: Armor TPMS badges (or clean GPS fallback Max/Avg when no TPMS)
    if ctx.fx.tireMix > 0.05 {
        let t = ctx.effectiveTires
        let tAlpha = alpha * dClamp(ctx.fx.tireMix, 0.0, 1.0)
        fgDrawTireMechaBadge(
            canvas: canvas, x: rect.minX, cy: cy, tag: "前",
            bar: t.frontPressureBar, tempC: t.frontTemperatureC,
            pal: pal, psFactor: psFactor, alpha: tAlpha, m: m
        )
        fgDrawTireMechaBadge(
            canvas: canvas, x: rect.minX + mWx(m, 108.0), cy: cy, tag: "后",
            bar: t.rearPressureBar, tempC: t.rearTemperatureC,
            pal: pal, psFactor: psFactor, alpha: tAlpha, m: m
        )
    } else {
        // Fallback telemetry: Max Speed & Heading
        let slot1 = resolveMetricSlot(blePrimary: MetricKind.maxSpeed, gpsFallback: MetricKind.maxSpeed, ctx: ctx, pal: fgToDashPalette(pal, accent: accent))
        let slot2 = resolveMetricSlot(blePrimary: MetricKind.compassHeading, gpsFallback: MetricKind.compassHeading, ctx: ctx, pal: fgToDashPalette(pal, accent: accent))
        canvas.drawText(
            text: slot1.label, x: rect.minX, y: cy - mHy(m, 8.0),
            size: mSp(m, 9.2), weight: DashFontWeight.bold, color: withAlpha(pal.textSub, 0.78 * alpha), align: DashTextAlign.left
        )
        canvas.drawText(
            text: "\(slot1.value) \(slot1.unit)", x: rect.minX, y: cy + mHy(m, 7.0),
            size: mSp(m, 13.0), weight: DashFontWeight.heavy, color: withAlpha(fgDesaturatePS(pal.vfinGold, psFactor), 0.94 * alpha), align: DashTextAlign.left, monoDigits: true
        )
        let x2 = rect.minX + mWx(m, 108.0)
        canvas.drawText(
            text: slot2.label, x: x2, y: cy - mHy(m, 8.0),
            size: mSp(m, 9.2), weight: DashFontWeight.bold, color: withAlpha(pal.textSub, 0.78 * alpha), align: DashTextAlign.left
        )
        canvas.drawText(
            text: slot2.value, x: x2, y: cy + mHy(m, 7.0),
            size: mSp(m, 13.0), weight: DashFontWeight.heavy, color: withAlpha(fgDesaturatePS(pal.plasmaCyan, psFactor), 0.94 * alpha), align: DashTextAlign.left, monoDigits: true
        )
    }

    // Center Zone: PS-SYNC Dual Oscilloscope (matches EVA video's iconic bottom waveform!)
    let waveW = dClamp(rect.width * 0.28, mWx(m, 120.0), mWx(m, 236.0))
    let waveH = dClamp(rect.height * 0.76, mHy(m, 24.0), mHy(m, 38.0))
    let waveRect = DashRect(x: rect.midX - waveW * 0.5, y: cy - waveH * 0.5, width: waveW, height: waveH)
    fgDrawPhaseShiftWaveMonitor(
        canvas: canvas, rect: waveRect, ctx: ctx, pal: pal, accent: accent,
        scanPhase: fx.scanPhase, animTime: fx.animTime, psFactor: psFactor, alpha: alpha
    )

    // Right Zone: Trip Distance + Duration (compact-screen safe!)
    let tripKm = fmt1(dMax(0.0, s.displayedTripDistanceKm))
    let isCompact = m.isCompactScreen || rect.width < 520.0
    if !isCompact {
        canvas.drawText(
            text: "TRIP",
            x: rect.maxX - mWx(m, 114.0),
            y: cy - mHy(m, 5.0),
            size: mSp(m, 9.5),
            weight: DashFontWeight.heavy,
            color: withAlpha(fgDesaturatePS(pal.vfinGold, psFactor), 0.84 * alpha),
            align: DashTextAlign.right
        )
    }
    canvas.drawText(
        text: isCompact ? "TRIP \(tripKm)km" : "\(tripKm) km",
        x: rect.maxX,
        y: cy - mHy(m, 6.0),
        size: mSp(m, isCompact ? 13.0 : 15.5),
        weight: DashFontWeight.heavy,
        color: withAlpha(pal.armorWhite, 0.96 * alpha),
        align: DashTextAlign.right,
        monoDigits: true,
        skew: -0.08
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
        size: mSp(m, 9.5),
        weight: DashFontWeight.bold,
        color: withAlpha(pal.textSub, 0.78 * alpha),
        align: DashTextAlign.right,
        monoDigits: true
    )
}

// MARK: - Tactical Header Rail (Fits Cleanly Inside workRect Without Colliding With Keepouts)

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
    if alpha <= 0.02 || rect.width < 120.0 || rect.height < 14.0 {
        return
    }
    let m = ctx.metrics
    let s = ctx.s
    let cy = rect.midY
    let info = sourceIndicator(s: s, darkStyle: true)

    // Left: Clock + ZAFT Comm Radar + Designator (adapt gracefully to narrow header when Nav is mounted)
    let showLeftCluster = rect.width >= 300.0
    if showLeftCluster {
        canvas.drawText(
            text: snapshotClockText(s),
            x: rect.minX + mWx(m, 4.0),
            y: cy,
            size: mSp(m, 12.2),
            weight: DashFontWeight.heavy,
            color: withAlpha(fgDesaturatePS(pal.vfinGold, psFactor), 0.94 * alpha),
            align: DashTextAlign.left,
            monoDigits: true,
            skew: -0.08
        )
        let bars = s.bleConnected ? 4 : (s.hasGPSFix ? 3 : (s.isSimulated ? 4 : 1))
        fgDrawCommRadarIcon(
            canvas: canvas,
            x: rect.minX + mWx(m, 52.0),
            cy: cy,
            h: mHy(m, 11.5),
            color: fgDesaturatePS(info.color, psFactor),
            activeBars: bars,
            alpha: alpha
        )
        if rect.width >= 440.0 {
            canvas.drawText(
                text: "ZGMF-X10A",
                x: rect.minX + mWx(m, 76.0),
                y: cy,
                size: mSp(m, 10.0),
                weight: DashFontWeight.heavy,
                color: withAlpha(pal.plasmaCyan, 0.84 * alpha),
                align: DashTextAlign.left,
                kern: 0.9
            )
        }
    }

    // Center: Iconic Trapezoid READY / PS STANDBY Badge
    let badgeW = dClamp(rect.width * (showLeftCluster ? 0.30 : 0.48), mWx(m, 108.0), mWx(m, 152.0))
    let badgeH = dClamp(rect.height * 0.82, mHy(m, 15.0), mHy(m, 22.0))
    let badgeCx = showLeftCluster ? rect.midX : (rect.minX + badgeW * 0.5 + mWx(m, 6.0))
    let badgeRect = DashRect(x: badgeCx - badgeW * 0.5, y: cy - badgeH * 0.5, width: badgeW, height: badgeH)
    let badgePath = fgTrapezoidPath(rect: badgeRect, topInset: badgeH * 0.30)
    let badgeCol = isStandby
        ? rgba(255.0, 178.0, 42.0)
        : fgDesaturatePS(mixColor(pal.sensorGreen, domain.primary, 0.28), psFactor)
    canvas.fillPath(path: badgePath, color: withAlpha(badgeCol, (isStandby ? 0.24 : 0.90) * alpha))
    canvas.strokePath(path: badgePath, color: withAlpha(badgeCol, 0.95 * alpha), lineWidth: mLine(m, 1.3))
    let readyLabel = isStandby ? "STANDBY" : (badgeW < mWx(m, 120.0) ? "PS READY" : "PS ON · READY")
    canvas.drawText(
        text: readyLabel,
        x: badgeRect.midX,
        y: badgeRect.midY,
        size: mSp(m, 10.0),
        weight: DashFontWeight.heavy,
        color: withAlpha(isStandby ? badgeCol : rgba(4.0, 10.0, 20.0), 0.96 * alpha),
        align: DashTextAlign.center,
        kern: 0.7
    )

    // Right: Weather temp or live signal badge
    let rightText: String
    if let tempC = s.weather.temperatureC {
        rightText = "\(fmt0(tempC))°C · \(info.label)"
    } else {
        rightText = info.label
    }
    canvas.drawText(
        text: rightText,
        x: rect.maxX - mWx(m, 6.0),
        y: cy,
        size: mSp(m, 10.2),
        weight: DashFontWeight.bold,
        color: withAlpha(pal.textSub, 0.86 * alpha),
        align: DashTextAlign.right,
        monoDigits: true
    )
}

// MARK: - Overlay 1: Gear Shift Tactical Cut-In Window (Mode Shift)

private func fgDrawGearShiftCutIn(
    canvas: DashCanvas,
    safeRect: DashRect,
    ctx: DashThemeContext,
    pal: FreedomPalette
) {
    let elapsed = ctx.fx.gearShiftElapsedSec
    if !ctx.signals.hasVehicleGear || elapsed < 0.0 || elapsed >= 1.14 {
        return
    }
    let m = ctx.metrics
    let enterT = fgEaseOutQuart(dClamp(elapsed / 0.16, 0.0, 1.0))
    let exitT = elapsed > 0.84 ? (1.0 - smoothstep((elapsed - 0.84) / 0.30)) : 1.0
    let alpha = dClamp(enterT * exitT, 0.0, 1.0)
    if alpha <= 0.01 {
        return
    }

    let nextDomain = fgResolveModeDomain(label: ctx.fx.activeGearLabel, speedKmh: ctx.s.speedKmh, hasGear: true)
    let prevLabel = strLen(ctx.fx.previousGearLabel) > 0 ? ctx.fx.previousGearLabel : ctx.fx.activeGearLabel
    let prevDomain = fgResolveModeDomain(label: prevLabel, speedKmh: ctx.s.speedKmh, hasGear: true)
    let dirTag = ctx.fx.gearShiftDirection >= 0 ? "MODE UP" : "MODE DOWN"

    let boxW = dClamp(safeRect.width * 0.72, mWx(m, 260.0), mWx(m, 440.0))
    let boxH = dClamp(safeRect.height * 0.42, mHy(m, 118.0), mHy(m, 162.0))
    let slideY = (1.0 - enterT) * mHy(m, 14.0)
    let box = DashRect(x: safeRect.midX - boxW * 0.5, y: safeRect.midY - boxH * 0.5 + slideY, width: boxW, height: boxH)

    // Chamfered Gundam tactical cut-in frame
    let framePath = fgChamferRectPath(rect: box, cut: mPx(m, 12.0))
    canvas.fillPath(path: framePath, color: rgba(4.0, 9.0, 22.0, 0.94 * alpha))
    canvas.strokePath(path: framePath, color: withAlpha(nextDomain.primary, 0.95 * alpha), lineWidth: mLine(m, 2.2))

    // Top colored title bar with mecha diagonal stripes on right
    let headH = mHy(m, 24.0)
    let headRect = DashRect(x: box.minX + 2.0, y: box.minY + 2.0, width: box.width - 4.0, height: headH)
    canvas.save()
    canvas.clipPath(path: framePath)
    canvas.fillRect(rect: headRect, color: withAlpha(nextDomain.primary, 0.92 * alpha))
    for i in 0..<6 {
        let sx = headRect.maxX - mWx(m, 18.0) - toDouble(i) * mWx(m, 13.0)
        let stripe = fgSlantedCellPath(x: sx, y: headRect.minY, w: mWx(m, 6.0), h: headH, slant: mWx(m, 7.0))
        canvas.fillPath(path: stripe, color: rgba(4.0, 9.0, 22.0, 0.85 * alpha))
    }
    canvas.restore()

    canvas.drawText(
        text: "战术切档  \(dirTag) — \(prevDomain.code) → \(nextDomain.code)",
        x: box.minX + mWx(m, 14.0),
        y: headRect.midY,
        size: mSp(m, 11.2),
        weight: DashFontWeight.heavy,
        color: rgba(4.0, 9.0, 20.0, 0.98 * alpha),
        align: DashTextAlign.left,
        monoDigits: true
    )

    // Left: Colossal skewed gear letter
    let bodyTop = headRect.maxY + mHy(m, 6.0)
    let bodyMidY = (bodyTop + box.maxY) * 0.5
    let isWideGlyph = strLen(nextDomain.key) >= 2
    canvas.drawText(
        text: nextDomain.key,
        x: box.minX + box.width * 0.16,
        y: bodyMidY + mHy(m, 2.0),
        size: mSp(m, isWideGlyph ? 44.0 : 62.0),
        weight: DashFontWeight.heavy,
        color: withAlpha(nextDomain.primary, 0.98 * alpha),
        align: DashTextAlign.center,
        monoDigits: true,
        glowColor: withAlpha(nextDomain.primary, 0.52 * alpha),
        skew: -0.15
    )

    // Middle: Mode Chinese Name + English Subtitle
    canvas.drawText(
        text: nextDomain.chineseTag,
        x: box.minX + box.width * 0.30,
        y: bodyMidY - mHy(m, 10.0),
        size: mSp(m, 30.0),
        weight: DashFontWeight.heavy,
        color: withAlpha(pal.armorWhite, 0.98 * alpha),
        align: DashTextAlign.left,
        glowColor: withAlpha(nextDomain.secondary, 0.32 * alpha)
    )
    canvas.drawText(
        text: "MODE · \(nextDomain.englishTag)",
        x: box.minX + box.width * 0.30,
        y: bodyMidY + mHy(m, 20.0),
        size: mSp(m, 12.0),
        weight: DashFontWeight.heavy,
        color: withAlpha(nextDomain.secondary, 0.94 * alpha),
        align: DashTextAlign.left,
        kern: 1.5
    )

    // Right column: Old -> New & PS SYNC progress bar
    let rx = box.minX + box.width * 0.67
    let syncPct = iClamp(roundInt(dClamp(elapsed / 0.68, 0.25, 1.0) * 100.0), 25, 100)
    canvas.drawText(
        text: "旧档  \(prevDomain.key)  \(prevDomain.chineseTag)",
        x: rx, y: bodyTop + mHy(m, 16.0),
        size: mSp(m, 10.5), weight: DashFontWeight.bold,
        color: withAlpha(pal.slateMuted, 0.88 * alpha), align: DashTextAlign.left
    )
    canvas.drawText(
        text: "新档  \(nextDomain.key)  \(nextDomain.chineseTag)",
        x: rx, y: bodyTop + mHy(m, 34.0),
        size: mSp(m, 10.8), weight: DashFontWeight.heavy,
        color: withAlpha(pal.armorWhite, 0.96 * alpha), align: DashTextAlign.left
    )
    canvas.drawText(
        text: "PS 同步  \(syncPct)%",
        x: rx, y: bodyTop + mHy(m, 52.0),
        size: mSp(m, 10.2), weight: DashFontWeight.bold,
        color: withAlpha(nextDomain.secondary, 0.94 * alpha), align: DashTextAlign.left, monoDigits: true
    )

    let pBarW = dMax(40.0, box.maxX - rx - mWx(m, 14.0))
    let pBarH = mHy(m, 8.0)
    let pBarY = box.maxY - mHy(m, 18.0)
    let track = DashRect(x: rx, y: pBarY, width: pBarW, height: pBarH)
    canvas.fillRect(rect: track, color: withAlpha(nextDomain.primary, 0.18 * alpha))
    let fillRect = DashRect(x: rx, y: pBarY, width: pBarW * (toDouble(syncPct) / 100.0), height: pBarH)
    canvas.fillRect(rect: fillRect, color: withAlpha(nextDomain.primary, 0.94 * alpha))
    canvas.strokePath(path: fgChamferRectPath(rect: track, cut: 2.0), color: withAlpha(nextDomain.primary, 0.72 * alpha), lineWidth: 1.0)
}

// MARK: - Overlay 2: Full Burst Overdrive Layer (Multi-Lock + Reverse-Scrolling Ribbons)

private func fgDrawFullBurstOverlay(
    canvas: DashCanvas,
    workRect: DashRect,
    upperFreeRect: DashRect,
    heroRect: DashRect,
    fx: FreedomFXState,
    pal: FreedomPalette,
    m: DashScaleMetrics
) {
    let ov = dClamp(fx.overdriveMix, 0.0, 1.0)
    if ov <= 0.02 {
        return
    }
    let ribH = dClamp(workRect.height * 0.070, mHy(m, 20.0), mHy(m, 28.0))
    let topRib = DashRect(x: upperFreeRect.minX, y: workRect.minY, width: upperFreeRect.width, height: ribH)
    let botRib = DashRect(x: workRect.minX, y: workRect.maxY - ribH, width: workRect.width, height: ribH)

    fgDrawTacticalAlertRibbon(
        canvas: canvas, rect: topRib,
        label: "WARNING // FULL BURST // 核能输出极限 // HiMAT",
        scrollPhase: fx.scrollPhase, direction: -1.0,
        bgCol: rgba(24.0, 6.0, 10.0), stripeCol: pal.vfinGold, textCol: pal.vfinGold,
        alpha: ov * 0.94, m: m
    )
    fgDrawTacticalAlertRibbon(
        canvas: canvas, rect: botRib,
        label: "MULTI LOCK-ON // ZGMF-X10A // 全弹发射警戒",
        scrollPhase: fx.scrollPhase, direction: 1.0,
        bgCol: rgba(24.0, 6.0, 10.0), stripeCol: pal.wingRed, textCol: pal.armorWhite,
        alpha: ov * 0.94, m: m
    )

    // Peripheral Multi-Lock-On diamond reticles flanking the hero speed (labels stay strictly inside safe bounds!)
    let rLock = mPx(m, 16.0)
    let fSz = mSp(m, 8.8)
    let lw = mLine(m, 1.4)
    fgDrawMultiLockReticle(
        canvas: canvas,
        cx: heroRect.minX + mWx(m, 24.0), cy: heroRect.minY + heroRect.height * 0.28,
        r: rLock, phase: fx.lockPhase, label: "L-01", labelLeft: false,
        color: pal.vfinGold, alpha: ov * 0.88, lineW: lw, fontSz: fSz
    )
    fgDrawMultiLockReticle(
        canvas: canvas,
        cx: heroRect.maxX - mWx(m, 26.0), cy: heroRect.minY + heroRect.height * 0.28,
        r: rLock, phase: dRem(fx.lockPhase + 0.35, 1.0), label: "L-02", labelLeft: true,
        color: pal.wingRed, alpha: ov * 0.88, lineW: lw, fontSz: fSz
    )
    fgDrawMultiLockReticle(
        canvas: canvas,
        cx: heroRect.minX + mWx(m, 32.0), cy: heroRect.maxY - heroRect.height * 0.22,
        r: rLock * 0.84, phase: dRem(fx.lockPhase + 0.62, 1.0), label: "L-03", labelLeft: false,
        color: pal.plasmaCyan, alpha: ov * 0.78, lineW: lw, fontSz: fSz
    )
    fgDrawMultiLockReticle(
        canvas: canvas,
        cx: heroRect.maxX - mWx(m, 32.0), cy: heroRect.maxY - heroRect.height * 0.22,
        r: rLock * 0.84, phase: dRem(fx.lockPhase + 0.82, 1.0), label: "L-04", labelLeft: true,
        color: pal.vfinGold, alpha: ov * 0.78, lineW: lw, fontSz: fSz
    )
}

// MARK: - Overlay 3: PS Armor Standby Lock & Wake Sync Bar

private func fgDrawStandbyAndSyncOverlay(
    canvas: DashCanvas,
    workRect: DashRect,
    heroRect: DashRect,
    fx: FreedomFXState,
    pal: FreedomPalette,
    m: DashScaleMetrics
) {
    // 1. Standby Lock Banner (when vehicleMainPowerOn == false)
    if fx.standbyMix > 0.02 {
        let a = dClamp(fx.standbyMix, 0.0, 1.0)
        let ribbonH = mHy(m, 26.0)
        let ribbonRect = DashRect(x: workRect.minX, y: heroRect.midY - ribbonH * 0.5, width: workRect.width, height: ribbonH)
        fgDrawTacticalAlertRibbon(
            canvas: canvas, rect: ribbonRect,
            label: "PHASE SHIFT DOWN // STANDBY LOCK",
            scrollPhase: fx.scrollPhase * 0.35, direction: 1.0,
            bgCol: rgba(14.0, 18.0, 26.0), stripeCol: pal.vfinGold, textCol: pal.vfinGold,
            alpha: a * 0.85, m: m
        )

        let cardW = dClamp(heroRect.width * 0.78, mWx(m, 224.0), mWx(m, 336.0))
        let cardH = mHy(m, 88.0)
        let card = DashRect(x: heroRect.midX - cardW * 0.5, y: heroRect.midY - cardH * 0.5, width: cardW, height: cardH)
        let cPath = fgChamferRectPath(rect: card, cut: mPx(m, 10.0))
        canvas.fillPath(path: cPath, color: rgba(6.0, 10.0, 18.0, 0.94 * a))
        canvas.strokePath(path: cPath, color: withAlpha(pal.vfinGold, 0.95 * a), lineWidth: mLine(m, 2.0))

        canvas.drawText(
            text: "PS 装甲待機锁定",
            x: card.midX, y: card.midY - mHy(m, 10.0),
            size: mSp(m, 24.0), weight: DashFontWeight.heavy,
            color: withAlpha(pal.vfinGold, 0.98 * a), align: DashTextAlign.center
        )
        canvas.drawText(
            text: "PS ARMOR STANDBY · 动力停止",
            x: card.midX, y: card.midY + mHy(m, 16.0),
            size: mSp(m, 10.5), weight: DashFontWeight.bold,
            color: withAlpha(pal.textSub, 0.90 * a), align: DashTextAlign.center, kern: 0.9
        )
    }

    // 2. Wake / Launch Phase Shift Sync Bar (echoes EVA SYNC RATIO 41% -> 100%)
    if fx.syncBannerElapsed >= 0.0 && fx.syncBannerElapsed < 1.35 && fx.standbyMix < 0.25 {
        let t = fx.syncBannerElapsed
        let enterA = fgEaseOutCubic(dClamp(t / 0.16, 0.0, 1.0))
        let exitA = t > 0.95 ? (1.0 - smoothstep((t - 0.95) / 0.40)) : 1.0
        let a = dClamp(enterA * exitA, 0.0, 1.0)
        if a > 0.02 {
            let syncFrac = fgEaseOutQuart(dClamp(t / 0.80, 0.0, 1.0))
            let syncPct = dLerp(38.4, 100.0, syncFrac)
            let stripH = mHy(m, 44.0)
            let strip = DashRect(x: workRect.minX, y: workRect.maxY - mHy(m, 96.0), width: workRect.width, height: stripH)
            canvas.fillRect(rect: strip, color: rgba(4.0, 12.0, 26.0, 0.92 * a))
            canvas.drawLine(x1: strip.minX, y1: strip.minY, x2: strip.maxX, y2: strip.minY, color: withAlpha(pal.sensorGreen, 0.92 * a), width: mLine(m, 1.8))
            canvas.drawLine(x1: strip.minX, y1: strip.maxY, x2: strip.maxX, y2: strip.maxY, color: withAlpha(pal.plasmaCyan, 0.85 * a), width: mLine(m, 1.8))

            canvas.drawText(
                text: "相转移同步",
                x: strip.minX + mWx(m, 24.0), y: strip.midY - mHy(m, 4.0),
                size: mSp(m, 18.0), weight: DashFontWeight.heavy,
                color: withAlpha(pal.sensorGreen, 0.98 * a), align: DashTextAlign.left
            )
            canvas.drawText(
                text: "PHASE SHIFT SYNC",
                x: strip.minX + mWx(m, 24.0), y: strip.midY + mHy(m, 12.0),
                size: mSp(m, 8.8), weight: DashFontWeight.bold,
                color: withAlpha(pal.plasmaCyan, 0.82 * a), align: DashTextAlign.left, kern: 0.9
            )
            canvas.drawText(
                text: "\(fmt1(syncPct))%",
                x: strip.minX + strip.width * 0.42, y: strip.midY,
                size: mSp(m, 24.0), weight: DashFontWeight.heavy,
                color: withAlpha(pal.armorWhite, 0.98 * a), align: DashTextAlign.center, monoDigits: true, skew: -0.10
            )
            let barX = strip.minX + strip.width * 0.56
            let barW = dMax(40.0, strip.maxX - barX - mWx(m, 24.0))
            let barH = mHy(m, 10.0)
            let barRect = DashRect(x: barX, y: strip.midY - barH * 0.5, width: barW, height: barH)
            canvas.fillRect(rect: barRect, color: withAlpha(pal.sensorGreen, 0.16 * a))
            canvas.fillRect(rect: DashRect(x: barX, y: barRect.minY, width: barW * syncFrac, height: barH), color: withAlpha(pal.sensorGreen, 0.94 * a))
            canvas.strokePath(path: fgChamferRectPath(rect: barRect, cut: 2.0), color: withAlpha(pal.sensorGreen, 0.82 * a), lineWidth: 1.0)
        }
    }

    // 3. Non-blocking Phase Shift Armor Sweep (when switching to theme mid-ride at speed)
    if fx.psSweepElapsed >= 0.0 && fx.psSweepElapsed < 0.62 {
        let p = fgEaseOutCubic(fx.psSweepElapsed / 0.58)
        let sweepX = workRect.minX + workRect.width * p
        let fade = 1.0 - smoothstep((fx.psSweepElapsed - 0.30) / 0.32)
        let bandW = mWx(m, 48.0)
        let band = DashRect(x: sweepX - bandW, y: workRect.minY, width: bandW * 2.0, height: workRect.height)
        canvas.fillLinearGradient(
            rect: band, x1: band.minX, y1: band.midY, x2: band.maxX, y2: band.midY,
            colors: [
                withAlpha(pal.plasmaCyan, 0.0),
                withAlpha(pal.plasmaCyan, 0.42 * fade),
                withAlpha(pal.armorWhite, 0.72 * fade),
                withAlpha(pal.royalBlue, 0.0)
            ],
            locations: [0.0, 0.45, 0.52, 1.0]
        )
    }
}

// MARK: - Overlay 4: Iconic ZAFT OS "G.U.N.D.A.M. Complex" Boot Sequence

private func fgDrawZaftBootOverlay(
    canvas: DashCanvas,
    workRect: DashRect,
    sp: DashScreenProfile,
    m: DashScaleMetrics,
    pal: FreedomPalette,
    bootSec: Double
) {
    if bootSec < 0.0 || bootSec >= 2.48 {
        return
    }
    let fadeOut = bootSec > 2.15 ? (1.0 - smoothstep((bootSec - 2.15) / 0.33)) : 1.0
    if fadeOut <= 0.01 {
        return
    }

    // Full cockpit terminal dark backdrop (clipped to keepouts by caller)
    canvas.fillRect(rect: workRect, color: rgba(3.0, 7.0, 16.0, 0.98 * fadeOut))

    // Subtle ZAFT optical coordinate grid
    let gridStep = mPx(m, 42.0)
    let vCount = iMin(28, ceilInt(workRect.width / dMax(16.0, gridStep)))
    let hCount = iMin(16, ceilInt(workRect.height / dMax(16.0, gridStep)))
    for i in 0...vCount {
        let gx = workRect.minX + toDouble(i) * gridStep
        canvas.drawLine(x1: gx, y1: workRect.minY, x2: gx, y2: workRect.maxY, color: rgba(42.0, 178.0, 255.0, 0.06 * fadeOut), width: 1.0)
    }
    for j in 0...hCount {
        let gy = workRect.minY + toDouble(j) * gridStep
        canvas.drawLine(x1: workRect.minX, y1: gy, x2: workRect.maxX, y2: gy, color: rgba(42.0, 178.0, 255.0, 0.06 * fadeOut), width: 1.0)
    }

    if bootSec < 1.65 {
        // STAGE A (0.00 .. 1.65s): Classic ZAFT G.U.N.D.A.M. Complex OS Boot Terminal + 3-Core Reactor Approval
        let leftX = workRect.minX + mWx(m, 26.0)
        let topY = workRect.minY + mHy(m, 26.0)

        // Header line with ZAFT emblem
        fgDrawZaftEmblem(
            canvas: canvas,
            cx: leftX + mPx(m, 14.0), cy: topY, size: mPx(m, 11.0),
            color: pal.plasmaCyan, alpha: fadeOut, lineW: mLine(m, 1.3)
        )
        canvas.drawText(
            text: "ZAFT INTEGRATED OS  //  ZGMF-X10A FREEDOM",
            x: leftX + mWx(m, 34.0), y: topY - mHy(m, 4.0),
            size: mSp(m, 13.0), weight: DashFontWeight.heavy,
            color: withAlpha(pal.plasmaCyan, 0.96 * fadeOut), align: DashTextAlign.left, kern: 1.1
        )
        canvas.drawText(
            text: "BOOT SEQUENCE  ······  N-JAMMER CANCELLER INIT",
            x: leftX + mWx(m, 34.0), y: topY + mHy(m, 13.0),
            size: mSp(m, 9.8), weight: DashFontWeight.bold,
            color: withAlpha(pal.vfinGold, 0.88 * fadeOut), align: DashTextAlign.left, monoDigits: true
        )

        // Classic G.U.N.D.A.M. Complex Acronym Lines unlocking sequentially!
        let initials = ["G", "U", "N", "D", "A", "M", "C"]
        let words = [
            "eneration",
            "nsubdued",
            "uclear",
            "rive",
            "ssault",
            "odule",
            "omplex OS"
        ]
        let statuses = [
            "VCU 主控 .......... OK",
            "反中子干扰器 ....... ACTIVE",
            "BMS 核能电池 ....... ONLINE",
            "MCU 推进系统 ....... OK",
            "MULTI LOCK-ON ...... STANDBY",
            "TPMS / GPS ......... LOCKED",
            "PS ARMOR ........... ENGAGE"
        ]

        let rowStep = dClamp((workRect.height - mHy(m, 92.0)) / 7.2, mHy(m, 22.0), mHy(m, 42.0))
        let listStartY = topY + mHy(m, 44.0)
        let lockedCount = iClamp(floorInt(bootSec / 0.19) + 1, 1, 7)

        for idx in 0..<7 {
            if idx >= lockedCount {
                break
            }
            let ry = listStartY + toDouble(idx) * rowStep
            let isNewest = (idx == lockedCount - 1)
            let isComplex = (idx == 6)
            let initCol = isComplex ? pal.plasmaCyan : pal.vfinGold
            let rowAlpha = fadeOut * (isNewest ? dClamp((bootSec - toDouble(idx) * 0.19) / 0.12, 0.35, 1.0) : 1.0)

            // Iconic highlighted G.U.N.D.A.M. initial letter!
            canvas.drawText(
                text: initials[idx],
                x: leftX + mWx(m, 2.0), y: ry,
                size: mSp(m, 22.0), weight: DashFontWeight.heavy,
                color: withAlpha(initCol, 0.98 * rowAlpha), align: DashTextAlign.left,
                glowColor: withAlpha(initCol, 0.52 * rowAlpha)
            )
            canvas.drawText(
                text: words[idx],
                x: leftX + mWx(m, idx == 5 ? 25.0 : 21.0), y: ry + mHy(m, 2.0),
                size: mSp(m, 14.0), weight: DashFontWeight.bold,
                color: withAlpha(pal.armorWhite, 0.90 * rowAlpha), align: DashTextAlign.left
            )
            if workRect.width >= 440.0 {
                let stX = leftX + dMin(workRect.width * 0.36, mWx(m, 195.0))
                let stCol = idx == 1 || idx == 6 ? pal.sensorGreen : pal.textSub
                canvas.drawText(
                    text: statuses[idx],
                    x: stX, y: ry + mHy(m, 2.0),
                    size: mSp(m, 11.0), weight: DashFontWeight.bold,
                    color: withAlpha(stCol, 0.90 * rowAlpha), align: DashTextAlign.left, monoDigits: true
                )
            }
        }

        // Right-Side N-Jammer Canceller 3-Core Approval Hexagons (placed strictly clear of Top-Right keepout!)
        let hasTopRightKeepout = (sp.floatingAnchor == KeepoutAnchor.topRight && sp.floatingKeepout != nil)
        let coreCx = hasTopRightKeepout ? (workRect.maxX - mWx(m, 145.0)) : (workRect.maxX - mWx(m, 148.0))
        let coreCy = hasTopRightKeepout ? (workRect.maxY - mHy(m, 108.0)) : (workRect.midY + mHy(m, 16.0))
        let hexR = mPx(m, hasTopRightKeepout ? 32.0 : 40.0)
        let coreSpreadX = hexR * 1.12
        let coreSpreadY = hexR * 0.95

        canvas.drawText(
            text: "核动力三核承认  TRI-CORE CHECK",
            x: coreCx, y: coreCy - hexR * 1.95,
            size: mSp(m, 10.0), weight: DashFontWeight.heavy,
            color: withAlpha(pal.vfinGold, 0.92 * fadeOut), align: DashTextAlign.center
        )

        let c1Ok = bootSec >= 0.48
        let c2Ok = bootSec >= 0.92
        let c3Ok = bootSec >= 1.30
        fgDrawBootCoreHex(canvas: canvas, cx: coreCx - coreSpreadX, cy: coreCy - coreSpreadY * 0.55, r: hexR, title: "NJC-01", stateText: c1Ok ? "承認" : "自检中", approved: c1Ok, pal: pal, alpha: fadeOut, m: m)
        fgDrawBootCoreHex(canvas: canvas, cx: coreCx + coreSpreadX, cy: coreCy - coreSpreadY * 0.55, r: hexR, title: "PS-02", stateText: c2Ok ? "承認" : "自检中", approved: c2Ok, pal: pal, alpha: fadeOut, m: m)
        fgDrawBootCoreHex(canvas: canvas, cx: coreCx, cy: coreCy + coreSpreadY * 0.92, r: hexR, title: "OS-03", stateText: c3Ok ? "承認" : "自检中", approved: c3Ok, pal: pal, alpha: fadeOut, m: m)

        // Bottom boot progress bar + G.U.N.D.A.M. banner
        let pFrac = dClamp(bootSec / 1.55, 0.0, 1.0)
        let bRect = DashRect(x: leftX, y: workRect.maxY - mHy(m, 22.0), width: workRect.width - mWx(m, 52.0), height: mHy(m, 6.0))
        canvas.fillRect(rect: bRect, color: rgba(42.0, 178.0, 255.0, 0.16 * fadeOut))
        canvas.fillRect(rect: DashRect(x: bRect.minX, y: bRect.minY, width: bRect.width * pFrac, height: bRect.height), color: withAlpha(pal.plasmaCyan, 0.94 * fadeOut))
    } else {
        // STAGE B (1.65 .. 2.48s): Phase Shift Armor Electric Sweep + "ZGMF-X10A FREEDOM 起動"
        let stageT = dClamp((bootSec - 1.65) / 0.55, 0.0, 1.0)
        let psColorMix = fgEaseOutQuart(dClamp((bootSec - 1.68) / 0.36, 0.0, 1.0))

        // Unfolding 10-blade Freedom HiMAT wings behind title card!
        fgDrawHiMATWings(
            canvas: canvas,
            cx: workRect.midX, cy: workRect.midY,
            spanScale: dMin(workRect.width * 0.34, workRect.height * 0.54),
            spread: 0.25 + 0.72 * stageT,
            breathPhase: stageT * 0.4,
            pal: pal, modePrimary: pal.royalBlue, modeSecondary: pal.plasmaCyan,
            plasmaCharge: psColorMix * 0.85, overdriveMix: 0.0,
            psFactor: psColorMix, alpha: 0.88 * fadeOut, lineW: mLine(m, 1.6)
        )

        // Hero V-Fin crest + blazing twin emerald eyes
        fgDrawVFinCrest(
            canvas: canvas,
            cx: workRect.midX, cy: workRect.midY - mHy(m, 76.0),
            scale: mPx(m, 42.0), pal: pal, eyeGlow: 0.4 + 0.6 * psColorMix,
            psFactor: psColorMix, alpha: fadeOut, lineW: mLine(m, 1.8)
        )

        canvas.drawText(
            text: "ZAFT  //  ZGMF-X10A  FREEDOM",
            x: workRect.midX, y: workRect.midY - mHy(m, 34.0),
            size: mSp(m, 13.5), weight: DashFontWeight.heavy,
            color: withAlpha(fgDesaturatePS(pal.vfinGold, psColorMix), 0.95 * fadeOut),
            align: DashTextAlign.center, kern: 2.2
        )

        canvas.drawGradientText(
            text: "G.U.N.D.A.M.  起動",
            x: workRect.midX, y: workRect.midY + mHy(m, 14.0),
            size: mSp(m, 56.0),
            colors: [pal.armorWhite, fgDesaturatePS(pal.plasmaCyan, psColorMix), fgDesaturatePS(pal.royalBlue, psColorMix)],
            glowColor: withAlpha(fgDesaturatePS(pal.plasmaCyan, psColorMix), 0.75 * fadeOut),
            skew: -0.10, align: DashTextAlign.center, kern: 1.5, horizontal: false
        )

        canvas.drawText(
            text: "PHASE SHIFT ARMOR ACTIVE  ·  系统同步开始  ENGAGE",
            x: workRect.midX, y: workRect.midY + mHy(m, 64.0),
            size: mSp(m, 13.0), weight: DashFontWeight.heavy,
            color: withAlpha(fgDesaturatePS(pal.sensorGreen, psColorMix), 0.95 * fadeOut),
            align: DashTextAlign.center, kern: 1.2
        )

        // Electric Phase-Shift vertical scan beam sweeping top -> bottom
        let scanY = workRect.minY + workRect.height * stageT
        let beamH = mHy(m, 28.0)
        let beamRect = DashRect(x: workRect.minX, y: scanY - beamH, width: workRect.width, height: beamH * 2.0)
        canvas.fillLinearGradient(
            rect: beamRect, x1: beamRect.midX, y1: beamRect.minY, x2: beamRect.midX, y2: beamRect.maxY,
            colors: [
                withAlpha(pal.plasmaCyan, 0.0),
                withAlpha(pal.plasmaCyan, 0.55 * (1.0 - stageT * 0.65) * fadeOut),
                withAlpha(pal.armorWhite, 0.85 * (1.0 - stageT * 0.65) * fadeOut),
                withAlpha(pal.royalBlue, 0.0)
            ],
            locations: [0.0, 0.45, 0.52, 1.0]
        )
    }
}

private func fgDrawBootCoreHex(
    canvas: DashCanvas,
    cx: Double,
    cy: Double,
    r: Double,
    title: String,
    stateText: String,
    approved: Bool,
    pal: FreedomPalette,
    alpha: Double,
    m: DashScaleMetrics
) {
    let col = approved ? pal.sensorGreen : pal.vfinGold
    let hex = fgHexPath(cx: cx, cy: cy, radius: r, pointyTop: false)
    canvas.fillPath(path: hex, color: withAlpha(col, (approved ? 0.86 : 0.78) * alpha))
    canvas.strokePath(path: hex, color: withAlpha(lightenColor(col, 0.38), 0.95 * alpha), lineWidth: mLine(m, 1.8))
    canvas.drawText(
        text: title,
        x: cx, y: cy - r * 0.36,
        size: dClamp(r * 0.28, mSp(m, 8.2), mSp(m, 10.5)),
        weight: DashFontWeight.heavy,
        color: rgba(4.0, 10.0, 20.0, 0.92 * alpha),
        align: DashTextAlign.center, monoDigits: true
    )
    canvas.drawText(
        text: stateText,
        x: cx, y: cy + r * 0.14,
        size: dClamp(r * 0.44, mSp(m, 11.0), mSp(m, 18.0)),
        weight: DashFontWeight.heavy,
        color: rgba(4.0, 10.0, 20.0, 0.98 * alpha),
        align: DashTextAlign.center
    )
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
    let psFactor = 1.0 - fx.standbyMix * 0.76
    let activeAccent = fgDesaturatePS(mixColor(domain.primary, pal.wingRed, fx.overdriveMix * 0.65), psFactor)
    let stage = resolveResponsiveStage(ctx: ctx, policy: UpperLayoutPolicy.swapUpperLeftWidget)
    let work = stage.workRect

    // 1. Full-bleed Cosmic Era Cockpit Radial Gradient Backdrop (flows seamlessly behind semi-transparent native overlays!)
    let bgTop = fgDesaturatePS(mixColor(pal.bgNavy, rgba(46.0, 10.0, 18.0), fx.overdriveMix * 0.85), psFactor)
    let bgBot = fgDesaturatePS(mixColor(pal.bgDeep, rgba(14.0, 4.0, 8.0), fx.overdriveMix * 0.75), psFactor)
    canvas.fillLinearGradient(
        rect: DashRect(x: 0.0, y: 0.0, width: sp.width, height: sp.height),
        x1: sp.width * 0.5, y1: 0.0,
        x2: sp.width * 0.5, y2: sp.height,
        colors: [bgTop, bgBot],
        locations: [0.0, 1.0]
    )

    // Determine primary Hero geometry (respecting Ninebot top-right keepout & Navigation mount!)
    let hasTopRightKeepout = (sp.floatingAnchor == KeepoutAnchor.topRight && sp.floatingKeepout != nil)
    let hasTopLeftKeepout = (sp.floatingAnchor == KeepoutAnchor.topLeft && sp.floatingKeepout != nil)
    let hasAnyUpperKeepout = hasTopRightKeepout || hasTopLeftKeepout

    // Header tactical strip smoothly yields the Nav side when Navigation is mounted (zero overlap!)
    let headerH = dClamp(work.height * 0.068, mHy(m, 20.0), mHy(m, 28.0))
    let navMix = stage.navMixEase
    let headerFullRect = DashRect(
        x: stage.upperFreeRect.minX + mWx(m, 10.0),
        y: work.minY + mHy(m, 2.0),
        width: dMax(100.0, stage.upperFreeRect.width - mWx(m, 20.0)),
        height: headerH
    )
    let hdrNavX0 = stage.navDockedLeft ? (stage.navSlot.rect.maxX + mWx(m, 8.0)) : (stage.upperFreeRect.minX + mWx(m, 10.0))
    let hdrNavX1 = stage.navDockedLeft ? (stage.upperFreeRect.maxX - mWx(m, 10.0)) : (stage.navSlot.rect.minX - mWx(m, 8.0))
    let headerNavRect = DashRect(
        x: hdrNavX0,
        y: work.minY + mHy(m, 2.0),
        width: dMax(100.0, hdrNavX1 - hdrNavX0),
        height: headerH
    )
    let headerRect = lerpRect(headerFullRect, headerNavRect, navMix)
    let topRailY = headerRect.maxY + mHy(m, 2.0)

    // Bottom dock height & top border
    let botDockH = dClamp(work.height * 0.145, mHy(m, 44.0), mHy(m, 64.0))
    let botRailY = work.maxY - botDockH - mHy(m, 6.0)
    let botDockRect = DashRect(
        x: work.minX + mWx(m, 16.0),
        y: botRailY + mHy(m, 6.0),
        width: dMax(120.0, work.width - mWx(m, 32.0)),
        height: botDockH
    )

    // Compute exact upper & mid zones for both Ninebot keepout screens and Full-Width screens
    let upperTopY = topRailY + mHy(m, 6.0)
    let upperBotY = stage.upperFreeRect.maxY
    let mainAreaH = dMax(80.0, botRailY - upperTopY)

    let heroRect: DashRect
    let leftDeckRect: DashRect
    let rightColumnRect: DashRect
    let powerColRect: DashRect
    let midDeckRect: DashRect

    if hasAnyUpperKeepout {
        // Keepout-aware layout (Ninebot 4.3" / 5" / 7" / Top-Left Dock):
        // Upper safe span holds Left Energy Core (or Nav viewport) + Hero Speedometer,
        // while the full-width Mid Command Deck right beneath the keepout hosts the
        // Horizontal 26-seg Reactor Bar + Mode Hexagon + Live Output kW!
        let midH = dClamp(mainAreaH * 0.33, mHy(m, 66.0), mHy(m, 114.0))
        let upH = dMax(80.0, mainAreaH - midH - mHy(m, 4.0))
        let safeUpW = stage.upperFreeRect.width
        let leftW = dClamp(safeUpW * 0.35, mWx(m, 148.0), mWx(m, 214.0))
        let leftX = stage.navDockedLeft ? (stage.upperFreeRect.minX + mWx(m, 10.0)) : (stage.upperFreeRect.maxX - mWx(m, 10.0) - leftW)
        leftDeckRect = DashRect(x: leftX, y: upperTopY + mHy(m, 6.0), width: leftW, height: dMax(64.0, upH - mHy(m, 10.0)))

        let hCruiseX0 = stage.navDockedLeft ? (leftDeckRect.maxX + mWx(m, 6.0)) : (stage.upperFreeRect.minX + mWx(m, 10.0))
        let hCruiseX1 = stage.navDockedLeft ? (stage.upperFreeRect.maxX - mWx(m, 8.0)) : (leftDeckRect.minX - mWx(m, 6.0))
        let heroCruise = DashRect(x: hCruiseX0, y: upperTopY, width: dMax(110.0, hCruiseX1 - hCruiseX0), height: upH)

        let hNavX0 = stage.navDockedLeft ? (stage.navSlot.rect.maxX + mWx(m, 8.0)) : (stage.upperFreeRect.minX + mWx(m, 8.0))
        let hNavX1 = stage.navDockedLeft ? (stage.upperFreeRect.maxX - mWx(m, 8.0)) : (stage.navSlot.rect.minX - mWx(m, 8.0))
        let heroNav = DashRect(x: hNavX0, y: upperTopY, width: dMax(100.0, hNavX1 - hNavX0), height: upH)

        heroRect = lerpRect(heroCruise, heroNav, navMix)
        midDeckRect = DashRect(
            x: work.minX + mWx(m, 16.0),
            y: dMax(upperBotY + mHy(m, 4.0), upperTopY + upH + mHy(m, 2.0)),
            width: dMax(120.0, work.width - mWx(m, 32.0)),
            height: dMax(48.0, botRailY - dMax(upperBotY + mHy(m, 4.0), upperTopY + upH + mHy(m, 2.0)) - mHy(m, 4.0))
        )
        rightColumnRect = DashRect(x: 0.0, y: 0.0, width: 0.0, height: 0.0)
        powerColRect = DashRect(x: 0.0, y: 0.0, width: 0.0, height: 0.0)
    } else {
        // Full-width symmetric Gundam cockpit (ZEEHO 6.2" / AE3 / Clean Full / Phone Fullscreen):
        // Mirrors reference video's grand 3-column composition: Left Core | Center Hero + 10 Wings | Right Hex+kW + Vertical Power Column!
        let pColW = mWx(m, 26.0)
        let rightEdgeX = work.maxX - mWx(m, 14.0)
        powerColRect = DashRect(x: rightEdgeX - pColW, y: upperTopY + mHy(m, 2.0), width: pColW, height: dMax(80.0, mainAreaH - mHy(m, 4.0)))

        let rightDeckW = dClamp(work.width * 0.20, mWx(m, 134.0), mWx(m, 196.0))
        rightColumnRect = DashRect(x: powerColRect.minX - mWx(m, 12.0) - rightDeckW, y: upperTopY + mHy(m, 6.0), width: rightDeckW, height: dMax(80.0, mainAreaH - mHy(m, 12.0)))

        let leftDeckW = dClamp(work.width * 0.23, mWx(m, 164.0), mWx(m, 224.0))
        leftDeckRect = DashRect(x: work.minX + mWx(m, 18.0), y: upperTopY + mHy(m, 12.0), width: leftDeckW, height: dMax(80.0, mainAreaH - mHy(m, 24.0)))

        let hCruiseX0 = leftDeckRect.maxX + mWx(m, 8.0)
        let hCruiseX1 = rightColumnRect.minX - mWx(m, 8.0)
        let heroCruise = DashRect(x: hCruiseX0, y: upperTopY, width: dMax(140.0, hCruiseX1 - hCruiseX0), height: mainAreaH)

        let hNavX0 = stage.navSlot.rect.maxX + mWx(m, 10.0)
        let heroNav = DashRect(x: hNavX0, y: upperTopY, width: dMax(120.0, hCruiseX1 - hNavX0), height: mainAreaH)

        heroRect = lerpRect(heroCruise, heroNav, navMix)
        midDeckRect = DashRect(x: 0.0, y: 0.0, width: 0.0, height: 0.0)
    }

    // 2. Full-Screen Hexagonal PS-Armor Field (with Gear Shift Outward Wave + Deuterion Regen Inward Ripple + Full Burst Crimson!)
    fgDrawHexField(
        canvas: canvas, sp: sp, m: m, pal: pal, accent: domain.primary,
        originX: heroRect.midX, originY: heroRect.midY,
        gearShiftElapsed: ctx.fx.gearShiftElapsedSec,
        regenMix: fx.regenMix, regenPhase: fx.regenWavePhase,
        overdriveMix: fx.overdriveMix, psFactor: psFactor,
        animTime: fx.animTime, alphaScale: 1.0
    )

    // 3. Freedom Gundam 10-Blade HiMAT Wings Behind Central Hero Speedometer!
    let wingSpan = dMin(work.width * 0.31, mainAreaH * (hasAnyUpperKeepout ? 0.62 : 0.72))
    fgDrawHiMATWings(
        canvas: canvas,
        cx: heroRect.midX,
        cy: heroRect.midY + mHy(m, 6.0),
        spanScale: wingSpan,
        spread: fx.wingSpread,
        breathPhase: fx.wingBreath,
        pal: pal,
        modePrimary: domain.primary,
        modeSecondary: domain.secondary,
        plasmaCharge: dClamp(ctx.fx.loadOutFrac * 0.92, 0.0, 1.0),
        overdriveMix: fx.overdriveMix,
        psFactor: psFactor,
        alpha: 0.86 - 0.14 * navMix,
        lineW: mLine(m, 1.45)
    )

    // All readable HUD typography, icons, gauges, nav, cut-ins, and boot terminal stay strictly inside `clipOutKeepouts()`!
    canvas.save()
    canvas.clipOutKeepouts()

    // Subtle HUD dim during Full Burst overdrive; top/bottom strips yield cleanly to alert ribbons (zero overlap!)
    let sideHudAlpha = 1.0 - fx.overdriveMix * 0.42
    let edgeStripAlpha = 1.0 - smoothstep(dClamp(fx.overdriveMix * 1.45, 0.0, 1.0))

    // 4. Top Tactical Header & Divider Rails
    fgDrawHeaderStrip(
        canvas: canvas, rect: headerRect, ctx: ctx, pal: pal, domain: domain,
        isStandby: fx.standbyMix > 0.5, psFactor: psFactor, alpha: edgeStripAlpha
    )
    fgDrawDividerRail(
        canvas: canvas,
        x0: headerRect.minX,
        x1: headerRect.maxX,
        y: topRailY, height: mHy(m, 5.5),
        accent: activeAccent, alpha: edgeStripAlpha
    )
    fgDrawDividerRail(
        canvas: canvas,
        x0: work.minX + mWx(m, 14.0),
        x1: work.maxX - mWx(m, 14.0),
        y: botRailY, height: mHy(m, 5.5),
        accent: activeAccent, alpha: edgeStripAlpha
    )

    // 5. Left Energy Core Deck (smoothly crossfades out when Navigation mounts)
    let leftDeckAlpha = dClamp(1.0 - navMix * 1.25, 0.0, 1.0) * sideHudAlpha
    if leftDeckAlpha > 0.02 {
        fgDrawLeftCoreDeck(
            canvas: canvas, rect: leftDeckRect, ctx: ctx, pal: pal,
            accent: activeAccent, psFactor: psFactor, alpha: leftDeckAlpha
        )
    }

    // 6. Pluggable Navigation Viewport with Freedom Gundam Tactical Laser Corner Brackets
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
        let bLen = mPx(m, 14.0)
        let bCol = withAlpha(pal.plasmaCyan, 0.85 * stage.navSlot.alpha)
        let bw = mLine(m, 1.8)
        // Four Gundam tactical targeting corner brackets
        canvas.drawLine(x1: nb.minX, y1: nb.minY, x2: nb.minX + bLen, y2: nb.minY, color: bCol, width: bw)
        canvas.drawLine(x1: nb.minX, y1: nb.minY, x2: nb.minX, y2: nb.minY + bLen, color: bCol, width: bw)
        canvas.drawLine(x1: nb.maxX, y1: nb.minY, x2: nb.maxX - bLen, y2: nb.minY, color: bCol, width: bw)
        canvas.drawLine(x1: nb.maxX, y1: nb.minY, x2: nb.maxX, y2: nb.minY + bLen, color: bCol, width: bw)
        canvas.drawLine(x1: nb.minX, y1: nb.maxY, x2: nb.minX + bLen, y2: nb.maxY, color: bCol, width: bw)
        canvas.drawLine(x1: nb.minX, y1: nb.maxY, x2: nb.minX, y2: nb.maxY - bLen, color: bCol, width: bw)
        canvas.drawLine(x1: nb.maxX, y1: nb.maxY, x2: nb.maxX - bLen, y2: nb.maxY, color: bCol, width: bw)
        canvas.drawLine(x1: nb.maxX, y1: nb.maxY, x2: nb.maxX, y2: nb.maxY - bLen, color: bCol, width: bw)
    }

    // 7. Center Hero Speedometer (Always crisp when riding; yields softly behind Standby Lock banner)
    fgDrawHeroSpeedometer(
        canvas: canvas, rect: heroRect, ctx: ctx, pal: pal, accent: domain.primary,
        eyeGlow: fx.eyeGlow, overdriveMix: fx.overdriveMix, psFactor: psFactor,
        alpha: 1.0 - fx.standbyMix * 0.72, compactMode: hasAnyUpperKeepout
    )

    // 8. Mode Hexagon + Power Output + Segmented Reactor Bar (Adaptive by Keepout Topology!)
    if hasAnyUpperKeepout {
        // Full-width Mid Command Deck directly below the keepout box (zero overlap!)
        let rightClusterW = dClamp(midDeckRect.width * 0.34, mWx(m, 204.0), mWx(m, 286.0))
        let barRect = DashRect(
            x: midDeckRect.minX,
            y: midDeckRect.minY + mHy(m, 8.0),
            width: dMax(80.0, midDeckRect.width - rightClusterW - mWx(m, 16.0)),
            height: dMax(32.0, midDeckRect.height - mHy(m, 14.0))
        )
        fgDrawReactorBarHorizontal(
            canvas: canvas, rect: barRect,
            outFrac: ctx.fx.loadOutFrac, regenFrac: ctx.fx.loadRegenFrac, holdFrac: ctx.fx.loadHoldFrac,
            pal: pal, psFactor: psFactor, alpha: sideHudAlpha, m: m
        )

        let hexR = dClamp(midDeckRect.height * 0.34, mPx(m, 22.0), mPx(m, 34.0))
        let hexCx = midDeckRect.maxX - rightClusterW + hexR + mWx(m, 10.0)
        let hexCy = midDeckRect.midY - mHy(m, 5.0)
        fgDrawModeHexBadge(
            canvas: canvas, cx: hexCx, cy: hexCy, radius: hexR,
            domain: domain, shiftPulse: ctx.fx.gearShiftPulse,
            psFactor: psFactor, alpha: sideHudAlpha, m: m
        )

        let pwrRect = DashRect(
            x: hexCx + hexR + mWx(m, 14.0),
            y: midDeckRect.minY + mHy(m, 4.0),
            width: dMax(76.0, midDeckRect.maxX - (hexCx + hexR + mWx(m, 14.0))),
            height: dMax(42.0, midDeckRect.height - mHy(m, 8.0))
        )
        fgDrawPowerReadoutCompact(
            canvas: canvas, rect: pwrRect, ctx: ctx, pal: pal,
            psFactor: psFactor, alpha: sideHudAlpha, align: DashTextAlign.right
        )
    } else {
        // Symmetric Full-Width Cockpit: Mode Hexagon + Output Readout + Vertical 23-Seg Reactor Column
        let hexR = dClamp(dMin(rightColumnRect.width * 0.32, rightColumnRect.height * 0.21), mPx(m, 28.0), mPx(m, 48.0))
        let hexCx = rightColumnRect.midX
        let hexCy = rightColumnRect.minY + hexR + mHy(m, 16.0)
        fgDrawModeHexBadge(
            canvas: canvas, cx: hexCx, cy: hexCy, radius: hexR,
            domain: domain, shiftPulse: ctx.fx.gearShiftPulse,
            psFactor: psFactor, alpha: sideHudAlpha, m: m
        )

        let pwrTop = hexCy + hexR + mHy(m, 32.0)
        let pwrRect = DashRect(
            x: rightColumnRect.minX,
            y: pwrTop,
            width: rightColumnRect.width,
            height: dMax(54.0, rightColumnRect.maxY - pwrTop - mHy(m, 10.0))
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

    // 9. Bottom Telemetry Deck (yields cleanly to bottom Full Burst ribbon during overdrive!)
    fgDrawBottomDeck(
        canvas: canvas, rect: botDockRect, ctx: ctx, pal: pal,
        accent: activeAccent, fx: fx, psFactor: psFactor, alpha: edgeStripAlpha
    )

    // 10. Full Burst Overdrive Tactical Layer (Multi-Lock + Reverse-Scrolling Alert Ribbons)
    let topRibbonBounds = DashRect(
        x: headerRect.minX - mWx(m, 8.0),
        y: work.minY,
        width: headerRect.width + mWx(m, 16.0),
        height: headerRect.height
    )
    fgDrawFullBurstOverlay(
        canvas: canvas, workRect: work, upperFreeRect: topRibbonBounds, heroRect: heroRect,
        fx: fx, pal: pal, m: m
    )

    // 11. Gear Shift Tactical Cut-In Window
    let cutInBounds = hasAnyUpperKeepout
        ? DashRect(x: work.minX + mWx(m, 16.0), y: upperTopY, width: stage.upperFreeRect.width - mWx(m, 20.0), height: botRailY - upperTopY)
        : work
    fgDrawGearShiftCutIn(canvas: canvas, safeRect: cutInBounds, ctx: ctx, pal: pal)

    // 12. PS Armor Standby Lock Banner & Wake Sync Bar
    fgDrawStandbyAndSyncOverlay(
        canvas: canvas, workRect: work, heroRect: heroRect,
        fx: fx, pal: pal, m: m
    )

    // 13. ZAFT G.U.N.D.A.M. Complex Boot Sequence (when active)
    if fx.bootActive {
        fgDrawZaftBootOverlay(
            canvas: canvas, workRect: work, sp: sp, m: m,
            pal: pal, bootSec: fx.bootElapsedSec
        )
    }

    canvas.restore()
}

// MARK: - Custom Full-Bleed Nitro Effect (`nitroEntry: drawFreedomNitroEffect`)
// ZGMF-X10A SEED Factor Awakening + HiMAT Full Burst Overload!
//   - Stage 1 (`strobeMix`): Dual-edge Freedom plasma-cyan & SEED-violet beam strobes + brief SEED shatter ring
//   - Stage 2 -> Stage 3 (`takeoverMix`, opaque at >= 0.645): Cosmic Era deep space starfield + blazing 10-blade
//     HiMAT plasma wings + energized hexagonal PS field + 4 corner Multi-Lock-On diamonds + reverse-scrolling
//     SEED OVERLOAD / HiMAT FULL BURST warning ribbons + colossal centered speed & reactor power readout!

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

    // Resolve signature Freedom SEED accent respecting user's 8-preset Nitro color selection
    let prismHue = dRem(fx.effectTime * 0.42, 1.0)
    let primaryBeam: DashColor
    let secondaryBeam: DashColor
    let voidCore: DashColor
    if scheme.isPrism {
        primaryBeam = nitroPrismColor(hueTurn: prismHue, sat: 0.92, bri: 1.0)
        secondaryBeam = nitroPrismColor(hueTurn: prismHue + 0.28, sat: 0.88, bri: 1.0)
        voidCore = rgba(6.0, 6.0, 20.0)
    } else {
        primaryBeam = scheme.streakPriDark
        secondaryBeam = scheme.streakSecDark
        voidCore = rgba(dClamp(scheme.voidR, 3.0, 20.0), dClamp(scheme.voidG, 4.0, 20.0), dClamp(scheme.voidB + 8.0, 12.0, 34.0))
    }

    // STAGE 2–3: Opaque Cosmic Era SEED Overload Takeover Backdrop (hits 1.0 at tMix >= 0.64 -> safe for nitroOpaqueTakeover!)
    let voidAlpha = smoothstep(dClamp(tMix / 0.64, 0.0, 1.0))
    if voidAlpha > 0.008 {
        let fullRect = DashRect(x: 0.0, y: 0.0, width: w, height: h)
        canvas.fillRect(rect: fullRect, color: withAlpha(voidCore, voidAlpha))
        canvas.drawRadialGradient(
            cx: cx, cy: cy, radius: dMax(w, h) * 0.72,
            colors: [
                withAlpha(mixColor(scheme.nebulaInner, pal.royalBlue, 0.35), 0.48 * voidAlpha),
                withAlpha(voidCore, 0.0)
            ],
            locations: [0.0, 1.0]
        )

        // Energized Hexagonal Phase-Shift Armor Matrix in Nitro Color
        fgDrawHexField(
            canvas: canvas, sp: sp, m: m, pal: pal, accent: primaryBeam,
            originX: cx, originY: cy,
            gearShiftElapsed: 99.0, regenMix: 0.0, regenPhase: 0.0,
            overdriveMix: 0.0, psFactor: 1.0,
            animTime: fx.effectTime * 2.2, alphaScale: 0.85 * voidAlpha
        )

        // Radial Cosmic Era Warp Streaks (56 razor beam particles bursting from center!)
        let streakCount = 56
        let maxR = dMax(w, h) * 0.72
        for i in 0..<streakCount {
            let h1 = hashUnit(i, 4010)
            let h2 = hashUnit(i, 4020)
            let ang = h1 * DASH_PI * 2.0
            let phase = dRem(fx.shuttlePhase + h2, 1.0)
            let r0 = maxR * (0.12 + phase * phase * 0.72)
            let len = maxR * (0.06 + phase * 0.22 * intensity)
            let r1 = r0 + len
            let x0 = cx + dCos(ang) * r0
            let y0 = cy + dSin(ang) * r0
            let x1 = cx + dCos(ang) * r1
            let y1 = cy + dSin(ang) * r1
            let sAlpha = dClamp(phase * (1.15 - phase) * 2.2, 0.0, 1.0) * voidAlpha * sMix
            let col = i % 3 == 0 ? pal.armorWhite : (i % 2 == 0 ? primaryBeam : secondaryBeam)
            canvas.drawLine(
                x1: x0, y1: y0, x2: x1, y2: y1,
                color: withAlpha(col, 0.82 * sAlpha),
                width: mLine(m, 1.2 + phase * 2.0),
                cap: DashLineCap.round
            )
        }

        // Giant Blazing 10-Blade HiMAT Wings Spreading Edge-to-Edge!
        fgDrawHiMATWings(
            canvas: canvas,
            cx: cx, cy: cy + mHy(m, 6.0),
            spanScale: dMin(w * 0.42, h * 0.68),
            spread: 0.86 + 0.14 * dSin(fx.effectTime * 5.2),
            breathPhase: dRem(fx.effectTime * 0.8, 1.0),
            pal: pal,
            modePrimary: secondaryBeam,
            modeSecondary: primaryBeam,
            plasmaCharge: 1.0,
            overdriveMix: 0.45,
            psFactor: 1.0,
            alpha: 0.92 * voidAlpha,
            lineW: mLine(m, 1.9)
        )

        // Reverse-Scrolling SEED OVERLOAD / HiMAT FULL BURST Warning Ribbons (Top & Bottom)
        let ribH = dClamp(h * 0.082, mHy(m, 24.0), mHy(m, 36.0))
        let topRib = DashRect(x: 0.0, y: 0.0, width: w, height: ribH)
        let botRib = DashRect(x: 0.0, y: h - ribH, width: w, height: ribH)
        let scrollP = dRem(fx.effectTime * 0.72, 1.0)

        fgDrawTacticalAlertRibbon(
            canvas: canvas, rect: topRib,
            label: "SEED OVERLOAD // 超载突击 // ZGMF-X10A FREEDOM",
            scrollPhase: scrollP, direction: -1.0,
            bgCol: rgba(14.0, 6.0, 28.0), stripeCol: pal.vfinGold, textCol: pal.vfinGold,
            alpha: voidAlpha * 0.96, m: m
        )
        fgDrawTacticalAlertRibbon(
            canvas: canvas, rect: botRib,
            label: "HiMAT FULL BURST // 氮气驱动暴走 // MULTI LOCK-ON",
            scrollPhase: scrollP, direction: 1.0,
            bgCol: rgba(14.0, 6.0, 28.0), stripeCol: primaryBeam, textCol: pal.armorWhite,
            alpha: voidAlpha * 0.96, m: m
        )

        // Four Corner Multi-Lock-On Diamonds
        let lockR = mPx(m, 22.0)
        let lockP = dRem(fx.effectTime * 0.95, 1.0)
        let lockW = mLine(m, 1.6)
        let lockF = mSp(m, 9.5)
        fgDrawMultiLockReticle(canvas: canvas, cx: w * 0.14, cy: h * 0.28, r: lockR, phase: lockP, label: "LOCK 01", labelLeft: false, color: primaryBeam, alpha: voidAlpha * 0.88, lineW: lockW, fontSz: lockF)
        fgDrawMultiLockReticle(canvas: canvas, cx: w * 0.86, cy: h * 0.28, r: lockR, phase: dRem(lockP + 0.25, 1.0), label: "LOCK 02", labelLeft: true, color: pal.vfinGold, alpha: voidAlpha * 0.88, lineW: lockW, fontSz: lockF)
        fgDrawMultiLockReticle(canvas: canvas, cx: w * 0.14, cy: h * 0.72, r: lockR, phase: dRem(lockP + 0.50, 1.0), label: "LOCK 03", labelLeft: false, color: secondaryBeam, alpha: voidAlpha * 0.88, lineW: lockW, fontSz: lockF)
        fgDrawMultiLockReticle(canvas: canvas, cx: w * 0.86, cy: h * 0.72, r: lockR, phase: dRem(lockP + 0.75, 1.0), label: "LOCK 04", labelLeft: true, color: pal.wingRed, alpha: voidAlpha * 0.88, lineW: lockW, fontSz: lockF)

        // Central V-Fin Crest + Colossal 3-Digit Speed + Live Power + SEED Tank Bar
        fgDrawVFinCrest(
            canvas: canvas, cx: cx, cy: h * 0.21, scale: mPx(m, 34.0),
            pal: pal, eyeGlow: 1.0, psFactor: 1.0, alpha: voidAlpha, lineW: mLine(m, 1.7)
        )

        let speedInt = iClamp(roundInt(dMax(0.0, ctx.s.speedKmh)), 0, 999)
        let speedStr = "\(speedInt)"
        let digits = strLen(speedStr)
        let leadZeros = digits == 1 ? "00" : (digits == 2 ? "0" : "")
        let speedSz = dClamp(dMin(h * 0.36, w * 0.22), mSp(m, 72.0), mSp(m, 168.0))
        let charAdv = speedSz * 0.60
        let rightX = cx + charAdv * 1.50
        let speedY = cy + mHy(m, 6.0)

        if strLen(leadZeros) > 0 {
            canvas.drawText(
                text: leadZeros,
                x: rightX - toDouble(digits) * charAdv, y: speedY,
                size: speedSz, weight: DashFontWeight.heavy,
                color: withAlpha(pal.armorWhite, 0.13 * voidAlpha),
                align: DashTextAlign.right, monoDigits: true, skew: -0.16, kern: -1.5
            )
        }
        canvas.drawGradientText(
            text: speedStr,
            x: rightX, y: speedY,
            size: speedSz,
            colors: [pal.armorWhite, lightenColor(primaryBeam, 0.45), pal.armorWhite],
            glowColor: withAlpha(primaryBeam, 0.82 * voidAlpha),
            skew: -0.16, align: DashTextAlign.right, kern: -1.5, horizontal: false
        )

        let subY = speedY + speedSz * 0.50 + mHy(m, 14.0)
        canvas.drawText(
            text: "KM/H  ·  SEED OVERDRIVE",
            x: cx, y: subY,
            size: mSp(m, 14.0), weight: DashFontWeight.heavy,
            color: withAlpha(lightenColor(primaryBeam, 0.30), 0.94 * voidAlpha),
            align: DashTextAlign.center, kern: 1.6
        )

        // Power / G-Force readout beneath speed
        let pwrY = subY + mHy(m, 24.0)
        if let watts = ctx.s.vehiclePowerWatts {
            let kwStr = "\(fmt1(watts / 1000.0)) kW  (\(roundInt(watts)) W)"
            canvas.drawText(
                text: kwStr,
                x: cx, y: pwrY,
                size: mSp(m, 16.5), weight: DashFontWeight.heavy,
                color: withAlpha(watts < -40.0 ? pal.sensorGreen : pal.vfinGold, 0.96 * voidAlpha),
                align: DashTextAlign.center, monoDigits: true,
                glowColor: withAlpha(primaryBeam, 0.42 * voidAlpha), skew: -0.10
            )
        }

        // Bottom SEED Nitro Charge Gauge
        if hasNitroTankWidget(s: ctx.s) {
            let gW = dClamp(w * 0.38, mWx(m, 180.0), mWx(m, 340.0))
            let gRect = DashRect(x: cx - gW * 0.5, y: h - ribH - mHy(m, 24.0), width: gW, height: mHy(m, 16.0))
            let nPal = fgToDashPalette(pal, accent: primaryBeam)
            drawNitroGaugeWidget(canvas: canvas, rect: gRect, m: m, pal: nPal, s: ctx.s, showLabel: true)
        }
    }

    // STAGE 1 & STEADY EDGE RAILS: Freedom Plasma Edge Blades + Brief SEED Shatter Ring
    let strobeOn = fx.strobePhase < 0.48
    let pulseMix = dClamp((strobeOn ? stMix : 0.0) + edgeSteady * 0.92, 0.0, 1.0)
    if pulseMix > 0.02 {
        let bloomW = mWx(m, 76.0)
        let coreW = mWx(m, 9.0)
        // Left & Right Plasma Beam Rails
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

    // Brief SEED Factor Awakening Ring on initial ignition flash (non-blocking hollow ring)
    if fx.ignitionFlash > 0.03 {
        let f = dClamp(fx.ignitionFlash, 0.0, 1.0)
        let ringR = dMin(w, h) * (0.14 + (1.0 - f) * 0.54)
        canvas.drawArc(
            cx: cx, cy: cy, radius: ringR, startDeg: 0.0, endDeg: 360.0,
            color: withAlpha(lightenColor(primaryBeam, 0.45), 0.85 * f),
            lineWidth: mLine(m, 3.0 + 4.0 * f), cap: DashLineCap.round
        )
        canvas.drawArc(
            cx: cx, cy: cy, radius: ringR * 0.82, startDeg: 0.0, endDeg: 360.0,
            color: withAlpha(pal.vfinGold, 0.70 * f),
            lineWidth: mLine(m, 1.6), cap: DashLineCap.round
        )
    }
}
