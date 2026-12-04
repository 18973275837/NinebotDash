// Copyright (c) 2026 chang797 <https://github.com/chang797>
// Copyright (c) 2026 Fancy (zyfzsi) <https://github.com/zyfzsi/NinebotDash>
// SPDX-License-Identifier: GPL-3.0-only
// Licensed under the GNU General Public License v3.0 with additional terms under Section 7 (see NOTICE).

package com.zyfzsi.ninebotdash.core

import com.zyfzsi.ninebotdash.core.ble.AccessoryScanResults
import com.zyfzsi.ninebotdash.core.ble.BLEDiscoveredDevice
import com.zyfzsi.ninebotdash.core.ble.VehicleBLETelemetry
import com.zyfzsi.ninebotdash.core.bms.BMSDriverRegistry
import com.zyfzsi.ninebotdash.core.controller.APTBLEConstants
import com.zyfzsi.ninebotdash.core.controller.APTControllerDriver
import com.zyfzsi.ninebotdash.core.controller.AUSIBLEConstants
import com.zyfzsi.ninebotdash.core.controller.AUSIChecksum
import com.zyfzsi.ninebotdash.core.controller.AUSIControllerDriver
import com.zyfzsi.ninebotdash.core.controller.ControllerDecodeResult
import com.zyfzsi.ninebotdash.core.controller.ExternalControllerBLEClient
import com.zyfzsi.ninebotdash.core.controller.ExternalControllerConfig
import com.zyfzsi.ninebotdash.core.controller.ExternalControllerKind
import com.zyfzsi.ninebotdash.core.controller.ExternalControllerRegistry
import com.zyfzsi.ninebotdash.core.controller.ExternalControllerTelemetry
import com.zyfzsi.ninebotdash.core.controller.MockAPTFrameBuilder
import com.zyfzsi.ninebotdash.core.controller.MockAUSIFrameBuilder
import com.zyfzsi.ninebotdash.core.controller.MockControllerBLETransport
import com.zyfzsi.ninebotdash.core.controller.TelemetrySourceArbiter
import com.zyfzsi.ninebotdash.core.telemetry.TelemetrySnapshot
import com.zyfzsi.ninebotdash.core.telemetry.TelemetrySource
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotNull
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Test

class AccessoryScanTest {
    private fun device(
        id: String,
        name: String,
        rssi: Int = -68,
        source: BLEDiscoveredDevice.NameSource = BLEDiscoveredDevice.NameSource.ADVERTISED,
        services: List<String> = emptyList(),
        manufacturers: List<Int> = emptyList()
    ) = BLEDiscoveredDevice(
        id = id,
        name = name,
        rssi = rssi,
        advertisesNUS = false,
        advertisedServiceUUIDs = services,
        manufacturerIds = manufacturers,
        nameSource = source
    )

    @Test
    fun splitBmsAdvertisementsKeepRowsAndIdentity() {
        val scan = AccessoryScanResults { BMSDriverRegistry.inferKind(it) != null }
        scan.record(device("a", "未命名", rssi = 127, source = BLEDiscoveredDevice.NameSource.PLACEHOLDER))
        scan.record(device("b", "ANT-BLE-01"))
        scan.record(device("unrelated", "Headphones"))
        assertEquals(listOf("b"), scan.matchingDevices.map { it.id })

        scan.record(device("a", "BT05", rssi = 0, source = BLEDiscoveredDevice.NameSource.CACHED))
        scan.record(device("a", "ANT-BLE-01", services = listOf("FFE0")))
        scan.record(device("a", "未命名", rssi = -50, source = BLEDiscoveredDevice.NameSource.PLACEHOLDER, manufacturers = listOf(0x1234)))
        scan.record(device("b", "ANT-BLE-01", rssi = -92))

        assertEquals(listOf("a", "b", "unrelated"), scan.devices.map { it.id })
        assertEquals(listOf("b", "a"), scan.matchingDevices.map { it.id })
        assertEquals("ANT-BLE-01", scan.devices.first().name)
        assertEquals(listOf("FFE0"), scan.devices.first().advertisedServiceUUIDs)
        assertEquals(listOf(0x1234), scan.devices.first().manufacturerIds)
    }

