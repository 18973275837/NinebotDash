// Copyright (c) 2026 chang797 <https://github.com/chang797>
// Copyright (c) 2026 Fancy (zyfzsi) <https://github.com/zyfzsi/NinebotDash>
// SPDX-License-Identifier: GPL-3.0-only
// Contribution to NinebotDash under the additional terms in NOTICE.

import XCTest
@testable import NinebotDashCore

final class AccessoryScanTests: XCTestCase {
    private func device(
        _ id: String, _ name: String, rssi: Int = -68,
        source: BLEDiscoveredDevice.NameSource = .advertised,
        services: [String] = [], manufacturers: [UInt16] = []
    ) -> BLEDiscoveredDevice {
        BLEDiscoveredDevice(
            id: id, name: name, rssi: rssi, advertisesNUS: false,
            advertisedServiceUUIDs: services, manufacturerIDs: manufacturers, nameSource: source
        )
    }

    func testSplitBMSAdvertisementsKeepRowsAndIdentity() {
        var scan = AccessoryScanResults { BMSDriverRegistry.inferKind(for: $0) != nil }
        scan.record(device("a", "未命名", rssi: 127, source: .placeholder))
        scan.record(device("b", "ANT-BLE-01"))
        scan.record(device("unrelated", "Headphones"))
        XCTAssertEqual(scan.matchingDevices.map(\.id), ["b"])

        scan.record(device("a", "BT05", rssi: 0, source: .cached))
        scan.record(device("a", "ANT-BLE-01", services: ["FFE0"]))
        scan.record(device("a", "未命名", rssi: -50, source: .placeholder, manufacturers: [0x1234]))
        scan.record(device("b", "ANT-BLE-01", rssi: -92))
        XCTAssertEqual(scan.devices.map(\.id), ["a", "b", "unrelated"])
        XCTAssertEqual(scan.matchingDevices.map(\.id), ["b", "a"])
        XCTAssertEqual(scan.devices.first?.name, "ANT-BLE-01")
        XCTAssertEqual(scan.devices.first?.advertisedServiceUUIDs, ["FFE0"])
        XCTAssertEqual(scan.devices.first?.manufacturerIDs, [0x1234])
    }

    func testSmallSignalChangesAndMissingRSSIDoNotRefreshTheList() {
        var scan = AccessoryScanResults()
        XCTAssertTrue(scan.record(device("a", "BT05", rssi: 0, source: .cached)))
        XCTAssertTrue(scan.record(device("a", "BT05", rssi: -62)))
        for rssi in [-63, -59, 0, 127, -62] {
            XCTAssertFalse(scan.record(device("a", "BT05", rssi: rssi)))
        }
        XCTAssertTrue(scan.record(device("a", "BT05", rssi: -77)))
        XCTAssertEqual(scan.devices.map(\.rssi), [-77])
    }

    func testControllerNamesWithExplicitProtocolAndGenericRetailNames() {
        XCTAssertEqual(ExternalControllerRegistry.matchedKind(for: device("a", "APTA8-F400")), .aptA8)
        XCTAssertEqual(ExternalControllerRegistry.matchedKind(for: device("b", "aptAUSI_01")), .aptAusi)
        XCTAssertNil(APTControllerDriver.explicitVariant(forDeviceName: "APT-F400"))
        XCTAssertEqual(ExternalControllerRegistry.scannerBadgeText(for: device("c", "APT-F400")), "APT 控制器")
        XCTAssertNil(ExternalControllerRegistry.matchedKind(for: device("d", "USB Adapter A8")))
        let retail = device("e", "APT-F750")
        XCTAssertEqual(ExternalControllerRegistry.selectionKind(for: retail, current: .fardriver), .aptAuto)
        XCTAssertEqual(ExternalControllerRegistry.selectionKind(for: retail, current: .aptAusi), .aptAusi)
        XCTAssertEqual(ExternalControllerRegistry.selectionKind(for: device("f", "APTA8-F300"), current: .aptAuto), .aptA8)
    }

