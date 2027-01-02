import SwiftUI

/// An expression or a head movement: what the Face mode collects.
enum FaceFinding: Hashable {
    case expression(FacialExpression)
    case movement(HeadMovement)

    static let expressions = FacialExpression.allCases.filter { $0 != .none }.map(FaceFinding.expression)
    static let movements = HeadMovement.allCases.filter { $0 != .none }.map(FaceFinding.movement)

    var id: String {
        switch self {
        case .expression(let expression): return expression.rawValue
        case .movement(let movement): return movement.rawValue
        }
    }

    var localizedKey: LocalizedKey {
        switch self {
        case .expression(let expression): return expression.localizedKey
        case .movement(let movement): return movement.localizedKey
        }
    }

    var figure: Figure {
        switch self {
        case .expression(let expression): return .expression(expression)
        case .movement(let movement): return .movement(movement)
        }
    }
}

/// What goes with each mode: beside the camera on a Mac and on an iPad on
/// its side, below it otherwise. Takes no part in the camera's frame-by-frame updates.
struct PanelView: View {
    let capture: CaptureService
    let mode: Mode
    let isRunning: Bool
    @Binding var selectedGesture: DetectedGesture?
    @Binding var selectedFinding: FaceFinding?
    @ObservedObject private var localization = LocalizationManager.shared
    @ObservedObject private var collection = CollectionStore.shared
    @ObservedObject private var identityStore = FaceIdentityStore.shared
    @ObservedObject private var gestureStore = CustomGestureStore.shared
    @State private var feedback: String?
    @State private var isRecording = false
    @Environment(\.dynamicTypeSize) private var textSize

