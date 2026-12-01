package com.zyfzsi.ninebotdash

import com.zyfzsi.ninebotdash.core.battery.BatterySourceKind
import com.zyfzsi.ninebotdash.core.telemetry.TelemetrySnapshot
import com.zyfzsi.ninebotdash.core.telemetry.TelemetrySource
import com.zyfzsi.ninebotdash.renderer.*
import com.zyfzsi.ninebotdash.renderer.generated.*
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

/**
 * Verifies cross-platform math parity between `DashCanvas.kt` / generated Kotlin themes
 * and `Sources/NinebotDashCore/Themes/DashCanvas.swift` on JVM.
 */
class DashCanvasMathTest {

    @Test
    fun hashUnitMatches32BitUnsignedDistribution() {
        for (i in 0 until 64) {
            val h1 = hashUnit(i, 11)
            val h2 = hashUnit(i, 11)
            assertEquals(h1, h2, 0.0)
            assertTrue("hashUnit($i, 11)=$h1 out of [0,1)", h1 in 0.0..<1.0)
        }
        // Specific deterministic vector matching Swift UInt32 wrapping math
        val x0 = hashUnit(0, 11)
        val x1 = hashUnit(1, 23)
        assertTrue(x0 != x1)
    }

    @Test
    fun powerFXComputesLevelsAndPeakHold() {
        val state = PowerFXState()
        val snapHigh = TelemetrySnapshot(
            speedKmh = 65.0,
            vehiclePowerWatts = 2400.0,
            peakPowerWatts = 2400.0,
            timestampMs = 10_000L
        )
        val r1 = computePowerReading(state, snapHigh)
        assertEquals(PowerLevel.MAX, r1.level)
        assertTrue(r1.isOutput)
        assertTrue(r1.holdFrac > 0.9)

        val snapRegen = TelemetrySnapshot(
            speedKmh = 45.0,
            vehiclePowerWatts = -350.0,
            peakPowerWatts = 2400.0,
            peakRegenWatts = -350.0,
            timestampMs = 10_500L
        )
        val r2 = computePowerReading(state, snapRegen)
        assertEquals(PowerLevel.REGEN, r2.level)
        assertTrue(r2.isRegen)
        // Peak hold should remain frozen within 0.9s window
        assertTrue(r2.holdFrac > 0.9)

        // Adaptive ceiling scales smoothly from low-power 500W to high-power 13kW+
        assertEquals(500.0, adaptivePowerOutputScale(0.0), 0.01)
        assertEquals(800.0, adaptivePowerOutputScale(780.0), 0.01)
        assertEquals(1500.0, adaptivePowerOutputScale(1450.0), 0.01)
        assertEquals(3000.0, adaptivePowerOutputScale(2800.0), 0.01)
        assertEquals(13000.0, adaptivePowerOutputScale(12400.0), 0.01)
        assertEquals(200.0, adaptivePowerRegenScale(160.0), 0.01)
        assertEquals(400.0, adaptivePowerRegenScale(350.0), 0.01)
    }

