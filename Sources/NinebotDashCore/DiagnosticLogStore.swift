// Copyright (c) 2026 Fancy (zyfzsi) <https://github.com/zyfzsi/NinebotDash>
// SPDX-License-Identifier: GPL-3.0-only
// Licensed under the GNU General Public License v3.0 with additional terms under Section 7 (see NOTICE).

import Foundation

/// Thread-safe diagnostic log store with structured header & `.txt` export support.
public final class DiagnosticLogStore {
    private let lock = NSLock()
    private var entries: [String] = []
    private let maxEntries: Int
    private let entryTimeFormatter: DateFormatter
    private let exportTimeFormatter: DateFormatter
    private let filenameTimeFormatter: DateFormatter

    public init(maxEntries: Int = 1500) {
        self.maxEntries = maxEntries

        let etf = DateFormatter()
        etf.dateFormat = "HH:mm:ss.SSS"
        self.entryTimeFormatter = etf

        let xtf = DateFormatter()
        xtf.dateFormat = "yyyy-MM-dd HH:mm:ss Z"
        self.exportTimeFormatter = xtf

        let ftf = DateFormatter()
        ftf.dateFormat = "yyyyMMdd-HHmmss"
        self.filenameTimeFormatter = ftf
    }

    @discardableResult
    public func append(_ message: String, category: String = "APP") -> String {
        let now = Date()
        return lock.withLock {
            let line = "\(entryTimeFormatter.string(from: now)) [\(category)] \(message)"
            entries.append(line)
            if entries.count > maxEntries {
                entries.removeFirst(entries.count - maxEntries)
            }
            return line
        }
    }

    public func allEntries() -> [String] {
        lock.withLock { entries }
    }

    public var count: Int {
        lock.withLock { entries.count }
    }

    public func clear() {
        lock.withLock { entries.removeAll() }
    }

    /// Generates a complete, self-contained plain-text diagnostic report suitable for sharing or bug reports.
    public func buildExportText(metadata: [(String, String)]) -> String {
        let now = Date()
        let lines = allEntries()
        var out: [String] = []
        out.append("================ NinebotDash 诊断日志 ================")
        out.append("导出时间: \(exportTimeFormatter.string(from: now))")
        for (k, v) in metadata {
            out.append("\(k): \(v)")
        }
        out.append("日志条数: \(lines.count)")
        out.append("======================================================")
        out.append("")
        out.append(contentsOf: lines)
        out.append("")
        return out.joined(separator: "\n")
    }

    /// Writes the diagnostic report to a freshly named `.txt` file in the temporary directory.
    public func writeExportFile(metadata: [(String, String)]) throws -> URL {
        let stamp = lock.withLock { filenameTimeFormatter.string(from: Date()) }
        let fileURL = FileManager.default.temporaryDirectory
            .appendingPathComponent("NinebotDash-Log-\(stamp).txt")
        let content = buildExportText(metadata: metadata)
        try content.write(to: fileURL, atomically: true, encoding: .utf8)
        return fileURL
    }
}
