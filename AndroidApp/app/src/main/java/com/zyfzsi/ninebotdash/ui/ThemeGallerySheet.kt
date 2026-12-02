// Copyright (c) 2026 Fancy (zyfzsi) <https://github.com/zyfzsi/NinebotDash>
// SPDX-License-Identifier: GPL-3.0-only
// Licensed under the GNU General Public License v3.0 with additional terms under Section 7 (see NOTICE).

package com.zyfzsi.ninebotdash.ui

import android.graphics.Bitmap
import androidx.activity.compose.BackHandler
import androidx.compose.animation.animateColorAsState
import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.Image
import androidx.compose.foundation.background
import androidx.compose.foundation.border
import androidx.compose.foundation.clickable
import androidx.compose.foundation.gestures.detectHorizontalDragGestures
import androidx.compose.foundation.interaction.MutableInteractionSource
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Box
import androidx.compose.foundation.layout.BoxWithConstraints
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.ExperimentalLayoutApi
import androidx.compose.foundation.layout.FlowRow
import androidx.compose.foundation.layout.PaddingValues
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.WindowInsets
import androidx.compose.foundation.layout.aspectRatio
import androidx.compose.foundation.layout.fillMaxHeight
import androidx.compose.foundation.layout.fillMaxSize
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.heightIn
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.safeDrawing
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.layout.windowInsetsPadding
import androidx.compose.foundation.lazy.LazyColumn
import androidx.compose.foundation.lazy.items
import androidx.compose.foundation.lazy.rememberLazyListState
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.CircleShape
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.verticalScroll
import androidx.compose.material.icons.Icons
import androidx.compose.material.icons.automirrored.filled.KeyboardArrowLeft
import androidx.compose.material.icons.automirrored.filled.KeyboardArrowRight
import androidx.compose.material.icons.automirrored.filled.OpenInNew
import androidx.compose.material.icons.filled.ArrowDropDown
import androidx.compose.material.icons.filled.Brush
import androidx.compose.material.icons.filled.Check
import androidx.compose.material.icons.filled.CheckCircle
import androidx.compose.material.icons.filled.Fullscreen
import androidx.compose.material.icons.filled.Person
import androidx.compose.material.icons.filled.Star
import androidx.compose.material.icons.filled.Warning
import androidx.compose.material.icons.outlined.StarBorder
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.DropdownMenu
import androidx.compose.material3.DropdownMenuItem
import androidx.compose.material3.Icon
import androidx.compose.material3.Surface
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.LaunchedEffect
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.rememberUpdatedState
import androidx.compose.runtime.setValue
import androidx.compose.runtime.withFrameNanos
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.draw.clip
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.graphics.asImageBitmap
import androidx.compose.ui.input.pointer.pointerInput
import androidx.compose.ui.layout.ContentScale
import androidx.compose.ui.platform.LocalContext
import androidx.compose.ui.platform.LocalDensity
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.style.TextOverflow
import androidx.compose.ui.unit.Dp
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import androidx.compose.ui.window.Dialog
import androidx.compose.ui.window.DialogProperties
import com.zyfzsi.ninebotdash.core.navigation.NavigationHUDState
import com.zyfzsi.ninebotdash.core.navigation.NavigationManeuver
import com.zyfzsi.ninebotdash.core.navigation.NavigationMapPoint
import com.zyfzsi.ninebotdash.core.navigation.NavigationStatus
import com.zyfzsi.ninebotdash.core.navigation.NavigationTravelMode
import com.zyfzsi.ninebotdash.core.stream.NinebotDashboardModel
import com.zyfzsi.ninebotdash.core.telemetry.DashboardTheme
import com.zyfzsi.ninebotdash.core.telemetry.TelemetrySnapshot
import com.zyfzsi.ninebotdash.core.telemetry.TelemetrySource
import com.zyfzsi.ninebotdash.core.telemetry.ThemeFavorites
import com.zyfzsi.ninebotdash.core.telemetry.TirePressureReading
import com.zyfzsi.ninebotdash.renderer.AndroidDashboardRenderer
import com.zyfzsi.ninebotdash.renderer.DashScreenProfile
import kotlinx.coroutines.Dispatchers
import kotlinx.coroutines.withContext

private enum class GalleryCategory(val label: String) {
    ALL("全部"),
    FAVORITES("收藏"),
    OFFICIAL("官方"),
    COMMUNITY("社区");

    fun themes(favorites: Set<DashboardTheme>): List<DashboardTheme> = when (this) {
        ALL -> DashboardTheme.entries
        FAVORITES -> ThemeFavorites.ordered(favorites)
        OFFICIAL -> DashboardTheme.officialThemes
        COMMUNITY -> DashboardTheme.communityThemes
    }
}

