// Copyright (c) 2026 Fancy (zyfzsi) <https://github.com/zyfzsi/NinebotDash>
// SPDX-License-Identifier: GPL-3.0-only
// Licensed under the GNU General Public License v3.0 with additional terms under Section 7 (see NOTICE).

package com.zyfzsi.ninebotdash.core.controller

import com.zyfzsi.ninebotdash.core.ble.BLEDiscoveredDevice
import java.util.Locale
import kotlin.math.abs
import kotlin.math.max
import kotlin.math.min
import kotlin.math.roundToInt

/**
 * Protocol constants & unified strictly read-only driver for all APT / Anpei controller variants:
 * - APT Legacy (`FD 48 55` V6.0- / `FD 48 60` V6.0+)
 * - APT AUSI (`FD 48 56`)
 * - APT New A8 CSV (`A8,<hex>,...,<sum>,<255-sum>`)
 *
 * Exact 1:1 Kotlin port of Swift `APTControllerDriver.swift`.
 */
object APTBLEConstants {
    val PREFERRED_SERVICE_UUIDS = listOf(
        "0000FFF0-0000-1000-8000-00805F9B34FB",
        "FE400001-B5A3-F393-E0A9-E50E24DCCA9E"
    )
    /** Explicitly excludes Ninebot's Nordic UART (6E400001) so the controller channel can never write to a Ninebot vehicle. */
    val FALLBACK_SERVICE_UUIDS = listOf(
        "0000FFE0-0000-1000-8000-00805F9B34FB"
    )
    val PREFERRED_NOTIFY_UUIDS = listOf(
        "0000FFF1-0000-1000-8000-00805F9B34FB",
        "FE400003-B5A3-F393-E0A9-E50E24DCCA9E",
        "0000FFE1-0000-1000-8000-00805F9B34FB"
    )
    val PREFERRED_WRITE_UUIDS = listOf(
        "0000FFF2-0000-1000-8000-00805F9B34FB",
        "FE400002-B5A3-F393-E0A9-E50E24DCCA9E",
        "0000FFE2-0000-1000-8000-00805F9B34FB",
        "0000FFE1-0000-1000-8000-00805F9B34FB"
    )

    const val LEGACY_FRAME_LENGTH = 32
    const val LEGACY_WARMUP_FRAME_COUNT = 3
    const val LEGACY_REALTIME_HEAD = 0xDF

    val CMD_REALTIME_V5 = byteArrayOf(0xFD.toByte(), 0x48, 0x55)
    val CMD_REALTIME_V6 = byteArrayOf(0xFD.toByte(), 0x48, 0x60)
    val CMD_REALTIME_AUSI = byteArrayOf(0xFD.toByte(), 0x48, 0x56)

    val A8_INIT_FRAME_STRING: String = APTA8Codec.buildFrame(listOf("02", "01", "22", "0A", "2A"))
    val A8_INIT_PACKET: ByteArray = A8_INIT_FRAME_STRING.toByteArray(Charsets.UTF_8)

    val KNOWN_NAME_KEYWORDS = listOf("APT", "ANPEI", "安沛")
    val EXCLUDED_NAME_KEYWORDS = listOf(
        "NINEBOT", "SEGWAY", "YUANQU", "FARDRIVER", "CONTROLDM",
        "LINGBO", "LBMC", "ANT@", "ANT-", "ANT_", "JK-", "JK_", "JBD", "DALY", "HBB", "LEDDMX"
    )
}

object APTLegacyCodec {
    fun u16LE(b: ByteArray, offset: Int): Int =
        (b[offset].toInt() and 0xFF) or ((b[offset + 1].toInt() and 0xFF) shl 8)

    fun sm16LE(b: ByteArray, offset: Int): Int {
        val v = u16LE(b, offset)
        return if ((v and 0x8000) != 0) -(v and 0x7FFF) else v
    }

    fun isPlausibleRealtimeFrame(f: ByteArray): Boolean {
        if (f.size != APTBLEConstants.LEGACY_FRAME_LENGTH) return false
        if ((f[0].toInt() and 0xFF) != APTBLEConstants.LEGACY_REALTIME_HEAD) return false
        val volts = u16LE(f, 2) * 0.01
        val amps = sm16LE(f, 4) * 0.1
        val rpm = sm16LE(f, 6)
        val mosTemp = (f[8].toInt() and 0xFF) - 10
        val motorTemp = (f[12].toInt() and 0xFF) * 2
        val gearRaw = f[30].toInt() and 0xFF
        return volts in 10.0..220.0 &&
            abs(amps) <= 1000.0 &&
            abs(rpm) <= 15_000 &&
            mosTemp in -40..160 &&
            motorTemp in 0..240 &&
            gearRaw in 0..10
    }
}

class APTLegacyFrameAccumulator(maxBufferBytes: Int = 1024) {
    private val maxBytes = max(128, maxBufferBytes)
    private var buffer = ByteArray(0)
    private var needsBoundaryConfirmation = false

    data class FeedResult(val frames: List<ByteArray>, val droppedBytes: Int)

    fun reset() {
        buffer = ByteArray(0)
        needsBoundaryConfirmation = false
    }

