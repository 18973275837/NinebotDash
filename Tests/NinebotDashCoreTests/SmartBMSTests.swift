#if canImport(XCTest)
import XCTest
@testable import NinebotDashCore

final class SmartBMSTests: XCTestCase {

    // MARK: - Helpers to construct authentic protocol frames

    private static func makeJKDeviceInfoFrame(model: String, swVersion: String) -> Data {
        var f = [UInt8](repeating: 0, count: 300)
        f[0] = 0x55; f[1] = 0xAA; f[2] = 0xEB; f[3] = 0x90; f[4] = 0x03
        for (i, b) in model.utf8.enumerated() where i < 16 { f[6 + i] = b }
        for (i, b) in swVersion.utf8.enumerated() where i < 8 { f[30 + i] = b }
        f[299] = BMSChecksum.sum8(f[0..<299])
        return Data(f)
    }

    private static func putUInt16LE(_ buf: inout [UInt8], at i: Int, _ v: UInt16) {
        buf[i] = UInt8(v & 0xFF)
        buf[i + 1] = UInt8((v >> 8) & 0xFF)
    }

    private static func putInt16LE(_ buf: inout [UInt8], at i: Int, _ v: Int16) {
        putUInt16LE(&buf, at: i, UInt16(bitPattern: v))
    }

    private static func putUInt32LE(_ buf: inout [UInt8], at i: Int, _ v: UInt32) {
        buf[i] = UInt8(v & 0xFF)
        buf[i + 1] = UInt8((v >> 8) & 0xFF)
        buf[i + 2] = UInt8((v >> 16) & 0xFF)
        buf[i + 3] = UInt8((v >> 24) & 0xFF)
    }

    private static func putInt32LE(_ buf: inout [UInt8], at i: Int, _ v: Int32) {
        putUInt32LE(&buf, at: i, UInt32(bitPattern: v))
    }

    private static func putUInt16BE(_ buf: inout [UInt8], at i: Int, _ v: UInt16) {
        buf[i] = UInt8((v >> 8) & 0xFF)
        buf[i + 1] = UInt8(v & 0xFF)
    }

    private static func putInt16BE(_ buf: inout [UInt8], at i: Int, _ v: Int16) {
        putUInt16BE(&buf, at: i, UInt16(bitPattern: v))
    }

    private static func putUInt32BE(_ buf: inout [UInt8], at i: Int, _ v: UInt32) {
        buf[i] = UInt8((v >> 24) & 0xFF)
        buf[i + 1] = UInt8((v >> 16) & 0xFF)
        buf[i + 2] = UInt8((v >> 8) & 0xFF)
        buf[i + 3] = UInt8(v & 0xFF)
    }

    private static func putInt32BE(_ buf: inout [UInt8], at i: Int, _ v: Int32) {
        putUInt32BE(&buf, at: i, UInt32(bitPattern: v))
    }

    private static func makeJKCellFrame(
        is32S: Bool,
        cellsMv: [UInt16],
        voltageMv: UInt32,
        currentMa: Int32,
        soc: UInt8,
        remainingMah: UInt32,
        designMah: UInt32,
        cycles: UInt32,
        mosTempDeciC: Int16,
        cellTempDeciC: Int16,
        problemCode: UInt32 = 0
    ) -> Data {
        var f = [UInt8](repeating: 0, count: 300)
        f[0] = 0x55; f[1] = 0xAA; f[2] = 0xEB; f[3] = 0x90; f[4] = 0x02
        let off = is32S ? 0 : -32
        let halfOff = off / 2

        var cellMask: UInt32 = 0
        for (idx, mv) in cellsMv.enumerated() where idx < 32 {
            putUInt16LE(&f, at: 6 + idx * 2, mv)
            cellMask |= (1 << UInt32(idx))
        }
        putUInt32LE(&f, at: 70 + halfOff, cellMask)
        let delta: UInt16 = (cellsMv.max() ?? 0) &- (cellsMv.min() ?? 0)
        putUInt16LE(&f, at: 76 + halfOff, delta)

        putUInt32LE(&f, at: 150 + off, voltageMv)
        putInt32LE(&f, at: 158 + off, currentMa)
        putUInt32LE(&f, at: 166 + off, is32S ? problemCode : (problemCode << 16))
        f[172 + off] = 1
        f[173 + off] = soc
        putUInt32LE(&f, at: 174 + off, remainingMah)
        putUInt32LE(&f, at: 178 + off, designMah)
        putUInt32LE(&f, at: 182 + off, cycles)
        f[198 + off] = 1
        f[199 + off] = 1

        if is32S {
            f[214] = 0b0011 // bit 0 = MOS (144), bit 1 = T1 (162)
            putInt16LE(&f, at: 144, mosTempDeciC)
            putInt16LE(&f, at: 162, cellTempDeciC)
        } else {
            f[214 - 32] = 0b0101 // bit 0 = T1 (130), bit 2 = MOS (134)
            putInt16LE(&f, at: 130, cellTempDeciC)
            putInt16LE(&f, at: 134, mosTempDeciC)
        }

        f[299] = BMSChecksum.sum8(f[0..<299])
        return Data(f)
    }

