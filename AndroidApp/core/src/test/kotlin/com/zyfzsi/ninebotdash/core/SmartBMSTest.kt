package com.zyfzsi.ninebotdash.core

import com.zyfzsi.ninebotdash.core.battery.BatterySettingsConfig
import com.zyfzsi.ninebotdash.core.battery.BatterySourceKind
import com.zyfzsi.ninebotdash.core.battery.BatteryTelemetryResolver
import com.zyfzsi.ninebotdash.core.battery.XiaohaBatteryReading
import com.zyfzsi.ninebotdash.core.ble.BLEDiscoveredDevice
import com.zyfzsi.ninebotdash.core.ble.VehicleBLETelemetry
import com.zyfzsi.ninebotdash.core.bms.ANTBMSDriver
import com.zyfzsi.ninebotdash.core.bms.BMSChecksum
import com.zyfzsi.ninebotdash.core.bms.BMSConfig
import com.zyfzsi.ninebotdash.core.bms.BMSDriverRegistry
import com.zyfzsi.ninebotdash.core.bms.BMSKind
import com.zyfzsi.ninebotdash.core.bms.BMSTelemetry
import com.zyfzsi.ninebotdash.core.bms.DalyBMSDriver
import com.zyfzsi.ninebotdash.core.bms.JBDBMSDriver
import com.zyfzsi.ninebotdash.core.bms.JikongBMSDriver
import com.zyfzsi.ninebotdash.core.bms.MockBMSBLETransport
import com.zyfzsi.ninebotdash.core.bms.SmartBMSBLEClient
import com.zyfzsi.ninebotdash.core.bms.TianPowerBMSDriver
import com.zyfzsi.ninebotdash.core.controller.ExternalControllerTelemetry
import com.zyfzsi.ninebotdash.core.controller.TelemetrySourceArbiter
import com.zyfzsi.ninebotdash.core.telemetry.TelemetrySnapshot
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Test
import kotlin.math.min
import kotlin.math.roundToInt

class SmartBMSTest {

    private fun putUInt16LE(b: ByteArray, i: Int, v: Int) {
        b[i] = (v and 0xFF).toByte()
        b[i + 1] = ((v ushr 8) and 0xFF).toByte()
    }

    private fun putUInt32LE(b: ByteArray, i: Int, v: Long) {
        b[i] = (v and 0xFF).toByte()
        b[i + 1] = ((v ushr 8) and 0xFF).toByte()
        b[i + 2] = ((v ushr 16) and 0xFF).toByte()
        b[i + 3] = ((v ushr 24) and 0xFF).toByte()
    }

    private fun putUInt16BE(b: ByteArray, i: Int, v: Int) {
        b[i] = ((v ushr 8) and 0xFF).toByte()
        b[i + 1] = (v and 0xFF).toByte()
    }

    private fun putUInt32BE(b: ByteArray, i: Int, v: Long) {
        b[i] = ((v ushr 24) and 0xFF).toByte()
        b[i + 1] = ((v ushr 16) and 0xFF).toByte()
        b[i + 2] = ((v ushr 8) and 0xFF).toByte()
        b[i + 3] = (v and 0xFF).toByte()
    }

    private fun makeJKDeviceInfoFrame(model: String, swVersion: String): ByteArray {
        val f = ByteArray(300)
        f[0] = 0x55; f[1] = 0xAA.toByte(); f[2] = 0xEB.toByte(); f[3] = 0x90.toByte(); f[4] = 0x03
        model.toByteArray().take(16).forEachIndexed { idx, b -> f[6 + idx] = b }
        swVersion.toByteArray().take(8).forEachIndexed { idx, b -> f[30 + idx] = b }
        f[299] = BMSChecksum.sum8(f, 0, 299).toByte()
        return f
    }

