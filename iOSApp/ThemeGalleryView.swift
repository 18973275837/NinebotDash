// Copyright (c) 2026 Fancy (zyfzsi) <https://github.com/zyfzsi/NinebotDash>
// SPDX-License-Identifier: GPL-3.0-only
// Licensed under the GNU General Public License v3.0 with additional terms under Section 7 (see NOTICE).

#if os(iOS)
import CoreGraphics
import SwiftUI

#if canImport(NinebotDashCore)
import NinebotDashCore
#endif

private enum GalleryCategory: String, CaseIterable, Identifiable {
    case all = "all"
    case favorites = "favorites"
    case official = "official"
    case community = "community"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .all: return "全部"
        case .favorites: return "收藏"
        case .official: return "官方"
        case .community: return "社区"
        }
    }
}

private enum GalleryPreviewScenario: String, CaseIterable, Identifiable {
    case blePower = "ble"
    case gpsOnly = "gps"
    case navigation = "nav"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .blePower: return "实车功率"
        case .gpsOnly: return "手机测速"
        case .navigation: return "高德导航"
        }
    }

    func makeSnapshot() -> TelemetrySnapshot {
        let now = Date()
        switch self {
        case .blePower:
            return TelemetrySnapshot(
                speedKmh: 48.2, maxSpeedKmh: 64.5, avgSpeedKmh: 36.8, tripDistanceKm: 12.64,
                tripDurationSec: 1245, altitudeMeters: 42, headingDegrees: 128, gpsAccuracyMeters: 3.2,
                hasGPSFix: true, longitudinalG: 0.34,
                telemetrySource: .vehicleBLE, vehiclePowerWatts: 1480, peakPowerWatts: 2850,
                peakRegenWatts: -720, vehicleBatteryPercent: 84, vehicleRangeKm: 61.2,
                vehicleMainPowerOn: true, bleConnected: true, batteryLevel: 0.84,
                speedHistory: [12, 22, 31, 38, 44, 48, 52, 49, 46, 48.2],
                timestamp: now, isSimulated: false, dashboardConnected: true, maxScaleKmh: 80,
                tirePressure: .samplePreview
            )
        case .gpsOnly:
            return TelemetrySnapshot(
                speedKmh: 52.4, maxSpeedKmh: 61.8, avgSpeedKmh: 35.4, tripDistanceKm: 8.42,
                tripDurationSec: 856, altitudeMeters: 118, headingDegrees: 215, gpsAccuracyMeters: 4.2,
                hasGPSFix: true, longitudinalG: 0.36,
                telemetrySource: .gpsIMU, vehiclePowerWatts: nil, peakPowerWatts: 0,
                peakRegenWatts: 0, vehicleBatteryPercent: nil, vehicleRangeKm: nil,
                vehicleMainPowerOn: nil, bleConnected: false, batteryLevel: 0.88,
                speedHistory: [18, 26, 35, 42, 49, 55, 51, 52.4],
                timestamp: now, isSimulated: false, dashboardConnected: true, maxScaleKmh: 80
            )
        case .navigation:
            let nav = NavigationHUDState(
                status: .navigating,
                travelMode: .electrobike,
                destinationName: "王府井步行街",
                maneuver: .left,
                nextTurnDistanceMeters: 120.0,
                nextRoadName: "阜荣街辅路",
                remainingDistanceMeters: 6400.0,
                remainingDurationSeconds: 1180.0,
                mapHeadingDeg: 311.0,
                upcomingPoints: [
                    NavigationMapPoint(x: 0.0, y: 0.0),
                    NavigationMapPoint(x: 0.0, y: -56.0),
                    NavigationMapPoint(x: -58.0, y: -56.0)
                ],
                passedPoints: [
                    NavigationMapPoint(x: 0.0, y: 52.0),
                    NavigationMapPoint(x: 0.0, y: 0.0)
                ],
                hasNextTurnPoint: true,
                nextTurnX: 0.0,
                nextTurnY: -56.0,
                simpleMode: false
            )
            return TelemetrySnapshot(
                speedKmh: 43.2, maxSpeedKmh: 62.4, avgSpeedKmh: 34.8, tripDistanceKm: 6.84,
                tripDurationSec: 720, altitudeMeters: 44, headingDegrees: 311, gpsAccuracyMeters: 3.4,
                hasGPSFix: true, longitudinalG: 0.24,
                telemetrySource: .vehicleBLE, vehiclePowerWatts: 1620, peakPowerWatts: 2940,
                peakRegenWatts: -640, vehicleBatteryPercent: 84, vehicleRangeKm: 56.4,
                vehicleMainPowerOn: true, bleConnected: true, batteryLevel: 0.86,
                speedHistory: [18, 24, 30, 34, 39, 44, 41, 43.2],
                timestamp: now, isSimulated: false, dashboardConnected: true, maxScaleKmh: 80,
                navigation: nav, tirePressure: .samplePreview
            )
        }
    }
}

