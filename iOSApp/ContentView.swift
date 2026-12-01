#if os(iOS)
import SwiftUI
import UIKit

#if canImport(NinebotDashCore)
import NinebotDashCore
#endif

struct ContentView: View {
    @Environment(\.openURL) private var openURL
    @StateObject private var controller = DashboardController()
    @State private var showSettings = false
    @State private var showBLESettings = false
    @State private var showControllerSettings = false
    @State private var showBatterySettings = false
    @State private var showNavigationSheet = false
    @State private var showLogs = true
    @State private var copiedURLHint = false
    @State private var copiedLogHint = false
    @State private var exportedShareItem: ShareableURL?

    var body: some View {
        ZStack {
            NavigationStack {
                ScrollView {
                    VStack(spacing: 16) {
                        if controller.isUpdateAvailable && !controller.updateBannerDismissed,
                           let release = controller.latestReleaseInfo {
                            updateNotificationBanner(release: release)
                        }
                        previewBezelCard
                        primaryControlCard
                        navigationCard
                        bleTelemetryCard
                        if controller.externalControllerConfig.enabled {
                            externalControllerCard
                        }
                        themeSelectorCard
                        httpPreviewCard
                        quickActionsCard
                        logsDisclosureCard
                    }
                    .padding(.horizontal, 16)
                    .padding(.vertical, 12)
                }
                .background(Color(red: 0.04, green: 0.06, blue: 0.10).ignoresSafeArea())
                .navigationTitle("NinebotDash")
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .navigationBarTrailing) {
                        Button {
                            showSettings = true
                        } label: {
                            Image(systemName: "slider.horizontal.3")
                        }
                    }
                }
                .sheet(isPresented: $showSettings) {
                    SettingsSheet(
                        controller: controller,
                        onOpenBLESettings: {
                            showSettings = false
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                                showBLESettings = true
                            }
                        },
                        onOpenControllerSettings: {
                            showSettings = false
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                                showControllerSettings = true
                            }
                        },
                        onOpenBatterySettings: {
                            showSettings = false
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                                showBatterySettings = true
                            }
                        },
                        onOpenNavigationSettings: {
                            showSettings = false
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                                showNavigationSheet = true
                            }
                        },
                        onOpenWelcomeNotice: {
                            showSettings = false
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                                controller.reopenWelcomeNotice()
                            }
                        }
                    )
                }
                .sheet(isPresented: $showBLESettings) {
                    BLESettingsView(controller: controller)
                }
                .sheet(isPresented: $showControllerSettings) {
                    ExternalControllerSettingsView(controller: controller)
                }
                .sheet(isPresented: $showBatterySettings) {
                    BatterySettingsView(controller: controller)
                }
                .sheet(isPresented: $showNavigationSheet) {
                    NavigationSheetView(controller: controller)
                }
                .sheet(item: $exportedShareItem) { item in
                    ActivityShareSheet(items: [item.url]) {
                        exportedShareItem = nil
                    }
                    .ignoresSafeArea()
                }
            }

            if controller.showWelcomeNotice {
                WelcomeNoticeOverlay {
                    controller.dismissWelcomeNotice()
                }
                .transition(.opacity)
                .zIndex(10)
            }
        }
        .animation(.easeInOut(duration: 0.2), value: controller.showWelcomeNotice)
        .onAppear {
            controller.onHomeAppear()
        }
    }

    private func updateNotificationBanner(release: AppReleaseInfo) -> some View {
        HStack(alignment: .center, spacing: 10) {
            Image(systemName: "arrow.down.circle.fill")
                .font(.title3)
                .foregroundStyle(.cyan)
            VStack(alignment: .leading, spacing: 2) {
                Text("发现新版本 \(release.tagName)")
                    .font(.subheadline.weight(.bold))
                    .foregroundStyle(.white)
                Text("当前 v\(controller.currentAppShortVersion) · 前往 GitHub 页面下载更新")
                    .font(.caption)
                    .foregroundStyle(.white.opacity(0.75))
            }
            Spacer(minLength: 4)
            Button("前往下载") {
                if let url = URL(string: AppUpdateChecker.sanitizedReleaseURL(release.releaseURL)) {
                    openURL(url)
                }
            }
            .font(.caption.weight(.bold))
            .buttonStyle(.borderedProminent)
            .tint(.cyan)
            .foregroundStyle(.black)

            Button {
                controller.dismissUpdateBanner()
            } label: {
                Image(systemName: "xmark")
                    .font(.caption.weight(.bold))
                    .foregroundStyle(.white.opacity(0.65))
                    .padding(6)
            }
            .accessibilityLabel("关闭更新提示")
        }
        .padding(12)
        .background(Color.cyan.opacity(0.14))
        .overlay(
            RoundedRectangle(cornerRadius: 16, style: .continuous)
                .stroke(Color.cyan.opacity(0.45), lineWidth: 1)
        )
        .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
    }

    private var previewBezelCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("仪表实时预览", systemImage: "display")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                Spacer()
                Text(controller.dashboardModel.shortBadge)
                    .font(.caption.weight(.bold))
                    .padding(.horizontal, 7)
                    .padding(.vertical, 3)
                    .background(Color.white.opacity(0.12))
                    .foregroundStyle(.white.opacity(0.85))
                    .clipShape(Capsule())
                Text(sourceBadgeTitle)
                    .font(.caption.weight(.bold))
                    .padding(.horizontal, 8)
                    .padding(.vertical, 3)
                    .background(sourceBadgeColor.opacity(0.28))
                    .foregroundStyle(sourceBadgeColor)
                    .clipShape(Capsule())
            }

            LiveDashboardPreviewCanvas(store: controller.previewStore)
                .aspectRatio(848.0 / 480.0, contentMode: .fit)
                .overlay(
                    RoundedRectangle(cornerRadius: 14, style: .continuous)
                        .stroke(Color.cyan.opacity(0.28), lineWidth: 1)
                )
        }
        .padding(14)
        .background(Color.white.opacity(0.05))
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private var primaryControlCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 10) {
                Circle()
                    .fill(statusDotColor)
                    .frame(width: 10, height: 10)
                VStack(alignment: .leading, spacing: 2) {
                    Text(controller.isStreamingToNinebot ? controller.streamStats.statusText : "未推流 · 目标 \(controller.targetIP)")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white)
                    if controller.isStreamingToNinebot {
                        let rttPart = controller.streamStats.currentRttMs > 0
                            ? String(format: " | 延迟 %.0fms", controller.streamStats.currentRttMs)
                            : ""
                        let flowPart = controller.streamStats.congestionLevel > 0
                            ? " | 降档排空中"
                            : ""
                        let healPart = controller.streamStats.socketRecoveryCount > 0
                            ? " | 自愈 \(controller.streamStats.socketRecoveryCount) 次"
                            : ""
                        Text(String(format: "%.1f FPS | %.0f kbps%@%@%@ | 已发 %llu 帧",
                                    controller.streamStats.currentFps,
                                    controller.streamStats.currentKbps,
                                    rttPart,
                                    flowPart,
                                    healPart,
                                    controller.streamStats.framesSent))
                            .font(.caption.monospacedDigit())
                            .foregroundStyle(.secondary)
                    } else {
                        if controller.hasEverConnectedBLE, let detected = controller.detectedDashboardWiFi {
                            Text("已检测到仪表 Wi-Fi：\(detected.localIP) → \(detected.gatewayIP)\(controller.hasValidBLECredentials ? "（点开始投屏同步连蓝牙）" : "")")
                                .font(.caption)
                                .foregroundStyle(.cyan)
                        } else if controller.hasValidBLECredentials && !isBLEKeyInvalid {
                            Text("已配置蓝牙凭证：点击下方「开始投屏」将自动同步连接车辆蓝牙")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        } else {
                            Text("开完仪表投屏后请上划关闭「九号出行」，再点下方开始投屏")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                Spacer()
            }

            if controller.isStreamingToNinebot && controller.streamStats.unsupportedDashboardDetected {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: "xmark.octagon.fill")
                            .foregroundStyle(.red)
                            .font(.subheadline)
                        Text(controller.streamStats.unsupportedDashboardMessage ?? "检测到仪表尺寸设置不匹配，请在设置页切换对应尺寸。")
                            .font(.caption)
                            .foregroundStyle(.red)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    if let suggested = controller.streamStats.suggestedDashboardModel {
                        Button {
                            controller.switchDashboardModel(suggested)
                        } label: {
                            Label("一键切换为\(suggested.shortActionTitle)并重连", systemImage: "arrow.left.arrow.right")
                                .font(.caption.weight(.bold))
                                .frame(maxWidth: .infinity)
                                .padding(.vertical, 7)
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(.red)
                        .foregroundStyle(.white)
                    }
                }
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.red.opacity(0.14))
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .stroke(Color.red.opacity(0.45), lineWidth: 1)
                )
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            }

            if controller.isStreamingToNinebot && controller.streamStats.portConflictDetected {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(alignment: .top, spacing: 8) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundStyle(.orange)
                            .font(.subheadline)
                        Text("检测到「九号出行」仍在后台占用投屏通道，仪表极易黑屏、卡顿或过一会断联。\n① 推荐：后台上划关闭「九号出行」，再点下方按钮立即重连；\n② 若划掉九号出行会导致你的车机退出投屏：请先停止投屏 → 先启动 NinebotDash 占位 → 再开九号投屏后切回，并在设置中开启「防官方投屏抢屏」。")
                            .font(.caption)
                            .foregroundStyle(.orange)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    Button {
                        controller.retryExclusivePortRebind()
                    } label: {
                        Label("立即重新接管投屏", systemImage: "arrow.triangle.2.circlepath")
                            .font(.caption.weight(.bold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 7)
                    }
                    .buttonStyle(.borderedProminent)
                    .tint(.orange)
                    .foregroundStyle(.black)
                }
                .padding(10)
                .frame(maxWidth: .infinity, alignment: .leading)
                .background(Color.orange.opacity(0.14))
                .overlay(
                    RoundedRectangle(cornerRadius: 10, style: .continuous)
                        .stroke(Color.orange.opacity(0.45), lineWidth: 1)
                )
                .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
            }

            Button {
                controller.toggleNinebotStreaming()
            } label: {
                HStack {
                    Image(systemName: controller.isStreamingToNinebot ? "stop.fill" : "play.fill")
                    Text(controller.isStreamingToNinebot ? "停止仪表投屏" : "开始投屏到\(controller.dashboardModel.shortActionTitle)")
                        .fontWeight(.bold)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(controller.isStreamingToNinebot ? Color.red : Color.cyan)
                .foregroundStyle(controller.isStreamingToNinebot ? Color.white : Color.black)
                .clipShape(RoundedRectangle(cornerRadius: 14, style: .continuous))
            }
        }
        .padding(14)
        .background(Color.white.opacity(0.05))
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private var navigationCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Circle()
                    .fill(navDotColor)
                    .frame(width: 10, height: 10)
                VStack(alignment: .leading, spacing: 2) {
                    HStack(spacing: 6) {
                        Text("高德骑行导航")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.white)
                        Text(controller.navTravelMode.shortLabel)
                            .font(.caption2.weight(.bold))
                            .padding(.horizontal, 6)
                            .padding(.vertical, 2)
                            .background(Color.cyan.opacity(0.18))
                            .foregroundStyle(.cyan)
                            .clipShape(Capsule())
                    }
                    Text(controller.isNavigationActive
                         ? "目的地：\(controller.navHUDState.destinationName)"
                         : (controller.amapKeyConfigured ? "已就绪 · 点击搜索目的地开始骑行导航" : "未配置高德 Key · 点击填写您自己的 Key"))
                        .font(.caption)
                        .foregroundStyle(controller.isNavigationActive ? .cyan : .secondary)
                        .lineLimit(1)
                }
                Spacer()
                Button(controller.isNavigationActive ? "换地点" : (controller.amapKeyConfigured ? "设目的地" : "去配置")) {
                    showNavigationSheet = true
                }
                .font(.caption.weight(.bold))
                .buttonStyle(.borderedProminent)
                .tint(.cyan)
                .foregroundStyle(.black)
            }

            if controller.isNavigationActive {
                Text(controller.navigationSummaryLine)
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.white.opacity(0.88))
                HStack(spacing: 8) {
                    if controller.selectedTheme != .navHud {
                        Button {
                            controller.selectedTheme = .navHud
                        } label: {
                            Label("切到战机导航仪表", systemImage: "map.fill")
                                .font(.caption.weight(.bold))
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.bordered)
                        .tint(.cyan)
                    }
                    Button(role: .destructive) {
                        controller.stopNavigation()
                    } label: {
                        Label("结束导航", systemImage: "xmark.circle")
                            .font(.caption.weight(.semibold))
                            .frame(maxWidth: controller.selectedTheme == .navHud ? .infinity : nil)
                    }
                    .buttonStyle(.bordered)
                    .tint(.red)
                }
            }
        }
        .padding(14)
        .background(Color.white.opacity(0.05))
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private var navDotColor: Color {
        switch controller.navHUDState.status {
        case .navigating: return .cyan
        case .rerouting, .planning: return .orange
        case .arrived: return .green
        case .error: return .red
        case .idle: return controller.amapKeyConfigured ? .green : .gray
        }
    }

    private var bleTelemetryCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Circle()
                    .fill(bleDotColor)
                    .frame(width: 10, height: 10)
                VStack(alignment: .leading, spacing: 2) {
                    Text("九号蓝牙连接")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white)
                    Text(controller.bleState.statusText)
                        .font(.caption)
                        .foregroundStyle(bleSubtitleColor)
                        .lineLimit(2)
                }
                Spacer()
                Button(controller.isBLEActive ? "断开" : "连接") {
                    if controller.hasValidBLECredentials || controller.isBLEActive {
                        controller.toggleBLEConnection()
                    } else {
                        showBLESettings = true
                    }
                }
                .font(.caption.weight(.bold))
                .buttonStyle(.borderedProminent)
                .tint(controller.isBLEActive ? .red : .cyan)
                .foregroundStyle(controller.isBLEActive ? .white : .black)

                Button {
                    showBLESettings = true
                } label: {
                    Image(systemName: "gearshape")
                        .font(.caption.weight(.semibold))
                }
                .buttonStyle(.bordered)
                .tint(.blue)
            }

            if controller.bleState.isConnected {
                let d = controller.bleTelemetry
                let spd = d.speedKmh.map { String(format: "%.1f km/h", $0) } ?? "--"
                let pwr = TelemetrySnapshot.formatPower(d.powerWatts)
                let batSummary = controller.resolvedBattery.summaryText
                let rng = d.preferredRangeKm.map { String(format: " | 续航 %.1f km", $0) } ?? ""
                Text("车速 \(spd) | 功率 \(pwr) | \(batSummary)\(rng)")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.cyan)
                if controller.hasEverConnectedBLE && controller.bleProjectionTriggerEnabled {
                    Text("自动开屏：\(controller.tftProjectionState.statusText)")
                        .font(.caption2)
                        .foregroundStyle(controller.tftProjectionState.isActiveOrStarting ? .green : .secondary)
                }
            } else if controller.bmsConfig.enabled {
                HStack(spacing: 6) {
                    Image(systemName: "bolt.batteryblock.fill")
                        .foregroundStyle(controller.bmsState.isConnected ? .green : .orange)
                        .font(.caption)
                    Text(controller.resolvedBattery.sourceKind == .smartBMS
                         ? "独立电量：\(controller.resolvedBattery.summaryText)"
                         : "蓝牙 BMS：\(controller.bmsState.statusText)")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(controller.bmsState.isConnected ? .green : .orange)
                }
            } else if controller.batterySettings.xiaohaEnabled {
                HStack(spacing: 6) {
                    Image(systemName: "bolt.batteryblock.fill")
                        .foregroundStyle(.green)
                        .font(.caption)
                    Text(controller.resolvedBattery.sourceKind == .xiaohaBLE
                         ? "独立电量：\(controller.resolvedBattery.summaryText)"
                         : "已开启小哈锂电定时扫描（等待接收电量信号）")
                        .font(.caption.monospacedDigit())
                        .foregroundStyle(.green)
                }
            } else if controller.bleCredentials == nil {
                Text("未连车机蓝牙时默认无电量；可导入离线凭证连车，或在「电量设置」接入蓝牙 BMS / 小哈锂电")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(14)
        .background(Color.white.opacity(0.05))
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private var externalControllerCard: some View {
        let cfg = controller.externalControllerConfig
        let dotColor: Color = {
            switch controller.controllerState {
            case .connected: return .green
            case .scanning, .connecting, .reconnecting: return .orange
            case .error: return .red
            case .disconnected: return .gray
            }
        }()
        let subtitleColor: Color = {
            switch controller.controllerState {
            case .connected: return .green
            case .error: return .red
            default: return .secondary
            }
        }()
        return VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Circle()
                    .fill(dotColor)
                    .frame(width: 10, height: 10)
                VStack(alignment: .leading, spacing: 2) {
                    Text("外接控制器 · \(cfg.kind.displayName)")
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white)
                    Text(controller.controllerState.statusText)
                        .font(.caption)
                        .foregroundStyle(subtitleColor)
                        .lineLimit(2)
                }
                Spacer()
                Button(controller.isControllerActive ? "断开" : "连接") {
                    if cfg.isDeviceConfigured || controller.isControllerActive {
                        controller.toggleExternalControllerConnection()
                    } else {
                        showControllerSettings = true
                    }
                }
                .font(.caption.weight(.bold))
                .buttonStyle(.borderedProminent)
                .tint(controller.isControllerActive ? .red : .cyan)
                .foregroundStyle(controller.isControllerActive ? .white : .black)

                Button {
                    showControllerSettings = true
                } label: {
                    Image(systemName: "gearshape")
                        .font(.caption.weight(.semibold))
                }
                .buttonStyle(.bordered)
                .tint(.blue)
            }

            if controller.controllerState.isConnected {
                let t = controller.controllerTelemetry
                let spd = t.speedKmh.map { String(format: "%.1f km/h", $0) } ?? "--"
                let pwr = TelemetrySnapshot.formatPower(t.powerWatts)
                let volt = t.packVoltageVolts.map { String(format: "%.1fV", $0) } ?? "--"
                Text("车速 \(spd) | 功率 \(pwr) | 电压 \(volt)")
                    .font(.caption.monospacedDigit())
                    .foregroundStyle(.cyan)
            } else if !cfg.isDeviceConfigured {
                Text("尚未选择控制器，请点右侧齿轮扫描并选择设备")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            } else if let summary = cfg.lastAutoSyncedSummary, !summary.isEmpty {
                Text("已同步参数：\(summary)")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(14)
        .background(Color.white.opacity(0.05))
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private var themeSelectorCard: some View {
        let columns = [
            GridItem(.flexible(), spacing: 10),
            GridItem(.flexible(), spacing: 10)
        ]
        return VStack(alignment: .leading, spacing: 10) {
            Text("仪表 UI 主题")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(.white)

            LazyVGrid(columns: columns, spacing: 10) {
                ForEach(DashboardTheme.allCases) { theme in
                    ThemeOptionButton(
                        theme: theme,
                        isSelected: controller.selectedTheme == theme,
                        action: { controller.selectedTheme = theme }
                    )
                }
            }
        }
        .padding(14)
        .background(Color.white.opacity(0.05))
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private var httpPreviewCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack {
                Label("网页实时预览与日志", systemImage: "globe")
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white)
                Spacer()
                Toggle("", isOn: Binding(
                    get: { controller.isPreviewServerRunning },
                    set: { _ in controller.togglePreviewServer() }
                ))
                .labelsHidden()
                .tint(.cyan)
            }

            if controller.isPreviewServerRunning {
                HStack {
                    Text(controller.httpPreviewURLString)
                        .font(.footnote.monospaced())
                        .foregroundStyle(.cyan)
                        .lineLimit(1)
                    Spacer()
                    Button(copiedURLHint ? "已复制" : "复制") {
                        UIPasteboard.general.string = controller.httpPreviewURLString
                        copiedURLHint = true
                        DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                            copiedURLHint = false
                        }
                    }
                    .font(.caption.weight(.semibold))
                    .buttonStyle(.bordered)
                    .tint(.cyan)

                    if let url = URL(string: "http://127.0.0.1:\(controller.activeHttpPort)") {
                        Link("本机打开", destination: url)
                            .font(.caption.weight(.semibold))
                            .buttonStyle(.bordered)
                            .tint(.blue)
                    }
                }
                Text("浏览器打开可实时预览画面、切换主题、保存截图，也可直接下载完整诊断日志。")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(14)
        .background(Color.white.opacity(0.05))
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private var quickActionsCard: some View {
        VStack(alignment: .leading, spacing: 12) {
            Toggle(isOn: $controller.isDemoMode) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("模拟骑行模式（演示用）")
                        .font(.subheadline.weight(.semibold))
                    Text("关闭后优先使用车辆蓝牙数据，未连蓝牙时自动改用手机测速")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
            }
            .tint(.purple)

            HStack(spacing: 10) {
                Button {
                    showBatterySettings = true
                } label: {
                    Label("电量与电压", systemImage: "battery.75")
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                }
                .buttonStyle(.bordered)
                .tint(.green)

                Button {
                    showBLESettings = true
                } label: {
                    Label("蓝牙凭证", systemImage: "wave.3.right")
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                }
                .buttonStyle(.bordered)
                .tint(.cyan)

                Button {
                    controller.resetTrip()
                } label: {
                    Label("清零", systemImage: "arrow.counterclockwise")
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 10)
                }
                .buttonStyle(.bordered)
                .tint(.orange)
            }
        }
        .padding(14)
        .background(Color.white.opacity(0.05))
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private var logsDisclosureCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            Button {
                withAnimation { showLogs.toggle() }
            } label: {
                HStack {
                    Label("诊断日志与导出（\(controller.logs.count) 条）", systemImage: "doc.text.magnifyingglass")
                        .font(.subheadline.weight(.semibold))
                    Spacer()
                    Image(systemName: showLogs ? "chevron.up" : "chevron.down")
                }
                .foregroundStyle(.white)
            }

            HStack(spacing: 8) {
                Button {
                    guard exportedShareItem == nil,
                          let url = controller.exportDiagnosticFileURL() else { return }
                    exportedShareItem = ShareableURL(url: url)
                } label: {
                    Label("导出日志 (.txt)", systemImage: "square.and.arrow.up")
                        .font(.caption.weight(.bold))
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 8)
                }
                .buttonStyle(.borderedProminent)
                .tint(.cyan)
                .foregroundStyle(.black)

                Button {
                    UIPasteboard.general.string = controller.exportDiagnosticText()
                    copiedLogHint = true
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.5) {
                        copiedLogHint = false
                    }
                } label: {
                    Label(copiedLogHint ? "已复制" : "复制全部", systemImage: "doc.on.doc")
                        .font(.caption.weight(.semibold))
                        .padding(.vertical, 8)
                }
                .buttonStyle(.bordered)
                .tint(.blue)

                Button {
                    controller.clearLogs()
                } label: {
                    Image(systemName: "trash")
                        .font(.caption.weight(.semibold))
                        .padding(.vertical, 8)
                }
                .buttonStyle(.bordered)
                .tint(.red)
            }

            if showLogs {
                ScrollViewReader { proxy in
                    ScrollView {
                        LazyVStack(alignment: .leading, spacing: 4) {
                            ForEach(Array(controller.logs.enumerated()), id: \.offset) { idx, line in
                                Text(line)
                                    .font(.caption2.monospaced())
                                    .foregroundStyle(.white.opacity(0.88))
                                    .textSelection(.enabled)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .id(idx)
                            }
                        }
                    }
                    .frame(height: 190)
                    .padding(10)
                    .background(Color.black.opacity(0.5))
                    .clipShape(RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .onChange(of: controller.logs.count) { count in
                        if count > 0 {
                            withAnimation(.easeOut(duration: 0.15)) {
                                proxy.scrollTo(count - 1, anchor: .bottom)
                            }
                        }
                    }
                }
            }
        }
        .padding(14)
        .background(Color.white.opacity(0.05))
        .clipShape(RoundedRectangle(cornerRadius: 18, style: .continuous))
    }

    private var statusDotColor: Color {
        if !controller.isStreamingToNinebot { return .gray }
        if controller.streamStats.unsupportedDashboardDetected { return .red }
        if controller.streamStats.portConflictDetected { return .orange }
        return controller.streamStats.isConnected ? .green : .orange
    }

    private var isBLEKeyInvalid: Bool {
        if case .keyInvalid = controller.bleState { return true }
        return false
    }

    private var bleDotColor: Color {
        switch controller.bleState {
        case .connected: return .green
        case .connecting, .authenticating, .reconnecting: return .orange
        case .keyInvalid, .error: return .red
        case .disconnected: return .gray
        }
    }

    private var bleSubtitleColor: Color {
        switch controller.bleState {
        case .keyInvalid, .error: return .red
        case .connected: return .green
        default: return .secondary
        }
    }

    private var sourceBadgeTitle: String {
        if controller.isDemoMode { return "模拟骑行" }
        if controller.activeTelemetrySource == .externalController && controller.controllerState.isConnected {
            return controller.externalControllerConfig.kind.shortBadge
        }
        if controller.activeTelemetrySource == .vehicleBLE && controller.bleState.isConnected {
            return "车辆蓝牙"
        }
        return "手机定位"
    }

    private var sourceBadgeColor: Color {
        if controller.isDemoMode { return .purple }
        if controller.activeTelemetrySource == .externalController && controller.controllerState.isConnected {
            return .cyan
        }
        if controller.activeTelemetrySource == .vehicleBLE && controller.bleState.isConnected {
            return .cyan
        }
        return .green
    }
}

