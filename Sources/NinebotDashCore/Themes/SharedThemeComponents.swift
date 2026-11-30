import Foundation

// MARK: - Shared Theme Components (Cross-Platform Theme Source)
// Auto-synced to Android Kotlin via `Tools/sync_themes.py`.

public struct SourceIndicatorInfo: Equatable, Sendable {
    public let color: DashColor
    public let label: String
}

public struct BatteryPresentation: Equatable, Sendable {
    public let hasData: Bool
    public let percent: Int?
    public let voltageVolts: Double?
    public let isEstimated: Bool
    public let tag: String
    public let percentText: String
    public let voltageText: String?
    public let compactLabel: String
}

public func resolveBatteryPresentation(s: TelemetrySnapshot) -> BatteryPresentation {
    let pct: Int?
    if let p = s.vehicleBatteryPercent {
        pct = iClamp(p, 0, 100)
    } else {
        pct = nil
    }

    let volt: Double?
    if let v = s.vehicleBatteryVoltage {
        if v >= 10.0 && v <= 130.0 {
            volt = v
        } else {
            volt = nil
        }
    } else {
        volt = nil
    }

    let tag: String
    if s.batterySourceKind == BatterySourceKind.smartBMS {
        tag = "BMS"
    } else if s.batterySourceKind == BatterySourceKind.xiaohaBLE {
        tag = "小哈"
    } else if s.batterySourceKind == BatterySourceKind.voltageEstimated {
        tag = "估算"
    } else if s.batterySourceKind == BatterySourceKind.vehicleBLE || s.batterySourceKind == BatterySourceKind.demo {
        tag = "车电"
    } else if pct != nil {
        tag = "车电"
    } else if volt != nil {
        tag = "电压"
    } else {
        tag = "电量"
    }

    let estimated = s.batteryIsEstimated || s.batterySourceKind == BatterySourceKind.voltageEstimated
    let pctText: String
    if let p = pct {
        pctText = estimated ? "~\(p)%" : "\(p)%"
    } else {
        pctText = "--"
    }

    let voltText: String?
    if let v = volt {
        voltText = "\(fmt1(v))V"
    } else {
        voltText = nil
    }

    let compact: String
    if let p = pct {
        if estimated {
            compact = "估 \(p)%"
        } else {
            compact = "\(tag) \(p)%"
        }
    } else {
        if let vt = voltText {
            compact = vt
        } else {
            compact = "电量 --"
        }
    }

    return BatteryPresentation(
        hasData: pct != nil || volt != nil,
        percent: pct,
        voltageVolts: volt,
        isEstimated: estimated,
        tag: tag,
        percentText: pctText,
        voltageText: voltText,
        compactLabel: compact
    )
}

public func sourceIndicator(s: TelemetrySnapshot, darkStyle: Bool) -> SourceIndicatorInfo {
    if s.telemetrySource == TelemetrySource.externalController && s.bleConnected {
        let c = darkStyle ? rgba(132.0, 232.0, 32.0) : rgba(16.0, 175.0, 90.0)
        return SourceIndicatorInfo(color: c, label: "外控实时")
    } else if s.telemetrySource == TelemetrySource.vehicleBLE && s.bleConnected {
        let c = darkStyle ? rgba(132.0, 232.0, 32.0) : rgba(16.0, 175.0, 90.0)
        return SourceIndicatorInfo(color: c, label: "BLE 实时")
    } else if s.isSimulated {
        return SourceIndicatorInfo(color: rgba(168.0, 120.0, 255.0), label: "模拟骑行")
    } else if s.hasGPSFix {
        let c = darkStyle ? rgba(0.0, 230.0, 140.0) : rgba(16.0, 175.0, 90.0)
        return SourceIndicatorInfo(color: c, label: "GPS ±\(fmt0(dMax(1.0, s.gpsAccuracyMeters)))m")
    } else {
        return SourceIndicatorInfo(color: rgba(245.0, 165.0, 25.0), label: "GPS 定位中")
    }
}