private enum GalleryPreviewScreen: String, CaseIterable, Identifiable {
    case fiveInch = "5inch"
    case fourThreeInch = "4.3inch"
    case sevenInch = "7inch"
    case zeehoSixTwoInch = "zeeho_6.2inch"
    case zeehoClean = "clean_full"

    var id: String { rawValue }

    var title: String {
        switch self {
        case .fiveInch: return "九号 5\""
        case .fourThreeInch: return "九号 4.3\""
        case .sevenInch: return "九号 7\""
        case .zeehoSixTwoInch: return "极核 6.2\""
        case .zeehoClean: return "极核预适配"
        }
    }

    var profile: DashScreenProfile {
        switch self {
        case .fiveInch: return .fiveInch
        case .fourThreeInch: return .fourThreeInch
        case .sevenInch: return .sevenInch
        case .zeehoSixTwoInch: return .zeehoSixTwoInch
        case .zeehoClean: return .cleanFullScreen
        }
    }

    static func from(model: NinebotDashboardModel) -> GalleryPreviewScreen {
        switch model {
        case .fiveInch: return .fiveInch
        case .fourThreeInch: return .fourThreeInch
        case .sevenInch: return .sevenInch
        case .zeehoSixTwoInch: return .zeehoSixTwoInch
        }
    }
}

private final class ThemeGalleryPreviewEngine: ObservableObject {
    @Published var previewImage: CGImage?
    private let queue = DispatchQueue(label: "NinebotDash.themeGalleryPreview", qos: .userInitiated)
    private let renderer = DashboardRenderer()
    private var requestID: UInt64 = 0

    func render(
        theme: DashboardTheme,
        scenario: GalleryPreviewScenario,
        screen: GalleryPreviewScreen,
        keepoutGuides: Bool
    ) {
        requestID &+= 1
        let currentID = requestID
        let snapshot = scenario.makeSnapshot()
        let profile = screen.profile

        queue.async { [weak self] in
            guard let self else { return }
            guard let pb = self.renderer.renderPixelBuffer(
                snapshot: snapshot,
                theme: theme,
                screenProfile: profile,
                drawKeepoutGuides: keepoutGuides
            ),
                  let cg = self.renderer.makeCGImage(from: pb) else {
                return
            }
            DispatchQueue.main.async {
                guard self.requestID == currentID else { return }
                self.previewImage = cg
            }
        }
    }
}

/// Full-screen-style theme gallery (Issue #20).
///
/// - The live preview is pinned and never scrolls away, so the user can browse the list and
///   watch the preview at the same time; only the theme list scrolls.
/// - Interactive swipe-to-dismiss is disabled so a fast fling through the list can't close the page.
/// - Swipe left / right on the preview (or tap the arrows) to step through themes; tap the preview
///   to open it full-size.
/// - Wide windows (iPad, landscape) switch to a side-by-side layout.
struct ThemeGalleryView: View {
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @ObservedObject var controller: DashboardController

    @StateObject private var previewEngine = ThemeGalleryPreviewEngine()
    @State private var inspectedTheme: DashboardTheme
    @State private var selectedCategory: GalleryCategory = .all
    @State private var previewScenario: GalleryPreviewScenario = .blePower
    @State private var previewScreen: GalleryPreviewScreen
    @State private var showKeepoutGuides: Bool = false
    @State private var isZoomed: Bool = false

    init(controller: DashboardController) {
        self.controller = controller
        _inspectedTheme = State(initialValue: controller.selectedTheme)
        _previewScreen = State(initialValue: GalleryPreviewScreen.from(model: controller.dashboardModel))
    }

    private func themes(for category: GalleryCategory) -> [DashboardTheme] {
        switch category {
        case .all: return DashboardTheme.allCases
        case .favorites: return ThemeFavorites.ordered(controller.favoriteThemes)
        case .official: return DashboardTheme.officialThemes
        case .community: return DashboardTheme.communityThemes
        }
    }

