// Copyright (c) 2026 Fancy (zyfzsi) <https://github.com/zyfzsi/NinebotDash>
// SPDX-License-Identifier: GPL-3.0-only
// Licensed under the GNU General Public License v3.0 with additional terms under Section 7 (see NOTICE).

package com.zyfzsi.ninebotdash.ui

import android.graphics.Bitmap
import androidx.compose.animation.animateColorAsState
import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.aspectRatio
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.navigationBarsPadding
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.OpenInNew
import androidx.compose.material.icons.filled.Brush
import androidx.compose.material.icons.filled.CheckCircle
import androidx.compose.material.icons.filled.Person
import androidx.compose.material.icons.filled.Warning
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.HorizontalDivider
import androidx.compose.material3.Icon
import androidx.compose.material3.ModalBottomSheet
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.material3.rememberModalBottomSheetState
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.zyfzsi.ninebotdash.core.navigation.NavigationHUDState
import com.zyfzsi.ninebotdash.core.navigation.NavigationManeuver
import com.zyfzsi.ninebotdash.core.navigation.NavigationMapPoint
import com.zyfzsi.ninebotdash.core.navigation.NavigationStatus
import com.zyfzsi.ninebotdash.core.navigation.NavigationTravelMode
import com.zyfzsi.ninebotdash.core.stream.NinebotDashboardModel
import com.zyfzsi.ninebotdash.core.telemetry.DashboardTheme
import com.zyfzsi.ninebotdash.core.telemetry.TelemetrySnapshot
import com.zyfzsi.ninebotdash.core.telemetry.TelemetrySource
import com.zyfzsi.ninebotdash.core.telemetry.TirePressureReading
import com.zyfzsi.ninebotdash.renderer.AndroidDashboardRenderer
import com.zyfzsi.ninebotdash.renderer.DashScreenProfile
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext

private enum class GalleryCategory { ALL, OFFICIAL, COMMUNITY }

private enum class GalleryPreviewScenario(val label: String) {
    BLE_POWER("实车功率"),
    GPS_ONLY("纯手机测速"),
    NAVIGATION("高德导航");

