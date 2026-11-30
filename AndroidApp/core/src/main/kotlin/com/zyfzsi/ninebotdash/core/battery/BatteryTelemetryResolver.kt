package com.zyfzsi.ninebotdash.core.battery

import kotlin.math.max

/**
 * Exact 1:1 Kotlin port of Swift `BatteryTelemetryResolver`.
 * Arbitrates Demo, Xiaoha BLE broadcast, Ninebot BLE native SOC, and voltage + Ah simulated SOC.
 * Never falls back to phone battery when disconnected!
 */
class BatteryTelemetryResolver(
    xiaohaStaleTimeoutSec: Double = 180.0,
    xiaohaBackgroundHoldTimeoutSec: Double = 1800.0
) {
    val xiaohaStaleTimeoutSec: Double = max(30.0, xiaohaStaleTimeoutSec)
    val xiaohaBackgroundHoldTimeoutSec: Double = max(this.xiaohaStaleTimeoutSec, xiaohaBackgroundHoldTimeoutSec)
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
        allowStaleXiaohaHold: Boolean = false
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