    fun feed(chunk: ByteArray): FeedResult {
        if (chunk.isEmpty()) return FeedResult(emptyList(), 0)
        buffer = buffer + chunk
        if (buffer.size > maxBytes) {
            buffer = buffer.copyOfRange(buffer.size - maxBytes, buffer.size)
            needsBoundaryConfirmation = true
        }

        val frames = ArrayList<ByteArray>()
        var dropped = 0
        var i = 0
        val frameLen = APTBLEConstants.LEGACY_FRAME_LENGTH

        while (buffer.size - i >= frameLen) {
            if ((buffer[i].toInt() and 0xFF) == APTBLEConstants.LEGACY_REALTIME_HEAD) {
                val cand = buffer.copyOfRange(i, i + frameLen)
                if (APTLegacyCodec.isPlausibleRealtimeFrame(cand)) {
                    if (needsBoundaryConfirmation) {
                        // Single chunk-size-invariant rule: require two consecutive plausible 0xDF frames
                        // (64 bytes) before confirming alignment after any dropped bytes.
                        if (buffer.size - i < frameLen * 2) {
                            break
                        }
                        val nextCand = buffer.copyOfRange(i + frameLen, i + frameLen * 2)
                        if (APTLegacyCodec.isPlausibleRealtimeFrame(nextCand)) {
                            needsBoundaryConfirmation = false
                            frames.add(cand)
                            i += frameLen
                            continue
                        }
                    } else {
                        frames.add(cand)
                        i += frameLen
                        continue
                    }
                }
            }
            needsBoundaryConfirmation = true
            dropped += 1
            i += 1
        }
        if (i > 0) {
            buffer = buffer.copyOfRange(i, buffer.size)
        }
        if (buffer.size < frameLen) {
            val firstSync = buffer.indexOfFirst { (it.toInt() and 0xFF) == APTBLEConstants.LEGACY_REALTIME_HEAD }
            if (firstSync > 0) {
                needsBoundaryConfirmation = true
                dropped += firstSync
                buffer = buffer.copyOfRange(firstSync, buffer.size)
            } else if (firstSync < 0 && buffer.isNotEmpty()) {
                needsBoundaryConfirmation = true
                dropped += buffer.size
                buffer = ByteArray(0)
            }
        }
        return FeedResult(frames, dropped)
    }
}

data class APTA8Frame(
    val payload: ByteArray,
    val isRealtime: Boolean
)

data class APTA8Layout(
    val offset: Int,
    val isLittleEndian: Boolean
)

data class APTA8RealtimeSample(
    val offset: Int,
    val isLittleEndian: Boolean,
    val voltageVolts: Double,
    val busCurrentAmps: Double,
    val rawRpm: Int,
    val mosfetTempC: Int,
    val motorTempC: Int,
    val phaseCurrentPeakAmps: Double,
    val throttleVoltageVolts: Double,
    val gear: Int?,
    val statusBits: Int,
    val faultBits: Int,
    val portBits: Int,
    val iqRefRaw: Int,
    val iqActRaw: Int,
    val idRefRaw: Int,
    val idActRaw: Int,
    val brakeActive: Boolean,
    val phaseCurrentAmps: Double
)

object APTA8Codec {
    fun checksum(bytes: ByteArray): Pair<Int, Int> {
        var sum = 0
        for (b in bytes) {
            sum += b.toInt() and 0xFF
        }
        val a = sum and 0xFF
        val b = (0xFF - a) and 0xFF
        return a to b
    }

    fun parseStrictHexByte(token: String): Int? {
        if (token.isEmpty() || token.length > 2) return null
        var value = 0
        for (ch in token) {
            val v = when (ch) {
                in '0'..'9' -> ch - '0'
                in 'A'..'F' -> ch - 'A' + 10
                in 'a'..'f' -> ch - 'a' + 10
                else -> return null
            }
            value = (value shl 4) or v
        }
        return value
    }

    fun buildFrame(fields: List<String>): String {
        val tokens = fields
            .flatMap { it.split(",") }
            .map { it.trim().uppercase(Locale.US) }
            .filter { it.isNotEmpty() }
        val bytes = ByteArray(tokens.size)
        tokens.forEachIndexed { idx, tok ->
            bytes[idx] = (parseStrictHexByte(tok) ?: 0).toByte()
        }
        val (a, b) = checksum(bytes)
        val out = ArrayList<String>(tokens.size + 3)
        out.add("A8")
        out.addAll(tokens)
        out.add(String.format(Locale.US, "%02X", a))
        out.add(String.format(Locale.US, "%02X", b))
        return out.joinToString(",")
    }

    fun parseFrame(rawLine: String): APTA8Frame? {
        val compact = rawLine.filter { !it.isWhitespace() }.uppercase(Locale.US)
        if (compact.isEmpty() || compact.startsWith(",") || compact.endsWith(",")) return null
        val tokens = compact.split(",")
        if (tokens.size < 5 || tokens[0] != "A8") return null

        val payloadLen = tokens.size - 3
        val payload = ByteArray(payloadLen)
        for (i in 0 until payloadLen) {
            val parsed = parseStrictHexByte(tokens[i + 1]) ?: return null
            payload[i] = parsed.toByte()
        }
        val sumA = parseStrictHexByte(tokens[tokens.size - 2]) ?: return null
        val sumB = parseStrictHexByte(tokens[tokens.size - 1]) ?: return null
        val (expA, expB) = checksum(payload)
        if (sumA != expA || sumB != expB) return null

        var isRealtime = false
        for (i in 0 until payload.size - 1) {
            if ((payload[i].toInt() and 0xFF) == 0x24 && (payload[i + 1].toInt() and 0xFF) == 0x01) {
                isRealtime = true
                break
            }
        }
        return APTA8Frame(payload, isRealtime)
    }

