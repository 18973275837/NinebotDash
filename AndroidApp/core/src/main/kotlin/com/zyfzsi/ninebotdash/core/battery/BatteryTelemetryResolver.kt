// Copyright (c) 2026 Fancy (zyfzsi) <https://github.com/zyfzsi/NinebotDash>
// SPDX-License-Identifier: GPL-3.0-only
// Licensed under the GNU General Public License v3.0 with additional terms under Section 7 (see NOTICE).

package com.zyfzsi.ninebotdash.core.battery

import com.zyfzsi.ninebotdash.core.bms.BMSTelemetry
import kotlin.math.max

/**
 * Exact 1:1 Kotlin port of Swift `BatteryTelemetryResolver`.
 * Arbitrates Demo, Smart BMS, Xiaoha BLE broadcast, Ninebot BLE native SOC, and voltage + Ah simulated SOC.
 * Never falls back to phone battery when disconnected!
 */
class BatteryTelemetryResolver(
    xiaohaStaleTimeoutSec: Double = 180.0,
    xiaohaBackgroundHoldTimeoutSec: Double = 1800.0,
    bmsStaleTimeoutSec: Double = 15.0
) {
    val xiaohaStaleTimeoutSec: Double = max(30.0, xiaohaStaleTimeoutSec)
    val xiaohaBackgroundHoldTimeoutSec: Double = max(this.xiaohaStaleTimeoutSec, xiaohaBackgroundHoldTimeoutSec)
    val bmsStaleTimeoutSec: Double = max(5.0, bmsStaleTimeoutSec)
    private val estimator = VoltageBatteryEstimator()
    private var wasBleConnected = false

    fun resetEstimator() {
        estimator.reset()
    }

    fun resolve(
        isDemoMode: Boolean,
        demoPercent: Int?,
        demoVoltage: Double?,
        bleConnected: Boolean,
        bleBatteryPercent: Int?,
        bleVoltageVolts: Double?,
        blePowerWatts: Double?,
        xiaohaReading: XiaohaBatteryReading?,
        config: BatterySettingsConfig,
        uptimeSec: Double,
        allowStaleXiaohaHold: Boolean = false,
        bmsEnabled: Boolean = false,
        bmsConnected: Boolean = false,
        bmsTelemetry: BMSTelemetry? = null,
        bmsDeviceName: String? = null
    ): ResolvedBatteryState {
        if (isDemoMode) {
            return ResolvedBatteryState(
                percent = demoPercent?.coerceIn(0, 100),
                voltageVolts = demoVoltage,
                sourceKind = BatterySourceKind.DEMO,
                nominalVoltage = demoVoltage?.let { VoltageBatteryEstimator.detectNominalVoltage(it, config.batteryChemistry) },
                isEstimated = false,
                alwaysShowVoltage = false
            )
        }

        if (wasBleConnected && !bleConnected) {
            estimator.reset()
        }
        wasBleConnected = bleConnected

        val validBleVoltage = if (bleConnected && bleVoltageVolts != null && bleVoltageVolts in 25.0..125.0) {
            bleVoltageVolts
        } else {
            null
        }

        val voltageEstimate = validBleVoltage?.let { v ->
            estimator.update(v, blePowerWatts, config, uptimeSec)
        }

        // Priority 1: Direct Smart BMS (coulomb-counted SOC + direct pack voltage)
        if (bmsEnabled && bmsConnected && bmsTelemetry != null && bmsTelemetry.hasValidBatteryData) {
            val age = bmsTelemetry.lastUpdatedUptimeSec?.let { max(0.0, uptimeSec - it) } ?: 0.0
            if (age <= bmsStaleTimeoutSec) {
                val validBmsVoltage = bmsTelemetry.packVoltageVolts?.takeIf { it in 10.0..130.0 }
                val resolvedVoltage = validBmsVoltage ?: validBleVoltage
                val nominal = resolvedVoltage?.let {
                    VoltageBatteryEstimator.detectNominalVoltage(it, config.batteryChemistry)
                } ?: voltageEstimate?.nominalVoltage
                return ResolvedBatteryState(
                    percent = bmsTelemetry.socPercent?.coerceIn(0, 100),
                    voltageVolts = resolvedVoltage,
                    sourceKind = BatterySourceKind.SMART_BMS,
                    nominalVoltage = nominal,
                    isEstimated = false,
                    alwaysShowVoltage = resolvedVoltage != null,
                    bmsDeviceName = bmsDeviceName,
                    bmsProtocolLabel = bmsTelemetry.detectedProtocolLabel,
                    bmsCurrentAmps = bmsTelemetry.currentAmps,
                    bmsDeltaCellMv = bmsTelemetry.deltaCellMillivolts
                )
            }
        }

        val xiaohaAgeSec: Double? = if (config.xiaohaEnabled && xiaohaReading != null) {
            max(0.0, uptimeSec - xiaohaReading.observedUptimeSec)
        } else {
            null
        }
        val freshXiaoha: Pair<XiaohaBatteryReading, Double>? = if (xiaohaReading != null && xiaohaAgeSec != null && xiaohaAgeSec <= xiaohaStaleTimeoutSec) {
            xiaohaReading to xiaohaAgeSec
        } else {
            null
        }

        if (freshXiaoha != null) {
            return ResolvedBatteryState(
                percent = freshXiaoha.first.percent.coerceIn(0, 100),
                voltageVolts = validBleVoltage,
                sourceKind = BatterySourceKind.XIAOHA_BLE,
                nominalVoltage = voltageEstimate?.nominalVoltage,
                isEstimated = false,
                alwaysShowVoltage = validBleVoltage != null,
                xiaohaDeviceName = freshXiaoha.first.rawName,
                xiaohaAgeSec = freshXiaoha.second
            )
        }

        if (bleConnected && validBleVoltage != null && voltageEstimate != null) {
            val missingMeteringModule = (bleBatteryPercent == null || bleBatteryPercent == 0)
            if (config.forceVoltageSimulation || missingMeteringModule) {
                return ResolvedBatteryState(
                    percent = voltageEstimate.percent.coerceIn(0, 100),
                    voltageVolts = validBleVoltage,
                    sourceKind = BatterySourceKind.VOLTAGE_ESTIMATED,
                    nominalVoltage = voltageEstimate.nominalVoltage,
                    isEstimated = true,
                    alwaysShowVoltage = true
                )
            }
        }

        if (bleConnected && bleBatteryPercent != null && bleBatteryPercent > 0) {
            return ResolvedBatteryState(
                percent = bleBatteryPercent.coerceIn(0, 100),
                voltageVolts = validBleVoltage,
                sourceKind = BatterySourceKind.VEHICLE_BLE,
                nominalVoltage = voltageEstimate?.nominalVoltage,
                isEstimated = false,
                alwaysShowVoltage = validBleVoltage != null
            )
        }

        // Priority 3.5: Graceful background hold when OS suspends unfiltered Xiaoha BLE scanning
        // and no live vehicle BLE battery exists.
        if (allowStaleXiaohaHold &&
            config.xiaohaEnabled &&
            xiaohaReading != null &&
            xiaohaAgeSec != null &&
            xiaohaAgeSec <= xiaohaBackgroundHoldTimeoutSec
        ) {
            return ResolvedBatteryState(
                percent = xiaohaReading.percent.coerceIn(0, 100),
                voltageVolts = validBleVoltage,
                sourceKind = BatterySourceKind.XIAOHA_BLE,
                nominalVoltage = voltageEstimate?.nominalVoltage,
                isEstimated = false,
                alwaysShowVoltage = validBleVoltage != null,
                xiaohaDeviceName = xiaohaReading.rawName,
                xiaohaAgeSec = xiaohaAgeSec
            )
        }

        return ResolvedBatteryState(
            percent = null,
            voltageVolts = null,
            sourceKind = BatterySourceKind.NONE,
            nominalVoltage = null,
            isEstimated = false,
            alwaysShowVoltage = false
        )
    }
}
