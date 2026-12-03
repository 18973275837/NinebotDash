// Copyright (c) 2026 Fancy (zyfzsi) <https://github.com/zyfzsi/NinebotDash>
// SPDX-License-Identifier: GPL-3.0-only
// Licensed under the GNU General Public License v3.0 with additional terms under Section 7 (see NOTICE).

import Foundation

/// Strictly read-only BLE driver for LuXing (陆行) EM02 / EM2APP Bluetooth battery metering modules.
/// Protocol layout references the open-source MIT `lswlc33/maibms` (`LuXingProtocol`) read-only spec
/// and real-device EM2APP verification contributed in NinebotDash Issue #45 (`@deanwu333`).
///
/// Protocol notes:
/// - Standard Modbus RTU over BLE UART bridge: Service `FFE0`, Notify `FFE1`, Write `FFE2` (fallback `FFE1`).
/// - Slave address fixed `0x01`; strictly read-only function code `0x03` (Read Holding Registers); CRC-16/MODBUS LE.
/// - Adaptive three-block rotation with single request in flight:
///   - Realtime `0x0FFC` x54 (108B): sole source of live voltage, current, SOC, cells, temperatures, rated Ah.
///   - Relay `0x1068` x45 (90B): relayed BMS brand & name metadata (relay voltage is deliberately never merged into pack voltage).
///   - Cycles `0x1038` x48 (96B): charge cycle count metadata.
///   - Device info `0x0FA0` x89 (178B): whitelisted and cleanly consumed if received, never scheduled (pacing-only).
/// - Wire current (`systemCurrent`, Int32 LE, 0.01A) is discharge-positive on EM02 hardware and is negated at the
///   driver boundary to match `BMSTelemetry` (`+` charging / regen, `-` discharging).
/// - Never emits write / calibration / parameter commands (enforced by byte-exact outbound whitelist).
/// - Device identification relies on the `EM2APP` name prefix (`CJ01` is explicitly excluded: incompatible register map).
public final class LuxingBMSDriver: BMSDriver {
    public static let bleProfileStatic = BMSBLEProfile(
        preferredServiceUUIDs: ["FFE0"],
        fallbackServiceUUIDs: [],
        preferredNotifyUUIDs: ["FFE1"],
        preferredWriteUUIDs: ["FFE2", "FFE1"],
        nameHintPrefixes: ["EM2APP"],
        manufacturerIDs: [],
        skipMtuRequest: true,
        allowAnyNotifyCharacteristicFallback: true
    )

    public static let defaultSlaveID: UInt8 = 0x01
    public static let minRequestIntervalSec: TimeInterval = 0.3
    public static let requestTimeoutSec: TimeInterval = 1.5

    // Register blocks (start address, register count, expected response byteCount).
    public static let infoStartAddr: UInt16 = 0x0FA0
    public static let infoRegCount: UInt16 = 89
    public static let infoByteCount: Int = 178

    public static let realtimeStartAddr: UInt16 = 0x0FFC
    public static let realtimeRegCount: UInt16 = 54
    public static let realtimeByteCount: Int = 108

    public static let relayStartAddr: UInt16 = 0x1068
    public static let relayRegCount: UInt16 = 45
    public static let relayByteCount: Int = 90

    public static let cyclesStartAddr: UInt16 = 0x1038
    public static let cyclesRegCount: UInt16 = 48
    public static let cyclesByteCount: Int = 96

    public static let stepRealtime: Int = 0
    public static let stepRelay: Int = 1
    public static let stepCycles: Int = 2
    public static let stepCount: Int = 3

    /// Strictly read-only Modbus RTU function code `0x03` (Read Holding Registers) request builder.
    private static func makeReadCommand(startAddr: UInt16, regCount: UInt16) -> Data {
        var frame: [UInt8] = [
            defaultSlaveID,
            0x03,
            UInt8((startAddr >> 8) & 0xFF),
            UInt8(startAddr & 0xFF),
            UInt8((regCount >> 8) & 0xFF),
            UInt8(regCount & 0xFF)
        ]
        let crc = BMSChecksum.crc16Modbus(frame[...])
        frame.append(UInt8(crc & 0xFF))
        frame.append(UInt8((crc >> 8) & 0xFF))
        return Data(frame)
    }