    fun parseRealtimePayload(
        b: ByteArray,
        confirmedLayout: APTA8Layout? = null
    ): APTA8RealtimeSample? {
        if (b.size < 12) return null

        if (confirmedLayout != null) {
            if (confirmedLayout.offset < 0 || confirmedLayout.offset + 12 > b.size) return null
            return decodeCandidate(b, confirmedLayout.offset, confirmedLayout.isLittleEndian)
        }

        var markerEnd: Int? = null
        for (i in 0 until b.size - 1) {
            if ((b[i].toInt() and 0xFF) == 0x24 && (b[i + 1].toInt() and 0xFF) == 0x01) {
                markerEnd = i + 2
                break
            }
        }

        // Collect all physically valid (offset, endian) candidates without soft heuristic guessing.
        // Require a UNIQUE surviving candidate in the primary domain (post-marker full 27-byte frames)
        // so neither byte order nor offset is ever guessed when multiple layouts fit the frame.
        val allCandidates = ArrayList<APTA8RealtimeSample>()
        for (off in 0..(b.size - 12)) {
            for (le in booleanArrayOf(false, true)) {
                decodeCandidate(b, off, le)?.let { allCandidates.add(it) }
            }
        }
        if (allCandidates.isEmpty()) return null

        val domain = if (markerEnd != null) {
            val postMarkerFull = allCandidates.filter { it.offset >= markerEnd && (it.offset + 27 <= b.size) }
            if (postMarkerFull.isNotEmpty()) {
                postMarkerFull
            } else {
                val postMarker = allCandidates.filter { it.offset >= markerEnd }
                postMarker.ifEmpty { allCandidates }
            }
        } else {
            val fullOnly = allCandidates.filter { it.offset + 27 <= b.size }
            fullOnly.ifEmpty { allCandidates }
        }

        return if (domain.size == 1) domain[0] else null
    }

    private fun decodeCandidate(b: ByteArray, off: Int, le: Boolean): APTA8RealtimeSample? {
        val voltage = rd16(b, off, le) / 10.0
        val busCurrent = rdS16(b, off + 2, le) / 10.0
        val rpm = rdS16(b, off + 4, le)
        val mosT = (b[off + 6].toInt() and 0xFF) - 55
        val motT = (b[off + 7].toInt() and 0xFF) - 55
        val peak = rd16(b, off + 8, le) / 10.0
        val thrV = rd16(b, off + 10, le) / 100.0

        if (voltage !in 10.0..320.0 ||
            busCurrent !in -100.0..1000.0 ||
            rpm !in -8000..8000 ||
            mosT !in -45..165 ||
            motT !in -45..200 ||
            peak !in 0.0..3200.0 ||
            thrV !in 0.0..6.5
        ) {
            return null
        }

        val hasEnd: (Int) -> Boolean = { end -> end <= b.size }
        val gearByte = if (hasEnd(off + 13)) (b[off + 12].toInt() and 0xFF) else null
        val statusBits = if (hasEnd(off + 15)) rd16(b, off + 13, le) else 0
        val faultBits = if (hasEnd(off + 17)) rd16(b, off + 15, le) else 0
        val portBits = if (hasEnd(off + 19)) rd16(b, off + 17, le) else 0
        val iqRefRaw = if (hasEnd(off + 21)) rdS16(b, off + 19, le) else 0
        val iqActRaw = if (hasEnd(off + 23)) rdS16(b, off + 21, le) else 0
        val idRefRaw = if (hasEnd(off + 25)) rdS16(b, off + 23, le) else 0
        val idActRaw = if (hasEnd(off + 27)) rdS16(b, off + 25, le) else 0
        val brake = ((statusBits and (1 shl 4)) != 0) ||
            ((portBits and (1 shl 5)) != 0) ||
            ((portBits and (1 shl 6)) != 0)
        val phaseAmps = if (peak > 0.0) peak else (abs(iqActRaw) / 10.0)
        // Hard FOC physical guard: battery bus current cannot wildly exceed phase current
        if (phaseAmps > 0.0 && abs(busCurrent) > phaseAmps * 2.0 + 20.0) {
            return null
        }
        if (phaseAmps == 0.0 && hasEnd(off + 23) && abs(busCurrent) > 40.0) {
            return null
        }

        return APTA8RealtimeSample(
            offset = off,
            isLittleEndian = le,
            voltageVolts = voltage,
            busCurrentAmps = busCurrent,
            rawRpm = rpm,
            mosfetTempC = mosT,
            motorTempC = motT,
            phaseCurrentPeakAmps = peak,
            throttleVoltageVolts = thrV,
            gear = gearByte?.let { it and 0x0F },
            statusBits = statusBits,
            faultBits = faultBits,
            portBits = portBits,
            iqRefRaw = iqRefRaw,
            iqActRaw = iqActRaw,
            idRefRaw = idRefRaw,
            idActRaw = idActRaw,
            brakeActive = brake,
            phaseCurrentAmps = phaseAmps
        )
    }

    private fun rd16(b: ByteArray, i: Int, le: Boolean): Int {
        val b0 = b[i].toInt() and 0xFF
        val b1 = b[i + 1].toInt() and 0xFF
        return if (le) (b0 or (b1 shl 8)) else ((b0 shl 8) or b1)
    }

    private fun rdS16(b: ByteArray, i: Int, le: Boolean): Int =
        rd16(b, i, le).toShort().toInt()
}

class APTA8FrameAccumulator(maxBufferChars: Int = 4096) {
    private val maxBytes = max(256, maxBufferChars)
    private val buffer = ArrayList<Byte>()

    data class FeedResult(val frames: List<APTA8Frame>, val droppedBytes: Int)

    fun reset() {
        buffer.clear()
    }