    private var filteredThemes: [DashboardTheme] {
        themes(for: selectedCategory)
    }

    private var inspectedIndex: Int? {
        filteredThemes.firstIndex(of: inspectedTheme)
    }

    private var positionLabel: String {
        guard let idx = inspectedIndex else { return "" }
        return "\(idx + 1) / \(filteredThemes.count)"
    }

    private var canStep: Bool { filteredThemes.count > 1 }

    private var previewAspectRatio: CGFloat {
        let p = previewScreen.profile
        return CGFloat(p.width / max(1.0, p.height))
    }

    private var isInspectedCompatibleWithPreviewScreen: Bool {
        previewScreen.profile.isCoveredBy(inspectedTheme.compatibility)
    }

    private func stepTheme(_ delta: Int) {
        let list = filteredThemes
        guard !list.isEmpty else { return }
        let base = inspectedIndex ?? 0
        let count = list.count
        let next = ((base + delta) % count + count) % count
        withAnimation(.easeInOut(duration: 0.16)) {
            inspectedTheme = list[next]
        }
    }

    /// Stars / un-stars a theme. When un-starring the inspected theme inside the「收藏」tab,
    /// move the inspection to its neighbour so the preview never points at a vanished card.
    private func toggleFavorite(_ theme: DashboardTheme) {
        let before = filteredThemes
        withAnimation(.easeInOut(duration: 0.16)) {
            controller.toggleFavorite(theme)
            guard selectedCategory == .favorites,
                  theme == inspectedTheme,
                  !controller.favoriteThemes.contains(theme),
                  let idx = before.firstIndex(of: theme) else { return }
            let after = filteredThemes
            if !after.isEmpty {
                inspectedTheme = after[min(idx, after.count - 1)]
            }
        }
    }