    fun makeSnapshot(): TelemetrySnapshot {
        val now = System.currentTimeMillis()
        return when (this) {
            BLE_POWER -> TelemetrySnapshot(
                speedKmh = 48.2,
                maxSpeedKmh = 64.5,
                avgSpeedKmh = 36.8,
                tripDistanceKm = 12.64,
                tripDurationSec = 1245.0,
                altitudeMeters = 42.0,
                headingDegrees = 128.0,
                gpsAccuracyMeters = 3.2,
                hasGPSFix = true,
                longitudinalG = 0.34,
                telemetrySource = TelemetrySource.VEHICLE_BLE,
                vehiclePowerWatts = 1480.0,
                peakPowerWatts = 2850.0,
                peakRegenWatts = -720.0,
                vehicleBatteryPercent = 84,
                vehicleRangeKm = 61.2,
                vehicleMainPowerOn = true,
                bleConnected = true,
                batteryLevel = 0.84,
                speedHistory = listOf(12.0, 22.0, 31.0, 38.0, 44.0, 48.0, 52.0, 49.0, 46.0, 48.2),
                timestampMs = now,
                isSimulated = false,
                dashboardConnected = true,
                maxScaleKmh = 80.0,
                tirePressure = TirePressureReading.SAMPLE_PREVIEW
            )
            GPS_ONLY -> TelemetrySnapshot(
                speedKmh = 52.4,
                maxSpeedKmh = 61.8,
                avgSpeedKmh = 35.4,
                tripDistanceKm = 8.42,
                tripDurationSec = 856.0,
                altitudeMeters = 118.0,
                headingDegrees = 215.0,
                gpsAccuracyMeters = 4.2,
                hasGPSFix = true,
                longitudinalG = 0.36,
                telemetrySource = TelemetrySource.GPS_IMU,
                vehiclePowerWatts = null,
                peakPowerWatts = 0.0,
                peakRegenWatts = 0.0,
                vehicleBatteryPercent = null,
                vehicleRangeKm = null,
                vehicleMainPowerOn = null,
                bleConnected = false,
                batteryLevel = 0.88,
                speedHistory = listOf(18.0, 26.0, 35.0, 42.0, 49.0, 55.0, 51.0, 52.4),
                timestampMs = now,
                isSimulated = false,
                dashboardConnected = true,
                maxScaleKmh = 80.0
            )
            NAVIGATION -> TelemetrySnapshot(
                speedKmh = 43.2,
                maxSpeedKmh = 62.4,
                avgSpeedKmh = 34.8,
                tripDistanceKm = 6.84,
                tripDurationSec = 720.0,
                altitudeMeters = 44.0,
                headingDegrees = 311.0,
                gpsAccuracyMeters = 3.4,
                hasGPSFix = true,
                longitudinalG = 0.24,
                telemetrySource = TelemetrySource.VEHICLE_BLE,
                vehiclePowerWatts = 1620.0,
                peakPowerWatts = 2940.0,
                peakRegenWatts = -640.0,
                vehicleBatteryPercent = 84,
                vehicleRangeKm = 56.4,
                vehicleMainPowerOn = true,
                bleConnected = true,
                batteryLevel = 0.86,
                speedHistory = listOf(18.0, 24.0, 30.0, 34.0, 39.0, 44.0, 41.0, 43.2),
                timestampMs = now,
                isSimulated = false,
                dashboardConnected = true,
                maxScaleKmh = 80.0,
                navigation = NavigationHUDState(
                    status = NavigationStatus.NAVIGATING,
                    travelMode = NavigationTravelMode.ELECTROBIKE,
                    destinationName = "王府井步行街",
                    maneuver = NavigationManeuver.LEFT,
                    nextTurnDistanceMeters = 120.0,
                    nextRoadName = "阜荣街辅路",
                    remainingDistanceMeters = 6400.0,
                    remainingDurationSeconds = 1180.0,
                    mapHeadingDeg = 311.0,
                    upcomingPoints = listOf(
                        NavigationMapPoint(0.0, 0.0),
                        NavigationMapPoint(0.0, -56.0),
                        NavigationMapPoint(-58.0, -56.0)
                    ),
                    passedPoints = listOf(
                        NavigationMapPoint(0.0, 52.0),
                        NavigationMapPoint(0.0, 0.0)
                    ),
                    hasNextTurnPoint = true,
                    nextTurnX = 0.0,
                    nextTurnY = -56.0,
                    simpleMode = false
                ),
                tirePressure = TirePressureReading.SAMPLE_PREVIEW
            )
        }
    }
}

private enum class GalleryPreviewScreen(val label: String, val profile: DashScreenProfile) {
    FIVE_INCH("九号 5\"", DashScreenProfile.FIVE_INCH),
    FOUR_THREE_INCH("九号 4.3\"", DashScreenProfile.FOUR_THREE_INCH),
    SEVEN_INCH("九号 7\"", DashScreenProfile.SEVEN_INCH),
    ZEEHO_SIX_TWO_INCH("极核 6.2\"", DashScreenProfile.ZEEHO_SIX_TWO_INCH),
    ZEEHO_CLEAN("极核预适配", DashScreenProfile.CLEAN_FULL_SCREEN);

    companion object {
        fun fromModel(model: NinebotDashboardModel): GalleryPreviewScreen = when (model) {
            NinebotDashboardModel.FIVE_INCH -> FIVE_INCH
            NinebotDashboardModel.FOUR_THREE_INCH -> FOUR_THREE_INCH
            NinebotDashboardModel.SEVEN_INCH -> SEVEN_INCH
            NinebotDashboardModel.ZEEHO_SIX_TWO_INCH -> ZEEHO_SIX_TWO_INCH
        }
    }
}