    public static let infoCommand: Data = makeReadCommand(startAddr: infoStartAddr, regCount: infoRegCount)
    public static let realtimeCommand: Data = makeReadCommand(startAddr: realtimeStartAddr, regCount: realtimeRegCount)
    public static let relayCommand: Data = makeReadCommand(startAddr: relayStartAddr, regCount: relayRegCount)
    public static let cyclesCommand: Data = makeReadCommand(startAddr: cyclesStartAddr, regCount: cyclesRegCount)

    public static let allCommands: [Data] = [
        infoCommand,
        realtimeCommand,
        relayCommand,
        cyclesCommand
    ]

    /// Boundary read-only whitelist verifying `data` byte-for-byte equals one of the four FC03 requests.
    public static func isPermittedReadOnlyCommand(_ data: Data) -> Bool {
        allCommands.contains(data)
    }

    public static func commandForStep(_ step: Int) -> Data {
        switch step % stepCount {
        case stepRealtime: return realtimeCommand
        case stepRelay: return relayCommand
        default: return cyclesCommand
        }
    }

    public static func expectedByteCountForStep(_ step: Int) -> Int {
        switch step % stepCount {
        case stepRealtime: return realtimeByteCount
        case stepRelay: return relayByteCount
        default: return cyclesByteCount
        }
    }

    public static func isKnownResponseByteCount(_ byteCount: Int) -> Bool {
        byteCount == infoByteCount
            || byteCount == realtimeByteCount
            || byteCount == relayByteCount
            || byteCount == cyclesByteCount
    }

    /// Best-effort name check used for GATT characteristic preference (`FFE2`) and auto-probe ordering.
    /// Explicitly excludes `CJ01` which shares the `FFE0` bridge but uses an incompatible register map.
    public static func looksLikeLuxingDeviceName(_ rawName: String) -> Bool {
        let upper = rawName.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        if upper.hasPrefix("CJ01") { return false }
        return upper.hasPrefix("EM2APP")
    }

    /// Maps LuXing's relayed BMS vendor ID (`d[50]` in the 90B relay block) to a concise Chinese brand label.
    public static func relayBrandName(for code: UInt8) -> String? {
        switch code {
        case 1: return "彦阳"
        case 2: return "蚂蚁"
        case 3: return "嘉佰达"
        case 4: return "极空"
        case 5: return "超力源"
        case 6: return "达锂"
        case 7: return "小哈"
        case 8: return "陆行电量计"
        case 9: return "蓝宝"
        case 10: return "蓝宝（带天线）"
        case 11: return "黑蛇精灵"
        case 12: return "明唐"
        case 13: return "小哈换电"
        case 14: return "电岭"
        case 15: return "锋锐"
        case 16: return "比亚迪"
        case 17: return "亿纬"
        case 18: return "超威"
        case 19: return "天能"
        case 20: return "闪充"
        case 21: return "佰铭城"
        case 22: return "黄金锂电"
        case 23: return "华集源"
        case 24: return "弗铭"
        case 25: return "星恒"
        case 26: return "新途"
        case 28: return "优旦"
        case 29: return "中船海为"
        case 30: return "克林"
        case 31: return "乐充"
        case 32: return "澄芯"
        case 33: return "新能安"
        case 34: return "美顺"
        default: return nil
        }
    }

    /// Temperature register encoding: `°C = raw - 40`; raw `0` (-40°C) and `0xFF` denote unconnected / invalid.
    private static func decodeOffsetTemp(_ raw: UInt8) -> Double? {
        guard raw > 0 && raw < 0xFF else { return nil }
        let c = Double(raw) - 40.0
        guard c >= -39.0 && c <= 140.0 else { return nil }
        return c
    }