private enum class GalleryPreviewScenario(val label: String) {
    BLE_POWER("实车功率"),
    GPS_ONLY("手机测速"),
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

/**
 * Full-screen theme gallery.
 *
 * Layout rules (Issue #20):
 *  - The live preview is pinned and never scrolls away, so the user can browse the list and
 *    watch the preview at the same time.
 *  - Only the theme list scrolls. It lives in its own scroll container, so flinging the list
 *    can never dismiss the page (the old ModalBottomSheet would collapse on a fast downward fling).
 *  - Swipe left / right on the preview (or tap the arrows) to step through themes; tap the
 *    preview to open it full-size.
 *  - Wide windows (tablets, unfolded / landscape) switch to a side-by-side layout.
 */
@Composable
fun ThemeGallerySheet(
    selectedTheme: DashboardTheme,
    favoriteThemes: Set<DashboardTheme>,
    currentDashboardModel: NinebotDashboardModel,
    onApplyTheme: (DashboardTheme) -> Unit,
    onToggleFavorite: (DashboardTheme) -> Unit,
    onOpenUrl: (String) -> Unit,
    onDismiss: () -> Unit
) {
    Dialog(
        onDismissRequest = onDismiss,
        properties = DialogProperties(
            usePlatformDefaultWidth = false,
            decorFitsSystemWindows = false,
            dismissOnClickOutside = false
        )
    ) {
        ThemeGalleryScreen(
            selectedTheme = selectedTheme,
            favoriteThemes = favoriteThemes,
            currentDashboardModel = currentDashboardModel,
            onApplyTheme = onApplyTheme,
            onToggleFavorite = onToggleFavorite,
            onOpenUrl = onOpenUrl,
            onDismiss = onDismiss
        )
    }
}

@Composable
private fun ThemeGalleryScreen(
    selectedTheme: DashboardTheme,
    favoriteThemes: Set<DashboardTheme>,
    currentDashboardModel: NinebotDashboardModel,
    onApplyTheme: (DashboardTheme) -> Unit,
    onToggleFavorite: (DashboardTheme) -> Unit,
    onOpenUrl: (String) -> Unit,
    onDismiss: () -> Unit
) {
    val context = LocalContext.current
    val previewRenderer = remember(context) { AndroidDashboardRenderer(context.applicationContext) }

    var inspectedTheme by remember { mutableStateOf(selectedTheme) }
    var selectedCategory by remember { mutableStateOf(GalleryCategory.ALL) }
    var previewScenario by remember { mutableStateOf(GalleryPreviewScenario.BLE_POWER) }
    var previewScreen by remember { mutableStateOf(GalleryPreviewScreen.fromModel(currentDashboardModel)) }
    var showKeepoutGuides by remember { mutableStateOf(false) }
    var previewBitmap by remember { mutableStateOf<Bitmap?>(null) }
    var isZoomed by remember { mutableStateOf(false) }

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

    val filteredThemes = selectedCategory.themes(favoriteThemes)
    val inspectedIndex = filteredThemes.indexOf(inspectedTheme)
    val stepTheme: (Int) -> Unit = { delta ->
        if (filteredThemes.isNotEmpty()) {
            val base = if (inspectedIndex >= 0) inspectedIndex else 0
            inspectedTheme = filteredThemes[(base + delta).mod(filteredThemes.size)]
        }
    }
    val selectCategory: (GalleryCategory) -> Unit = { cat ->
        selectedCategory = cat
        val list = cat.themes(favoriteThemes)
        if (list.isNotEmpty() && !list.contains(inspectedTheme)) {
            inspectedTheme = list.first()
        }
    }
    // Un-starring the inspected theme inside the「收藏」tab moves the inspection to its
    // neighbour so the preview never points at a vanished card.
    val toggleFavorite: (DashboardTheme) -> Unit = { theme ->
        val before = filteredThemes
        val removing = theme in favoriteThemes
        onToggleFavorite(theme)
        if (selectedCategory == GalleryCategory.FAVORITES && removing && theme == inspectedTheme) {
            val idx = before.indexOf(theme)
            val after = before - theme
            if (idx >= 0 && after.isNotEmpty()) {
                inspectedTheme = after[minOf(idx, after.size - 1)]
            }
        }
    }

    val listState = rememberLazyListState(initialFirstVisibleItemIndex = inspectedIndex.coerceAtLeast(0))
    // Keep the inspected card on screen (e.g. after swiping the preview or switching category).
    LaunchedEffect(inspectedTheme, selectedCategory) {
        val idx = selectedCategory.themes(favoriteThemes).indexOf(inspectedTheme)
        if (idx < 0) return@LaunchedEffect
        withFrameNanos { }
        val info = listState.layoutInfo
        val item = info.visibleItemsInfo.firstOrNull { it.index == idx }
        val fullyVisible = item != null &&
            item.offset >= info.viewportStartOffset &&
            item.offset + item.size <= info.viewportEndOffset
        if (!fullyVisible) {
            listState.animateScrollToItem(idx)
        }
    }

    BackHandler(enabled = isZoomed) { isZoomed = false }

    val previewAspect = (previewScreen.profile.width / previewScreen.profile.height.coerceAtLeast(1.0)).toFloat()
    val isPreviewCovered = previewScreen.profile.isCoveredBy(inspectedTheme.compatibility)

    Box(
        modifier = Modifier
            .fillMaxSize()
            .background(DashColors.BgObsidian)
    ) {
        BoxWithConstraints(
            modifier = Modifier
                .fillMaxSize()
                .windowInsetsPadding(WindowInsets.safeDrawing)
        ) {
            val isWide = maxWidth >= 600.dp && maxWidth > maxHeight
            val availableHeight = maxHeight

            val previewStage: @Composable (Dp) -> Unit = { maxPreviewHeight ->
                GalleryPreviewStage(
                    bitmap = previewBitmap,
                    aspect = previewAspect,
                    maxPreviewHeight = maxPreviewHeight,
                    theme = inspectedTheme,
                    isActive = inspectedTheme == selectedTheme,
                    isFavorite = inspectedTheme in favoriteThemes,
                    onToggleFavorite = { toggleFavorite(inspectedTheme) },
                    positionLabel = if (inspectedIndex >= 0) "${inspectedIndex + 1} / ${filteredThemes.size}" else "",
                    screen = previewScreen,
                    isScreenCovered = isPreviewCovered,
                    onSelectScreen = { previewScreen = it },
                    scenario = previewScenario,
                    onSelectScenario = { previewScenario = it },
                    showKeepoutGuides = showKeepoutGuides,
                    onToggleKeepout = { showKeepoutGuides = !showKeepoutGuides },
                    canStep = filteredThemes.size > 1,
                    onPrev = { stepTheme(-1) },
                    onNext = { stepTheme(1) },
                    onZoom = { isZoomed = true }
                )
            }
            val themeList: @Composable (Modifier, PaddingValues) -> Unit = { modifier, padding ->
                LazyColumn(
                    state = listState,
                    modifier = modifier.fillMaxWidth(),
                    contentPadding = padding,
                    verticalArrangement = Arrangement.spacedBy(8.dp)
                ) {
                    if (filteredThemes.isEmpty()) {
                        item {
                            if (selectedCategory == GalleryCategory.FAVORITES) {
                                FavoritesEmptyCard()
                            } else {
                                CommunityEmptyCard(onOpenUrl)
                            }
                        }
                    } else {
                        items(filteredThemes, key = { it.name }) { theme ->
                            GalleryThemeCardRow(
                                theme = theme,
                                isInspected = theme == inspectedTheme,
                                isActive = theme == selectedTheme,
                                isFavorite = theme in favoriteThemes,
                                currentModel = currentDashboardModel,
                                onOpenUrl = onOpenUrl,
                                onClick = { inspectedTheme = theme },
                                onToggleFavorite = { toggleFavorite(theme) }
                            )
                        }
                    }
                }
            }

            Column(modifier = Modifier.fillMaxSize()) {
                GalleryHeader(onDismiss = onDismiss)

                if (isWide) {
                    Row(
                        modifier = Modifier
                            .weight(1f)
                            .fillMaxWidth()
                            .padding(horizontal = 16.dp),
                        horizontalArrangement = Arrangement.spacedBy(16.dp)
                    ) {
                        Column(
                            modifier = Modifier
                                .weight(1.15f)
                                .fillMaxHeight()
                                .verticalScroll(rememberScrollState())
                                .padding(bottom = 8.dp)
                        ) {
                            previewStage(availableHeight * 0.58f)
                        }
                        Column(modifier = Modifier.weight(1f).fillMaxHeight()) {
                            GalleryCategoryTabs(selected = selectedCategory, favorites = favoriteThemes, onSelect = selectCategory)
                            Spacer(Modifier.height(8.dp))
                            themeList(Modifier.weight(1f), PaddingValues(bottom = 8.dp))
                        }
                    }
                } else {
                    Box(modifier = Modifier.padding(horizontal = 16.dp)) {
                        // Cap the preview so the list always keeps a usable share of the screen.
                        previewStage(availableHeight * 0.30f)
                    }
                    Spacer(Modifier.height(10.dp))
                    Box(modifier = Modifier.padding(horizontal = 16.dp)) {
                        GalleryCategoryTabs(selected = selectedCategory, favorites = favoriteThemes, onSelect = selectCategory)
                    }
                    Spacer(Modifier.height(8.dp))
                    themeList(Modifier.weight(1f), PaddingValues(start = 16.dp, end = 16.dp, bottom = 8.dp))
                }

                GalleryApplyBar(
                    inspectedTheme = inspectedTheme,
                    isAlreadyActive = inspectedTheme == selectedTheme,
                    onApply = {
                        if (inspectedTheme != selectedTheme) {
                            onApplyTheme(inspectedTheme)
                        }
                        onDismiss()
                    }
                )
            }
        }

        if (isZoomed) {
            GalleryZoomOverlay(
                bitmap = previewBitmap,
                themeName = inspectedTheme.displayName,
                positionLabel = if (inspectedIndex >= 0) "${inspectedIndex + 1} / ${filteredThemes.size}" else "",
                canStep = filteredThemes.size > 1,
                onPrev = { stepTheme(-1) },
                onNext = { stepTheme(1) },
                onClose = { isZoomed = false }
            )
        }
    }
}

/* -------------------------------------------------------------------------- */
/*  Header / footer                                                            */
/* -------------------------------------------------------------------------- */

@Composable
private fun GalleryHeader(onDismiss: () -> Unit) {
    Row(
        modifier = Modifier
            .fillMaxWidth()
            .padding(start = 20.dp, end = 8.dp, top = 4.dp, bottom = 4.dp),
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
}

@Composable
private fun GalleryApplyBar(
    inspectedTheme: DashboardTheme,
    isAlreadyActive: Boolean,
    onApply: () -> Unit
) {
    Box(
        modifier = Modifier
            .fillMaxWidth()
            .background(DashColors.BgObsidian)
            .padding(horizontal = 16.dp, vertical = 10.dp)
    ) {
        Button(
            onClick = onApply,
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
                fontSize = 15.sp,
                maxLines = 1,
                overflow = TextOverflow.Ellipsis
            )
        }
    }
}

/* -------------------------------------------------------------------------- */
/*  Pinned preview stage                                                       */
/* -------------------------------------------------------------------------- */

@Composable
private fun GalleryPreviewStage(
    bitmap: Bitmap?,
    aspect: Float,
    maxPreviewHeight: Dp,
    theme: DashboardTheme,
    isActive: Boolean,
    isFavorite: Boolean,
    onToggleFavorite: () -> Unit,
    positionLabel: String,
    screen: GalleryPreviewScreen,
    isScreenCovered: Boolean,
    onSelectScreen: (GalleryPreviewScreen) -> Unit,
    scenario: GalleryPreviewScenario,
    onSelectScenario: (GalleryPreviewScenario) -> Unit,
    showKeepoutGuides: Boolean,
    onToggleKeepout: () -> Unit,
    canStep: Boolean,
    onPrev: () -> Unit,
    onNext: () -> Unit,
    onZoom: () -> Unit
) {
    Column(verticalArrangement = Arrangement.spacedBy(10.dp)) {
        Box(modifier = Modifier.fillMaxWidth(), contentAlignment = Alignment.Center) {
            Box(
                modifier = Modifier
                    .heightIn(max = maxPreviewHeight)
                    .aspectRatio(aspect)
                    .clip(DashShapes.Inner)
                    .background(Color.Black)
                    .then(rememberThemeSwipeModifier(enabled = canStep, onPrev = onPrev, onNext = onNext))
                    .clickable(onClick = onZoom),
                contentAlignment = Alignment.Center
            ) {
                if (bitmap != null) {
                    Image(
                        bitmap = bitmap.asImageBitmap(),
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

                if (!isScreenCovered) {
                    GalleryOverlayTag(
                        text = "未声明适配此屏",
                        dotColor = DashColors.Amber,
                        modifier = Modifier.align(Alignment.TopStart).padding(8.dp)
                    )
                }
                GalleryOverlayTag(
                    text = if (showKeepoutGuides) "避让框：开" else "避让框",
                    dotColor = if (showKeepoutGuides) DashColors.Red else DashColors.TextTertiary,
                    modifier = Modifier
                        .align(Alignment.TopEnd)
                        .padding(8.dp)
                        .clip(DashShapes.Pill)
                        .clickable(onClick = onToggleKeepout)
                )
                Icon(
                    Icons.Default.Fullscreen,
                    contentDescription = "放大预览",
                    tint = Color.White.copy(alpha = 0.85f),
                    modifier = Modifier
                        .align(Alignment.BottomEnd)
                        .padding(8.dp)
                        .clip(CircleShape)
                        .background(Color.Black.copy(alpha = 0.55f))
                        .padding(4.dp)
                        .size(16.dp)
                )
                if (canStep) {
                    GalleryStepButton(
                        icon = Icons.AutoMirrored.Filled.KeyboardArrowLeft,
                        description = "上一个主题",
                        onClick = onPrev,
                        modifier = Modifier.align(Alignment.CenterStart).padding(start = 6.dp)
                    )
                    GalleryStepButton(
                        icon = Icons.AutoMirrored.Filled.KeyboardArrowRight,
                        description = "下一个主题",
                        onClick = onNext,
                        modifier = Modifier.align(Alignment.CenterEnd).padding(end = 6.dp)
                    )
                }
            }
        }

        // Inspected theme title — always visible next to the preview.
        Row(
            modifier = Modifier.fillMaxWidth(),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(8.dp)
        ) {
            Row(
                modifier = Modifier.weight(1f),
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(6.dp)
            ) {
                Text(
                    theme.displayName,
                    color = DashColors.TextPrimary,
                    fontWeight = FontWeight.Bold,
                    fontSize = 17.sp,
                    maxLines = 1,
                    overflow = TextOverflow.Ellipsis,
                    modifier = Modifier.weight(1f, fill = false)
                )
                Pill(theme.tier.shortBadge, if (theme.isCommunity) DashColors.Purple else DashColors.Cyan)
                if (isActive) Pill("使用中", DashColors.Green)
            }
            GalleryFavoriteButton(
                isFavorite = isFavorite,
                themeName = theme.displayName,
                onClick = onToggleFavorite
            )
            if (positionLabel.isNotEmpty()) {
                Text(
                    positionLabel,
                    color = DashColors.TextTertiary,
                    fontSize = 12.sp,
                    fontFamily = FontFamily.Monospace
                )
            }
        }

        // Preview controls: telemetry scenario + target screen, on a single row.
        Row(
            modifier = Modifier.fillMaxWidth(),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(8.dp)
        ) {
            GallerySegmented(
                options = GalleryPreviewScenario.entries.map { it to it.label },
                selected = scenario,
                onSelect = onSelectScenario,
                modifier = Modifier.weight(1f)
            )
            GalleryScreenPicker(
                selected = screen,
                theme = theme,
                isCovered = isScreenCovered,
                onSelect = onSelectScreen
            )
        }
    }
}

@Composable
private fun rememberThemeSwipeModifier(
    enabled: Boolean,
    onPrev: () -> Unit,
    onNext: () -> Unit
): Modifier {
    if (!enabled) return Modifier
    val currentPrev by rememberUpdatedState(onPrev)
    val currentNext by rememberUpdatedState(onNext)
    val threshold = with(LocalDensity.current) { 48.dp.toPx() }
    return Modifier.pointerInput(threshold) {
        var total = 0f
        detectHorizontalDragGestures(
            onDragStart = { total = 0f },
            onDragEnd = {
                when {
                    total <= -threshold -> currentNext()
                    total >= threshold -> currentPrev()
                }
                total = 0f
            },
            onDragCancel = { total = 0f }
        ) { change, dragAmount ->
            change.consume()
            total += dragAmount
        }
    }
}

@Composable
private fun GalleryStepButton(
    icon: androidx.compose.ui.graphics.vector.ImageVector,
    description: String,
    onClick: () -> Unit,
    modifier: Modifier = Modifier
) {
    Box(
        modifier = modifier
            .size(34.dp)
            .clip(CircleShape)
            .background(Color.Black.copy(alpha = 0.5f))
            .clickable(onClick = onClick),
        contentAlignment = Alignment.Center
    ) {
        Icon(icon, contentDescription = description, tint = Color.White.copy(alpha = 0.92f), modifier = Modifier.size(22.dp))
    }
}

@Composable
private fun GalleryScreenPicker(
    selected: GalleryPreviewScreen,
    theme: DashboardTheme,
    isCovered: Boolean,
    onSelect: (GalleryPreviewScreen) -> Unit
) {
    var expanded by remember { mutableStateOf(false) }
    Box {
        Row(
            modifier = Modifier
                .clip(DashShapes.Small)
                .background(DashColors.BgObsidian)
                .border(1.dp, DashColors.CardBorder, DashShapes.Small)
                .clickable { expanded = true }
                .padding(start = 10.dp, end = 4.dp, top = 9.dp, bottom = 9.dp),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(5.dp)
        ) {
            Box(
                Modifier
                    .size(6.dp)
                    .clip(CircleShape)
                    .background(if (isCovered) DashColors.Green else DashColors.Amber)
            )
            Text(
                selected.label,
                color = DashColors.TextPrimary,
                fontSize = 12.5.sp,
                fontWeight = FontWeight.SemiBold,
                maxLines = 1
            )
            Icon(
                Icons.Default.ArrowDropDown,
                contentDescription = "切换预览屏幕",
                tint = DashColors.TextSecondary,
                modifier = Modifier.size(18.dp)
            )
        }
        DropdownMenu(
            expanded = expanded,
            onDismissRequest = { expanded = false },
            modifier = Modifier.background(DashColors.CardSurfaceHigh)
        ) {
            GalleryPreviewScreen.entries.forEach { option ->
                val covered = option.profile.isCoveredBy(theme.compatibility)
                DropdownMenuItem(
                    text = {
                        Row(
                            verticalAlignment = Alignment.CenterVertically,
                            horizontalArrangement = Arrangement.spacedBy(8.dp)
                        ) {
                            Text(
                                option.label,
                                color = if (option == selected) DashColors.Cyan else DashColors.TextPrimary,
                                fontSize = 14.sp,
                                fontWeight = if (option == selected) FontWeight.SemiBold else FontWeight.Normal
                            )
                            if (!covered) {
                                Text("未声明适配", color = DashColors.Amber, fontSize = 11.sp)
                            }
                        }
                    },
                    trailingIcon = {
                        if (option == selected) {
                            Icon(Icons.Default.Check, contentDescription = null, tint = DashColors.Cyan, modifier = Modifier.size(18.dp))
                        }
                    },
                    onClick = {
                        expanded = false
                        onSelect(option)
                    }
                )
            }
        }
    }
}

@Composable
private fun <T> GallerySegmented(
    options: List<Pair<T, String>>,
    selected: T,
    onSelect: (T) -> Unit,
    modifier: Modifier = Modifier
) {
    Row(
        modifier = modifier
            .clip(DashShapes.Small)
            .background(DashColors.BgObsidian)
            .border(1.dp, DashColors.CardBorder, DashShapes.Small)
            .padding(3.dp),
        horizontalArrangement = Arrangement.spacedBy(3.dp)
    ) {
        options.forEach { (value, label) ->
            val isSel = value == selected
            val bg by animateColorAsState(if (isSel) DashColors.CardSurfaceHigh else Color.Transparent, label = "gallerySeg")
            Box(
                modifier = Modifier
                    .weight(1f)
                    .clip(RoundedCornerShape(8.dp))
                    .background(bg)
                    .then(
                        if (isSel) Modifier.border(1.dp, DashColors.Cyan.copy(alpha = 0.45f), RoundedCornerShape(8.dp))
                        else Modifier
                    )
                    .clickable { onSelect(value) }
                    .padding(vertical = 6.dp, horizontal = 2.dp),
                contentAlignment = Alignment.Center
            ) {
                Text(
                    label,
                    color = if (isSel) DashColors.Cyan else DashColors.TextSecondary,
                    fontWeight = if (isSel) FontWeight.SemiBold else FontWeight.Medium,
                    fontSize = 12.sp,
                    maxLines = 1,
                    overflow = TextOverflow.Ellipsis
                )
            }
        }
    }
}

@Composable
private fun GalleryCategoryTabs(
    selected: GalleryCategory,
    favorites: Set<DashboardTheme>,
    onSelect: (GalleryCategory) -> Unit
) {
    GallerySegmented(
        options = GalleryCategory.entries.map { it to "${it.label} (${it.themes(favorites).size})" },
        selected = selected,
        onSelect = onSelect,
        modifier = Modifier.fillMaxWidth()
    )
}

/* -------------------------------------------------------------------------- */
/*  Full-size preview                                                          */
/* -------------------------------------------------------------------------- */

@Composable
private fun GalleryZoomOverlay(
    bitmap: Bitmap?,
    themeName: String,
    positionLabel: String,
    canStep: Boolean,
    onPrev: () -> Unit,
    onNext: () -> Unit,
    onClose: () -> Unit
) {
    Box(
        modifier = Modifier
            .fillMaxSize()
            .background(Color.Black.copy(alpha = 0.95f))
            .then(rememberThemeSwipeModifier(enabled = canStep, onPrev = onPrev, onNext = onNext))
            .clickable(
                interactionSource = remember { MutableInteractionSource() },
                indication = null,
                onClick = onClose
            )
            .windowInsetsPadding(WindowInsets.safeDrawing)
            .padding(12.dp),
        contentAlignment = Alignment.Center
    ) {
        if (bitmap != null) {
            Image(
                bitmap = bitmap.asImageBitmap(),
                contentDescription = "主题全尺寸预览",
                contentScale = ContentScale.Fit,
                modifier = Modifier.fillMaxSize().padding(vertical = 36.dp)
            )
        }
        Row(
            modifier = Modifier.align(Alignment.TopCenter),
            verticalAlignment = Alignment.CenterVertically,
            horizontalArrangement = Arrangement.spacedBy(8.dp)
        ) {
            Text(themeName, color = Color.White, fontWeight = FontWeight.Bold, fontSize = 16.sp)
            if (positionLabel.isNotEmpty()) {
                Text(positionLabel, color = Color.White.copy(alpha = 0.6f), fontSize = 12.sp, fontFamily = FontFamily.Monospace)
            }
        }
        Text(
            if (canStep) "左右滑动切换主题，轻点任意处返回" else "轻点任意处返回",
            color = Color.White.copy(alpha = 0.55f),
            fontSize = 12.sp,
            modifier = Modifier.align(Alignment.BottomCenter)
        )
        if (canStep) {
            GalleryStepButton(
                icon = Icons.AutoMirrored.Filled.KeyboardArrowLeft,
                description = "上一个主题",
                onClick = onPrev,
                modifier = Modifier.align(Alignment.CenterStart)
            )
            GalleryStepButton(
                icon = Icons.AutoMirrored.Filled.KeyboardArrowRight,
                description = "下一个主题",
                onClick = onNext,
                modifier = Modifier.align(Alignment.CenterEnd)
            )
        }
    }
}

/* -------------------------------------------------------------------------- */
/*  Theme list                                                                 */
/* -------------------------------------------------------------------------- */

@Composable
private fun GalleryThemeCardRow(
    theme: DashboardTheme,
    isInspected: Boolean,
    isActive: Boolean,
    isFavorite: Boolean,
    currentModel: NinebotDashboardModel,
    onOpenUrl: (String) -> Unit,
    onClick: () -> Unit,
    onToggleFavorite: () -> Unit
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
            .padding(horizontal = 14.dp, vertical = 11.dp),
        verticalArrangement = Arrangement.spacedBy(5.dp)
    ) {
        // Title + tag lines on the left, a full-height star toggle on the right (no extra card height).
        Row(
            modifier = Modifier.fillMaxWidth(),
            verticalAlignment = Alignment.CenterVertically
        ) {
            Column(
                modifier = Modifier.weight(1f),
                verticalArrangement = Arrangement.spacedBy(5.dp)
            ) {
                Row(
                    modifier = Modifier.fillMaxWidth(),
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(6.dp)
                ) {
                    Row(
                        modifier = Modifier.weight(1f),
                        verticalAlignment = Alignment.CenterVertically,
                        horizontalArrangement = Arrangement.spacedBy(6.dp)
                    ) {
                        Text(
                            theme.displayName,
                            color = if (isInspected) DashColors.Cyan else DashColors.TextPrimary,
                            fontWeight = FontWeight.Bold,
                            fontSize = 15.sp,
                            maxLines = 1,
                            overflow = TextOverflow.Ellipsis,
                            modifier = Modifier.weight(1f, fill = false)
                        )
                        Pill(theme.tier.shortBadge, if (theme.isCommunity) DashColors.Purple else DashColors.Cyan)
                        if (theme.isLightAppearance) Pill("浅色", DashColors.Amber)
                        if (theme.isContinuousDynamic) Pill("动态", DashColors.Purple)
                    }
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

                Row(
                    modifier = Modifier.fillMaxWidth(),
                    verticalAlignment = Alignment.CenterVertically,
                    horizontalArrangement = Arrangement.spacedBy(8.dp)
                ) {
                    Text(
                        theme.shortTag,
                        color = DashColors.TextSecondary,
                        fontSize = 12.sp,
                        maxLines = 1,
                        overflow = TextOverflow.Ellipsis,
                        modifier = Modifier.weight(1f)
                    )
                    Text(
                        theme.compatibility.compactScreensSummary,
                        color = if (compatible) DashColors.TextTertiary else DashColors.Amber,
                        fontSize = 11.sp,
                        fontWeight = FontWeight.Medium,
                        maxLines = 1
                    )
                }
            }
            GalleryFavoriteButton(
                isFavorite = isFavorite,
                themeName = theme.displayName,
                onClick = onToggleFavorite,
                modifier = Modifier.padding(start = 4.dp)
            )
        }

        // Details expand inline under the card being previewed.
        if (isInspected) {
            GalleryThemeDetails(theme = theme, currentModel = currentModel, onOpenUrl = onOpenUrl)
        }
    }
}

@OptIn(ExperimentalLayoutApi::class)
@Composable
private fun GalleryThemeDetails(
    theme: DashboardTheme,
    currentModel: NinebotDashboardModel,
    onOpenUrl: (String) -> Unit
) {
    Column(
        modifier = Modifier.fillMaxWidth().padding(top = 4.dp),
        verticalArrangement = Arrangement.spacedBy(8.dp)
    ) {
        Text(
            theme.themeDescription,
            color = DashColors.TextPrimary.copy(alpha = 0.9f),
            fontSize = 13.sp,
            lineHeight = 19.sp
        )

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
                "作者：${theme.author}",
                color = DashColors.TextSecondary,
                fontSize = 12.5.sp,
                fontWeight = FontWeight.Medium
            )
            val githubUrl = theme.authorUrl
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
                    Text("GitHub", color = DashColors.Cyan, fontSize = 11.sp, fontWeight = FontWeight.SemiBold)
                    Icon(
                        Icons.AutoMirrored.Filled.OpenInNew,
                        contentDescription = "打开 GitHub 主页",
                        tint = DashColors.Cyan,
                        modifier = Modifier.size(11.dp)
                    )
                }
            }
        }