    private static func makeJBDBasicFrame(
        voltageCentiV: UInt16,
        currentRaw: Int16,
        remainingRaw: UInt16,
        designRaw: UInt16,
        cycles: UInt16,
        soc: UInt8,
        cellCount: UInt8,
        tempsC: [Double],
        deciScale: Bool = false,
        problemCode: UInt16 = 0
    ) -> Data {
        var payload = [UInt8](repeating: 0, count: 23 + tempsC.count * 2 + (deciScale ? 1 : 0))
        putUInt16BE(&payload, at: 0, voltageCentiV)
        putInt16BE(&payload, at: 2, currentRaw)
        putUInt16BE(&payload, at: 4, remainingRaw)
        putUInt16BE(&payload, at: 6, designRaw)
        putUInt16BE(&payload, at: 8, cycles)
        putUInt16BE(&payload, at: 16, problemCode)
        payload[18] = 0x24 // SW v2.4
        payload[19] = soc
        payload[20] = 0x03 // chg + dis MOSFET on
        payload[21] = cellCount
        payload[22] = UInt8(tempsC.count)
        for (i, t) in tempsC.enumerated() {
            let raw = UInt16((t * 10.0 + 2731.0).rounded())
            putUInt16BE(&payload, at: 23 + i * 2, raw)
        }
        if deciScale {
            payload[23 + tempsC.count * 2] = 0x80
        }
        var frame: [UInt8] = [0xDD, 0x03, 0x00, UInt8(payload.count)] + payload
        let crc = BMSChecksum.jbdChecksum(frame[2...])
        frame.append(UInt8((crc >> 8) & 0xFF))
        frame.append(UInt8(crc & 0xFF))
        frame.append(0x77)
        return Data(frame)
    }

    private static func makeJBDCellsFrame(cellsMv: [UInt16]) -> Data {
        var payload = [UInt8](repeating: 0, count: cellsMv.count * 2)
        for (i, mv) in cellsMv.enumerated() {
            putUInt16BE(&payload, at: i * 2, mv)
        }
        var frame: [UInt8] = [0xDD, 0x04, 0x00, UInt8(payload.count)] + payload
        let crc = BMSChecksum.jbdChecksum(frame[2...])
        frame.append(UInt8((crc >> 8) & 0xFF))
        frame.append(UInt8(crc & 0xFF))
        frame.append(0x77)
        return Data(frame)
    }

    // MARK: - Protocol Driver Unit Tests

    func testJikongJK02_24S_And_32S_FragmentedDecoding() {
        let driver24 = JikongBMSDriver()
        var tel24 = BMSTelemetry()

        // Prepend AT\r\n + ready ACK noise, then split 300B device-info and cell frames into 20B BLE chunks
        let dev24 = Self.makeJKDeviceInfoFrame(model: "JK-B2A20S20P", swVersion: "10.08")
        let cell24 = Self.makeJKCellFrame(
            is32S: false,
            cellsMv: [3810, 3815, 3812, 3820, 3814, 3816, 3813, 3818, 3811, 3815, 3817, 3814, 3816, 3815, 3819, 3812, 3815, 3814, 3816, 3815],
            voltageMv: 76297,
            currentMa: -24500, // discharging 24.5A
            soc: 74,
            remainingMah: 37000,
            designMah: 50000,
            cycles: 48,
            mosTempDeciC: 345,
            cellTempDeciC: 268
        )

        var stream = Data([0x41, 0x54, 0x0D, 0x0A]) // AT\r\n
        stream.append(dev24)
        stream.append(Data([0xAA, 0x55, 0x90, 0xEB, 0xC8, 0x01, 0x01] + [UInt8](repeating: 0, count: 12) + [0x44]))
        stream.append(cell24)

        var totalValid = 0
        var offset = 0
        while offset < stream.count {
            let end = min(offset + 20, stream.count)
            let res = driver24.ingestNotification(stream.subdata(in: offset..<end), into: &tel24, now: Date(), uptime: 10.0)
            totalValid += res.validFrames
            offset = end
        }

        XCTAssertEqual(totalValid, 2)
        XCTAssertEqual(tel24.socPercent, 74)
        XCTAssertEqual(tel24.packVoltageVolts ?? 0, 76.297, accuracy: 0.002)
        XCTAssertEqual(tel24.currentAmps ?? 0, -24.5, accuracy: 0.01)
        XCTAssertEqual(tel24.dischargePowerWatts ?? 0, 76.297 * 24.5, accuracy: 1.0)
        XCTAssertEqual(tel24.remainingCapacityAh ?? 0, 37.0, accuracy: 0.01)
        XCTAssertEqual(tel24.designCapacityAh ?? 0, 50.0, accuracy: 0.01)
        XCTAssertEqual(tel24.cycleCount, 48)
        XCTAssertEqual(tel24.cellCount, 20)
        XCTAssertEqual(tel24.deltaCellMillivolts, 10)
        XCTAssertEqual(tel24.mosfetTempC ?? 0, 34.5, accuracy: 0.1)
        XCTAssertEqual(tel24.temperaturesC.first ?? 0, 26.8, accuracy: 0.1)
        XCTAssertTrue(tel24.detectedProtocolLabel?.contains("24S") == true)

        // JK02_32S (SW 15.10 -> offset 0) with discharge overcurrent flag
        let driver32 = JikongBMSDriver()
        var tel32 = BMSTelemetry()
        _ = driver32.ingestNotification(Self.makeJKDeviceInfoFrame(model: "JK-PB2A16S20P", swVersion: "15.10"), into: &tel32, now: Date(), uptime: 20.0)
        let cell32 = Self.makeJKCellFrame(
            is32S: true,
            cellsMv: [3320, 3325, 3318, 3322],
            voltageMv: 53120,
            currentMa: 5200, // charging +5.2A
            soc: 88,
            remainingMah: 88000,
            designMah: 100000,
            cycles: 12,
            mosTempDeciC: 310,
            cellTempDeciC: 245,
            problemCode: 1 << 13 // discharge OC
        )
        let res32 = driver32.ingestNotification(cell32, into: &tel32, now: Date(), uptime: 21.0)
        XCTAssertEqual(res32.validFrames, 1)
        XCTAssertEqual(tel32.socPercent, 88)
        XCTAssertEqual(tel32.packVoltageVolts ?? 0, 53.12, accuracy: 0.01)
        XCTAssertEqual(tel32.currentAmps ?? 0, 5.2, accuracy: 0.01)
        XCTAssertEqual(tel32.dischargePowerWatts ?? 0, -(53.12 * 5.2), accuracy: 1.0)
        XCTAssertTrue(tel32.detectedProtocolLabel?.contains("32S") == true)
        XCTAssertEqual(tel32.faultSummary, "放电过流")

        // Corrupt checksum must be rejected
        var bad = [UInt8](cell32)
        bad[299] ^= 0xFF
        let badRes = driver32.ingestNotification(Data(bad), into: &tel32, now: Date(), uptime: 22.0)
        XCTAssertEqual(badRes.validFrames, 0)
    }