public func drawSubTopStatusPill(canvas: DashCanvas, rect: DashRect, s: TelemetrySnapshot, darkStyle: Bool) {
    let fill = darkStyle ? rgba(255.0, 255.0, 255.0, 0.06) : rgba(242.0, 245.0, 250.0)
    let stroke = darkStyle ? rgba(110.0, 175.0, 255.0, 0.28) : rgba(210.0, 220.0, 235.0)
    canvas.drawPill(rect: rect, fill: fill, stroke: stroke, radius: rect.height * 0.5)

    let info = sourceIndicator(s: s, darkStyle: darkStyle)
    let primaryText = darkStyle ? rgba(238.0, 246.0, 255.0) : rgba(18.0, 26.0, 40.0)
    let secondaryText = darkStyle ? rgba(155.0, 210.0, 255.0) : rgba(60.0, 82.0, 118.0)

    canvas.fillCircle(cx: rect.minX + 15.0, cy: rect.midY, radius: 4.2, color: info.color)
    canvas.drawText(
        text: info.label, x: rect.minX + 25.0, y: rect.midY,
        size: 12.5, weight: DashFontWeight.bold, color: primaryText,
        align: DashTextAlign.left, monoDigits: true
    )

    let compass = "\(s.compassLabel) \(fmtDeg3(s.headingDegrees))°"
    canvas.drawText(
        text: compass, x: rect.maxX - 14.0, y: rect.midY,
        size: 12.5, weight: DashFontWeight.bold, color: secondaryText,
        align: DashTextAlign.right, monoDigits: true
    )
}

public func drawGForceMiniBar(canvas: DashCanvas, centerX: Double, y: Double, width: Double, g: Double, dark: Bool) {
    let half = width * 0.5
    let barH = 10.0
    let barRect = DashRect(x: centerX - half, y: y - barH * 0.5, width: width, height: barH)
    let bg = dark ? rgba(255.0, 255.0, 255.0, 0.10) : rgba(226.0, 232.0, 242.0)
    canvas.drawPill(rect: barRect, fill: bg, stroke: bg, radius: barH * 0.5)

    let clamped = dClamp(g, -1.0, 1.0)
    let fillW = dAbs(clamped) * half
    if fillW > 2.0 {
        let color = clamped >= 0.0 ? rgba(0.0, 225.0, 145.0) : rgba(255.0, 72.0, 78.0)
        let fx = clamped >= 0.0 ? centerX : centerX - fillW
        canvas.drawPill(
            rect: DashRect(x: fx, y: barRect.minY, width: fillW, height: barH),
            fill: color, stroke: color, radius: barH * 0.5
        )
    }
    canvas.drawLine(
        x1: centerX, y1: y - 8.0, x2: centerX, y2: y + 8.0,
        color: dark ? rgba(255.0, 255.0, 255.0, 0.7) : rgba(30.0, 40.0, 58.0, 0.6),
        width: 2.0
    )

    let labelColor = dark ? rgba(135.0, 155.0, 185.0) : rgba(85.0, 98.0, 120.0)
    canvas.drawText(
        text: "BRK", x: barRect.minX - 6.0, y: y,
        size: 11.0, weight: DashFontWeight.bold, color: labelColor, align: DashTextAlign.right
    )
    canvas.drawText(
        text: "ACC", x: barRect.maxX + 6.0, y: y,
        size: 11.0, weight: DashFontWeight.bold, color: labelColor, align: DashTextAlign.left
    )
}

public func speedZoneColor(_ t: Double) -> DashColor {
    if t < 0.45 {
        return rgba(0.0, 228.0, 255.0)
    } else if t < 0.72 {
        return rgba(40.0, 145.0, 255.0)
    } else if t < 0.86 {
        return rgba(255.0, 185.0, 25.0)
    } else {
        return rgba(255.0, 62.0, 82.0)
    }
}

public func drawKeepoutDebugOverlay(canvas: DashCanvas) {
    canvas.drawPill(
        rect: NINEBOT_TOP_BAR,
        fill: rgba(255.0, 60.0, 80.0, 0.28),
        stroke: rgba(255.0, 80.0, 100.0, 0.9),
        radius: 8.0
    )
    canvas.drawText(
        text: "NINEBOT FULL TOP BAR (BT / TIME / LYRICS / TCS / READY)",
        x: NINEBOT_TOP_BAR.midX, y: NINEBOT_TOP_BAR.midY,
        size: 13.0, weight: DashFontWeight.bold, color: rgba(255.0, 230.0, 235.0),
        align: DashTextAlign.center
    )
    canvas.drawPill(
        rect: NINEBOT_RIGHT_BOX,
        fill: rgba(255.0, 60.0, 80.0, 0.28),
        stroke: rgba(255.0, 80.0, 100.0, 0.9),
        radius: 8.0
    )
    canvas.drawText(
        text: "NINEBOT FLOATING BOX",
        x: NINEBOT_RIGHT_BOX.midX, y: NINEBOT_RIGHT_BOX.midY,
        size: 13.0, weight: DashFontWeight.bold, color: rgba(255.0, 230.0, 235.0),
        align: DashTextAlign.center
    )
}
