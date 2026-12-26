import CoreGraphics

/// Classifies facial expression by how far the current frame's geometric
/// scores deviate from a slow-moving "neutral face" baseline, instead of
/// comparing to fixed absolute thresholds.
///
/// Fixed thresholds don't work well here: two different people's resting,
/// neutral face already sits at very different absolute values for these
/// ratios (natural mouth-corner height, glasses shifting the brow-eye gap,
/// camera angle) — a threshold loose enough to catch one face's smile is
/// often already past where another face's *neutral* expression sits. This
/// tracker sidesteps the problem by learning each session's own neutral
/// baseline live and classifying relative to it.
public final class ExpressionBaselineTracker {
    private var baseline: ExpressionScores?
    /// A fast-moving average of the raw scores, recomputed every frame.
    /// Vision's landmark positions jitter noticeably frame-to-frame even on
    /// a perfectly still, neutral face — classifying straight off the raw
    /// per-frame values let that jitter alone cross the (very small) delta
    /// thresholds and flip the badge between expressions with no real
    /// change in the face. Smoothing first removes that noise; the slower
    /// baseline below tracks genuine drift (lighting, pose, a different
    /// person) on top of the smoothed signal.
    private var smoothed: ExpressionScores?
    /// Frames spent learning a new face (half a second) before judging it:
    /// the very first one can catch it mid-movement or half in view, and as
    /// the neutral face it made the next seconds read wrong.
    private let learningFrames = 15
    private var framesSeen = 0
    private let smoothRate: CGFloat = 0.35
    /// How fast the baseline drifts toward frames classified as neutral.
    /// Slow enough that a brief expression doesn't get "absorbed" into the
    /// baseline mid-hold, fast enough to track real drift (lighting,
    /// camera angle, person swap) within a couple of seconds at ~30fps.
    private let adaptRate: CGFloat = 0.02
    /// A much slower adaptation rate applied even while an expression is
    /// currently displayed. Without this, a face whose natural resting
    /// asymmetry sits just past one of the thresholds below (many real
    /// faces aren't perfectly symmetric) could get permanently stuck
    /// showing that expression: once displayed is non-none the baseline
    /// stopped updating entirely, so it never had a chance to learn that
    /// this *was* the neutral face all along. Adapting 20x slower here
    /// still lets a held expression register normally for as long as
    /// someone actually holds it, but a trait that never goes away
    /// eventually gets absorbed into the baseline instead of reporting a
    /// permanent false expression (about 200-250 frames, ~7-8 seconds at
    /// 30fps, to fully absorb a typical threshold-sized deviation — fast
    /// enough to not leave someone mislabeled for long, slow enough that a
    /// genuinely held few-second expression doesn't get erased mid-hold).
    private let slowAdaptRate: CGFloat = 0.004

    /// Hysteresis on top of the per-frame classification: the displayed
    /// expression is the most common result over the last few frames
    /// instead of the raw per-frame value.
    ///
    /// An earlier version required a classification to repeat for 3
    /// *consecutive* frames before it could be displayed — that turned out
    /// to be a real bug, not just an over-cautious setting: a real held
    /// expression is never perfectly stable frame-to-frame even after
    /// smoothing (an occasional frame reads as "none" as the mouth/eyes
    /// move slightly), and any single outlier frame reset the whole streak
    /// back to zero. In practice this meant a genuinely held expression
    /// could stay stuck showing "none" indefinitely. A small majority vote
    /// tolerates that kind of one-off noise instead of being wiped out by it.
    private var recentWindow: [FacialExpression] = []
    private let windowSize = 5
    private let requiredVotes = 3

    public init() {}

    public func reset() {
        baseline = nil
        smoothed = nil
        framesSeen = 0
        recentWindow = []
    }

