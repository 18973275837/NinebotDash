// Copyright (c) 2026 Fancy (zyfzsi) <https://github.com/zyfzsi/NinebotDash>
// SPDX-License-Identifier: GPL-3.0-only
// Licensed under the GNU General Public License v3.0 with additional terms under Section 7 (see NOTICE).

package com.zyfzsi.ninebotdash.core.telemetry

import java.util.Locale
import kotlin.math.abs
import kotlin.math.exp
import kotlin.math.max
import kotlin.math.min

/** Trigger source mode for global Nitro Boost (`氮气加速`). */
enum class NitroTriggerMode(val rawValue: String, val displayName: String, val shortLabel: String) {
    AUTO("auto", "自动（原厂优先 / 算法兜底）", "自动"),
    ALGORITHM_ONLY("algorithm", "算法模拟（全车型通用）", "算法"),
    FACTORY_ONLY("factory", "仅原厂直读（0x5E）", "原厂");

    companion object {
        fun fromRaw(raw: String?): NitroTriggerMode {
            val key = raw?.trim()?.lowercase(Locale.US) ?: return AUTO
            return entries.firstOrNull { it.rawValue == key } ?: AUTO
        }
    }
}

/** Throttle / acceleration sensitivity preset for algorithmic Nitro mode. */
enum class NitroSensitivity(val rawValue: String, val displayName: String, val shortLabel: String) {
    CONSERVATIVE("conservative", "轻度（满把触发）", "轻度"),
    STANDARD("standard", "标准", "标准"),
    AGGRESSIVE("aggressive", "激进（灵敏）", "激进");

    companion object {
        fun fromRaw(raw: String?): NitroSensitivity {
            val key = raw?.trim()?.lowercase(Locale.US) ?: return STANDARD
            return entries.firstOrNull { it.rawValue == key } ?: STANDARD
        }
    }
}

/** User-facing global configuration for Nitro Boost. */
data class NitroBoostConfig(
    val enabled: Boolean = false,
    val mode: NitroTriggerMode = NitroTriggerMode.AUTO,
    val sensitivity: NitroSensitivity = NitroSensitivity.STANDARD,
    val algorithmCooldownEnabled: Boolean = true
) {
    companion object {
        val DEFAULT = NitroBoostConfig()
    }
}

/**
 * Dual-path Nitro Boost detector & virtual tank state machine (exact twin of Swift `NitroBoostEngine`).
 */
class NitroBoostEngine {
    companion object {
        const val UNLOCK_THRESHOLD_PERCENT = 50.0
        const val DRAIN_PERCENT_PER_SEC = 20.0
        const val RECHARGE_DELAY_SEC = 3.0
        const val POST_BURST_COOLDOWN_SEC = 5.0
        const val UNLIMITED_REFRACTORY_SEC = 1.5
        const val CRUISE_RECHARGE_PERCENT_PER_SEC = 4.5
        const val REGEN_RECHARGE_PERCENT_PER_SEC = 11.0

        fun inferReferencePowerFloor(nominalVoltage: Int?, voltageVolts: Double?): Double {
            if (nominalVoltage != null && nominalVoltage > 0) {
                if (nominalVoltage <= 48) return 650.0
                if (nominalVoltage <= 64) return 1200.0
                return 1800.0
            }
            if (voltageVolts != null && voltageVolts >= 20.0) {
                if (voltageVolts <= 57.5) return 650.0
                if (voltageVolts <= 69.5) return 1200.0
                return 1800.0
            }
            return 800.0
        }
    }

    // Factory path state
    private var sessionFactorySupported = false
    private var factorySmoothed = -1.0
    private var lastRawFactoryPct = -1
    private var lastProcessedFactoryUptime = -1.0
    private var factoryFlatPollCount = 0
    private var factoryAccelerating = false

    // Algorithmic path state
    private var virtualTankPercent = 100.0
    private var algoCooldownLocked = false
    private var algoActive = false
    private var rechargeDelayRemainingSec = 0.0
    private var reigniteCooldownRemainingSec = 0.0
    private var triggerHoldSec = 0.0
    private var holdDropGraceSec = 0.0
    private var learnedPeakWatts = 0.0
    private var fastPowerWatts = 0.0
    private var hasPowerHistory = false
    private var smoothedSpeedKmh = 0.0
    private var hasSpeedHistory = false
    private var smoothedAccelKmhPerSec = 0.0

    private var wasBleConnected = false
    private var wasSimulated = false

