import Foundation

/// The gestures and expressions this person has made at least once, by raw
/// value, and their best challenge score.
@MainActor
public final class CollectionStore: ObservableObject {
    public static let shared = CollectionStore(defaults: .standard)

    private static let foundKey = "faceaiid.collection"
    private static let bestKey = "faceaiid.challengeBest"

    @Published public private(set) var found: Set<String>
    @Published public private(set) var bestScore: Int
    private let defaults: UserDefaults

    init(defaults: UserDefaults) {
        self.defaults = defaults
        found = Set(defaults.stringArray(forKey: Self.foundKey) ?? [])
        bestScore = defaults.integer(forKey: Self.bestKey)
    }

    func add(_ ids: [String]) {
        found.formUnion(ids)
        defaults.set(found.sorted(), forKey: Self.foundKey)
    }

    func reset() {
        found = []
        defaults.removeObject(forKey: Self.foundKey)
    }

    /// Closes a challenge, keeping its score when it's the best so far.
    func finish(score: Int) -> ChallengeResult {
        let isRecord = score > bestScore
        if isRecord {
            bestScore = score
            defaults.set(score, forKey: Self.bestKey)
        }
        return ChallengeResult(score: score, isRecord: isRecord)
    }
}

/// Follows what's on screen and adds to the collection what stays there.
@MainActor
struct Collector {
    /// Something has to stay on screen this long to count as made: passing
    /// through a shape, or a flash of the wrong one, doesn't.
    private static let hold: TimeInterval = 0.5

    /// What's on screen now that was made for the first time ever.
    private(set) var firsts: [String] = []
    private var since: [String: TimeInterval] = [:]

    mutating func push(_ shown: [String], at now: TimeInterval, into store: CollectionStore) {
        since = Dictionary(shown.map { ($0, since[$0] ?? now) }, uniquingKeysWith: min)
        let made = since.filter { !store.found.contains($0.key) && now - $0.value >= Self.hold }.map(\.key)
        if !made.isEmpty { store.add(made) }
        firsts = firsts.filter(shown.contains) + made
    }
}
