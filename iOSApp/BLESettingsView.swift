// Copyright (c) 2026 Fancy (zyfzsi) <https://github.com/zyfzsi/NinebotDash>
// SPDX-License-Identifier: GPL-3.0-only
// Licensed under the GNU General Public License v3.0 with additional terms under Section 7 (see NOTICE).

#if os(iOS)
import SwiftUI
import UIKit

#if canImport(NinebotDashCore)
import NinebotDashCore
#endif

/// Full offline BLE configuration sheet:
/// - Scan nearby Ninebot vehicles or manually enter 14-char SN
/// - Paste user-supplied 32-char or 64-char HEX offline credential
/// - Select vehicle board/register profile preset or customize hex overrides
/// - Built-in usage & safety notes (credential preparation is left to the user)
struct BLESettingsView: View {
    private static let credentialGuideURLString = "https://github.com/liberty322/NinebotKey"

    @ObservedObject var controller: DashboardController
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL

    @State private var snInput: String = ""
    @State private var credentialInput: String = ""
    @State private var selectedPeripheralID: String?
    @State private var selectedDeviceName: String?
    @State private var parseFeedback: String?
    @State private var parseIsError: Bool = false

    @State private var showScannerSheet = false
    @State private var showOneClickPairingScanner = false
    @State private var showCredentialGuideSheet = false
    @State private var copiedGuideURL = false
    @State private var showAdvancedProfile = false
    @State private var showUsageGuide = false

    @State private var bleBoardHex: String = "04"
    @State private var disBoardHex: String = "01"
    @State private var vcuBoardHex: String = "09"
    @State private var tftBoardHex: String = "23"
    @State private var voltBoardHex: String = "01"
    @State private var voltRegHex: String = "33"
    @State private var nosBoardHex: String = "01"
    @State private var nosRegHex: String = "5E"
    @State private var autoProbeVoltage: Bool = true