    fun feed(chunk: ByteArray): FeedResult {
        if (chunk.isEmpty()) return FeedResult(emptyList(), 0)
        var dropped = 0
        for (rawByte in chunk) {
            val raw = rawByte.toInt() and 0xFF
            when {
                (raw in 48..57) || (raw in 65..70) || raw == 44 -> buffer.add(raw.toByte())
                raw in 97..102 -> buffer.add((raw - 32).toByte())
                raw == 10 || raw == 13 -> {
                    if (buffer.isEmpty() || buffer.last() != 10.toByte()) {
                        buffer.add(10.toByte())
                    }
                }
                else -> dropped += 1
            }
        }
        if (buffer.size > maxBytes) {
            val excess = buffer.size - maxBytes
            buffer.subList(0, excess).clear()
            dropped += excess
        }

        val frames = ArrayList<APTA8Frame>()

        while (true) {
            val nlIdx = buffer.indexOf(10.toByte())
            if (nlIdx < 0) break
            val lineBytes = ByteArray(nlIdx) { buffer[it] }
            buffer.subList(0, nlIdx + 1).clear()
            if (lineBytes.isEmpty()) continue
            val (lineFrames, lineDropped) = extractFromTerminatedLine(lineBytes)
            frames.addAll(lineFrames)
            dropped += lineDropped
        }

        if (buffer.isNotEmpty()) {
            val tailBytes = ByteArray(buffer.size) { buffer[it] }
            val (tailFrames, consumed, tailDropped) = extractClosedPrefixesFromTail(tailBytes)
            if (tailFrames.isNotEmpty() || consumed > 0) {
                frames.addAll(tailFrames)
                dropped += tailDropped
                if (consumed > 0) {
                    buffer.subList(0, min(consumed, buffer.size)).clear()
                }
            }
        }

        return FeedResult(frames, dropped)
    }

    private fun findAllA8HeaderOffsets(bytes: ByteArray): List<Int> {
        if (bytes.size < 3) return emptyList()
        val out = ArrayList<Int>()
        var i = 0
        while (i <= bytes.size - 3) {
            if (bytes[i] == 65.toByte() && bytes[i + 1] == 56.toByte() && bytes[i + 2] == 44.toByte()) {
                out.add(i)
                i += 3
            } else {
                i += 1
            }
        }
        return out
    }

    private fun extractFromTerminatedLine(bytes: ByteArray): Pair<List<APTA8Frame>, Int> {
        val headers = findAllA8HeaderOffsets(bytes)
        if (headers.isEmpty()) return emptyList<APTA8Frame>() to bytes.size

        val frames = ArrayList<APTA8Frame>()
        var dropped = headers[0]
        var hIdx = 0

        while (hIdx < headers.size) {
            val start = headers[hIdx]
            val fullSlice = String(bytes, start, bytes.size - start, Charsets.UTF_8)
            val fullParsed = APTA8Codec.parseFrame(fullSlice)
            if (fullParsed != null) {
                frames.add(fullParsed)
                return frames to dropped
            }

            var matchedNextIdx: Int? = null
            for (nextIdx in (hIdx + 1) until headers.size) {
                val end = headers[nextIdx]
                val slice = String(bytes, start, end - start, Charsets.UTF_8)
                val parsed = APTA8Codec.parseFrame(slice)
                if (parsed != null) {
                    frames.add(parsed)
                    matchedNextIdx = nextIdx
                    break
                }
            }

            if (matchedNextIdx != null) {
                hIdx = matchedNextIdx
            } else if (hIdx + 1 < headers.size) {
                dropped += headers[hIdx + 1] - start
                hIdx += 1
            } else {
                dropped += bytes.size - start
                break
            }
        }
        return frames to dropped
    }

    private data class TailResult(val frames: List<APTA8Frame>, val consumed: Int, val dropped: Int)

    private fun extractClosedPrefixesFromTail(bytes: ByteArray): TailResult {
        val headers = findAllA8HeaderOffsets(bytes)
        if (headers.isEmpty()) {
            if (bytes.size >= 2 && bytes[bytes.size - 2] == 65.toByte() && bytes[bytes.size - 1] == 56.toByte()) {
                val drop = bytes.size - 2
                return TailResult(emptyList(), drop, drop)
            }
            if (bytes.last() == 65.toByte()) {
                val drop = bytes.size - 1
                return TailResult(emptyList(), drop, drop)
            }
            return TailResult(emptyList(), bytes.size, bytes.size)
        }

        val frames = ArrayList<APTA8Frame>()
        var consumed = headers[0]
        var dropped = headers[0]
        var hIdx = 0

        while (hIdx + 1 < headers.size) {
            val start = headers[hIdx]
            var matchedNextIdx: Int? = null
            for (nextIdx in (hIdx + 1) until headers.size) {
                val end = headers[nextIdx]
                if (end > start && bytes[end - 1] == 44.toByte()) continue
                val slice = String(bytes, start, end - start, Charsets.UTF_8)
                val parsed = APTA8Codec.parseFrame(slice)
                if (parsed != null) {
                    frames.add(parsed)
                    matchedNextIdx = nextIdx
                    break
                }
            }
            if (matchedNextIdx != null) {
                consumed = headers[matchedNextIdx]
                hIdx = matchedNextIdx
                continue
            }

            // Resync past a truncated/corrupt prefix once a later `A8,` cleanly closes at a verified boundary
            var recStartIdx = -1
            var recEndIdx = -1
            var recFrame: APTA8Frame? = null
            if (hIdx + 2 < headers.size) {
                outer@ for (candStartIdx in (hIdx + 1) until (headers.size - 1)) {
                    val candStart = headers[candStartIdx]
                    for (candEndIdx in (candStartIdx + 1) until headers.size) {
                        val candEnd = headers[candEndIdx]
                        if (candEnd > candStart && bytes[candEnd - 1] == 44.toByte()) continue
                        val slice = String(bytes, candStart, candEnd - candStart, Charsets.UTF_8)
                        val parsed = APTA8Codec.parseFrame(slice)
                        if (parsed != null) {
                            recStartIdx = candStartIdx
                            recEndIdx = candEndIdx
                            recFrame = parsed
                            break@outer
                        }
                    }
                }
            }
            if (recFrame != null) {
                dropped += headers[recStartIdx] - start
                frames.add(recFrame)
                consumed = headers[recEndIdx]
                hIdx = recEndIdx
            } else {
                break
            }
        }
        return TailResult(frames, consumed, dropped)
    }
}