    private fun makeJKCellFrame(
        is32S: Boolean,
        cellsMv: List<Int>,
        voltageMv: Long,
        currentMa: Int,
        soc: Int,
        remainingMah: Long,
        designMah: Long,
        cycles: Long,
        mosTempDeciC: Int,
        cellTempDeciC: Int,
        problemCode: Long = 0L
    ): ByteArray {
        val f = ByteArray(300)
        f[0] = 0x55; f[1] = 0xAA.toByte(); f[2] = 0xEB.toByte(); f[3] = 0x90.toByte(); f[4] = 0x02
        val off = if (is32S) 0 else -32
        val halfOff = off / 2
        var mask = 0L
        cellsMv.take(32).forEachIndexed { idx, mv ->
            putUInt16LE(f, 6 + idx * 2, mv)
            mask = mask or (1L shl idx)
        }
        putUInt32LE(f, 70 + halfOff, mask)
        val delta = (cellsMv.maxOrNull() ?: 0) - (cellsMv.minOrNull() ?: 0)
        putUInt16LE(f, 76 + halfOff, delta)

        putUInt32LE(f, 150 + off, voltageMv)
        putUInt32LE(f, 158 + off, currentMa.toLong() and 0xFFFFFFFFL)
        putUInt32LE(f, 166 + off, if (is32S) problemCode else (problemCode shl 16))
        f[172 + off] = 1
        f[173 + off] = soc.toByte()
        putUInt32LE(f, 174 + off, remainingMah)
        putUInt32LE(f, 178 + off, designMah)
        putUInt32LE(f, 182 + off, cycles)
        f[198 + off] = 1
        f[199 + off] = 1

        if (is32S) {
            f[214] = 0b0011
            putUInt16LE(f, 144, mosTempDeciC and 0xFFFF)
            putUInt16LE(f, 162, cellTempDeciC and 0xFFFF)
        } else {
            f[214 - 32] = 0b0101
            putUInt16LE(f, 130, cellTempDeciC and 0xFFFF)
            putUInt16LE(f, 134, mosTempDeciC and 0xFFFF)
        }
        f[299] = BMSChecksum.sum8(f, 0, 299).toByte()
        return f
    }

    private fun makeJBDBasicFrame(
        voltageCentiV: Int,
        currentRaw: Int,
        remainingRaw: Int,
        designRaw: Int,
        cycles: Int,
        soc: Int,
        cellCount: Int,
        tempsC: List<Double>,
        deciScale: Boolean = false
    ): ByteArray {
        val payload = ByteArray(23 + tempsC.size * 2 + if (deciScale) 1 else 0)
        putUInt16BE(payload, 0, voltageCentiV)
        putUInt16BE(payload, 2, currentRaw and 0xFFFF)
        putUInt16BE(payload, 4, remainingRaw)
        putUInt16BE(payload, 6, designRaw)
        putUInt16BE(payload, 8, cycles)
        payload[18] = 0x24
        payload[19] = soc.toByte()
        payload[20] = 0x03
        payload[21] = cellCount.toByte()
        payload[22] = tempsC.size.toByte()
        tempsC.forEachIndexed { i, t ->
            putUInt16BE(payload, 23 + i * 2, (t * 10.0 + 2731.0).roundToInt())
        }
        if (deciScale) payload[23 + tempsC.size * 2] = 0x80.toByte()
        val head = byteArrayOf(0xDD.toByte(), 0x03, 0x00, payload.size.toByte())
        val body = head + payload
        val crc = BMSChecksum.jbdChecksum(body, 2, body.size)
        return body + byteArrayOf(((crc ushr 8) and 0xFF).toByte(), (crc and 0xFF).toByte(), 0x77)
    }

    @Test
    fun testJikongJK02_24S_And_32S_Decoding() {
        val d24 = JikongBMSDriver()
        var tel24 = BMSTelemetry()
        val dev24 = makeJKDeviceInfoFrame("JK-B2A20S20P", "10.08")
        val cell24 = makeJKCellFrame(
            is32S = false,
            cellsMv = List(20) { 3810 + (it % 10) },
            voltageMv = 76297L,
            currentMa = -24500,
            soc = 74,
            remainingMah = 37000L,
            designMah = 50000L,
            cycles = 48L,
            mosTempDeciC = 345,
            cellTempDeciC = 268
        )
        val stream = byteArrayOf(0x41, 0x54, 0x0D, 0x0A) + dev24 + cell24
        var valid = 0
        var off = 0
        while (off < stream.size) {
            val end = min(off + 20, stream.size)
            val pair = d24.ingestNotification(stream.copyOfRange(off, end), tel24, 1000L, 10.0)
            tel24 = pair.first
            valid += pair.second.validFrames
            off = end
        }
        assertEquals(2, valid)
        assertEquals(74, tel24.socPercent)
        assertEquals(76.297, tel24.packVoltageVolts ?: 0.0, 0.005)
        assertEquals(-24.5, tel24.currentAmps ?: 0.0, 0.01)
        assertEquals(76.297 * 24.5, tel24.dischargePowerWatts ?: 0.0, 1.0)
        assertEquals(20, tel24.cellCount)
        assertEquals(9, tel24.deltaCellMillivolts)
        assertTrue(tel24.detectedProtocolLabel?.contains("24S") == true)

        val d32 = JikongBMSDriver()
        var tel32 = BMSTelemetry()
        tel32 = d32.ingestNotification(makeJKDeviceInfoFrame("JK-PB2A16S20P", "15.10"), tel32, 2000L, 20.0).first
        val cell32 = makeJKCellFrame(
            is32S = true,
            cellsMv = listOf(3320, 3325, 3318, 3322),
            voltageMv = 53120L,
            currentMa = 5200,
            soc = 88,
            remainingMah = 88000L,
            designMah = 100000L,
            cycles = 12L,
            mosTempDeciC = 310,
            cellTempDeciC = 245,
            problemCode = 1L shl 13
        )
        val r32 = d32.ingestNotification(cell32, tel32, 2100L, 21.0)
        tel32 = r32.first
        assertEquals(1, r32.second.validFrames)
        assertEquals(88, tel32.socPercent)
        assertEquals("放电过流", tel32.faultSummary)
        assertTrue(tel32.detectedProtocolLabel?.contains("32S") == true)
    }