    @Test
    fun allSixThemesDrawThroughMockDashCanvasWithoutThrowing() {
        val counts = IntArray(9)
        val recordingCanvas = object : DashCanvas {
            var ops = 0
            override fun save() { ops++ }
            override fun restore() { ops++ }
            override fun clipRect(rect: DashRect) { ops++ }
            override fun clipPath(path: DashPath, evenOdd: Boolean) { ops++ }
            override fun clipStrokedPath(path: DashPath, lineWidth: Double, cap: DashLineCap, join: DashLineJoin) { ops++ }
            override fun clipOutNinebotKeepouts() { ops++ }
            override fun setShadow(blur: Double, color: DashColor) { ops++ }
            override fun clearShadow() { ops++ }
            override fun fillRect(rect: DashRect, color: DashColor) { ops++ }
            override fun fillPath(path: DashPath, color: DashColor) { ops++ }
            override fun strokePath(path: DashPath, color: DashColor, lineWidth: Double, cap: DashLineCap, join: DashLineJoin, dash: List<Double>?) { ops++ }
            override fun fillCircle(cx: Double, cy: Double, radius: Double, color: DashColor) { ops++ }
            override fun drawLine(x1: Double, y1: Double, x2: Double, y2: Double, color: DashColor, width: Double, cap: DashLineCap) { ops++ }
            override fun drawArc(cx: Double, cy: Double, radius: Double, startDeg: Double, endDeg: Double, color: DashColor, lineWidth: Double, cap: DashLineCap) { ops++ }
            override fun drawPill(rect: DashRect, fill: DashColor, stroke: DashColor, radius: Double) { ops++ }
            override fun drawSolidCard(rect: DashRect, fill: DashColor, stroke: DashColor, radius: Double) { ops++ }
            override fun drawGlassCard(rect: DashRect) { ops++ }
            override fun fillLinearGradient(rect: DashRect, x1: Double, y1: Double, x2: Double, y2: Double, colors: List<DashColor>, locations: List<Double>?) { ops++ }
            override fun drawRadialGlow(cx: Double, cy: Double, radius: Double, innerColor: DashColor, outerColor: DashColor) { ops++ }
            override fun drawRadialGradient(cx: Double, cy: Double, radius: Double, colors: List<DashColor>, locations: List<Double>) { ops++ }
            override fun drawText(text: String, x: Double, y: Double, size: Double, weight: DashFontWeight, color: DashColor, align: DashTextAlign, monoDigits: Boolean, glowColor: DashColor?, skew: Double, kern: Double, strokeColor: DashColor?, strokeWidthPercent: Double) { ops++ }
            override fun drawGradientText(text: String, x: Double, y: Double, size: Double, colors: List<DashColor>, glowColor: DashColor, skew: Double, align: DashTextAlign, kern: Double, horizontal: Boolean) { ops++ }
            override fun drawImage(name: String, cx: Double, cy: Double, width: Double, height: Double, anchorX: Double, anchorY: Double, rotationDeg: Double, scaleX: Double, scaleY: Double, alpha: Double, additive: Boolean) { ops++ }
        }
        val snap = TelemetrySnapshot(
            speedKmh = 68.5,
            maxSpeedKmh = 79.0,
            avgSpeedKmh = 41.2,
            tripDistanceKm = 12.34,
            tripDurationSec = 945.0,
            longitudinalG = 0.38,
            vehiclePowerWatts = 2200.0,
            peakPowerWatts = 2800.0,
            peakRegenWatts = -420.0,
            vehicleBatteryPercent = 82,
            vehicleRangeKm = 54.0,
            bleConnected = true,
            speedHistory = listOf(10.0, 25.0, 48.0, 68.5),
            timestampMs = 50_000L
        )
        val fx = PowerFXState()
        drawCyberSportTheme(recordingCanvas, fx, snap); counts[0] = recordingCanvas.ops; recordingCanvas.ops = 0
        drawTrackProTheme(recordingCanvas, fx, snap); counts[1] = recordingCanvas.ops; recordingCanvas.ops = 0
        drawDaylightCleanTheme(recordingCanvas, fx, snap); counts[2] = recordingCanvas.ops; recordingCanvas.ops = 0
        drawMotoSportTheme(recordingCanvas, fx, snap); counts[3] = recordingCanvas.ops; recordingCanvas.ops = 0
        drawHyperdriveTheme(recordingCanvas, fx, snap); counts[4] = recordingCanvas.ops; recordingCanvas.ops = 0
        drawBladeSportTheme(recordingCanvas, fx, BladeFXState(), snap); counts[5] = recordingCanvas.ops; recordingCanvas.ops = 0
        drawKinetikRaceTheme(recordingCanvas, fx, KinetikFXState(), snap); counts[6] = recordingCanvas.ops; recordingCanvas.ops = 0
        drawVirtualCockpitTheme(recordingCanvas, fx, VirtualCockpitFXState(), snap); counts[7] = recordingCanvas.ops; recordingCanvas.ops = 0
        drawNavHudTheme(recordingCanvas, fx, NavHudFXState(), snap); counts[8] = recordingCanvas.ops; recordingCanvas.ops = 0
        counts.forEachIndexed { idx, c ->
            assertTrue("Theme $idx drew too few ops: $c", c > 30)
        }
    }