    public var kind: BMSKind { .luxing }
    public var bleProfile: BMSBLEProfile { Self.bleProfileStatic }

    private var frameBuffer: [UInt8] = []
    private var stepIndex: Int = stepRealtime
    private var pendingStep: Int?
    private var pendingSentUptime: TimeInterval?
    private var lastRealtimeCompleteUptime: TimeInterval?
    private var lastRelayUptime: TimeInterval?
    private var lastCyclesUptime: TimeInterval?
    private var cycleCounter: Int = 0
    private var hasReceivedValidDataFrame: Bool = false

    private var cachedRelayBrand: String?
    private var cachedRelayName: String?

    public init() {}

    public func reset() {
        frameBuffer.removeAll(keepingCapacity: true)
        stepIndex = Self.stepRealtime
        pendingStep = nil
        pendingSentUptime = nil
        lastRealtimeCompleteUptime = nil
        lastRelayUptime = nil
        lastCyclesUptime = nil
        cycleCounter = 0
        hasReceivedValidDataFrame = false
        cachedRelayBrand = nil
        cachedRelayName = nil
    }

    public func matchConfidence(for device: BLEDiscoveredDevice) -> Int {
        let rawName = device.name.trimmingCharacters(in: .whitespacesAndNewlines)
        let upper = rawName.uppercased()
        if upper.hasPrefix("CJ01") { return 0 }

        var score = 0
        let hasFFE0 = device.advertisedServiceUUIDs.contains { BMSChecksum.uuidMatches($0, expected: "FFE0") }
        if upper.hasPrefix("EM2APP") {
            score += 95
        }
        if hasFFE0 && score >= 90 {
            score += 5
        }
        return score
    }

    public func initialHandshakeFrames() -> [Data] {
        frameBuffer.removeAll(keepingCapacity: true)
        stepIndex = Self.stepRealtime
        pendingStep = Self.stepRealtime
        pendingSentUptime = nil
        lastRealtimeCompleteUptime = nil
        lastRelayUptime = nil
        lastCyclesUptime = nil
        cycleCounter = 0
        let cmd = Self.commandForStep(Self.stepRealtime)
        guard Self.isPermittedReadOnlyCommand(cmd) else { return [] }
        return [cmd]
    }

    public func nextPollFrames(
        uptime: TimeInterval,
        connectedAtUptime: TimeInterval,
        lastValidFrameUptime: TimeInterval?,
        lastPollUptime: TimeInterval?,
        pollIntervalSec: TimeInterval
    ) -> [Data] {
        let lastSent = pendingSentUptime ?? lastPollUptime ?? connectedAtUptime

        if pendingStep != nil {
            guard (uptime - lastSent) >= Self.requestTimeoutSec else { return [] }
            if !hasReceivedValidDataFrame && lastValidFrameUptime == nil {
                // Retry realtime block until the first valid live reading arrives.
                pendingStep = Self.stepRealtime
                pendingSentUptime = uptime
                guard Self.isPermittedReadOnlyCommand(Self.realtimeCommand) else { return [] }
                return [Self.realtimeCommand]
            }
            // Data is already flowing: skip the timed-out block without retry and advance.
            completePendingAdvance(uptime: uptime)
        }

        let current = stepIndex
        if current == Self.stepRealtime {
            let cycleRef = lastRealtimeCompleteUptime ?? connectedAtUptime
            guard (uptime - cycleRef) >= pollIntervalSec else { return [] }
        }
        guard (uptime - lastSent) >= Self.minRequestIntervalSec else { return [] }

        pendingStep = current
        pendingSentUptime = uptime
        let cmd = Self.commandForStep(current)
        guard Self.isPermittedReadOnlyCommand(cmd) else { return [] }
        return [cmd]
    }

