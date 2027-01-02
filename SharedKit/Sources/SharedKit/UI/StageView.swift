import Combine
import SwiftUI

/// The camera: the picture with what's recognized drawn and written over it,
/// or the invitation to turn it on.
struct StageView: View {
    @ObservedObject var capture: CaptureService
    let mode: Mode
    @Binding var selectedGesture: DetectedGesture?
    @Binding var selectedFinding: FaceFinding?
    @Binding var isExpanded: Bool
    @ObservedObject private var localization = LocalizationManager.shared
    @ObservedObject private var debugMode = DebugModeStore.shared
    @ObservedObject private var collection = CollectionStore.shared
    @Environment(\.openURL) private var openURL

    private var isRunning: Bool { capture.status == .running }
    private var hasFailed: Bool { capture.status == .denied || capture.status == .failed }
    private var isInChallenge: Bool { capture.challenge != nil || capture.challengeResult != nil }

    var body: some View {
        ZStack {
            Palette.stage
            if isRunning {
                picture
                LinearGradient(colors: [.clear, .black.opacity(0.8)], startPoint: .center, endPoint: .bottom)
                    .allowsHitTesting(false)
                running
            } else {
                invitation
            }
        }
        .foregroundStyle(.white)
        // The picture needs its share of the screen.
        .dynamicTypeSize(...DynamicTypeSize.accessibility1)
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        #if os(iOS)
        .onChange(of: capture.challenge?.score ?? 0) { if $0 > 0 { celebrate() } }
        .onChange(of: capture.firsts) { if !$0.isEmpty { celebrate() } }
        #endif
    }

    #if os(iOS)
    private func celebrate() { UINotificationFeedbackGenerator().notificationOccurred(.success) }
    #endif

    // MARK: - Before the camera

    private var invitation: some View {
        VStack(spacing: 16) {
            Showcase(figures: figures)
            VStack(spacing: 8) {
                Text(localization.string(hasFailed ? .cameraProblem : titleKey))
                    .font(.largeTitle.weight(.semibold))
                    .accessibilityAddTraits(.isHeader)
                Text(introduction)
                    .font(.subheadline)
                    .foregroundStyle(.white.opacity(0.75))
            }
            .multilineTextAlignment(.center)
            .fixedSize(horizontal: false, vertical: true)
            .frame(maxWidth: 420)

            if capture.status == .denied, let url = Self.cameraSettingsURL {
                Button(localization.string(.cameraOpenSettings)) { openURL(url) }
                    .buttonStyle(PrimaryButtonStyle())
            } else {
                Button {
                    if capture.isStarting { capture.stop() } else { capture.start() }
                } label: {
                    HStack(spacing: 10) {
                        if capture.isStarting { ProgressView().controlSize(.small).tint(Palette.ink) }
                        Text(localization.string(capture.isStarting ? .cameraCancel : hasFailed ? .cameraRetry : .cameraStart))
                    }
                }
                .buttonStyle(PrimaryButtonStyle())
            }
        }
        .padding(20)
    }

    private var titleKey: LocalizedKey {
        switch mode {
        case .hands: return .handsTitle
        case .face: return .faceTitle
        case .people: return .peopleTitle
        }
    }

    private var introduction: String {
        if capture.isStarting { return localization.string(.cameraStarting) }
        switch capture.status {
        case .denied: return localization.string(.cameraDenied)
        case .failed: return localization.string(capture.failureMessage)
        case .idle, .running: break
        }
        switch mode {
        case .hands: return localization.string(selectedGesture?.howToKey ?? .handsIntro)
        case .face: return localization.string(.faceIntro)
        case .people: return localization.string(.peopleIntro)
        }
    }

