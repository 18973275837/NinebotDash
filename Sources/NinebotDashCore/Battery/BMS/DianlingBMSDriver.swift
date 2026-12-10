// Copyright (c) 2026 Fancy (zyfzsi) <https://github.com/zyfzsi/NinebotDash>
// SPDX-License-Identifier: GPL-3.0-only
// Licensed under the GNU General Public License v3.0 with additional terms under Section 7 (see NOTICE).
//
// 电岭 DL-BMS 只读协议驱动（第三方补丁，非上游代码）
// 服务 FFE0 / 写 FFE1 / 通知 FFE1|FFE2；帧头 A5 5A 00 04 fn sn(2 LE) 总包(2) 包号(2) len(2 LE) 内容 校验和(2)
// 握手：功能码 00 明文发 secp256k1 生成元 G（私钥 d=1 技巧）→ 模块回 64B 裸点 Q_dev，
// 共享密钥即 Q_dev 的 X 坐标 → key = X[0..15], iv = X[16..31]，无需在 APP 内做 ECDH。
// 功能码 01 心跳确认、05 读参数，均整帧 AES-128-CBC（ZeroPadding）。

import Foundation
import CommonCrypto

/// Strictly read-only BLE driver for Dianling (电岭) DL-BMS smart lithium protection boards.
///
/// Protocol notes:
/// - Service `FFE0`, Notify `FFE1` (fallback `FFE2`), Write `FFE1` (fallback `FFE2`).
/// - Frame: `A5 5A 00 04 fn sn(2 LE) total(2)=1 index(2)=1 len(2 LE) payload checksum(2 LE)`; min 15 bytes.
/// - Handshake `fn = 0x00` is plaintext and carries the secp256k1 generator point as host public key
///   (private key fixed at d = 1), so the module's reply already is the shared secret's X coordinate.
/// - `fn = 0x01` (heartbeat ack) and `fn = 0x05` (read parameters) are whole-frame AES-128-CBC with zero padding.
/// - Never emits parameter-write, MOSFET-switch, calibration or reboot frames.
public final class DianlingBMSDriver: BMSDriver {
    public static let bleProfileStatic = BMSBLEProfile(
        preferredServiceUUIDs: ["FFE0"],
        fallbackServiceUUIDs: [],
        preferredNotifyUUIDs: ["FFE1", "FFE2"],
        preferredWriteUUIDs: ["FFE1", "FFE2"],
        nameHintPrefixes: ["DL-BMS", "DLBMS", "DL_BMS", "电岭", "DIANLING"],
        manufacturerIDs: [],
        skipMtuRequest: false,
        allowAnyNotifyCharacteristicFallback: true
    )

    /// secp256k1 generator point `G` as X||Y (64 bytes), used as the host public key with d = 1.
    public static let hostPublicKey: [UInt8] = [
        0x79, 0xBE, 0x66, 0x7E, 0xF9, 0xDC, 0xBB, 0xAC,
        0x55, 0xA0, 0x62, 0x95, 0xCE, 0x87, 0x0B, 0x07,
        0x02, 0x9B, 0xFC, 0xDB, 0x2D, 0xCE, 0x28, 0xD9,
        0x59, 0xF2, 0x81, 0x5B, 0x16, 0xF8, 0x17, 0x98,
        0x48, 0x3A, 0xDA, 0x77, 0x26, 0xA3, 0xC4, 0x65,
        0x5D, 0xA4, 0xFB, 0xFC, 0x0E, 0x11, 0x08, 0xA8,
        0xFD, 0x17, 0xB4, 0x48, 0xA6, 0x85, 0x54, 0x19,
        0x9C, 0x47, 0xD0, 0x8F, 0xFB, 0x10, 0xD4, 0xB8
    ]

    public static let pollIntervalSec: TimeInterval = 1.2
    public static let keyTTL: TimeInterval = 45.0
    public static let maxCells: Int = 32

    public static func looksLikeDianlingDeviceName(_ raw: String) -> Bool {
        let upper = raw.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        if upper.isEmpty { return false }
        return upper.hasPrefix("DL-BMS") || upper.hasPrefix("DLBMS") || upper.hasPrefix("DL_BMS")
            || upper.contains("电岭") || upper.contains("DIANLING")
    }