    public func ingestNotification(
        _ chunk: Data,
        into telemetry: inout BMSTelemetry,
        now: Date,
        uptime: TimeInterval
    ) -> BMSDecodeResult {
        let bytes = [UInt8](chunk)
        guard !bytes.isEmpty else { return BMSDecodeResult() }

        frameBuffer.append(contentsOf: bytes)
        var result = BMSDecodeResult()

        while !frameBuffer.isEmpty {
            if frameBuffer[0] != Self.defaultSlaveID {
                frameBuffer.removeFirst()
                result.droppedBytes += 1
                continue
            }
            guard frameBuffer.count >= 2 else { break }
            let fc = frameBuffer[1]

            // 1. Normal Modbus RTU FC03 reply: `[0x01, 0x03, byteCount, payload..., crcLo, crcHi]`
            if fc == 0x03 {
                guard frameBuffer.count >= 3 else { break }
                let byteCount = Int(frameBuffer[2])
                guard Self.isKnownResponseByteCount(byteCount) else {
                    frameBuffer.removeFirst()
                    result.droppedBytes += 1
                    continue
                }
                let totalLen = byteCount + 5
                guard frameBuffer.count >= totalLen else { break }

                let frame = Array(frameBuffer[0..<totalLen])
                let expectedCrc = BMSChecksum.crc16Modbus(frame[0..<(totalLen - 2)])
                let actualCrc = BMSChecksum.readUInt16LE(frame, at: totalLen - 2)
                if expectedCrc != actualCrc {
                    frameBuffer.removeFirst()
                    result.droppedBytes += 1
                    continue
                }

                frameBuffer.removeFirst(totalLen)
                let payload = Array(frame[3..<(3 + byteCount)])
                dispatchValidPayload(
                    payload,
                    byteCount: byteCount,
                    into: &telemetry,
                    now: now,
                    uptime: uptime,
                    result: &result
                )
                continue
            }

            // 2. Modbus Exception reply: `[0x01, 0x83, exCode, crcLo, crcHi]` (fixed 5 bytes)
            if fc == 0x83 {
                guard frameBuffer.count >= 5 else { break }
                let frame = Array(frameBuffer[0..<5])
                let expectedCrc = BMSChecksum.crc16Modbus(frame[0..<3])
                let actualCrc = BMSChecksum.readUInt16LE(frame, at: 3)
                if expectedCrc != actualCrc {
                    frameBuffer.removeFirst()
                    result.droppedBytes += 1
                    continue
                }
                frameBuffer.removeFirst(5)
                handleModbusException(code: frame[2], uptime: uptime, result: &result)
                continue
            }

            // 3. Resync to next plausible `[0x01, 0x03|0x83]` header.
            if let nextIdx = findNextHeader(in: frameBuffer, from: 1) {
                frameBuffer.removeFirst(nextIdx)
                result.droppedBytes += nextIdx
            } else {
                let keep = min(1, frameBuffer.count)
                let drop = frameBuffer.count - keep
                if drop > 0 {
                    frameBuffer.removeFirst(drop)
                    result.droppedBytes += drop
                }
                break
            }
        }

        if frameBuffer.count > 1024 {
            let drop = frameBuffer.count - 256
            frameBuffer.removeFirst(drop)
            result.droppedBytes += drop
        }

        return result
    }

    // MARK: - Dispatch & Exception Handling