    func testJBDBasicHighCurrentAndCellsDecoding() {
        let driver = JBDBMSDriver()
        var tel = BMSTelemetry()

        // 1. Standard 0.01A frame split across 20B chunks
        let basic = Self.makeJBDBasicFrame(
            voltageCentiV: 7560, // 75.60V
            currentRaw: -1850,   // -18.50A discharging
            remainingRaw: 2560,  // 25.60Ah
            designRaw: 3200,     // 32.00Ah
            cycles: 42,
            soc: 80,
            cellCount: 20,
            tempsC: [24.5, 25.1]
        )
        let r1 = driver.ingestNotification(basic.subdata(in: 0..<20), into: &tel, now: Date(), uptime: 5.0)
        XCTAssertEqual(r1.validFrames, 0)
        let r2 = driver.ingestNotification(basic.subdata(in: 20..<basic.count), into: &tel, now: Date(), uptime: 5.1)
        XCTAssertEqual(r2.validFrames, 1)
        XCTAssertEqual(tel.socPercent, 80)
        XCTAssertEqual(tel.packVoltageVolts ?? 0, 75.60, accuracy: 0.01)
        XCTAssertEqual(tel.currentAmps ?? 0, -18.50, accuracy: 0.01)
        XCTAssertEqual(tel.dischargePowerWatts ?? 0, 75.60 * 18.50, accuracy: 1.0)
        XCTAssertEqual(tel.remainingCapacityAh ?? 0, 25.60, accuracy: 0.01)
        XCTAssertEqual(tel.cycleCount, 42)
        XCTAssertEqual(tel.temperaturesC.count, 2)
        XCTAssertEqual(tel.temperaturesC[0], 24.5, accuracy: 0.2)

        // 2. Cell voltages frame
        let cells = Self.makeJBDCellsFrame(cellsMv: [3780, 3785, 3772, 3790])
        let rc = driver.ingestNotification(cells, into: &tel, now: Date(), uptime: 5.2)
        XCTAssertEqual(rc.validFrames, 1)
        XCTAssertEqual(tel.deltaCellMillivolts, 18)

        // 3. High-current /10 scaling flag
        let deci = Self.makeJBDBasicFrame(
            voltageCentiV: 7200,
            currentRaw: -650, // -65.0A under /10 scaling
            remainingRaw: 450, // 45.0Ah
            designRaw: 600,    // 60.0Ah
            cycles: 10,
            soc: 75,
            cellCount: 20,
            tempsC: [28.0],
            deciScale: true
        )
        let rd = driver.ingestNotification(deci, into: &tel, now: Date(), uptime: 6.0)
        XCTAssertEqual(rd.validFrames, 1)
        XCTAssertEqual(tel.currentAmps ?? 0, -65.0, accuracy: 0.1)
        XCTAssertEqual(tel.remainingCapacityAh ?? 0, 45.0, accuracy: 0.1)
    }