private struct LiveDashboardPreviewCanvas: View {
    @ObservedObject var store: DashboardPreviewStore

    var body: some View {
        ZStack {
            RoundedRectangle(cornerRadius: 14, style: .continuous)
                .fill(Color.black)
            if let img = store.image {
                Image(decorative: img, scale: 1.0)
                    .resizable()
                    .aspectRatio(848.0 / 480.0, contentMode: .fit)
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
            } else {
                ProgressView("正在渲染仪表画面…")
                    .tint(.cyan)
            }
        }
    }
}

private struct ThemeOptionButton: View {
    let theme: DashboardTheme
    let isSelected: Bool
    let action: () -> Void

    private var shortTag: String {
        switch theme {
        case .cyberSport: return "霓虹圆弧"
        case .trackPro: return "赛道转速条"
        case .daylightClean: return "强光白底"
        case .motoSport: return "机车 TFT 运动"
        case .hyperdrive: return "曲速反应堆"
        case .bladeSport: return "折线功率条"
        case .kinetikRace: return "中置功率环"
        case .virtualCockpit: return "金属红针表盘"
        case .navHud: return "对称地图导航"
        case .warpTunnel: return "动态科幻穿梭"
        }
    }

    var body: some View {
        let bgColor = isSelected ? Color.cyan.opacity(0.22) : Color.white.opacity(0.04)
        let fgColor = isSelected ? Color.cyan : Color.white
        let borderColor = isSelected ? Color.cyan : Color.white.opacity(0.12)

        Button(action: action) {
            VStack(spacing: 4) {
                Text(theme.displayName)
                    .font(.subheadline.weight(.bold))
                Text(shortTag)
                    .font(.caption2)
                    .opacity(0.8)
            }
            .frame(maxWidth: .infinity)
            .padding(.vertical, 10)
            .background(bgColor)
            .foregroundStyle(fgColor)
            .overlay(
                RoundedRectangle(cornerRadius: 12, style: .continuous)
                    .stroke(borderColor, lineWidth: 1.2)
            )
            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
        }
    }
}