    private func dispatchValidPayload(
        _ payload: [UInt8],
        byteCount: Int,
        into telemetry: inout BMSTelemetry,
        now: Date,
        uptime: TimeInterval,
        result: inout BMSDecodeResult
    ) {
        switch byteCount {
        case Self.realtimeByteCount:
            if decodeRealtime(payload, into: &telemetry, now: now, uptime: uptime) {
                hasReceivedValidDataFrame = true
                result.validFrames += 1
                result.telemetryUpdated = true
                result.detectedKind = .luxing
                result.protocolLabel = telemetry.detectedProtocolLabel
                if let expected = pendingStep, Self.expectedByteCountForStep(expected) == byteCount {
                    completePendingAdvance(uptime: uptime)
                }
            }
        case Self.relayByteCount:
            if decodeRelay(payload, into: &telemetry, now: now, uptime: uptime) {
                result.validFrames += 1
                result.telemetryUpdated = telemetry.hasValidBatteryData
                result.detectedKind = .luxing
                result.protocolLabel = telemetry.detectedProtocolLabel
                if let expected = pendingStep, Self.expectedByteCountForStep(expected) == byteCount {
                    completePendingAdvance(uptime: uptime)
                }
            }
        case Self.cyclesByteCount:
            if decodeCycles(payload, into: &telemetry, now: now, uptime: uptime) {
                result.validFrames += 1
                result.telemetryUpdated = telemetry.hasValidBatteryData
                result.detectedKind = .luxing
                result.protocolLabel = telemetry.detectedProtocolLabel
                if let expected = pendingStep, Self.expectedByteCountForStep(expected) == byteCount {
                    completePendingAdvance(uptime: uptime)
                }
            }
        default:
            // Info block (178B): pacing-only, never decoded into telemetry.
            if hasReceivedValidDataFrame {
                result.validFrames += 1
            }
        }
    }

    private func handleModbusException(code: UInt8, uptime: TimeInterval, result: inout BMSDecodeResult) {
        // Never count an exception as a valid frame before live data has arrived,
        // preventing incompatible FFE0 Modbus boards (e.g. Yanyang / CJ01) from falsely locking AutoDetect.
        if hasReceivedValidDataFrame {
            result.validFrames += 1
        }
        guard let active = pendingStep else { return }
        if active == Self.stepRealtime && !hasReceivedValidDataFrame {
            result.diagnosticMessage = String(format: "陆行电量计实时数据块返回 Modbus 异常 0x%02X", code)
            pendingStep = nil
            pendingSentUptime = nil
        } else {
            completePendingAdvance(uptime: uptime)
        }
    }

    // MARK: - Block Decoders