    func testAutomaticAPTWaitsForLiveDataAndAcceptsLateSplitA8() throws {
        let cfg = ExternalControllerConfig(enabled: true, kind: .aptAuto, wheelCircumferenceMeters: 1.5)
        let driver = ExternalControllerRegistry.makeDriver(for: .aptAuto)
        var telemetry = ExternalControllerTelemetry()
        let now = Date()
        func next(at time: TimeInterval) -> Data? {
            driver.nextReadOnlyFrames(uptime: time, connectedAtUptime: 10, lastValidFrameUptime: nil,
                                      lastWriteUptime: nil, currentTelemetry: telemetry, config: cfg).frames.first?.data
        }
        XCTAssertEqual(driver.initialReadOnlyFrames(config: cfg).first?.data, APTBLEConstants.a8InitPacket)
        let echo = driver.ingestNotification(APTBLEConstants.a8InitPacket, into: &telemetry, config: cfg, now: now, uptime: 11)
        XCTAssertFalse(echo.speedUpdated)
        XCTAssertNil(telemetry.speedKmh)
        XCTAssertEqual(next(at: 12.1), APTBLEConstants.a8InitPacket)
        let frame = MockAPTFrameBuilder.buildA8RealtimeFrame(
            voltageVolts: 72, busCurrentAmps: 3, rpm: 400, mosTempC: 30, motorTempC: 40, phasePeakAmps: 8
        )
        _ = driver.ingestNotification(frame.prefix(9), into: &telemetry, config: cfg, now: now, uptime: 12.9)
        XCTAssertEqual(next(at: 13.1), APTBLEConstants.cmdRealtimeV5)
        let received = driver.ingestNotification(frame.dropFirst(9), into: &telemetry, config: cfg, now: now, uptime: 13.2)
        XCTAssertTrue(received.speedUpdated)
        XCTAssertEqual(try XCTUnwrap(telemetry.speedKmh), 36, accuracy: 0.01)
        XCTAssertTrue(telemetry.detectedProtocolLabel?.contains("A8") == true)
        XCTAssertNil(next(at: 20))
    }

    func testAutomaticAPTTriesEachBinaryQueryAndRepeatsAfterWriteModeChange() throws {
        let cfg = ExternalControllerConfig(enabled: true, kind: .aptAuto)
        let queries = [APTBLEConstants.cmdRealtimeV5, APTBLEConstants.cmdRealtimeV6, APTBLEConstants.cmdRealtimeAusi]
        let sample = MockAPTFrameBuilder.buildLegacyRealtimeFrame(
            voltageVolts: 72, busCurrentAmps: 3, rpm: 400, mosTempC: 30, motorTempC: 40
        )
        for target in queries.indices {
            let driver = APTControllerDriver(kind: .aptAuto)
            var telemetry = ExternalControllerTelemetry()
            func next(at time: TimeInterval) -> Data? {
                driver.nextReadOnlyFrames(uptime: time, connectedAtUptime: 10, lastValidFrameUptime: nil,
                                          lastWriteUptime: nil, currentTelemetry: telemetry, config: cfg).frames.first?.data
            }
            for index in 0...target {
                XCTAssertEqual(next(at: 13.1 + Double(index) * 1.9), queries[index])
            }
            let now = Date()
            let receivedAt = 13.2 + Double(target) * 1.9
            for _ in 0..<3 {
                let warmup = driver.ingestNotification(sample, into: &telemetry, config: cfg, now: now, uptime: receivedAt)
                XCTAssertFalse(warmup.speedUpdated)
            }
            let live = driver.ingestNotification(sample, into: &telemetry, config: cfg, now: now, uptime: receivedAt)
            XCTAssertTrue(live.speedUpdated)
            XCTAssertEqual(try XCTUnwrap(telemetry.speedKmh), 400 * cfg.wheelCircumferenceMeters * 0.06, accuracy: 0.01)
            XCTAssertEqual(next(at: 21), queries[target])
            driver.reset()
            XCTAssertEqual(driver.initialReadOnlyFrames(config: cfg).first?.data, APTBLEConstants.a8InitPacket)
            XCTAssertEqual(next(at: 23.5), queries.first)
            driver.onWriteModeFlipped(uptime: 24)
            XCTAssertEqual(driver.initialReadOnlyFrames(config: cfg).first?.data, APTBLEConstants.a8InitPacket)
            XCTAssertNil(next(at: 25))
            XCTAssertEqual(next(at: 27.1), queries.first)
            XCTAssertGreaterThan(driver.minimumWriteModeProbeSec, 3 + 3 * 1.8)
        }
    }