private struct ShareableURL: Identifiable, Equatable {
    let url: URL
    var id: String { url.path }
}

private struct ActivityShareSheet: UIViewControllerRepresentable {
    let items: [Any]
    let onComplete: () -> Void

    func makeUIViewController(context: Context) -> UIActivityViewController {
        let controller = UIActivityViewController(activityItems: items, applicationActivities: nil)
        controller.completionWithItemsHandler = { _, _, _, _ in
            DispatchQueue.main.async {
                onComplete()
            }
        }
        return controller
    }

    func updateUIViewController(_ uiViewController: UIActivityViewController, context: Context) {}
}

private struct WelcomeNoticeOverlay: View {
    let onConfirm: () -> Void

    private let steps: [(number: String, title: String, detail: String)] = [
        ("1", "连接仪表 Wi-Fi", "手机先连上九号仪表发出的 Wi-Fi 热点。"),
        ("2", "先打开 NinebotDash", "保持官方「九号出行」处于完全关闭状态，先打开本 App。"),
        ("3", "打开九号出行进投屏", "再打开「九号出行」进入仪表投屏，等待仪表屏幕出现画面。"),
        ("4", "划掉九号出行并投屏", "仪表出画后，立即在后台彻底划掉「九号出行」，切回本 App 点击「开始投屏」。")
    ]

