package com.zyfzsi.ninebotdash.ui

import androidx.compose.material3.MaterialTheme
import androidx.compose.material3.darkColorScheme
import androidx.compose.runtime.Composable
import androidx.compose.ui.graphics.Color

object DashColors {
    val BgObsidian = Color(0xFF0A0F1A)
    val CardSurface = Color(0xFF121A2B)
    val CardBorder = Color(0x26FFFFFF)
    val Cyan = Color(0xFF00DCFF)
    val CyanMuted = Color(0x3800DCFF)
    val Green = Color(0xFF10B981)
    val Amber = Color(0xFFF59E0B)
    val Red = Color(0xFFEF4444)
    val Purple = Color(0xFFA855F7)
    val TextPrimary = Color(0xFFF1F5F9)
    val TextSecondary = Color(0xFF94A3B8)
}

private val DarkScheme = darkColorScheme(
    primary = DashColors.Cyan,
    onPrimary = Color(0xFF02131F),
    secondary = Color(0xFF38BDF8),
    background = DashColors.BgObsidian,
    surface = DashColors.CardSurface,
    surfaceVariant = Color(0xFF1B253A),
    onBackground = DashColors.TextPrimary,
    onSurface = DashColors.TextPrimary,
    onSurfaceVariant = DashColors.TextSecondary,
    error = DashColors.Red
)

@Composable
fun NinebotDashTheme(content: @Composable () -> Unit) {
    MaterialTheme(
        colorScheme = DarkScheme,
        content = content
    )
}
