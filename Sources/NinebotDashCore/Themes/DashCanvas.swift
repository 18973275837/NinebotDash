import Foundation

// MARK: - Cross-Platform DashCanvas Primitives (Swift Source-of-Truth <-> Kotlin Twin)
//
// All theme files under `Sources/NinebotDashCore/Themes/` (except this file) are automatically
// transpiled to Android Kotlin by `Tools/sync_themes.py`.
// Theme files MUST only use types & helpers declared here and `TelemetrySnapshot` fields,
// with `Double` coordinates and zero CoreGraphics/CoreText/UIKit APIs.

public let DASH_WIDTH: Double = 848.0
public let DASH_HEIGHT: Double = 480.0
public let DASH_PI: Double = 3.141592653589793

public let NINEBOT_TOP_BAR = DashRect(x: 0.0, y: 0.0, width: 848.0, height: 48.0)
public let NINEBOT_RIGHT_BOX = DashRect(x: 616.0, y: 48.0, width: 228.0, height: 220.0)
public let NINEBOT_LEFT_NAV_BOX = DashRect(x: 4.0, y: 48.0, width: 228.0, height: 220.0)

public struct DashColor: Equatable, Sendable {
    public let r: Double
    public let g: Double
    public let b: Double
    public let a: Double

    public init(r: Double, g: Double, b: Double, a: Double = 1.0) {
        self.r = r
        self.g = g
        self.b = b
        self.a = a
    }
}

public struct DashPoint: Equatable, Sendable {
    public let x: Double
    public let y: Double

    public init(x: Double, y: Double) {
        self.x = x
        self.y = y
    }
}

public struct DashRect: Equatable, Sendable {
    public let x: Double
    public let y: Double
    public let width: Double
    public let height: Double

    public init(x: Double, y: Double, width: Double, height: Double) {
        self.x = x
        self.y = y
        self.width = width
        self.height = height
    }

    public var minX: Double { x }
    public var minY: Double { y }
    public var maxX: Double { x + width }
    public var maxY: Double { y + height }
    public var midX: Double { x + width * 0.5 }
    public var midY: Double { y + height * 0.5 }

    public func insetBy(dx: Double, dy: Double) -> DashRect {
        DashRect(x: x + dx, y: y + dy, width: width - dx * 2.0, height: height - dy * 2.0)
    }
}

public enum DashFontWeight: String, Sendable, Hashable {
    case medium
    case semibold
    case bold
    case heavy
}

public enum DashTextAlign: String, Sendable, Hashable {
    case left
    case center
    case right
}

public enum DashLineCap: String, Sendable, Hashable {
    case butt
    case round
    case square
}

public enum DashLineJoin: String, Sendable, Hashable {
    case miter
    case round
    case bevel
}

public enum DashPathOp: Sendable {
    case moveTo(x: Double, y: Double)
    case lineTo(x: Double, y: Double)
    case quadTo(cpx: Double, cpy: Double, x: Double, y: Double)
    case addRect(rect: DashRect)
    case addRoundedRect(rect: DashRect, radius: Double)
    case close
}

public final class DashPath {
    public private(set) var ops: [DashPathOp] = []

    public init() {}

    public func moveTo(_ x: Double, _ y: Double) {
        ops.append(.moveTo(x: x, y: y))
    }

    public func lineTo(_ x: Double, _ y: Double) {
        ops.append(.lineTo(x: x, y: y))
    }

    public func quadTo(_ cpx: Double, _ cpy: Double, _ x: Double, _ y: Double) {
        ops.append(.quadTo(cpx: cpx, cpy: cpy, x: x, y: y))
    }

    public func addRect(_ rect: DashRect) {
        ops.append(.addRect(rect: rect))
    }

    public func addRoundedRect(_ rect: DashRect, _ radius: Double) {
        ops.append(.addRoundedRect(rect: rect, radius: radius))
    }

    public func addPath(_ other: DashPath) {
        ops.append(contentsOf: other.ops)
    }

    public func close() {
        ops.append(.close)
    }
}

