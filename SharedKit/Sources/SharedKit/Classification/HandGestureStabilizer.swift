/// A built-in shape, or one the user recorded under a name of their own.
public enum ShownGesture: Hashable, Sendable {
    case builtIn(DetectedGesture)
    case custom(String)

    public static let none = ShownGesture.builtIn(.none)
}

/// Smooths the classified gesture over the last few frames via a majority
/// vote: showing the raw per-frame classification meant a single frame where
/// the hand's angle briefly pushed one finger across a threshold flashed the
/// wrong gesture, or "none", before correcting itself a frame later. One
/// instance per hand; see `HandStabilizers`.
public final class HandGestureStabilizer {
    private var recentWindow: [ShownGesture] = []
    private let windowSize = 5
    private let requiredVotes = 3

    public init() {}

    public func push(_ gesture: ShownGesture) -> ShownGesture {
        recentWindow.append(gesture)
        if recentWindow.count > windowSize {
            recentWindow.removeFirst(recentWindow.count - windowSize)
        }

        var voteCounts: [ShownGesture: Int] = [:]
        for vote in recentWindow { voteCounts[vote, default: 0] += 1 }
        let winner = voteCounts
            .filter { $0.key != .none && $0.value >= requiredVotes }
            .max { $0.value < $1.value }?.key

        return winner ?? .none
    }
}

/// Keeps one stabilizer per hand, found by which hand it is (left/right)
/// rather than its position in the results: Vision may list two hands in a
/// different order from one frame to the next, which mixed their votes.
struct HandStabilizers {
    private var byHand: [String: HandGestureStabilizer] = [:]

    /// Takes every hand of one frame; hands no longer seen are forgotten.
    mutating func push(_ hands: [(handedness: Handedness, gesture: ShownGesture)]) -> [ShownGesture] {
        var previous = byHand
        byHand = [:]
        // Both hands can briefly get the same label; they still need a slot each.
        let keys = hands.enumerated().map { index, hand -> String in
            let repeated = hands[..<index].contains { $0.handedness == hand.handedness }
            return hand.handedness.rawValue + (repeated ? "-second" : "")
        }
        var slots = keys.map { previous.removeValue(forKey: $0) }
        // A hand whose label changed for a frame takes over the slot left
        // without an owner, instead of losing its votes.
        for index in slots.indices where slots[index] == nil {
            slots[index] = previous.popFirst()?.value ?? HandGestureStabilizer()
        }
        return zip(zip(keys, slots), hands).map { slot, hand in
            byHand[slot.0] = slot.1
            return slot.1?.push(hand.gesture) ?? .none
        }
    }

    mutating func reset() { byHand = [:] }
}
