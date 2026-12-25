import Foundation

/// Asks for one gesture after another, in random order, going through all of
/// them before any comes back.
public struct PracticeRound: Sendable {
    /// How long a shape has to be held, so passing through it on the way to
    /// another one doesn't count.
    private static let hold: TimeInterval = 0.6
    static let targets = DetectedGesture.allCases.filter { $0 != .none }

    public private(set) var score = 0
    public private(set) var target: DetectedGesture
    private var deck: [DetectedGesture]
    private var heldSince: TimeInterval?

    init() {
        deck = Self.targets.shuffled()
        target = deck.removeLast()
    }

    /// Takes the gestures shown in one frame.
    mutating func push(_ shown: [ShownGesture], at now: TimeInterval) {
        guard shown.contains(.builtIn(target)) else {
            heldSince = nil
            return
        }
        let start = heldSince ?? now
        heldSince = start
        guard now - start >= Self.hold else { return }
        score += 1
        skip()
    }

    mutating func skip() {
        heldSince = nil
        // A new deck leaves out the current target: it can't come twice in a row.
        if deck.isEmpty { deck = Self.targets.filter { $0 != target }.shuffled() }
        target = deck.removeLast()
    }
}
