package com.zyfzsi.ninebotdash.core.ble

import kotlin.math.max
import kotlin.math.min

data class NinebotRegisterSpec(
    val board: Int,
    val register: Int,
    val length: Int = 2,
    val enabled: Boolean = true
)

enum class NinebotTelemetryField(val rawValue: String, val displayName: String) {
    SPEED("speed", "实时车速"),
    POWER("power", "实时功率"),
    BATTERY("battery", "车辆电量"),
    VOLTAGE("voltage", "电池电压"),
    ESTIMATED_RANGE("estimatedRange", "预估续航"),
    REMAINING_RANGE("remainingRange", "剩余续航"),
    TRIP_MAX_SPEED("tripMaxSpeed", "本次极速"),
    TRIP_AVG_SPEED("tripAvgSpeed", "本次均速"),
    TRIP_DISTANCE("tripDistance", "本次里程"),
    TRIP_DURATION("tripDuration", "本次时长"),
    DIS_STATUS("disStatus", "车辆状态"),
    MAIN_POWER("mainPower", "主电源状态");

    val isHighFrequency: Boolean get() = this == SPEED || this == POWER
}

data class VoltageProbeCandidate(
    val spec: NinebotRegisterSpec,
    val scale: Double,
    val label: String
)

/**
 * Power register (`0x01:0xBD`) decoding mode.
 * - `STANDARD`: Factory Ninebot signed 16-bit integer in 1 W units (supports negative regen).
 * - `UNSIGNED_TENTH_WATT`: Third-party controllers (e.g., SPD) encoding unsigned 16-bit power in 0.1 W units (0..6553.5 W).
 */
enum class NinebotPowerDecodingMode(
    val rawValue: String,
    val displayName: String,
    val diagnosticLabel: String
) {
    STANDARD("standard", "标准模式（原厂默认）", "标准(i16×1W)"),
    UNSIGNED_TENTH_WATT("unsigned_tenth_watt", "第三方控制器兼容（SPD 等）", "SPD兼容(u16×0.1W)");

    companion object {
        fun fromRaw(raw: String?): NinebotPowerDecodingMode =
            entries.firstOrNull { it.rawValue == raw } ?: STANDARD
    }
}

