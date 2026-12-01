// Copyright (c) 2026 Fancy (zyfzsi) <https://github.com/zyfzsi/NinebotDash>
// SPDX-License-Identifier: GPL-3.0-only
// Licensed under the GNU General Public License v3.0 with additional terms under Section 7 (see NOTICE).

package com.zyfzsi.ninebotdash.core.controller

import com.zyfzsi.ninebotdash.core.ble.BLEDiscoveredDevice

data class ControllerDecodeResult(
    val telemetry: ExternalControllerTelemetry,
    val validFrames: Int = 0,
    val droppedBytes: Int = 0,
    val speedUpdated: Boolean = false,
    val telemetryUpdated: Boolean = false,
    val autoParamsUpdated: Boolean = false,
    val protocolLabel: String? = null,
    val diagnosticMessage: String? = null
)

/**
 * Strictly read-only protocol driver boundary for external motor controllers.
 * Exact 1:1 Kotlin port of Swift `ExternalControllerDriver.swift`.
 */
interface ExternalControllerDriver {
    val kind: ExternalControllerKind
    val bleProfile: ControllerBLEProfile

    fun reset()
    fun matchesDiscoveredDevice(device: BLEDiscoveredDevice): Boolean

    fun ingestNotification(
        chunk: ByteArray,
        current: ExternalControllerTelemetry,
        config: ExternalControllerConfig,
        nowMs: Long,
        uptimeSec: Double
    ): ControllerDecodeResult

    fun recomputeDerivedMetrics(
        current: ExternalControllerTelemetry,
        config: ExternalControllerConfig
    ): ExternalControllerTelemetry

    fun makeReadOnlyKeepaliveIfNeeded(
        uptimeSec: Double,
        connectedAtUptimeSec: Double,
        lastValidFrameUptimeSec: Double?,
        lastKeepaliveUptimeSec: Double?
    ): ByteArray?
}

object ExternalControllerRegistry {
    fun makeDriver(kind: ExternalControllerKind): ExternalControllerDriver =
        when (kind) {
            ExternalControllerKind.FARDRIVER -> FarDriverControllerDriver()
        }

    fun profile(kind: ExternalControllerKind): ControllerBLEProfile =
        when (kind) {
            ExternalControllerKind.FARDRIVER -> FarDriverControllerDriver.BLE_PROFILE
        }

    fun matchedKind(device: BLEDiscoveredDevice): ExternalControllerKind? {
        for (kind in ExternalControllerKind.entries) {
            if (makeDriver(kind).matchesDiscoveredDevice(device)) {
                return kind
            }
        }
        return null
    }

    val allCandidateServiceUUIDs: List<String>
        get() {
            val out = LinkedHashSet<String>()
            for (kind in ExternalControllerKind.entries) {
                profile(kind).allCandidateServiceUUIDs.forEach { out.add(it.uppercase()) }
            }
            return out.toList()
        }
}