    private static func readUInt16LE(_ bytes: [UInt8], _ offset: Int) -> Int {
        Int(bytes[offset]) | (Int(bytes[offset + 1]) << 8)
    }

    public let kind: BMSKind = .dianling
    public var bleProfile: BMSBLEProfile { Self.bleProfileStatic }

    private var key: [UInt8]?
    private var keyAt: Date?
    private var sn: UInt16 = 0
    private var ackPending = false
    private var buffer: [UInt8] = []

    private var cachedCellCount: Int = 0
    private var cellCache = [UInt8](repeating: 0, count: DianlingBMSDriver.maxCells * 2)
    private var cellMask: UInt32 = 0

    public init() {}

    public func reset() {
        key = nil
        keyAt = nil
        sn = 0
        ackPending = false
        buffer = []
        cachedCellCount = 0
        cellCache = [UInt8](repeating: 0, count: Self.maxCells * 2)
        cellMask = 0
    }

    public func onConnected(deviceName: String, activeServiceUUID: String?) {
        reset()
    }

    public func matchConfidence(for device: BLEDiscoveredDevice) -> Int {
        Self.looksLikeDianlingDeviceName(device.name) ? 90 : 0
    }

    public func initialHandshakeFrames() -> [Data] {
        if key != nil { return [] }
        return [buildFrame(fn: 0x00, content: Self.hostPublicKey, encrypted: false)]
    }

    public func nextPollFrames(
        uptime: TimeInterval,
        connectedAtUptime: TimeInterval,
        lastValidFrameUptime: TimeInterval?,
        lastPollUptime: TimeInterval?,
        pollIntervalSec: TimeInterval
    ) -> [Data] {
        let interval = pollIntervalSec > 0 ? min(pollIntervalSec, Self.pollIntervalSec) : Self.pollIntervalSec
        if let last = lastPollUptime, uptime - last < interval { return [] }

        let now = Date()
        if let at = keyAt, key != nil, now.timeIntervalSince(at) <= Self.keyTTL {
            // session still valid
        } else {
            // The module tears down a session about every 60 s; re-handshake well before that.
            key = nil
            keyAt = nil
            ackPending = false
            buffer = []
            return [buildFrame(fn: 0x00, content: Self.hostPublicKey, encrypted: false)]
        }

        if ackPending {
            ackPending = false
            return [buildFrame(fn: 0x01, content: [], encrypted: true)]
        }
        return [buildFrame(fn: 0x05, content: [], encrypted: true)]
    }

    public func ingestNotification(
        _ chunk: Data,
        into telemetry: inout BMSTelemetry,
        now: Date,
        uptime: TimeInterval
    ) -> BMSDecodeResult {
        if chunk.isEmpty { return BMSDecodeResult() }
        buffer.append(contentsOf: Array(chunk))
        if buffer.count > 4096 { buffer = Array(buffer.suffix(2048)) }

        var frames = 0
        var dropped = 0
        var loopGuard = 0

        while loopGuard < 512 {
            loopGuard += 1

            guard let activeKey = key else {
                if buffer.count < 15 { break }
                var found = -1
                if buffer.count >= 2 {
                    for i in 0..<(buffer.count - 1) where buffer[i] == 0x5A && buffer[i + 1] == 0xA5 {
                        found = i
                        break
                    }
                }
                if found < 0 {
                    buffer = buffer.count > 1 ? [buffer[buffer.count - 1]] : []
                    break
                }
                if found > 0 {
                    dropped += found
                    buffer = Array(buffer[found...])
                }
                guard let frame = parseFrame(buffer, withKey: false) else {
                    dropped += 1
                    buffer = Array(buffer.dropFirst())
                    continue
                }
                if frame.fn == 0x00 && frame.content.count >= 64 {
                    key = Array(frame.content[0..<32])
                    keyAt = now
                }
                buffer = Array(buffer.dropFirst(frame.length))
                continue
            }

            if buffer.count < 16 { break }

            // The module occasionally re-sends a plaintext 0x00 frame inside a live session.
            if buffer[0] == 0x5A && buffer[1] == 0xA5 {
                if let plain = parseFrame(buffer, withKey: false), plain.fn == 0x00, plain.content.count >= 64 {
                    key = Array(plain.content[0..<32])
                    keyAt = now
                    buffer = Array(buffer.dropFirst(plain.length))
                    continue
                }
            }

            guard let head = probeEncryptedHead(activeKey) else {
                dropped += 1
                buffer = Array(buffer.dropFirst())
                continue
            }
            if buffer.count < head.padded { break }
            guard let frame = parseFrame(Array(buffer[0..<head.padded]), withKey: true) else {
                dropped += 16
                buffer = Array(buffer.dropFirst(16))
                continue
            }
            buffer = Array(buffer.dropFirst(head.padded))

            if frame.fn == 0x00 && frame.content.count >= 64 {
                key = Array(frame.content[0..<32])
                keyAt = now
            } else if frame.fn == 0x05 {
                if mapParams(frame.content, into: &telemetry, now: now, uptime: uptime) {
                    frames += 1
                    ackPending = true
                }
            }
        }

        return BMSDecodeResult(
            validFrames: frames,
            droppedBytes: dropped,
            telemetryUpdated: frames > 0,
            detectedKind: frames > 0 ? .dianling : nil,
            protocolLabel: frames > 0 ? "电岭 DL-BMS（AES-128-CBC）" : nil
        )
    }