    @Test
    fun testJBDStandardAndHighCurrentDecoding() {
        val driver = JBDBMSDriver()
        var tel = BMSTelemetry()
        val basic = makeJBDBasicFrame(7560, -1850, 2560, 3200, 42, 80, 20, listOf(24.5, 25.1))
        val p1 = driver.ingestNotification(basic.copyOfRange(0, 20), tel, 1000L, 5.0)
        assertEquals(0, p1.second.validFrames)
        val p2 = driver.ingestNotification(basic.copyOfRange(20, basic.size), p1.first, 1100L, 5.1)
        tel = p2.first
        assertEquals(1, p2.second.validFrames)
        assertEquals(80, tel.socPercent)
        assertEquals(75.60, tel.packVoltageVolts ?: 0.0, 0.01)
        assertEquals(-18.50, tel.currentAmps ?: 0.0, 0.01)

        val deci = makeJBDBasicFrame(7200, -650, 450, 600, 10, 75, 20, listOf(28.0), deciScale = true)
        val pd = driver.ingestNotification(deci, tel, 2000L, 6.0)
        assertEquals(1, pd.second.validFrames)
        assertEquals(-65.0, pd.first.currentAmps ?: 0.0, 0.1)
        assertEquals(45.0, pd.first.remainingCapacityAh ?: 0.0, 0.1)
    }

    @Test
    fun testANTModernAndLegacyDecoding() {
        // Modern 7E A1
        val modern = ANTBMSDriver()
        val cells = 4
        val temps = 2
        val dyn = (cells + temps) * 2
        val payloadLen = 84 + dyn - 6
        val totalLen = payloadLen + 10
        val f = ByteArray(totalLen)
        f[0] = 0x7E; f[1] = 0xA1.toByte(); f[2] = 0x11; f[5] = payloadLen.toByte()
        f[8] = temps.toByte(); f[9] = cells.toByte()
        for (i in 0 until cells) putUInt16LE(f, 34 + i * 2, 3800 + i * 5)
        val tBase = 34 + cells * 2
        putUInt16LE(f, tBase, 26); putUInt16LE(f, tBase + 2, 27); putUInt16LE(f, tBase + 4, 33)
        putUInt16LE(f, dyn + 38, 7640)
        putUInt16LE(f, dyn + 40, 152) // +15.2A raw (ANT discharge-positive -> -15.2A normalized)
        putUInt16LE(f, dyn + 42, 68)
        f[dyn + 46] = 1; f[dyn + 47] = 1
        putUInt32LE(f, dyn + 50, 60_000_000L)
        putUInt32LE(f, dyn + 54, 40_800_000L)
        putUInt16LE(f, dyn + 82, 15)
        val crc = BMSChecksum.crc16Modbus(f, 1, totalLen - 4)
        putUInt16LE(f, totalLen - 4, crc)
        f[totalLen - 2] = 0xAA.toByte(); f[totalLen - 1] = 0x55
        val pm = modern.ingestNotification(f, BMSTelemetry(), 1000L, 10.0)
        assertEquals(1, pm.second.validFrames)
        assertEquals(68, pm.first.socPercent)
        assertEquals(76.40, pm.first.packVoltageVolts ?: 0.0, 0.01)
        assertEquals(-15.2, pm.first.currentAmps ?: 0.0, 0.05)
        assertEquals(76.40 * 15.2, pm.first.dischargePowerWatts ?: 0.0, 1.0)

        // Modern ANT regen / charging frame: raw negative current (-45 -> +4.5A charging, negative discharge power)
        putUInt16LE(f, dyn + 40, (-45) and 0xFFFF)
        putUInt16LE(f, totalLen - 4, BMSChecksum.crc16Modbus(f, 1, totalLen - 4))
        val pmRegen = modern.ingestNotification(f, pm.first, 1500L, 11.0)
        assertEquals(1, pmRegen.second.validFrames)
        assertEquals(4.5, pmRegen.first.currentAmps ?: 0.0, 0.05)
        assertEquals(-(76.40 * 4.5), pmRegen.first.dischargePowerWatts ?: 0.0, 1.0)

        // Legacy 140B AA 55 AA FF
        val legacy = ANTBMSDriver()
        val lf = ByteArray(140)
        lf[0] = 0xAA.toByte(); lf[1] = 0x55; lf[2] = 0xAA.toByte(); lf[3] = 0xFF.toByte()
        putUInt16BE(lf, 4, 542)
        for (i in 0 until 4) putUInt16BE(lf, 6 + i * 2, 3380 + i * 10)
        putUInt32BE(lf, 70, 80L)
        lf[74] = 41
        putUInt32BE(lf, 75, 50_000_000L)
        putUInt32BE(lf, 79, 20_500_000L)
        lf[103] = 1; lf[104] = 1; lf[123] = 4
        putUInt16BE(lf, 138, BMSChecksum.sum16(lf, 4, 138))
        val pl = legacy.ingestNotification(lf, BMSTelemetry(), 2000L, 12.0)
        assertEquals(1, pl.second.validFrames)
        assertEquals(41, pl.first.socPercent)
        assertEquals(54.2, pl.first.packVoltageVolts ?: 0.0, 0.05)
        assertEquals(-8.0, pl.first.currentAmps ?: 0.0, 0.05)
    }