    var body: some View {
        NavigationStack {
            GeometryReader { geo in
                let isWide = geo.size.width >= 600 && geo.size.width > geo.size.height
                Group {
                    if isWide {
                        HStack(alignment: .top, spacing: 16) {
                            ScrollView {
                                previewStage(maxPreviewHeight: geo.size.height * 0.58)
                                    .padding(.bottom, 8)
                            }
                            .scrollIndicators(.hidden)
                            .frame(maxWidth: .infinity)

                            VStack(spacing: 8) {
                                categoryFilterBar
                                themeList(horizontalPadding: 0)
                            }
                            .frame(maxWidth: .infinity)
                        }
                        .padding(.horizontal, 16)
                    } else {
                        VStack(spacing: 10) {
                            // Cap the preview so the list always keeps a usable share of the screen.
                            previewStage(maxPreviewHeight: geo.size.height * 0.30)
                                .padding(.horizontal, 16)
                            categoryFilterBar
                                .padding(.horizontal, 16)
                            themeList(horizontalPadding: 16)
                        }
                    }
                }
                .padding(.top, 8)
            }
            .background(DS.bg.ignoresSafeArea())
            .safeAreaInset(edge: .bottom, spacing: 0) {
                bottomApplyBar
            }
            .navigationTitle("仪表主题画廊")
            .navigationBarTitleDisplayMode(.inline)
            .toolbarBackground(DS.bg, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("关闭") { dismiss() }
                        .fontWeight(.semibold)
                }
            }
            .onAppear {
                triggerPreviewRender()
            }
            .onChange(of: inspectedTheme) { _ in triggerPreviewRender() }
            .onChange(of: previewScenario) { _ in triggerPreviewRender() }
            .onChange(of: previewScreen) { _ in triggerPreviewRender() }
            .onChange(of: showKeepoutGuides) { _ in triggerPreviewRender() }
        }
        .tint(DS.accent)
        .interactiveDismissDisabled()
        .overlay {
            if isZoomed {
                zoomOverlay
                    .transition(.opacity)
            }
        }
        .animation(.easeInOut(duration: 0.18), value: isZoomed)
    }

    private func triggerPreviewRender() {
        previewEngine.render(
            theme: inspectedTheme,
            scenario: previewScenario,
            screen: previewScreen,
            keepoutGuides: showKeepoutGuides
        )
    }

    private var themeSwipeGesture: some Gesture {
        DragGesture(minimumDistance: 20)
            .onEnded { value in
                let dx = value.translation.width
                let dy = value.translation.height
                guard canStep, abs(dx) > abs(dy), abs(dx) > 48 else { return }
                stepTheme(dx < 0 ? 1 : -1)
            }
    }

    // MARK: - Pinned Preview Stage

    private func previewStage(maxPreviewHeight: CGFloat) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            previewCanvas
                // Limit width so height never exceeds the cap, then centre it.
                .frame(maxWidth: max(120, maxPreviewHeight * previewAspectRatio))
                .fixedSize(horizontal: false, vertical: true)
                .frame(maxWidth: .infinity)

            HStack(spacing: 6) {
                Text(inspectedTheme.displayName)
                    .font(.headline.weight(.bold))
                    .foregroundStyle(DS.textPrimary)
                    .lineLimit(1)
                GalleryBadge(
                    text: inspectedTheme.tier.shortBadge,
                    color: inspectedTheme.isCommunity ? DS.purple : DS.accentText
                )
                if inspectedTheme == controller.selectedTheme {
                    GalleryBadge(text: "使用中", color: DS.green)
                }
                Spacer(minLength: 4)
                GalleryFavoriteButton(
                    isFavorite: controller.favoriteThemes.contains(inspectedTheme),
                    themeName: inspectedTheme.displayName
                ) {
                    toggleFavorite(inspectedTheme)
                }
                Text(positionLabel)
                    .font(.caption.monospaced())
                    .foregroundStyle(DS.textTertiary)
            }

            HStack(spacing: 8) {
                GallerySegmentedBar(
                    options: GalleryPreviewScenario.allCases.map { ($0, $0.title) },
                    selected: previewScenario,
                    onSelect: { previewScenario = $0 }
                )
                screenPickerMenu
            }
        }
    }

    private var previewCanvas: some View {
        ZStack {
            RoundedRectangle(cornerRadius: DS.innerRadius, style: .continuous)
                .fill(Color.black)
            if let cg = previewEngine.previewImage {
                Image(decorative: cg, scale: 1.0)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .clipShape(RoundedRectangle(cornerRadius: DS.innerRadius, style: .continuous))
            } else {
                ProgressView().tint(DS.accent)
            }
        }
        .aspectRatio(previewAspectRatio, contentMode: .fit)
        .contentShape(Rectangle())
        .onTapGesture { isZoomed = true }
        .gesture(themeSwipeGesture)
        .overlay(alignment: .topLeading) {
            if !isInspectedCompatibleWithPreviewScreen {
                GalleryOverlayChip(text: "未声明适配此屏", dotColor: DS.amber)
                    .padding(8)
            }
        }
        .overlay(alignment: .topTrailing) {
            Button {
                showKeepoutGuides.toggle()
            } label: {
                GalleryOverlayChip(
                    text: showKeepoutGuides ? "避让框：开" : "避让框",
                    dotColor: showKeepoutGuides ? DS.red : DS.textTertiary
                )
            }
            .buttonStyle(.plain)
            .padding(8)
        }
        .overlay(alignment: .bottomTrailing) {
            Image(systemName: "arrow.up.left.and.arrow.down.right")
                .font(.caption2.weight(.bold))
                .foregroundStyle(Color.white.opacity(0.85))
                .padding(6)
                .background(Color.black.opacity(0.55))
                .clipShape(Circle())
                .padding(8)
                .allowsHitTesting(false)
        }
        .overlay(alignment: .leading) {
            if canStep {
                GalleryStepButton(systemName: "chevron.left", label: "上一个主题") { stepTheme(-1) }
                    .padding(.leading, 6)
            }
        }
        .overlay(alignment: .trailing) {
            if canStep {
                GalleryStepButton(systemName: "chevron.right", label: "下一个主题") { stepTheme(1) }
                    .padding(.trailing, 6)
            }
        }
        .environment(\.colorScheme, .dark)
    }

    private var screenPickerMenu: some View {
        Menu {
            ForEach(GalleryPreviewScreen.allCases) { screen in
                let covered = screen.profile.isCoveredBy(inspectedTheme.compatibility)
                let title = covered ? screen.title : "\(screen.title)（未声明适配）"
                Button {
                    previewScreen = screen
                } label: {
                    if screen == previewScreen {
                        Label(title, systemImage: "checkmark")
                    } else {
                        Text(title)
                    }
                }
            }
        } label: {
            HStack(spacing: 5) {
                Circle()
                    .fill(isInspectedCompatibleWithPreviewScreen ? DS.green : DS.amber)
                    .frame(width: 6, height: 6)
                Text(previewScreen.title)
                    .font(.caption.weight(.semibold))
                    .foregroundStyle(DS.textPrimary)
                    .lineLimit(1)
                Image(systemName: "chevron.up.chevron.down")
                    .font(.caption2.weight(.semibold))
                    .foregroundStyle(DS.textSecondary)
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 9)
            .background(DS.bg)
            .clipShape(RoundedRectangle(cornerRadius: DS.smallRadius, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: DS.smallRadius, style: .continuous)
                    .stroke(DS.border, lineWidth: 1)
            )
        }
        .accessibilityLabel("切换预览屏幕")
    }

    // MARK: - Full-size preview

    private var zoomOverlay: some View {
        ZStack {
            Color.black.opacity(0.95)
                .ignoresSafeArea()
            if let cg = previewEngine.previewImage {
                Image(decorative: cg, scale: 1.0)
                    .resizable()
                    .aspectRatio(contentMode: .fit)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 48)
            }
            VStack {
                HStack(spacing: 8) {
                    Text(inspectedTheme.displayName)
                        .font(.headline.weight(.bold))
                        .foregroundStyle(.white)
                    Text(positionLabel)
                        .font(.caption.monospaced())
                        .foregroundStyle(Color.white.opacity(0.6))
                }
                Spacer()
                Text(canStep ? "左右滑动切换主题，轻点任意处返回" : "轻点任意处返回")
                    .font(.caption)
                    .foregroundStyle(Color.white.opacity(0.55))
            }
            .padding(.vertical, 12)
            .allowsHitTesting(false)
            if canStep {
                HStack {
                    GalleryStepButton(systemName: "chevron.left", label: "上一个主题") { stepTheme(-1) }
                    Spacer()
                    GalleryStepButton(systemName: "chevron.right", label: "下一个主题") { stepTheme(1) }
                }
                .padding(.horizontal, 12)
            }
        }
        .contentShape(Rectangle())
        .onTapGesture { isZoomed = false }
        .gesture(themeSwipeGesture)
    }

    // MARK: - Theme list

    private func themeList(horizontalPadding: CGFloat) -> some View {
        ScrollViewReader { proxy in
            ScrollView {
                LazyVStack(spacing: 8) {
                    if filteredThemes.isEmpty {
                        if selectedCategory == .favorites {
                            favoritesEmptyStateCard
                        } else {
                            communityEmptyStateCard
                        }
                    } else {
                        ForEach(filteredThemes) { theme in
                            GalleryThemeRowCard(
                                theme: theme,
                                isInspected: theme == inspectedTheme,
                                isActive: theme == controller.selectedTheme,
                                isFavorite: controller.favoriteThemes.contains(theme),
                                currentModel: controller.dashboardModel,
                                onTap: {
                                    withAnimation(.easeInOut(duration: 0.16)) {
                                        inspectedTheme = theme
                                    }
                                },
                                onToggleFavorite: { toggleFavorite(theme) }
                            ) {
                                themeDetail(for: theme)
                            }
                            .id(theme)
                        }
                    }
                }
                .padding(.horizontal, horizontalPadding)
                .padding(.bottom, 12)
            }
            .scrollIndicators(.hidden)
            .onAppear {
                proxy.scrollTo(inspectedTheme, anchor: .center)
            }
            .onChange(of: inspectedTheme) { theme in
                // Minimal scroll that brings the inspected card fully on screen.
                DispatchQueue.main.async {
                    withAnimation(.easeInOut(duration: 0.2)) {
                        proxy.scrollTo(theme)
                    }
                }
            }
        }
    }

    @ViewBuilder
    private func themeDetail(for theme: DashboardTheme) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text(theme.themeDescription)
                .font(.footnote)
                .foregroundStyle(DS.textPrimary.opacity(0.9))
                .lineSpacing(3)
                .fixedSize(horizontal: false, vertical: true)

            // Author attribution + GitHub link
            HStack(spacing: 8) {
                Label("作者：\(theme.author)", systemImage: "person.crop.circle")
                    .font(.footnote.weight(.medium))
                    .foregroundStyle(DS.textSecondary)
                if let urlStr = theme.authorURL,
                   urlStr.hasPrefix("https://github.com/"),
                   let url = URL(string: urlStr) {
                    Button {
                        openURL(url)
                    } label: {
                        HStack(spacing: 3) {
                            Text("GitHub")
                            Image(systemName: "arrow.up.right")
                                .font(.caption2.weight(.bold))
                        }
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(DS.accentText)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 3)
                        .background(DS.accent.opacity(0.14))
                        .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
                Spacer()
            }

            // Explicit Brand & Screen Compatibility matrix
            VStack(alignment: .leading, spacing: 6) {
                detailTagRow("适配品牌", tags: brandDetailTags(for: theme))
                detailTagRow("适配尺寸", tags: screenDetailTags(for: theme))
                detailTagRow("特性标签", tags: capabilityDetailTags(for: theme))
            }
            .padding(10)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(DS.bg.opacity(0.7))
            .clipShape(RoundedRectangle(cornerRadius: DS.smallRadius, style: .continuous))

            if !theme.compatibility.supports(model: controller.dashboardModel) {
                HStack(spacing: 6) {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundStyle(DS.amber)
                        .font(.caption)
                    Text("你当前设置为「\(controller.dashboardModel.displayName)」，该主题未声明适配此尺寸，切换后将使用兜底缩放。")
                        .font(.caption)
                        .foregroundStyle(DS.amber)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    private func detailTagRow(_ title: String, tags: [(String, Color)]) -> some View {
        HStack(alignment: .top, spacing: 6) {
            Text(title)
                .font(.caption.weight(.semibold))
                .foregroundStyle(DS.textTertiary)
                .frame(width: 52, alignment: .leading)
                .padding(.top, 2)
            GalleryWrapTags(tags: tags)
        }
    }

    private func brandDetailTags(for theme: DashboardTheme) -> [(String, Color)] {
        var tags: [(String, Color)] = theme.compatibility.brands.map { brand in
            (brand.badgeLabel, brand.isCastingSupported ? DS.green : DS.blue)
        }
        if theme.compatibility.supportsAllBrands {
            tags.append(("全品牌自适应", DS.accentText))
        }
        return tags
    }

    private func screenDetailTags(for theme: DashboardTheme) -> [(String, Color)] {
        var tags: [(String, Color)] = theme.compatibility.screens.map { sz in
            let isCurrent = sz == controller.dashboardModel.screenSize
            return (sz.displayName, isCurrent ? DS.accentText : DS.textSecondary)
        }
        if theme.compatibility.supportsAllScreens {
            tags.append(("全尺寸响应式", DS.green))
        }
        return tags
    }

    private func capabilityDetailTags(for theme: DashboardTheme) -> [(String, Color)] {
        var tags: [(String, Color)] = []
        if theme.capabilities.supportsNavigation {
            tags.append(("高德导航热插拔", DS.accentText))
        }
        if theme.isLightAppearance {
            tags.append(("强光浅色底", DS.amber))
        } else {
            tags.append(("深色座舱", DS.textSecondary))
        }
        if theme.isContinuousDynamic {
            tags.append(("常驻动效", DS.purple))
        }
        return tags
    }

    // MARK: - Category Filter

    private var categoryFilterBar: some View {
        GallerySegmentedBar(
            options: GalleryCategory.allCases.map { ($0, "\($0.title) (\(themes(for: $0).count))") },
            selected: selectedCategory,
            onSelect: { cat in
                withAnimation(.easeInOut(duration: 0.16)) {
                    selectedCategory = cat
                    let list = themes(for: cat)
                    if let first = list.first, !list.contains(inspectedTheme) {
                        inspectedTheme = first
                    }
                }
            }
        )
    }

    private var favoritesEmptyStateCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                Image(systemName: "star.circle")
                    .font(.title2)
                    .foregroundStyle(DS.amber)
                Text("还没有收藏的主题")
                    .font(.headline)
                    .foregroundStyle(DS.textPrimary)
            }
            Text("在「全部」里点主题卡片右侧的 ☆ 即可收藏。收藏的主题会集中显示在这里，并在首页主题栏置顶，方便快速切换。")
                .font(.footnote)
                .foregroundStyle(DS.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(DS.surface)
        .clipShape(RoundedRectangle(cornerRadius: DS.cardRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: DS.cardRadius, style: .continuous)
                .stroke(DS.amber.opacity(0.35), lineWidth: 1)
        )
    }

    private var communityEmptyStateCard: some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(spacing: 10) {
                Image(systemName: "sparkles.rectangle.stack")
                    .font(.title2)
                    .foregroundStyle(DS.purple)
                VStack(alignment: .leading, spacing: 2) {
                    Text("欢迎共创社区主题")
                        .font(.headline)
                        .foregroundStyle(DS.textPrimary)
                    Text("首批社区投稿仪表主题将随后续版本收录于此")
                        .font(.footnote)
                        .foregroundStyle(DS.textSecondary)
                }
            }
            Text("基于 FluxCluster 单文件矢量引擎，只需提交 1 个 Swift 主题文件即可自动同步 iOS / Android 双端并适配多尺寸及跨品牌车型。")
                .font(.footnote)
                .foregroundStyle(DS.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            if let repoURL = URL(string: "https://github.com/zyfzsi/NinebotDash") {
                Button {
                    openURL(repoURL)
                } label: {
                    Label("前往 GitHub 了解投稿规范", systemImage: "arrow.up.right.square")
                        .font(.subheadline.weight(.semibold))
                        .frame(maxWidth: .infinity, minHeight: 40)
                        .background(DS.purple.opacity(0.18))
                        .foregroundStyle(DS.purple)
                        .clipShape(RoundedRectangle(cornerRadius: DS.smallRadius, style: .continuous))
                }
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(DS.surface)
        .clipShape(RoundedRectangle(cornerRadius: DS.cardRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: DS.cardRadius, style: .continuous)
                .stroke(DS.purple.opacity(0.35), lineWidth: 1)
        )
    }

    // MARK: - Bottom CTA

    private var bottomApplyBar: some View {
        let isAlreadyActive = inspectedTheme == controller.selectedTheme
        return Button {
            if !isAlreadyActive {
                controller.selectedTheme = inspectedTheme
            }
            dismiss()
        } label: {
            HStack(spacing: 8) {
                Image(systemName: isAlreadyActive ? "checkmark.circle.fill" : "paintbrush.fill")
                    .font(.body.weight(.bold))
                Text(isAlreadyActive ? "当前已使用「\(inspectedTheme.displayName)」" : "切换为「\(inspectedTheme.displayName)」")
                    .font(.headline)
                    .lineLimit(1)
            }
            .frame(maxWidth: .infinity, minHeight: 52)
            .background(isAlreadyActive ? DS.surfaceHigh : DS.accent)
            .foregroundStyle(isAlreadyActive ? DS.textSecondary : DS.onAccent)
            .clipShape(RoundedRectangle(cornerRadius: 16, style: .continuous))
            .overlay(
                RoundedRectangle(cornerRadius: 16, style: .continuous)
                    .stroke(isAlreadyActive ? DS.border : Color.clear, lineWidth: 1)
            )
        }
        .padding(.horizontal, 16)
        .padding(.top, 10)
        .padding(.bottom, 8)
        .background(DS.bg.ignoresSafeArea(edges: .bottom))
    }
}

// MARK: - Gallery Subviews

private struct GalleryThemeRowCard<Detail: View>: View {
    let theme: DashboardTheme
    let isInspected: Bool
    let isActive: Bool
    let isFavorite: Bool
    let currentModel: NinebotDashboardModel
    let onTap: () -> Void
    let onToggleFavorite: () -> Void
    @ViewBuilder let detail: () -> Detail

    var body: some View {
        let compatible = theme.compatibility.supports(model: currentModel)
        VStack(alignment: .leading, spacing: 0) {
            HStack(alignment: .top, spacing: 0) {
                Button(action: onTap) {
                    VStack(alignment: .leading, spacing: 5) {
                        HStack(spacing: 6) {
                            Text(theme.displayName)
                                .font(.subheadline.weight(.bold))
                                .foregroundStyle(isInspected ? DS.accentText : DS.textPrimary)
                                .lineLimit(1)
                            GalleryBadge(
                                text: theme.tier.shortBadge,
                                color: theme.isCommunity ? DS.purple : DS.accentText
                            )
                            if theme.isLightAppearance {
                                GalleryBadge(text: "浅色", color: DS.amber)
                            }
                            if theme.isContinuousDynamic {
                                GalleryBadge(text: "动态", color: DS.purple)
                            }
                            Spacer(minLength: 4)
                            if isActive {
                                Label("使用中", systemImage: "checkmark.circle.fill")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(DS.green)
                            } else if isInspected {
                                Text("预览中")
                                    .font(.caption.weight(.semibold))
                                    .foregroundStyle(DS.accentText)
                            }
                        }

                        HStack(spacing: 8) {
                            Text(theme.shortTag)
                                .font(.caption)
                                .foregroundStyle(DS.textSecondary)
                                .lineLimit(1)
                            Spacer(minLength: 4)
                            Text(theme.compatibility.compactScreensSummary)
                                .font(.caption2.weight(.medium))
                                .foregroundStyle(compatible ? DS.textTertiary : DS.amber)
                                .lineLimit(1)
                        }
                    }
                    .padding(.leading, 14)
                    .padding(.trailing, 4)
                    .padding(.vertical, 11)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)

                GalleryFavoriteButton(isFavorite: isFavorite, themeName: theme.displayName, action: onToggleFavorite)
                    .padding(.top, 4)
                    .padding(.trailing, 6)
            }

            // Details expand inline under the card being previewed.
            if isInspected {
                detail()
                    .padding(.horizontal, 14)
                    .padding(.bottom, 12)
            }
        }
        .background(isInspected ? DS.accent.opacity(0.09) : DS.surface)
        .clipShape(RoundedRectangle(cornerRadius: DS.innerRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: DS.innerRadius, style: .continuous)
                .stroke(isInspected ? DS.accent : DS.border, lineWidth: isInspected ? 1.5 : 1)
        )
    }
}

private struct GalleryFavoriteButton: View {
    let isFavorite: Bool
    let themeName: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: isFavorite ? "star.fill" : "star")
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(isFavorite ? DS.amber : DS.textTertiary)
                .frame(width: 34, height: 34)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(isFavorite ? "取消收藏「\(themeName)」" : "收藏「\(themeName)」")
    }
}