    // MARK: - Frame build / parse

    private struct ParsedFrame {
        let fn: Int
        let content: [UInt8]
        let length: Int
    }

    private func buildFrame(fn: UInt8, content: [UInt8], encrypted: Bool) -> Data {
        sn = (sn < 65534) ? sn + 1 : 1
        let total = 13 + content.count + 2
        var frame = [UInt8](repeating: 0, count: total)
        frame[0] = 0xA5
        frame[1] = 0x5A
        frame[2] = 0x00
        frame[3] = 0x04
        frame[4] = fn
        frame[5] = UInt8(sn & 0xFF)
        frame[6] = UInt8((sn >> 8) & 0xFF)
        frame[7] = 0x01
        frame[8] = 0x00
        frame[9] = 0x01
        frame[10] = 0x00
        frame[11] = UInt8(content.count & 0xFF)
        frame[12] = UInt8((content.count >> 8) & 0xFF)
        for (index, byte) in content.enumerated() { frame[13 + index] = byte }

        var sum = 0
        for i in 0..<(total - 2) { sum = (sum + Int(frame[i])) & 0xFFFF }
        frame[total - 2] = UInt8(sum & 0xFF)
        frame[total - 1] = UInt8((sum >> 8) & 0xFF)

        if encrypted, let k = key, let cipher = aesCBC(encrypt: true, data: frame, key32: k) {
            return Data(cipher)
        }
        return Data(frame)
    }

    private func parseFrame(_ raw: [UInt8], withKey: Bool) -> ParsedFrame? {
        let bytes: [UInt8]
        if withKey {
            guard let k = key, let plain = aesCBC(encrypt: false, data: raw, key32: k) else { return nil }
            bytes = plain
        } else {
            bytes = raw
        }
        guard bytes.count >= 15 else { return nil }
        let headerOk = (bytes[0] == 0xA5 && bytes[1] == 0x5A) || (bytes[0] == 0x5A && bytes[1] == 0xA5)
        guard headerOk else { return nil }
        let contentLength = Int(bytes[11]) | (Int(bytes[12]) << 8)
        let total = contentLength + 15
        guard contentLength <= 512, total <= bytes.count else { return nil }
        var sum = 0
        for i in 0..<(total - 2) { sum = (sum + Int(bytes[i])) & 0xFFFF }
        guard (sum & 0xFF) == Int(bytes[total - 2]) else { return nil }
        guard ((sum >> 8) & 0xFF) == Int(bytes[total - 1]) else { return nil }
        return ParsedFrame(
            fn: Int(bytes[4]),
            content: Array(bytes[13..<(13 + contentLength)]),
            length: total
        )
    }