        Column(
            modifier = Modifier
                .fillMaxWidth()
                .clip(DashShapes.Small)
                .background(DashColors.BgObsidian.copy(alpha = 0.72f))
                .padding(10.dp),
            verticalArrangement = Arrangement.spacedBy(6.dp)
        ) {
            CompatibilityTagRow("适配品牌") {
                theme.compatibility.brands.forEach { brand ->
                    Pill(brand.badgeLabel, if (brand.isCastingSupported) DashColors.Green else DashColors.Blue)
                }
                if (theme.compatibility.supportsAllBrands) {
                    Pill("全品牌自适应", DashColors.Cyan)
                }
            }
            CompatibilityTagRow("适配尺寸") {
                theme.compatibility.screens.forEach { sz ->
                    val isCur = sz == currentModel.screenSize
                    Pill(sz.displayName, if (isCur) DashColors.Cyan else DashColors.TextSecondary)
                }
                if (theme.compatibility.supportsAllScreens) {
                    Pill("全尺寸响应式", DashColors.Green)
                }
            }
            CompatibilityTagRow("特性标签") {
                if (theme.capabilities.supportsNavigation) {
                    Pill("高德导航热插拔", DashColors.Cyan)
                }
                if (theme.isLightAppearance) {
                    Pill("强光浅色底", DashColors.Amber)
                } else {
                    Pill("深色座舱", DashColors.TextSecondary)
                }
                if (theme.isContinuousDynamic) {
                    Pill("常驻动效", DashColors.Purple)
                }
            }
        }

