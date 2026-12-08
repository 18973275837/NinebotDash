// Copyright (c) 2026 Fancy (zyfzsi) <https://github.com/zyfzsi/NinebotDash>
// SPDX-License-Identifier: GPL-3.0-only
// Licensed under the GNU General Public License v3.0 with additional terms under Section 7 (see NOTICE).
// Voice architecture ported from Mostiiima/NinebotDash-VoiceiOS (GPL-3.0).

package com.zyfzsi.ninebotdash.core.navigation

/**
 * Distance bands at which a turn is announced. Mutually exclusive ranges, not thresholds.
 * A step is announced at most three times: 500 m, 200 m, 50 m.
 */
enum class VoiceAnnounceTier(val thresholdMeters: Double) {
    FIVE_HUNDRED(500.0),
    TWO_HUNDRED(200.0),
    FIFTY(50.0);

    companion object {
        private val BY_DISTANCE = entries.sortedByDescending { it.thresholdMeters }

        /** The single band covering [meters], or null when farther than 500 m / unusable. */
        fun forMeters(meters: Double): VoiceAnnounceTier? {
            if (!meters.isFinite() || meters < 0 || meters > 500) return null
            return BY_DISTANCE.firstOrNull { meters <= it.thresholdMeters }
        }
    }
}

/** How chatty guidance should be. */
enum class VoiceAnnounceDensity(val rawValue: String, val displayName: String, val minGapSeconds: Double) {
    QUIET("quiet", "安静", 20.0),
    STANDARD("standard", "标准", 10.0),
    DETAILED("detailed", "详细", 5.0);

    val includesFiveHundredCue: Boolean get() = this != QUIET

    val summary: String
        get() = when (this) {
            QUIET -> "间隔 20 秒，忽略 500 米提前提示"
            STANDARD -> "间隔 10 秒，覆盖全部转位"
            DETAILED -> "间隔 5 秒，适合复杂路口提前准备"
        }

    companion object {
        fun fromRaw(raw: String?): VoiceAnnounceDensity =
            entries.firstOrNull { it.rawValue == raw } ?: STANDARD
    }
}

/** De-duplication key: one announcement per (route generation, road, band). */
private data class VoiceAnnounceKey(val epoch: Long, val road: String, val tier: Int)

/** One ready-to-speak line. */
data class VoiceAnnouncement(
    val text: String,
    val tier: VoiceAnnounceTier?,
    val isPriority: Boolean = false
)

/**
 * Pure decision layer: decides *what* to announce and *when*, never how to speak it.
 * Mirrors iOS `VoiceAnnouncementPlanner` so both platforms produce identical cues.
 */
class VoiceAnnouncementPlanner(density: VoiceAnnounceDensity = VoiceAnnounceDensity.STANDARD) {
    var density: VoiceAnnounceDensity = density
    private var epoch: Long = 0
    private val spoken = HashSet<VoiceAnnounceKey>()
    private var arrivalAnnounced = false
    private var offRouteAnnounced = false
    private var lastNormalCueAt = Double.NEGATIVE_INFINITY

    /** Starts a new route generation (first plan or a successful reroute). */
    fun beginRoute() {
        epoch += 1
        spoken.clear()
        arrivalAnnounced = false
        offRouteAnnounced = false
        lastNormalCueAt = Double.NEGATIVE_INFINITY
    }

    fun endRoute() = beginRoute()

    /** Feeds one HUD sample; returns the line to speak, or null when nothing is due. */
    fun plan(hud: NavigationHUDState, now: Double): VoiceAnnouncement? {
        if (hud.status != NavigationStatus.NAVIGATING && hud.status != NavigationStatus.REROUTING) return null
        if (hud.isDemoRoute) return null

        // Off-route: announce the recalculating line once per route generation.
        if (hud.status == NavigationStatus.REROUTING) {
            if (offRouteAnnounced) return null
            offRouteAnnounced = true
            return VoiceAnnouncement(reroutingText(), tier = null, isPriority = true)
        }

        val meters = hud.nextTurnDistanceMeters
        if (!meters.isFinite() || meters < 0) return null

        if (hud.maneuver == NavigationManeuver.ARRIVE) {
            if (arrivalAnnounced) return null
            arrivalAnnounced = true
            return VoiceAnnouncement(arrivingText(), tier = null)
        }

        val tier = VoiceAnnounceTier.forMeters(meters) ?: return null
        if (tier == VoiceAnnounceTier.FIVE_HUNDRED && !density.includesFiveHundredCue) return null

        // Consume every farther band so unlocking after a gap cannot replay a stale line.
        for (farther in VoiceAnnounceTier.entries) {
            if (farther.thresholdMeters > tier.thresholdMeters) {
                spoken.add(VoiceAnnounceKey(epoch, hud.nextRoadName, farther.ordinal))
            }
        }

        val key = VoiceAnnounceKey(epoch, hud.nextRoadName, tier.ordinal)
        if (!spoken.add(key)) return null

        if (now - lastNormalCueAt < density.minGapSeconds) return null
        lastNormalCueAt = now

        return VoiceAnnouncement(turnText(tier, meters, hud), tier = tier)
    }

    companion object {
        // MARK: Text generation (kept identical to iOS)

        fun turnText(tier: VoiceAnnounceTier, meters: Double, hud: NavigationHUDState): String {
            val action = hud.maneuver.shortChineseAction
            if (tier == VoiceAnnounceTier.FIVE_HUNDRED) return "前方 " + distanceText(meters) + action
            return "前方 " + distanceText(meters) + action + roadTail(hud)
        }

        fun roadTail(hud: NavigationHUDState): String {
            val road = hud.nextRoadName.trim()
            if (hud.maneuver == NavigationManeuver.STRAIGHT || road.isEmpty() || road.length > 12) return ""
            return "进入" + road
        }

        fun distanceText(meters: Double): String {
            if (!meters.isFinite() || meters < 0) return ""
            if (meters >= 1000) {
                val km = Math.round(meters / 100.0) / 10.0
                return String.format("%.1f 公里", km)
            }
            if (meters >= 500) return "${Math.round(meters / 50.0).toInt() * 50} 米"
            if (meters >= 100) return "${Math.round(meters / 10.0).toInt() * 10} 米"
            return "${maxOf(10, Math.round(meters / 10.0).toInt() * 10)} 米"
        }

        fun arrivingText(): String = "即将到达目的地"

        // MARK: Event wording

        fun planningSucceeded(destination: String, totalMeters: Double): VoiceAnnouncement =
            VoiceAnnouncement(
                "已为你规划到${destination}的路线，全程${routeDistanceText(totalMeters)}",
                tier = null,
                isPriority = true
            )

        fun reroutingText(): String = "已偏航，正在重新规划路线"

        fun rerouteSucceeded(destination: String): VoiceAnnouncement =
            VoiceAnnouncement("已重新规划路线，继续前往$destination", tier = null, isPriority = true)

        fun arrived(): VoiceAnnouncement =
            VoiceAnnouncement("已到达目的地，导航结束", tier = null, isPriority = true)

        fun sample(): VoiceAnnouncement =
            VoiceAnnouncement("前方 200 米右转，进入望京街", tier = VoiceAnnounceTier.TWO_HUNDRED, isPriority = true)

        fun routeDistanceText(meters: Double): String {
            if (!meters.isFinite() || meters <= 0) return "未知距离"
            val km = Math.round(meters / 100.0) / 10.0
            return String.format("%.1f 公里", km)
        }
    }
}