    /// Realtime block (byteCount 108). Multi-byte fields are little-endian; offsets are relative to
    /// the start of the payload (after `[0x01, 0x03, byteCount]`).
    private func decodeRealtime(
        _ d: [UInt8],
        into telemetry: inout BMSTelemetry,
        now: Date,
        uptime: TimeInterval
    ) -> Bool {
        guard d.count >= Self.realtimeByteCount else { return false }

        let cellCount = Int(d[0])
        guard cellCount <= 30 else { return false }
        let mosSensorCount = Int(d[2])
        let balaSensorCount = Int(d[4])
        let ntcCount = Int(d[7])
        guard mosSensorCount <= 8 && balaSensorCount <= 8 && ntcCount <= 16 else { return false }

        // Keep MOS / balancer temperatures in `mosfetTempC` (same convention as YanyangBMSDriver)
        // and battery NTC probes `T1..T8` in `temperaturesC`.
        var mosCandidates: [Double] = []
        if mosSensorCount > 0, let mosC = Self.decodeOffsetTemp(d[3]) {
            mosCandidates.append(mosC)
        }
        if balaSensorCount > 0, let balaC = Self.decodeOffsetTemp(d[5]) {
            mosCandidates.append(balaC)
        }
        let mosTemp = mosCandidates.max()

        var temps: [Double] = []
        let clampedNtc = min(ntcCount, 8)
        for i in 0..<clampedNtc {
            if let t = Self.decodeOffsetTemp(d[8 + i]) {
                temps.append(t)
            }
        }

        let rawVoltageMv = BMSChecksum.readUInt32LE(d, at: 22)
        let voltageVolts: Double?
        if rawVoltageMv == 0xFFFF_FFFF || rawVoltageMv == 0 || rawVoltageMv > 650_000 {
            voltageVolts = nil
        } else {
            voltageVolts = Double(rawVoltageMv) / 1000.0
        }

        let rawCurrentCentiA = BMSChecksum.readInt32LE(d, at: 26)
        let currentAmps: Double?
        if rawCurrentCentiA == Int32.max || abs(Int64(rawCurrentCentiA)) > 1_000_000 {
            currentAmps = nil
        } else if rawCurrentCentiA == 0 {
            currentAmps = 0.0
        } else {
            // EM02 wire current is discharge-positive; negate into BMSTelemetry charge-positive convention.
            currentAmps = -(Double(rawCurrentCentiA) / 100.0)
        }

        var cells: [Double] = []
        cells.reserveCapacity(cellCount)
        for i in 0..<cellCount {
            let mv = BMSChecksum.readUInt16LE(d, at: 30 + i * 2)
            if mv >= 500 && mv <= 5500 {
                cells.append(Double(mv) / 1000.0)
            }
        }
        let rawMaxCellMv = BMSChecksum.readUInt16LE(d, at: 92)
        let rawMinCellMv = BMSChecksum.readUInt16LE(d, at: 94)
        let explicitCellsValid = rawMinCellMv >= 500 && rawMinCellMv <= 5500
            && rawMaxCellMv >= 500 && rawMaxCellMv <= 5500
            && rawMinCellMv <= rawMaxCellMv

        let rawDesignDeciAh = BMSChecksum.readUInt16LE(d, at: 102)
        let designAh: Double? = (rawDesignDeciAh == 0xFFFF || rawDesignDeciAh == 0)
            ? nil
            : Double(rawDesignDeciAh) / 10.0

        let socRaw = Int(d[106])
        let soc: Int? = (socRaw <= 100) ? socRaw : nil

        // Validity gate: at least one live electrical reading must be present.
        guard voltageVolts != nil || currentAmps != nil || soc != nil || !cells.isEmpty else {
            return false
        }

        let resolvedDesign = designAh ?? telemetry.designCapacityAh
        let resolvedSoc = soc ?? telemetry.socPercent
        let computedRemainingAh: Double?
        if let des = resolvedDesign, let s = resolvedSoc, des > 0.0 && des <= 2000.0 {
            computedRemainingAh = des * Double(s) / 100.0
        } else {
            computedRemainingAh = nil
        }

        if (1...30).contains(cellCount) {
            telemetry.cellCount = cellCount
        }
        telemetry.cellVoltagesVolts = cells
        if !cells.isEmpty {
            // Clear stale delta so `refreshDerivedMetrics()` recomputes exact min/max/delta from this frame.
            telemetry.deltaCellMillivolts = nil
        } else if explicitCellsValid {
            telemetry.minCellVolts = Double(rawMinCellMv) / 1000.0
            telemetry.maxCellVolts = Double(rawMaxCellMv) / 1000.0
            telemetry.deltaCellMillivolts = Int(rawMaxCellMv - rawMinCellMv)
        } else {
            telemetry.minCellVolts = nil
            telemetry.maxCellVolts = nil
            telemetry.deltaCellMillivolts = nil
        }

        if let v = voltageVolts { telemetry.packVoltageVolts = v }
        if let i = currentAmps { telemetry.currentAmps = i }
        if let s = soc { telemetry.socPercent = s }
        if let des = designAh, des <= 2000.0 { telemetry.designCapacityAh = des }
        if let rem = computedRemainingAh { telemetry.remainingCapacityAh = rem }
        if !temps.isEmpty { telemetry.temperaturesC = temps }
        if let mos = mosTemp { telemetry.mosfetTempC = mos }

        stampProtocolMeta(into: &telemetry, now: now, uptime: uptime)
        telemetry.refreshDerivedMetrics()
        return true
    }

