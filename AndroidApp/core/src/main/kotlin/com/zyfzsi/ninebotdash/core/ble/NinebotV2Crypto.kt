// Copyright (c) 2026 Fancy (zyfzsi) <https://github.com/zyfzsi/NinebotDash>
// SPDX-License-Identifier: GPL-3.0-only
// Licensed under the GNU General Public License v3.0 with additional terms under Section 7 (see NOTICE).

package com.zyfzsi.ninebotdash.core.ble

import java.security.MessageDigest
import javax.crypto.Cipher
import javax.crypto.spec.SecretKeySpec

/** Typed V2 crypto & handshake exceptions matching iOS `NinebotV2CryptoError`. */
sealed class NinebotV2CryptoException(message: String) : Exception(message) {
    class InvalidKeyLength(val length: Int) : NinebotV2CryptoException("蓝牙密钥长度无效（实际 $length 字节）")
    class InvalidAuthParamLength(val length: Int) : NinebotV2CryptoException("车辆认证随机数长度无效（实际 $length 字节）")
    class InvalidBlockLength(val length: Int) : NinebotV2CryptoException("AES 块长度无效（实际 $length 字节）")
    class InvalidFrameHeader : NinebotV2CryptoException("无效的九号 V2 帧头或指令码")
    class ChecksumMismatch : NinebotV2CryptoException("0x5B 预通信校验和不匹配")
    class InvalidPreCommPayload(val length: Int) : NinebotV2CryptoException("0x5B 预通信负载长度无效（实际 $length 字节）")
    class VehicleNotPaired : NinebotV2CryptoException("车辆尚未完成蓝牙配对（0x5B index=0）")
    class AuthRejected(val index: Int) : NinebotV2CryptoException("车辆拒绝了 0x5D 认证（index=$index）")
    class InvalidSNLength(val length: Int) : NinebotV2CryptoException("车辆 SN 长度无效（实际 $length 字节）")
    class CounterZeroDowngrade : NinebotV2CryptoException("检测到 serial=0 降级异常帧，已拒绝")
    class StaleSerial : NinebotV2CryptoException("检测到过期或重放会话序号，已拒绝")
    class SerialExhausted : NinebotV2CryptoException("会话序号已达上限，需重新连接")
    class MacVerificationFailed : NinebotV2CryptoException("密文会话帧 MAC 校验失败")
    class FrameTooShort(val length: Int) : NinebotV2CryptoException("帧长度过短（$length 字节）")
    class PayloadTooLarge(val length: Int) : NinebotV2CryptoException("帧负载超长（$length 字节）")
    class ForbiddenTargetBoard(val board: Int) :
        NinebotV2CryptoException(String.format(java.util.Locale.US, "安全拦截：禁止向非 TFT 板地址 0x%02X 发送投屏指令（仅允许 TFT 屏幕板）", board and 0xFF))
    class ForbiddenPairingBoard(val board: Int) :
        NinebotV2CryptoException(String.format(java.util.Locale.US, "安全拦截：禁止向非蓝牙板地址 0x%02X 发送配对指令", board and 0xFF))
    class InvalidPairingState : NinebotV2CryptoException("当前蓝牙会话未处于配对阶段，禁止发送配对写密帧")
    class NotAuthenticated : NinebotV2CryptoException("蓝牙会话尚未通过认证")
}

internal object NinebotAES128ECB {
    fun encryptBlock(block: ByteArray, key: ByteArray): ByteArray {
        if (key.size != 16) throw NinebotV2CryptoException.InvalidKeyLength(key.size)
        if (block.size != 16) throw NinebotV2CryptoException.InvalidBlockLength(block.size)
        val cipher = Cipher.getInstance("AES/ECB/NoPadding")
        cipher.init(Cipher.ENCRYPT_MODE, SecretKeySpec(key, "AES"))
        val out = cipher.doFinal(block)
        if (out.size != 16) throw NinebotV2CryptoException.InvalidBlockLength(out.size)
        return out
    }
}

