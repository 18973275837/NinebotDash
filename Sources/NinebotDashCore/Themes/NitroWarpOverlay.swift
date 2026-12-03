// Copyright (c) 2026 Fancy (zyfzsi) <https://github.com/zyfzsi/NinebotDash>
// SPDX-License-Identifier: GPL-3.0-only
// Licensed under the GNU General Public License v3.0 with additional terms under Section 7 (see NOTICE).

import Foundation

// MARK: - Three-Stage Nitro Strobe -> Warp -> Pure Steady Nitro HUD & Reserved 3-State NOS Tank Widget
// Auto-synced to Android Kotlin via `Tools/sync_themes.py`.
//
// Three-Stage Entry & Smooth Exit Choreography:
//   - Stage 1 (`0.00s .. 2.00s`, "左右先爆闪 2 秒"):
//       Original theme stays 100% visible underneath (`shuttleMix = 0`, `takeoverMix = 0`).
//       Leftmost & rightmost full-height neon purple/white-core strobe strips fire crisp
//       high-contrast ON/OFF pulses (`0% <-> 100%` duty-cycle strobe, zero Nyquist aliasing at 15–30 FPS).
//   - Stage 2 (`2.00s .. 2.72s`, "穿梭进入氮气"):
//       Edge strobe cleanly extinguishes while 96 3D radial purple speed-shuttle streaks burst across
//       the screen and the abyssal-violet void dissolves in (`takeoverMix: 0 -> 1`) with centered HUD.
//   - Stage 3 (`>= 2.72s`, "纯氮气模式 · 不再闪烁"):
//       100% opaque pure Nitro screen (underlying theme skipped to save CPU).
//       Zero flashing/strobing anywhere — only smooth radial purple shuttle streaks + steady centered speed & power.
//   - Exit (`isActive -> false`):
//       Any active strobe stops immediately (`tau = 0.08s`), pure Nitro void lifts (`tau = 0.15s`) to reveal
//       the live original theme, and residual purple shuttle streaks glide out (`tau = 0.24s`).

public final class NitroOverlayFXState {
    public var lastStamp: Double = -1.0
    public var strobeMix: Double = 0.0
    public var shuttleMix: Double = 0.0
    public var takeoverMix: Double = 0.0
    public var entryElapsed: Double = 0.0
    public var ignitionFlash: Double = 0.0
    public var shuttlePhase: Double = 0.37
    public var strobePhase: Double = 0.06
    public var smoothedIntensity: Double = 1.0
    public var wasActive: Bool = false
    public var lastThemeKey: String = ""

    public init() {}
}

/// Computes a crisp high-contrast ON/OFF strobe pulse (`0.0` in OFF half-cycle, `1.0` in ON half-cycle)
/// so left/right edge bars visibly flash hard at both 15 FPS and 30 FPS instead of blending into a static border.
public func nitroStrobePulseWave(phase: Double) -> Double {
    let p = dRem(phase, 1.0)
    if p >= 0.46 {
        return 0.0
    }
    let rise = dClamp(p / 0.04, 0.0, 1.0)
    let fall = dClamp((0.46 - p) / 0.07, 0.0, 1.0)
    return rise * fall
}