class APTControllerDriver(
    override val kind: ExternalControllerKind = ExternalControllerKind.APT_LEGACY
) : ExternalControllerDriver {
    private data class BinaryPollTier(
        val command: ByteArray,
        val intervalSec: Double,
        val label: String
    )

    companion object {
        val BLE_PROFILE = ControllerBLEProfile(
            preferredServiceUUIDs = APTBLEConstants.PREFERRED_SERVICE_UUIDS,
            fallbackServiceUUIDs = APTBLEConstants.FALLBACK_SERVICE_UUIDS,
            preferredNotifyUUIDs = APTBLEConstants.PREFERRED_NOTIFY_UUIDS,
            preferredWriteUUIDs = APTBLEConstants.PREFERRED_WRITE_UUIDS,
            nameHintPrefixes = APTBLEConstants.KNOWN_NAME_KEYWORDS,
            skipMtuRequest = true,
            usesRandomAddressPerBoot = true,
            allowAnyNotifyCharacteristicFallback = true
        )

        private fun alphanumericTokens(upper: String): List<String> {
            val out = ArrayList<String>()
            val cur = StringBuilder()
            for (ch in upper) {
                if (ch in '0'..'9' || ch in 'A'..'Z') {
                    cur.append(ch)
                } else if (cur.isNotEmpty()) {
                    out.add(cur.toString())
                    cur.setLength(0)
                }
            }
            if (cur.isNotEmpty()) out.add(cur.toString())
            return out
        }

        fun looksLikeAPTBrand(deviceName: String): Boolean {
            val upper = deviceName.trim().uppercase(Locale.US)
            if (upper.isEmpty()) return false
            if (APTBLEConstants.EXCLUDED_NAME_KEYWORDS.any { upper.contains(it) }) return false
            if (upper.contains("ANPEI") || upper.contains("安沛")) return true
            for (tok in alphanumericTokens(upper)) {
                if (tok == "APT") return true
                if (tok.startsWith("APT") && !tok.startsWith("APTER") && !tok.startsWith("APTOR")) return true
            }
            return false
        }

        fun explicitVariant(deviceName: String): ExternalControllerKind? {
            if (!looksLikeAPTBrand(deviceName)) return null
            val upper = deviceName.trim().uppercase(Locale.US)
            val tokens = alphanumericTokens(upper)
            if (tokens.contains("AUSI") || tokens.contains("APTAUSI")) return ExternalControllerKind.APT_AUSI
            if (tokens.contains("A8") || tokens.contains("APTA8") || tokens.contains("NEW") || upper.contains("新版")) {
                return ExternalControllerKind.APT_A8
            }
            return null
        }

        fun hasExplicitVariantHint(deviceName: String): Boolean =
            explicitVariant(deviceName) != null

        fun computeSpeed(rawRpm: Int, config: ExternalControllerConfig): Pair<Double, Double> {
            val motorRpm = abs(rawRpm).toDouble()
            val wheelRpm = motorRpm / max(0.2, config.gearRatio)
            val speedKmh = (wheelRpm * config.wheelCircumferenceMeters * 60.0 / 1000.0) * config.speedCalibrationFactor
            return motorRpm to max(0.0, speedKmh)
        }

        private const val AUTO_A8_WINDOW_SEC = 3.0
        private const val BINARY_TIER_WINDOW_SEC = 1.8
    }

    override val bleProfile: ControllerBLEProfile = BLE_PROFILE
    override val preferredTickIntervalSec: Double
        get() = if (kind == ExternalControllerKind.APT_A8) 0.25 else 0.02
    override val supportsWriteModeAutoFlip: Boolean = true
    override val minimumWriteModeProbeSec: Double
        get() = if (kind == ExternalControllerKind.APT_AUTO) {
            AUTO_A8_WINDOW_SEC + binaryTiers.size * BINARY_TIER_WINDOW_SEC + 0.5
        } else {
            0.0
        }
    override val extraHandshakeGraceSec: Double
        get() = when (kind) {
            ExternalControllerKind.APT_AUTO -> 2.0 * minimumWriteModeProbeSec
            ExternalControllerKind.APT_A8 -> 1.5
            ExternalControllerKind.APT_LEGACY -> 3.5
            ExternalControllerKind.APT_AUSI -> 4.5
            else -> 2.5
        }

    private val legacyAccumulator = APTLegacyFrameAccumulator()
    private val a8Accumulator = APTA8FrameAccumulator()
    private val binaryTiers: List<BinaryPollTier> = run {
        val legacyV5 = BinaryPollTier(APTBLEConstants.CMD_REALTIME_V5, 0.10, "APT 旧版(FD4855)")
        val legacyV6 = BinaryPollTier(APTBLEConstants.CMD_REALTIME_V6, 0.12, "APT 旧版(FD4860)")
        val ausi = BinaryPollTier(APTBLEConstants.CMD_REALTIME_AUSI, 0.10, "APT AUSI(FD4856)")
        when (kind) {
            ExternalControllerKind.APT_AUTO -> listOf(legacyV5, legacyV6, ausi)
            ExternalControllerKind.APT_AUSI -> listOf(ausi, legacyV5, legacyV6)
            else -> listOf(legacyV5, legacyV6)
        }
    }
    private var autoTryingA8 = true
    private val usesA8: Boolean
        get() = kind == ExternalControllerKind.APT_A8 || (kind == ExternalControllerKind.APT_AUTO && autoTryingA8)

    private var activeTierIndex = 0
    private var tierStartedUptimeSec = 0.0
    private var tierLocked = false
    private var warmupFramesRemaining = APTBLEConstants.LEGACY_WARMUP_FRAME_COUNT
    private var confirmedA8Layout: APTA8Layout? = null
    private var confirmedA8FrameCount = 0
    private var consecutiveA8LayoutMisses = 0
    private var a8InitRetried = false
    private var lastDetectedLabel: String? = null

    override fun reset() {
        autoTryingA8 = true
        legacyAccumulator.reset()
        a8Accumulator.reset()
        activeTierIndex = 0
        tierStartedUptimeSec = 0.0
        tierLocked = false
        warmupFramesRemaining = APTBLEConstants.LEGACY_WARMUP_FRAME_COUNT
        confirmedA8Layout = null
        confirmedA8FrameCount = 0
        consecutiveA8LayoutMisses = 0
        a8InitRetried = false
        lastDetectedLabel = null
    }

    override fun onWriteModeFlipped(uptimeSec: Double) {
        if (kind == ExternalControllerKind.APT_AUTO) reset()
        tierStartedUptimeSec = uptimeSec
        a8InitRetried = false
    }

    override fun matchesDiscoveredDevice(device: BLEDiscoveredDevice): Boolean {
        if (device.advertisesNUS || device.looksLikeNinebotSN) return false
        if (!looksLikeAPTBrand(device.name)) return false
        val explicit = explicitVariant(device.name)
        return when (kind) {
            ExternalControllerKind.APT_AUTO -> true
            ExternalControllerKind.APT_AUSI -> explicit == ExternalControllerKind.APT_AUSI
            ExternalControllerKind.APT_A8 -> explicit == ExternalControllerKind.APT_A8
            ExternalControllerKind.APT_LEGACY -> explicit == null
            else -> false
        }
    }

    override fun recomputeDerivedMetrics(
        current: ExternalControllerTelemetry,
        config: ExternalControllerConfig
    ): ExternalControllerTelemetry {
        var t = current
        t.rawRpm?.let { raw ->
            val (rpm, kmh) = computeSpeed(raw, config)
            t = t.copy(motorRpm = rpm, speedKmh = kmh)
        }
        val v = t.packVoltageVolts
        val a = t.lineCurrentAmps
        if (v != null && a != null) {
            val watts = v * a
            t = t.copy(
                powerWatts = watts,
                peakPowerWatts = max(t.peakPowerWatts, watts),
                peakRegenWatts = min(t.peakRegenWatts, watts)
            )
        }
        return t
    }

    override fun initialReadOnlyFrames(config: ExternalControllerConfig): List<ControllerOutboundFrame> {
        if (usesA8) {
            return listOf(ControllerOutboundFrame(APTBLEConstants.A8_INIT_PACKET, delayAfterMs = 120))
        }
        return listOf(ControllerOutboundFrame(binaryTiers[activeTierIndex].command, delayAfterMs = 0))
    }

    override fun makeReadOnlyKeepaliveIfNeeded(
        uptimeSec: Double,
        connectedAtUptimeSec: Double,
        lastValidFrameUptimeSec: Double?,
        lastKeepaliveUptimeSec: Double?
    ): ByteArray? {
        if (usesA8) return null
        val tier = binaryTiers[activeTierIndex]
        if (lastKeepaliveUptimeSec != null && (uptimeSec - lastKeepaliveUptimeSec) < (tier.intervalSec - 0.015)) {
            return null
        }
        return tier.command
    }

    override fun nextReadOnlyFrames(
        uptimeSec: Double,
        connectedAtUptimeSec: Double,
        lastValidFrameUptimeSec: Double?,
        lastWriteUptimeSec: Double?,
        currentTelemetry: ExternalControllerTelemetry,
        config: ExternalControllerConfig
    ): ControllerTickPlan {
        if (tierStartedUptimeSec == 0.0) {
            tierStartedUptimeSec = if (connectedAtUptimeSec > 0.0) connectedAtUptimeSec else uptimeSec
        }
        val elapsed = uptimeSec - tierStartedUptimeSec

        if (usesA8) {
            if (kind == ExternalControllerKind.APT_AUTO &&
                !tierLocked &&
                lastValidFrameUptimeSec == null &&
                elapsed >= AUTO_A8_WINDOW_SEC
            ) {
                autoTryingA8 = false
                tierStartedUptimeSec = uptimeSec
                return ControllerTickPlan(
                    frames = initialReadOnlyFrames(config),
                    diagnosticMessage = "APT A8 未收到车速，开始尝试二进制实时协议"
                )
            }
            if (lastValidFrameUptimeSec == null &&
                !a8InitRetried &&
                connectedAtUptimeSec > 0.0 &&
                !tierLocked &&
                elapsed >= 2.0
            ) {
                a8InitRetried = true
                return ControllerTickPlan(
                    frames = listOf(ControllerOutboundFrame(APTBLEConstants.A8_INIT_PACKET, delayAfterMs = 120)),
                    diagnosticMessage = "APT 新版暂未收到主动推送，重发 A8 初始化查询帧…"
                )
            }
            return ControllerTickPlan.NONE
        }

        if (!tierLocked && lastValidFrameUptimeSec == null && binaryTiers.size > 1) {
            if (elapsed >= BINARY_TIER_WINDOW_SEC) {
                activeTierIndex = (activeTierIndex + 1) % binaryTiers.size
                tierStartedUptimeSec = uptimeSec
                if (kind == ExternalControllerKind.APT_AUTO) {
                    legacyAccumulator.reset()
                    warmupFramesRemaining = APTBLEConstants.LEGACY_WARMUP_FRAME_COUNT
                }
                val nextTier = binaryTiers[activeTierIndex]
                return ControllerTickPlan(
                    frames = listOf(ControllerOutboundFrame(nextTier.command, delayAfterMs = 0)),
                    diagnosticMessage = "APT 1.8s 无有效实时帧，自动切换查询档位：${nextTier.label}"
                )
            }
        }

        val tier = binaryTiers[activeTierIndex]
        if (lastWriteUptimeSec != null && (uptimeSec - lastWriteUptimeSec) < (tier.intervalSec - 0.005)) {
            return ControllerTickPlan.NONE
        }
        return ControllerTickPlan(frames = listOf(ControllerOutboundFrame(tier.command)))
    }

    override fun ingestNotification(
        chunk: ByteArray,
        current: ExternalControllerTelemetry,
        config: ExternalControllerConfig,
        nowMs: Long,
        uptimeSec: Double
    ): ControllerDecodeResult {
        if (usesA8 || (kind == ExternalControllerKind.APT_AUTO && !tierLocked)) {
            val result = ingestA8(chunk, current, config, nowMs, uptimeSec)
            if (result.speedUpdated) {
                autoTryingA8 = true
                tierLocked = true
            }
            if (usesA8) return result
        }
        return ingestLegacyBinary(chunk, current, config, nowMs, uptimeSec)
    }

    private fun ingestA8(
        chunk: ByteArray,
        current: ExternalControllerTelemetry,
        config: ExternalControllerConfig,
        nowMs: Long,
        uptimeSec: Double
    ): ControllerDecodeResult {
        val fed = a8Accumulator.feed(chunk)
        if (fed.frames.isEmpty()) {
            return ControllerDecodeResult(telemetry = current, validFrames = 0, droppedBytes = fed.droppedBytes)
        }

        val label = "APT 新版(A8 CSV)"
        var t = current
        var validCount = 0
        var speedUpdated = false
        var telUpdated = false

        for (frame in fed.frames) {
            validCount += 1
            if (!frame.isRealtime) continue
            val locked = confirmedA8Layout
            val sample: APTA8RealtimeSample? = if (locked != null) {
                val direct = APTA8Codec.parseRealtimePayload(frame.payload, locked)
                if (direct != null) {
                    consecutiveA8LayoutMisses = 0
                    confirmedA8FrameCount += 1
                    direct
                } else {
                    val recovered = APTA8Codec.parseRealtimePayload(frame.payload, null)
                    if (recovered != null) {
                        consecutiveA8LayoutMisses += 1
                        if (consecutiveA8LayoutMisses >= 2 || confirmedA8FrameCount <= 1) {
                            confirmedA8Layout = APTA8Layout(recovered.offset, recovered.isLittleEndian)
                            confirmedA8FrameCount = 1
                            consecutiveA8LayoutMisses = 0
                            recovered
                        } else {
                            null
                        }
                    } else {
                        consecutiveA8LayoutMisses += 1
                        if (consecutiveA8LayoutMisses >= 3) {
                            confirmedA8Layout = null
                            confirmedA8FrameCount = 0
                            consecutiveA8LayoutMisses = 0
                        }
                        null
                    }
                }
            } else {
                val discovered = APTA8Codec.parseRealtimePayload(frame.payload, null)
                if (discovered != null) {
                    confirmedA8Layout = APTA8Layout(discovered.offset, discovered.isLittleEndian)
                    confirmedA8FrameCount = 1
                    consecutiveA8LayoutMisses = 0
                }
                discovered
            }
            if (sample == null) continue
            val watts = sample.voltageVolts * sample.busCurrentAmps
            val (rpm, kmh) = computeSpeed(sample.rawRpm, config)

            t = t.copy(
                packVoltageVolts = sample.voltageVolts,
                lineCurrentAmps = sample.busCurrentAmps,
                powerWatts = watts,
                peakPowerWatts = max(t.peakPowerWatts, watts),
                peakRegenWatts = min(t.peakRegenWatts, watts),
                rawRpm = sample.rawRpm,
                motorRpm = rpm,
                speedKmh = kmh,
                lastSpeedUpdatedMs = nowMs,
                lastSpeedUpdatedUptimeSec = uptimeSec,
                controllerTempC = sample.mosfetTempC,
                motorTempC = sample.motorTempC,
                phaseACurrentAmps = sample.phaseCurrentAmps,
                gear = sample.gear ?: t.gear,
                brakeActive = sample.brakeActive,
                faultFlags = sample.faultBits and 0x07FF,
                lastUpdatedMs = nowMs,
                detectedProtocolLabel = label
            )
            speedUpdated = true
            telUpdated = true
        }

        var diagMsg: String? = null
        if (telUpdated && lastDetectedLabel != label) {
            lastDetectedLabel = label
            diagMsg = "APT 协议识别为：$label"
        }

        return ControllerDecodeResult(
            telemetry = t,
            validFrames = validCount,
            droppedBytes = fed.droppedBytes,
            speedUpdated = speedUpdated,
            telemetryUpdated = telUpdated,
            autoParamsUpdated = false,
            protocolLabel = if (telUpdated) label else null,
            diagnosticMessage = diagMsg
        )
    }

    private fun ingestLegacyBinary(
        chunk: ByteArray,
        current: ExternalControllerTelemetry,
        config: ExternalControllerConfig,
        nowMs: Long,
        uptimeSec: Double
    ): ControllerDecodeResult {
        val fed = legacyAccumulator.feed(chunk)
        if (fed.frames.isEmpty()) {
            return ControllerDecodeResult(telemetry = current, validFrames = 0, droppedBytes = fed.droppedBytes)
        }

        val tierLabel = binaryTiers[activeTierIndex].label
        var t = current
        var validCount = 0
        var speedUpdated = false
        var telUpdated = false

        for (f in fed.frames) {
            validCount += 1
            if (warmupFramesRemaining > 0) {
                warmupFramesRemaining -= 1
                continue
            }

            tierLocked = true
            val volts = APTLegacyCodec.u16LE(f, 2) * 0.01
            val amps = APTLegacyCodec.sm16LE(f, 4) * 0.1
            val rawRpm = APTLegacyCodec.sm16LE(f, 6)
            val mosTemp = (f[8].toInt() and 0xFF) - 10
            val motorTemp = (f[12].toInt() and 0xFF) * 2
            val brakeActive = ((f[9].toInt() and 0x08) != 0) || ((f[17].toInt() and 0x06) != 0)
            val nowError = APTLegacyCodec.u16LE(f, 19)
            val iqAct = APTLegacyCodec.sm16LE(f, 21)
            val gear = (f[30].toInt() and 0xFF) - 2

            val watts = volts * amps
            val (rpm, kmh) = computeSpeed(rawRpm, config)

            t = t.copy(
                packVoltageVolts = volts,
                lineCurrentAmps = amps,
                powerWatts = watts,
                peakPowerWatts = max(t.peakPowerWatts, watts),
                peakRegenWatts = min(t.peakRegenWatts, watts),
                rawRpm = rawRpm,
                motorRpm = rpm,
                speedKmh = kmh,
                lastSpeedUpdatedMs = nowMs,
                lastSpeedUpdatedUptimeSec = uptimeSec,
                controllerTempC = mosTemp,
                motorTempC = motorTemp,
                brakeActive = brakeActive,
                faultFlags = nowError,
                phaseACurrentAmps = abs(iqAct).toDouble(),
                gear = gear,
                lastUpdatedMs = nowMs,
                detectedProtocolLabel = tierLabel
            )
            speedUpdated = true
            telUpdated = true
        }

        var diagMsg: String? = null
        if (telUpdated && lastDetectedLabel != tierLabel) {
            lastDetectedLabel = tierLabel
            diagMsg = "APT 协议已锁定：$tierLabel"
        }

        return ControllerDecodeResult(
            telemetry = t,
            validFrames = validCount,
            droppedBytes = fed.droppedBytes,
            speedUpdated = speedUpdated,
            telemetryUpdated = telUpdated,
            autoParamsUpdated = false,
            protocolLabel = if (telUpdated) tierLabel else null,
            diagnosticMessage = diagMsg
        )
    }
}