    func testANTModernAndLegacyDecoding() {
        // 1. Modern ANT 7E A1
        let modernDriver = ANTBMSDriver()
        var modernTel = BMSTelemetry()
        let cells = 4
        let temps = 2
        let dyn = (cells + temps) * 2 // 12
        let payloadLen = 84 + dyn - 6 // ensure dyn+84 fits before CRC
        let totalLen = payloadLen + 10
        var f = [UInt8](repeating: 0, count: totalLen)
        f[0] = 0x7E; f[1] = 0xA1; f[2] = 0x11; f[5] = UInt8(payloadLen)
        f[8] = UInt8(temps)
        f[9] = UInt8(cells)
        for i in 0..<cells { Self.putUInt16LE(&f, at: 34 + i * 2, UInt16(3800 + i * 5)) }
        let tBase = 34 + cells * 2
        Self.putInt16LE(&f, at: tBase, 26)
        Self.putInt16LE(&f, at: tBase + 2, 27)
        Self.putInt16LE(&f, at: tBase + 4, 33) // MOSFET
        Self.putInt16LE(&f, at: tBase + 6, 31) // Balancer
        Self.putUInt16LE(&f, at: dyn + 38, 7640) // 76.40V
        Self.putInt16LE(&f, at: dyn + 40, 152)   // +15.2A raw (ANT discharge-positive -> -15.2A normalized)
        Self.putUInt16LE(&f, at: dyn + 42, 68)   // 68% SOC
        f[dyn + 46] = 0x01 // dis MOS on
        f[dyn + 47] = 0x01 // chg MOS on
        Self.putUInt32LE(&f, at: dyn + 50, 60_000_000) // 60 Ah
        Self.putUInt32LE(&f, at: dyn + 54, 40_800_000) // 40.8 Ah
        Self.putUInt16LE(&f, at: dyn + 82, 15)         // 15 mV delta
        let crc = BMSChecksum.crc16Modbus(f[1..<(totalLen - 4)])
        Self.putUInt16LE(&f, at: totalLen - 4, crc)
        f[totalLen - 2] = 0xAA; f[totalLen - 1] = 0x55

        let rm = modernDriver.ingestNotification(Data(f), into: &modernTel, now: Date(), uptime: 10.0)
        XCTAssertEqual(rm.validFrames, 1)
        XCTAssertEqual(modernTel.socPercent, 68)
        XCTAssertEqual(modernTel.packVoltageVolts ?? 0, 76.40, accuracy: 0.01)
        XCTAssertEqual(modernTel.currentAmps ?? 0, -15.2, accuracy: 0.05)
        XCTAssertEqual(modernTel.dischargePowerWatts ?? 0, 76.40 * 15.2, accuracy: 1.0)
        XCTAssertEqual(modernTel.mosfetTempC ?? 0, 33.0, accuracy: 0.1)
        XCTAssertEqual(modernTel.deltaCellMillivolts, 15)

        // Modern ANT regen / charging frame: raw negative current (-45 -> +4.5A charging, negative discharge power)
        Self.putInt16LE(&f, at: dyn + 40, -45)
        let regenCrc = BMSChecksum.crc16Modbus(f[1..<(totalLen - 4)])
        Self.putUInt16LE(&f, at: totalLen - 4, regenCrc)
        let rmRegen = modernDriver.ingestNotification(Data(f), into: &modernTel, now: Date(), uptime: 11.0)
        XCTAssertEqual(rmRegen.validFrames, 1)
        XCTAssertEqual(modernTel.currentAmps ?? 0, 4.5, accuracy: 0.05)
        XCTAssertEqual(modernTel.dischargePowerWatts ?? 0, -(76.40 * 4.5), accuracy: 1.0)

        // 2. Legacy ANT 140B AA 55 AA FF
        let legacyDriver = ANTBMSDriver()
        var legacyTel = BMSTelemetry()
        var lf = [UInt8](repeating: 0, count: 140)
        lf[0] = 0xAA; lf[1] = 0x55; lf[2] = 0xAA; lf[3] = 0xFF
        Self.putUInt16BE(&lf, at: 4, 542) // 54.2V
        for i in 0..<4 { Self.putUInt16BE(&lf, at: 6 + i * 2, UInt16(3380 + i * 10)) }
        Self.putInt32BE(&lf, at: 70, 80) // +80 raw -> / -10.0 = -8.0A discharging
        lf[74] = 41 // 41% SOC
        Self.putUInt32BE(&lf, at: 75, 50_000_000)
        Self.putUInt32BE(&lf, at: 79, 20_500_000)
        Self.putInt16BE(&lf, at: 91, 25)
        lf[103] = 0x01; lf[104] = 0x01
        lf[123] = 4
        let lcrc = BMSChecksum.sum16(lf[4..<138])
        Self.putUInt16BE(&lf, at: 138, lcrc)

        let rl = legacyDriver.ingestNotification(Data(lf), into: &legacyTel, now: Date(), uptime: 12.0)
        XCTAssertEqual(rl.validFrames, 1)
        XCTAssertEqual(legacyTel.socPercent, 41)
        XCTAssertEqual(legacyTel.packVoltageVolts ?? 0, 54.2, accuracy: 0.05)
        XCTAssertEqual(legacyTel.currentAmps ?? 0, -8.0, accuracy: 0.05)
        XCTAssertEqual(legacyTel.dischargePowerWatts ?? 0, 54.2 * 8.0, accuracy: 1.0)
        XCTAssertEqual(legacyTel.deltaCellMillivolts, 30)
    }

