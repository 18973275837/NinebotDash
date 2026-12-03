// Copyright (c) 2026 Fancy (zyfzsi) <https://github.com/zyfzsi/NinebotDash>
// SPDX-License-Identifier: GPL-3.0-only
// Licensed under the GNU General Public License v3.0 with additional terms under Section 7 (see NOTICE).

package com.zyfzsi.ninebotdash.core.ble

import java.util.Locale

/** User-supplied Ninebot BLE V2 credentials persisted securely in Android Keystore (never hardcoded). */
data class NinebotBLECredentials(
    val sn: String,
    val bleKeyHex: String,
    val protocolKind: NinebotBLEProtocolKind = NinebotBLEProtocolKind.V2_AUTH,
    val preferredDeviceAddress: String? = null,
    val preferredDeviceName: String? = null,
    val advertisedSNLength: Int? = null
) {
    val normalizedSN: String get() = sn.trim().uppercase(Locale.US)
    val normalizedBLEKeyHex: String get() = bleKeyHex.trim().lowercase(Locale.US)

    /** Exact BLE broadcast name used for `0x5B PRE_COMM` key derivation (falls back to `normalizedSN`). */
    val effectiveBLEName: String
        get() = preferredDeviceName?.trim()?.takeIf { it.isNotEmpty() } ?: normalizedSN

    val snData: ByteArray?
        get() = normalizedSN.takeIf { it.isNotEmpty() }?.toByteArray(Charsets.US_ASCII)

    val bleKeyData: ByteArray?
        get() = NinebotHex.decodeOrNull(normalizedBLEKeyHex)

    val isConfigured: Boolean
        get() {
            val keyLen = bleKeyData?.size ?: 0
            return normalizedSN.length >= 4 && (keyLen == 16 || keyLen == 32)
        }

    val maskedBLEKey: String
        get() {
            val h = normalizedBLEKeyHex
            return if (h.length >= 8) "${h.take(4)}****${h.takeLast(4)}" else "****"
        }

    fun authorizationStatusSummary(): String = if (isConfigured) "已配置" else "未配置"
}

data class ParsedBLEKeyPayload(
    val bleKeyHex: String
)

sealed class NinebotBLEConfigException(message: String) : Exception(message) {
    class EmptyInput : NinebotBLEConfigException("请输入 32 位或 64 位十六进制离线凭证")
    class InvalidHexKey : NinebotBLEConfigException("离线凭证必须是 32 位或 64 位十六进制字符")
    class InvalidSN : NinebotBLEConfigException("车辆 SN 格式无效，请输入车辆编号或蓝牙名")
}

/** Zero-dependency parser for bare 32-char (16B) or 64-char (32B) HEX offline credentials and vehicle SNs. */
object NinebotBLECredentialParser {
    fun validateSN(raw: String): String {
        val cleaned = raw.trim().uppercase(Locale.US)
        if (cleaned.length !in 4..32 || !cleaned.all { it in 'A'..'Z' || it in '0'..'9' || it == '-' || it == '_' }) {
            throw NinebotBLEConfigException.InvalidSN()
        }
        return cleaned
    }

    fun parseKeyInput(raw: String): ParsedBLEKeyPayload {
        val trimmed = raw.trim()
        if (trimmed.isEmpty()) throw NinebotBLEConfigException.EmptyInput()
        return ParsedBLEKeyPayload(bleKeyHex = normalizeHexKey(trimmed))
    }

    fun normalizeHexKey(raw: String): String {
        var s = raw.trim()
        if (s.lowercase(Locale.US).startsWith("0x")) {
            s = s.substring(2)
        }
        val cleaned = s.replace(" ", "").replace(":", "").replace("-", "").lowercase(Locale.US)
        val decoded = NinebotHex.decodeOrNull(cleaned)
        if ((cleaned.length != 32 && cleaned.length != 64) || decoded == null || (decoded.size != 16 && decoded.size != 32)) {
            throw NinebotBLEConfigException.InvalidHexKey()
        }
        return cleaned
    }
}

/** Origin of a stored Ninebot BLE credential, defining strict read priority (MANUAL_OFFLINE > ONE_CLICK_PAIRED). */
enum class NinebotBLECredentialSource(val rawValue: String, val displayName: String) {
    MANUAL_OFFLINE("manual_offline", "离线凭证"),
    ONE_CLICK_PAIRED("one_click_paired", "本机配对密钥")
}