    @Test
    fun smallSignalChangesAndMissingRssiDoNotRefreshList() {
        val scan = AccessoryScanResults()
        assertTrue(scan.record(device("a", "BT05", rssi = 0, source = BLEDiscoveredDevice.NameSource.CACHED)))
        assertTrue(scan.record(device("a", "BT05", rssi = -62)))
        for (rssi in listOf(-63, -59, 0, 127, -62)) {
            assertFalse(scan.record(device("a", "BT05", rssi = rssi)))
        }
        assertTrue(scan.record(device("a", "BT05", rssi = -77)))
        assertEquals(listOf(-77), scan.devices.map { it.rssi })
    }

    @Test
    fun provisionalFfe0MatchIsPrunedWhenScanResponseRevealsExcludedDevice() {
        val scan = AccessoryScanResults { ExternalControllerRegistry.matchedKind(it) != null }
        scan.record(device("led", "Controller BLE", rssi = -64, source = BLEDiscoveredDevice.NameSource.PLACEHOLDER, services = listOf("FFE0")))
        scan.record(device("apt", "外接控制器 (系统已连)", rssi = 0, source = BLEDiscoveredDevice.NameSource.PLACEHOLDER, services = listOf("FFE0")))
        assertEquals(listOf("led", "apt"), scan.matchingDevices.map { it.id })

        scan.record(device("led", "LEDDMX-01", rssi = -63, source = BLEDiscoveredDevice.NameSource.ADVERTISED))
        scan.record(device("apt", "APT-F750", rssi = -58, source = BLEDiscoveredDevice.NameSource.ADVERTISED))
        assertEquals(listOf("led", "apt"), scan.devices.map { it.id })
        assertEquals(listOf("apt"), scan.matchingDevices.map { it.id })
        assertEquals("APT 控制器", ExternalControllerRegistry.scannerBadgeText(scan.matchingDevices.single()))
    }

    @Test
    fun controllerNamesWithExplicitProtocolAndGenericRetailNames() {
        assertEquals(ExternalControllerKind.APT_A8, ExternalControllerRegistry.matchedKind(device("a", "APTA8-F400")))
        assertEquals(ExternalControllerKind.APT_AUSI, ExternalControllerRegistry.matchedKind(device("b", "aptAUSI_01")))
        assertEquals(ExternalControllerKind.AUSI, ExternalControllerRegistry.matchedKind(device("b2", "AUSI-P400")))
        assertEquals(ExternalControllerKind.AUSI, ExternalControllerRegistry.matchedKind(device("b3", "AI-720")))
        assertEquals(ExternalControllerKind.AUSI, ExternalControllerRegistry.matchedKind(device("b4", "AI7260")))
        assertNull(ExternalControllerRegistry.matchedKind(device("b5", "AIMA-EBike")))
        assertNull(ExternalControllerRegistry.matchedKind(device("b6", "AirPods Pro")))
        assertNull(APTControllerDriver.explicitVariant("APT-F400"))
        assertEquals("APT 控制器", ExternalControllerRegistry.scannerBadgeText(device("c", "APT-F400")))
        assertEquals("AUSI 控制器", ExternalControllerRegistry.scannerBadgeText(device("c2", "AUSI-W500")))
        assertNull(ExternalControllerRegistry.matchedKind(device("d", "USB Adapter A8")))

        val retail = device("e", "APT-F750")
        assertEquals(
            ExternalControllerKind.APT_AUTO,
            ExternalControllerRegistry.selectionKind(retail, ExternalControllerKind.FARDRIVER)
        )
        assertEquals(
            ExternalControllerKind.APT_AUSI,
            ExternalControllerRegistry.selectionKind(retail, ExternalControllerKind.APT_AUSI)
        )
        assertEquals(
            ExternalControllerKind.APT_A8,
            ExternalControllerRegistry.selectionKind(device("f", "APTA8-F300"), ExternalControllerKind.APT_AUTO)
        )
    }