    public func classify(_ scores: ExpressionScores) -> FacialExpression {
        guard let previousSmoothed = smoothed, let base = baseline else {
            // First frame after (re)starting: nothing to compare against
            // yet, so seed both trackers directly rather than guessing.
            smoothed = scores
            baseline = scores
            framesSeen = 1
            return .none
        }

        func smooth(_ key: KeyPath<ExpressionScores, CGFloat>) -> CGFloat {
            previousSmoothed[keyPath: key] + (scores[keyPath: key] - previousSmoothed[keyPath: key]) * smoothRate
        }
        let s = ExpressionScores(
            mouthCornerLift: smooth(\.mouthCornerLift),
            mouthOpenAmount: smooth(\.mouthOpenAmount),
            eyeOpenRatio: smooth(\.eyeOpenRatio),
            browRaise: smooth(\.browRaise),
            leftEyeOpenRatio: smooth(\.leftEyeOpenRatio),
            rightEyeOpenRatio: smooth(\.rightEyeOpenRatio),
            mouthWidth: smooth(\.mouthWidth)
        )
        smoothed = s
        if framesSeen < learningFrames {
            framesSeen += 1
            baseline = s
            return .none
        }

        let liftDelta = s.mouthCornerLift - base.mouthCornerLift
        let openDelta = s.mouthOpenAmount - base.mouthOpenAmount
        let eyeDelta = s.eyeOpenRatio - base.eyeOpenRatio
        let leftEyeDelta = s.leftEyeOpenRatio - base.leftEyeOpenRatio
        let rightEyeDelta = s.rightEyeOpenRatio - base.rightEyeOpenRatio
        let browDelta = s.browRaise - base.browRaise
        let widthChange = base.mouthWidth > 0 ? (s.mouthWidth - base.mouthWidth) / base.mouthWidth : 0

        let mouthOpen = openDelta > 0.045
        let mouthWideOpen = openDelta > 0.09
        let eyesClosed = eyeDelta < -0.12
        // One eye clearly closed while the other stays open.
        let leftClosed = leftEyeDelta < -0.12, rightClosed = rightEyeDelta < -0.12
        let wink = leftClosed != rightClosed && (leftClosed ? rightEyeDelta : leftEyeDelta) > -0.04
        let browRaised = browDelta > 0.035
        let browLowered = browDelta < -0.03

        let smiling = liftDelta > 0.006
        let surprised = browRaised && mouthOpen
        // A real smile squints the eyes and pulls the brows down; without
        // excluding it, a big smile read as angry.
        let angry = browLowered && !mouthOpen && !browRaised && !smiling
        let sad = liftDelta < -0.006 && !browRaised
        // Puckered lips narrow the mouth noticeably without opening it.
        let kiss = widthChange < -0.12 && !mouthOpen && !smiling

        let expression: FacialExpression
        if surprised {
            expression = .surprised
        } else if smiling {
            expression = mouthOpen ? .laugh : .smile
        } else if kiss {
            expression = .kiss
        } else if angry {
            expression = .angry
        } else if sad {
            expression = .sad
        } else if mouthWideOpen {
            expression = .mouthOpen
        } else if browRaised {
            expression = .browsRaised
        } else if wink {
            expression = .wink
        } else if eyesClosed {
            expression = .blink
        } else {
            expression = .none
        }

        recentWindow.append(expression)
        if recentWindow.count > windowSize {
            recentWindow.removeFirst(recentWindow.count - windowSize)
        }

        var voteCounts: [FacialExpression: Int] = [:]
        for vote in recentWindow { voteCounts[vote, default: 0] += 1 }
        // Among non-"none" expressions that reach the required vote count,
        // pick the most frequent one — a real expression should dominate
        // its own window even with a little frame-to-frame noise; "none"
        // only wins when nothing else clears the bar.
        let winner = voteCounts
            .filter { $0.key != .none && $0.value >= requiredVotes }
            .max { $0.value < $1.value }?.key

        // A real blink only lasts 1-2 frames at typical camera framerates —
        // far too brief to ever win a 3-of-5 majority vote. Waiting for the
        // vote window meant blink essentially never displayed at all, no
        // matter how deliberately/slowly someone blinked. It bypasses the
        // vote and displays immediately off the smoothed per-frame signal
        // instead, same as any other instantaneous (rather than held) cue.
        let displayed = expression == .blink || expression == .wink ? expression : (winner ?? .none)

        // Freeze the baseline on the *displayed* (post-vote) result, not the
        // raw instant one: an earlier version froze on the raw per-frame
        // value, so an occasional weak/neutral-reading frame in the middle
        // of a genuinely held expression let the baseline creep toward it
        // and, over several such dips, gradually cancel out the real
        // signal — the expression would eventually stop registering even
        // though the face never actually changed. Still adapts (just much
        // slower) even while non-none, so a permanent trait doesn't get
        // stuck reporting a false expression forever — see slowAdaptRate.
        let rate = displayed == .none ? adaptRate : slowAdaptRate
        func adapt(_ key: KeyPath<ExpressionScores, CGFloat>) -> CGFloat {
            base[keyPath: key] + (s[keyPath: key] - base[keyPath: key]) * rate
        }
        baseline = ExpressionScores(
            mouthCornerLift: adapt(\.mouthCornerLift),
            mouthOpenAmount: adapt(\.mouthOpenAmount),
            eyeOpenRatio: adapt(\.eyeOpenRatio),
            browRaise: adapt(\.browRaise),
            leftEyeOpenRatio: adapt(\.leftEyeOpenRatio),
            rightEyeOpenRatio: adapt(\.rightEyeOpenRatio),
            mouthWidth: adapt(\.mouthWidth)
        )

        return displayed
    }
}
