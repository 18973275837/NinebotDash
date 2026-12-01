package com.zyfzsi.ninebotdash.renderer

import android.content.Context
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.graphics.Color
import com.zyfzsi.ninebotdash.core.telemetry.DashboardTheme
import com.zyfzsi.ninebotdash.core.telemetry.TelemetrySnapshot
import com.zyfzsi.ninebotdash.renderer.generated.BladeFXState
import com.zyfzsi.ninebotdash.renderer.generated.KinetikFXState
import com.zyfzsi.ninebotdash.renderer.generated.NavHudFXState
import com.zyfzsi.ninebotdash.renderer.generated.PowerFXState
import com.zyfzsi.ninebotdash.renderer.generated.VirtualCockpitFXState
import com.zyfzsi.ninebotdash.renderer.generated.WarpTunnelFXState
import com.zyfzsi.ninebotdash.renderer.generated.drawBladeSportTheme
import com.zyfzsi.ninebotdash.renderer.generated.drawCyberSportTheme
import com.zyfzsi.ninebotdash.renderer.generated.drawDaylightCleanTheme
import com.zyfzsi.ninebotdash.renderer.generated.drawHyperdriveTheme
import com.zyfzsi.ninebotdash.renderer.generated.drawKeepoutDebugOverlay
import com.zyfzsi.ninebotdash.renderer.generated.drawKinetikRaceTheme
import com.zyfzsi.ninebotdash.renderer.generated.drawMotoSportTheme
import com.zyfzsi.ninebotdash.renderer.generated.drawNavHudTheme
import com.zyfzsi.ninebotdash.renderer.generated.drawTrackProTheme
import com.zyfzsi.ninebotdash.renderer.generated.drawVirtualCockpitTheme
import com.zyfzsi.ninebotdash.renderer.generated.drawWarpTunnelTheme
import java.io.ByteArrayOutputStream

/**
 * Offscreen 848x480 ARGB_8888 renderer dispatching all 10 cross-platform themes synced
 * from `Sources/NinebotDashCore/Themes/`.
 *
 * Designed for single-thread reuse (double-buffered or copied when handed off to Compose UI).
 */
class AndroidDashboardRenderer(private val appContext: Context? = null) {
    companion object {
        const val WIDTH = 848
        const val HEIGHT = 480
        private val ASSET_SUBDIRS = arrayOf("themes")
    }

    private val powerFX = PowerFXState()
    private val bladeFX = BladeFXState()
    private val kinetikFX = KinetikFXState()
    private val cockpitFX = VirtualCockpitFXState()
    private val navHudFX = NavHudFXState()
    private val warpFX = WarpTunnelFXState()
    @Volatile
    private var dynamicMapBackdrop: Bitmap? = null
    private val spriteCache = HashMap<String, Bitmap>()
    private val missingSprites = HashSet<String>()
    private val bitmap: Bitmap = Bitmap.createBitmap(WIDTH, HEIGHT, Bitmap.Config.ARGB_8888)
    private val rawCanvas = Canvas(bitmap)
    private val dashCanvas = AndroidDashCanvas(rawCanvas) { name -> loadSprite(name) }
    private val jpegBuffer = ByteArrayOutputStream(65_536)

    fun setDynamicMapBackdrop(bitmap: Bitmap?) {
        dynamicMapBackdrop = bitmap
    }

    private fun loadSprite(name: String): Bitmap? {
        if (name == "__nav_map_backdrop") return dynamicMapBackdrop
        spriteCache[name]?.let { return it }
        if (missingSprites.contains(name)) return null
        val assets = appContext?.assets ?: return null
        for (dir in ASSET_SUBDIRS) {
            val path = "$dir/$name.png"
            val decoded = runCatching {
                assets.open(path).use { stream -> BitmapFactory.decodeStream(stream) }
            }.getOrNull()
            if (decoded != null) {
                spriteCache[name] = decoded
                return decoded
            }
        }
        missingSprites.add(name)
        return null
    }

    /**
     * Renders [snapshot] with [theme] into the internal 848x480 bitmap and returns it.
     * Callers must finish reading/copying/blitting before the next call to [renderFrame].
     */
    fun renderFrame(
        snapshot: TelemetrySnapshot,
        theme: DashboardTheme,
        drawKeepoutGuides: Boolean = false
    ): Bitmap {
        rawCanvas.drawColor(Color.BLACK)
        when (theme) {
            DashboardTheme.CYBER_SPORT -> drawCyberSportTheme(dashCanvas, powerFX, snapshot)
            DashboardTheme.TRACK_PRO -> drawTrackProTheme(dashCanvas, powerFX, snapshot)
            DashboardTheme.DAYLIGHT_CLEAN -> drawDaylightCleanTheme(dashCanvas, powerFX, snapshot)
            DashboardTheme.MOTO_SPORT -> drawMotoSportTheme(dashCanvas, powerFX, snapshot)
            DashboardTheme.HYPERDRIVE -> drawHyperdriveTheme(dashCanvas, powerFX, snapshot)
            DashboardTheme.BLADE_SPORT -> drawBladeSportTheme(dashCanvas, powerFX, bladeFX, snapshot)
            DashboardTheme.KINETIK_RACE -> drawKinetikRaceTheme(dashCanvas, powerFX, kinetikFX, snapshot)
            DashboardTheme.VIRTUAL_COCKPIT -> drawVirtualCockpitTheme(dashCanvas, powerFX, cockpitFX, snapshot)
            DashboardTheme.NAV_HUD -> drawNavHudTheme(dashCanvas, powerFX, navHudFX, snapshot)
            DashboardTheme.WARP_TUNNEL -> drawWarpTunnelTheme(dashCanvas, powerFX, warpFX, snapshot)
        }
        if (drawKeepoutGuides) {
            drawKeepoutDebugOverlay(dashCanvas)
        }
        return bitmap
    }

    /**
     * Renders into a freshly allocated 848x480 Bitmap (safe for independent ownership / snapshots).
     */
    fun renderStandaloneBitmap(
        snapshot: TelemetrySnapshot,
        theme: DashboardTheme,
        drawKeepoutGuides: Boolean = false
    ): Bitmap {
        renderFrame(snapshot, theme, drawKeepoutGuides)
        return bitmap.copy(Bitmap.Config.ARGB_8888, false)
    }

    /**
     * Encodes the given [bmp] to JPEG bytes for HTTP MJPEG live preview & snapshot downloads.
     */
    fun encodeJpeg(bmp: Bitmap = bitmap, quality: Int = 82): ByteArray {
        jpegBuffer.reset()
        bmp.compress(Bitmap.CompressFormat.JPEG, quality.coerceIn(30, 100), jpegBuffer)
        return jpegBuffer.toByteArray()
    }
}