        if (!theme.compatibility.supports(currentModel)) {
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
                    "当前设置为「${currentModel.displayName}」，该主题未声明适配此尺寸，切换后将使用兜底缩放。",
                    color = DashColors.Amber,
                    fontSize = 11.5.sp,
                    lineHeight = 16.sp
                )
            }
        }
    }
}

@Composable
private fun GalleryFavoriteButton(
    isFavorite: Boolean,
    themeName: String,
    onClick: () -> Unit,
    modifier: Modifier = Modifier
) {
    Box(
        modifier = modifier
            .size(34.dp)
            .clip(CircleShape)
            .clickable(onClick = onClick),
        contentAlignment = Alignment.Center
    ) {
        Icon(
            if (isFavorite) Icons.Filled.Star else Icons.Outlined.StarBorder,
            contentDescription = if (isFavorite) "取消收藏「$themeName」" else "收藏「$themeName」",
            tint = if (isFavorite) DashColors.Amber else DashColors.TextTertiary,
            modifier = Modifier.size(20.dp)
        )
    }
}

@Composable
private fun FavoritesEmptyCard() {
    Surface(
        color = DashColors.CardSurface,
        shape = DashShapes.Card,
        border = BorderStroke(1.dp, DashColors.Amber.copy(alpha = 0.35f))
    ) {
        Column(
            modifier = Modifier.fillMaxWidth().padding(16.dp),
            verticalArrangement = Arrangement.spacedBy(8.dp)
        ) {
            Row(
                verticalAlignment = Alignment.CenterVertically,
                horizontalArrangement = Arrangement.spacedBy(8.dp)
            ) {
                Icon(Icons.Outlined.StarBorder, null, tint = DashColors.Amber, modifier = Modifier.size(22.dp))
                Text(
                    "还没有收藏的主题",
                    color = DashColors.TextPrimary,
                    fontWeight = FontWeight.Bold,
                    fontSize = 16.sp
                )
            }
            Text(
                "在「全部」里点主题卡片右侧的 ☆ 即可收藏。收藏的主题会集中显示在这里，并在首页主题栏置顶，方便快速切换。",
                color = DashColors.TextSecondary,
                fontSize = 12.5.sp,
                lineHeight = 18.sp
            )
        }
    }
}

@Composable
private fun CommunityEmptyCard(onOpenUrl: (String) -> Unit) {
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