data class NinebotVehicleProfile(
    val preset: Preset = Preset.MAINSTREAM_TWO_WHEELER,
    val bleBoard: Int = 0x04,
    val disBoard: Int = 0x01,
    val vcuBoard: Int = 0x09,
    val tftBoard: Int = 0x23,
    val speedReg: NinebotRegisterSpec = NinebotRegisterSpec(disBoard, 0x26, 2),
    val powerReg: NinebotRegisterSpec = NinebotRegisterSpec(disBoard, 0xBD, 2),
    val powerDecodingMode: NinebotPowerDecodingMode = NinebotPowerDecodingMode.STANDARD,
    val batteryReg: NinebotRegisterSpec = NinebotRegisterSpec(disBoard, 0xB5, 2),
    val voltageReg: NinebotRegisterSpec = NinebotRegisterSpec(disBoard, 0x33, 2),
    val voltageScale: Double = 0.01,
    val autoProbeVoltageRegister: Boolean = true,
    val estimatedRangeReg: NinebotRegisterSpec = NinebotRegisterSpec(disBoard, 0xAF, 2),
    val remainingRangeReg: NinebotRegisterSpec = NinebotRegisterSpec(disBoard, 0x25, 2),
    val tripMaxSpeedReg: NinebotRegisterSpec = NinebotRegisterSpec(disBoard, 0x24, 2),
    val tripAvgSpeedReg: NinebotRegisterSpec = NinebotRegisterSpec(disBoard, 0x27, 2),
    val tripDistanceReg: NinebotRegisterSpec = NinebotRegisterSpec(disBoard, 0xB9, 2),
    val tripDurationReg: NinebotRegisterSpec = NinebotRegisterSpec(disBoard, 0xBA, 2),
    val disStatusReg: NinebotRegisterSpec = NinebotRegisterSpec(disBoard, 0xB2, 2),
    val mainPowerReg: NinebotRegisterSpec = NinebotRegisterSpec(vcuBoard, 0x03, 2)
) {
    enum class Preset(val rawValue: String, val displayName: String) {
        MAINSTREAM_TWO_WHEELER("mainstream_2w", "主流电动二轮（Mz / Mmax2 / N3 等 · 默认）"),
        SCOOTER_GT3_SERIES("scooter_gt3", "滑板车系列（GT3 / G3 / ZT3 等）"),
        CUSTOM("custom", "自定义车型参数");

        companion object {
            fun fromRaw(raw: String?): Preset = entries.firstOrNull { it.rawValue == raw } ?: MAINSTREAM_TWO_WHEELER
        }
    }

    fun spec(field: NinebotTelemetryField): NinebotRegisterSpec = when (field) {
        NinebotTelemetryField.SPEED -> speedReg
        NinebotTelemetryField.POWER -> powerReg
        NinebotTelemetryField.BATTERY -> batteryReg
        NinebotTelemetryField.VOLTAGE -> voltageReg
        NinebotTelemetryField.ESTIMATED_RANGE -> estimatedRangeReg
        NinebotTelemetryField.REMAINING_RANGE -> remainingRangeReg
        NinebotTelemetryField.TRIP_MAX_SPEED -> tripMaxSpeedReg
        NinebotTelemetryField.TRIP_AVG_SPEED -> tripAvgSpeedReg
        NinebotTelemetryField.TRIP_DISTANCE -> tripDistanceReg
        NinebotTelemetryField.TRIP_DURATION -> tripDurationReg
        NinebotTelemetryField.DIS_STATUS -> disStatusReg
        NinebotTelemetryField.MAIN_POWER -> mainPowerReg
    }

    /** Ordered read-only voltage register candidates (never probes DIS 0x01:0x1A which is firmware version). */
    val voltageProbeCandidates: List<VoltageProbeCandidate>
        get() {
            val effScale = if (voltageScale > 0.0) voltageScale else 0.01
            val disHex = String.format(java.util.Locale.US, "%02X", disBoard)
            val list = mutableListOf(
                VoltageProbeCandidate(
                    spec = voltageReg,
                    scale = effScale,
                    label = String.format(java.util.Locale.US, "主电压 0x%02X:0x%02X", voltageReg.board, voltageReg.register)
                )
            )
            if (autoProbeVoltageRegister) {
                val defaults = listOf(
                    VoltageProbeCandidate(NinebotRegisterSpec(disBoard, 0x33, 2), 0.01, "DIS 包电压 0x$disHex:0x33"),
                    VoltageProbeCandidate(NinebotRegisterSpec(0x07, 0x1A, 2), 0.01, "BMS1 电压 0x07:0x1A"),
                    VoltageProbeCandidate(NinebotRegisterSpec(0x06, 0x1A, 2), 0.01, "BMS2 电压 0x06:0x1A"),
                    VoltageProbeCandidate(NinebotRegisterSpec(0x05, 0x1A, 2), 0.01, "BMS3 电压 0x05:0x1A"),
                    VoltageProbeCandidate(NinebotRegisterSpec(disBoard, 0xB1, 2), 0.01, "DIS 铅酸电压 0x$disHex:0xB1")
                )
                for (cand in defaults) {
                    if (list.none { it.spec.board == cand.spec.board && it.spec.register == cand.spec.register }) {
                        list.add(cand)
                    }
                }
            }
            return list
        }

    fun withBoardOverrides(ble: Int, dis: Int, vcu: Int, tft: Int): NinebotVehicleProfile {
        val oldDis = disBoard
        val oldVcu = vcuBoard
        fun remapDis(r: NinebotRegisterSpec) = if (r.board == oldDis) r.copy(board = dis) else r
        fun remapVcu(r: NinebotRegisterSpec) = if (r.board == oldVcu) r.copy(board = vcu) else r
        return copy(
            preset = Preset.CUSTOM,
            bleBoard = ble and 0xFF,
            disBoard = dis and 0xFF,
            vcuBoard = vcu and 0xFF,
            tftBoard = tft and 0xFF,
            speedReg = remapDis(speedReg),
            powerReg = remapDis(powerReg),
            batteryReg = remapDis(batteryReg),
            voltageReg = remapDis(voltageReg),
            estimatedRangeReg = remapDis(estimatedRangeReg),
            remainingRangeReg = remapDis(remainingRangeReg),
            tripMaxSpeedReg = remapDis(tripMaxSpeedReg),
            tripAvgSpeedReg = remapDis(tripAvgSpeedReg),
            tripDistanceReg = remapDis(tripDistanceReg),
            tripDurationReg = remapDis(tripDurationReg),
            disStatusReg = remapDis(disStatusReg),
            mainPowerReg = remapVcu(mainPowerReg)
        )
    }

    companion object {
        val DEFAULT_TWO_WHEELER = NinebotVehicleProfile(
            preset = Preset.MAINSTREAM_TWO_WHEELER,
            bleBoard = 0x04, disBoard = 0x01, vcuBoard = 0x09, tftBoard = 0x23
        )
        val SCOOTER_GT3 = NinebotVehicleProfile(
            preset = Preset.SCOOTER_GT3_SERIES,
            bleBoard = 0x04, disBoard = 0x01, vcuBoard = 0x16, tftBoard = 0x23
        )
    }
}

