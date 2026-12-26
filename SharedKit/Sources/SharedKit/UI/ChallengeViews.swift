import SwiftUI

/// The way into the challenge, at the top of the panel.
struct ChallengeCard: View {
    let capture: CaptureService
    @ObservedObject private var localization = LocalizationManager.shared
    @ObservedObject private var collection = CollectionStore.shared

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Text(localization.string(.challengeTitle)).font(.title3.weight(.semibold))
            Text(localization.string(.challengeIntro)).font(.subheadline).fixedSize(horizontal: false, vertical: true)
            HStack {
                Button { capture.startChallenge() } label: {
                    Text(localization.string(.challengeStart))
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.white)
                        .padding(.horizontal, 24)
                        .frame(minHeight: 44)
                        .background(Palette.ink, in: Capsule())
                        .contentShape(Capsule())
                }
                .buttonStyle(.plain)
                Spacer()
                if collection.bestScore > 0 {
                    Text("\(localization.string(.challengeBest)): \(collection.bestScore)")
                        .font(.subheadline.weight(.semibold))
                        .monospacedDigit()
                }
            }
            .padding(.top, 10)
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .foregroundStyle(Palette.ink)
        .background(Palette.accent, in: RoundedRectangle(cornerRadius: 22, style: .continuous))
    }
}

/// Over the picture during a challenge: what to do, the time and the score.
struct ChallengePrompt: View {
    let challenge: ChallengeRound
    let capture: CaptureService
    @ObservedObject private var localization = LocalizationManager.shared
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dynamicTypeSize) private var textSize

    private var howTo: some View {
        Text(challenge.target.howToKey.map(localization.string) ?? "")
            .font(.subheadline)
            .foregroundStyle(.white.opacity(0.85))
            .fixedSize(horizontal: false, vertical: true)
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 12) {
                    FigureView(figure: .gesture(challenge.target))
                        .frame(width: textSize.isAccessibilitySize ? 60 : 84)
                        .animation(reduceMotion ? nil : .spring(response: 0.45, dampingFraction: 0.85), value: challenge.target)
                    VStack(alignment: .leading, spacing: 2) {
                        Text(localization.string(challenge.target.localizedKey)).font(.title2.weight(.semibold)).minimumScaleFactor(0.6)
                        if !textSize.isAccessibilitySize { howTo }
                    }
                    Spacer(minLength: 0)
                    VStack(alignment: .trailing, spacing: 8) {
                        counter(.challengeScore, challenge.score)
                        counter(.challengeTime, challenge.secondsLeft, urgent: challenge.secondsLeft <= 10)
                    }
                }
                if textSize.isAccessibilitySize { howTo }
            }
            .padding(12)
            .background(alignment: .bottomLeading) {
                GeometryReader { geometry in
                    Palette.accent
                        .frame(width: geometry.size.width * challenge.held, height: 5)
                        .frame(maxHeight: .infinity, alignment: .bottom)
                }
            }
            .background(.black.opacity(0.65))
            .clipShape(RoundedRectangle(cornerRadius: 24, style: .continuous))

            HStack {
                Button(localization.string(.challengeSkip)) { capture.skipChallengeTarget() }
                Button(localization.string(.challengeEnd)) { capture.endChallenge() }
            }
            .buttonStyle(QuietButtonStyle())
        }
    }

    private func counter(_ label: LocalizedKey, _ value: Int, urgent: Bool = false) -> some View {
        VStack(alignment: .trailing, spacing: 0) {
            Text("\(value)")
                .font(.title.weight(.semibold))
                .monospacedDigit()
                .foregroundStyle(urgent ? Palette.accent : .white)
            Text(localization.string(label)).font(.caption2).foregroundStyle(.white.opacity(0.8)).lineLimit(1)
        }
        .fixedSize()
        .accessibilityElement(children: .combine)
    }
}

struct ChallengeResultView: View {
    let result: ChallengeResult
    let best: Int
    let capture: CaptureService
    @ObservedObject private var localization = LocalizationManager.shared

    var body: some View {
        VStack(spacing: 24) {
            VStack(spacing: 4) {
                Text(localization.string(result.isRecord ? .challengeRecord : .challengeOver)).font(.title3.weight(.medium))
                Text("\(result.score)")
                    .font(.system(size: 130, weight: .semibold))
                    .monospacedDigit()
                    .foregroundStyle(result.isRecord ? Palette.accent : .white)
                Text(localization.string(.challengeScore))
                if !result.isRecord, best > 0 {
                    Text("\(localization.string(.challengeBest)): \(best)").monospacedDigit()
                }
            }
            .foregroundStyle(.white.opacity(0.85))
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 10) { buttons }
                VStack(spacing: 10) { buttons }
            }
        }
        .padding(20)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(.black.opacity(0.8))
    }

    @ViewBuilder
    private var buttons: some View {
        Button(localization.string(.challengeAgain)) { capture.startChallenge() }.buttonStyle(PrimaryButtonStyle())
        Button(localization.string(.commonClose)) { capture.endChallenge() }.buttonStyle(QuietButtonStyle())
    }
}