    fun reset() {
        sessionFactorySupported = false
        factorySmoothed = -1.0
        lastRawFactoryPct = -1
        lastProcessedFactoryUptime = -1.0
        factoryFlatPollCount = 0
        factoryAccelerating = false

        virtualTankPercent = 100.0
        algoCooldownLocked = false
        algoActive = false
        rechargeDelayRemainingSec = 0.0
        reigniteCooldownRemainingSec = 0.0
        triggerHoldSec = 0.0
        holdDropGraceSec = 0.0
        learnedPeakWatts = 0.0
        fastPowerWatts = 0.0
        hasPowerHistory = false
        smoothedSpeedKmh = 0.0
        hasSpeedHistory = false
        smoothedAccelKmhPerSec = 0.0
        wasBleConnected = false
        wasSimulated = false
    }

    fun step(
        config: NitroBoostConfig,
        dt: Double,
        speedKmh: Double,
        vehiclePowerWatts: Double?,
        longitudinalG: Double,
        batteryNominalVoltage: Int?,
        batteryVoltageVolts: Double?,
        bleConnected: Boolean,
        factoryNosPercent: Int?,
        factoryNosOpen: Boolean?,
        factoryNosUpdatedUptime: Double?,
        isSimulated: Boolean
    ): NitroReading {
        val simChanged = wasSimulated != isSimulated
        if (wasBleConnected != bleConnected || simChanged) {
            wasBleConnected = bleConnected
            wasSimulated = isSimulated
            resetFactoryState()
            if (simChanged) {
                hasSpeedHistory = false
                hasPowerHistory = false
            }
        }

        if (!config.enabled) {
            factoryAccelerating = false
            algoActive = false
            triggerHoldSec = 0.0
            holdDropGraceSec = 0.0
            return NitroReading()
        }

        val clampedDt = min(max(dt, 0.001), 0.25)
        val speed = max(0.0, speedKmh)

        if (hasSpeedHistory) {
            val prevSmoothed = smoothedSpeedKmh
            val sAlpha = 1.0 - exp(-clampedDt / 0.20)
            smoothedSpeedKmh += (speed - smoothedSpeedKmh) * sAlpha
            val rawAccel = min(max((smoothedSpeedKmh - prevSmoothed) / clampedDt, -45.0), 45.0)
            val aAlpha = 1.0 - exp(-clampedDt / 0.20)
            smoothedAccelKmhPerSec += (rawAccel - smoothedAccelKmhPerSec) * aAlpha
        } else {
            hasSpeedHistory = true
            smoothedSpeedKmh = speed
            smoothedAccelKmhPerSec = 0.0
        }

        if (!isSimulated && bleConnected && factoryNosPercent != null && factoryNosOpen != null) {
            if (factoryNosOpen || factoryNosPercent > 0) {
                sessionFactorySupported = true
            }
        }

        val useFactory = !isSimulated && bleConnected && (
            config.mode == NitroTriggerMode.FACTORY_ONLY ||
                (config.mode == NitroTriggerMode.AUTO && sessionFactorySupported)
            )

        if (config.mode == NitroTriggerMode.FACTORY_ONLY && !useFactory) {
            resetFactoryState()
            return NitroReading(
                isEnabled = true,
                hasTank = false,
                isOpen = false,
                isActive = false,
                levelPercent = 0.0,
                intensity = 0.0,
                isFactorySource = true
            )
        }

        if (useFactory) {
            algoActive = false
            triggerHoldSec = 0.0
            holdDropGraceSec = 0.0
            reigniteCooldownRemainingSec = max(0.0, reigniteCooldownRemainingSec - clampedDt)
            if (config.algorithmCooldownEnabled) {
                if (rechargeDelayRemainingSec > 0.0) {
                    rechargeDelayRemainingSec = max(0.0, rechargeDelayRemainingSec - clampedDt)
                } else {
                    virtualTankPercent = min(100.0, virtualTankPercent + CRUISE_RECHARGE_PERCENT_PER_SEC * clampedDt)
                    if (virtualTankPercent >= UNLOCK_THRESHOLD_PERCENT) {
                        algoCooldownLocked = false
                    }
                }
            } else {
                virtualTankPercent = 100.0
                algoCooldownLocked = false
                rechargeDelayRemainingSec = 0.0
            }
            return stepFactory(
                speed = speed,
                powerWatts = vehiclePowerWatts,
                nosPercent = factoryNosPercent,
                nosOpen = factoryNosOpen,
                nosUpdatedUptime = factoryNosUpdatedUptime
            )
        }

        return stepAlgorithm(
            config = config,
            dt = clampedDt,
            speed = speed,
            powerWatts = vehiclePowerWatts,
            longitudinalG = longitudinalG,
            nominalVoltage = batteryNominalVoltage,
            voltageVolts = batteryVoltageVolts
        )
    }

