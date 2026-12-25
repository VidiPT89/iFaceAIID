import Foundation

/// Detects nodding, shaking, tilting and where the head is pointing from a
/// short rolling window of head angles (radians).
///
/// Callers pass `yaw` positive when the person turns toward *their own*
/// left, and `pitch` positive when looking down. Nod and shake are
/// back-and-forth movements; tilt, turn and look are held poses, and
/// movements win so a nod isn't reported as "looking down" halfway through.
public final class HeadMovementTracker {
    /// How far back nods and shakes are looked for. Kept in seconds: it used
    /// to be the last 20 *readings*, which is only 0.67 s at 30 per second,
    /// too short for a calm nod, and changes with the camera's frame rate.
    private static let window: TimeInterval = 1.7
    /// Direction changes needed. Glancing aside and back makes two, so two
    /// can't tell a glance from a shake.
    private static let minReversals = 3
    private static let oscillationThreshold = 0.09 // ~5°
    /// A slight lean is normal posture; ~15° is a deliberate tilt.
    private static let tiltThreshold = 0.26
    /// ~20°: well past where people hold their head while reading a screen.
    private static let turnThreshold = 0.35
    /// Cameras sit above the screen, so a resting head already reads a
    /// little "down"; the down bar is set further out than the up one.
    private static let lookDownThreshold = 0.4
    private static let lookUpThreshold = 0.3

    private var history: [(at: TimeInterval, pitch: Double, yaw: Double)] = []

    public init() {}

    /// `now` in seconds, on any steadily increasing clock.
    public func push(pitch: Double, yaw: Double, roll: Double, at now: TimeInterval) -> HeadMovement {
        history.append((now, pitch, yaw))
        history.removeAll { now - $0.at > Self.window }

        let pitchReversals = Self.countSignChanges(history.map(\.pitch), threshold: Self.oscillationThreshold)
        let yawReversals = Self.countSignChanges(history.map(\.yaw), threshold: Self.oscillationThreshold)
        if pitchReversals >= Self.minReversals && pitchReversals >= yawReversals { return .nodYes }
        if yawReversals >= Self.minReversals { return .shakeNo }

        if abs(roll) > Self.tiltThreshold { return .tilt }
        if yaw > Self.turnThreshold { return .turnLeft }
        if yaw < -Self.turnThreshold { return .turnRight }
        if pitch > Self.lookDownThreshold { return .lookDown }
        if pitch < -Self.lookUpThreshold { return .lookUp }
        return .none
    }

    public func reset() {
        history.removeAll()
    }

    private static func countSignChanges(_ values: [Double], threshold: Double) -> Int {
        let mean = values.reduce(0, +) / Double(values.count)
        let deviations = values.map { $0 - mean }.filter { abs($0) > threshold }
        return zip(deviations, deviations.dropFirst()).filter { ($0 < 0) != ($1 < 0) }.count
    }
}