    @Test
    fun testDalyTriGenerationAndTianPowerDecoding() {
        val daly = DalyBMSDriver()
        val f = ByteArray(129)
        f[0] = 0xD2.toByte(); f[1] = 0x03; f[2] = 124
        putUInt16BE(f, 3 + 80, 745)
        putUInt16BE(f, 3 + 82, 29850)
        putUInt16BE(f, 3 + 84, 865)
        putUInt16BE(f, 3 + 98, 2)
        putUInt16BE(f, 3 + 112, 10)
        putUInt16LE(f, 127, BMSChecksum.crc16Modbus(f, 0, 127))
        val pd2 = daly.ingestNotification(f, BMSTelemetry(), 1000L, 10.0)
        assertEquals(1, pd2.second.validFrames)
        assertEquals(87, pd2.first.socPercent)
        assertEquals(74.5, pd2.first.packVoltageVolts ?: 0.0, 0.05)
        assertEquals(-15.0, pd2.first.currentAmps ?: 0.0, 0.05)

        val a5 = ByteArray(13)
        a5[0] = 0xA5.toByte(); a5[1] = 0x01; a5[2] = 0x90.toByte(); a5[3] = 0x08
        putUInt16BE(a5, 4, 524)
        putUInt16BE(a5, 8, 29900)
        putUInt16BE(a5, 10, 640)
        a5[12] = BMSChecksum.sum8(a5, 0, 12).toByte()
        val pa5 = DalyBMSDriver().ingestNotification(a5, BMSTelemetry(), 1000L, 11.0)
        assertEquals(64, pa5.first.socPercent)

        val tp = ByteArray(20)
        tp[0] = 0x55; tp[2] = 0x83.toByte(); tp[19] = 0xAA.toByte()
        putUInt16BE(tp, 3, 92)
        putUInt16BE(tp, 5, 5340)
        putUInt16BE(tp, 13, (-1200) and 0xFFFF)
        val ptp = TianPowerBMSDriver().ingestNotification(tp, BMSTelemetry(), 1000L, 12.0)
        assertEquals(92, ptp.first.socPercent)
        assertEquals(53.40, ptp.first.packVoltageVolts ?: 0.0, 0.01)
        assertEquals(-12.0, ptp.first.currentAmps ?: 0.0, 0.01)
    }