public protocol DashCanvas: AnyObject {
    func save()
    func restore()
    func clipRect(rect: DashRect)
    func clipPath(path: DashPath, evenOdd: Bool)
    func clipStrokedPath(path: DashPath, lineWidth: Double, cap: DashLineCap, join: DashLineJoin)
    func clipOutNinebotKeepouts()
    func setShadow(blur: Double, color: DashColor)
    func clearShadow()
    func fillRect(rect: DashRect, color: DashColor)
    func fillPath(path: DashPath, color: DashColor)
    func strokePath(path: DashPath, color: DashColor, lineWidth: Double, cap: DashLineCap, join: DashLineJoin, dash: [Double]?)
    func fillCircle(cx: Double, cy: Double, radius: Double, color: DashColor)
    func drawLine(x1: Double, y1: Double, x2: Double, y2: Double, color: DashColor, width: Double, cap: DashLineCap)
    func drawArc(cx: Double, cy: Double, radius: Double, startDeg: Double, endDeg: Double, color: DashColor, lineWidth: Double, cap: DashLineCap)
    func drawPill(rect: DashRect, fill: DashColor, stroke: DashColor, radius: Double)
    func drawSolidCard(rect: DashRect, fill: DashColor, stroke: DashColor, radius: Double)
    func drawGlassCard(rect: DashRect)
    func fillLinearGradient(rect: DashRect, x1: Double, y1: Double, x2: Double, y2: Double, colors: [DashColor], locations: [Double]?)
    func drawRadialGlow(cx: Double, cy: Double, radius: Double, innerColor: DashColor, outerColor: DashColor)
    func drawRadialGradient(cx: Double, cy: Double, radius: Double, colors: [DashColor], locations: [Double])
    func drawText(
        text: String,
        x: Double,
        y: Double,
        size: Double,
        weight: DashFontWeight,
        color: DashColor,
        align: DashTextAlign,
        monoDigits: Bool,
        glowColor: DashColor?,
        skew: Double,
        kern: Double,
        strokeColor: DashColor?,
        strokeWidthPercent: Double
    )
    func drawGradientText(
        text: String,
        x: Double,
        y: Double,
        size: Double,
        colors: [DashColor],
        glowColor: DashColor,
        skew: Double,
        align: DashTextAlign,
        kern: Double,
        horizontal: Bool
    )
    func drawImage(
        name: String,
        cx: Double,
        cy: Double,
        width: Double,
        height: Double,
        anchorX: Double,
        anchorY: Double,
        rotationDeg: Double,
        scaleX: Double,
        scaleY: Double,
        alpha: Double,
        additive: Bool
    )
}

public extension DashCanvas {
    func clipPath(path: DashPath) {
        clipPath(path: path, evenOdd: false)
    }

    func clipStrokedPath(path: DashPath, lineWidth: Double, cap: DashLineCap = DashLineCap.butt, join: DashLineJoin = DashLineJoin.miter) {
        clipStrokedPath(path: path, lineWidth: lineWidth, cap: cap, join: join)
    }

    func strokePath(path: DashPath, color: DashColor, lineWidth: Double, cap: DashLineCap = DashLineCap.butt, join: DashLineJoin = DashLineJoin.miter, dash: [Double]? = nil) {
        strokePath(path: path, color: color, lineWidth: lineWidth, cap: cap, join: join, dash: dash)
    }

    func drawLine(x1: Double, y1: Double, x2: Double, y2: Double, color: DashColor, width: Double) {
        drawLine(x1: x1, y1: y1, x2: x2, y2: y2, color: color, width: width, cap: DashLineCap.round)
    }

    func drawSolidCard(rect: DashRect, fill: DashColor, stroke: DashColor) {
        drawSolidCard(rect: rect, fill: fill, stroke: stroke, radius: 14.0)
    }

    func fillLinearGradient(rect: DashRect, x1: Double, y1: Double, x2: Double, y2: Double, colors: [DashColor]) {
        fillLinearGradient(rect: rect, x1: x1, y1: y1, x2: x2, y2: y2, colors: colors, locations: nil)
    }

    func drawText(
        text: String,
        x: Double,
        y: Double,
        size: Double,
        weight: DashFontWeight,
        color: DashColor,
        align: DashTextAlign,
        monoDigits: Bool = false,
        glowColor: DashColor? = nil,
        skew: Double = 0.0,
        kern: Double = 0.0,
        strokeColor: DashColor? = nil,
        strokeWidthPercent: Double = 0.0
    ) {
        drawText(
            text: text, x: x, y: y, size: size, weight: weight, color: color, align: align,
            monoDigits: monoDigits, glowColor: glowColor, skew: skew, kern: kern,
            strokeColor: strokeColor, strokeWidthPercent: strokeWidthPercent
        )
    }

    func drawGradientText(
        text: String,
        x: Double,
        y: Double,
        size: Double,
        colors: [DashColor],
        glowColor: DashColor,
        skew: Double = 0.0,
        align: DashTextAlign = DashTextAlign.center,
        kern: Double = 0.0,
        horizontal: Bool = false
    ) {
        drawGradientText(
            text: text, x: x, y: y, size: size, colors: colors, glowColor: glowColor,
            skew: skew, align: align, kern: kern, horizontal: horizontal
        )
    }

    func drawImage(
        name: String,
        cx: Double,
        cy: Double,
        width: Double,
        height: Double,
        anchorX: Double = 0.5,
        anchorY: Double = 0.5,
        rotationDeg: Double = 0.0,
        scaleX: Double = 1.0,
        scaleY: Double = 1.0,
        alpha: Double = 1.0,
        additive: Bool = false
    ) {
        drawImage(
            name: name, cx: cx, cy: cy, width: width, height: height,
            anchorX: anchorX, anchorY: anchorY, rotationDeg: rotationDeg,
            scaleX: scaleX, scaleY: scaleY, alpha: alpha, additive: additive
        )
    }
}

