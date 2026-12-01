package com.zyfzsi.ninebotdash.core.telemetry

import com.zyfzsi.ninebotdash.core.battery.BatterySourceKind
import com.zyfzsi.ninebotdash.core.navigation.CyclingNavigationEngine
import com.zyfzsi.ninebotdash.core.navigation.NavigationHUDState
import java.util.Locale
import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToInt
import kotlin.math.sin

/** Active primary speed/telemetry source feeding the dashboard. */
enum class TelemetrySource(val rawValue: String, val shortLabel: String) {
    DEMO("demo", "模拟"),
    GPS_IMU("gps_imu", "GPS"),
    VEHICLE_BLE("vehicle_ble", "BLE"),
    EXTERNAL_CONTROLLER("external_controller", "外控");

    val isDirectBLE: Boolean
        get() = this == VEHICLE_BLE || this == EXTERNAL_CONTROLLER

    companion object {
        fun fromRaw(raw: String?): TelemetrySource? = entries.firstOrNull { it.rawValue == raw }
    }
}

/** Available visual styles rendered to the 848x480 Ninebot 5-inch TFT screen. */
enum class DashboardTheme(
    val rawValue: String,
    val displayName: String,
    val subtitle: String,
    val shortTag: String
) {
    CYBER_SPORT("cyber", "运动霓虹", "双弧速度表 · 电机功率 · 速度曲线", "霓虹圆弧"),
    TRACK_PRO("track", "赛道遥测", "顶部转速条 · 实时功率 · 赛用遥测", "赛道转速条"),
    DAYLIGHT_CLEAN("daylight", "极简高亮", "超大高对比字号 · 强光直视清晰", "强光白底"),
    MOTO_SPORT("motosport", "Moto Sport", "机车运动 TFT · 150pt 主车速 · 全宽速度带", "机车 TFT 运动"),
    HYPERDRIVE("hyper", "超维引擎", "曲速星流 · 反应堆速度环 · 随速旋转涡轮", "曲速反应堆"),
    BLADE_SPORT("blade", "锋线竞速", "折线功率条 · 超大斜体车速 · 橙黑运动风", "折线功率条"),
    KINETIK_RACE("kinetik", "动能竞速", "中置功率弧环 · 红白竞速美学 · 峰值动态光晕", "中置功率环"),
    VIRTUAL_COCKPIT("cockpit", "超跑座舱", "金属红针表盘 · 左上大功率圆表 · 双侧对称数据区", "金属红针表盘"),
    NAV_HUD("navhud", "战机导航", "左对称高德地图 · 对称T型战机HUD · 骑行转向指引", "对称地图导航"),
    WARP_TUNNEL("warp", "曲速穿梭", "动态3D曲速隧道 · 随速星流穿梭 · 等离子能量翼", "动态科幻穿梭");

    /** Themes with continuous ambient motion keep a smooth ~12 FPS idle cadence when parked. */
    val isContinuousDynamic: Boolean
        get() = this == WARP_TUNNEL

    companion object {
        fun fromRaw(raw: String?): DashboardTheme? {
            val key = raw?.trim()?.lowercase(Locale.US) ?: return null
            if (key == "bmw") return MOTO_SPORT
            return entries.firstOrNull { it.rawValue == key }
        }
    }
}

/** Immutable telemetry frame consumed by the offscreen renderer. */
data class TelemetrySnapshot(
    val speedKmh: Double = 0.0,
    val maxSpeedKmh: Double = 0.0,
    val avgSpeedKmh: Double = 0.0,
    val tripDistanceKm: Double = 0.0,
    val tripDurationSec: Double = 0.0,
    val altitudeMeters: Double = 0.0,
    val headingDegrees: Double = 0.0,
    val gpsAccuracyMeters: Double = -1.0,
    val hasGPSFix: Boolean = false,
    val leanAngleDeg: Double = 0.0,
    val maxLeftLeanDeg: Double = 0.0,
    val maxRightLeanDeg: Double = 0.0,
    val longitudinalG: Double = 0.0,
    val telemetrySource: TelemetrySource = TelemetrySource.GPS_IMU,
    val vehiclePowerWatts: Double? = null,
    val peakPowerWatts: Double = 0.0,
    val peakRegenWatts: Double = 0.0,
    val vehicleBatteryPercent: Int? = null,
    val vehicleBatteryVoltage: Double? = null,
    val batterySourceKind: BatterySourceKind = BatterySourceKind.NONE,
    val batteryNominalVoltage: Int? = null,
    val batteryIsEstimated: Boolean = false,
    val vehicleRangeKm: Double? = null,
    val vehicleMainPowerOn: Boolean? = null,
    val bleConnected: Boolean = false,
    val batteryLevel: Double = -1.0,
    val isCharging: Boolean = false,
    val speedHistory: List<Double> = emptyList(),
    val timestampMs: Long = System.currentTimeMillis(),
    val isSimulated: Boolean = false,
    val dashboardConnected: Boolean = false,
    val maxScaleKmh: Double = 80.0,
    val navigation: NavigationHUDState? = null
) {
    val compassLabel: String
        get() {
            val normalized = ((headingDegrees % 360.0) + 360.0) % 360.0
            val dirs = arrayOf("N", "NE", "E", "SE", "S", "SW", "W", "NW")
            val idx = ((normalized + 22.5) / 45.0).toInt() % 8
            return dirs[idx]
        }

    val formattedDuration: String
        get() {
            val total = max(0, tripDurationSec.toInt())
            val hours = total / 3600
            val minutes = (total % 3600) / 60
            val seconds = total % 60
            return if (hours > 0) {
                String.format(Locale.US, "%d:%02d:%02d", hours, minutes, seconds)
            } else {
                String.format(Locale.US, "%02d:%02d", minutes, seconds)
            }
        }

    companion object {
        fun formatPower(watts: Double?, compact: Boolean = false): String {
            if (watts == null) return if (compact) "--" else "-- W"
            val rounded = watts.roundToInt()
            return if (abs(rounded) >= 1000) {
                val kw = rounded / 1000.0
                if (compact) String.format(Locale.US, "%.1fkW", kw)
                else String.format(Locale.US, "%.1f kW", kw)
            } else {
                if (compact) "${rounded}W" else "$rounded W"
            }
        }
    }
}

