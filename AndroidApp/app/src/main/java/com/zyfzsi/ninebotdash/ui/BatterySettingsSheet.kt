package com.zyfzsi.ninebotdash.ui

import androidx.compose.foundation.BorderStroke
import androidx.compose.foundation.clickable
import androidx.compose.foundation.layout.Arrangement
import androidx.compose.foundation.layout.Column
import androidx.compose.foundation.layout.Row
import androidx.compose.foundation.layout.Spacer
import androidx.compose.foundation.layout.fillMaxWidth
import androidx.compose.foundation.layout.height
import androidx.compose.foundation.layout.padding
import androidx.compose.foundation.layout.size
import androidx.compose.foundation.layout.width
import androidx.compose.foundation.rememberScrollState
import androidx.compose.foundation.shape.RoundedCornerShape
import androidx.compose.foundation.text.KeyboardOptions
import androidx.compose.foundation.verticalScroll
import androidx.compose.material3.AlertDialog
import androidx.compose.material3.Button
import androidx.compose.material3.ButtonDefaults
import androidx.compose.material3.CircularProgressIndicator
import androidx.compose.material3.ExperimentalMaterial3Api
import androidx.compose.material3.ModalBottomSheet
import androidx.compose.material3.OutlinedButton
import androidx.compose.material3.OutlinedTextField
import androidx.compose.material3.Surface
import androidx.compose.material3.Switch
import androidx.compose.material3.Text
import androidx.compose.material3.TextButton
import androidx.compose.runtime.Composable
import androidx.compose.runtime.getValue
import androidx.compose.runtime.mutableStateOf
import androidx.compose.runtime.remember
import androidx.compose.runtime.setValue
import androidx.compose.ui.Alignment
import androidx.compose.ui.Modifier
import androidx.compose.ui.graphics.Color
import androidx.compose.ui.text.font.FontFamily
import androidx.compose.ui.text.font.FontWeight
import androidx.compose.ui.text.input.KeyboardType
import androidx.compose.ui.unit.dp
import androidx.compose.ui.unit.sp
import com.zyfzsi.ninebotdash.core.battery.BatteryChemistry
import com.zyfzsi.ninebotdash.core.battery.BatterySettingsConfig
import com.zyfzsi.ninebotdash.core.battery.BatteryVoltagePlatform
import com.zyfzsi.ninebotdash.core.battery.XiaohaBatteryReading
import com.zyfzsi.ninebotdash.service.DashboardUiState
import java.util.Locale
import kotlin.math.abs
import kotlin.math.roundToInt