data class VehicleBLETelemetry(
    val speedKmh: Double? = null,
    val powerWatts: Double? = null,
    val peakPowerWatts: Double = 0.0,
    val peakRegenWatts: Double = 0.0,
    val batteryPercent: Int? = null,
    val packVoltageVolts: Double? = null,
    val activeVoltageSourceDesc: String? = null,
    val estimatedRangeKm: Double? = null,
    val remainingRangeKm: Double? = null,
    val tripMaxSpeedKmh: Double? = null,
    val tripAvgSpeedKmh: Double? = null,
    val tripDistanceKm: Double? = null,
    val tripDurationSec: Double? = null,
    val disStatusRaw: Int? = null,
    val mainPowerRaw: Int? = null,
    val lastSpeedUpdatedMs: Long? = null,
    val lastSpeedUpdatedUptimeSec: Double? = null,
    val lastUpdatedMs: Long? = null
) {
    val preferredRangeKm: Double? get() = remainingRangeKm ?: estimatedRangeKm

    /** Real-scooter verified (`mzmix25` DIS `0x01:0xB2`): bit 1 (`0x0002`) is `1` when locked/powered off, `0` when unlocked/on. */
    val isVehicleLocked: Boolean? get() = disStatusRaw?.let { (it and 0x0002) != 0 }

    /** Unified vehicle power-on state: prefers verified DIS `0x01:0xB2` lock bit, falling back to VCU `0x09:0x03 != 0`. */
    val effectiveVehiclePoweredOn: Boolean?
        get() = isVehicleLocked?.let { !it } ?: mainPowerRaw?.let { it != 0 }

    fun clearField(field: NinebotTelemetryField): VehicleBLETelemetry = when (field) {
        NinebotTelemetryField.SPEED -> copy(speedKmh = null, lastSpeedUpdatedMs = null, lastSpeedUpdatedUptimeSec = null)
        NinebotTelemetryField.POWER -> copy(powerWatts = null)
        NinebotTelemetryField.BATTERY -> copy(batteryPercent = null)
        NinebotTelemetryField.VOLTAGE -> copy(packVoltageVolts = null, activeVoltageSourceDesc = null)
        NinebotTelemetryField.ESTIMATED_RANGE -> copy(estimatedRangeKm = null)
        NinebotTelemetryField.REMAINING_RANGE -> copy(remainingRangeKm = null)
        NinebotTelemetryField.TRIP_MAX_SPEED -> copy(tripMaxSpeedKmh = null)
        NinebotTelemetryField.TRIP_AVG_SPEED -> copy(tripAvgSpeedKmh = null)
        NinebotTelemetryField.TRIP_DISTANCE -> copy(tripDistanceKm = null)
        NinebotTelemetryField.TRIP_DURATION -> copy(tripDurationSec = null)
        NinebotTelemetryField.DIS_STATUS -> copy(disStatusRaw = null)
        NinebotTelemetryField.MAIN_POWER -> copy(mainPowerRaw = null)
    }

    fun clearLiveReadings(): VehicleBLETelemetry = copy(
        speedKmh = null,
        powerWatts = null,
        batteryPercent = null,
        packVoltageVolts = null,
        activeVoltageSourceDesc = null,
        estimatedRangeKm = null,
        remainingRangeKm = null,
        disStatusRaw = null,
        mainPowerRaw = null,
        lastSpeedUpdatedMs = null,
        lastSpeedUpdatedUptimeSec = null
    )

    fun clearPowerReadings(): VehicleBLETelemetry = copy(
        powerWatts = null,
        peakPowerWatts = 0.0,
        peakRegenWatts = 0.0
    )

    fun applyDecodedPayload(
        payload: ByteArray,
        field: NinebotTelemetryField,
        voltageScale: Double = 0.01,
        voltageSourceDesc: String? = null,
        powerDecodingMode: NinebotPowerDecodingMode = NinebotPowerDecodingMode.STANDARD,
        nowMs: Long = System.currentTimeMillis(),
        uptimeSec: Double = System.nanoTime() / 1_000_000_000.0
    ): Pair<Boolean, VehicleBLETelemetry> {
        if (payload.size < 2) return false to this
        val u16 = (payload[0].toInt() and 0xFF) or ((payload[1].toInt() and 0xFF) shl 8)
        val i16 = u16.toShort().toInt()
        val updated = when (field) {
            NinebotTelemetryField.SPEED -> copy(
                speedKmh = u16 * 0.1,
                lastSpeedUpdatedMs = nowMs,
                lastSpeedUpdatedUptimeSec = uptimeSec,
                lastUpdatedMs = nowMs
            )
            NinebotTelemetryField.POWER -> {
                val watts = when (powerDecodingMode) {
                    NinebotPowerDecodingMode.STANDARD -> i16.toDouble()
                    NinebotPowerDecodingMode.UNSIGNED_TENTH_WATT -> u16 * 0.1
                }
                copy(
                    powerWatts = watts,
                    peakPowerWatts = max(peakPowerWatts, watts),
                    peakRegenWatts = min(peakRegenWatts, watts),
                    lastUpdatedMs = nowMs
                )
            }
            NinebotTelemetryField.BATTERY -> copy(batteryPercent = min(max(u16, 0), 100), lastUpdatedMs = nowMs)
            NinebotTelemetryField.VOLTAGE -> {
                val scale = if (voltageScale > 0.0) voltageScale else 0.01
                val volts = u16 * scale
                if (volts < 25.0 || volts > 115.0) return false to this
                copy(
                    packVoltageVolts = volts,
                    activeVoltageSourceDesc = voltageSourceDesc ?: activeVoltageSourceDesc,
                    lastUpdatedMs = nowMs
                )
            }
            NinebotTelemetryField.ESTIMATED_RANGE -> copy(estimatedRangeKm = u16 * 0.1, lastUpdatedMs = nowMs)
            NinebotTelemetryField.REMAINING_RANGE -> copy(remainingRangeKm = u16 * 0.1, lastUpdatedMs = nowMs)
            NinebotTelemetryField.TRIP_MAX_SPEED -> copy(tripMaxSpeedKmh = u16 * 0.1, lastUpdatedMs = nowMs)
            NinebotTelemetryField.TRIP_AVG_SPEED -> copy(tripAvgSpeedKmh = u16 * 0.1, lastUpdatedMs = nowMs)
            // Verified on Ninebot two-wheelers: DIS 0x01:0xB9 is in 0.1 km (100 m) units.
            NinebotTelemetryField.TRIP_DISTANCE -> copy(tripDistanceKm = u16 * 0.1, lastUpdatedMs = nowMs)
            NinebotTelemetryField.TRIP_DURATION -> copy(tripDurationSec = u16.toDouble(), lastUpdatedMs = nowMs)
            NinebotTelemetryField.DIS_STATUS -> copy(disStatusRaw = u16, lastUpdatedMs = nowMs)
            NinebotTelemetryField.MAIN_POWER -> copy(mainPowerRaw = u16, lastUpdatedMs = nowMs)
        }
        return true to updated
    }
}
