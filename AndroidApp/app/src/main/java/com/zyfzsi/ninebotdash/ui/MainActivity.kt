// Copyright (c) 2026 Fancy (zyfzsi) <https://github.com/zyfzsi/NinebotDash>
// SPDX-License-Identifier: GPL-3.0-only
// Licensed under the GNU General Public License v3.0 with additional terms under Section 7 (see NOTICE).

package com.zyfzsi.ninebotdash.ui

import android.Manifest
import android.content.ClipData
import android.content.ClipboardManager
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.provider.Settings
import android.view.WindowManager
import android.widget.Toast
import androidx.activity.ComponentActivity
import androidx.activity.SystemBarStyle
import androidx.activity.compose.setContent
import androidx.activity.enableEdgeToEdge
import androidx.activity.result.contract.ActivityResultContracts
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.collectAsState
import androidx.compose.runtime.getValue
import androidx.core.content.FileProvider
import com.zyfzsi.ninebotdash.ble.AndroidBleTransport
import com.zyfzsi.ninebotdash.service.DashboardRuntime
import com.zyfzsi.ninebotdash.stream.NinebotP2pManager

class MainActivity : ComponentActivity() {

    private lateinit var runtime: DashboardRuntime

    private val permissionLauncher = registerForActivityResult(
        ActivityResultContracts.RequestMultiplePermissions()
    ) { results ->
        runtime.onPermissionsUpdated()
        val denied = results.filterValues { !it }.keys
        if (denied.isNotEmpty()) {
            runtime.appendLog("部分权限未授予：${denied.joinToString()}", "SYS")
        }
    }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        enableEdgeToEdge(
            statusBarStyle = SystemBarStyle.dark(android.graphics.Color.TRANSPARENT),
            navigationBarStyle = SystemBarStyle.dark(android.graphics.Color.TRANSPARENT)
        )
        runtime = DashboardRuntime.get(this)

        setContent {
            NinebotDashTheme {
                val state by runtime.uiState.collectAsState()
                LaunchedEffect(state.isStreamingToNinebot) {
                    if (state.isStreamingToNinebot) {
                        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                    } else {
                        window.clearFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
                    }
                }

                MainScreen(
                    runtime = runtime,
                    onRequestP2pPermissions = { requestP2pPermissions() },
                    onRequestBlePermissions = { requestBlePermissions() },
                    onRequestLocationPermissions = { requestLocationAndNotificationPermissions() },
                    onCopyText = { label, text -> copyToClipboard(label, text) },
                    onOpenUrl = { url -> openUrl(url) },
                    onShareLogsFile = { shareDiagnosticLogFile() },
                    onOpenBatteryOptimization = { openBatterySettings() }
                )
            }
        }
    }

    override fun onStart() {
        super.onStart()
        runtime.setAppForeground(true)
    }

    override fun onStop() {
        super.onStop()
        runtime.setAppForeground(false)
    }

    private fun requestP2pPermissions() {
        val perms = buildList {
            addAll(NinebotP2pManager.requiredPermissions())
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                add(Manifest.permission.POST_NOTIFICATIONS)
            }
        }.distinct().toTypedArray()
        permissionLauncher.launch(perms)
    }

    private fun requestBlePermissions() {
        permissionLauncher.launch(AndroidBleTransport.requiredPermissions())
    }

    private fun requestLocationAndNotificationPermissions() {
        val perms = buildList {
            add(Manifest.permission.ACCESS_FINE_LOCATION)
            add(Manifest.permission.ACCESS_COARSE_LOCATION)
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                add(Manifest.permission.POST_NOTIFICATIONS)
            }
        }.toTypedArray()
        permissionLauncher.launch(perms)
    }

    private fun copyToClipboard(label: String, text: String) {
        val cm = getSystemService(Context.CLIPBOARD_SERVICE) as? ClipboardManager ?: return
        cm.setPrimaryClip(ClipData.newPlainText(label, text))
        Toast.makeText(this, "已复制$label", Toast.LENGTH_SHORT).show()
    }

    private fun openUrl(url: String) {
        runCatching {
            startActivity(Intent(Intent.ACTION_VIEW, Uri.parse(url)))
        }.onFailure {
            Toast.makeText(this, "无法打开浏览器：$url", Toast.LENGTH_SHORT).show()
        }
    }

    private fun shareDiagnosticLogFile() {
        val file = runtime.exportDiagnosticFile() ?: run {
            Toast.makeText(this, "生成日志文件失败", Toast.LENGTH_SHORT).show()
            return
        }
        val uri = FileProvider.getUriForFile(this, "${packageName}.fileprovider", file)
        val shareIntent = Intent(Intent.ACTION_SEND).apply {
            type = "text/plain"
            putExtra(Intent.EXTRA_STREAM, uri)
            putExtra(Intent.EXTRA_SUBJECT, "NinebotDash Android 诊断日志")
            addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
        }
        startActivity(Intent.createChooser(shareIntent, "导出 NinebotDash 诊断日志 (.txt)"))
    }

    private fun openBatterySettings() {
        val intent = Intent(Settings.ACTION_IGNORE_BATTERY_OPTIMIZATION_SETTINGS)
        runCatching { startActivity(intent) }.onFailure {
            runCatching {
                startActivity(Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                    data = Uri.fromParts("package", packageName, null)
                })
            }
        }
    }
}