@OptIn(ExperimentalMaterial3Api::class)
@Composable
fun BatterySettingsSheet(
    state: DashboardUiState,
    onDismiss: () -> Unit,
    onUpdateSettings: (BatterySettingsConfig, Boolean) -> Unit,
    onBindXiaoha: (XiaohaBatteryReading) -> Unit,
    onUnbindXiaoha: () -> Unit,
    onTriggerXiaohaScanNow: () -> Unit,
    onStartScan: () -> Unit,
    onStopScan: () -> Unit
) {
    val cfg = state.batterySettings
    var capDraft by remember(cfg.batteryCapacityAh) {
        val rounded = cfg.batteryCapacityAh.roundToInt().toDouble()
        mutableStateOf(
            if (abs(rounded - cfg.batteryCapacityAh) < 0.05) rounded.toInt().toString()
            else String.format(Locale.US, "%.1f", cfg.batteryCapacityAh)
        )
    }
    var showXiaohaPicker by remember { mutableStateOf(false) }

    ModalBottomSheet(
        onDismissRequest = {
            onStopScan()
            onDismiss()
        },
        containerColor = DashColors.BgObsidian
    ) {
        Column(
            modifier = Modifier
                .fillMaxWidth()
                .verticalScroll(rememberScrollState())
                .padding(horizontal = 16.dp, vertical = 8.dp),
            verticalArrangement = Arrangement.spacedBy(12.dp)
        ) {
            Text("电量源与电压模拟设置", color = Color.White, fontWeight = FontWeight.Bold, fontSize = 18.sp)

            // Live resolved battery summary
            DashCard {
                Text("当前生效电量", color = DashColors.Cyan, fontWeight = FontWeight.Bold, fontSize = 13.sp)
                Spacer(Modifier.height(6.dp))
                Text(
                    state.resolvedBattery.summaryText,
                    color = if (state.resolvedBattery.hasAnyData) DashColors.Cyan else DashColors.TextSecondary,
                    fontWeight = FontWeight.Bold,
                    fontSize = 15.sp,
                    fontFamily = FontFamily.Monospace
                )
                Spacer(Modifier.height(4.dp))
                val subtitle = when {
                    state.bleTelemetry.activeVoltageSourceDesc != null ->
                        "已读取车机实时电压"
                    state.bleState.isConnected ->
                        "车机已连接，正在等待电压数据…"
                    cfg.xiaohaEnabled ->
                        "未连车机蓝牙，正按每 ${cfg.xiaohaScanIntervalSec.toInt()} 秒扫描小哈电量"
                    else ->
                        "未连车机蓝牙且未开小哈锂电，仪表将显示无电量（--）"
                }
                Text(subtitle, color = DashColors.TextSecondary, fontSize = 11.5.sp)
                state.latestXiaohaReading?.let { xh ->
                    Spacer(Modifier.height(4.dp))
                    Text(
                        "最近小哈电量：${xh.percent}%",
                        color = DashColors.Green,
                        fontSize = 11.5.sp
                    )
                }
            }

            // Xiaoha lithium BLE broadcast section
            DashCard {
                Text("小哈锂电（独立于车机蓝牙）", color = DashColors.Cyan, fontWeight = FontWeight.Bold, fontSize = 13.sp)
                Spacer(Modifier.height(6.dp))
                Row(verticalAlignment = Alignment.CenterVertically, modifier = Modifier.fillMaxWidth()) {
                    Column(modifier = Modifier.weight(1f)) {
                        Text("启用小哈锂电定时蓝牙扫描", color = Color.White, fontSize = 14.sp)
                        Text("自动识别附近小哈锂电的实时电量信号", color = DashColors.TextSecondary, fontSize = 11.5.sp)
                    }
                    Switch(
                        checked = cfg.xiaohaEnabled,
                        onCheckedChange = { onUpdateSettings(cfg.copy(xiaohaEnabled = it), false) }
                    )
                }

                if (cfg.xiaohaEnabled) {
                    Spacer(Modifier.height(8.dp))
                    Text("定时扫描周期", color = Color.White, fontSize = 12.5.sp)
                    Spacer(Modifier.height(4.dp))
                    BatteryChipRow(
                        options = listOf(15.0 to "15s", 20.0 to "20s★", 30.0 to "30s", 60.0 to "60s"),
                        selected = cfg.xiaohaScanIntervalSec,
                        onSelect = { onUpdateSettings(cfg.copy(xiaohaScanIntervalSec = it), false) }
                    )
                    Spacer(Modifier.height(8.dp))
                    val boundPrefix = cfg.xiaohaBoundPrefix
                    if (boundPrefix != null) {
                        Row(verticalAlignment = Alignment.CenterVertically, modifier = Modifier.fillMaxWidth()) {
                            Column(modifier = Modifier.weight(1f)) {
                                Text("已绑定小哈电池（锁屏保持更新）", color = DashColors.TextSecondary, fontSize = 11.sp)
                                Text(boundPrefix, color = DashColors.Green, fontFamily = FontFamily.Monospace, fontWeight = FontWeight.Bold, fontSize = 13.sp)
                            }
                            TextButton(onClick = onUnbindXiaoha) {
                                Text("解绑", color = DashColors.Red)
                            }
                        }
                    } else {
                        Text("未绑定特定电池（自动匹配信号最强的小哈电池）", color = DashColors.TextSecondary, fontSize = 11.5.sp)
                    }
                    Spacer(Modifier.height(6.dp))
                    Row(horizontalArrangement = Arrangement.spacedBy(8.dp), modifier = Modifier.fillMaxWidth()) {
                        Button(
                            onClick = {
                                onStartScan()
                                showXiaohaPicker = true
                            },
                            modifier = Modifier.weight(1f),
                            colors = ButtonDefaults.buttonColors(containerColor = DashColors.Cyan, contentColor = Color.Black)
                        ) {
                            Text("扫描绑定小哈", fontWeight = FontWeight.Bold, fontSize = 12.5.sp)
                        }
                        OutlinedButton(onClick = onTriggerXiaohaScanNow) {
                            Text("立即扫一次", color = Color.White, fontSize = 12.5.sp)
                        }
                    }
                }
            }

            // No-metering-module voltage + Ah simulated SOC section
            DashCard {
                Text("无原厂电量显示：实时电压估算电量", color = DashColors.Cyan, fontWeight = FontWeight.Bold, fontSize = 13.sp)
                Spacer(Modifier.height(6.dp))
                Text(
                    "车辆无原厂电量显示（始终为 0%）时，自动读取实车电压并在仪表显示；自动识别 48V / 60V / 72V 平台（亦可手动指定），结合电池容量智能估算平滑电量。",
                    color = DashColors.TextSecondary,
                    fontSize = 11.5.sp,
                    lineHeight = 16.sp
                )
                Spacer(Modifier.height(10.dp))

                Text("电压平台", color = Color.White, fontSize = 12.5.sp)
                Spacer(Modifier.height(4.dp))
                BatteryChipRow(
                    options = listOf(
                        BatteryVoltagePlatform.AUTO_48_OR_72 to "自动",
                        BatteryVoltagePlatform.V48 to "48V",
                        BatteryVoltagePlatform.V60 to "60V",
                        BatteryVoltagePlatform.V72 to "72V"
                    ),
                    selected = cfg.voltagePlatform,
                    onSelect = { onUpdateSettings(cfg.copy(voltagePlatform = it), true) }
                )

                Spacer(Modifier.height(10.dp))
                Text("电池化学曲线", color = Color.White, fontSize = 12.5.sp)
                Spacer(Modifier.height(4.dp))
                BatteryChipRow(
                    options = listOf(
                        BatteryChemistry.TERNARY_LITHIUM to "三元锂",
                        BatteryChemistry.LFP to "磷酸铁锂",
                        BatteryChemistry.LEAD_ACID to "铅酸电池"
                    ),
                    selected = cfg.batteryChemistry,
                    onSelect = { onUpdateSettings(cfg.copy(batteryChemistry = it), true) }
                )

                Spacer(Modifier.height(10.dp))
                Row(horizontalArrangement = Arrangement.spacedBy(8.dp), verticalAlignment = Alignment.CenterVertically) {
                    OutlinedTextField(
                        value = capDraft,
                        onValueChange = { capDraft = it.filter { ch -> ch.isDigit() || ch == '.' } },
                        label = { Text("电池容量 (Ah / 安时)") },
                        keyboardOptions = KeyboardOptions(keyboardType = KeyboardType.Decimal),
                        singleLine = true,
                        modifier = Modifier.weight(1f)
                    )
                    Button(
                        onClick = {
                            capDraft.toDoubleOrNull()?.let { v ->
                                onUpdateSettings(cfg.copy(batteryCapacityAh = v.coerceIn(5.0, 300.0)), false)
                            }
                        },
                        colors = ButtonDefaults.buttonColors(containerColor = DashColors.Cyan, contentColor = Color.Black)
                    ) {
                        Text("应用", fontWeight = FontWeight.Bold)
                    }
                }
                Spacer(Modifier.height(6.dp))
                BatteryChipRow(
                    options = listOf(20.0 to "20Ah", 24.0 to "24Ah", 32.0 to "32Ah", 45.0 to "45Ah", 50.0 to "50Ah", 60.0 to "60Ah", 100.0 to "100Ah"),
                    selected = cfg.batteryCapacityAh,
                    onSelect = { ah ->
                        capDraft = ah.toInt().toString()
                        onUpdateSettings(cfg.copy(batteryCapacityAh = ah), false)
                    }
                )

                Spacer(Modifier.height(10.dp))
                Row(verticalAlignment = Alignment.CenterVertically, modifier = Modifier.fillMaxWidth()) {
                    Column(modifier = Modifier.weight(1f)) {
                        Text("始终优先使用电压估算电量", color = Color.White, fontSize = 13.5.sp)
                        Text("关闭时仅在车辆无原厂电量显示时自动启用", color = DashColors.TextSecondary, fontSize = 11.5.sp)
                    }
                    Switch(
                        checked = cfg.forceVoltageSimulation,
                        onCheckedChange = { onUpdateSettings(cfg.copy(forceVoltageSimulation = it), false) }
                    )
                }
            }
            Spacer(Modifier.height(24.dp))
        }
    }

    if (showXiaohaPicker) {
        AlertDialog(
            onDismissRequest = {
                onStopScan()
                showXiaohaPicker = false
            },
            title = { Text("扫描并绑定小哈锂电", fontWeight = FontWeight.Bold) },
            text = {
                Column(verticalArrangement = Arrangement.spacedBy(8.dp)) {
                    if (state.discoveredXiaohaReadings.isEmpty()) {
                        Row(verticalAlignment = Alignment.CenterVertically) {
                            CircularProgressIndicator(modifier = Modifier.size(18.dp), strokeWidth = 2.dp)
                            Spacer(Modifier.width(10.dp))
                            Text("正在搜索附近小哈锂电…", fontSize = 12.5.sp)
                        }
                    } else {
                        state.discoveredXiaohaReadings.take(8).forEach { item ->
                            Surface(
                                modifier = Modifier
                                    .fillMaxWidth()
                                    .clickable {
                                        onBindXiaoha(item)
                                        onStopScan()
                                        showXiaohaPicker = false
                                    },
                                color = Color(0x14FFFFFF),
                                shape = RoundedCornerShape(8.dp)
                            ) {
                                Row(modifier = Modifier.padding(10.dp), verticalAlignment = Alignment.CenterVertically) {
                                    Column(modifier = Modifier.weight(1f)) {
                                        Text(item.devicePrefix, fontWeight = FontWeight.Bold, fontFamily = FontFamily.Monospace, fontSize = 13.sp)
                                        Text("当前电量 ${item.percent}%", fontSize = 11.sp, color = DashColors.Green)
                                    }
                                    Text(
                                        when {
                                            item.rssi >= -65 -> "信号强"
                                            item.rssi >= -80 -> "信号中"
                                            else -> "信号弱"
                                        },
                                        fontSize = 11.5.sp,
                                        color = DashColors.Cyan
                                    )
                                }
                            }
                        }
                    }
                }
            },
            confirmButton = {
                TextButton(onClick = {
                    onStopScan()
                    showXiaohaPicker = false
                }) { Text("关闭") }
            }
        )
    }
}

@Composable
private fun <T> BatteryChipRow(
    options: List<Pair<T, String>>,
    selected: T,
    onSelect: (T) -> Unit
) {
    Row(modifier = Modifier.fillMaxWidth(), horizontalArrangement = Arrangement.spacedBy(4.dp)) {
        options.forEach { (value, label) ->
            val isSel = value == selected
            Surface(
                modifier = Modifier.weight(1f),
                onClick = { onSelect(value) },
                color = if (isSel) DashColors.CyanMuted else Color(0x0AFFFFFF),
                border = BorderStroke(1.dp, if (isSel) DashColors.Cyan else DashColors.CardBorder),
                shape = RoundedCornerShape(8.dp)
            ) {
                Text(
                    label,
                    color = if (isSel) DashColors.Cyan else Color.White,
                    fontWeight = if (isSel) FontWeight.Bold else FontWeight.Medium,
                    fontSize = 11.sp,
                    modifier = Modifier.padding(vertical = 7.dp, horizontal = 2.dp),
                    maxLines = 1
                )
            }
        }
    }
}