@OptIn(ExperimentalMaterial3Api::class, ExperimentalLayoutApi::class)
@Composable
fun ThemeGallerySheet(
    selectedTheme: DashboardTheme,
    currentDashboardModel: NinebotDashboardModel,
    onApplyTheme: (DashboardTheme) -> Unit,
    onOpenUrl: (String) -> Unit,
    onDismiss: () -> Unit
) {
    val context = LocalContext.current
    val sheetState = rememberModalBottomSheetState(skipPartiallyExpanded = true)
    val previewRenderer = remember(context) { AndroidDashboardRenderer(context.applicationContext) }

    var inspectedTheme by remember { mutableStateOf(selectedTheme) }
    var selectedCategory by remember { mutableStateOf(GalleryCategory.ALL) }
    var previewScenario by remember { mutableStateOf(GalleryPreviewScenario.BLE_POWER) }
    var previewScreen by remember { mutableStateOf(GalleryPreviewScreen.fromModel(currentDashboardModel)) }
    var showKeepoutGuides by remember { mutableStateOf(false) }
    var previewBitmap by remember { mutableStateOf<Bitmap?>(null) }

    LaunchedEffect(inspectedTheme, previewScenario, previewScreen, showKeepoutGuides) {
        val snap = previewScenario.makeSnapshot()
        val rendered = withContext(Dispatchers.Default) {
            previewRenderer.renderStandaloneBitmap(
                snapshot = snap,
                theme = inspectedTheme,
                screenProfile = previewScreen.profile,
                drawKeepoutGuides = showKeepoutGuides
            )
        }
        previewBitmap = rendered
    }

    val filteredThemes = when (selectedCategory) {
        GalleryCategory.ALL -> DashboardTheme.entries
        GalleryCategory.OFFICIAL -> DashboardTheme.officialThemes
        GalleryCategory.COMMUNITY -> DashboardTheme.communityThemes
    }
    val previewAspect = (previewScreen.profile.width / previewScreen.profile.height.coerceAtLeast(1.0)).toFloat()
    val isPreviewCovered = previewScreen.profile.isCoveredBy(inspectedTheme.compatibility)
    val isCurrentModelCompatible = inspectedTheme.compatibility.supports(currentDashboardModel)

    ModalBottomSheet(
        onDismissRequest = onDismiss,
        sheetState = sheetState,
        containerColor = DashColors.BgObsidian
    ) {
        Column(
            modifier = Modifier
                .fillMaxWidth()
                .navigationBarsPadding()
        ) {
            // Header row
            Row(
                modifier = Modifier
                    .fillMaxWidth()
                    .padding(horizontal = 20.dp, vertical = 4.dp),
                verticalAlignment = Alignment.CenterVertically
            ) {
                Text(
                    "仪表主题画廊",
                    color = DashColors.TextPrimary,
                    fontWeight = FontWeight.Bold,
                    fontSize = 20.sp,
                    modifier = Modifier.weight(1f)
                )
                TextButton(onClick = onDismiss) {
                    Text("关闭", color = DashColors.Cyan, fontWeight = FontWeight.SemiBold)
                }
            }

            Column(
                modifier = Modifier
                    .weight(1f, fill = false)
                    .verticalScroll(rememberScrollState())
                    .padding(horizontal = 16.dp),
                verticalArrangement = Arrangement.spacedBy(12.dp)
            ) {
                // Live interactive preview + detail card
                Surface(
                    color = DashColors.CardSurface,
                    shape = DashShapes.Card,
                    border = BorderStroke(1.dp, DashColors.CardBorder)
                ) {
                    Column(
                        modifier = Modifier.fillMaxWidth().padding(12.dp),
                        verticalArrangement = Arrangement.spacedBy(10.dp)
                    ) {
                        Box(
                            modifier = Modifier
                                .fillMaxWidth()
                                .aspectRatio(previewAspect)
                                .clip(DashShapes.Inner)
                                .background(Color.Black),
                            contentAlignment = Alignment.Center
                        ) {
                            val bmp = previewBitmap
                            if (bmp != null) {
                                Image(
                                    bitmap = bmp.asImageBitmap(),
                                    contentDescription = "主题画廊预览",
                                    contentScale = ContentScale.Fit,
                                    modifier = Modifier.fillMaxSize()
                                )
                            } else {
                                CircularProgressIndicator(
                                    color = DashColors.Cyan,
                                    strokeWidth = 2.dp,
                                    modifier = Modifier.size(24.dp)
                                )
                            }

                            Row(
                                modifier = Modifier.align(Alignment.TopStart).padding(8.dp),
                                horizontalArrangement = Arrangement.spacedBy(6.dp)
                            ) {
                                GalleryOverlayTag(
                                    text = previewScreen.label,
                                    dotColor = if (isPreviewCovered) DashColors.Green else DashColors.Amber
                                )
                                if (!isPreviewCovered) {
                                    GalleryOverlayTag(text = "未声明适配此屏", dotColor = DashColors.Amber)
                                }
                            }
                            GalleryOverlayTag(
                                text = if (showKeepoutGuides) "避让框：开" else "避让框",
                                dotColor = if (showKeepoutGuides) DashColors.Red else DashColors.TextTertiary,
                                modifier = Modifier
                                    .align(Alignment.TopEnd)
                                    .padding(8.dp)
                                    .clickable { showKeepoutGuides = !showKeepoutGuides }
                            )
                        }

                        ChipRow(
                            options = GalleryPreviewScenario.entries.map { it to it.label },
                            selected = previewScenario,
                            onSelect = { previewScenario = it }
                        )
                        ChipRow(
                            options = GalleryPreviewScreen.entries.map { it to it.label },
                            selected = previewScreen,
                            onSelect = { previewScreen = it }
                        )

                        HorizontalDivider(color = DashColors.Separator, thickness = 0.7.dp)

                        // Theme metadata & rich description
                        Row(
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.spacedBy(8.dp)
                        ) {
                            Text(
                                inspectedTheme.displayName,
                                color = DashColors.TextPrimary,
                                fontWeight = FontWeight.Bold,
                                fontSize = 18.sp
                            )
                            Pill(
                                inspectedTheme.tier.displayName,
                                if (inspectedTheme.isCommunity) DashColors.Purple else DashColors.Cyan
                            )
                            if (inspectedTheme == selectedTheme) {
                                Pill("使用中", DashColors.Green)
                            }
                        }

                        // Author attribution + allowlisted GitHub link
                        Row(
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.spacedBy(8.dp)
                        ) {
                            Icon(
                                Icons.Default.Person,
                                contentDescription = null,
                                tint = DashColors.TextSecondary,
                                modifier = Modifier.size(15.dp)
                            )
                            Text(
                                "作者：${inspectedTheme.author}",
                                color = DashColors.TextSecondary,
                                fontSize = 12.5.sp,
                                fontWeight = FontWeight.Medium
                            )
                            val githubUrl = inspectedTheme.authorUrl
                            if (githubUrl != null && githubUrl.startsWith("https://github.com/")) {
                                Row(
                                    modifier = Modifier
                                        .clip(DashShapes.Pill)
                                        .background(DashColors.Cyan.copy(alpha = 0.14f))
                                        .clickable { onOpenUrl(githubUrl) }
                                        .padding(horizontal = 8.dp, vertical = 3.dp),
                                    verticalAlignment = Alignment.CenterVertically,
                                    horizontalArrangement = Arrangement.spacedBy(3.dp)
                                ) {
                                    Text(
                                        "GitHub",
                                        color = DashColors.Cyan,
                                        fontSize = 11.sp,
                                        fontWeight = FontWeight.SemiBold
                                    )
                                    Icon(
                                        Icons.AutoMirrored.Filled.OpenInNew,
                                        contentDescription = "打开 GitHub 主页",
                                        tint = DashColors.Cyan,
                                        modifier = Modifier.size(11.dp)
                                    )
                                }
                            }
                        }

                        Text(
                            inspectedTheme.themeDescription,
                            color = DashColors.TextPrimary.copy(alpha = 0.9f),
                            fontSize = 13.sp,
                            lineHeight = 19.sp
                        )

                        // Explicit Brand & Screen Compatibility Matrix
                        Column(
                            modifier = Modifier
                                .fillMaxWidth()
                                .clip(DashShapes.Small)
                                .background(DashColors.BgObsidian.copy(alpha = 0.72f))
                                .padding(10.dp),
                            verticalArrangement = Arrangement.spacedBy(6.dp)
                        ) {
                            CompatibilityTagRow("适配品牌") {
                                inspectedTheme.compatibility.brands.forEach { brand ->
                                    Pill(
                                        brand.badgeLabel,
                                        if (brand.isCastingSupported) DashColors.Green else DashColors.Blue
                                    )
                                }
                                if (inspectedTheme.compatibility.supportsAllBrands) {
                                    Pill("全品牌自适应", DashColors.Cyan)
                                }
                            }
                            CompatibilityTagRow("适配尺寸") {
                                inspectedTheme.compatibility.screens.forEach { sz ->
                                    val isCur = sz == currentDashboardModel.screenSize
                                    Pill(sz.displayName, if (isCur) DashColors.Cyan else DashColors.TextSecondary)
                                }
                                if (inspectedTheme.compatibility.supportsAllScreens) {
                                    Pill("全尺寸响应式", DashColors.Green)
                                }
                            }
                            CompatibilityTagRow("特性标签") {
                                if (inspectedTheme.capabilities.supportsNavigation) {
                                    Pill("高德导航热插拔", DashColors.Cyan)
                                }
                                if (inspectedTheme.isLightAppearance) {
                                    Pill("强光浅色底", DashColors.Amber)
                                } else {
                                    Pill("深色座舱", DashColors.TextSecondary)
                                }
                                if (inspectedTheme.isContinuousDynamic) {
                                    Pill("常驻动效", DashColors.Purple)
                                }
                            }
                        }

                        if (!isCurrentModelCompatible) {
                            Row(
                                horizontalArrangement = Arrangement.spacedBy(6.dp),
                                verticalAlignment = Alignment.CenterVertically
                            ) {
                                Icon(
                                    Icons.Default.Warning,
                                    contentDescription = null,
                                    tint = DashColors.Amber,
                                    modifier = Modifier.size(15.dp)
                                )
                                Text(
                                    "当前设置为「${currentDashboardModel.displayName}」，该主题未声明适配此尺寸，切换后将使用兜底缩放。",
                                    color = DashColors.Amber,
                                    fontSize = 11.5.sp,
                                    lineHeight = 16.sp
                                )
                            }
                        }
                    }
                }

                // Category tabs
                ChipRow(
                    options = listOf(
                        GalleryCategory.ALL to "全部 (${DashboardTheme.entries.size})",
                        GalleryCategory.OFFICIAL to "官方 (${DashboardTheme.officialThemes.size})",
                        GalleryCategory.COMMUNITY to "社区 (${DashboardTheme.communityThemes.size})"
                    ),
                    selected = selectedCategory,
                    onSelect = { cat ->
                        selectedCategory = cat
                        val list = when (cat) {
                            GalleryCategory.ALL -> DashboardTheme.entries
                            GalleryCategory.OFFICIAL -> DashboardTheme.officialThemes
                            GalleryCategory.COMMUNITY -> DashboardTheme.communityThemes
                        }
                        if (list.isNotEmpty() && !list.contains(inspectedTheme)) {
                            inspectedTheme = list.first()
                        }
                    }
                )

                if (filteredThemes.isEmpty()) {
                    Surface(
                        color = DashColors.CardSurface,
                        shape = DashShapes.Card,
                        border = BorderStroke(1.dp, DashColors.Purple.copy(alpha = 0.35f))
                    ) {
                        Column(
                            modifier = Modifier.fillMaxWidth().padding(16.dp),
                            verticalArrangement = Arrangement.spacedBy(8.dp)
                        ) {
                            Text(
                                "欢迎共创社区主题",
                                color = DashColors.TextPrimary,
                                fontWeight = FontWeight.Bold,
                                fontSize = 16.sp
                            )
                            Text(
                                "首批社区投稿仪表主题将随后续版本收录于此。基于 FluxCluster 单文件矢量引擎，只需提交 1 个 Swift 主题文件即可自动同步 iOS / Android 双端并适配多尺寸及跨品牌车型。",
                                color = DashColors.TextSecondary,
                                fontSize = 12.5.sp,
                                lineHeight = 18.sp
                            )
                            Button(
                                onClick = { onOpenUrl("https://github.com/zyfzsi/NinebotDash") },
                                modifier = Modifier.fillMaxWidth().height(42.dp),
                                shape = DashShapes.Small,
                                colors = ButtonDefaults.buttonColors(
                                    containerColor = DashColors.Purple.copy(alpha = 0.20f),
                                    contentColor = DashColors.Purple
                                )
                            ) {
                                Icon(Icons.AutoMirrored.Filled.OpenInNew, null, modifier = Modifier.size(15.dp))
                                Spacer(Modifier.width(6.dp))
                                Text("前往 GitHub 了解投稿规范", fontWeight = FontWeight.SemiBold, fontSize = 13.5.sp)
                            }
                        }
                    }
                } else {
                    Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
                        filteredThemes.forEach { theme ->
                            GalleryThemeCardRow(
                                theme = theme,
                                isInspected = theme == inspectedTheme,
                                isActive = theme == selectedTheme,
                                currentModel = currentDashboardModel,
                                onClick = { inspectedTheme = theme }
                            )
                        }
                    }
                }
                Spacer(Modifier.height(4.dp))
            }

            // Bottom apply CTA
            val isAlreadyActive = inspectedTheme == selectedTheme
            Box(
                modifier = Modifier
                    .fillMaxWidth()
                    .background(DashColors.BgObsidian)
                    .padding(horizontal = 16.dp, vertical = 10.dp)
            ) {
                Button(
                    onClick = {
                        if (!isAlreadyActive) {
                            onApplyTheme(inspectedTheme)
                        }
                        onDismiss()
                    },
                    modifier = Modifier.fillMaxWidth().height(50.dp),
                    shape = RoundedCornerShape(16.dp),
                    colors = ButtonDefaults.buttonColors(
                        containerColor = if (isAlreadyActive) DashColors.CardSurfaceHigh else DashColors.Cyan,
                        contentColor = if (isAlreadyActive) DashColors.TextSecondary else DashColors.OnCyan
                    )
                ) {
                    Icon(
                        if (isAlreadyActive) Icons.Default.CheckCircle else Icons.Default.Brush,
                        contentDescription = null,
                        modifier = Modifier.size(18.dp)
                    )
                    Spacer(Modifier.width(8.dp))
                    Text(
                        if (isAlreadyActive) "当前已使用「${inspectedTheme.displayName}」"
                        else "切换为「${inspectedTheme.displayName}」",
                        fontWeight = FontWeight.SemiBold,
                        fontSize = 15.sp
                    )
                }
            }
        }
    }
}