/// Advances the three-stage Nitro transition state once per frame before theme dispatch so renderers
/// know whether `fx.takeoverMix >= 0.998` allows skipping the underlying theme completely.
public func stepNitroOverlayFX(
    fx: NitroOverlayFXState,
    s: TelemetrySnapshot,
    themeKey: String
) {
    let strobePreHoldSec = 2.00
    let warpDissolveSec = 0.72

    let now = snapshotClockSec(s)
    let isNowActive = s.nitro.isEnabled && s.nitro.isActive
    let rawIntensity = isNowActive ? dClamp(s.nitro.intensity, 0.75, 1.0) : fx.smoothedIntensity
    let themeChanged = (fx.lastThemeKey != "" && fx.lastThemeKey != themeKey)
    fx.lastThemeKey = themeKey

    let dt = (fx.lastStamp > 0.0 && now > fx.lastStamp) ? (now - fx.lastStamp) : -1.0
    if dt <= 0.0 || dt > 2.0 {
        if fx.lastStamp < 0.0 || isNowActive != fx.wasActive || dt > 2.0 {
            if isNowActive {
                // Static single-frame snapshot (no live frame clock yet) shows steady-state Pure Nitro (Stage 3, no strobe)
                fx.entryElapsed = strobePreHoldSec + warpDissolveSec + 0.5
                fx.strobeMix = 0.0
                fx.shuttleMix = 1.0
                fx.takeoverMix = 1.0
                fx.ignitionFlash = 0.0
                fx.smoothedIntensity = dClamp(s.nitro.intensity, 0.75, 1.0)
            } else {
                fx.entryElapsed = 0.0
                fx.strobeMix = 0.0
                fx.shuttleMix = 0.0
                fx.takeoverMix = 0.0
                fx.ignitionFlash = 0.0
                fx.smoothedIntensity = 1.0
            }
            fx.wasActive = isNowActive
        }
        fx.lastStamp = now
        return
    }

    if isNowActive {
        if !fx.wasActive || themeChanged {
            if !themeChanged && fx.takeoverMix > 0.08 {
                // Brief re-activation while still dissolving out of Pure Nitro: resume smoothly without re-running 2s strobe
                fx.entryElapsed = strobePreHoldSec + fx.takeoverMix * warpDissolveSec
                fx.strobeMix = 0.0
                fx.ignitionFlash = 0.35
            } else {
                // Fresh Nitro entry: start at Stage 1 ("左右先爆闪 2 秒") with immediate bright ON beat
                fx.entryElapsed = 0.0
                fx.strobePhase = 0.06
                fx.strobeMix = 1.0
                fx.shuttleMix = 0.0
                fx.takeoverMix = 0.0
                fx.ignitionFlash = 1.0
            }
        } else {
            fx.entryElapsed += dt
        }

        if fx.entryElapsed < strobePreHoldSec {
            // Stage 1 (0.00s .. 2.00s): Pure Left/Right Strobe over live original theme
            fx.strobeMix = 1.0
            fx.shuttleMix = 0.0
            fx.takeoverMix = 0.0
        } else {
            // Stage 2 (2.00s .. 2.72s) -> Stage 3 (>= 2.72s): Shuttle warp transition -> Steady Pure Nitro (zero strobe!)
            let warpElapsed = fx.entryElapsed - strobePreHoldSec
            fx.strobeMix = dClamp(1.0 - smoothstep(dClamp(warpElapsed / 0.32, 0.0, 1.0)), 0.0, 1.0)
            fx.shuttleMix = smoothstep(dClamp(warpElapsed / 0.20, 0.0, 1.0))
            let rawT = dClamp(warpElapsed / warpDissolveSec, 0.0, 1.0)
            fx.takeoverMix = smoothstep(rawT)
        }
    } else {
        fx.entryElapsed = 0.0

        let aStrobe = 1.0 - dExp(-dt / 0.08)
        fx.strobeMix += (0.0 - fx.strobeMix) * aStrobe
        if fx.strobeMix < 0.006 {
            fx.strobeMix = 0.0
        }

        let aTakeover = 1.0 - dExp(-dt / 0.15)
        fx.takeoverMix += (0.0 - fx.takeoverMix) * aTakeover
        if fx.takeoverMix < 0.006 {
            fx.takeoverMix = 0.0
        }

        let aShuttle = 1.0 - dExp(-dt / 0.24)
        fx.shuttleMix += (0.0 - fx.shuttleMix) * aShuttle
        if fx.shuttleMix < 0.006 {
            fx.shuttleMix = 0.0
        }
    }
    fx.wasActive = isNowActive

    let aFlash = 1.0 - dExp(-dt / 0.20)
    fx.ignitionFlash += (0.0 - fx.ignitionFlash) * aFlash

    let aInt = 1.0 - dExp(-dt / 0.12)
    fx.smoothedIntensity += (rawIntensity - fx.smoothedIntensity) * aInt

    if fx.strobeMix > 0.004 {
        // 3.6 Hz -> 4.8 Hz charge-up cadence across the 2.0s pre-strobe (~8 crisp flashes, zero 15/30 FPS aliasing)
        let preProgress = dClamp(fx.entryElapsed / strobePreHoldSec, 0.0, 1.0)
        let strobeHz = 3.6 + 1.2 * preProgress
        fx.strobePhase = dRem(fx.strobePhase + strobeHz * dt, 1.0)
    }

    if fx.shuttleMix > 0.004 || fx.takeoverMix > 0.004 {
        let shuttleRate = 2.05 + 1.35 * fx.smoothedIntensity
        fx.shuttlePhase = dRem(fx.shuttlePhase + shuttleRate * dt, 1.0)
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
    pulseMix: Double,
    isLightTheme: Bool
) {
    if height < 24.0 || pulseMix <= 0.01 {
        return
    }

    let deepViolet = isLightTheme ? rgba(116.0, 22.0, 228.0) : rgba(132.0, 32.0, 255.0)
    let neonPurple = isLightTheme ? rgba(176.0, 28.0, 238.0) : rgba(214.0, 58.0, 255.0)
    let hotMagenta = isLightTheme ? rgba(208.0, 32.0, 232.0) : rgba(244.0, 76.0, 252.0)
    let hotCore = isLightTheme ? rgba(242.0, 182.0, 255.0) : rgba(254.0, 242.0, 255.0)

    // 1. Wide inward purple plasma flash curtain spanning full 0..height (goes 100% transparent on OFF beats!)
    let bloomX = inwardSign > 0.0 ? edgeX : (edgeX - bloomW)
    let bloomRect = DashRect(x: bloomX, y: 0.0, width: bloomW, height: height)
    let innerBloomX = edgeX + inwardSign * bloomW
    let bloomA0 = dClamp(0.84 * pulseMix, 0.0, 0.96)
    let bloomA1 = dClamp(0.38 * pulseMix, 0.0, 0.68)
    canvas.fillLinearGradient(
        rect: bloomRect,
        x1: edgeX, y1: height * 0.5,
        x2: innerBloomX, y2: height * 0.5,
        colors: [
            withAlpha(neonPurple, bloomA0),
            withAlpha(deepViolet, bloomA1),
            withAlpha(deepViolet, 0.0)
        ],
        locations: [0.0, 0.38, 1.0]
    )

    // 2. High-energy electric magenta mid-band spanning full 0..height
    let auraX = inwardSign > 0.0 ? edgeX : (edgeX - auraW)
    let auraRect = DashRect(x: auraX, y: 0.0, width: auraW, height: height)
    let innerAuraX = edgeX + inwardSign * auraW
    let auraAlpha = dClamp(0.92 * pulseMix, 0.0, 0.98)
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

    // 3. Full-height blazing white-lavender strobe core bar right on leftmost/rightmost edge (high luma contrast)
    let coreX = inwardSign > 0.0 ? edgeX : (edgeX - coreW)
    let coreRect = DashRect(x: coreX, y: 0.0, width: coreW, height: height)
    let railAlpha = dClamp(0.98 * pulseMix, 0.0, 1.0)
    canvas.fillLinearGradient(
        rect: coreRect,
        x1: coreRect.midX, y1: 0.0,
        x2: coreRect.midX, y2: height,
        colors: [
            withAlpha(hotMagenta, railAlpha * 0.92),
            withAlpha(hotCore, railAlpha),
            withAlpha(hotMagenta, railAlpha * 0.92)
        ],
        locations: [0.0, 0.50, 1.0]
    )
}

/// Renders the three-stage Nitro strobe -> warp -> steady pure Nitro takeover HUD across `0..sp.width x 0..sp.height`.
/// Expects `stepNitroOverlayFX` to have been called for this frame by the host renderer.
public func drawNitroWarpOverlay(
    canvas: DashCanvas,
    fx: NitroOverlayFXState,
    s: TelemetrySnapshot,
    isLightTheme: Bool
) {
    let stMix = dClamp(fx.strobeMix, 0.0, 1.0)
    let sMix = dClamp(fx.shuttleMix, 0.0, 1.0)
    let tMix = dClamp(fx.takeoverMix, 0.0, 1.0)
    if stMix <= 0.006 && sMix <= 0.006 && tMix <= 0.006 {
        return
    }

    let sp = canvas.screen
    let W = sp.width
    let H = sp.height
    if W < 64.0 || H < 64.0 {
        return
    }

    let scalePx = dMin(W / 848.0, H / 480.0)
    let lineScale = dMax(0.85, scalePx)
    let intensity = fx.smoothedIntensity
    let darkSceneMix = isLightTheme ? smoothstep(dClamp(tMix / 0.64, 0.0, 1.0)) : 1.0

    let vpX = W * 0.5
    let vpY = H * 0.46
    let clearR = dMin(W, H) * 0.27

    canvas.save()
    canvas.clipRect(rect: DashRect(x: 0.0, y: 0.0, width: W, height: H))

    // 0. Stage 2 -> 3 Pure Nitro Abyssal-Violet Dissolve Backdrop (steady, non-flashing!):
    //    Reaches ~95%+ opacity by tMix=0.62 BEFORE the centered Pure Nitro speed numeral emerges,
    //    eliminating any double-speedometer ghosting during both entry and exit!
    let voidAlpha = smoothstep(dClamp(tMix / 0.64, 0.0, 1.0))
    if voidAlpha > 0.004 {
        canvas.fillRect(
            rect: DashRect(x: 0.0, y: 0.0, width: W, height: H),
            color: rgba(4.0, 2.0, 11.0, voidAlpha)
        )
        canvas.drawRadialGlow(
            cx: vpX,
            cy: vpY,
            radius: dMax(W, H) * 0.56,
            innerColor: rgba(96.0, 20.0, 196.0, dClamp(0.26 * voidAlpha, 0.0, 0.40)),
            outerColor: rgba(4.0, 2.0, 11.0, 0.0)
        )
    }

    // 1. Stage 1 (`0.00s .. 2.00s`) Leftmost (`x = 0`) & Rightmost (`x = W`) Explosive Strobe Strips:
    //    Flashes crisply between 0% and 100% during the 2-second pre-flash, and extinguishes completely once entering Nitro!
    if stMix > 0.006 {
        let pulse = nitroStrobePulseWave(phase: fx.strobePhase)
        let activePulseMix = stMix * pulse
        if activePulseMix > 0.01 {
            let bloomW = dClamp(136.0 * scalePx, 76.0, 186.0)
            let auraW = dClamp(38.0 * scalePx, 22.0, 52.0)
            let coreW = dClamp(14.0 * scalePx, 8.5, 19.0)

            drawNitroEdgeStrobeStrip(
                canvas: canvas,
                edgeX: 0.0,
                height: H,
                inwardSign: 1.0,
                bloomW: bloomW,
                auraW: auraW,
                coreW: coreW,
                pulseMix: activePulseMix,
                isLightTheme: isLightTheme
            )
            drawNitroEdgeStrobeStrip(
                canvas: canvas,
                edgeX: W,
                height: H,
                inwardSign: -1.0,
                bloomW: bloomW,
                auraW: auraW,
                coreW: coreW,
                pulseMix: activePulseMix,
                isLightTheme: isLightTheme
            )
        }
    }

    // 2. Stage 2 -> 3: 96 Full-Screen 3D Radial Purple Shuttle Streaks (steady intensity, zero strobe flicker)
    if sMix > 0.01 {
        let violetGlow = mixColor(rgba(112.0, 28.0, 224.0), rgba(138.0, 43.0, 255.0), darkSceneMix)
        let electricPurple = mixColor(rgba(136.0, 36.0, 238.0), rgba(176.0, 92.0, 255.0), darkSceneMix)
        let magentaStreak = mixColor(rgba(182.0, 24.0, 220.0), rgba(220.0, 68.0, 244.0), darkSceneMix)
        let coreLavender = mixColor(rgba(148.0, 26.0, 232.0), rgba(248.0, 228.0, 255.0), darkSceneMix)

        let aspectStretchX = dClamp((W / H) * 0.84, 1.20, 1.85)
        let streakCount = 96
        for i in 0..<streakCount {
            let baseAngle = (toDouble(i) + (hashUnit(i, 19) - 0.5) * 0.72) / toDouble(streakCount) * 2.0 * DASH_PI
            let laneSpeed = 0.66 + 0.68 * hashUnit(i, 31)
            let u = dRem(hashUnit(i, 47) + fx.shuttlePhase * laneSpeed, 1.0)

            let dx = dCos(baseAngle) * aspectStretchX
            let dy = dSin(baseAngle) * 0.96
            let r0 = clearR * dExp(u * 1.42)
            let len = (20.0 + 136.0 * u * u) * scalePx * (0.76 + 0.42 * intensity) * (0.45 + 0.55 * sMix)

            let x1 = vpX + dx * r0
            let y1 = vpY + dy * r0
            let x2 = vpX + dx * (r0 + len)
            let y2 = vpY + dy * (r0 + len)

            let fadeIn = dClamp(u / 0.15, 0.0, 1.0)
            let fadeOut = dClamp((1.0 - u) / 0.10, 0.0, 1.0)
            let baseAlpha = fadeIn * fadeOut * (0.38 + 0.62 * u) * sMix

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
                        color: withAlpha(coreLavender, dMin(0.98, baseAlpha * 0.94)),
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
    }

    // 3. Stage 2B -> 3 Pure Nitro Center HUD: Steady non-flashing giant speed & power readout (`tMix > 0.52`)
    let hudAlpha = smoothstep(dClamp((tMix - 0.52) / 0.48, 0.0, 1.0))
    if hudAlpha > 0.01 {
        let zoom = 0.86 + 0.14 * hudAlpha
        let speedInt = iClamp(roundInt(dMax(0.0, s.speedKmh)), 0, 999)
        let speedText = "\(speedInt)"
        let cx = W * 0.5
        let speedGlowAlpha = dClamp(0.68 * hudAlpha, 0.0, 0.92)

        if let rawWatts = s.vehiclePowerWatts {
            let speedSize = (speedInt >= 100 ? 164.0 : 192.0) * scalePx * zoom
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
            let powerSize = 40.0 * scalePx * zoom
            let powerY = H * (0.67 + 0.03 * hudAlpha)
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
            let speedSize = (speedInt >= 100 ? 170.0 : 198.0) * scalePx * zoom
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