    func testDalyD2_81_AndClassicA5Decoding() {
        // 1. Daly Modbus 0xD2
        let d2Driver = DalyBMSDriver()
        var d2Tel = BMSTelemetry()
        var f = [UInt8](repeating: 0, count: 129)
        f[0] = 0xD2; f[1] = 0x03; f[2] = 124
        Self.putUInt16BE(&f, at: 3, 4127)
        Self.putUInt16BE(&f, at: 5, 4137)
        Self.putUInt16BE(&f, at: 3 + 64, 62) // 22°C
        Self.putUInt16BE(&f, at: 3 + 80, 745) // 74.5V
        Self.putUInt16BE(&f, at: 3 + 82, 29850) // -15.0A discharging
        Self.putUInt16BE(&f, at: 3 + 84, 865) // 86.5% -> 87%
        Self.putUInt16BE(&f, at: 3 + 96, 432) // 43.2Ah
        Self.putUInt16BE(&f, at: 3 + 98, 2)
        Self.putUInt16BE(&f, at: 3 + 100, 1)
        Self.putUInt16BE(&f, at: 3 + 102, 57)
        Self.putUInt16BE(&f, at: 3 + 106, 1)
        Self.putUInt16BE(&f, at: 3 + 108, 1)
        Self.putUInt16BE(&f, at: 3 + 112, 10)
        let crc = BMSChecksum.crc16Modbus(f[0..<127])
        Self.putUInt16LE(&f, at: 127, crc)

        let rd2 = d2Driver.ingestNotification(Data(f), into: &d2Tel, now: Date(), uptime: 10.0)
        XCTAssertEqual(rd2.validFrames, 1)
        XCTAssertEqual(d2Tel.socPercent, 87)
        XCTAssertEqual(d2Tel.packVoltageVolts ?? 0, 74.5, accuracy: 0.05)
        XCTAssertEqual(d2Tel.currentAmps ?? 0, -15.0, accuracy: 0.05)
        XCTAssertEqual(d2Tel.cycleCount, 57)

        // 2. Daly Modbus 0x81 (reply 0x51)
        let d81Driver = DalyBMSDriver()
        var d81Tel = BMSTelemetry()
        var f81 = [UInt8](repeating: 0, count: 133)
        f81[0] = 0x51; f81[1] = 0x03; f81[2] = 128
        Self.putUInt16BE(&f81, at: 3 + 112, 650)   // 65.0V
        Self.putUInt16BE(&f81, at: 3 + 114, 29920) // -8.0A
        Self.putUInt16BE(&f81, at: 3 + 116, 512)   // 51.2% -> 51%
        Self.putUInt16BE(&f81, at: 3 + 120, 16)
        let crc81 = BMSChecksum.crc16Modbus(f81[0..<131])
        Self.putUInt16LE(&f81, at: 131, crc81)
        let r81 = d81Driver.ingestNotification(Data(f81), into: &d81Tel, now: Date(), uptime: 11.0)
        XCTAssertEqual(r81.validFrames, 1)
        XCTAssertEqual(d81Tel.socPercent, 51)
        XCTAssertEqual(d81Tel.packVoltageVolts ?? 0, 65.0, accuracy: 0.05)
        XCTAssertEqual(d81Tel.currentAmps ?? 0, -8.0, accuracy: 0.05)

        // 3. Daly Classic 0xA5
        let a5Driver = DalyBMSDriver()
        var a5Tel = BMSTelemetry()
        var fa5 = [UInt8](repeating: 0, count: 13)
        fa5[0] = 0xA5; fa5[1] = 0x01; fa5[2] = 0x90; fa5[3] = 0x08
        Self.putUInt16BE(&fa5, at: 4, 524)   // 52.4V
        Self.putUInt16BE(&fa5, at: 8, 29900) // -10.0A
        Self.putUInt16BE(&fa5, at: 10, 640)  // 64.0%
        fa5[12] = BMSChecksum.sum8(fa5[0..<12])
        let ra5 = a5Driver.ingestNotification(Data(fa5), into: &a5Tel, now: Date(), uptime: 12.0)
        XCTAssertEqual(ra5.validFrames, 1)
        XCTAssertEqual(a5Tel.socPercent, 64)
        XCTAssertEqual(a5Tel.packVoltageVolts ?? 0, 52.4, accuracy: 0.05)
        XCTAssertEqual(a5Tel.currentAmps ?? 0, -10.0, accuracy: 0.05)
    }

    func testTianPowerDecoding() {
        let driver = TianPowerBMSDriver()
        var tel = BMSTelemetry()
        var f83 = [UInt8](repeating: 0, count: 20)
        f83[0] = 0x55; f83[2] = 0x83; f83[19] = 0xAA
        Self.putUInt16BE(&f83, at: 3, 92)    // 92%
        Self.putUInt16BE(&f83, at: 5, 5340)  // 53.40V
        Self.putInt16BE(&f83, at: 9, 240)    // 24.0C
        Self.putInt16BE(&f83, at: 11, 315)   // 31.5C MOS
        Self.putInt16BE(&f83, at: 13, -1200) // -12.0A
        let r83 = driver.ingestNotification(Data(f83), into: &tel, now: Date(), uptime: 1.0)
        XCTAssertEqual(r83.validFrames, 1)
        XCTAssertEqual(tel.socPercent, 92)
        XCTAssertEqual(tel.packVoltageVolts ?? 0, 53.40, accuracy: 0.01)
        XCTAssertEqual(tel.currentAmps ?? 0, -12.0, accuracy: 0.01)
        XCTAssertEqual(tel.mosfetTempC ?? 0, 31.5, accuracy: 0.1)
    }