    var body: some View {
        ZStack {
            Color.black.opacity(0.72)
                .ignoresSafeArea()

            ScrollView {
                VStack(alignment: .leading, spacing: 14) {
                    HStack(spacing: 10) {
                        Image(systemName: "checkmark.shield.fill")
                            .font(.title2)
                            .foregroundStyle(.cyan)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("欢迎使用 NinebotDash")
                                .font(.headline.weight(.bold))
                                .foregroundStyle(.white)
                            Text("开源免费 · 首次使用提示")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }

                    VStack(alignment: .leading, spacing: 6) {
                        HStack(spacing: 6) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .font(.subheadline)
                                .foregroundStyle(.orange)
                            Text("免费声明 · 谨防被骗")
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(.orange)
                        }
                        Text("本软件完全免费开源，不收取任何费用！如您通过付费购买或他人倒卖渠道获取，请提高警惕谨防被骗。")
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.92))
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(12)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(Color.orange.opacity(0.14))
                    .overlay(
                        RoundedRectangle(cornerRadius: 12, style: .continuous)
                            .stroke(Color.orange.opacity(0.45), lineWidth: 1)
                    )
                    .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))

                    VStack(alignment: .leading, spacing: 10) {
                        Text("推荐投屏步骤")
                            .font(.subheadline.weight(.bold))
                            .foregroundStyle(.cyan)

                        ForEach(steps, id: \.number) { step in
                            HStack(alignment: .top, spacing: 10) {
                                Text(step.number)
                                    .font(.caption.weight(.bold))
                                    .foregroundStyle(.black)
                                    .frame(width: 20, height: 20)
                                    .background(Color.cyan)
                                    .clipShape(Circle())
                                    .padding(.top, 1)

                                VStack(alignment: .leading, spacing: 2) {
                                    Text(step.title)
                                        .font(.caption.weight(.bold))
                                        .foregroundStyle(.white)
                                    Text(step.detail)
                                        .font(.caption)
                                        .foregroundStyle(.white.opacity(0.78))
                                        .fixedSize(horizontal: false, vertical: true)
                                }
                            }
                        }
                    }