    var body: some View {
        NavigationStack {
            Form {
                statusAndPrioritySection
                oneClickPairingSection
                if controller.hasEverConnectedBLE {
                    tftProjectionSection
                    if controller.dashboardModel == .fiveInch {
                        tftNaviThemeSection
                    }
                }
                credentialsSection
                vehicleProfileSection
                usageGuideSection
            }
            .navigationTitle("九号蓝牙连接")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("完成") {
                        if controller.isBLEPairingActive {
                            controller.cancelBLEPairing()
                        }
                        dismiss()
                    }
                }
            }
            .onAppear { loadDraftFromController() }
            .onChange(of: controller.bleCredentials) { creds in
                if let creds {
                    snInput = creds.sn
                    selectedPeripheralID = creds.preferredPeripheralID
                    selectedDeviceName = creds.preferredDeviceName
                }
            }
            .onDisappear {
                credentialInput = ""
                if controller.isBLEPairingActive {
                    controller.cancelBLEPairing()
                }
            }
            .sheet(isPresented: $showOneClickPairingScanner) {
                BLEOneClickPairingScannerSheet(controller: controller) { device in
                    showOneClickPairingScanner = false
                    controller.startOneClickBLEPairing(device: device)
                }
            }
            .sheet(isPresented: $showScannerSheet) {
                BLEScannerSheet(controller: controller) { device in
                    let rawName = device.name.trimmingCharacters(in: .whitespacesAndNewlines)
                    let candidate = rawName.uppercased()
                    if device.looksLikeNinebotSN || snInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
                        snInput = candidate
                    }
                    selectedDeviceName = rawName.isEmpty ? nil : rawName
                    selectedPeripheralID = device.id
                    showScannerSheet = false
                }
            }
            .sheet(isPresented: $showCredentialGuideSheet) {
                credentialGuideSheet
            }
        }
    }

    private var statusAndPrioritySection: some View {
        Section {
            HStack {
                Circle()
                    .fill(bleStatusColor)
                    .frame(width: 10, height: 10)
                Text(controller.bleState.statusText)
                    .font(.subheadline.weight(.semibold))
                Spacer()
                Button(controller.isBLEActive ? "断开" : "连接车辆") {
                    controller.toggleBLEConnection()
                }
                .buttonStyle(.borderedProminent)
                .tint(controller.isBLEActive ? DS.red : DS.accent)
                .foregroundStyle(DS.onAccent)
                .disabled((!controller.hasValidBLECredentials && !controller.isBLEActive) || controller.isBLEPairingActive)
            }

            Toggle("优先使用车辆蓝牙数据（断连自动改用手机测速）", isOn: $controller.preferBLETelemetry)

            if let creds = controller.bleCredentials {
                let keyInvalidMessage: String? = {
                    if case .keyInvalid(let msg) = controller.bleState { return msg }
                    return nil
                }()
                HStack {
                    Image(systemName: keyInvalidMessage != nil ? "exclamationmark.triangle.fill" : "checkmark.shield.fill")
                        .foregroundStyle(keyInvalidMessage != nil ? DS.red : DS.green)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(keyInvalidMessage ?? "离线蓝牙凭证\(creds.authorizationStatusSummary())")
                            .font(.caption.weight(.semibold))
                        Text("车辆 SN：\(creds.sn) | 已加密存于本机")
                            .font(.caption2.monospaced())
                            .foregroundStyle(.secondary)
                    }
                }
            }
        } header: {
            Text(connectionStatusHeaderText)
        } footer: {
            Text("避免与官方「九号出行」App 后台并发连接车辆，以免触发断线或投屏延迟。")
        }
    }

    private var pairingStatusTint: Color {
        switch controller.blePairingState {
        case .readyForButtonPress, .succeeded: return DS.green
        case .failed: return DS.red
        case .reconnecting: return DS.amber
        case .connecting, .handshaking, .waitingVehicleReady, .verifying: return DS.accentText
        case .idle: return .secondary
        }
    }

    private var oneClickPairingSection: some View {
        let isKeyInvalid: Bool = {
            if case .keyInvalid = controller.bleState { return true }
            return false
        }()
        return Section {
            if controller.blePairingState != .idle {
                let tint = pairingStatusTint
                let isReady = controller.blePairingState.isReadyForButtonPress
                VStack(alignment: .leading, spacing: 10) {
                    HStack(alignment: .center, spacing: 10) {
                        if controller.isBLEPairingActive && !isReady {
                            ProgressView()
                                .controlSize(.small)
                                .tint(tint)
                        } else if isReady || {
                            if case .succeeded = controller.blePairingState { return true }
                            return false
                        }() {
                            Image(systemName: isReady ? "hand.tap.fill" : "checkmark.circle.fill")
                                .foregroundStyle(tint)
                        } else {
                            Image(systemName: "exclamationmark.triangle.fill")
                                .foregroundStyle(tint)
                        }
                        Text(controller.blePairingState.statusText)
                            .font(isReady ? .subheadline.weight(.bold) : .caption.weight(.medium))
                            .foregroundStyle(isReady ? tint : .primary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(tint.opacity(isReady ? 0.16 : 0.10), in: RoundedRectangle(cornerRadius: 10, style: .continuous))
                    .overlay {
                        if isReady {
                            RoundedRectangle(cornerRadius: 10, style: .continuous)
                                .strokeBorder(tint.opacity(0.4), lineWidth: 1)
                        }
                    }

                    if controller.isBLEPairingActive {
                        Button(role: .destructive) {
                            controller.cancelBLEPairing()
                        } label: {
                            Label("取消配对", systemImage: "xmark.circle")
                                .frame(maxWidth: .infinity)
                        }
                        .buttonStyle(.bordered)
                    }
                }
                .padding(.vertical, 2)
            }

            Button {
                showOneClickPairingScanner = true
            } label: {
                HStack(spacing: 10) {
                    Image(systemName: "bolt.horizontal.circle.fill")
                        .font(.title3)
                        .foregroundStyle(DS.accentText)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("扫描并一键配对九号车辆")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(.primary)
                        Text("车旁按一下 P 键即可自动建立本机安全连接，无需手动提取凭证")
                            .font(.caption2)
                            .foregroundStyle(.secondary)
                    }
                }
            }
            .disabled(controller.isBLEPairingActive)

            if let creds = controller.bleCredentials {
                Button {
                    controller.rePairSavedBLEVehicle()
                } label: {
                    HStack(spacing: 10) {
                        Image(systemName: "arrow.triangle.2.circlepath")
                            .font(.title3)
                            .foregroundStyle(isKeyInvalid ? DS.red : DS.amber)
                        VStack(alignment: .leading, spacing: 2) {
                            Text("一键重新配对当前车辆（按 P 键）")
                                .font(.subheadline.weight(.semibold))
                                .foregroundStyle(isKeyInvalid ? DS.red : .primary)
                            Text("直接重配 \(creds.sn)，无需删除记录或重新扫描")
                                .font(.caption2)
                                .foregroundStyle(.secondary)
                        }
                    }
                }
                .disabled(controller.isBLEPairingActive)
            }
        } header: {
            Text("一键蓝牙配对（推荐 · 按 P 键确认）")
        } footer: {
            Text("配对前请给车辆通电、靠近车头并彻底关闭官方「九号出行」后台。发起配对后请等待提示「车机已就绪」并震动后再短按车上的 P 键。若之后切回「九号出行」连过蓝牙导致本机验证失败，点「一键重新配对」即可恢复。")
        }
    }

    private var tftProjectionSection: some View {
        Section {
            Toggle(isOn: $controller.bleProjectionTriggerEnabled) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("投屏时自动开启仪表画面")
                    Text("免开官方 App：开始投屏时自动唤醒仪表，仪表退出时自动停止投屏")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }

            if controller.bleProjectionTriggerEnabled {
                Picker("开屏模式", selection: $controller.bleProjectionMode) {
                    ForEach(NinebotTFTProjectionMode.allCases) { mode in
                        Text(mode.displayName).tag(mode)
                    }
                }

                HStack(spacing: 8) {
                    Image(systemName: controller.tftProjectionState.isActiveOrStarting ? "display.and.arrow.down" : "display")
                        .foregroundStyle(controller.tftProjectionState.isActiveOrStarting ? DS.accentText : .secondary)
                    Text(controller.tftProjectionState.statusText)
                        .font(.caption)
                        .foregroundStyle(controller.tftProjectionState.isActiveOrStarting ? DS.accentText : .secondary)
                }

                if controller.bleState.isConnected {
                    HStack(spacing: 10) {
                        Button("手动测试开屏") {
                            controller.triggerTFTProjectionStartNow()
                        }
                        .buttonStyle(.borderedProminent)
                        .tint(DS.accent)
                        .foregroundStyle(DS.onAccent)
                        .font(.caption.weight(.bold))

                        Spacer()

                        Button("手动退出投屏") {
                            controller.triggerTFTProjectionStopNow()
                        }
                        .buttonStyle(.bordered)
                        .tint(DS.amber)
                        .font(.caption.weight(.semibold))
                    }
                }
            }
        } header: {
            Text("实验功能：自动唤醒仪表投屏")
        } footer: {
            Text("仅用于自动开启或退出仪表投屏界面，绝不触碰任何车辆控制设置。点击停止投屏后会退出仪表画面并保持蓝牙连接。")
        }
    }

    private var connectionStatusHeaderText: String {
        let proj = controller.hasEverConnectedBLE && controller.bleProjectionTriggerEnabled
        let naviTheme = controller.effectiveTFTNaviThemeAppearance != nil
        switch (proj, naviTheme) {
        case (true, true): return "连接状态（数据读取 + 自动开屏与字体颜色，绝不控车）"
        case (true, false): return "连接状态（数据读取 + 自动开屏，绝不控车）"
        case (false, true): return "连接状态（数据读取 + 仪表字体颜色，绝不控车）"
        case (false, false): return "连接状态（仅读取数据，绝不控车）"
        }
    }

    private var tftNaviThemeSection: some View {
        let isStandardScreenBoard = controller.vehicleProfile.tftBoard == 0x23
        return Section {
            Picker("投屏字体颜色", selection: $controller.bleTFTNaviThemeMode) {
                ForEach(NinebotTFTNaviThemeMode.allCases) { mode in
                    Text(mode.displayName).tag(mode)
                }
            }
            .disabled(!isStandardScreenBoard)

            if !isStandardScreenBoard {
                Label("已自定义屏幕模块地址，为确保安全已自动停用字体颜色同步", systemImage: "exclamationmark.triangle.fill")
                    .font(.caption)
                    .foregroundStyle(DS.amber)
            } else if let appearance = controller.effectiveTFTNaviThemeAppearance {
                HStack(spacing: 8) {
                    Image(systemName: appearance == .nightWhite ? "moon.stars.fill" : "sun.max.fill")
                        .foregroundStyle(appearance == .nightWhite ? DS.accentText : DS.amber)
                    Text(
                        controller.bleTFTNaviThemeMode == .followTheme
                            ? "当前自动匹配：\(appearance.displayName)（跟随「\(controller.selectedTheme.displayName)」）"
                            : "当前设定：\(appearance.displayName)"
                    )
                    .font(.caption)
                    .foregroundStyle(.secondary)
                }

                if controller.bleState.isConnected {
                    Button("立即同步字体颜色") {
                        controller.triggerTFTNaviThemeSyncNow()
                    }
                    .buttonStyle(.bordered)
                    .tint(DS.accent)
                    .font(.caption.weight(.semibold))
                }
            }
        } header: {
            Text("实验功能：5 寸仪表投屏字体颜色")
        } footer: {
            Text("仅调整九号 5 寸仪表投屏时顶部状态栏与悬浮卡片的文字颜色，解决黑底黑字或白底白字看不清的问题；退出投屏后不影响日常仪表显示，也不涉及任何车辆控制。")
        }
    }

    private var credentialsSection: some View {
        Section {
            HStack {
                Text("车辆 SN")
                Spacer()
                TextField("14 位车架号 / 蓝牙名", text: $snInput)
                    .multilineTextAlignment(.trailing)
                    .textInputAutocapitalization(.characters)
                    .autocorrectionDisabled()
                    .font(.body.monospaced())
            }

            Button {
                showScannerSheet = true
            } label: {
                Label("扫描附近九号车辆自动填入 SN", systemImage: "dot.radiowaves.left.and.right")
            }

            Button {
                copiedGuideURL = false
                showCredentialGuideSheet = true
            } label: {
                Label("如何获取蓝牙凭证？（免费开源指路）", systemImage: "questionmark.circle")
                    .foregroundStyle(DS.amber)
            }

            VStack(alignment: .leading, spacing: 6) {
                Text("离线蓝牙凭证（粘贴您自行准备的 32 位或 64 位十六进制离线凭证）")
                    .font(.caption)
                    .foregroundStyle(.secondary)
                TextEditor(text: $credentialInput)
                    .font(.caption.monospaced())
                    .frame(minHeight: 74)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
            }

            if let feedback = parseFeedback {
                Text(feedback)
                    .font(.caption)
                    .foregroundStyle(parseIsError ? DS.red : DS.green)
            }

            HStack {
                Button("保存到本机") {
                    saveCredentialsDraft()
                }
                .buttonStyle(.borderedProminent)
                .tint(DS.accent)
                .foregroundStyle(DS.onAccent)

                Spacer()

                if controller.bleCredentials != nil {
                    Button("清除凭证", role: .destructive) {
                        controller.clearBLECredentials()
                        snInput = ""
                        credentialInput = ""
                        selectedPeripheralID = nil
                        selectedDeviceName = nil
                        parseFeedback = "已清除本机离线蓝牙凭证"
                        parseIsError = false
                    }
                }
            }
        } header: {
            Text("车辆离线凭证（仅加密存于本机）")
        } footer: {
            Text("凭证仅加密保存在本机安全存储中，绝不上传网络，导出诊断日志时也不会输出任何凭证内容。")
        }
    }

    private var vehicleProfileSection: some View {
        Section {
            Picker("车型预设", selection: Binding(
                get: { controller.vehicleProfile.preset },
                set: { applyPreset($0) }
            )) {
                ForEach(NinebotVehicleProfile.Preset.allCases) { preset in
                    Text(preset.displayName).tag(preset)
                }
            }

            Toggle(isOn: Binding(
                get: { controller.vehicleProfile.powerDecodingMode == .unsignedTenthWatt },
                set: { enabled in
                    var profile = controller.vehicleProfile
                    profile.powerDecodingMode = enabled ? .unsignedTenthWatt : .standard
                    controller.updateVehicleProfile(profile)
                }
            )) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("第三方控制器功率兼容（SPD 等）")
                    Text("原厂车辆请保持关闭；改装 SPD 等控制器后若功率偏大或加速显示负数再开启")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
            }

            DisclosureGroup("高级车型参数（特殊车型调试用）", isExpanded: $showAdvancedProfile) {
                hexBoardRow(title: "蓝牙模块参数（默认 04）", text: $bleBoardHex)
                hexBoardRow(title: "仪表模块参数（默认 01）", text: $disBoardHex)
                hexBoardRow(title: "控制器参数（二轮 09 / 滑板车 16）", text: $vcuBoardHex)
                hexBoardRow(title: "屏幕模块参数（默认 23）", text: $tftBoardHex)
                hexBoardRow(title: "电压模块参数（默认 01）", text: $voltBoardHex)
                hexBoardRow(title: "电压读取项（默认 33，铅酸 B1）", text: $voltRegHex)
                hexBoardRow(title: "氮气模块参数（默认 01）", text: $nosBoardHex)
                hexBoardRow(title: "氮气读取项（默认 5E）", text: $nosRegHex)
                Toggle("自动匹配车辆电压读取方式", isOn: $autoProbeVoltage)
                    .font(.caption)
                if controller.bleTelemetry.activeVoltageSourceDesc != nil {
                    Text("已自动匹配车辆实时电压来源")
                        .font(.caption2)
                        .foregroundStyle(DS.accentText)
                }

                HStack {
                    Button("应用参数") {
                        applyCustomBoardHex()
                    }
                    .buttonStyle(.bordered)
                    .tint(DS.accentText)

                    Spacer()

                    Button("恢复二轮默认") {
                        applyPreset(.mainstreamTwoWheeler, resetPowerDecoding: true)
                    }
                    .buttonStyle(.bordered)
                }
            }
        } header: {
            Text("车型配置")
        } footer: {
            Text("若个别车型不支持某项数据，对应位置会自动显示 --，不会影响其他数据读取。")
        }
    }

    private var usageGuideSection: some View {
        Section {
            DisclosureGroup("蓝牙连接使用说明与安全提示", isExpanded: $showUsageGuide) {
                VStack(alignment: .leading, spacing: 10) {
                    Text("不配置蓝牙凭证也可直接使用：App 会自动通过手机定位显示车速；导入您自己的离线蓝牙凭证后可离线直连读取实车车速、电机功率、电量与续航。")
                        .font(.caption)
                        .foregroundStyle(.secondary)

                    Text("1. 一键蓝牙配对（推荐，免提取凭证）")
                        .font(.subheadline.weight(.bold))
                    Text("• 车辆通电并靠近车头，提前彻底关闭后台官方「九号出行」。\n• 点击上方「扫描并一键配对九号车辆」点选本车，等待约 5–8 秒提示「车机已就绪」并震动后，短按车上的 P 键确认即可自动保存并连接。\n• 若后续用「九号出行」连过蓝牙导致本机连接失效，直接点「一键重新配对」即可恢复。")
                        .font(.caption)

                    Text("2. 或手动导入离线凭证（可选）")
                        .font(.subheadline.weight(.bold))
                    Text("若希望与官方 App 共用同一份凭证，也可点下方「如何获取蓝牙凭证？」自行准备离线凭证后粘贴保存。凭证仅加密存于本机，绝不上传网络。")
                        .font(.caption)

                    Text("3. 上车使用提醒")
                        .font(.subheadline.weight(.bold))
                    Text("蓝牙连接仅用于读取骑行数据与可选的仪表画面联动，绝不修改任何车辆控制参数；使用前请关闭官方「九号出行」后台避免双端抢连。")
                        .font(.caption)
                        .foregroundStyle(.secondary)
                }
                .padding(.vertical, 4)
            }
        } header: {
            Text("帮助与安全提示")
        }
    }

    private var credentialGuideSheet: some View {
        NavigationStack {
            List {
                Section("第三方开源项目指路") {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("本应用仅支持离线导入蓝牙凭证，不内置凭证提取功能。如需自行获取本车蓝牙凭证，可参考以下第三方开源项目：")
                            .font(.subheadline)
                        Text(Self.credentialGuideURLString)
                            .font(.caption.monospaced())
                            .foregroundStyle(DS.accentText)
                            .textSelection(.enabled)
                    }
                    .padding(.vertical, 4)

                    Button {
                        if let url = URL(string: Self.credentialGuideURLString) {
                            openURL(url)
                        }
                    } label: {
                        Label("在浏览器中打开 NinebotKey", systemImage: "safari")
                    }

                    Button {
                        UIPasteboard.general.string = Self.credentialGuideURLString
                        copiedGuideURL = true
                    } label: {
                        Label(
                            copiedGuideURL ? "已复制项目链接" : "复制 GitHub 项目链接",
                            systemImage: copiedGuideURL ? "checkmark.circle.fill" : "doc.on.doc"
                        )
                        .foregroundStyle(copiedGuideURL ? DS.green : DS.accentText)
                    }
                }

                Section("免费与风险自负声明") {
                    VStack(alignment: .leading, spacing: 8) {
                        Label("获取方式完全免费", systemImage: "checkmark.seal.fill")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(DS.green)
                        Text("蓝牙凭证的开源获取方式完全免费，请勿向任何个人或机构付费购买，也不要向陌生人提供账号、密码或验证码。")
                            .font(.caption)
                            .foregroundStyle(.secondary)

                        Label("获取与使用风险自负", systemImage: "exclamationmark.triangle.fill")
                            .font(.subheadline.weight(.semibold))
                            .foregroundStyle(DS.amber)
                            .padding(.top, 4)
                        Text("本应用与上述第三方开源项目无任何隶属或合作关系，仅作信息指路。自行获取及使用蓝牙凭证所产生的全部风险（包括但不限于账号安全、协议变动或隐私泄露等）均由您自行承担，请妥善保管凭证切勿外泄。")
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 4)
                }
            }
            .navigationTitle("蓝牙凭证获取提示")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("关闭") { showCredentialGuideSheet = false }
                }
            }
        }
    }

    private func hexBoardRow(title: String, text: Binding<String>) -> some View {
        HStack {
            Text(title)
                .font(.caption)
            Spacer()
            Text("0x")
                .font(.caption.monospaced())
                .foregroundStyle(.secondary)
            TextField("01", text: text)
                .multilineTextAlignment(.trailing)
                .frame(width: 46)
                .font(.caption.monospaced())
                .textInputAutocapitalization(.characters)
                .autocorrectionDisabled()
        }
    }

    private var bleStatusColor: Color {
        switch controller.bleState {
        case .connected: return DS.green
        case .connecting, .authenticating, .reconnecting: return DS.amber
        case .keyInvalid, .error: return DS.red
        case .disconnected: return .gray
        }
    }

    private func loadDraftFromController() {
        if let creds = controller.bleCredentials {
            snInput = creds.sn
            selectedPeripheralID = creds.preferredPeripheralID
            selectedDeviceName = creds.preferredDeviceName
        }
        syncBoardHexFields(from: controller.vehicleProfile)
    }

    private func syncBoardHexFields(from profile: NinebotVehicleProfile) {
        bleBoardHex = String(format: "%02X", profile.bleBoard)
        disBoardHex = String(format: "%02X", profile.disBoard)
        vcuBoardHex = String(format: "%02X", profile.vcuBoard)
        tftBoardHex = String(format: "%02X", profile.tftBoard)
        voltBoardHex = String(format: "%02X", profile.voltageReg.board)
        voltRegHex = String(format: "%02X", profile.voltageReg.register)
        nosBoardHex = String(format: "%02X", profile.nosReg.board)
        nosRegHex = String(format: "%02X", profile.nosReg.register)
        autoProbeVoltage = profile.autoProbeVoltageRegister
    }

    private func applyPreset(_ preset: NinebotVehicleProfile.Preset, resetPowerDecoding: Bool = false) {
        let currentPowerMode = controller.vehicleProfile.powerDecodingMode
        switch preset {
        case .mainstreamTwoWheeler:
            var p = NinebotVehicleProfile.defaultTwoWheeler
            if !resetPowerDecoding { p.powerDecodingMode = currentPowerMode }
            controller.updateVehicleProfile(p)
        case .scooterGT3Series:
            var p = NinebotVehicleProfile.scooterGT3
            if !resetPowerDecoding { p.powerDecodingMode = currentPowerMode }
            controller.updateVehicleProfile(p)
        case .custom:
            var p = controller.vehicleProfile
            p.preset = .custom
            controller.updateVehicleProfile(p)
        }
        syncBoardHexFields(from: controller.vehicleProfile)
    }

    private func applyCustomBoardHex() {
        guard let ble = UInt8(bleBoardHex.trimmingCharacters(in: .whitespaces), radix: 16),
              let dis = UInt8(disBoardHex.trimmingCharacters(in: .whitespaces), radix: 16),
              let vcu = UInt8(vcuBoardHex.trimmingCharacters(in: .whitespaces), radix: 16),
              let tft = UInt8(tftBoardHex.trimmingCharacters(in: .whitespaces), radix: 16),
              let vBoard = UInt8(voltBoardHex.trimmingCharacters(in: .whitespaces), radix: 16),
              let vReg = UInt8(voltRegHex.trimmingCharacters(in: .whitespaces), radix: 16),
              let nBoard = UInt8(nosBoardHex.trimmingCharacters(in: .whitespaces), radix: 16),
              let nReg = UInt8(nosRegHex.trimmingCharacters(in: .whitespaces), radix: 16) else {
            parseFeedback = "请输入 2 位有效参数（如 01、33、5E）"
            parseIsError = true
            return
        }
        var profile = controller.vehicleProfile
        profile.preset = .custom
        profile.applyBoardOverrides(ble: ble, dis: dis, vcu: vcu, tft: tft)
        profile.voltageReg = NinebotRegisterSpec(board: vBoard, register: vReg, length: 2)
        profile.nosReg = NinebotRegisterSpec(board: nBoard, register: nReg, length: 2)
        profile.autoProbeVoltageRegister = autoProbeVoltage
        controller.updateVehicleProfile(profile)
        syncBoardHexFields(from: profile)
        parseFeedback = "自定义车型参数已保存"
        parseIsError = false
    }

    private func saveCredentialsDraft() {
        do {
            let parsed = try NinebotBLECredentialParser.parseKeyInput(credentialInput)
            let validSN = try NinebotBLECredentialParser.validateSN(snInput)
            let inheritedPeripheralID: String? = (controller.bleCredentials?.sn == validSN)
                ? controller.bleCredentials?.preferredPeripheralID
                : nil
            let inheritedDeviceName: String? = (controller.bleCredentials?.sn == validSN)
                ? controller.bleCredentials?.preferredDeviceName
                : nil
            let matchedSelectedName: String? = selectedDeviceName.flatMap { name in
                name.uppercased() == validSN ? name : nil
            }
            let creds = NinebotBLECredentials(
                sn: validSN,
                bleKeyHex: parsed.bleKeyHex,
                protocolKind: .v2Auth,
                preferredPeripheralID: selectedPeripheralID ?? inheritedPeripheralID,
                preferredDeviceName: matchedSelectedName ?? inheritedDeviceName
            )
            controller.saveBLECredentials(creds)
            snInput = creds.sn
            credentialInput = ""
            parseFeedback = "已加密保存离线蓝牙凭证（SN：\(creds.sn)）"
            parseIsError = false
        } catch {
            parseFeedback = error.localizedDescription
            parseIsError = true
        }
    }
}

