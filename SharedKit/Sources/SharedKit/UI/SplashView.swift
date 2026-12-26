import SwiftUI

public struct SplashView: View {
    @ObservedObject private var localization = LocalizationManager.shared
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var isVisible = false
    @State private var isFinishing = false
    private let onFinish: () -> Void

    public init(onFinish: @escaping () -> Void) {
        self.onFinish = onFinish
    }

    public var body: some View {
        ZStack {
            Palette.stage.ignoresSafeArea()

            VStack(spacing: 28) {
                VStack(spacing: 14) {
                    FigureView(figure: .gesture(isVisible ? .openPalm : .closedFist))
                        .frame(width: 180)
                        .foregroundStyle(.white)

                    Text(localization.string(.appTitle))
                        .font(.system(size: 40, weight: .semibold))
                        .foregroundStyle(.white)

                    Text(localization.string(.appTagline))
                        .font(.subheadline)
                        .multilineTextAlignment(.center)
                        .foregroundStyle(.white.opacity(0.75))
                }

                VStack(spacing: 6) {
                    Text(localization.string(.splashDevelopedBy))
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(.white.opacity(0.85))

                    HStack(spacing: 10) {
                        Link("ividi.dev", destination: URL(string: "https://ividi.dev/")!)
                        Text("·").foregroundStyle(.white.opacity(0.4))
                        Link("github.com/VidiPT89", destination: URL(string: "https://github.com/VidiPT89/")!)
                    }
                    .font(.caption)
                    .tint(.white.opacity(0.75))
                }
                .opacity(isVisible ? 1 : 0)
                .offset(y: isVisible ? 0 : 12)
            }
        }
        .onAppear {
            withAnimation(reduceMotion ? nil : .spring(response: 0.7, dampingFraction: 0.75).delay(0.2)) { isVisible = true }
            DispatchQueue.main.asyncAfter(deadline: .now() + 1.8) { finish() }
        }
        // A tap skips the intro.
        .contentShape(Rectangle())
        .onTapGesture { finish() }
    }

    private func finish() {
        guard !isFinishing else { return }
        isFinishing = true
        withAnimation(.easeInOut(duration: 0.4)) { onFinish() }
    }
}