    /// Decrypts only the first block to learn the payload length.
    /// Returns `(plaintext frame length, ciphertext bytes to consume)`.
    private func probeEncryptedHead(_ k: [UInt8]) -> (length: Int, padded: Int)? {
        guard buffer.count >= 16 else { return nil }
        guard let head = aesCBC(encrypt: false, data: Array(buffer[0..<16]), key32: k), head.count >= 15 else { return nil }
        let headerOk = (head[0] == 0xA5 && head[1] == 0x5A) || (head[0] == 0x5A && head[1] == 0xA5)
        guard headerOk else { return nil }
        let contentLength = Int(head[11]) | (Int(head[12]) << 8)
        guard contentLength <= 512 else { return nil }
        let length = contentLength + 15
        let padded = ((length + 15) / 16) * 16
        return (length, padded)
    }

    // MARK: - AES-128-CBC / zero padding

    private func aesCBC(encrypt: Bool, data: [UInt8], key32: [UInt8]) -> [UInt8]? {
        guard key32.count >= 32 else { return nil }
        let keyBytes = Array(key32[0..<16])
        let ivBytes = Array(key32[16..<32])

        let input: [UInt8]
        if encrypt {
            let padded = data.isEmpty ? 16 : ((data.count + 15) / 16) * 16
            var block = [UInt8](repeating: 0, count: padded)
            for (index, byte) in data.enumerated() { block[index] = byte }
            input = block
        } else {
            let usable = (data.count / 16) * 16
            if usable == 0 { return [] }
            input = Array(data[0..<usable])
        }

        var output = [UInt8](repeating: 0, count: input.count + kCCBlockSizeAES128)
        let outCapacity = output.count
        let inputCount = input.count
        var moved = 0
        let status = output.withUnsafeMutableBytes { outPtr -> CCCryptorStatus in
            input.withUnsafeBytes { inPtr -> CCCryptorStatus in
                keyBytes.withUnsafeBytes { keyPtr -> CCCryptorStatus in
                    ivBytes.withUnsafeBytes { ivPtr -> CCCryptorStatus in
                        CCCrypt(
                            CCOperation(encrypt ? kCCEncrypt : kCCDecrypt),
                            CCAlgorithm(kCCAlgorithmAES),
                            CCOptions(0),
                            keyPtr.baseAddress, keyBytes.count,
                            ivPtr.baseAddress,
                            inPtr.baseAddress, inputCount,
                            outPtr.baseAddress, outCapacity,
                            &moved
                        )
                    }
                }
            }
        }
        guard status == kCCSuccess else { return nil }
        return Array(output[0..<moved])
    }

    // MARK: - Function code 0x05 parameter parsing