    @Test
    fun automaticAptWaitsForLiveDataAndAcceptsLateSplitA8() {
        val cfg = ExternalControllerConfig(enabled = true, kind = ExternalControllerKind.APT_AUTO, wheelCircumferenceMeters = 1.5)
        val driver = ExternalControllerRegistry.makeDriver(ExternalControllerKind.APT_AUTO)
        var telemetry = ExternalControllerTelemetry()
        val nowMs = 100_000L

        fun next(timeSec: Double): ByteArray? =
            driver.nextReadOnlyFrames(
                uptimeSec = timeSec,
                connectedAtUptimeSec = 10.0,
                lastValidFrameUptimeSec = null,
                lastWriteUptimeSec = null,
                currentTelemetry = telemetry,
                config = cfg
            ).frames.firstOrNull()?.data

        assertArrayEquals(APTBLEConstants.A8_INIT_PACKET, driver.initialReadOnlyFrames(cfg).first().data)
        val echo = driver.ingestNotification(APTBLEConstants.A8_INIT_PACKET, telemetry, cfg, nowMs, 11.0)
        telemetry = echo.telemetry
        assertFalse(echo.speedUpdated)
        assertNull(telemetry.speedKmh)
        assertArrayEquals(APTBLEConstants.A8_INIT_PACKET, next(12.1))

        val frame = MockAPTFrameBuilder.buildA8RealtimeFrame(
            voltageVolts = 72.0,
            busCurrentAmps = 3.0,
            rpm = 400,
            mosTempC = 30,
            motorTempC = 40,
            phasePeakAmps = 8.0
        )
        telemetry = driver.ingestNotification(frame.copyOfRange(0, 9), telemetry, cfg, nowMs, 12.9).telemetry
        assertArrayEquals(APTBLEConstants.CMD_REALTIME_V5, next(13.1))

        val received = driver.ingestNotification(frame.copyOfRange(9, frame.size), telemetry, cfg, nowMs, 13.2)
        telemetry = received.telemetry
        assertTrue(received.speedUpdated)
        assertEquals(36.0, telemetry.speedKmh ?: -1.0, 0.01)
        assertTrue(telemetry.detectedProtocolLabel?.contains("A8") == true)
        assertNull(next(20.0))
    }

    @Test
    fun automaticAptTriesEachBinaryQueryAndRepeatsAfterWriteModeChange() {
        val cfg = ExternalControllerConfig(enabled = true, kind = ExternalControllerKind.APT_AUTO)
        val queries = listOf(
            APTBLEConstants.CMD_REALTIME_V5,
            APTBLEConstants.CMD_REALTIME_V6,
            APTBLEConstants.CMD_REALTIME_AUSI
        )
        val sample = MockAPTFrameBuilder.buildLegacyRealtimeFrame(
            voltageVolts = 72.0,
            busCurrentAmps = 3.0,
            rpm = 400,
            mosTempC = 30,
            motorTempC = 40
        )

        for (target in queries.indices) {
            val driver = APTControllerDriver(ExternalControllerKind.APT_AUTO)
            var telemetry = ExternalControllerTelemetry()
            fun next(timeSec: Double): ByteArray? =
                driver.nextReadOnlyFrames(
                    uptimeSec = timeSec,
                    connectedAtUptimeSec = 10.0,
                    lastValidFrameUptimeSec = null,
                    lastWriteUptimeSec = null,
                    currentTelemetry = telemetry,
                    config = cfg
                ).frames.firstOrNull()?.data

            for (index in 0..target) {
                assertArrayEquals(queries[index], next(13.1 + index * 1.9))
            }
            val nowMs = 200_000L
            val receivedAt = 13.2 + target * 1.9
            repeat(3) {
                val warmup = driver.ingestNotification(sample, telemetry, cfg, nowMs, receivedAt)
                telemetry = warmup.telemetry
                assertFalse(warmup.speedUpdated)
            }
            val live = driver.ingestNotification(sample, telemetry, cfg, nowMs, receivedAt)
            telemetry = live.telemetry
            assertTrue(live.speedUpdated)
            assertEquals(400 * cfg.wheelCircumferenceMeters * 0.06, telemetry.speedKmh ?: -1.0, 0.01)
            assertArrayEquals(queries[target], next(21.0))

            driver.reset()
            assertArrayEquals(APTBLEConstants.A8_INIT_PACKET, driver.initialReadOnlyFrames(cfg).first().data)
            assertArrayEquals(queries.first(), next(23.5))

            driver.onWriteModeFlipped(24.0)
            assertArrayEquals(APTBLEConstants.A8_INIT_PACKET, driver.initialReadOnlyFrames(cfg).first().data)
            assertNull(next(25.0))
            assertArrayEquals(queries.first(), next(27.1))
            assertTrue(driver.minimumWriteModeProbeSec > 3.0 + 3.0 * 1.8)
        }
    }