private struct GalleryStepButton: View {
    let systemName: String
    let label: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: systemName)
                .font(.subheadline.weight(.bold))
                .foregroundStyle(Color.white.opacity(0.92))
                .frame(width: 34, height: 34)
                .background(Color.black.opacity(0.5))
                .clipShape(Circle())
        }
        .buttonStyle(.plain)
        .accessibilityLabel(label)
    }
}

private struct GalleryBadge: View {
    @Environment(\.colorScheme) private var scheme
    let text: String
    let color: Color

    var body: some View {
        Text(text)
            .font(.caption2.weight(.semibold))
            .foregroundStyle(color)
            .padding(.horizontal, 7)
            .padding(.vertical, 2.5)
            .background(color.opacity(scheme == .light ? 0.05 : 0.15))
            .clipShape(Capsule())
    }
}

private struct GalleryOverlayChip: View {
    let text: String
    let dotColor: Color

    var body: some View {
        HStack(spacing: 5) {
            Circle()
                .fill(dotColor)
                .frame(width: 6, height: 6)
            Text(text)
                .font(.caption2.weight(.semibold))
                .foregroundStyle(Color.white.opacity(0.92))
        }
        .padding(.horizontal, 8)
        .padding(.vertical, 4)
        .background(Color.black.opacity(0.62))
        .clipShape(Capsule())
    }
}