    private var figures: [NamedFigure] {
        switch mode {
        case .hands:
            return (selectedGesture.map { [$0] } ?? ChallengeRound.targets).map {
                NamedFigure(name: localization.string($0.localizedKey), figure: .gesture($0))
            }
        case .face:
            return (selectedFinding.map { [$0] } ?? FaceFinding.expressions).map {
                NamedFigure(name: localization.string($0.localizedKey), figure: $0.figure)
            }
        case .people:
            return [.movement(.turnLeft), .expression(.smile), .movement(.turnRight), .expression(.wink)].map {
                NamedFigure(name: "", figure: $0)
            }
        }
    }

    // MARK: - The picture

    /// Preview and every overlay are flipped as one unit on macOS so they
    /// stay pixel-aligned: Mac cameras don't auto-mirror like the iPhone's
    /// front camera preview does.
    private var picture: some View {
        ZStack {
            #if os(iOS)
            CameraPreviewView(session: capture.session) { [capture] in capture.turnFrames(to: $0) }
            #else
            CameraPreviewView(session: capture.session)
            #endif

            if let faceLandmarks = capture.currentFaceLandmarks {
                // Vision's landmark regions never reach the forehead or
                // hairline, so the head box shows the whole detected area.
                HeadBoundingBoxShape(boundingBox: capture.currentFaceBoundingBox, videoSize: capture.videoSize)
                    .stroke(.white.opacity(0.35), lineWidth: 1.5)
                let mesh = FaceMeshOverlayShape(
                    landmarks: faceLandmarks,
                    boundingBox: capture.currentFaceBoundingBox,
                    videoSize: capture.videoSize
                )
                mesh.stroke(.white.opacity(0.85), lineWidth: 1.5)
                LandmarkPointsShape(points: mesh.allPoints, videoSize: capture.videoSize, radius: 1.8)
                    .fill(Palette.accent)
            }

            ForEach(capture.hands) { hand in
                HandOverlayShape(hand: hand.landmarks, videoSize: capture.videoSize)
                    .stroke(.white.opacity(0.85), style: StrokeStyle(lineWidth: 3.5, lineCap: .round))
                LandmarkPointsShape(points: hand.landmarks.allLocations, videoSize: capture.videoSize, radius: 5)
                    .fill(Palette.accent)
            }
        }
        #if os(macOS)
        .scaleEffect(x: -1, y: 1)
        #endif
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    // MARK: - Over the picture

    private var running: some View {
        ZStack {
            VStack(alignment: .leading, spacing: 10) {
                top
                if debugMode.isEnabled { debugPanel }
                Spacer(minLength: 0)
                HStack(alignment: .bottom, spacing: 12) {
                    if capture.challengeResult == nil, capture.recordingStep == nil { results }
                    Spacer(minLength: 0)
                    if capture.challengeResult == nil {
                        Button { capture.stop() } label: {
                            HStack(spacing: 8) {
                                RoundedRectangle(cornerRadius: 3).fill(Palette.accent).frame(width: 12, height: 12)
                                // On an iPhone the width goes to the results.
                                #if os(macOS)
                                Text(localization.string(.cameraStop)).lineLimit(1)
                                #endif
                            }
                        }
                        .buttonStyle(QuietButtonStyle())
                        .accessibilityLabel(localization.string(.cameraStop))
                        .fixedSize()
                    }
                }
            }
            .padding(16)

            if let step = capture.recordingStep { recording(step) }
            if let result = capture.challengeResult {
                ChallengeResultView(result: result, best: collection.bestScore, capture: capture)
            }
        }
    }

    @ViewBuilder
    private var top: some View {
        if let challenge = capture.challenge {
            ChallengePrompt(challenge: challenge, capture: capture)
        } else if !isInChallenge {
            HStack(alignment: .top) {
                if mode == .hands, let gesture = selectedGesture, capture.recordingStep == nil { guide(gesture) }
                Spacer(minLength: 0)
                let label = localization.string(isExpanded ? .stageShrink : .stageExpand)
                Button {
                    withAnimation(.spring(response: 0.4, dampingFraction: 0.9)) { isExpanded.toggle() }
                } label: {
                    Image(systemName: isExpanded ? "arrow.down.right.and.arrow.up.left" : "arrow.up.left.and.arrow.down.right")
                }
                .buttonStyle(QuietButtonStyle())
                .accessibilityLabel(label)
                .help(label)
            }
        }
    }

    /// How to make the gesture picked from the collection.
    private func guide(_ gesture: DetectedGesture) -> some View {
        HStack(spacing: 10) {
            FigureView(figure: .gesture(gesture)).frame(width: 60)
            VStack(alignment: .leading, spacing: 2) {
                Text(localization.string(gesture.localizedKey)).font(.headline)
                if let howTo = gesture.howToKey {
                    Text(localization.string(howTo)).font(.footnote).foregroundStyle(.white.opacity(0.85))
                }
            }
            Button { selectedGesture = nil } label: {
                Image(systemName: "xmark").frame(width: 44, height: 44).contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel(localization.string(.commonClose))
        }
        .padding(.leading, 8)
        .padding(.vertical, 6)
        .background(.black.opacity(0.65), in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }

    // MARK: - Results

    private struct Recognized: Identifiable {
        let id: String
        var label: String?
        let text: String
        var isNew = false
        var isMuted = false
    }

    private var recognizedHands: [Recognized] {
        capture.hands.filter { $0.gesture != ShownGesture.none }.map { hand in
            var isNew = false
            if case .builtIn(let shape) = hand.gesture { isNew = capture.firsts.contains(shape.rawValue) }
            let name = hand.gesture.name(using: localization)
            return Recognized(
                id: "\(hand.id)-\(name)", label: hand.handedness.localizedKey.map(localization.string), text: name, isNew: isNew
            )
        }
    }

    private var recognizedFace: [Recognized] {
        var found: [Recognized] = []
        if capture.expression != .none {
            let id = capture.expression.rawValue
            found.append(Recognized(id: id, text: localization.string(capture.expression.localizedKey), isNew: capture.firsts.contains(id)))
        }
        if capture.headMovement != .none {
            let id = capture.headMovement.rawValue
            found.append(Recognized(id: id, text: localization.string(capture.headMovement.localizedKey), isNew: capture.firsts.contains(id)))
        }
        return found
    }

    private var recognizedPerson: [Recognized] {
        guard capture.faceDetected else { return [] }
        switch capture.identity {
        case .known(let name): return [Recognized(id: name, label: localization.string(.peopleHello), text: name)]
        case .unknown: return [Recognized(id: "unknown", text: localization.string(.faceIdUnknown), isMuted: true)]
        case .checking: return [Recognized(id: "checking", text: localization.string(.faceIdChecking), isMuted: true)]
        }
    }

    /// Everything is recognized at once: what the chosen mode is about is
    /// written large, the rest small above it.
    private var results: some View {
        let known = recognizedPerson.filter { !$0.isMuted }
        let main: [Recognized], others: [Recognized], hint: LocalizedKey
        switch mode {
        case .hands: (main, others, hint) = (recognizedHands, recognizedFace + known, .handsHint)
        case .face: (main, others, hint) = (recognizedFace, recognizedHands + known, capture.faceDetected ? .faceHint : .faceMissing)
        case .people: (main, others, hint) = (recognizedPerson, recognizedHands + recognizedFace, .faceMissing)
        }
        let handInView = mode == .hands && !capture.hands.isEmpty
        return VStack(alignment: .leading, spacing: 8) {
            if !others.isEmpty, capture.challenge == nil {
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: 6) { ForEach(others) { small($0) } }
                    VStack(alignment: .leading, spacing: 6) { ForEach(others) { small($0) } }
                }
            }
            if main.isEmpty {
                if capture.challenge == nil, !handInView {
                    Text(localization.string(hint)).font(.title3).foregroundStyle(.white.opacity(0.8))
                }
            } else {
                ViewThatFits(in: .horizontal) {
                    HStack(alignment: .bottom, spacing: 32) { ForEach(main) { large($0) } }
                    VStack(alignment: .leading, spacing: 8) { ForEach(main) { large($0) } }
                }
            }
        }
        .accessibilityElement(children: .combine)
        .accessibilityAddTraits(.updatesFrequently)
    }

    private func small(_ item: Recognized) -> some View {
        Text(item.text)
            .font(.footnote.weight(.semibold))
            .lineLimit(1)
            .padding(.horizontal, 12)
            .padding(.vertical, 6)
            .background(.white.opacity(0.2), in: Capsule())
    }

    private func large(_ item: Recognized) -> some View {
        VStack(alignment: .leading, spacing: 2) {
            HStack(spacing: 6) {
                if let label = item.label { Text(label).font(.subheadline).foregroundStyle(.white.opacity(0.8)) }
                if item.isNew {
                    Text(localization.string(.collectionNew))
                        .font(.caption.weight(.semibold))
                        .foregroundStyle(Palette.ink)
                        .padding(.horizontal, 8)
                        .padding(.vertical, 2)
                        .fixedSize()
                        .background(Palette.accent, in: Capsule())
                }
            }
            Text(item.text)
                .font(item.isMuted ? .title3.weight(.medium) : Self.resultFont)
                .foregroundStyle(.white.opacity(item.isMuted ? 0.8 : 1))
                .lineLimit(1)
                .minimumScaleFactor(0.6)
        }
        .transition(.opacity)
    }

    private func recording(_ step: CaptureService.RecordingStep) -> some View {
        VStack(spacing: 4) {
            if case .countdown(let seconds) = step {
                Text("\(seconds)").font(.system(size: 110, weight: .semibold)).monospacedDigit()
                Text(localization.string(.customGetReady)).font(.title3.weight(.medium))
            } else {
                Text(localization.string(.customRecording)).font(.title2.weight(.semibold))
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.black.opacity(0.35))
        .allowsHitTesting(false)
    }

    private var debugPanel: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("hands: \(capture.hands.count) · face: \(capture.faceDetected ? "yes" : "no")")
            if let debug = capture.hands.first.flatMap({ HandGestureClassifier.debugInfo($0.landmarks) }) {
                Text("thumb \(Int(debug.thumbAngle))° (\(debug.thumbExtended ? "out" : "in")) · pinch \(String(format: "%.2f", debug.pinch))")
            }
            if let s = capture.expressionScores {
                Text(String(format: "lift %.3f · open %.3f · eye %.2f · brow %.3f", s.mouthCornerLift, s.mouthOpenAmount, s.eyeOpenRatio, s.browRaise))
            }
        }
        .font(.system(.caption2, design: .monospaced))
        .padding(8)
        .background(.black.opacity(0.7), in: RoundedRectangle(cornerRadius: 12))
    }