object MockAPTFrameBuilder {
    fun buildLegacyRealtimeFrame(
        head: Int = 0xDF,
        voltageVolts: Double,
        busCurrentAmps: Double,
        rpm: Int,
        mosTempC: Int,
        motorTempC: Int,
        brakeInControl: Boolean = false,
        brakeInIO: Boolean = false,
        nowError: Int = 0,
        iqAct: Int = 0,
        gear: Int = 2
    ): ByteArray {
        val f = ByteArray(32)
        f[0] = (head and 0xFF).toByte()
        val vRaw = (voltageVolts * 100.0).roundToInt().coerceIn(0, 65535)
        f[2] = (vRaw and 0xFF).toByte(); f[3] = ((vRaw shr 8) and 0xFF).toByte()
        val aRaw = encodeSM16((busCurrentAmps * 10.0).roundToInt())
        f[4] = (aRaw and 0xFF).toByte(); f[5] = ((aRaw shr 8) and 0xFF).toByte()
        val rRaw = encodeSM16(rpm)
        f[6] = (rRaw and 0xFF).toByte(); f[7] = ((rRaw shr 8) and 0xFF).toByte()
        f[8] = (mosTempC + 10).coerceIn(0, 255).toByte()
        if (brakeInControl) f[9] = (f[9].toInt() or 0x08).toByte()
        f[12] = (motorTempC / 2).coerceIn(0, 255).toByte()
        if (brakeInIO) f[17] = (f[17].toInt() or 0x04).toByte()
        f[19] = (nowError and 0xFF).toByte(); f[20] = ((nowError shr 8) and 0xFF).toByte()
        val iqRaw = encodeSM16(iqAct)
        f[21] = (iqRaw and 0xFF).toByte(); f[22] = ((iqRaw shr 8) and 0xFF).toByte()
        f[30] = (gear + 2).coerceIn(0, 10).toByte()
        return f
    }