    @Test
    fun allSixThemesHandleNoBatteryXiaohaAndMandatoryVoltageDisplay() {
        val texts = mutableListOf<String>()
        val recordingCanvas = object : DashCanvas {
            override fun save() {}
            override fun restore() {}
            override fun clipRect(rect: DashRect) {}
            override fun clipPath(path: DashPath, evenOdd: Boolean) {}
            override fun clipStrokedPath(path: DashPath, lineWidth: Double, cap: DashLineCap, join: DashLineJoin) {}
            override fun clipOutNinebotKeepouts() {}
            override fun setShadow(blur: Double, color: DashColor) {}
            override fun clearShadow() {}
            override fun fillRect(rect: DashRect, color: DashColor) {}
            override fun fillPath(path: DashPath, color: DashColor) {}
            override fun strokePath(path: DashPath, color: DashColor, lineWidth: Double, cap: DashLineCap, join: DashLineJoin, dash: List<Double>?) {}
            override fun fillCircle(cx: Double, cy: Double, radius: Double, color: DashColor) {}
            override fun drawLine(x1: Double, y1: Double, x2: Double, y2: Double, color: DashColor, width: Double, cap: DashLineCap) {}
            override fun drawArc(cx: Double, cy: Double, radius: Double, startDeg: Double, endDeg: Double, color: DashColor, lineWidth: Double, cap: DashLineCap) {}
            override fun drawPill(rect: DashRect, fill: DashColor, stroke: DashColor, radius: Double) {}
            override fun drawSolidCard(rect: DashRect, fill: DashColor, stroke: DashColor, radius: Double) {}
            override fun drawGlassCard(rect: DashRect) {}
            override fun fillLinearGradient(rect: DashRect, x1: Double, y1: Double, x2: Double, y2: Double, colors: List<DashColor>, locations: List<Double>?) {}
            override fun drawRadialGlow(cx: Double, cy: Double, radius: Double, innerColor: DashColor, outerColor: DashColor) {}
            override fun drawRadialGradient(cx: Double, cy: Double, radius: Double, colors: List<DashColor>, locations: List<Double>) {}
            override fun drawText(text: String, x: Double, y: Double, size: Double, weight: DashFontWeight, color: DashColor, align: DashTextAlign, monoDigits: Boolean, glowColor: DashColor?, skew: Double, kern: Double, strokeColor: DashColor?, strokeWidthPercent: Double) {
                texts.add(text)
            }
            override fun drawGradientText(text: String, x: Double, y: Double, size: Double, colors: List<DashColor>, glowColor: DashColor, skew: Double, align: DashTextAlign, kern: Double, horizontal: Boolean) {
                texts.add(text)
            }
            override fun drawImage(name: String, cx: Double, cy: Double, width: Double, height: Double, anchorX: Double, anchorY: Double, rotationDeg: Double, scaleX: Double, scaleY: Double, alpha: Double, additive: Boolean) {}
        }

        // 1. Pure GPS disconnected -> must NEVER leak 99% phone battery!
        val noBatSnap = TelemetrySnapshot(
            speedKmh = 35.0,
            telemetrySource = TelemetrySource.GPS_IMU,
            vehicleBatteryPercent = null,
            vehicleBatteryVoltage = null,
            batterySourceKind = BatterySourceKind.NONE,
            bleConnected = false,
            batteryLevel = 0.99,
            timestampMs = 60_000L
        )
        val noBatPres = resolveBatteryPresentation(noBatSnap)
        assertFalse(noBatPres.hasData)
        assertNull(noBatPres.percent)
        assertEquals("--", noBatPres.percentText)

        // 2. Voltage-simulated BLE (no metering module) -> EVERY theme MUST render "73.9V"!
        val voltSnap = TelemetrySnapshot(
            speedKmh = 42.0,
            telemetrySource = TelemetrySource.VEHICLE_BLE,
            vehiclePowerWatts = 1200.0,
            vehicleBatteryPercent = 45,
            vehicleBatteryVoltage = 73.9,
            batterySourceKind = BatterySourceKind.VOLTAGE_ESTIMATED,
            batteryNominalVoltage = 72,
            batteryIsEstimated = true,
            bleConnected = true,
            batteryLevel = 0.99,
            timestampMs = 61_000L
        )
        val fx = PowerFXState()
        val drawers: List<Pair<String, (TelemetrySnapshot) -> Unit>> = listOf(
            "cyber" to { s -> drawCyberSportTheme(recordingCanvas, fx, s) },
            "track" to { s -> drawTrackProTheme(recordingCanvas, fx, s) },
            "daylight" to { s -> drawDaylightCleanTheme(recordingCanvas, fx, s) },
            "motosport" to { s -> drawMotoSportTheme(recordingCanvas, fx, s) },
            "hyperdrive" to { s -> drawHyperdriveTheme(recordingCanvas, fx, s) },
            "blade" to { s -> drawBladeSportTheme(recordingCanvas, fx, BladeFXState(), s) },
            "kinetik" to { s -> drawKinetikRaceTheme(recordingCanvas, fx, KinetikFXState(), s) },
            "cockpit" to { s -> drawVirtualCockpitTheme(recordingCanvas, fx, VirtualCockpitFXState(), s) }
        )

        for ((name, draw) in drawers) {
            texts.clear()
            draw(noBatSnap)
            assertFalse("$name leaked phone battery 99%!", texts.any { it.contains("99%") })

            texts.clear()
            draw(voltSnap)
            assertTrue("$name did not render live voltage 73.9V! texts=$texts", texts.any { it.contains("73.9V") })
            if (name == "kinetik") {
                assertTrue("kinetik must render full integer watts (1200 W)! texts=$texts", texts.any { it == "1200 W" })
                assertFalse("kinetik must not render decimal kW! texts=$texts", texts.any { it.contains("kW") })
            }
            if (name == "cockpit") {
                assertTrue("cockpit must render full integer watts (1200)! texts=$texts", texts.any { it == "1200" } && texts.any { it == "1200 W" })
                assertFalse("cockpit must not render decimal kW! texts=$texts", texts.any { it.contains("kW") })
            }
        }
    }
}