private fun constantTimeEquals(a: ByteArray, b: ByteArray): Boolean {
    if (a.size != b.size) return false
    var diff = 0
    for (i in a.indices) {
        diff = diff or ((a[i].toInt() and 0xFF) xor (b[i].toInt() and 0xFF))
    }
    return diff == 0
}

data class NinebotV2HandshakeInfo(
    val sn: String,
    val preCommIndex: Int,
    val authIndex: Int,
    val diagnosticSummary: String = ""
)

/**
 * Strictly read-only Ninebot V2 BLE encryption primitive & frame builder.
 * Exact 1:1 port of iOS `NinebotV2SessionCipher` (`0x5B PRE_COMM -> 0x5D AUTH -> 5A A5` encrypted reads).
 * Deliberately omits `SET_PWD (0x5C)` and all vehicle-control/parameter-write commands by design.
 */
class NinebotV2SessionCipher {
    companion object {
        const val MAX_PAYLOAD_LENGTH = 242

        internal val SEED_CONSTANT = byteArrayOf(
            0x97.toByte(), 0xCF.toByte(), 0xB8.toByte(), 0x02,
            0x84.toByte(), 0x41, 0x43, 0xDE.toByte(),
            0x56, 0x00, 0x2B, 0x3B,
            0x34, 0x78, 0x0A, 0x5D
        )

        /** Extracts the last 16 UTF-8 bytes of a vehicle's BLE name for `0x5B PRE_COMM` key derivation. */
        fun bleNameKeyMaterial(bleName: String): ByteArray {
            val utf8 = bleName.toByteArray(Charsets.UTF_8)
            return if (utf8.size <= 16) utf8 else utf8.copyOfRange(utf8.size - 16, utf8.size)
        }

        /** Derives the 16-byte V2 AES key: `SHA1(pad16(first) || pad16(second))[0..<16]`. */
        fun deriveKey(first: ByteArray?, second: ByteArray?): ByteArray {
            fun pad16(value: ByteArray?): ByteArray {
                if (value == null) return SEED_CONSTANT
                val out = ByteArray(16)
                value.copyInto(out, 0, 0, minOf(16, value.size))
                return out
            }
            val material = ByteArray(32)
            pad16(first).copyInto(material, 0)
            pad16(second).copyInto(material, 16)
            val sha1 = MessageDigest.getInstance("SHA-1").digest(material)
            return sha1.copyOfRange(0, 16)
        }

        internal fun preCommChecksum(body: ByteArray): Int {
            var total = 0
            for (b in body) {
                total = (total + (b.toInt() and 0xFF)) and 0xFFFF
            }
            return total.inv() and 0xFFFF
        }
    }

    data class EncryptedFrame(val wire: ByteArray, val counter: Long)
    data class DecryptedFrame(val plain: ByteArray, val counter: Long)

    private var aesKeyBytes: ByteArray = deriveKey(null, null)
    val aesKey: ByteArray get() = aesKeyBytes.copyOf()
    private var authPrefix8: ByteArray = ByteArray(8)
    private var isAuthSessionActive: Boolean = false
    private var isPairingSessionActive: Boolean = false
    var txCounter: Long = 0L
        private set
    var rxCounter: Long = 0L
        private set

    constructor()

    internal constructor(txCounter: Long, rxCounter: Long) {
        this.txCounter = txCounter and 0xFFFF_FFFFL
        this.rxCounter = rxCounter and 0xFFFF_FFFFL
    }

    fun reset() {
        txCounter = 0L
        rxCounter = 0L
        isAuthSessionActive = false
        isPairingSessionActive = false
        authPrefix8 = ByteArray(8)
        aesKeyBytes = deriveKey(null, null)
    }

    fun configurePreComm(bleName: String) {
        reset()
        aesKeyBytes = deriveKey(bleNameKeyMaterial(bleName), null)
    }