/** Source + credentials entry fed in strict priority order to [NinebotBLETelemetryClient]. */
data class NinebotBLECredentialCandidate(
    val source: NinebotBLECredentialSource,
    val credentials: NinebotBLECredentials
)

/**
 * Resolves the deterministic BLE credential read order:
 * 1. Manually imported offline credential ([NinebotBLECredentialSource.MANUAL_OFFLINE]) ALWAYS takes top priority.
 * 2. One-click paired credential ([NinebotBLECredentialSource.ONE_CLICK_PAIRED]) is tried as fallback if absent or rejected.
 */
object NinebotBLECredentialPriorityResolver {
    fun orderedCandidates(
        manual: NinebotBLECredentials?,
        paired: NinebotBLECredentials?
    ): List<NinebotBLECredentialCandidate> {
        val result = ArrayList<NinebotBLECredentialCandidate>(2)
        if (manual != null && manual.isConfigured) {
            result.add(NinebotBLECredentialCandidate(NinebotBLECredentialSource.MANUAL_OFFLINE, manual))
        }
        if (paired != null && paired.isConfigured) {
            val duplicate = result.any {
                it.credentials.normalizedSN == paired.normalizedSN &&
                    it.credentials.normalizedBLEKeyHex == paired.normalizedBLEKeyHex
            }
            if (!duplicate) {
                result.add(NinebotBLECredentialCandidate(NinebotBLECredentialSource.ONE_CLICK_PAIRED, paired))
            }
        }
        return result
    }

    fun primaryCandidate(
        manual: NinebotBLECredentials?,
        paired: NinebotBLECredentials?
    ): NinebotBLECredentialCandidate? = orderedCandidates(manual, paired).firstOrNull()
}

interface NinebotCredentialStoreProtocol {
    fun loadCredentials(): NinebotBLECredentials?
    fun saveCredentials(credentials: NinebotBLECredentials)
    fun deleteCredentials()
    fun loadPairedCredentials(): NinebotBLECredentials? = null
    fun savePairedCredentials(credentials: NinebotBLECredentials) {}
    fun deletePairedCredentials() {}
    fun loadProfile(): NinebotVehicleProfile?
    fun saveProfile(profile: NinebotVehicleProfile)
}

class InMemoryNinebotCredentialStore(
    private var credentials: NinebotBLECredentials? = null,
    private var pairedCredentials: NinebotBLECredentials? = null,
    private var profile: NinebotVehicleProfile? = null
) : NinebotCredentialStoreProtocol {
    private val lock = Any()

    override fun loadCredentials(): NinebotBLECredentials? = synchronized(lock) { credentials }
    override fun saveCredentials(credentials: NinebotBLECredentials) {
        synchronized(lock) { this.credentials = credentials }
    }
    override fun deleteCredentials() {
        synchronized(lock) { this.credentials = null }
    }
    override fun loadPairedCredentials(): NinebotBLECredentials? = synchronized(lock) { pairedCredentials }
    override fun savePairedCredentials(credentials: NinebotBLECredentials) {
        synchronized(lock) { this.pairedCredentials = credentials }
    }
    override fun deletePairedCredentials() {
        synchronized(lock) { this.pairedCredentials = null }
    }
    override fun loadProfile(): NinebotVehicleProfile? = synchronized(lock) { profile }
    override fun saveProfile(profile: NinebotVehicleProfile) {
        synchronized(lock) { this.profile = profile }
    }
}

object NinebotHex {
    fun decodeOrNull(hex: String): ByteArray? {
        if (hex.length % 2 != 0) return null
        val out = ByteArray(hex.length / 2)
        for (i in out.indices) {
            val hi = nibble(hex[i * 2]) ?: return null
            val lo = nibble(hex[i * 2 + 1]) ?: return null
            out[i] = ((hi shl 4) or lo).toByte()
        }
        return out
    }

    fun encode(data: ByteArray): String {
        val chars = CharArray(data.size * 2)
        val digits = "0123456789abcdef"
        for (i in data.indices) {
            val v = data[i].toInt() and 0xFF
            chars[i * 2] = digits[v ushr 4]
            chars[i * 2 + 1] = digits[v and 0x0F]
        }
        return String(chars)
    }

    private fun nibble(c: Char): Int? = when (c) {
        in '0'..'9' -> c - '0'
        in 'a'..'f' -> c - 'a' + 10
        in 'A'..'F' -> c - 'A' + 10
        else -> null
    }
}
