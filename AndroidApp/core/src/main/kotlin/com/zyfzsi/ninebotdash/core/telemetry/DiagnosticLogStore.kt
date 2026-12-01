// Copyright (c) 2026 Fancy (zyfzsi) <https://github.com/zyfzsi/NinebotDash>
// SPDX-License-Identifier: GPL-3.0-only
// Licensed under the GNU General Public License v3.0 with additional terms under Section 7 (see NOTICE).

package com.zyfzsi.ninebotdash.core.telemetry

import java.io.File
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

/** Thread-safe diagnostic log store with structured header & `.txt` export support. */
class DiagnosticLogStore(private val maxEntries: Int = 1500) {
    private val lock = Any()
    private val entries = ArrayDeque<String>(maxEntries)

    private val entryTimeFormatter = SimpleDateFormat("HH:mm:ss.SSS", Locale.US)
    private val exportTimeFormatter = SimpleDateFormat("yyyy-MM-dd HH:mm:ss Z", Locale.US)
    private val filenameTimeFormatter = SimpleDateFormat("yyyyMMdd-HHmmss", Locale.US)

    fun append(message: String, category: String = "APP"): String {
        val now = Date()
        return synchronized(lock) {
            val line = "${entryTimeFormatter.format(now)} [$category] $message"
            entries.addLast(line)
            while (entries.size > maxEntries) {
                entries.removeFirst()
            }
            line
        }
    }

    fun allEntries(): List<String> = synchronized(lock) { entries.toList() }

    val count: Int get() = synchronized(lock) { entries.size }

    fun clear() {
        synchronized(lock) { entries.clear() }
    }

    fun buildExportText(metadata: List<Pair<String, String>>): String {
        val now = Date()
        val (timeStr, lines) = synchronized(lock) {
            exportTimeFormatter.format(now) to entries.toList()
        }
        val out = StringBuilder(lines.size * 64 + 512)
        out.appendLine("================ NinebotDash 诊断日志 ================")
        out.appendLine("导出时间: $timeStr")
        for ((k, v) in metadata) {
            out.appendLine("$k: $v")
        }
        out.appendLine("日志条数: ${lines.size}")
        out.appendLine("======================================================")
        out.appendLine()
        for (line in lines) {
            out.appendLine(line)
        }
        out.appendLine()
        return out.toString()
    }

    fun writeExportFile(directory: File, metadata: List<Pair<String, String>>): File {
        val stamp = synchronized(lock) { filenameTimeFormatter.format(Date()) }
        if (!directory.exists()) directory.mkdirs()
        val file = File(directory, "NinebotDash-Log-$stamp.txt")
        file.writeText(buildExportText(metadata), Charsets.UTF_8)
        return file
    }
}