@OptIn(ExperimentalLayoutApi::class)
@Composable
private fun CompatibilityTagRow(label: String, content: @Composable () -> Unit) {
    Row(
        modifier = Modifier.fillMaxWidth(),
        verticalAlignment = Alignment.Top,
        horizontalArrangement = Arrangement.spacedBy(8.dp)
    ) {
        Text(
            label,
            color = DashColors.TextTertiary,
            fontSize = 11.5.sp,
            fontWeight = FontWeight.SemiBold,
            modifier = Modifier.width(52.dp).padding(top = 3.dp)
        )
        FlowRow(
            modifier = Modifier.weight(1f),
            horizontalArrangement = Arrangement.spacedBy(6.dp),
            verticalArrangement = Arrangement.spacedBy(6.dp)
        ) {
            content()
        }
    }
}

@Composable
private fun GalleryThemeCardRow(
    theme: DashboardTheme,
    isInspected: Boolean,
    isActive: Boolean,
    currentModel: NinebotDashboardModel,
    onClick: () -> Unit
) {
    val compatible = theme.compatibility.supports(currentModel)
    val borderColor by animateColorAsState(
        if (isInspected) DashColors.Cyan else DashColors.CardBorder,
        label = "galleryCardBorder"
    )
    Column(
        modifier = Modifier
            .fillMaxWidth()
            .clip(DashShapes.Inner)
            .background(if (isInspected) DashColors.Cyan.copy(alpha = 0.09f) else DashColors.CardSurface)
            .border(if (isInspected) 1.5.dp else 1.dp, borderColor, DashShapes.Inner)
            .clickable(onClick = onClick)
            .padding(horizontal = 14.dp, vertical = 12.dp),
        verticalArrangement = Arrangement.spacedBy(6.dp)
    ) {
        Row(
            modifier = Modifier.fillMaxWidth(),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(6.dp)
        ) {
            Text(
                theme.displayName,
                color = if (isInspected) DashColors.Cyan else DashColors.TextPrimary,
                fontWeight = FontWeight.Bold,
                fontSize = 15.sp,
                maxLines = 1,
                overflow = TextOverflow.Ellipsis
            )
            Pill(theme.tier.shortBadge, if (theme.isCommunity) DashColors.Purple else DashColors.Cyan)
            if (theme.isLightAppearance) Pill("浅色", DashColors.Amber)
            if (theme.isContinuousDynamic) Pill("动态", DashColors.Purple)
            Spacer(Modifier.weight(1f))
            if (isActive) {
                Row(
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(3.dp)
                ) {
                    Icon(Icons.Default.CheckCircle, null, tint = DashColors.Green, modifier = Modifier.size(14.dp))
                    Text("使用中", color = DashColors.Green, fontSize = 11.5.sp, fontWeight = FontWeight.SemiBold)
                }
            } else if (isInspected) {
                Text("预览中", color = DashColors.Cyan, fontSize = 11.5.sp, fontWeight = FontWeight.SemiBold)
            }
        }

        Text(
            theme.themeDescription,
            color = DashColors.TextSecondary,
            fontSize = 12.sp,
            lineHeight = 17.sp,
            maxLines = 2,
            overflow = TextOverflow.Ellipsis
        )

        Row(
            modifier = Modifier.fillMaxWidth(),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(6.dp)
        ) {
            Text(
                "by ${theme.author}",
                color = DashColors.TextTertiary,
                fontSize = 11.sp,
                fontWeight = FontWeight.Medium
            )
            Text("·", color = DashColors.TextTertiary, fontSize = 11.sp)
            Text(
                theme.compatibility.compactScreensSummary,
                color = if (compatible) DashColors.TextSecondary else DashColors.Amber,
                fontSize = 11.sp,
                fontWeight = FontWeight.Medium
            )
            Spacer(Modifier.weight(1f))
            Text(
                theme.compatibility.compactBrandsSummary,
                color = DashColors.TextTertiary,
                fontSize = 11.sp,
                maxLines = 1,
                overflow = TextOverflow.Ellipsis
            )
        }
    }
}

@Composable
private fun GalleryOverlayTag(text: String, dotColor: Color, modifier: Modifier = Modifier) {
    Row(
        modifier = modifier
            .clip(DashShapes.Pill)
            .background(Color.Black.copy(alpha = 0.62f))
            .padding(horizontal = 8.dp, vertical = 4.dp),
        verticalAlignment = Alignment.CenterVertically,
        horizontalArrangement = Arrangement.spacedBy(5.dp)
    ) {
        Box(Modifier.size(6.dp).clip(CircleShape).background(dotColor))
        Text(text, color = Color.White.copy(alpha = 0.92f), fontSize = 10.5.sp, fontWeight = FontWeight.SemiBold)
    }
}
