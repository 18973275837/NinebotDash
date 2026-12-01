// Copyright (c) 2026 Fancy (zyfzsi) <https://github.com/zyfzsi/NinebotDash>
// SPDX-License-Identifier: GPL-3.0-only
// Licensed under the GNU General Public License v3.0 with additional terms under Section 7 (see NOTICE).

package com.zyfzsi.ninebotdash.core.controller

import java.util.Locale
import java.util.concurrent.Executors
import java.util.concurrent.ScheduledFuture
import java.util.concurrent.TimeUnit
import kotlin.math.max
import kotlin.math.min
import kotlin.math.pow
import kotlin.math.roundToLong

/**
 * Controller-agnostic BLE telemetry client managing lifecycle, silent-disconnect watchdog,
 * backoff reconnect, trip integration, refresh-rate tracking, and automatic parameter writeback.
 * Exact 1:1 Kotlin port of Swift `ExternalControllerBLEClient.swift`.
 */
class ExternalControllerBLEClient(
    private val transport: ControllerBLETransport,
    private val timing: TimingConfig = TimingConfig.STANDARD,
    private val clockSec: () -> Double = { System.nanoTime() / 1_000_000_000.0 }
) {
    data class TimingConfig(
        val staleFrameTimeoutSec: Double = 5.0,
        val watchdogTickSec: Double = 0.5,
        val reconnectBaseDelaySec: Double = 2.0,
        val reconnectMaxDelaySec: Double = 15.0
    ) {
        companion object {
            val STANDARD = TimingConfig()
        }
    }

    private val worker = Executors.newSingleThreadScheduledExecutor { r ->
        Thread(r, "NinebotDash-CtrlClient").apply { isDaemon = true }
    }
    private val stateLock = Any()

    private var driver: ExternalControllerDriver = ExternalControllerRegistry.makeDriver(ExternalControllerKind.FARDRIVER)
    private var activeConfig: ExternalControllerConfig = ExternalControllerConfig.DEFAULT

    private var userWantsConnection = false
    private var isReconnectingDisconnect = false
    private var reconnectAttempt = 0
    private var connectedAtUptimeSec = 0.0
    private var lastValidFrameUptimeSec: Double? = null
    private var lastKeepaliveUptimeSec: Double? = null
    private var lastTripSpeedUptimeSec = 0.0
    private var tripActiveDurationSec = 0.0
    private var speedWindowStartSec = 0.0
    private var speedWindowCount = 0
    private var watchdogFuture: ScheduledFuture<*>? = null
    private var reconnectFuture: ScheduledFuture<*>? = null
    private var lastEmittedAutoParams: ExternalControllerAutoParams? = null
    private var forceNextAutoParamSync = false

    private var _state: ExternalControllerConnectionState = ExternalControllerConnectionState.Disconnected
    private var _telemetry = ExternalControllerTelemetry()
    private var _validFrames: Long = 0L
    private var _droppedBytes: Long = 0L
    private var _measuredSpeedHz: Double = 0.0

    var onStateChanged: ((ExternalControllerConnectionState) -> Unit)? = null
    var onTelemetryUpdated: ((ExternalControllerTelemetry) -> Unit)? = null
    var onAutoParamsDetected: ((params: ExternalControllerAutoParams, forceOverwriteManual: Boolean) -> Unit)? = null
    var onConnectedDeviceUpdated: ((deviceName: String, deviceID: String) -> Unit)? = null
    var onLog: ((String) -> Unit)? = null

    val state: ExternalControllerConnectionState get() = synchronized(stateLock) { _state }
    val telemetry: ExternalControllerTelemetry get() = synchronized(stateLock) { _telemetry }
    val frameStats: Pair<Long, Long> get() = synchronized(stateLock) { _validFrames to _droppedBytes }
    val speedPollHz: Double get() = synchronized(stateLock) { _measuredSpeedHz }

    init {
        wireTransportCallbacks()
    }

    fun updateConfig(config: ExternalControllerConfig) {
        worker.execute {
            val normalized = config.normalized()
            val kindChanged = activeConfig.kind != normalized.kind
            activeConfig = normalized
            if (kindChanged) {
                driver = ExternalControllerRegistry.makeDriver(normalized.kind)
                lastEmittedAutoParams = null
            }
            val updated = synchronized(stateLock) {
                _telemetry = driver.recomputeDerivedMetrics(_telemetry, normalized)
                _telemetry
            }
            onTelemetryUpdated?.invoke(updated)
        }
    }

    fun connect(config: ExternalControllerConfig) {
        worker.execute {
            val normalized = config.normalized()
            if (!normalized.isDeviceConfigured) {
                setState(ExternalControllerConnectionState.Error("请先扫描并选择外接控制器"))
                return@execute
            }

            cancelTimers()
            activeConfig = normalized
            driver = ExternalControllerRegistry.makeDriver(normalized.kind)
            driver.reset()
            userWantsConnection = true
            isReconnectingDisconnect = false
            reconnectAttempt = 0
            connectedAtUptimeSec = 0.0
            lastValidFrameUptimeSec = null
            lastKeepaliveUptimeSec = null
            lastTripSpeedUptimeSec = 0.0
            speedWindowStartSec = 0.0
            speedWindowCount = 0
            lastEmittedAutoParams = null
            forceNextAutoParamSync = false

            val cleared = synchronized(stateLock) {
                _telemetry = _telemetry.clearLiveReadings().copy(
                    autoParams = ExternalControllerAutoParams(),
                    detectedProtocolLabel = null
                )
                _measuredSpeedHz = 0.0
                _telemetry
            }
            onTelemetryUpdated?.invoke(cleared)

            setState(ExternalControllerConnectionState.Connecting)
            val label = normalized.deviceNameHint.ifEmpty {
                normalized.preferredDeviceID ?: normalized.kind.displayName
            }
            emitLog("正在连接外接控制器（${normalized.kind.displayName} · 目标=$label）")
            transport.connect(normalized.preferredDeviceID, normalized.deviceNameHint, driver.bleProfile)
        }
    }

    fun disconnect() {
        worker.execute {
            userWantsConnection = false
            isReconnectingDisconnect = false
            cancelTimers()
            driver.reset()
            lastValidFrameUptimeSec = null
            lastKeepaliveUptimeSec = null
            lastTripSpeedUptimeSec = 0.0
            speedWindowStartSec = 0.0
            speedWindowCount = 0
            val cleared = synchronized(stateLock) {
                _telemetry = _telemetry.clearLiveReadings()
                _measuredSpeedHz = 0.0
                _telemetry
            }
            onTelemetryUpdated?.invoke(cleared)
            transport.disconnect()
            setState(ExternalControllerConnectionState.Disconnected)
            emitLog("已主动断开外接控制器连接")
        }
    }

    fun requestReSyncAutoParams() {
        worker.execute {
            val currentParams = synchronized(stateLock) { _telemetry.autoParams }
            if (currentParams.hasAnyValue) {
                lastEmittedAutoParams = currentParams
                forceNextAutoParamSync = false
                emitLog("已触发重新同步控制器参数：${currentParams.userSummaryText}")
                onAutoParamsDetected?.invoke(currentParams, true)
            } else {
                forceNextAutoParamSync = true
                lastEmittedAutoParams = null
                emitLog("正在等待控制器下一轮只读参数帧…")
            }
        }
    }

    fun resetTripAndPeaks() {
        worker.execute {
            lastTripSpeedUptimeSec = 0.0
            tripActiveDurationSec = 0.0
            val updated = synchronized(stateLock) {
                _telemetry = _telemetry.resetTripAndPeaks()
                _telemetry
            }
            onTelemetryUpdated?.invoke(updated)
        }
    }

    fun syncBarrier() {
        worker.submit {}.get()
    }

    fun shutdown() {
        disconnect()
        syncBarrier()
        worker.shutdown()
    }

    private fun wireTransportCallbacks() {
        transport.onConnected = { name, id ->
            worker.execute { handleConnectedOnWorker(name, id) }
        }
        transport.onDisconnected = { reason ->
            worker.execute { handleDisconnectedOnWorker(reason) }
        }
        transport.onNotification = { chunk ->
            worker.execute { handleNotificationOnWorker(chunk) }
        }
        transport.onLog = { msg ->
            emitLog(msg)
        }
    }

    private fun handleConnectedOnWorker(deviceName: String, deviceID: String) {
        if (!userWantsConnection) return
        cancelTimers()
        driver.reset()
        isReconnectingDisconnect = false
        reconnectAttempt = 0
        connectedAtUptimeSec = clockSec()
        lastValidFrameUptimeSec = null
        lastKeepaliveUptimeSec = null
        lastTripSpeedUptimeSec = 0.0
        speedWindowStartSec = 0.0
        speedWindowCount = 0

        val displayLabel = deviceName.ifEmpty {
            activeConfig.deviceNameHint.ifEmpty { activeConfig.kind.displayName }
        }
        setState(ExternalControllerConnectionState.Connected(displayLabel))
        emitLog("外接控制器已建链（${activeConfig.kind.displayName} · $displayLabel），等待实时只读数据流…")
        onConnectedDeviceUpdated?.invoke(displayLabel, deviceID)
        startWatchdogOnWorker()
    }

    private fun handleDisconnectedOnWorker(reason: String?) {
        if (isReconnectingDisconnect) {
            isReconnectingDisconnect = false
            return
        }
        cancelTimers()
        driver.reset()
        lastValidFrameUptimeSec = null
        lastKeepaliveUptimeSec = null
        lastTripSpeedUptimeSec = 0.0
        speedWindowStartSec = 0.0
        speedWindowCount = 0

        val cleared = synchronized(stateLock) {
            _telemetry = _telemetry.clearLiveReadings()
            _measuredSpeedHz = 0.0
            _telemetry
        }
        onTelemetryUpdated?.invoke(cleared)

        if (!userWantsConnection) {
            if (state != ExternalControllerConnectionState.Disconnected) {
                setState(ExternalControllerConnectionState.Disconnected)
            }
            return
        }
        scheduleReconnectOnWorker(reason ?: "连接中断")
    }

    private fun handleNotificationOnWorker(chunk: ByteArray) {
        if (!userWantsConnection) return
        val nowUptime = clockSec()
        val nowMs = System.currentTimeMillis()
        var snapshot: ExternalControllerTelemetry? = null
        var autoToEmit: Pair<ExternalControllerAutoParams, Boolean>? = null

        val res = synchronized(stateLock) {
            val decoded = driver.ingestNotification(chunk, _telemetry, activeConfig, nowMs, nowUptime)
            _telemetry = decoded.telemetry
            if (decoded.validFrames > 0) _validFrames += decoded.validFrames.toLong()
            if (decoded.droppedBytes > 0) _droppedBytes += decoded.droppedBytes.toLong()
            if (decoded.speedUpdated && _telemetry.speedKmh != null) {
                updateTripMetricsLocked(_telemetry.speedKmh!!, nowUptime)
            }
            if (decoded.telemetryUpdated) {
                snapshot = _telemetry
            }
            if (decoded.autoParamsUpdated && _telemetry.autoParams.hasAnyValue) {
                val cand = _telemetry.autoParams
                if (forceNextAutoParamSync || cand != lastEmittedAutoParams) {
                    val force = forceNextAutoParamSync
                    forceNextAutoParamSync = false
                    lastEmittedAutoParams = cand
                    autoToEmit = cand to force
                }
            }
            decoded
        }

        res.diagnosticMessage?.let { emitLog(it) }
        if (res.validFrames > 0) {
            lastValidFrameUptimeSec = nowUptime
        }
        if (res.speedUpdated) {
            if (speedWindowStartSec == 0.0) {
                speedWindowStartSec = nowUptime
                speedWindowCount = 0
            } else {
                speedWindowCount += 1
                val elapsed = nowUptime - speedWindowStartSec
                if (elapsed >= 1.5) {
                    val hz = speedWindowCount.toDouble() / elapsed
                    synchronized(stateLock) { _measuredSpeedHz = hz }
                    speedWindowStartSec = nowUptime
                    speedWindowCount = 0
                }
            }
        }

        snapshot?.let { onTelemetryUpdated?.invoke(it) }
        autoToEmit?.let { (params, force) ->
            emitLog("已从控制器自动读取参数：${params.userSummaryText}")
            onAutoParamsDetected?.invoke(params, force)
        }
    }

    private fun updateTripMetricsLocked(speedKmh: Double, uptimeSec: Double) {
        var t = _telemetry
        if (speedKmh > t.tripMaxSpeedKmh) {
            t = t.copy(tripMaxSpeedKmh = speedKmh)
        }
        if (lastTripSpeedUptimeSec > 0.0) {
            val dt = (uptimeSec - lastTripSpeedUptimeSec).coerceIn(0.0, 2.0)
            if (speedKmh >= 0.8) {
                val nextDist = t.tripDistanceKm + (speedKmh / 3600.0) * dt
                tripActiveDurationSec += dt
                val nextAvg = if (tripActiveDurationSec >= 1.0) {
                    nextDist / (tripActiveDurationSec / 3600.0)
                } else {
                    t.tripAvgSpeedKmh
                }
                t = t.copy(
                    tripDistanceKm = nextDist,
                    tripDurationSec = tripActiveDurationSec,
                    tripAvgSpeedKmh = nextAvg
                )
            }
        }
        lastTripSpeedUptimeSec = uptimeSec
        _telemetry = t
    }

    private fun startWatchdogOnWorker() {
        watchdogFuture?.cancel(false)
        val intervalMs = max(50L, (timing.watchdogTickSec * 1000.0).roundToLong())
        watchdogFuture = worker.scheduleAtFixedRate(
            { runCatching { handleWatchdogTickOnWorker() } },
            intervalMs,
            intervalMs,
            TimeUnit.MILLISECONDS
        )
    }

    private fun handleWatchdogTickOnWorker() {
        if (!userWantsConnection || !state.isConnected) return
        val now = clockSec()

        val keepalive = driver.makeReadOnlyKeepaliveIfNeeded(
            uptimeSec = now,
            connectedAtUptimeSec = connectedAtUptimeSec,
            lastValidFrameUptimeSec = lastValidFrameUptimeSec,
            lastKeepaliveUptimeSec = lastKeepaliveUptimeSec
        )
        if (keepalive != null) {
            lastKeepaliveUptimeSec = now
            transport.writeWithoutResponse(keepalive)
        }

        val reference = lastValidFrameUptimeSec ?: connectedAtUptimeSec
        if (reference > 0.0 && (now - reference) >= timing.staleFrameTimeoutSec) {
            val msg = if (lastValidFrameUptimeSec == null) "未收到控制器数据" else "控制器数据中断"
            emitLog(String.format(Locale.US, "外接控制器超过 %.1fs 无有效帧，主动断开重连（%s）", timing.staleFrameTimeoutSec, msg))
            forceReconnectOnWorker(msg)
        }
    }

    private fun forceReconnectOnWorker(reason: String) {
        cancelTimers()
        isReconnectingDisconnect = true
        transport.disconnect()
        val cleared = synchronized(stateLock) {
            _telemetry = _telemetry.clearLiveReadings()
            _measuredSpeedHz = 0.0
            _telemetry
        }
        onTelemetryUpdated?.invoke(cleared)
        scheduleReconnectOnWorker(reason)
    }

    private fun scheduleReconnectOnWorker(reason: String) {
        reconnectFuture?.cancel(false)
        if (!userWantsConnection) return
        reconnectAttempt += 1
        val expFactor = 1.6.pow(min(reconnectAttempt - 1, 6).toDouble())
        val delaySec = min(timing.reconnectMaxDelaySec, timing.reconnectBaseDelaySec * expFactor)
        setState(ExternalControllerConnectionState.Reconnecting(reconnectAttempt, reason))
        emitLog(String.format(Locale.US, "外接控制器将在 %.1fs 后尝试第 %d 次自动重连（原因：%s）", delaySec, reconnectAttempt, reason))

        val delayMs = max(50L, (delaySec * 1000.0).roundToLong())
        reconnectFuture = worker.schedule({
            if (!userWantsConnection) return@schedule
            isReconnectingDisconnect = false
            setState(ExternalControllerConnectionState.Connecting)
            transport.connect(activeConfig.preferredDeviceID, activeConfig.deviceNameHint, driver.bleProfile)
        }, delayMs, TimeUnit.MILLISECONDS)
    }

    private fun cancelTimers() {
        watchdogFuture?.cancel(false)
        watchdogFuture = null
        reconnectFuture?.cancel(false)
        reconnectFuture = null
    }

    private fun setState(newState: ExternalControllerConnectionState) {
        val changed = synchronized(stateLock) {
            if (_state == newState) false else {
                _state = newState
                true
            }
        }
        if (changed) {
            onStateChanged?.invoke(newState)
        }
    }

    private fun emitLog(msg: String) {
        onLog?.invoke(msg)
    }
}
