#if os(iOS)
import SwiftUI

#if canImport(NinebotDashCore)
import NinebotDashCore
#endif

/// Dedicated battery source & voltage-simulation configuration sheet:
/// - Live resolved battery status (no phone-battery fallback when disconnected)
/// - Xiaoha lithium battery periodic BLE broadcast scanner (`HBB...SOCxxx`) + optional binding
/// - Voltage-based SOC simulation for vehicles without a metering module (auto 48V/72V + Ah input)
struct BatterySettingsView: View {
    @ObservedObject var controller: DashboardController
    @Environment(\.dismiss) private var dismiss

    @State private var capacityDraft: String = ""
    @State private var showXiaohaScanner = false

    private let capacityPresets: [Double] = [20, 24, 32, 45, 50, 60, 100]

    var body: some View {
        NavigationStack {
            Form {
                liveStatusSection
                xiaohaSection
                voltageSimulationSection
            }
            .navigationTitle("电量源与电压模拟")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("完成") {
                        commitCapacityDraftIfValid()
                        dismiss()
                    }
                }
            }
            .onAppear {
                capacityDraft = formatCapacity(controller.batterySettings.batteryCapacityAh)
            }
            .sheet(isPresented: $showXiaohaScanner) {
                XiaohaScannerSheet(controller: controller) { reading in
                    controller.bindXiaohaBattery(reading)
                    showXiaohaScanner = false
                }
            }
        }
    }

    private var liveStatusSection: some View {
        Section {
            let bat = controller.resolvedBattery
            HStack(spacing: 12) {
                VStack(alignment: .leading, spacing: 4) {
                    Text(bat.summaryText)
                        .font(.headline.monospacedDigit())
                        .foregroundStyle(bat.hasAnyData ? .cyan : .secondary)
                    if controller.bleTelemetry.activeVoltageSourceDesc != nil {
                        Text("已读取车机实时电压")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    } else if controller.bleState.isConnected {
                        Text("车机已连接，正在等待电压数据…")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    } else if controller.batterySettings.xiaohaEnabled {
                        Text("未连车机蓝牙，正按每 \(Int(controller.batterySettings.xiaohaScanIntervalSec)) 秒扫描小哈电量")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    } else {
                        Text("未连接车机蓝牙且未开启小哈锂电，仪表将显示无电量（--）")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                }
                Spacer()
            }

            if let xh = controller.latestXiaohaReading {
                HStack {
                    Label("最近小哈电量", systemImage: "bolt.batteryblock")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                    Spacer()
                    Text("\(xh.percent)%")
                        .font(.caption.monospacedDigit().weight(.semibold))
                        .foregroundStyle(.green)
                }
            }
        } header: {
            Text("当前生效电量")
        }
    }

    private var xiaohaSection: some View {
        Section {
            Toggle(
                "启用小哈锂电定时蓝牙扫描",
                isOn: Binding(
                    get: { controller.batterySettings.xiaohaEnabled },
                    set: { enabled in
                        var next = controller.batterySettings
                        next.xiaohaEnabled = enabled
                        controller.updateBatterySettings(next)
                    }
                )
            )

            if controller.batterySettings.xiaohaEnabled {
                Picker(
                    "扫描周期",
                    selection: Binding(
                        get: { Int(controller.batterySettings.xiaohaScanIntervalSec.rounded()) },
                        set: { sec in
                            var next = controller.batterySettings
                            next.xiaohaScanIntervalSec = Double(sec)
                            controller.updateBatterySettings(next)
                        }
                    )
                ) {
                    Text("15 秒").tag(15)
                    Text("20 秒（推荐）").tag(20)
                    Text("30 秒").tag(30)
                    Text("60 秒（省电）").tag(60)
                }

                if let bound = controller.batterySettings.xiaohaBoundPrefix {
                    HStack {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("已绑定小哈电池")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                            Text(bound)
                                .font(.subheadline.weight(.semibold).monospaced())
                                .foregroundStyle(.cyan)
                        }
                        Spacer()
                        Button("解除绑定", role: .destructive) {
                            controller.unbindXiaohaBattery()
                        }
                        .font(.caption.weight(.semibold))
                    }
                } else {
                    Text("未绑定特定电池（当前自动匹配信号最强的小哈电池）")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }

                HStack(spacing: 10) {
                    Button {
                        showXiaohaScanner = true
                    } label: {
                        Label("扫描并绑定小哈", systemImage: "dot.radiowaves.left.and.right")
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.cyan)
                    .foregroundStyle(.black)

                    Spacer()

                    Button("立即扫一次") {
                        controller.triggerXiaohaScanNow()
                    }
                    .buttonStyle(.bordered)
                }
            }
        } header: {
            Text("小哈锂电（独立于车机蓝牙）")
        } footer: {
            Text("自动识别附近小哈锂电的实时电量信号，无论是否连接九号车机蓝牙均可读取；若同时连接车机蓝牙，将同时展示小哈真实电量与车机实时电压。建议绑定自己的电池以防等红灯时受邻车干扰。")
        }
    }

    private var voltageSimulationSection: some View {
        Section {
            Picker(
                "电池电压平台",
                selection: Binding(
                    get: { controller.batterySettings.voltagePlatform },
                    set: { platform in
                        var next = controller.batterySettings
                        next.voltagePlatform = platform
                        controller.updateBatterySettings(next, resetEstimator: true)
                    }
                )
            ) {
                ForEach(BatteryVoltagePlatform.allCases) { p in
                    Text(p.displayName).tag(p)
                }
            }

            Picker(
                "电池类型曲线",
                selection: Binding(
                    get: { controller.batterySettings.batteryChemistry },
                    set: { chem in
                        var next = controller.batterySettings
                        next.batteryChemistry = chem
                        controller.updateBatterySettings(next, resetEstimator: true)
                    }
                )
            ) {
                ForEach(BatteryChemistry.allCases) { c in
                    Text(c.displayName).tag(c)
                }
            }

            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Text("电池容量 (Ah / 安时)")
                    Spacer()
                    TextField("32", text: $capacityDraft)
                        .multilineTextAlignment(.trailing)
                        .keyboardType(.decimalPad)
                        .frame(width: 76)
                        .font(.body.monospacedDigit())
                    Text("Ah")
                        .foregroundStyle(.secondary)
                    Button("应用") {
                        commitCapacityDraftIfValid()
                    }
                    .buttonStyle(.bordered)
                    .tint(.cyan)
                    .font(.caption.weight(.bold))
                }

                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 6) {
                        ForEach(capacityPresets, id: \.self) { ah in
                            let selected = abs(controller.batterySettings.batteryCapacityAh - ah) < 0.5
                            Button("\(Int(ah))Ah") {
                                capacityDraft = "\(Int(ah))"
                                applyCapacity(ah)
                            }
                            .font(.caption.weight(selected ? .bold : .medium))
                            .padding(.horizontal, 10)
                            .padding(.vertical, 5)
                            .background(selected ? Color.cyan.opacity(0.25) : Color.white.opacity(0.06))
                            .foregroundStyle(selected ? .cyan : .primary)
                            .clipShape(Capsule())
                        }
                    }
                }
            }

            Toggle(
                "始终优先使用电压模拟电量",
                isOn: Binding(
                    get: { controller.batterySettings.forceVoltageSimulation },
                    set: { force in
                        var next = controller.batterySettings
                        next.forceVoltageSimulation = force
                        controller.updateBatterySettings(next)
                    }
                )
            )
        } header: {
            Text("无原厂电量显示：实时电压估算电量")
        } footer: {
            Text("连接车机蓝牙后，若车辆无原厂电量显示（始终为 0%），会自动读取电池实时电压并在仪表显示；同时支持自动识别 48V / 60V / 72V 平台（亦可手动指定），结合电池容量智能估算平滑电量。")
        }
    }

    private func commitCapacityDraftIfValid() {
        let cleaned = capacityDraft.trimmingCharacters(in: .whitespacesAndNewlines)
        if let val = Double(cleaned), val >= 5.0, val <= 300.0 {
            applyCapacity(val)
        } else {
            capacityDraft = formatCapacity(controller.batterySettings.batteryCapacityAh)
        }
    }

    private func applyCapacity(_ ah: Double) {
        var next = controller.batterySettings
        next.batteryCapacityAh = min(max(ah, 5.0), 300.0)
        controller.updateBatterySettings(next)
    }

    private func formatCapacity(_ ah: Double) -> String {
        if abs(ah.rounded() - ah) < 0.05 {
            return "\(Int(ah.rounded()))"
        }
        return String(format: "%.1f", ah)
    }
}

private struct XiaohaScannerSheet: View {
    @ObservedObject var controller: DashboardController
    let onBind: (XiaohaBatteryReading) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                if controller.discoveredXiaohaReadings.isEmpty {
                    HStack(spacing: 10) {
                        ProgressView()
                        Text("正在搜索附近小哈锂电…")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 12)
                } else {
                    ForEach(controller.discoveredXiaohaReadings, id: \.devicePrefix) { item in
                        Button {
                            onBind(item)
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 3) {
                                    Text(item.devicePrefix)
                                        .font(.subheadline.weight(.bold).monospaced())
                                        .foregroundStyle(.primary)
                                    Text("当前电量 \(item.percent)%")
                                        .font(.caption)
                                        .foregroundStyle(.green)
                                }
                                Spacer()
                                Text(item.rssi >= -65 ? "信号强" : (item.rssi >= -80 ? "信号中" : "信号弱"))
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                        }
                    }
                }
            }
            .navigationTitle("绑定小哈锂电")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("关闭") { dismiss() }
                }
            }
            .onAppear { controller.startBLEScan() }
            .onDisappear { controller.stopBLEScan() }
        }
    }
}
#endif