    // MARK: - Platform differences

    #if os(iOS)
    private static let resultFont = Font.largeTitle.weight(.semibold)
    private static let cameraSettingsURL = URL(string: UIApplication.openSettingsURLString)
    #else
    private static let resultFont = Font.system(size: 46, weight: .semibold)
    private static let cameraSettingsURL = URL(string: "x-apple.systempreferences:com.apple.preference.security?Privacy_Camera")
    #endif
}

struct NamedFigure: Equatable {
    let name: String
    let figure: Figure
}

/// Goes through the figures one by one, each turning into the next.
private struct Showcase: View {
    let figures: [NamedFigure]
    @State private var index = 0
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private let timer = Timer.publish(every: 1.8, on: .main, in: .common).autoconnect()

    var body: some View {
        let shown = figures[index % figures.count]
        VStack(spacing: 6) {
            FigureView(figure: shown.figure)
                .frame(maxWidth: 400, maxHeight: 400)
                .animation(reduceMotion ? nil : .spring(response: 0.6, dampingFraction: 0.85), value: shown.figure)
            if !shown.name.isEmpty {
                Text(shown.name).font(.footnote).foregroundStyle(.white.opacity(0.65))
            }
        }
        .frame(maxHeight: .infinity)
        .accessibilityHidden(true)
        .onReceive(timer) { _ in if figures.count > 1 { index += 1 } }
    }
}