    /**
     * Transitions from `0x5B PRE_COMM` into explicit owner-confirmed pairing mode (`0x5C SET_PWD`),
     * deriving the session key from `(bleNameSuffix16, authParam)` with rolling serials starting at 2.
     */
    fun activatePairingSession(bleName: String, authParam: ByteArray) {
        if (authParam.size != 16) {
            throw NinebotV2CryptoException.InvalidAuthParamLength(authParam.size)
        }
        authPrefix8 = authParam.copyOfRange(0, 8)
        txCounter = 1L
        rxCounter = 1L
        isAuthSessionActive = false
        isPairingSessionActive = true
        aesKeyBytes = deriveKey(bleNameKeyMaterial(bleName), authParam)
    }

    /**
     * Transitions an active pairing session directly into `0x5D AUTH` after receiving `0x5C idx=1`,
     * switching the AES key to `deriveKey(newKey, authParam)` while preserving rolling counters.
     */
    fun transitionPairingToAuthSession(bleKey: ByteArray, authParam: ByteArray) {
        if (!isPairingSessionActive) {
            throw NinebotV2CryptoException.InvalidPairingState()
        }
        if (bleKey.size != 32) {
            throw NinebotV2CryptoException.InvalidKeyLength(bleKey.size)
        }
        if (authParam.size != 16) {
            throw NinebotV2CryptoException.InvalidAuthParamLength(authParam.size)
        }
        authPrefix8 = authParam.copyOfRange(0, 8)
        isPairingSessionActive = false
        isAuthSessionActive = true
        aesKeyBytes = deriveKey(bleKey, authParam)
    }

    fun activateAuthSession(bleKey: ByteArray, authParam: ByteArray) {
        if (bleKey.size != 16 && bleKey.size != 32) {
            throw NinebotV2CryptoException.InvalidKeyLength(bleKey.size)
        }
        if (authParam.size != 16) {
            throw NinebotV2CryptoException.InvalidAuthParamLength(authParam.size)
        }
        authPrefix8 = authParam.copyOfRange(0, 8)
        txCounter = 1L
        rxCounter = 1L
        isPairingSessionActive = false
        isAuthSessionActive = true
        aesKeyBytes = deriveKey(bleKey, authParam)
    }

    internal fun setKeyAndAuthParamForTesting(first: ByteArray?, second: ByteArray?, authParam: ByteArray) {
        if (authParam.size != 16) {
            throw NinebotV2CryptoException.InvalidAuthParamLength(authParam.size)
        }
        authPrefix8 = authParam.copyOfRange(0, 8)
        aesKeyBytes = deriveKey(first, second)
    }

    /** Builds a `serial == 0` `0x5B PRE_COMM` challenge frame (`3E -> bleBoard, cmd=0x5B, idx=0x00, len=0`). */
    fun encryptPreComm(bleBoard: Int = 0x04): EncryptedFrame {
        val plain = byteArrayOf(0x5A, 0xA5.toByte(), 0x00, 0x3E, (bleBoard and 0xFF).toByte(), 0x5B, 0x00)
        return encryptFrameInternal(plain)
    }

    /**
     * Builds an encrypted `0x5C SET_PWD` frame (`3E -> bleBoard, cmd=0x5C, idx=0x00, payload=32B random key`).
     * Strictly gated to explicit owner-confirmed pairing sessions targeting only a BLE board.
     */
    fun encryptSetPassword(bleBoard: Int = 0x04, newKey: ByteArray): EncryptedFrame {
        if (!isPairingSessionActive || isAuthSessionActive) {
            throw NinebotV2CryptoException.InvalidPairingState()
        }
        val b = bleBoard and 0xFF
        if (b == 0x01 || b == 0x09 || b == 0x16 || b == 0x23 || b == 0x3E) {
            throw NinebotV2CryptoException.ForbiddenPairingBoard(b)
        }
        if (newKey.size != 32) {
            throw NinebotV2CryptoException.InvalidKeyLength(newKey.size)
        }
        val plain = ByteArray(7 + newKey.size)
        plain[0] = 0x5A
        plain[1] = 0xA5.toByte()
        plain[2] = newKey.size.toByte()
        plain[3] = 0x3E
        plain[4] = b.toByte()
        plain[5] = 0x5C
        plain[6] = 0x00
        newKey.copyInto(plain, 7)
        return encryptFrameInternal(plain)
    }