    func testControllerSpeedReachesDashboardAndExpiresAtSixSeconds() throws {
        let config = ExternalControllerConfig(
            enabled: true, kind: .aptLegacy, wheelCircumferenceMeters: 1.5,
            gearRatio: 2, speedCalibrationFactor: 1
        )
        let driver = APTControllerDriver(kind: .aptLegacy)
        var telemetry = ExternalControllerTelemetry()
        let now = Date(timeIntervalSince1970: 100)
        func feed(rpm: Int, uptime: TimeInterval) {
            let frame = MockAPTFrameBuilder.buildLegacyRealtimeFrame(
                voltageVolts: 72, busCurrentAmps: 2, rpm: rpm, mosTempC: 30, motorTempC: 32
            )
            _ = driver.ingestNotification(frame, into: &telemetry, config: config, now: now, uptime: uptime)
        }
        func snapshot(at uptime: TimeInterval, useSpeed: Bool = true) -> TelemetrySnapshot {
            var history: [Double] = []
            var historyTime: TimeInterval = 0
            return TelemetrySourceArbiter.merge(
                baseGpsSnapshot: TelemetrySnapshot(speedKmh: 9, telemetrySource: .gpsIMU),
                nowUptime: uptime, preferNinebotBLE: false, ninebotConnected: false,
                ninebotTelemetry: VehicleBLETelemetry(), ninebotSpeedHz: 0,
                controllerEnabled: true, useControllerSpeed: useSpeed, controllerConnected: true,
                controllerTelemetry: telemetry, controllerSpeedHz: 5,
                speedHistory: &history, lastHistoryUptime: &historyTime
            ).snapshot
        }

        for second in 1...4 { feed(rpm: 600, uptime: Double(second)) }
        let moving = snapshot(at: 5)
        XCTAssertEqual(moving.telemetrySource, .externalController)
        XCTAssertEqual(moving.speedKmh, 27, accuracy: 0.01)
        XCTAssertEqual(try XCTUnwrap(telemetry.freshSpeedKmh(at: 5, now: now)), moving.speedKmh, accuracy: 0.01)
        XCTAssertEqual(snapshot(at: 5, useSpeed: false).telemetrySource, .gpsIMU)

        feed(rpm: 0, uptime: 6)
        XCTAssertEqual(snapshot(at: 11.9).telemetrySource, .externalController)
        XCTAssertEqual(telemetry.freshSpeedKmh(at: 11.9, now: now), 0)
        XCTAssertNil(telemetry.freshSpeedKmh(at: 12, now: now))
        XCTAssertEqual(snapshot(at: 12).telemetrySource, .gpsIMU)
        XCTAssertEqual(snapshot(at: 12).speedKmh, 9)
    }

    func testProvisionalFFE0MatchIsPrunedWhenScanResponseRevealsExcludedDevice() {
        var scan = AccessoryScanResults { ExternalControllerRegistry.matchedKind(for: $0) != nil }
        scan.record(device("led", "外接控制器", rssi: -64, source: .placeholder, services: ["FFE0"]))
        scan.record(device("apt", "外接控制器 (系统已连)", rssi: 0, source: .placeholder, services: ["FFE0"]))
        XCTAssertEqual(scan.matchingDevices.map(\.id), ["led", "apt"])

        // Scan response reveals LED strip -> must be removed from matching controller list while keeping raw devices order.
        scan.record(device("led", "LEDDMX-01", rssi: -63, source: .advertised))
        scan.record(device("apt", "APT-F750", rssi: -58, source: .advertised))
        XCTAssertEqual(scan.devices.map(\.id), ["led", "apt"])
        XCTAssertEqual(scan.matchingDevices.map(\.id), ["apt"])
        XCTAssertEqual(ExternalControllerRegistry.scannerBadgeText(for: scan.matchingDevices[0]), "APT 控制器")
    }

    func testConnectedCallbackReportsRawDeviceNameAndStandbyWakeResetsAPTAutoProbe() {
        let transport = MockControllerBLETransport()
        transport.simulatedDeviceName = ""
        transport.simulatedDeviceID = "UUID-NAMELESS-APT"
        var fakeNow: TimeInterval = 10.0
        let client = ExternalControllerBLEClient(
            transport: transport,
            timing: .init(staleFrameTimeoutSec: 5.0, watchdogTickSec: 10.0, writeModeFlipTimeoutSec: 3.6),
            uptimeProvider: { fakeNow }
        )
        var reportedName: String?
        client.onConnectedDeviceUpdated = { name, _ in reportedName = name }

        let cfg = ExternalControllerConfig(enabled: true, kind: .aptAuto, preferredDeviceID: "UUID-NAMELESS-APT")
        client.connect(config: cfg)
        client.syncBarrier()
        client.syncBarrier()

        XCTAssertEqual(reportedName, "")
        XCTAssertEqual(transport.writtenFrames.last, APTBLEConstants.a8InitPacket)

        // Enter standby, advance past A8 window without locking realtime data, then wake: must restart from A8 init.
        client.setBackgroundStandbyMode(true)
        client.syncBarrier()
        transport.clearRecordedWrites()
        fakeNow = 50.0
        client.setBackgroundStandbyMode(false)
        client.syncBarrier()
        XCTAssertEqual(transport.writtenFrames.first, APTBLEConstants.a8InitPacket)
        client.disconnect()
        client.syncBarrier()
    }
}