    @Test
    fun controllerSpeedReachesDashboardAndExpiresAtSixSeconds() {
        val config = ExternalControllerConfig(
            enabled = true,
            kind = ExternalControllerKind.APT_LEGACY,
            wheelCircumferenceMeters = 1.5,
            gearRatio = 2.0,
            speedCalibrationFactor = 1.0
        )
        val driver = APTControllerDriver(ExternalControllerKind.APT_LEGACY)
        var telemetry = ExternalControllerTelemetry()
        val nowMs = 100_000L

        fun feed(rpm: Int, uptimeSec: Double) {
            val frame = MockAPTFrameBuilder.buildLegacyRealtimeFrame(
                voltageVolts = 72.0,
                busCurrentAmps = 2.0,
                rpm = rpm,
                mosTempC = 30,
                motorTempC = 32
            )
            telemetry = driver.ingestNotification(frame, telemetry, config, nowMs, uptimeSec).telemetry
        }

        fun snapshot(uptimeSec: Double, useSpeed: Boolean = true): TelemetrySnapshot {
            val history = ArrayList<Double>()
            return TelemetrySourceArbiter.merge(
                baseGpsSnapshot = TelemetrySnapshot(speedKmh = 9.0, telemetrySource = TelemetrySource.GPS_IMU),
                nowUptimeSec = uptimeSec,
                nowWallMs = nowMs,
                preferNinebotBLE = false,
                ninebotConnected = false,
                ninebotTelemetry = VehicleBLETelemetry(),
                ninebotSpeedHz = 0.0,
                controllerEnabled = true,
                useControllerSpeed = useSpeed,
                controllerConnected = true,
                controllerTelemetry = telemetry,
                controllerSpeedHz = 5.0,
                speedHistory = history,
                lastHistoryUptimeSec = 0.0
            ).snapshot
        }

        for (second in 1..4) feed(rpm = 600, uptimeSec = second.toDouble())
        val moving = snapshot(5.0)
        assertEquals(TelemetrySource.EXTERNAL_CONTROLLER, moving.telemetrySource)
        assertEquals(27.0, moving.speedKmh, 0.01)
        val fresh = telemetry.freshSpeedKmh(5.0, nowMs)
        assertNotNull(fresh)
        assertEquals(moving.speedKmh, fresh!!, 0.01)
        assertEquals(TelemetrySource.GPS_IMU, snapshot(5.0, useSpeed = false).telemetrySource)

        feed(rpm = 0, uptimeSec = 6.0)
        assertEquals(TelemetrySource.EXTERNAL_CONTROLLER, snapshot(11.9).telemetrySource)
        assertEquals(0.0, telemetry.freshSpeedKmh(11.9, nowMs) ?: -1.0, 0.001)
        assertNull(telemetry.freshSpeedKmh(12.0, nowMs))
        assertEquals(TelemetrySource.GPS_IMU, snapshot(12.0).telemetrySource)
        assertEquals(9.0, snapshot(12.0).speedKmh, 0.01)
    }

    @Test
    fun connectedCallbackReportsRawDeviceNameAndStandbyWakeResetsAptAutoProbe() {
        val transport = MockControllerBLETransport()
        transport.simulatedDeviceName = ""
        transport.simulatedDeviceID = "AA:BB:CC:DD:EE:FF"
        var fakeNow = 10.0
        val client = ExternalControllerBLEClient(
            transport = transport,
            timing = ExternalControllerBLEClient.TimingConfig(
                staleFrameTimeoutSec = 5.0,
                watchdogTickSec = 10.0,
                writeModeFlipTimeoutSec = 3.6
            ),
            clockSec = { fakeNow }
        )
        var reportedName: String? = null
        client.onConnectedDeviceUpdated = { name, _ -> reportedName = name }

        val cfg = ExternalControllerConfig(
            enabled = true,
            kind = ExternalControllerKind.APT_AUTO,
            preferredDeviceID = "AA:BB:CC:DD:EE:FF"
        )
        client.connect(cfg)
        client.syncBarrier()
        client.syncBarrier()

        assertEquals("", reportedName)
        assertArrayEquals(APTBLEConstants.A8_INIT_PACKET, transport.writtenFrames.last())

        client.setBackgroundStandbyMode(true)
        client.syncBarrier()
        transport.clearRecordedWrites()
        fakeNow = 50.0
        client.setBackgroundStandbyMode(false)
        client.syncBarrier()
        assertArrayEquals(APTBLEConstants.A8_INIT_PACKET, transport.writtenFrames.first())
        client.shutdown()
    }