private struct BLEScannerSheet: View {
    @ObservedObject var controller: DashboardController
    let onSelect: (BLEDiscoveredDevice) -> Void
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        NavigationStack {
            List {
                if controller.discoveredBLEDevices.isEmpty {
                    HStack(spacing: 10) {
                        ProgressView()
                        Text("正在扫描附近九号蓝牙设备…（请确保车辆已通电唤醒）")
                            .font(.subheadline)
                            .foregroundStyle(.secondary)
                    }
                    .padding(.vertical, 12)
                } else {
                    ForEach(controller.discoveredBLEDevices) { device in
                        Button {
                            onSelect(device)
                        } label: {
                            HStack {
                                VStack(alignment: .leading, spacing: 3) {
                                    HStack(spacing: 6) {
                                        Text(device.name)
                                            .font(.subheadline.weight(.bold).monospaced())
                                            .foregroundStyle(.primary)
                                        if device.isNinebotCandidate {
                                            Text("九号")
                                                .font(.caption2.weight(.bold))
                                                .padding(.horizontal, 6)
                                                .padding(.vertical, 2)
                                                .background(DS.accent.opacity(0.12))
                                                .foregroundStyle(DS.accentText)
                                                .clipShape(Capsule())
                                        }
                                    }
                                }
                                Spacer()
                                if device.rssi == 0 {
                                    Text("系统已连")
                                        .font(.caption.weight(.semibold))
                                        .foregroundStyle(DS.accentText)
                                } else {
                                    Text(device.rssi >= -65 ? "信号强" : (device.rssi >= -80 ? "信号中" : "信号弱"))
                                        .font(.caption)
                                        .foregroundStyle(.secondary)
                                }
                            }
                        }
                    }
                }
            }
            .navigationTitle("扫描九号车辆 SN")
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

private struct BLEOneClickPairingScannerSheet: View {
    @ObservedObject var controller: DashboardController
    let onSelect: (BLEDiscoveredDevice) -> Void
    @Environment(\.dismiss) private var dismiss

    private var candidateDevices: [BLEDiscoveredDevice] {
        controller.discoveredBLEDevices.filter { $0.isNinebotCandidate }
    }

    var body: some View {
        NavigationStack {
            List {
                Section {
                    if candidateDevices.isEmpty {
                        HStack(spacing: 10) {
                            ProgressView()
                            Text("正在扫描附近九号车辆…（请确保车辆已通电、靠近车头且已关闭官方「九号出行」）")
                                .font(.subheadline)
                                .foregroundStyle(.secondary)
                        }
                        .padding(.vertical, 12)
                    } else {
                        ForEach(candidateDevices) { device in
                            let eligible = device.supportsOneClickPairing
                            Button {
                                onSelect(device)
                            } label: {
                                HStack {
                                    VStack(alignment: .leading, spacing: 3) {
                                        HStack(spacing: 6) {
                                            Text(device.name)
                                                .font(.subheadline.weight(.bold).monospaced())
                                                .foregroundStyle(eligible ? .primary : .secondary)
                                            Text(eligible ? "可一键配对" : "暂不可配对")
                                                .font(.caption2.weight(.bold))
                                                .padding(.horizontal, 6)
                                                .padding(.vertical, 2)
                                                .background((eligible ? DS.green : DS.amber).opacity(0.14))
                                                .foregroundStyle(eligible ? DS.green : DS.amber)
                                                .clipShape(Capsule())
                                        }
                                        Text(deviceDetailText(for: device))
                                            .font(.caption2)
                                            .foregroundStyle(.secondary)
                                    }
                                    Spacer()
                                    if device.rssi == 0 {
                                        Text("系统已连")
                                            .font(.caption.weight(.semibold))
                                            .foregroundStyle(DS.accentText)
                                    } else {
                                        Text(device.rssi >= -65 ? "信号强" : (device.rssi >= -80 ? "信号中" : "信号弱"))
                                            .font(.caption)
                                            .foregroundStyle(.secondary)
                                    }
                                }
                            }
                            .disabled(!eligible)
                        }
                    }
                } header: {
                    Text("附近的九号车辆")
                } footer: {
                    Text("点选您的车辆后会自动建立蓝牙握手；请等待屏幕提示「车机已就绪」后再短按车上的 P 键确认。")
                }
            }
            .navigationTitle("选择九号车辆配对")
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

    private func deviceDetailText(for device: BLEDiscoveredDevice) -> String {
        if let adv = device.ninebotAdvertisement {
            if !adv.supportsLocalPairing {
                return "当前车辆广播暂不支持本机一键配对"
            }
            if !device.isConnectable {
                return "已识别九号广播，等待车辆进入可连接状态"
            }
            if device.name.hasPrefix("Ninebot BLE") {
                return "已识别九号广播，等待车辆上报蓝牙名称…"
            }
            return "已识别受支持的九号车辆，点击开始按 P 键配对"
        }
        if !device.supportsOneClickPairing {
            return "等待完整车辆蓝牙名称或可连接广播…"
        }
        return "检测到九号车辆蓝牙，点击开始按 P 键配对"
    }
}
#endif