    func testAutoDetectRenamedBMSAndClientWriteModeFallbackReadOnlyAudit() {
        // 1. Advertisement inference via manufacturer ID (JK 0x0B65) even with custom name
        let renamedJK = BLEDiscoveredDevice(
            id: "UUID-1",
            name: "我的72V电池",
            rssi: -58,
            advertisesNUS: false,
            advertisedServiceUUIDs: ["FFE0"],
            manufacturerIDs: [0x0B65]
        )
        XCTAssertEqual(BMSDriverRegistry.inferKind(for: renamedJK)?.kind, .jikong)

        // 2. Client write-mode auto-fallback + AutoDetect locking onto JBD on FF00 + Read-Only audit
        let transport = MockBMSBLETransport()
        transport.simulatedDeviceName = "MyRenamedPack"
        transport.simulatedServiceUUID = "FF00"

        var nowSec: TimeInterval = 100.0
        let client = SmartBMSBLEClient(
            transport: transport,
            timing: SmartBMSBLEClient.TimingConfig(
                watchdogTickSec: 0.05,
                staleFrameMinTimeoutSec: 5.0,
                writeModeFlipTimeoutSec: 0.2,
                reconnectBaseDelaySec: 0.1,
                reconnectMaxDelaySec: 0.3
            ),
            uptimeProvider: { nowSec }
        )

        var replyCount = 0
        transport.onWriteHook = { frame, preferWithResp in
            // Only respond once write mode flipped to writeWithResponse (simulating picky BLE bridge)
            if preferWithResp && frame == JBDBMSDriver.basicInfoCommand {
                replyCount += 1
                let rsp = Self.makeJBDBasicFrame(
                    voltageCentiV: 7620,
                    currentRaw: -1000,
                    remainingRaw: 3000,
                    designRaw: 3600,
                    cycles: 15,
                    soc: 83,
                    cellCount: 20,
                    tempsC: [25.0]
                )
                transport.simulateNotification(rsp)
            }
        }

        let cfg = BMSConfig(enabled: true, kind: .auto, deviceNameHint: "MyRenamedPack", pollIntervalSec: 1.5)
        client.connect(config: cfg)
        client.syncBarrier()
        client.syncBarrier()
        XCTAssertTrue(client.state.isConnected)
        XCTAssertEqual(transport.writtenModes.first, false)

        // Advance clock past writeModeFlipTimeoutSec so watchdog flips write mode
        nowSec += 0.35
        let deadline = Date().addingTimeInterval(1.5)
        while Date() < deadline && client.telemetry.socPercent == nil {
            Thread.sleep(forTimeInterval: 0.02)
        }
        client.syncBarrier()

        XCTAssertGreaterThanOrEqual(replyCount, 1)
        XCTAssertTrue(transport.writtenModes.contains(true), "Client must auto-flip write mode on silent initial handshake")
        XCTAssertEqual(client.telemetry.socPercent, 83)
        XCTAssertEqual(client.telemetry.detectedKind, .jbd)

        // Strict Read-Only Audit: every frame written to BLE must be in known read-only whitelist
        let readOnlyWhitelist: Set<Data> = [
            JikongBMSDriver.deviceInfoCommand,
            JikongBMSDriver.cellInfoCommand,
            JBDBMSDriver.basicInfoCommand,
            JBDBMSDriver.cellVoltagesCommand,
            ANTBMSDriver.modernStatusCommand,
            ANTBMSDriver.legacyStatusCommand,
            DalyBMSDriver.modbusD2Command,
            DalyBMSDriver.modbus81Command,
            DalyBMSDriver.classicA5Command,
            TianPowerBMSDriver.statusCommand,
            TianPowerBMSDriver.capacityCommand
        ]
        XCTAssertFalse(transport.writtenFrames.isEmpty)
        for frame in transport.writtenFrames {
            XCTAssertTrue(readOnlyWhitelist.contains(frame), "Forbidden non-read-only frame emitted to BMS!")
        }

        client.disconnect()
        client.syncBarrier()
    }