    fun buildA8RealtimeFrame(
        prefixBytes: ByteArray = byteArrayOf(0x24, 0x01),
        littleEndian: Boolean = false,
        voltageVolts: Double,
        busCurrentAmps: Double,
        rpm: Int,
        mosTempC: Int,
        motorTempC: Int,
        phasePeakAmps: Double,
        throttleVolts: Double = 1.25,
        gear: Int = 2,
        statusBits: Int = 0,
        faultBits: Int = 0,
        portBits: Int = 0,
        iqRefRaw: Int = 0,
        iqActRaw: Int = 0,
        idRefRaw: Int = 0,
        idActRaw: Int = 0,
        appendNewline: Boolean = true
    ): ByteArray {
        val bytes = ArrayList<Byte>(prefixBytes.size + 27)
        prefixBytes.forEach { bytes.add(it) }
        fun put16(v: Int) {
            if (littleEndian) {
                bytes.add((v and 0xFF).toByte())
                bytes.add(((v shr 8) and 0xFF).toByte())
            } else {
                bytes.add(((v shr 8) and 0xFF).toByte())
                bytes.add((v and 0xFF).toByte())
            }
        }
        put16((voltageVolts * 10.0).roundToInt().coerceIn(0, 65535))
        put16((busCurrentAmps * 10.0).roundToInt().coerceIn(-32768, 32767))
        put16(rpm.coerceIn(-32768, 32767))
        bytes.add((mosTempC + 55).coerceIn(0, 255).toByte())
        bytes.add((motorTempC + 55).coerceIn(0, 255).toByte())
        put16((phasePeakAmps * 10.0).roundToInt().coerceIn(0, 65535))
        put16((throttleVolts * 100.0).roundToInt().coerceIn(0, 65535))
        bytes.add((gear and 0x0F).toByte())
        put16(statusBits)
        put16(faultBits)
        put16(portBits)
        put16(iqRefRaw)
        put16(iqActRaw)
        put16(idRefRaw)
        put16(idActRaw)

        val tokens = bytes.map { String.format(Locale.US, "%02X", it.toInt() and 0xFF) }
        val line = APTA8Codec.buildFrame(tokens) + if (appendNewline) "\r\n" else ""
        return line.toByteArray(Charsets.UTF_8)
    }

    private fun encodeSM16(value: Int): Int {
        val mag = min(0x7FFF, abs(value))
        return if (value < 0) (0x8000 or mag) else mag
    }
}