    var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 28) {
                switch mode {
                case .hands: hands
                case .face: face
                case .people: people
                }
            }
            .padding(18)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        #if os(iOS)
        .scrollDismissesKeyboard(.interactively)
        #endif
        .background(Palette.surface)
        .clipShape(RoundedRectangle(cornerRadius: 28, style: .continuous))
        .onReceive(capture.$registrationFeedback) { feedback = $0 }
        .onReceive(capture.$recordingStep.map { $0 != nil }.removeDuplicates()) { isRecording = $0 }
    }

    // MARK: - Modes

    @ViewBuilder
    private var hands: some View {
        ChallengeCard(capture: capture)

        section(.collectionGestures, aside: count(ChallengeRound.targets.map(\.rawValue))) {
            grid(ChallengeRound.everydayGestures)
            Text(localization.string(.collectionASL))
                .font(.subheadline.weight(.semibold))
                .foregroundStyle(Palette.foregroundMuted)
                .padding(.top, 6)
            grid(ChallengeRound.aslGestures)
        }

        section(.customTitle) {
            ForEach(gestureStore.gestures, id: \.name) { gesture in
                row(gesture.name, figure: gesture.samples.last.map(Figure.recorded) ?? .gesture(.closedFist)) {
                    gestureStore.remove(name: gesture.name)
                }
            }
            NameForm(
                placeholder: localization.string(.customNamePlaceholder),
                action: localization.string(.customRecord),
                isEnabled: isRunning && !isRecording,
                feedback: feedback ?? localization.string(isRunning ? .customHint : .customNeedsCamera),
                onSubmit: capture.recordGesture
            )
        }
    }

    @ViewBuilder
    private var face: some View {
        section(.collectionExpressions, aside: count(FaceFinding.expressions.map(\.id))) { grid(FaceFinding.expressions) }
        section(.collectionMovements, aside: count(FaceFinding.movements.map(\.id))) { grid(FaceFinding.movements) }
    }

    @ViewBuilder
    private var people: some View {
        section(.peopleAdd) {
            NameForm(
                placeholder: localization.string(.faceIdNamePlaceholder),
                action: localization.string(.faceIdRegister),
                isEnabled: isRunning,
                feedback: feedback ?? localization.string(isRunning ? .peopleAddHint : .peopleNeedsCamera),
                onSubmit: capture.registerCurrentFace
            )
        }
        section(.peopleKnown) {
            if identityStore.knownFaces.isEmpty {
                note(localization.string(.peopleNone))
            }
            ForEach(identityStore.knownFaces, id: \.self) { name in
                row(name, figure: .expression(.smile), samples: identityStore.sampleCount(for: name)) {
                    identityStore.remove(name: name)
                }
            }
            note(localization.string(.faceIdPrivacyNote))
        }
    }

    // MARK: - Pieces

    private func section(_ title: LocalizedKey, aside: String? = nil, @ViewBuilder content: () -> some View) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            HStack(alignment: .firstTextBaseline) {
                Text(localization.string(title)).font(.headline).accessibilityAddTraits(.isHeader)
                Spacer()
                if let aside {
                    Text(aside).font(.subheadline).monospacedDigit().foregroundStyle(Palette.foregroundMuted)
                }
            }
            content()
        }
    }

    private func note(_ text: String) -> some View {
        Text(text).font(.footnote).foregroundStyle(Palette.foregroundMuted).fixedSize(horizontal: false, vertical: true)
    }

    private func count(_ ids: [String]) -> String {
        "\(ids.filter(collection.found.contains).count) / \(ids.count)"
    }

    private func grid(_ gestures: [DetectedGesture]) -> some View {
        grid(gestures) { gesture in
            card(gesture.localizedKey, id: gesture.rawValue, figure: .gesture(gesture), isSelected: selectedGesture == gesture) {
                selectedGesture = selectedGesture == gesture ? nil : gesture
            }
        }
    }

    private func grid(_ findings: [FaceFinding]) -> some View {
        grid(findings) { finding in
            card(finding.localizedKey, id: finding.id, figure: finding.figure, isSelected: selectedFinding == finding) {
                selectedFinding = selectedFinding == finding ? nil : finding
            }
        }
    }

    private func grid<Item: Hashable>(_ items: [Item], @ViewBuilder card: @escaping (Item) -> some View) -> some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: 8, alignment: .top), count: textSize.isAccessibilitySize ? 2 : 3), spacing: 8) {
            ForEach(items, id: \.self, content: card)
        }
    }

    /// One thing there is to find; the found ones light up.
    private func card(
        _ name: LocalizedKey, id: String, figure: Figure, isSelected: Bool, action: @escaping () -> Void
    ) -> some View {
        let isFound = collection.found.contains(id)
        let shape = RoundedRectangle(cornerRadius: 16, style: .continuous)
        return Button(action: action) {
            VStack(spacing: 4) {
                FigureView(figure: figure, accent: isFound ? Palette.accent : Palette.foregroundMuted)
                    .frame(width: 64)
                    .opacity(isFound ? 1 : 0.75)
                Text(localization.string(name))
                    .font(.caption.weight(.medium))
                    .multilineTextAlignment(.center)
                    .lineLimit(2, reservesSpace: true)
                    .minimumScaleFactor(0.75)
            }
            .foregroundStyle(isFound ? Palette.foreground : Palette.foregroundMuted)
            .padding(.top, 8)
            .padding(.bottom, 6)
            .padding(.horizontal, 4)
            .frame(maxWidth: .infinity)
            .background(isFound ? Palette.surfaceMuted : .clear, in: shape)
            .overlay(shape.strokeBorder(isSelected ? Palette.accent : isFound ? .clear : Palette.border, lineWidth: 2))
            .overlay(alignment: .topTrailing) {
                if isFound {
                    Image(systemName: "checkmark.circle.fill")
                        .symbolRenderingMode(.palette)
                        .foregroundStyle(Palette.ink, Palette.accent)
                        .font(.footnote)
                        .padding(6)
                }
            }
            .contentShape(shape)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(localization.string(name))
        .accessibilityValue(isFound ? localization.string(.collectionFound) : "")
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func row(_ name: String, figure: Figure, samples: Int? = nil, onRemove: @escaping () -> Void) -> some View {
        HStack(spacing: 10) {
            FigureView(figure: figure).frame(width: 46)
            VStack(alignment: .leading, spacing: 6) {
                Text(name).font(.body.weight(.medium)).lineLimit(1)
                if let samples {
                    HStack(spacing: 4) {
                        ForEach(0..<FaceIdentityStore.maxSamples, id: \.self) { index in
                            Capsule().fill(index < samples ? Palette.accent : Palette.border).frame(width: 16, height: 6)
                        }
                    }
                    .accessibilityElement()
                    .accessibilityLabel("\(localization.string(.peopleSamples)): \(samples) / \(FaceIdentityStore.maxSamples)")
                }
            }
            Spacer(minLength: 0)
            Button(action: onRemove) {
                Image(systemName: "xmark")
                    .foregroundStyle(Palette.foregroundMuted)
                    .frame(width: 44, height: 44)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityLabel("\(localization.string(.faceIdRemove)) \(name)")
        }
        .padding(.vertical, 6)
        .padding(.leading, 8)
        .background(Palette.surfaceMuted, in: RoundedRectangle(cornerRadius: 16, style: .continuous))
    }
}

/// Name field plus a save button; the name stays filled so more samples can
/// be added in a row.
private struct NameForm: View {
    let placeholder: String
    let action: String
    let isEnabled: Bool
    let feedback: String
    let onSubmit: (String) -> Void
    @State private var name = ""
    @FocusState private var isFocused: Bool
    @Environment(\.dynamicTypeSize) private var textSize

    private var canSubmit: Bool { isEnabled && !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

    var body: some View {
        VStack(alignment: .leading, spacing: 8) {
            let row = textSize.isAccessibilitySize
                ? AnyLayout(VStackLayout(alignment: .leading, spacing: 8))
                : AnyLayout(HStackLayout(spacing: 8))
            row {
                TextField(placeholder, text: $name)
                    .textFieldStyle(.plain)
                    .focused($isFocused)
                    .submitLabel(.done)
                    .onSubmit(submit)
                    .padding(.horizontal, 16)
                    .frame(minHeight: 44)
                    .background(Palette.background, in: Capsule())
                    .overlay(Capsule().strokeBorder(Palette.border))
                Button(action, action: submit)
                    .buttonStyle(PrimaryButtonStyle(compact: true))
                    .disabled(!canSubmit)
                    .fixedSize()
            }
            Text(feedback)
                .font(.footnote)
                .foregroundStyle(Palette.foregroundMuted)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    private func submit() {
        // Out of the way, so the camera can be seen.
        isFocused = false
        if canSubmit { onSubmit(name) }
    }
}