    private fun resetFactoryState() {
        sessionFactorySupported = false
        factorySmoothed = -1.0
        lastRawFactoryPct = -1
        lastProcessedFactoryUptime = -1.0
        factoryFlatPollCount = 0
        factoryAccelerating = false
    }

    private fun stepFactory(
        speed: Double,
        powerWatts: Double?,
        nosPercent: Int?,
        nosOpen: Boolean?,
        nosUpdatedUptime: Double?
    ): NitroReading {
        if (nosPercent == null || nosOpen == null) {
            factoryAccelerating = false
            return NitroReading(
                isEnabled = true,
                hasTank = sessionFactorySupported,
                isOpen = false,
                isActive = false,
                levelPercent = 0.0,
                intensity = 0.0,
                isFactorySource = true
            )
        }

        val clampedPct = nosPercent.coerceIn(0, 100)
        val level = clampedPct.toDouble()

        if (!nosOpen || clampedPct <= 0 || speed < 2.0 || (powerWatts ?: 0.0) < -35.0) {
            factoryAccelerating = false
            if (clampedPct <= 0) {
                factorySmoothed = -1.0
                lastRawFactoryPct = 0
            } else if (factorySmoothed > level) {
                factorySmoothed = level
            }
            factoryFlatPollCount = 0
            if (nosUpdatedUptime != null) {
                lastProcessedFactoryUptime = nosUpdatedUptime
            }
            return NitroReading(
                isEnabled = true,
                hasTank = true,
                isOpen = nosOpen,
                isActive = false,
                levelPercent = level,
                intensity = 0.0,
                isFactorySource = true
            )
        }

        val isNewPacket = if (nosUpdatedUptime != null) {
            val fresh = abs(nosUpdatedUptime - lastProcessedFactoryUptime) > 1e-6
            if (fresh) lastProcessedFactoryUptime = nosUpdatedUptime
            fresh
        } else {
            clampedPct != lastRawFactoryPct
        }

        if (isNewPacket) {
            if (factorySmoothed < 0.0) {
                factorySmoothed = level
                factoryAccelerating = false
                factoryFlatPollCount = 0
            } else if (clampedPct > lastRawFactoryPct && lastRawFactoryPct >= 0) {
                factorySmoothed = 0.2 * level + 0.8 * factorySmoothed
                factoryAccelerating = false
                factoryFlatPollCount = 0
            } else {
                if (clampedPct == lastRawFactoryPct) {
                    factoryFlatPollCount += 1
                } else {
                    factoryFlatPollCount = 0
                }
                val old = factorySmoothed
                val smoothed = 0.2 * level + 0.8 * old
                factorySmoothed = smoothed
                if (factoryFlatPollCount >= 2) {
                    factoryAccelerating = false
                    factorySmoothed = level
                } else {
                    factoryAccelerating = (old - smoothed) >= 0.05 && nosOpen
                }
            }
            lastRawFactoryPct = clampedPct
        }

        return NitroReading(
            isEnabled = true,
            hasTank = true,
            isOpen = nosOpen,
            isActive = factoryAccelerating,
            levelPercent = level,
            intensity = if (factoryAccelerating) 1.0 else 0.0,
            isFactorySource = true
        )
    }

    private fun exitAlgoBurst(depleted: Boolean, cooldownEnabled: Boolean) {
        algoActive = false
        triggerHoldSec = 0.0
        holdDropGraceSec = 0.0
        if (cooldownEnabled) {
            rechargeDelayRemainingSec = RECHARGE_DELAY_SEC
            reigniteCooldownRemainingSec = POST_BURST_COOLDOWN_SEC
            if (depleted || virtualTankPercent < UNLOCK_THRESHOLD_PERCENT) {
                algoCooldownLocked = true
            }
        } else {
            rechargeDelayRemainingSec = 0.0
            reigniteCooldownRemainingSec = UNLIMITED_REFRACTORY_SEC
            algoCooldownLocked = false
        }
    }