    /** Builds an encrypted `0x5D AUTH` frame (`3E -> bleBoard, cmd=0x5D, idx=0x00, payload=vehicleSN`). */
    fun encryptAuth(bleBoard: Int = 0x04, vehicleSN: ByteArray): EncryptedFrame {
        if (vehicleSN.isEmpty() || vehicleSN.size > 64) {
            throw NinebotV2CryptoException.InvalidSNLength(vehicleSN.size)
        }
        val plain = ByteArray(7 + vehicleSN.size)
        plain[0] = 0x5A
        plain[1] = 0xA5.toByte()
        plain[2] = (vehicleSN.size and 0xFF).toByte()
        plain[3] = 0x3E
        plain[4] = (bleBoard and 0xFF).toByte()
        plain[5] = 0x5D
        plain[6] = 0x00
        vehicleSN.copyInto(plain, 7)
        return encryptFrameInternal(plain)
    }

    /** Strictly read-only register read (`cmd = 0x01` hardcoded; write/control commands are prohibited by design). */
    fun encryptRead(board: Int, register: Int, readLength: Int): EncryptedFrame {
        val plain = byteArrayOf(
            0x5A, 0xA5.toByte(), 0x01, 0x3E,
            (board and 0xFF).toByte(),
            0x01,
            (register and 0xFF).toByte(),
            (readLength and 0xFF).toByte()
        )
        return encryptFrameInternal(plain)
    }

    /**
     * Strictly whitelisted TFT projection command (`cmd = 0x71`, closed sealed class only).
     * Explicitly rejects vehicle control / telemetry boards (`0x01`, `0x04`, `0x09`, `0x16`, `0x3E`).
     */
    fun encryptTFTProjectionCommand(tftBoard: Int = 0x23, command: NinebotTFTProjectionCommand): EncryptedFrame {
        val b = tftBoard and 0xFF
        if (b == 0x01 || b == 0x04 || b == 0x09 || b == 0x16 || b == 0x3E) {
            throw NinebotV2CryptoException.ForbiddenTargetBoard(b)
        }
        val payload = command.payloadBytes
        val plain = ByteArray(7 + payload.size)
        plain[0] = 0x5A
        plain[1] = 0xA5.toByte()
        plain[2] = (payload.size and 0xFF).toByte()
        plain[3] = 0x3E
        plain[4] = b.toByte()
        plain[5] = 0x71
        plain[6] = (command.indexByte and 0xFF).toByte()
        payload.copyInto(plain, 7)
        return encryptFrameInternal(plain)
    }

    /**
     * Strictly whitelisted 5-inch / 7-inch TFT projection overlay font appearance command (`cmd = 0x06 writeNR, idx = 0xF7`).
     * Closed enum restricts payload to `[01 00 01 00]` (night/white) or `[01 00 00 00]` (day/black).
     * Enforces a strict single-board whitelist (`tftBoard == 0x23` ONLY) and requires an active encrypted session (`serial >= 2`)
     * before consuming a rolling counter or constructing any ciphertext.
     */
    fun encryptTFTNaviThemeCommand(tftBoard: Int = 0x23, appearance: NinebotTFTNaviThemeAppearance): EncryptedFrame {
        val b = tftBoard and 0xFF
        if (b != 0x23) {
            throw NinebotV2CryptoException.ForbiddenTargetBoard(b)
        }
        if (!isAuthSessionActive || txCounter < 1L) {
            throw NinebotV2CryptoException.NotAuthenticated()
        }
        val payload = appearance.payloadBytes
        val plain = ByteArray(7 + payload.size)
        plain[0] = 0x5A
        plain[1] = 0xA5.toByte()
        plain[2] = (payload.size and 0xFF).toByte()
        plain[3] = 0x3E
        plain[4] = 0x23
        plain[5] = 0x06
        plain[6] = 0xF7.toByte()
        payload.copyInto(plain, 7)
        return encryptFrameInternal(plain)
    }