    func testBatteryResolverArbiterAndThemePresentationWithSmartBMS() {
        let resolver = BatteryTelemetryResolver(bmsStaleTimeoutSec: 15.0)
        var bms = BMSTelemetry()
        bms.socPercent = 82
        bms.packVoltageVolts = 76.4
        bms.currentAmps = -18.5
        bms.detectedKind = .jikong
        bms.detectedProtocolLabel = "极空 JK02 (32S)"
        bms.lastUpdatedUptime = 100.0
        bms.refreshDerivedMetrics()

        let xh = XiaohaBatteryReading(percent: 75, devicePrefix: "HBB01", rawName: "HBB01SOC075", deviceID: "X1", rssi: -60, observedUptime: 100.0)
        let batCfg = BatterySettingsConfig(xiaohaEnabled: true)

        // 1. Fresh Smart BMS takes top priority over Xiaoha & Vehicle BLE
        let resFresh = resolver.resolve(
            isDemoMode: false,
            demoPercent: nil,
            demoVoltage: nil,
            bleConnected: true,
            bleBatteryPercent: 60,
            bleVoltageVolts: 75.0,
            blePowerWatts: 900,
            xiaohaReading: xh,
            config: batCfg,
            uptime: 105.0,
            bmsEnabled: true,
            bmsConnected: true,
            bmsTelemetry: bms,
            bmsDeviceName: "JK-72V"
        )
        XCTAssertEqual(resFresh.sourceKind, .smartBMS)
        XCTAssertEqual(resFresh.percent, 82)
        XCTAssertEqual(resFresh.voltageVolts ?? 0, 76.4, accuracy: 0.01)
        XCTAssertFalse(resFresh.isEstimated)

        // 2. Theme presentation displays BMS tag cleanly
        let snap = TelemetrySnapshot(
            vehicleBatteryPercent: resFresh.percent,
            vehicleBatteryVoltage: resFresh.voltageVolts,
            batterySourceKind: resFresh.sourceKind,
            batteryIsEstimated: resFresh.isEstimated
        )
        let pres = resolveBatteryPresentation(s: snap)
        XCTAssertEqual(pres.tag, "BMS")
        XCTAssertEqual(pres.compactLabel, "BMS 82%")
        XCTAssertEqual(pres.voltageText, "76.4V")

        // 3. Stale Smart BMS (> 15s) gracefully falls back to Xiaoha
        let resStale = resolver.resolve(
            isDemoMode: false,
            demoPercent: nil,
            demoVoltage: nil,
            bleConnected: false,
            bleBatteryPercent: nil,
            bleVoltageVolts: nil,
            blePowerWatts: nil,
            xiaohaReading: xh,
            config: batCfg,
            uptime: 125.0,
            bmsEnabled: true,
            bmsConnected: true,
            bmsTelemetry: bms,
            bmsDeviceName: "JK-72V"
        )
        XCTAssertEqual(resStale.sourceKind, .xiaohaBLE)
        XCTAssertEqual(resStale.percent, 75)

        // 4. Power fallback in TelemetrySourceArbiter
        var hist: [Double] = []
        var lastHist: TimeInterval = 0
        let arbNoVeh = TelemetrySourceArbiter.merge(
            baseGpsSnapshot: TelemetrySnapshot(),
            nowUptime: 105.0,
            preferNinebotBLE: true,
            ninebotConnected: false,
            ninebotTelemetry: VehicleBLETelemetry(),
            ninebotSpeedHz: 0,
            controllerEnabled: false,
            useControllerSpeed: true,
            controllerConnected: false,
            controllerTelemetry: ExternalControllerTelemetry(),
            controllerSpeedHz: 0,
            bmsPowerFallbackWatts: bms.dischargePowerWatts,
            speedHistory: &hist,
            lastHistoryUptime: &lastHist
        )
        XCTAssertEqual(arbNoVeh.snapshot.vehiclePowerWatts ?? 0, 76.4 * 18.5, accuracy: 1.0)

        var ctrlTel = ExternalControllerTelemetry()
        ctrlTel.powerWatts = 2400.0
        let arbWithCtrl = TelemetrySourceArbiter.merge(
            baseGpsSnapshot: TelemetrySnapshot(),
            nowUptime: 105.0,
            preferNinebotBLE: true,
            ninebotConnected: false,
            ninebotTelemetry: VehicleBLETelemetry(),
            ninebotSpeedHz: 0,
            controllerEnabled: true,
            useControllerSpeed: true,
            controllerConnected: true,
            controllerTelemetry: ctrlTel,
            controllerSpeedHz: 5.0,
            bmsPowerFallbackWatts: bms.dischargePowerWatts,
            speedHistory: &hist,
            lastHistoryUptime: &lastHist
        )
        XCTAssertEqual(arbWithCtrl.snapshot.vehiclePowerWatts ?? 0, 2400.0, accuracy: 0.1)
    }