    private fun stepAlgorithm(
        config: NitroBoostConfig,
        dt: Double,
        speed: Double,
        powerWatts: Double?,
        longitudinalG: Double,
        nominalVoltage: Int?,
        voltageVolts: Double?
    ): NitroReading {
        val voltageFloor = inferReferencePowerFloor(nominalVoltage, voltageVolts)

        var dPowerDt = 0.0
        if (powerWatts != null) {
            if (hasPowerHistory) {
                val prevFast = fastPowerWatts
                val pAlpha = 1.0 - exp(-dt / 0.10)
                fastPowerWatts += (powerWatts - fastPowerWatts) * pAlpha
                dPowerDt = (fastPowerWatts - prevFast) / dt
            } else {
                hasPowerHistory = true
                fastPowerWatts = powerWatts
            }

            val basePeak = max(learnedPeakWatts, voltageFloor)
            learnedPeakWatts = if (fastPowerWatts > basePeak) {
                val upAlpha = 1.0 - exp(-dt / 0.22)
                basePeak + (fastPowerWatts - basePeak) * upAlpha
            } else {
                max(voltageFloor, basePeak * (1.0 - 0.00025 * dt))
            }
        } else {
            hasPowerHistory = false
        }

        val effectiveRefPower = max(voltageFloor, learnedPeakWatts)

        val entryPowerRatio: Double
        val holdPowerRatio: Double
        val entryMinAccelForPower: Double
        val entryG: Double
        val entryAccel: Double
        val debounceSec: Double
        when (config.sensitivity) {
            NitroSensitivity.AGGRESSIVE -> {
                entryPowerRatio = 0.72
                holdPowerRatio = 0.50
                entryMinAccelForPower = 1.8
                entryG = 0.16
                entryAccel = 4.6
                debounceSec = 0.22
            }
            NitroSensitivity.STANDARD -> {
                entryPowerRatio = 0.82
                holdPowerRatio = 0.58
                entryMinAccelForPower = 2.8
                entryG = 0.20
                entryAccel = 5.8
                debounceSec = 0.30
            }
            NitroSensitivity.CONSERVATIVE -> {
                entryPowerRatio = 0.90
                holdPowerRatio = 0.66
                entryMinAccelForPower = 4.0
                entryG = 0.26
                entryAccel = 7.2
                debounceSec = 0.38
            }
        }

        val brakingOrStopped: Boolean
        val isRegen: Boolean
        if (powerWatts != null) {
            isRegen = powerWatts < -40.0
            val lowPowerCutoff = powerWatts < max(200.0, effectiveRefPower * holdPowerRatio * 0.6)
            brakingOrStopped = speed < 5.0 ||
                powerWatts < -25.0 ||
                (powerWatts < 150.0 && longitudinalG < -0.14) ||
                (lowPowerCutoff && smoothedAccelKmhPerSec < -3.5) ||
                smoothedAccelKmhPerSec < -6.5
        } else {
            isRegen = longitudinalG < -0.12
            brakingOrStopped = speed < 5.0 ||
                smoothedAccelKmhPerSec < -3.5 ||
                longitudinalG < -0.16
        }

        val rawTrigger: Boolean
        val rawHold: Boolean
        val rawIntensity: Double

        if (powerWatts != null) {
            val ratio = powerWatts / max(300.0, effectiveRefPower)
            val highOutputTrigger = speed >= 10.0 &&
                ratio >= entryPowerRatio &&
                smoothedAccelKmhPerSec >= entryMinAccelForPower
            val punchTrigger = speed >= 8.0 &&
                ratio >= (entryPowerRatio - 0.10) &&
                dPowerDt >= 0.55 * effectiveRefPower &&
                smoothedAccelKmhPerSec >= max(4.2, entryMinAccelForPower + 1.6)
            rawTrigger = !brakingOrStopped && powerWatts > 80.0 && (highOutputTrigger || punchTrigger)
            rawHold = !brakingOrStopped &&
                powerWatts > 80.0 &&
                ratio >= holdPowerRatio &&
                (smoothedAccelKmhPerSec >= 0.4 || (ratio >= 0.86 && smoothedAccelKmhPerSec >= -0.4))
            val norm = (ratio - holdPowerRatio) / max(0.20, 1.0 - holdPowerRatio)
            rawIntensity = min(1.0, max(0.72, 0.72 + norm * 0.28))
        } else {
            rawTrigger = !brakingOrStopped &&
                speed >= 12.0 &&
                (smoothedAccelKmhPerSec >= entryAccel ||
                    (longitudinalG >= entryG && smoothedAccelKmhPerSec >= entryAccel * 0.55))
            rawHold = !brakingOrStopped &&
                speed >= 8.0 &&
                (smoothedAccelKmhPerSec >= max(1.5, entryAccel * 0.32) ||
                    (longitudinalG >= max(0.08, entryG * 0.45) && smoothedAccelKmhPerSec >= 0.8))
            rawIntensity = min(1.0, max(0.75, longitudinalG / max(0.20, entryG * 1.6)))
        }

        return if (config.algorithmCooldownEnabled) {
            if (!algoActive) {
                reigniteCooldownRemainingSec = max(0.0, reigniteCooldownRemainingSec - dt)
                if (algoCooldownLocked && virtualTankPercent >= UNLOCK_THRESHOLD_PERCENT) {
                    algoCooldownLocked = false
                }
                val canIgnite = !algoCooldownLocked &&
                    virtualTankPercent >= UNLOCK_THRESHOLD_PERCENT &&
                    reigniteCooldownRemainingSec <= 0.0

                if (canIgnite && rawTrigger) {
                    triggerHoldSec += dt
                    if (triggerHoldSec >= debounceSec) {
                        algoActive = true
                        holdDropGraceSec = 0.0
                        rechargeDelayRemainingSec = 0.0
                    }
                } else {
                    triggerHoldSec = max(0.0, triggerHoldSec - dt * 2.0)
                }

                if (!algoActive) {
                    if (rechargeDelayRemainingSec > 0.0) {
                        rechargeDelayRemainingSec = max(0.0, rechargeDelayRemainingSec - dt)
                    } else {
                        val rate = if (isRegen) REGEN_RECHARGE_PERCENT_PER_SEC else CRUISE_RECHARGE_PERCENT_PER_SEC
                        virtualTankPercent = min(100.0, virtualTankPercent + rate * dt)
                        if (algoCooldownLocked && virtualTankPercent >= UNLOCK_THRESHOLD_PERCENT) {
                            algoCooldownLocked = false
                        }
                    }
                }
            } else {
                virtualTankPercent = max(0.0, virtualTankPercent - DRAIN_PERCENT_PER_SEC * dt)
                if (virtualTankPercent <= 0.01) {
                    virtualTankPercent = 0.0
                    exitAlgoBurst(depleted = true, cooldownEnabled = true)
                } else if (brakingOrStopped) {
                    exitAlgoBurst(depleted = false, cooldownEnabled = true)
                } else if (!rawHold) {
                    holdDropGraceSec += dt
                    if (holdDropGraceSec >= 0.28) {
                        exitAlgoBurst(depleted = false, cooldownEnabled = true)
                    }
                } else {
                    holdDropGraceSec = 0.0
                }
            }

            val isReadyOrOpen = algoActive || (
                !algoCooldownLocked &&
                    reigniteCooldownRemainingSec <= 0.0 &&
                    virtualTankPercent >= UNLOCK_THRESHOLD_PERCENT
                )
            NitroReading(
                isEnabled = true,
                hasTank = true,
                isOpen = isReadyOrOpen,
                isActive = algoActive,
                levelPercent = virtualTankPercent,
                intensity = if (algoActive) rawIntensity else 0.0,
                isFactorySource = false
            )
        } else {
            algoCooldownLocked = false
            rechargeDelayRemainingSec = 0.0
            virtualTankPercent = 100.0

            if (!algoActive) {
                reigniteCooldownRemainingSec = max(0.0, reigniteCooldownRemainingSec - dt)
                if (reigniteCooldownRemainingSec <= 0.0 && rawTrigger) {
                    triggerHoldSec += dt
                    if (triggerHoldSec >= debounceSec) {
                        algoActive = true
                        holdDropGraceSec = 0.0
                    }
                } else {
                    triggerHoldSec = max(0.0, triggerHoldSec - dt * 2.0)
                }
            } else if (brakingOrStopped) {
                exitAlgoBurst(depleted = false, cooldownEnabled = false)
            } else if (!rawHold) {
                holdDropGraceSec += dt
                if (holdDropGraceSec >= 0.28) {
                    exitAlgoBurst(depleted = false, cooldownEnabled = false)
                }
            } else {
                holdDropGraceSec = 0.0
            }

            NitroReading(
                isEnabled = true,
                hasTank = true,
                isOpen = true,
                isActive = algoActive,
                levelPercent = 100.0,
                intensity = if (algoActive) rawIntensity else 0.0,
                isFactorySource = false
            )
        }
    }
}