/** Deterministic, smooth ride telemetry simulator for desk debugging & previewing. */
class DemoRideSimulator {
    private var elapsed: Double = 0.0
    private var distanceKm: Double = 4.28
    private var maxSpeed: Double = 58.6
    private var peakPower: Double = 2860.0
    private var peakRegen: Double = -580.0
    private var lastSpeed: Double = 36.0
    private val history = ArrayList<Double>(64)
    private var lastHistoryTick: Double = -1.0

    init {
        for (i in 0 until 60) {
            val t = -(59 - i) * 0.35
            history.add(speedAt(t))
        }
        lastSpeed = history.lastOrNull() ?: 36.0
    }

    fun reset() {
        elapsed = 0.0
        distanceKm = 0.0
        maxSpeed = 0.0
        peakPower = 0.0
        peakRegen = 0.0
        lastSpeed = 0.0
        history.clear()
        lastHistoryTick = -1.0
    }

    fun advance(
        dt: Double,
        dashboardConnected: Boolean,
        batteryLevel: Double = 0.84,
        nowMs: Long = System.currentTimeMillis(),
        navSimpleMode: Boolean = false
    ): TelemetrySnapshot {
        val step = min(max(dt, 0.001), 0.25)
        elapsed += step

        val speed = speedAt(elapsed)
        val accelMps2 = ((speed - lastSpeed) / 3.6) / step
        val gForce = min(max(accelMps2 / 9.81 * 2.2, -1.0), 1.0)
        lastSpeed = speed

        val cruiseWatts = if (speed > 1.0) (140.0 + speed * 14.5 + speed * speed * 0.14) else 0.0
        val rawWatts = if (accelMps2 < -0.25 && speed > 4.0) {
            max(-1100.0, accelMps2 * 460.0)
        } else {
            min(3600.0, max(0.0, cruiseWatts + accelMps2 * 920.0))
        }
        if (rawWatts > peakPower) peakPower = rawWatts
        if (rawWatts < peakRegen) peakRegen = rawWatts

        distanceKm += (speed / 3600.0) * step
        maxSpeed = max(maxSpeed, speed)

        val headingRaw = (42.0 + elapsed * 4.5 + 35.0 * sin(elapsed * 0.18)) % 360.0
        val heading = if (headingRaw < 0.0) headingRaw + 360.0 else headingRaw
        val altitude = 38.0 + 14.0 * sin(elapsed * 0.07)

        if (elapsed - lastHistoryTick >= 0.35 || history.isEmpty()) {
            lastHistoryTick = elapsed
            history.add(speed)
            while (history.size > 60) {
                history.removeAt(0)
            }
        }

        val avg = if (elapsed > 1.0) {
            min(maxSpeed, max(28.4, distanceKm / ((elapsed + 510.0) / 3600.0)))
        } else {
            speed
        }

        return TelemetrySnapshot(
            speedKmh = speed,
            maxSpeedKmh = maxSpeed,
            avgSpeedKmh = avg,
            tripDistanceKm = distanceKm,
            tripDurationSec = elapsed + 510.0,
            altitudeMeters = altitude,
            headingDegrees = heading,
            gpsAccuracyMeters = 3.8,
            hasGPSFix = true,
            longitudinalG = gForce,
            telemetrySource = TelemetrySource.DEMO,
            vehiclePowerWatts = rawWatts,
            peakPowerWatts = peakPower,
            peakRegenWatts = peakRegen,
            vehicleBatteryPercent = 86,
            vehicleBatteryVoltage = 79.4,
            batterySourceKind = BatterySourceKind.DEMO,
            batteryNominalVoltage = 72,
            batteryIsEstimated = false,
            vehicleRangeKm = max(12.0, 58.5 - distanceKm * 0.8),
            vehicleMainPowerOn = true,
            bleConnected = false,
            batteryLevel = batteryLevel,
            isCharging = false,
            speedHistory = history.toList(),
            timestampMs = nowMs,
            isSimulated = true,
            dashboardConnected = dashboardConnected,
            maxScaleKmh = 80.0,
            navigation = CyclingNavigationEngine.makeDemoHUDState(
                elapsedSec = elapsed,
                speedKmh = speed,
                headingDegrees = heading,
                simpleMode = navSimpleMode
            )
        )
    }

    companion object {
        private fun speedAt(t: Double): Double {
            val wave1 = sin(t * 0.22 + 0.5)
            val wave2 = sin(t * 0.57 + 1.2)
            val wave3 = cos(t * 0.13)
            val raw = 38.0 + 21.0 * wave1 + 9.5 * wave2 + 6.0 * wave3
            return min(max(raw, 0.0), 76.0)
        }
    }
}