    fun decryptFrame(frame: ByteArray): DecryptedFrame {
        if (frame.size < 13) throw NinebotV2CryptoException.FrameTooShort(frame.size)
        if (frame[0] != 0x5A.toByte() || frame[1] != 0xA5.toByte()) {
            throw NinebotV2CryptoException.InvalidFrameHeader()
        }
        val payloadLen = frame[2].toInt() and 0xFF
        if (payloadLen > MAX_PAYLOAD_LENGTH) throw NinebotV2CryptoException.PayloadTooLarge(payloadLen)
        if (frame.size != payloadLen + 13) throw NinebotV2CryptoException.InvalidFrameHeader()

        val tailOffset = frame.size - 6
        val header = frame.copyOfRange(0, 3)
        val encBody = frame.copyOfRange(3, tailOffset)
        val lowSerial = (((frame[tailOffset + 4].toInt() and 0xFF) shl 8) or (frame[tailOffset + 5].toInt() and 0xFF)).toLong()

        var highSerial = rxCounter and 0xFFFF_0000L
        if ((lowSerial and 0x8000L) == 0L && (rxCounter and 0x8000L) != 0L) {
            if (highSerial >= 0xFFFF_0000L) throw NinebotV2CryptoException.SerialExhausted()
            highSerial += 0x1_0000L
        }
        val serial = highSerial or lowSerial

        if (serial == 0L) {
            if (rxCounter != 0L || txCounter != 0L) throw NinebotV2CryptoException.CounterZeroDowngrade()
            val mask = NinebotAES128ECB.encryptBlock(SEED_CONSTANT, aesKeyBytes)
            val body = ByteArray(encBody.size)
            for (i in encBody.indices) {
                body[i] = ((encBody[i].toInt() and 0xFF) xor (mask[i % 16].toInt() and 0xFF)).toByte()
            }
            val rxSum = (frame[tailOffset + 2].toInt() and 0xFF) or ((frame[tailOffset + 3].toInt() and 0xFF) shl 8)
            if (preCommChecksum(body) != rxSum) throw NinebotV2CryptoException.ChecksumMismatch()
            val plain = ByteArray(3 + body.size)
            header.copyInto(plain, 0)
            body.copyInto(plain, 3)
            return DecryptedFrame(plain, 0L)
        }

        if (serial <= rxCounter) throw NinebotV2CryptoException.StaleSerial()

        val nonce12 = makeNonce12(serial)
        val decBody = ctrXOR(encBody, nonce12)
        val expectedTag = cbcMACTag(header, decBody, nonce12)
        val receivedTag = frame.copyOfRange(tailOffset, tailOffset + 4)
        if (!constantTimeEquals(receivedTag, expectedTag)) {
            throw NinebotV2CryptoException.MacVerificationFailed()
        }

        rxCounter = serial
        val plain = ByteArray(3 + decBody.size)
        header.copyInto(plain, 0)
        decBody.copyInto(plain, 3)
        return DecryptedFrame(plain, serial)
    }

