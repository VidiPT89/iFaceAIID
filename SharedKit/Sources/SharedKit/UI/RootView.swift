import Combine
import SwiftUI

/// The whole app screen, shared by iOS and macOS.
public struct RootView: View {
    /// Keeps the capture service alive without observing it: it changes with
    /// every camera frame, and only the stage needs to follow that.
    private final class Owner: ObservableObject {
        let capture: CaptureService
        init(_ capture: CaptureService) { self.capture = capture }
    }

    @StateObject private var owner: Owner
    @ObservedObject private var localization = LocalizationManager.shared
    @ObservedObject private var themeManager = ThemeManager.shared
    @Environment(\.scenePhase) private var scenePhase
    @State private var mode: Mode
    @State private var selectedGesture: DetectedGesture?
    @State private var selectedFinding: FaceFinding?
    @State private var isRunning = false
    @State private var isInChallenge = false
    @State private var isExpanded = false
    @State private var showsSettings = false

    public init() {
        self.init(capture: CaptureService())
    }

    init(capture: @autoclosure @escaping () -> CaptureService, mode: Mode = .hands) {
        _owner = StateObject(wrappedValue: Owner(capture()))
        _mode = State(initialValue: mode)
    }

    private var capture: CaptureService { owner.capture }
    private var showsPanel: Bool { !isInChallenge && !(isExpanded && isRunning) }

    public var body: some View {
        layout
            .foregroundStyle(Palette.foreground)
            .background(Palette.background.ignoresSafeArea())
            .onReceive(capture.$status) { isRunning = $0 == .running }
            .onReceive(
                capture.$challenge.combineLatest(capture.$challengeResult) { $0 != nil || $1 != nil }.removeDuplicates()
            ) { active in
                withAnimation(.spring(response: 0.4, dampingFraction: 0.9)) { isInChallenge = active }
                if active { selectedGesture = nil }
            }
            .onChange(of: mode) { _ in
                capture.clearFeedback()
                if isInChallenge { capture.endChallenge() }
            }
            .onChange(of: scenePhase) { phase in
                guard phase == .active else { return }
                FaceIdentityStore.shared.loadIfNeeded()
                CustomGestureStore.shared.loadIfNeeded()
            }
            .onDisappear {
                // Defer observable changes until SwiftUI has finished removing the view.
                Task { @MainActor in capture.stop() }
            }
            .sheet(isPresented: $showsSettings) {
                SettingsView { showsSettings = false }
                    .preferredColorScheme(themeManager.theme.colorScheme)
            }
    }

    private var stage: some View {
        StageView(
            capture: capture,
            mode: mode,
            selectedGesture: $selectedGesture,
            selectedFinding: $selectedFinding,
            isExpanded: $isExpanded
        )
    }

    private var panel: some View {
        PanelView(
            capture: capture,
            mode: mode,
            isRunning: isRunning,
            selectedGesture: $selectedGesture,
            selectedFinding: $selectedFinding
        )
    }

    private var brand: some View {
        HStack(spacing: 8) {
            FigureView(figure: .gesture(.openPalm)).frame(width: 36)
            Text(localization.string(.appTitle)).font(.headline).lineLimit(1)
        }
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
    }

    private var settingsButton: some View {
        IconButton(icon: "slider.horizontal.3", label: localization.string(.settingsTitle)) { showsSettings = true }
    }

    #if os(iOS)
    private var layout: some View {
        GeometryReader { geometry in
            VStack(spacing: 10) {
                HStack {
                    brand
                    Spacer()
                    settingsButton
                }
                .padding(.leading, 4)
                stage
                if showsPanel {
                    panel
                        .frame(height: geometry.size.height * 0.38)
                        .transition(.move(edge: .bottom).combined(with: .opacity))
                }
                ModeSwitcher(mode: $mode)
            }
            .padding(.horizontal, 12)
            .padding(.bottom, 4)
        }
    }
    #else
    private var layout: some View {
        VStack(spacing: 12) {
            ZStack {
                HStack {
                    // Clear of the window's own buttons.
                    brand.padding(.leading, 74)
                    Spacer()
                    settingsButton
                }
                ModeSwitcher(mode: $mode).fixedSize()
            }
            HStack(spacing: 14) {
                stage
                if showsPanel {
                    panel
                        .frame(width: 370)
                        .transition(.move(edge: .trailing).combined(with: .opacity))
                }
            }
        }
        .padding(.horizontal, 16)
        .padding(.bottom, 16)
        .padding(.top, 10)
        .ignoresSafeArea(edges: .top)
        .frame(minWidth: 860, minHeight: 600)
    }
    #endif
}