                    Text("提示：模拟骑行模式默认已关闭，如需在家预览仪表效果可在首页手动开启。")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)

                    Button(action: onConfirm) {
                        Text("我已知晓，开始使用")
                            .font(.subheadline.weight(.bold))
                            .frame(maxWidth: .infinity)
                            .padding(.vertical, 12)
                            .background(Color.cyan)
                            .foregroundStyle(.black)
                            .clipShape(RoundedRectangle(cornerRadius: 12, style: .continuous))
                    }
                    .padding(.top, 2)
                }
                .padding(18)
                .background(Color(red: 0.08, green: 0.11, blue: 0.18))
                .overlay(
                    RoundedRectangle(cornerRadius: 20, style: .continuous)
                        .stroke(Color.cyan.opacity(0.35), lineWidth: 1)
                )
                .clipShape(RoundedRectangle(cornerRadius: 20, style: .continuous))
                .padding(.horizontal, 22)
                .padding(.vertical, 36)
            }
            .scrollIndicators(.hidden)
        }
    }
}

private struct SettingsSheet: View {
    @Environment(\.openURL) private var openURL
    @ObservedObject var controller: DashboardController
    let onOpenBLESettings: () -> Void
    let onOpenControllerSettings: () -> Void
    let onOpenBatterySettings: () -> Void
    let onOpenNavigationSettings: () -> Void
    let onOpenWelcomeNotice: () -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            Form {
                Section("高德骑行导航") {
                    Button {
                        onOpenNavigationSettings()
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Label("高德地图 Key / 目的地与路线设置", systemImage: "map")
                                Text(controller.amapKeyConfigured
                                     ? "已配置 Key · \(controller.navTravelMode.displayName)"
                                     : "尚未配置高德地图 Key")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }

                Section("电量源与电压模拟") {
                    Button {
                        onOpenBatterySettings()
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Label("电量来源 / 小哈锂电 / 电压模拟", systemImage: "battery.75")
                                Text(controller.resolvedBattery.summaryText)
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }

                Section("九号蓝牙连接") {
                    Toggle("优先使用车辆蓝牙数据", isOn: $controller.preferBLETelemetry)
                    Button {
                        onOpenBLESettings()
                    } label: {
                        HStack {
                            Label("车辆 SN / 离线凭证与车型配置", systemImage: "wave.3.right")
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }

                Section("外接控制器") {
                    Button {
                        onOpenControllerSettings()
                    } label: {
                        HStack {
                            VStack(alignment: .leading, spacing: 2) {
                                Label("远驱等第三方控制器连接", systemImage: "cpu")
                                Text(controller.externalControllerConfig.enabled
                                     ? "\(controller.externalControllerConfig.kind.displayName) · \(controller.controllerState.statusText)"
                                     : "未启用（支持与九号蓝牙同时连接）")
                                    .font(.caption)
                                    .foregroundStyle(.secondary)
                            }
                            Spacer()
                            Image(systemName: "chevron.right")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                    }
                }

                Section("九号仪表连接") {
                    Picker("仪表尺寸", selection: $controller.dashboardModel) {
                        ForEach(NinebotDashboardModel.allCases) { model in
                            Text(model.displayName).tag(model)
                        }
                    }
                    Text(controller.dashboardModel.specSummary)
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                    HStack {
                        Text("仪表地址")
                        Spacer()
                        TextField(controller.dashboardModel.defaultIP, text: $controller.targetIP)
                            .multilineTextAlignment(.trailing)
                            .keyboardType(.decimalPad)
                    }
                    Picker("画面帧率", selection: $controller.targetFps) {
                        Text("12 FPS（省电）").tag(12)
                        Text("15 FPS（低延迟推荐）").tag(15)
                        Text("20 FPS（流畅均衡）").tag(20)
                        Text("25 FPS（高帧率）").tag(25)
                        Text("30 FPS（极限）").tag(30)
                    }
                    if controller.targetFps > 15 {
                        HStack(alignment: .top, spacing: 6) {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .font(.caption)
                                .foregroundStyle(.orange)
                            Text("当前高于 15 FPS，会明显增加仪表画面与车速显示延迟，建议切回 15 FPS。")
                                .font(.caption2)
                                .foregroundStyle(.orange)
                        }
                        .padding(.vertical, 2)
                    }
                    if controller.dashboardModel == .fourThreeInch {
                        Text("4.3 寸仪表最高帧率自动限制为 10 FPS，避免车机卡顿。")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    } else if controller.dashboardModel == .sevenInch {
                        Text("7 寸仪表最高帧率自动限制为 25 FPS，画面自动等比适配大屏。")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                    Toggle("锁屏后台保活", isOn: $controller.keepAliveEnabled)
                    if controller.hasEverConnectedBLE {
                        Toggle(isOn: $controller.autoConnectAndCastOnDashboardWiFi) {
                            VStack(alignment: .leading, spacing: 2) {
                                Text("检测到仪表 Wi-Fi 自动连蓝牙并投屏")
                                Text("需已保存有效蓝牙凭证：连上仪表 Wi-Fi 并确认车辆在线后自动开播（防家用路由误触）")
                                    .font(.caption2)
                                    .foregroundStyle(.secondary)
                            }
                        }
                        if let detected = controller.detectedDashboardWiFi {
                            Text("已检测到仪表 Wi-Fi：\(detected.gatewayIP)")
                                .font(.caption2.monospaced())
                                .foregroundStyle(.cyan)
                        }
                    }
                    Toggle(isOn: $controller.antiPreemptKeepalive) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("防官方投屏抢屏")
                            Text("停车时保持画面持续刷新，避免后台「九号出行」抢回画面")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                    }
                }

                Section("表盘与测速响应") {
                    Toggle("车速灵敏度优化（推荐）", isOn: $controller.imuFusionEnabled)
                    if controller.imuFusionEnabled {
                        Picker("加速跟手度", selection: $controller.gpsLagCompensationSec) {
                            Text("轻度 (0.8s)").tag(0.8)
                            Text("标准 (1.4s · 推荐)").tag(1.4)
                            Text("激进 (2.0s)").tag(2.0)
                        }
                    }
                    Picker("速度表满刻度", selection: $controller.maxScaleKmh) {
                        Text("60 km/h").tag(60.0)
                        Text("80 km/h").tag(80.0)
                        Text("100 km/h").tag(100.0)
                        Text("120 km/h").tag(120.0)
                    }
                }

                Section("网页预览服务") {
                    HStack {
                        Text("服务端口")
                        Spacer()
                        TextField("9888", value: $controller.httpPort, format: .number)
                            .multilineTextAlignment(.trailing)
                            .keyboardType(.numberPad)
                    }
                    Button("应用端口并重启预览服务") {
                        controller.startPreviewServer()
                    }
                }

                Section("关于与更新") {
                    LabeledContent("版本", value: controller.appVersionLabel)
                    LabeledContent("更新状态", value: controller.updateStatusText)
                    Button {
                        controller.checkForUpdates(manual: true)
                    } label: {
                        HStack {
                            Label(controller.isCheckingForUpdates ? "正在检查更新…" : "检查版本更新", systemImage: "arrow.triangle.2.circlepath")
                            Spacer()
                            if controller.isCheckingForUpdates {
                                ProgressView()
                            }
                        }
                    }
                    .disabled(controller.isCheckingForUpdates)

                    Button {
                        let target = AppUpdateChecker.sanitizedReleaseURL(controller.latestReleaseInfo?.releaseURL)
                        if let url = URL(string: target) {
                            openURL(url)
                        }
                    } label: {
                        Label(
                            controller.isUpdateAvailable
                                ? "前往 GitHub 下载最新版本"
                                : "打开 GitHub Releases 页面",
                            systemImage: "arrow.up.right.square"
                        )
                    }

                    Button {
                        onOpenWelcomeNotice()
                    } label: {
                        Label("查看免费声明与使用步骤", systemImage: "info.circle")
                    }

                    LabeledContent("本机地址", value: controller.localIP)
                }
            }
            .navigationTitle("设置")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("完成") { dismiss() }
                }
            }
        }
    }
}
#endif