// MARK: - Platform-Agnostic Helpers (Identical Signatures in Swift & Kotlin)

public func rgba(_ r: Double, _ g: Double, _ b: Double, _ a: Double = 1.0) -> DashColor {
    DashColor(r: r, g: g, b: b, a: a)
}

public func withAlpha(_ c: DashColor, _ a: Double) -> DashColor {
    DashColor(r: c.r, g: c.g, b: c.b, a: a)
}

public func mixColor(_ a: DashColor, _ b: DashColor, _ k: Double) -> DashColor {
    let t = dClamp(k, 0.0, 1.0)
    return DashColor(
        r: a.r + (b.r - a.r) * t,
        g: a.g + (b.g - a.g) * t,
        b: a.b + (b.b - a.b) * t,
        a: a.a + (b.a - a.a) * t
    )
}

public func lightenColor(_ c: DashColor, _ k: Double) -> DashColor {
    let t = dClamp(k, 0.0, 1.0)
    return DashColor(
        r: c.r + (255.0 - c.r) * t,
        g: c.g + (255.0 - c.g) * t,
        b: c.b + (255.0 - c.b) * t,
        a: c.a
    )
}

public func dMin(_ a: Double, _ b: Double) -> Double { min(a, b) }
public func dMax(_ a: Double, _ b: Double) -> Double { max(a, b) }
public func dClamp(_ v: Double, _ lo: Double, _ hi: Double) -> Double { min(max(v, lo), hi) }
public func iMin(_ a: Int, _ b: Int) -> Int { min(a, b) }
public func iMax(_ a: Int, _ b: Int) -> Int { max(a, b) }
public func iClamp(_ v: Int, _ lo: Int, _ hi: Int) -> Int { min(max(v, lo), hi) }
public func dAbs(_ v: Double) -> Double { abs(v) }
public func dSin(_ rad: Double) -> Double { sin(rad) }
public func dCos(_ rad: Double) -> Double { cos(rad) }
public func dExp(_ v: Double) -> Double { exp(v) }
public func dRem(_ a: Double, _ b: Double) -> Double { a.truncatingRemainder(dividingBy: b) }
public func roundInt(_ v: Double) -> Int { Int(v.rounded()) }
public func ceilInt(_ v: Double) -> Int { Int(v.rounded(.up)) }
public func ceilDouble(_ v: Double) -> Double { v.rounded(.up) }
public func floorInt(_ v: Double) -> Int { Int(floor(v)) }
public func toDouble(_ v: Int) -> Double { Double(v) }
public func toInt(_ v: Double) -> Int { Int(v) }

public func fmt0(_ v: Double) -> String { String(format: "%.0f", v) }
public func fmt1(_ v: Double) -> String { String(format: "%.1f", v) }
public func fmt2(_ v: Double) -> String { String(format: "%.2f", v) }
public func fmtSigned2(_ v: Double) -> String { String(format: "%+.2f", v) }
public func fmtInt2(_ v: Int) -> String { String(format: "%02d", v) }
public func fmtDeg3(_ v: Double) -> String { String(format: "%03.0f", v) }

public func formatPowerCompact(_ watts: Double?) -> String {
    TelemetrySnapshot.formatPower(watts, compact: true)
}

public func snapshotClockSec(_ s: TelemetrySnapshot) -> Double {
    s.timestamp.timeIntervalSinceReferenceDate
}

/// Local wall-clock time of the snapshot formatted as `HH:mm` (24h).
public func snapshotClockText(_ s: TelemetrySnapshot) -> String {
    let parts = Calendar.current.dateComponents([.hour, .minute], from: s.timestamp)
    return String(format: "%02d:%02d", parts.hour ?? 0, parts.minute ?? 0)
}

public func listMaxDouble(_ values: [Double], _ fallback: Double) -> Double {
    values.max() ?? fallback
}

/// Safely truncates a label to at most `maxChars` characters, appending `…` if trimmed.
public func truncateLabel(_ text: String, _ maxChars: Int) -> String {
    guard maxChars > 1, text.count > maxChars else { return text }
    return String(text.prefix(maxChars - 1)) + "…"
}

/// Deterministic hash in [0, 1) matching across Swift & Kotlin (32-bit unsigned wrapping math).
public func hashUnit(_ i: Int, _ salt: Int) -> Double {
    var x = UInt32(truncatingIfNeeded: i &* 374_761_393 &+ salt &* 668_265_263)
    x = (x ^ (x >> 13)) &* 1_274_126_177
    x = x ^ (x >> 16)
    return Double(x & 0xFFFF) / 65_536.0
}