private struct GallerySegmentedBar<Value: Hashable>: View {
    let options: [(Value, String)]
    let selected: Value
    let onSelect: (Value) -> Void

    var body: some View {
        HStack(spacing: 4) {
            ForEach(Array(options.enumerated()), id: \.offset) { _, pair in
                let isSel = pair.0 == selected
                Button {
                    onSelect(pair.0)
                } label: {
                    Text(pair.1)
                        .font(.caption.weight(isSel ? .semibold : .medium))
                        .foregroundStyle(isSel ? DS.accentText : DS.textSecondary)
                        .lineLimit(1)
                        .minimumScaleFactor(0.85)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 7)
                        .padding(.horizontal, 4)
                        .background(isSel ? DS.surfaceHigh : Color.clear)
                        .clipShape(RoundedRectangle(cornerRadius: 8, style: .continuous))
                        .overlay(
                            RoundedRectangle(cornerRadius: 8, style: .continuous)
                                .stroke(isSel ? DS.accent.opacity(0.45) : Color.clear, lineWidth: 1)
                        )
                }
                .buttonStyle(.plain)
            }
        }
        .padding(3)
        .background(DS.bg)
        .clipShape(RoundedRectangle(cornerRadius: DS.smallRadius, style: .continuous))
        .overlay(
            RoundedRectangle(cornerRadius: DS.smallRadius, style: .continuous)
                .stroke(DS.border, lineWidth: 1)
        )
    }
}

private struct GalleryWrapTags: View {
    let tags: [(String, Color)]

    var body: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 6) {
                ForEach(Array(tags.enumerated()), id: \.offset) { _, item in
                    GalleryBadge(text: item.0, color: item.1)
                }
            }
        }
    }
}
#endif
