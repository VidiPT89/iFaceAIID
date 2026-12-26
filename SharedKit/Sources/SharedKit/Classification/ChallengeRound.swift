import Foundation

/// Sixty seconds to make as many of the asked gestures as possible. They come
/// in random order, all of them before any comes back.
public struct ChallengeRound: Sendable {
    /// In the order they're listed on screen: everyday gestures, then signs.
    static let everydayGestures: [DetectedGesture] = [
        .thumbsUp, .thumbsDown, .openPalm, .closedFist, .peaceSign, .pointing, .threeFingers, .letterF, .shaka,
        .rockOn, .fingersCrossed,
    ]
    static let aslGestures: [DetectedGesture] = [.iLoveYou, .letterB, .letterD, .letterI, .letterL, .letterO, .letterU]
    static let targets = everydayGestures + aslGestures

    static let duration: TimeInterval = 60
    /// How long a shape has to be held, so passing through it on the way to
    /// another one doesn't count.
    private static let hold: TimeInterval = 0.6

    public private(set) var score = 0
    public private(set) var target: DetectedGesture
    /// How much of the hold is done, from 0 to 1.
    public private(set) var held = 0.0
    public private(set) var secondsLeft = Int(Self.duration)
    private var deck: [DetectedGesture]
    private var heldSince: TimeInterval?
    /// Set by the first frame: the time is the camera's, not the button's.
    private var endsAt: TimeInterval?

    var isOver: Bool { secondsLeft == 0 }

    init() {
        deck = Self.targets.shuffled()
        target = deck.removeLast()
    }

    /// Takes the gestures shown in one frame.
    mutating func push(_ shown: [ShownGesture], at now: TimeInterval) {
        let end = endsAt ?? now + Self.duration
        endsAt = end
        secondsLeft = max(0, Int((end - now).rounded(.up)))
        guard !isOver else { return }
        guard shown.contains(.builtIn(target)) else {
            heldSince = nil
            held = 0
            return
        }
        let start = heldSince ?? now
        heldSince = start
        held = min(1, (now - start) / Self.hold)
        guard held >= 1 else { return }
        score += 1
        skip()
    }

    mutating func skip() {
        heldSince = nil
        held = 0
        // A new deck leaves out the current target: it can't come twice in a row.
        if deck.isEmpty { deck = Self.targets.filter { $0 != target }.shuffled() }
        target = deck.removeLast()
    }
}

public struct ChallengeResult: Equatable, Sendable {
    public let score: Int
    public let isRecord: Bool
}
