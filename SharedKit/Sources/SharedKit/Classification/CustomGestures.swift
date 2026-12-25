import CoreGraphics
import Foundation

/// A hand's shape independently of where it is, how big it is and which hand
/// it is: joints relative to the wrist, in palm lengths, with left hands
/// mirrored. Rotation is kept on purpose, since it's what tells a thumbs up
/// from a thumbs down.
public struct HandShape: Codable, Equatable, Sendable {
    let joints: [String: CGPoint]

    /// Vision drops joints it isn't sure of; with fewer than this in common
    /// two hands can't be compared fairly.
    private static let minimumJoints = 16

    /// Expects aspect-corrected landmarks.
    public init?(_ hand: HandLandmarks, handedness: Handedness) {
        guard let wrist = hand.point(.wrist), let knuckle = hand.point(.middleMCP) else { return nil }
        let palm = hypot(knuckle.x - wrist.x, knuckle.y - wrist.y)
        guard palm > 0, hand.points.count > Self.minimumJoints else { return nil }
        let side: CGFloat = handedness == .left ? -1 : 1
        var joints: [String: CGPoint] = [:]
        for (joint, point) in hand.points where joint != .wrist {
            joints[joint.rawValue] = CGPoint(x: (point.x - wrist.x) / palm * side, y: (point.y - wrist.y) / palm)
        }
        self.joints = joints
    }

    /// Mean distance per joint, in palm lengths.
    func distance(to other: HandShape) -> CGFloat {
        var sum: CGFloat = 0
        var count = 0
        for (joint, a) in joints {
            guard let b = other.joints[joint] else { continue }
            sum += hypot(a.x - b.x, a.y - b.y)
            count += 1
        }
        return count >= Self.minimumJoints ? sum / CGFloat(count) : .greatestFiniteMagnitude
    }
}

/// A hand shape the user recorded under a name of their own.
public struct CustomGesture: Codable, Equatable, Sendable {
    public let name: String
    var samples: [HandShape]

    /// Frames recorded per press: a little natural movement makes the
    /// gesture recognizable from slightly different angles.
    static let samplesPerRecording = 12
    /// Recording the same name again adds samples; the oldest go first.
    static let maxSamples = 36
    /// On real test photos, tilting a hand by 10° moves it 0.16-0.35 and the
    /// two closest different shapes are 0.42 apart.
    static let matchThreshold: CGFloat = 0.25

    /// Name of the recorded gesture closest to this hand, if close enough.
    static func match(_ shape: HandShape, in gestures: [CustomGesture]) -> String? {
        var best: (name: String, distance: CGFloat)?
        for gesture in gestures {
            for sample in gesture.samples {
                let distance = shape.distance(to: sample)
                if distance <= matchThreshold, distance < best?.distance ?? .greatestFiniteMagnitude {
                    best = (gesture.name, distance)
                }
            }
        }
        return best?.name
    }
}

@MainActor
public final class CustomGestureStore: ObservableObject {
    public static let shared = CustomGestureStore(file: PrivateFile(name: "custom-gestures.json"))

    @Published public private(set) var gestures: [CustomGesture] = []
    private let file: PrivateFile

    init(file: PrivateFile) {
        self.file = file
        loadIfNeeded()
    }

    /// False until the file could be read; nothing is saved before that.
    private var isLoaded = false

    /// Tries again when the file couldn't be read at launch.
    func loadIfNeeded() {
        guard !isLoaded, let stored = try? file.load([CustomGesture].self) ?? [] else { return }
        isLoaded = true
        gestures = stored
    }

    @discardableResult
    func add(name: String, samples: [HandShape]) -> Bool {
        loadIfNeeded()
        var next = gestures
        if let index = next.firstIndex(where: { nameKey($0.name) == nameKey(name) }) {
            next[index].samples = Array((next[index].samples + samples).suffix(CustomGesture.maxSamples))
        } else {
            next.append(CustomGesture(name: name.trimmingCharacters(in: .whitespacesAndNewlines), samples: samples))
        }
        return save(next)
    }

    public func remove(name: String) {
        save(gestures.filter { $0.name != name })
    }

    /// Keeps the previous state when the change can't be stored.
    @discardableResult
    private func save(_ next: [CustomGesture]) -> Bool {
        guard isLoaded, let data = try? JSONEncoder().encode(next), file.write(data) else { return false }
        gestures = next
        return true
    }
}

/// Follows one recording from the button press to its samples: a countdown
/// to get the hand in place, then a short capture.
struct GestureRecording {
    enum Step: Equatable {
        case countdown(Int)
        case capturing
        case finished([HandShape])
        case noHand
    }

    private static let countdown: TimeInterval = 3
    /// Give up when no single hand has been in view for this long.
    private static let timeout: TimeInterval = 5

    let name: String
    private var startsAt: TimeInterval?
    private var lastSampleAt: TimeInterval?
    private var samples: [HandShape] = []

    init(name: String) { self.name = name }

    mutating func push(_ shape: HandShape?, at now: TimeInterval) -> Step {
        let start = startsAt ?? now + Self.countdown
        startsAt = start
        if now < start { return .countdown(Int((start - now).rounded(.up))) }
        if let shape {
            samples.append(shape)
            lastSampleAt = now
        }
        if samples.count >= CustomGesture.samplesPerRecording { return .finished(samples) }
        return now - (lastSampleAt ?? start) >= Self.timeout ? .noHand : .capturing
    }
}