    @discardableResult
    private func mapParams(_ bytes: [UInt8], into telemetry: inout BMSTelemetry, now: Date, uptime: TimeInterval) -> Bool {
        var params: [Int: [UInt8]] = [:]
        var index = 0
        while index + 1 < bytes.count {
            let value = Int(bytes[index]) | (Int(bytes[index + 1]) << 8)
            let id = (value >> 6) & 0x3FF
            let length = value & 0x3F
            index += 2
            if length == 0 { continue }
            if index + length > bytes.count { break }
            params[id] = Array(bytes[index..<(index + length)])
            index += length
        }
        if params.isEmpty { return false }

        func raw(_ id: Int) -> UInt64? {
            guard let payload = params[id] else { return nil }
            var value: UInt64 = 0
            for byte in payload.reversed() { value = value &* 256 &+ UInt64(byte) }
            return value
        }

        func ascii(_ id: Int) -> String? {
            guard let payload = params[id] else { return nil }
            var text = ""
            for byte in payload {
                if byte < 0x20 || byte > 0x7E { break }
                text.append(Character(UnicodeScalar(byte)))
            }
            let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
            return trimmed.isEmpty ? nil : trimmed
        }

        let cellCount = params[0x09].map { Int($0[0]) } ?? telemetry.cellCount ?? cachedCellCount
        if cellCount >= 1 && cellCount <= Self.maxCells && cellCount != cachedCellCount {
            cachedCellCount = cellCount
            cellMask = 0
            cellCache = [UInt8](repeating: 0, count: Self.maxCells * 2)
        }

        if let cellBlock = params[0x0D], cellBlock.count >= 2 {
            let count = cellBlock.count / 2
            var start = 0
            if count < cellCount {
                let page = raw(0x0E).map { Int($0) } ?? 0
                let offset = page > 0 ? (page - 1) * 11 : 0
                start = (offset + count <= cellCount) ? offset : max(0, cellCount - count)
            }
            for k in 0..<count {
                let slot = start + k
                if slot >= cellCount || slot >= Self.maxCells { break }
                let millivolts = Self.readUInt16LE(cellBlock, 2 * k)
                if millivolts >= 100 && millivolts <= 6500 {
                    cellCache[slot * 2] = UInt8(millivolts & 0xFF)
                    cellCache[slot * 2 + 1] = UInt8((millivolts >> 8) & 0xFF)
                    cellMask |= (UInt32(1) << UInt32(slot))
                }
            }
        }

        var packVoltage = telemetry.packVoltageVolts
        if let rawPack = raw(0x12) { packVoltage = Double(rawPack) / 10.0 }

        let avgMillivolts = raw(0x13).map { Double($0) }
        let soc = params[0x23].map { Int($0[0]) } ?? telemetry.socPercent
        let designAh = raw(0x0A).map { Double($0) } ?? telemetry.designCapacityAh
        let remainAh = raw(0x24).map { Double($0) / 100.0 } ?? telemetry.remainingCapacityAh
        let cycles = raw(0x0B).map { Int($0) } ?? telemetry.cycleCount

        var temperatures = telemetry.temperaturesC
        if let temp = params[0x17], let first = temp.first {
            temperatures = [Double(Int8(bitPattern: first))]
        }

        let discharge = raw(0x15).map { Double($0) / 10.0 } ?? 0.0
        let charge = raw(0x16).map { Double($0) / 10.0 } ?? 0.0
        let current = charge > discharge ? charge : -discharge

        var cells: [Double] = []
        var minCell: Double?
        var maxCell: Double?
        if cellCount >= 1 && cellCount <= Self.maxCells {
            var lowest = 99.0
            var highest = 0.0
            var count = 0
            for k in 0..<cellCount {
                let known = (cellMask & (UInt32(1) << UInt32(k))) != 0
                let millivolts = known ? Double(Self.readUInt16LE(cellCache, k * 2)) : (avgMillivolts ?? 0.0)
                let volts = millivolts / 1000.0
                cells.append(volts)
                if volts >= 0.1 && volts <= 6.5 {
                    if volts < lowest { lowest = volts }
                    if volts > highest { highest = volts }
                    count += 1
                }
            }
            if count > 0 {
                minCell = lowest
                maxCell = highest
            }
        }

        guard let packVolts = packVoltage, packVolts > 0 else { return false }
        let powerWatts = -(packVolts * current)

        telemetry.socPercent = soc
        telemetry.packVoltageVolts = packVolts
        telemetry.currentAmps = current
        telemetry.dischargePowerWatts = abs(powerWatts) < 0.05 ? 0.0 : powerWatts
        telemetry.remainingCapacityAh = remainAh
        telemetry.designCapacityAh = designAh
        telemetry.cycleCount = cycles
        telemetry.cellCount = (cellCount >= 1 && cellCount <= Self.maxCells) ? cellCount : telemetry.cellCount
        telemetry.cellVoltagesVolts = cells
        telemetry.minCellVolts = minCell
        telemetry.maxCellVolts = maxCell
        if let low = minCell, let high = maxCell {
            telemetry.deltaCellMillivolts = Int(((high - low) * 1000.0).rounded())
        }
        telemetry.temperaturesC = temperatures
        telemetry.chargeMosfetOn = true
        telemetry.dischargeMosfetOn = true
        telemetry.deviceModel = ascii(0x00)
        telemetry.firmwareVersion = ascii(0x03) ?? ascii(0x02)
        telemetry.detectedKind = .dianling
        telemetry.detectedProtocolLabel = "电岭 DL-BMS"
        telemetry.lastUpdatedAt = now
        telemetry.lastUpdatedUptime = uptime
        telemetry.refreshDerivedMetrics()
        return true
    }
}