    @Test
    fun testSmartBMSClientAutoDetectWriteFallbackReadOnlyAndResolverPriority() {
        val renamedJK = BLEDiscoveredDevice(
            id = "AA:BB:CC:DD:EE:FF",
            name = "我的72V电池",
            rssi = -58,
            advertisesNUS = false,
            advertisedServiceUUIDs = listOf("FFE0"),
            manufacturerIds = listOf(0x0B65)
        )
        assertEquals(BMSKind.JIKONG, BMSDriverRegistry.inferKind(renamedJK)?.first)

        val transport = MockBMSBLETransport().apply {
            simulatedDeviceName = "MyRenamedPack"
            simulatedServiceUUID = "FF00"
        }
        var nowSec = 100.0
        val client = SmartBMSBLEClient(
            transport = transport,
            timing = SmartBMSBLEClient.TimingConfig(
                watchdogTickSec = 0.05,
                staleFrameMinTimeoutSec = 5.0,
                writeModeFlipTimeoutSec = 0.2,
                reconnectBaseDelaySec = 0.1,
                reconnectMaxDelaySec = 0.3
            ),
            clockSec = { nowSec }
        )

        transport.onWriteHook = { frame, preferWithResp ->
            if (preferWithResp && frame.contentEquals(JBDBMSDriver.BASIC_INFO_COMMAND)) {
                transport.simulateNotification(makeJBDBasicFrame(7620, -1000, 3000, 3600, 15, 83, 20, listOf(25.0)))
            }
        }

        client.connect(BMSConfig(enabled = true, kind = BMSKind.AUTO, deviceNameHint = "MyRenamedPack", pollIntervalSec = 1.5))
        client.syncBarrier()
        client.syncBarrier()
        assertTrue(client.state.isConnected)

        nowSec += 0.35
        val deadline = System.currentTimeMillis() + 1500L
        while (System.currentTimeMillis() < deadline && client.telemetry.socPercent == null) {
            Thread.sleep(20)
        }
        client.syncBarrier()

        assertTrue(transport.writtenModes.contains(true))
        assertEquals(83, client.telemetry.socPercent)
        assertEquals(BMSKind.JBD, client.telemetry.detectedKind)

        val whitelist = listOf(
            JikongBMSDriver.DEVICE_INFO_COMMAND,
            JikongBMSDriver.CELL_INFO_COMMAND,
            JBDBMSDriver.BASIC_INFO_COMMAND,
            JBDBMSDriver.CELL_VOLTAGES_COMMAND,
            ANTBMSDriver.MODERN_STATUS_COMMAND,
            ANTBMSDriver.LEGACY_STATUS_COMMAND,
            DalyBMSDriver.MODBUS_D2_COMMAND,
            DalyBMSDriver.MODBUS_81_COMMAND,
            DalyBMSDriver.CLASSIC_A5_COMMAND,
            TianPowerBMSDriver.STATUS_COMMAND,
            TianPowerBMSDriver.CAPACITY_COMMAND
        )
        assertTrue(transport.writtenFrames.isNotEmpty())
        for (frame in transport.writtenFrames) {
            assertTrue("Non-read-only frame emitted!", whitelist.any { it.contentEquals(frame) })
        }

        val resolver = BatteryTelemetryResolver(bmsStaleTimeoutSec = 15.0)
        val xh = XiaohaBatteryReading(75, "HBB01", "HBB01SOC075", "X1", -60, observedUptimeSec = nowSec)
        val resolved = resolver.resolve(
            isDemoMode = false,
            demoPercent = null,
            demoVoltage = null,
            bleConnected = true,
            bleBatteryPercent = 60,
            bleVoltageVolts = 75.0,
            blePowerWatts = 900.0,
            xiaohaReading = xh,
            config = BatterySettingsConfig(xiaohaEnabled = true),
            uptimeSec = nowSec + 2.0,
            bmsEnabled = true,
            bmsConnected = true,
            bmsTelemetry = client.telemetry,
            bmsDeviceName = "MyRenamedPack"
        )
        assertEquals(BatterySourceKind.SMART_BMS, resolved.sourceKind)
        assertEquals(83, resolved.percent)
        assertEquals(76.2, resolved.voltageVolts ?: 0.0, 0.01)
        assertFalse(resolved.isEstimated)

        val hist = mutableListOf<Double>()
        val arbNoVeh = TelemetrySourceArbiter.merge(
            baseGpsSnapshot = TelemetrySnapshot(),
            nowUptimeSec = nowSec + 2.0,
            preferNinebotBLE = true,
            ninebotConnected = false,
            ninebotTelemetry = VehicleBLETelemetry(),
            ninebotSpeedHz = 0.0,
            controllerEnabled = false,
            useControllerSpeed = true,
            controllerConnected = false,
            controllerTelemetry = ExternalControllerTelemetry(),
            controllerSpeedHz = 0.0,
            bmsPowerFallbackWatts = client.telemetry.dischargePowerWatts,
            speedHistory = hist,
            lastHistoryUptimeSec = 0.0
        )
        assertEquals(76.2 * 10.0, arbNoVeh.snapshot.vehiclePowerWatts ?: 0.0, 1.0)

        // Live toggle invertCurrentDirection on connected client must flip cleanly without double-inversion
        client.updateConfig(
            BMSConfig(
                enabled = true,
                kind = BMSKind.AUTO,
                deviceNameHint = "MyRenamedPack",
                preferredDeviceID = "AA:BB:CC:DD:EE:FF",
                invertCurrentDirection = true
            )
        )
        client.syncBarrier()
        assertEquals(10.0, client.telemetry.currentAmps ?: 0.0, 0.05)
        assertEquals(-(76.2 * 10.0), client.telemetry.dischargePowerWatts ?: 0.0, 1.0)

        // Follow-up JBD 0x04 cell frame (no current field) must preserve polarity without double-flipping
        val cellPayload = ByteArray(8)
        for (i in 0 until 4) putUInt16BE(cellPayload, i * 2, 3810 + i * 2)
        val cellFrame = ByteArray(4 + cellPayload.size + 3)
        cellFrame[0] = 0xDD.toByte(); cellFrame[1] = 0x04; cellFrame[2] = 0x00; cellFrame[3] = cellPayload.size.toByte()
        System.arraycopy(cellPayload, 0, cellFrame, 4, cellPayload.size)
        putUInt16BE(cellFrame, 4 + cellPayload.size, BMSChecksum.jbdChecksum(cellFrame, 2, 4 + cellPayload.size))
        cellFrame[cellFrame.size - 1] = 0x77
        transport.simulateNotification(cellFrame)
        client.syncBarrier()
        assertEquals(10.0, client.telemetry.currentAmps ?: 0.0, 0.05)
        assertEquals(-(76.2 * 10.0), client.telemetry.dischargePowerWatts ?: 0.0, 1.0)
        assertEquals(-(76.2 * 10.0), client.telemetry.peakRegenWatts, 1.0)

        // Flip back to normal polarity, verify peak power persists across lower draw and clears on resetTripPeaks()
        client.updateConfig(
            BMSConfig(
                enabled = true,
                kind = BMSKind.AUTO,
                deviceNameHint = "MyRenamedPack",
                preferredDeviceID = "AA:BB:CC:DD:EE:FF",
                invertCurrentDirection = false
            )
        )
        client.syncBarrier()
        assertEquals(76.2 * 10.0, client.telemetry.peakPowerWatts, 1.0)

        val lowerDraw = makeJBDBasicFrame(7620, -200, 2550, 3000, 15, 83, 20, listOf(25.0))
        transport.simulateNotification(lowerDraw)
        client.syncBarrier()
        assertEquals(76.2 * 2.0, client.telemetry.dischargePowerWatts ?: 0.0, 1.0)
        assertEquals(76.2 * 10.0, client.telemetry.peakPowerWatts, 1.0)

        val arbPeak = TelemetrySourceArbiter.merge(
            baseGpsSnapshot = TelemetrySnapshot(),
            nowUptimeSec = nowSec + 4.0,
            preferNinebotBLE = true,
            ninebotConnected = false,
            ninebotTelemetry = VehicleBLETelemetry(),
            ninebotSpeedHz = 0.0,
            controllerEnabled = false,
            useControllerSpeed = true,
            controllerConnected = false,
            controllerTelemetry = ExternalControllerTelemetry(),
            controllerSpeedHz = 0.0,
            bmsPowerFallbackWatts = client.telemetry.dischargePowerWatts,
            bmsPeakPowerWatts = client.telemetry.peakPowerWatts,
            bmsPeakRegenWatts = client.telemetry.peakRegenWatts,
            speedHistory = hist,
            lastHistoryUptimeSec = 0.0
        )
        assertEquals(76.2 * 10.0, arbPeak.snapshot.peakPowerWatts, 1.0)

        client.resetTripPeaks()
        client.syncBarrier()
        assertEquals(0.0, client.telemetry.peakPowerWatts, 0.01)
        assertEquals(0.0, client.telemetry.peakRegenWatts, 0.01)

        client.shutdown()
    }
}