    func testCurrentPolarityInversionLiveToggleWithoutDoubleFlip() {
        let transport = MockBMSBLETransport()
        transport.simulatedDeviceName = "JBD-Pack"
        transport.simulatedServiceUUID = "FF00"
        let client = SmartBMSBLEClient(
            transport: transport,
            timing: .init(watchdogTickSec: 0.1, staleFrameMinTimeoutSec: 5.0, writeModeFlipTimeoutSec: 1.0, reconnectBaseDelaySec: 0.2, reconnectMaxDelaySec: 1.0),
            uptimeProvider: { 100.0 }
        )

        var cfg = BMSConfig(
            enabled: true,
            kind: .jbd,
            deviceNameHint: "JBD-Pack",
            preferredDeviceID: "JBD-1",
            invertCurrentDirection: true
        )
        client.connect(config: cfg)
        client.syncBarrier()
        client.syncBarrier()

        // JBD basic frame with -10.0A raw -> inverted to +10.0A (negative discharge power)
        let basic = Self.makeJBDBasicFrame(
            voltageCentiV: 7200,
            currentRaw: -1000,
            remainingRaw: 2500,
            designRaw: 3000,
            cycles: 10,
            soc: 83,
            cellCount: 4,
            tempsC: [25.0]
        )
        transport.simulateNotification(basic)
        client.syncBarrier()
        XCTAssertEqual(client.telemetry.currentAmps ?? 0, 10.0, accuracy: 0.05)
        XCTAssertEqual(client.telemetry.dischargePowerWatts ?? 0, -720.0, accuracy: 1.0)

        // Follow-up JBD 0x04 cell frame (no current field) must NOT double-invert current!
        let cells = Self.makeJBDCellsFrame(cellsMv: [3600, 3605, 3598, 3602])
        transport.simulateNotification(cells)
        client.syncBarrier()
        XCTAssertEqual(client.telemetry.currentAmps ?? 0, 10.0, accuracy: 0.05)
        XCTAssertEqual(client.telemetry.dischargePowerWatts ?? 0, -720.0, accuracy: 1.0)

        // Live toggle off via updateConfig immediately flips back without reconnecting
        cfg.invertCurrentDirection = false
        client.updateConfig(cfg)
        client.syncBarrier()
        XCTAssertEqual(client.telemetry.currentAmps ?? 0, -10.0, accuracy: 0.05)
        XCTAssertEqual(client.telemetry.dischargePowerWatts ?? 0, 720.0, accuracy: 1.0)
        XCTAssertEqual(client.telemetry.peakPowerWatts, 720.0, accuracy: 1.0)

        // Session peak power & regen persist across lower follow-up frames, propagate via arbiter, and reset on resetTripPeaks()
        let lowDraw = Self.makeJBDBasicFrame(
            voltageCentiV: 7200,
            currentRaw: -200, // -2.0A -> 144W
            remainingRaw: 2490,
            designRaw: 3000,
            cycles: 10,
            soc: 82,
            cellCount: 4,
            tempsC: [25.0]
        )
        transport.simulateNotification(lowDraw)
        client.syncBarrier()
        XCTAssertEqual(client.telemetry.dischargePowerWatts ?? 0, 144.0, accuracy: 1.0)
        XCTAssertEqual(client.telemetry.peakPowerWatts, 720.0, accuracy: 1.0)

        let regenFrame = Self.makeJBDBasicFrame(
            voltageCentiV: 7200,
            currentRaw: 400, // +4.0A charging/regen -> -288W
            remainingRaw: 2490,
            designRaw: 3000,
            cycles: 10,
            soc: 82,
            cellCount: 4,
            tempsC: [25.0]
        )
        transport.simulateNotification(regenFrame)
        client.syncBarrier()
        XCTAssertEqual(client.telemetry.peakPowerWatts, 720.0, accuracy: 1.0)
        XCTAssertEqual(client.telemetry.peakRegenWatts, -288.0, accuracy: 1.0)

        var hist: [Double] = []
        var lastHist: TimeInterval = 0
        let arb = TelemetrySourceArbiter.merge(
            baseGpsSnapshot: TelemetrySnapshot(),
            nowUptime: 105.0,
            preferNinebotBLE: true,
            ninebotConnected: false,
            ninebotTelemetry: VehicleBLETelemetry(),
            ninebotSpeedHz: 0,
            controllerEnabled: false,
            useControllerSpeed: true,
            controllerConnected: false,
            controllerTelemetry: ExternalControllerTelemetry(),
            controllerSpeedHz: 0,
            bmsPowerFallbackWatts: client.telemetry.dischargePowerWatts,
            bmsPeakPowerWatts: client.telemetry.peakPowerWatts,
            bmsPeakRegenWatts: client.telemetry.peakRegenWatts,
            speedHistory: &hist,
            lastHistoryUptime: &lastHist
        )
        XCTAssertEqual(arb.snapshot.peakPowerWatts, 720.0, accuracy: 1.0)
        XCTAssertEqual(arb.snapshot.peakRegenWatts, -288.0, accuracy: 1.0)

        let pfx = PowerFXState()
        let rPeak = computePowerReading(state: pfx, s: arb.snapshot)
        XCTAssertEqual(rPeak.outputScale, 800.0, accuracy: 0.1)
        XCTAssertEqual(rPeak.regenScale, 300.0, accuracy: 0.1)

        client.resetTripPeaks()
        client.syncBarrier()
        XCTAssertEqual(client.telemetry.peakPowerWatts, 0.0, accuracy: 0.01)
        XCTAssertEqual(client.telemetry.peakRegenWatts, 0.0, accuracy: 0.01)

        client.disconnect()
        client.syncBarrier()
    }

    func testAdaptivePowerCeilingFloatsMonotonicallyAcrossPowerClasses() {
        XCTAssertEqual(adaptivePowerOutputScale(0.0), 500.0, accuracy: 0.01)
        XCTAssertEqual(adaptivePowerOutputScale(420.0), 500.0, accuracy: 0.01)
        XCTAssertEqual(adaptivePowerOutputScale(780.0), 800.0, accuracy: 0.01)
        XCTAssertEqual(adaptivePowerOutputScale(1150.0), 1250.0, accuracy: 0.01)
        XCTAssertEqual(adaptivePowerOutputScale(2400.0), 2500.0, accuracy: 0.01)
        XCTAssertEqual(adaptivePowerOutputScale(2800.0), 3000.0, accuracy: 0.01)
        XCTAssertEqual(adaptivePowerOutputScale(3420.0), 3500.0, accuracy: 0.01)
        XCTAssertEqual(adaptivePowerOutputScale(12400.0), 13000.0, accuracy: 0.01)

        XCTAssertEqual(adaptivePowerRegenScale(0.0), 200.0, accuracy: 0.01)
        XCTAssertEqual(adaptivePowerRegenScale(160.0), 200.0, accuracy: 0.01)
        XCTAssertEqual(adaptivePowerRegenScale(350.0), 400.0, accuracy: 0.01)
        XCTAssertEqual(adaptivePowerRegenScale(1400.0), 1500.0, accuracy: 0.01)
        XCTAssertEqual(adaptivePowerRegenScale(3200.0), 3500.0, accuracy: 0.01)
    }
}
#endif