    /// Relay block (byteCount 90): bound/connection flags, brand ID, ASCII name, MAC.
    private func decodeRelay(
        _ d: [UInt8],
        into telemetry: inout BMSTelemetry,
        now: Date,
        uptime: TimeInterval
    ) -> Bool {
        guard d.count >= Self.relayByteCount else { return false }
        // d[18..21] is the relayed board's own voltage — deliberately ignored so it never merges
        // into the metering module's pack voltage.
        let brandName = Self.relayBrandName(for: d[50])
        let relayName = BMSChecksum.asciiPrintable(d, range: 51..<84)
        cachedRelayBrand = brandName
        cachedRelayName = relayName.isEmpty ? nil : relayName
        lastRelayUptime = uptime
        stampProtocolMeta(into: &telemetry, now: now, uptime: uptime)
        return true
    }

    /// Cycles block (byteCount 96): charge cycle count as `u16 LE` (`0` and `0xFFFF` ignored).
    private func decodeCycles(
        _ d: [UInt8],
        into telemetry: inout BMSTelemetry,
        now: Date,
        uptime: TimeInterval
    ) -> Bool {
        guard d.count >= Self.cyclesByteCount else { return false }
        let cycles = Int(BMSChecksum.readUInt16LE(d, at: 0))
        if cycles >= 1 && cycles <= 65_534 {
            telemetry.cycleCount = cycles
        }
        lastCyclesUptime = uptime
        stampProtocolMeta(into: &telemetry, now: now, uptime: uptime)
        return true
    }

    private func stampProtocolMeta(into telemetry: inout BMSTelemetry, now: Date, uptime: TimeInterval) {
        let nonSelfBrand = (cachedRelayBrand != "陆行电量计") ? cachedRelayBrand : nil
        let relayLabel = nonSelfBrand ?? cachedRelayName
        telemetry.detectedKind = .luxing
        if let label = relayLabel, !label.isEmpty {
            telemetry.detectedProtocolLabel = "陆行电量计（中继：\(label)）"
        } else {
            telemetry.detectedProtocolLabel = "陆行电量计"
        }
        if let name = cachedRelayName, !name.isEmpty {
            telemetry.deviceModel = name
        } else if let brand = nonSelfBrand, !brand.isEmpty {
            telemetry.deviceModel = brand
        }
        telemetry.lastUpdatedAt = now
        telemetry.lastUpdatedUptime = uptime
    }

    // MARK: - Adaptive Rotation

    private func completePendingAdvance(uptime: TimeInterval) {
        guard let finished = pendingStep else { return }
        pendingStep = nil
        pendingSentUptime = nil
        if (finished % Self.stepCount) == Self.stepRealtime {
            cycleCounter += 1
            lastRealtimeCompleteUptime = uptime
            stepIndex = nextStepAfterRealtime()
        } else {
            stepIndex = Self.stepRealtime
        }
    }

    private func nextStepAfterRealtime() -> Int {
        if cycleCounter <= 2 && (lastRelayUptime == nil || lastCyclesUptime == nil) {
            if lastRelayUptime == nil && lastCyclesUptime == nil {
                return (cycleCounter % 2 == 1) ? Self.stepRelay : Self.stepCycles
            }
            return (lastRelayUptime == nil) ? Self.stepRelay : Self.stepCycles
        }
        if cycleCounter % 5 == 0 {
            let relayRef = lastRelayUptime
            let cyclesRef = lastCyclesUptime
            if relayRef == nil && cyclesRef == nil {
                return (cycleCounter % 10 == 0) ? Self.stepCycles : Self.stepRelay
            }
            if relayRef == nil { return Self.stepRelay }
            if cyclesRef == nil { return Self.stepCycles }
            return (relayRef! <= cyclesRef!) ? Self.stepRelay : Self.stepCycles
        }
        return Self.stepRealtime
    }

    private func findNextHeader(in buf: [UInt8], from start: Int) -> Int? {
        guard start < buf.count else { return nil }
        for i in start..<buf.count {
            if i + 1 < buf.count
                && buf[i] == Self.defaultSlaveID
                && (buf[i + 1] == 0x03 || buf[i + 1] == 0x83) {
                return i
            }
        }
        return nil
    }
}
