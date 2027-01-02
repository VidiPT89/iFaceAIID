import SwiftUI

/// The one action that matters most on a screen.
struct PrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled
    var compact = false

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(compact ? .subheadline.weight(.semibold) : .headline)
            .padding(.horizontal, compact ? 18 : 30)
            .frame(minHeight: compact ? 44 : 52)
            .foregroundStyle(isEnabled ? Palette.ink : Palette.foregroundMuted)
            .background(isEnabled ? Palette.accent : Palette.surfaceMuted, in: Capsule())
            .contentShape(Capsule())
            .scaleEffect(configuration.isPressed ? 0.97 : 1)
            .animation(.easeOut(duration: 0.15), value: configuration.isPressed)
    }
}

/// On top of the camera picture.
struct QuietButtonStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.subheadline.weight(.semibold))
            .padding(.horizontal, 16)
            .frame(minWidth: 44, minHeight: 44)
            .foregroundStyle(.white)
            .background(.black.opacity(configuration.isPressed ? 0.75 : 0.55), in: Capsule())
            .overlay(Capsule().strokeBorder(.white.opacity(0.22)))
            .contentShape(Capsule())
    }
}

struct IconButton: View {
    let icon: String
    let label: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: icon)
                .font(.body.weight(.semibold))
                .frame(width: 44, height: 44)
                .background(Palette.surfaceMuted, in: Circle())
                .contentShape(Circle())
        }
        .buttonStyle(.plain)
        .dynamicTypeSize(...DynamicTypeSize.xxLarge)
        .accessibilityLabel(label)
        .help(label)
    }
}

enum Mode: CaseIterable {
    case hands, face, people

    var labelKey: LocalizedKey {
        switch self {
        case .hands: return .modeHands
        case .face: return .modeFace
        case .people: return .modePeople
        }
    }

    var figure: Figure {
        switch self {
        case .hands: return .gesture(.openPalm)
        case .face: return .expression(.smile)
        case .people: return .movement(.turnRight)
        }
    }
}

/// At the bottom on an iPhone and an iPad, at the top on a Mac.
struct ModeSwitcher: View {
    @Binding var mode: Mode
    @ObservedObject private var localization = LocalizationManager.shared
    @Namespace private var selection

    var body: some View {
        HStack(spacing: 4) {
            ForEach(Mode.allCases, id: \.self) { item in
                Button {
                    withAnimation(.spring(response: 0.35, dampingFraction: 0.85)) { mode = item }
                } label: {
                    HStack(spacing: 6) {
                        FigureView(figure: item.figure).frame(width: 28)
                        Text(localization.string(item.labelKey))
                            .font(.subheadline.weight(.semibold))
                            .lineLimit(1)
                            .minimumScaleFactor(0.7)
                    }
                    .foregroundStyle(mode == item ? Palette.foreground : Palette.foregroundMuted)
                    .padding(.horizontal, 12)
                    .frame(maxWidth: .infinity, minHeight: 44)
                    .background {
                        if mode == item {
                            Capsule().fill(Palette.surface).matchedGeometryEffect(id: "selection", in: selection)
                        }
                    }
                    .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(mode == item ? .isSelected : [])
                .accessibilityShowsLargeContentViewer { Text(localization.string(item.labelKey)) }
            }
        }
        .padding(4)
        .background(Palette.surfaceMuted, in: Capsule())
        // Three fit side by side only up to here; a long press shows them large.
        .dynamicTypeSize(...DynamicTypeSize.xLarge)
        .accessibilityElement(children: .contain)
        .accessibilityLabel(localization.string(.modeLabel))
    }
}