    @Test
    fun ausiHandshakeHeartbeatFramingAndFragmentReassembly() {
        assertTrue(AUSIChecksum.isValidFrame(AUSIBLEConstants.HANDSHAKE_PACKET))
        assertEquals(
            0x3883,
            AUSIChecksum.crc16Modbus(
                byteArrayOf(0x0C, 0x00, 0x31, 0x01, 0x1F, 0x01, 0x41, 0x55, 0x02, 0x00, 0x07)
            )
        )
        assertArrayEquals(AUSIBLEConstants.ZERO_SEQ_HEARTBEAT_PACKET, AUSIChecksum.makeHeartbeatPacket(seq = 0, ack = 0))

        val cfg = ExternalControllerConfig(
            enabled = true,
            kind = ExternalControllerKind.AUSI,
            wheelCircumferenceMeters = 1.50
        )
        val driver = AUSIControllerDriver()
        var tel = ExternalControllerTelemetry()
        assertArrayEquals(AUSIBLEConstants.HANDSHAKE_PACKET, driver.initialReadOnlyFrames(cfg).first().data)
        assertTrue(driver.nextReadOnlyFrames(10.15, 10.0, null, 10.0, tel, cfg).frames.isEmpty())

        val hb1 = driver.nextReadOnlyFrames(10.21, 10.0, null, 10.0, tel, cfg).frames.first().data
        assertArrayEquals(AUSIChecksum.makeHeartbeatPacket(seq = 1, ack = 0), hb1)
        val hb2 = driver.nextReadOnlyFrames(10.34, 10.0, null, 10.21, tel, cfg).frames.first().data
        assertArrayEquals(AUSIChecksum.makeHeartbeatPacket(seq = 2, ack = 1), hb2)

        val retry = driver.nextReadOnlyFrames(12.05, 10.0, null, 11.90, tel, cfg).frames.first().data
        assertArrayEquals(AUSIBLEConstants.HANDSHAKE_PACKET, retry)
        assertTrue(driver.nextReadOnlyFrames(12.18, 10.0, null, 12.05, tel, cfg).frames.isEmpty())

        val frags = MockAUSIFrameBuilder.buildFragmentedRealtimeFrames(
            faultState = (1L shl 3) or (1L shl 17),
            voltageVolts = 72.0,
            busCurrentAmps = -12.5,
            rpm = -800,
            phaseCurrentAmps = 65.0,
            mosTempC = 41.2,
            motorTempC = 53.8,
            gear = 3,
            brake = true
        )
        assertEquals(3, frags.size)
        assertEquals(0x33, frags[0][3].toInt() and 0xFF)
        assertEquals(0x33, frags[1][3].toInt() and 0xFF)
        assertEquals(0x31, frags[2][3].toInt() and 0xFF)

        val nowMs = 100_000L
        val orphanRes = driver.ingestNotification(frags[1], tel, cfg, nowMs, 12.30)
        assertFalse(orphanRes.speedUpdated)
        assertNull(orphanRes.telemetry.speedKmh)

        val ack = MockAUSIFrameBuilder.buildHandshakeAckFrame()
        val garbage = byteArrayOf(0xAA.toByte(), 0x02, 0xFF.toByte())
        val stream = garbage + ack + frags[0] + frags[1] + frags[2]
        var idx = 0
        var lastRes: ControllerDecodeResult? = null
        while (idx < stream.size) {
            val end = minOf(stream.size, idx + 7)
            val res = driver.ingestNotification(stream.copyOfRange(idx, end), tel, cfg, nowMs, 12.40)
            tel = res.telemetry
            if (res.speedUpdated) lastRes = res
            idx = end
        }

        assertNotNull(lastRes)
        assertEquals(72.0, tel.packVoltageVolts ?: 0.0, 0.01)
        assertEquals(-12.5, tel.lineCurrentAmps ?: 0.0, 0.01)
        assertEquals(-900.0, tel.powerWatts ?: 0.0, 0.1)
        assertEquals(-900.0, tel.peakRegenWatts, 0.1)
        assertEquals(72.0, tel.speedKmh ?: 0.0, 0.01)
        assertEquals(41, tel.controllerTempC)
        assertEquals(54, tel.motorTempC)
        assertEquals(65.0, tel.phaseACurrentAmps ?: 0.0, 0.1)
        assertEquals(3, tel.gear)
        assertEquals(true, tel.brakeActive)
        assertTrue((tel.faultFlags ?: 0) != 0)
    }
}
