import XCTest
@testable import SharedKit

final class HeadMovementTrackerTests: XCTestCase {
    private let degree = Double.pi / 180

    private func hold(pitch: Double = 0, yaw: Double = 0, roll: Double = 0, frames: Int = 1) -> HeadMovement {
        let tracker = HeadMovementTracker()
        var result: HeadMovement = .none
        for i in 0..<frames { result = tracker.push(pitch: pitch, yaw: yaw, roll: roll, at: Double(i) / 30) }
        return result
    }

    func testHeldPoses() {
        XCTAssertEqual(hold(), .none)
        XCTAssertEqual(hold(yaw: 30 * degree), .turnLeft)
        XCTAssertEqual(hold(yaw: -30 * degree), .turnRight)
        XCTAssertEqual(hold(pitch: 30 * degree), .lookDown)
        XCTAssertEqual(hold(pitch: -25 * degree), .lookUp)
        XCTAssertEqual(hold(roll: 20 * degree), .tilt)
    }

    func testIgnoresTheSlightDownwardAngleOfReadingAScreen() {
        XCTAssertEqual(hold(pitch: 12 * degree, frames: 25), .none)
    }

    /// Share of readings, once under way, that reported `expected`.
    private func share(_ expected: HeadMovement, rate: Double, _ movement: (Double) -> (pitch: Double, yaw: Double)) -> Double {
        let tracker = HeadMovementTracker()
        var hits = 0.0, total = 0.0
        for i in 0..<Int(5 * rate) {
            let t = Double(i) / rate
            let angles = movement(t)
            let result = tracker.push(pitch: angles.pitch, yaw: angles.yaw, roll: 0, at: t)
            guard t >= 1.7 else { continue }
            total += 1
            if result == expected { hits += 1 }
        }
        return hits / total
    }

    /// Regression: the window used to be a number of readings, so calm nods
    /// were missed about half the time, more so at higher frame rates.
    func testOrdinaryNodsAndShakesAtAnyFrameRate() {
        for rate in [15.0, 30, 60] {
            for perSecond in [1.2, 1.5, 2, 2.5] {
                let angle = { (t: Double) in 12 * self.degree * sin(2 * .pi * perSecond * t) }
                XCTAssertGreaterThan(share(.nodYes, rate: rate) { (angle($0), 0) }, 0.9, "\(perSecond)/s at \(rate) fps")
                XCTAssertGreaterThan(share(.shakeNo, rate: rate) { (0, angle($0)) }, 0.9, "\(perSecond)/s at \(rate) fps")
            }
        }
    }

    func testASingleGlanceAsideIsNotAShake() {
        XCTAssertEqual(share(.shakeNo, rate: 30) { (0, $0 > 2 && $0 < 2.8 ? 30 * self.degree : 0) }, 0)
    }
}
