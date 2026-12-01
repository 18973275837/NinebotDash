// Copyright (c) 2026 Fancy (zyfzsi) <https://github.com/zyfzsi/NinebotDash>
// SPDX-License-Identifier: GPL-3.0-only
// Licensed under the GNU General Public License v3.0 with additional terms under Section 7 (see NOTICE).

package com.zyfzsi.ninebotdash.service

import android.Manifest
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.content.pm.ServiceInfo
import android.net.wifi.WifiManager
import android.os.Build
import android.os.IBinder
import android.os.PowerManager
import androidx.core.app.NotificationCompat
import androidx.core.app.ServiceCompat
import androidx.core.content.ContextCompat
import com.zyfzsi.ninebotdash.ui.MainActivity

/**
 * Foreground keep-alive service ensuring uninterrupted 848x480 H.264 UDP streaming,
 * 50 Hz IMU/GPS fusion, and V2 BLE polling while the phone screen is locked in a pocket.
 *
 * Android 14+ (`API 34+`) safe: dynamically passes only the `FOREGROUND_SERVICE_TYPE_*`
 * flags whose runtime permissions are currently granted.
 */
class DashboardForegroundService : Service() {

    companion object {
        private const val CHANNEL_ID = "ninebotdash_streaming"
        private const val NOTIFICATION_ID = 5012
        const val ACTION_START = "com.zyfzsi.ninebotdash.action.START"
        const val ACTION_STOP = "com.zyfzsi.ninebotdash.action.STOP"
        const val ACTION_UPDATE = "com.zyfzsi.ninebotdash.action.UPDATE"
        const val EXTRA_STATUS_TEXT = "status_text"
        const val EXTRA_TITLE = "title_text"

        fun start(context: Context, title: String = "NinebotDash 正在投屏到九号 5 寸仪表") {
            val intent = Intent(context, DashboardForegroundService::class.java).apply {
                action = ACTION_START
                putExtra(EXTRA_TITLE, title)
            }
            runCatching {
                ContextCompat.startForegroundService(context, intent)
            }
        }

        fun updateNotification(
            context: Context,
            statusText: String,
            title: String = "NinebotDash 正在投屏到九号仪表"
        ) {
            val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager ?: return
            val active = runCatching {
                nm.activeNotifications.any { it.id == NOTIFICATION_ID }
            }.getOrDefault(false)
            if (active) {
                nm.notify(NOTIFICATION_ID, buildNotification(context, statusText, title))
            }
        }

        fun stop(context: Context) {
            runCatching {
                context.stopService(Intent(context, DashboardForegroundService::class.java))
            }
        }

        private fun buildNotification(
            context: Context,
            text: String,
            title: String = "NinebotDash 正在投屏到九号仪表"
        ): Notification {
            val openIntent = Intent(context, MainActivity::class.java).apply {
                flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            val openPending = PendingIntent.getActivity(
                context, 0, openIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )

            val stopIntent = Intent(context, DashboardForegroundService::class.java).apply {
                action = ACTION_STOP
            }
            val stopPending = PendingIntent.getService(
                context, 1, stopIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )

            return NotificationCompat.Builder(context, CHANNEL_ID)
                .setSmallIcon(android.R.drawable.stat_sys_data_bluetooth)
                .setContentTitle(title)
                .setContentText(text)
                .setOngoing(true)
                .setOnlyAlertOnce(true)
                .setContentIntent(openPending)
                .addAction(android.R.drawable.ic_media_pause, "停止投屏", stopPending)
                .setPriority(NotificationCompat.PRIORITY_LOW)
                .build()
        }
    }

    private var wakeLock: PowerManager.WakeLock? = null
    private var wifiLock: WifiManager.WifiLock? = null

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        ensureChannel()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_STOP -> {
                DashboardRuntime.get(this).stopNinebotStreaming()
                stopSelf()
                return START_NOT_STICKY
            }

            else -> {
                val title = intent?.getStringExtra(EXTRA_TITLE) ?: "NinebotDash 正在投屏到九号仪表"
                val statusText = intent?.getStringExtra(EXTRA_STATUS_TEXT) ?: "后台锁屏运行中，正在向仪表投屏"
                startForegroundSafe(buildNotification(this, statusText, title))
                acquireLocks()
                return START_STICKY
            }
        }
    }

    override fun onDestroy() {
        releaseLocks()
        super.onDestroy()
    }

    private fun startForegroundSafe(notification: Notification) {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            var fgsType = ServiceInfo.FOREGROUND_SERVICE_TYPE_CONNECTED_DEVICE
            val hasLoc = ContextCompat.checkSelfPermission(this, Manifest.permission.ACCESS_FINE_LOCATION) ==
                PackageManager.PERMISSION_GRANTED ||
                ContextCompat.checkSelfPermission(this, Manifest.permission.ACCESS_COARSE_LOCATION) ==
                PackageManager.PERMISSION_GRANTED
            if (hasLoc) {
                fgsType = fgsType or ServiceInfo.FOREGROUND_SERVICE_TYPE_LOCATION
            }
            try {
                ServiceCompat.startForeground(this, NOTIFICATION_ID, notification, fgsType)
            } catch (_: SecurityException) {
                // Fallback to specialUse if runtime nearby/location permissions aren't granted yet on API 34+
                val fallbackType = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
                    ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE
                } else {
                    0
                }
                ServiceCompat.startForeground(this, NOTIFICATION_ID, notification, fallbackType)
            }
        } else {
            startForeground(NOTIFICATION_ID, notification)
        }
    }

    private fun acquireLocks() {
        if (wakeLock == null) {
            val pm = getSystemService(Context.POWER_SERVICE) as? PowerManager
            wakeLock = pm?.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "NinebotDash::StreamWakeLock")?.apply {
                setReferenceCounted(false)
                acquire(6 * 60 * 60 * 1000L) // 6h safety cap
            }
        }
        if (wifiLock == null) {
            val wm = applicationContext.getSystemService(Context.WIFI_SERVICE) as? WifiManager
            val mode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
                WifiManager.WIFI_MODE_FULL_LOW_LATENCY
            } else {
                @Suppress("DEPRECATION")
                WifiManager.WIFI_MODE_FULL_HIGH_PERF
            }
            wifiLock = wm?.createWifiLock(mode, "NinebotDash::WifiLowLatencyLock")?.apply {
                setReferenceCounted(false)
                acquire()
            }
        }
    }

    private fun releaseLocks() {
        runCatching { wakeLock?.takeIf { it.isHeld }?.release() }
        wakeLock = null
        runCatching { wifiLock?.takeIf { it.isHeld }?.release() }
        wifiLock = null
    }

    private fun ensureChannel() {
        val nm = getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager ?: return
        if (nm.getNotificationChannel(CHANNEL_ID) == null) {
            val ch = NotificationChannel(
                CHANNEL_ID,
                "仪表投屏后台保活",
                NotificationManager.IMPORTANCE_LOW
            ).apply {
                description = "保持锁屏或后台期间九号仪表投屏稳定运行"
                setShowBadge(false)
            }
            nm.createNotificationChannel(ch)
        }
    }
}