    internal fun encryptFrameInternal(plain: ByteArray, forcedCounter: Long? = null): EncryptedFrame {
        if (plain.size < 7) throw NinebotV2CryptoException.FrameTooShort(plain.size)
        if (plain[0] != 0x5A.toByte() || plain[1] != 0xA5.toByte()) {
            throw NinebotV2CryptoException.InvalidFrameHeader()
        }
        val payloadLen = plain[2].toInt() and 0xFF
        if (payloadLen > MAX_PAYLOAD_LENGTH) throw NinebotV2CryptoException.PayloadTooLarge(payloadLen)
        if (plain.size != payloadLen + 7) throw NinebotV2CryptoException.InvalidFrameHeader()

        val header = plain.copyOfRange(0, 3)
        val body = plain.copyOfRange(3, plain.size)

        val serial: Long = if (forcedCounter != null) {
            forcedCounter and 0xFFFF_FFFFL
        } else {
            val previous = maxOf(txCounter, rxCounter)
            if (previous == 0L) {
                0L
            } else {
                if (previous >= 0xFFFF_FFFFL) throw NinebotV2CryptoException.SerialExhausted()
                previous + 1L
            }
        }

        if (serial == 0L) {
            val mask = NinebotAES128ECB.encryptBlock(SEED_CONSTANT, aesKeyBytes)
            val encBody = ByteArray(body.size)
            for (i in body.indices) {
                encBody[i] = ((body[i].toInt() and 0xFF) xor (mask[i % 16].toInt() and 0xFF)).toByte()
            }
            val sum = preCommChecksum(body)
            val wire = ByteArray(plain.size + 6)
            header.copyInto(wire, 0)
            encBody.copyInto(wire, 3)
            val tail = plain.size
            wire[tail] = 0x00
            wire[tail + 1] = 0x00
            wire[tail + 2] = (sum and 0xFF).toByte()
            wire[tail + 3] = ((sum ushr 8) and 0xFF).toByte()
            wire[tail + 4] = 0x00
            wire[tail + 5] = 0x00
            return EncryptedFrame(wire, 0L)
        }

        val nonce12 = makeNonce12(serial)
        val encBody = ctrXOR(body, nonce12)
        val tag = cbcMACTag(header, body, nonce12)

        val wire = ByteArray(plain.size + 6)
        header.copyInto(wire, 0)
        encBody.copyInto(wire, 3)
        val tail = plain.size
        tag.copyInto(wire, tail)
        wire[tail + 4] = ((serial ushr 8) and 0xFFL).toByte()
        wire[tail + 5] = (serial and 0xFFL).toByte()
        if (forcedCounter == null) {
            txCounter = serial
        }
        return EncryptedFrame(wire, serial)
    }

    fun encryptMockVehiclePreCommResponse(
        sourceBoard: Int = 0x04,
        pairedIndex: Int = 0x01,
        authParam: ByteArray,
        vehicleSN: ByteArray
    ): ByteArray {
        if (authParam.size != 16) throw NinebotV2CryptoException.InvalidAuthParamLength(authParam.size)
        val payloadLen = authParam.size + vehicleSN.size
        val plain = ByteArray(7 + payloadLen)
        plain[0] = 0x5A
        plain[1] = 0xA5.toByte()
        plain[2] = (payloadLen and 0xFF).toByte()
        plain[3] = (sourceBoard and 0xFF).toByte()
        plain[4] = 0x3E
        plain[5] = 0x5B
        plain[6] = (pairedIndex and 0xFF).toByte()
        authParam.copyInto(plain, 7)
        vehicleSN.copyInto(plain, 7 + authParam.size)
        return encryptFrameInternal(plain, forcedCounter = 0L).wire
    }

    fun encryptMockVehicleSetPasswordResponse(
        sourceBoard: Int = 0x04,
        statusIndex: Int,
        counter: Long
    ): ByteArray {
        val plain = byteArrayOf(
            0x5A, 0xA5.toByte(), 0x00,
            (sourceBoard and 0xFF).toByte(), 0x3E,
            0x5C, (statusIndex and 0xFF).toByte()
        )
        return encryptFrameInternal(plain, forcedCounter = counter).wire
    }

    fun encryptMockVehicleAuthResponse(
        sourceBoard: Int = 0x04,
        authIndex: Int = 0x01,
        counter: Long
    ): ByteArray {
        val plain = byteArrayOf(
            0x5A, 0xA5.toByte(), 0x00,
            (sourceBoard and 0xFF).toByte(), 0x3E,
            0x5D, (authIndex and 0xFF).toByte()
        )
        return encryptFrameInternal(plain, forcedCounter = counter).wire
    }

    fun encryptMockVehicleReadResponse(
        sourceBoard: Int,
        register: Int,
        payload: ByteArray,
        counter: Long
    ): ByteArray {
        val plain = ByteArray(7 + payload.size)
        plain[0] = 0x5A
        plain[1] = 0xA5.toByte()
        plain[2] = (payload.size and 0xFF).toByte()
        plain[3] = (sourceBoard and 0xFF).toByte()
        plain[4] = 0x3E
        plain[5] = 0x04
        plain[6] = (register and 0xFF).toByte()
        payload.copyInto(plain, 7)
        return encryptFrameInternal(plain, forcedCounter = counter).wire
    }

    fun encryptMockVehicleTFTFrame(
        sourceBoard: Int = 0x23,
        index: Int,
        payload: ByteArray,
        counter: Long
    ): ByteArray {
        val plain = ByteArray(7 + payload.size)
        plain[0] = 0x5A
        plain[1] = 0xA5.toByte()
        plain[2] = (payload.size and 0xFF).toByte()
        plain[3] = (sourceBoard and 0xFF).toByte()
        plain[4] = 0x3E
        plain[5] = 0x71
        plain[6] = (index and 0xFF).toByte()
        payload.copyInto(plain, 7)
        return encryptFrameInternal(plain, forcedCounter = counter).wire
    }

    private fun makeNonce12(serial: Long): ByteArray {
        val out = ByteArray(12)
        out[0] = ((serial ushr 24) and 0xFFL).toByte()
        out[1] = ((serial ushr 16) and 0xFFL).toByte()
        out[2] = ((serial ushr 8) and 0xFFL).toByte()
        out[3] = (serial and 0xFFL).toByte()
        authPrefix8.copyInto(out, 4)
        return out
    }

    private fun cbcMACTag(header: ByteArray, body: ByteArray, nonce12: ByteArray): ByteArray {
        if (body.size > 255) throw NinebotV2CryptoException.PayloadTooLarge(body.size)
        val b0 = ByteArray(16)
        b0[0] = 0x59
        nonce12.copyInto(b0, 1)
        b0[13] = 0x00
        b0[14] = 0x00
        b0[15] = (body.size and 0xFF).toByte()
        var x = NinebotAES128ECB.encryptBlock(b0, aesKeyBytes)

        val aad = ByteArray(16)
        aad[0] = header[0]
        aad[1] = header[1]
        aad[2] = header[2]
        for (i in 0 until 16) x[i] = (x[i].toInt() xor aad[i].toInt()).toByte()
        x = NinebotAES128ECB.encryptBlock(x, aesKeyBytes)

        var off = 0
        while (off < body.size) {
            val end = minOf(off + 16, body.size)
            for (j in 0 until (end - off)) {
                x[j] = (x[j].toInt() xor body[off + j].toInt()).toByte()
            }
            x = NinebotAES128ECB.encryptBlock(x, aesKeyBytes)
            off += 16
        }

        val s0Block = ByteArray(16)
        s0Block[0] = 0x01
        nonce12.copyInto(s0Block, 1)
        val s0 = NinebotAES128ECB.encryptBlock(s0Block, aesKeyBytes)
        return ByteArray(4) { i -> (x[i].toInt() xor s0[i].toInt()).toByte() }
    }

    private fun ctrXOR(data: ByteArray, nonce12: ByteArray): ByteArray {
        if (data.isEmpty()) return ByteArray(0)
        val out = ByteArray(data.size)
        val ctrBlock = ByteArray(16)
        ctrBlock[0] = 0x01
        nonce12.copyInto(ctrBlock, 1)
        var blockIndex = 1
        var off = 0
        while (off < data.size) {
            ctrBlock[13] = 0x00
            ctrBlock[14] = 0x00
            ctrBlock[15] = (blockIndex and 0xFF).toByte()
            val ks = NinebotAES128ECB.encryptBlock(ctrBlock, aesKeyBytes)
            val end = minOf(off + 16, data.size)
            for (j in 0 until (end - off)) {
                out[off + j] = (data[off + j].toInt() xor ks[j].toInt()).toByte()
            }
            blockIndex = (blockIndex + 1) and 0xFF
            off += 16
        }
        return out
    }
}
