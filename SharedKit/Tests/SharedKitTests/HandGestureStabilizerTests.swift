import XCTest
@testable import SharedKit

private extension HandGestureStabilizer {
    func push(_ gesture: DetectedGesture) -> DetectedGesture {
        guard case .builtIn(let shown) = push(.builtIn(gesture)) else { return .none }
        return shown
    }
}

final class HandGestureStabilizerTests: XCTestCase {
    func testStaysNoneUntilAGestureRepeatsEnoughTimes() {
        let stabilizer = HandGestureStabilizer()
        XCTAssertEqual(stabilizer.push(.openPalm), .none)
        XCTAssertEqual(stabilizer.push(.openPalm), .none)
        XCTAssertEqual(stabilizer.push(.openPalm), .openPalm)
    }

    func testToleratesAnOccasionalMisclassifiedFrameInAnOtherwiseHeldGesture() {
        // Regression test for the same class of bug fixed in
        // ExpressionBaselineTracker: showing the raw per-frame
        // classification directly means a single frame where the hand's
        // angle briefly pushes one finger across a threshold flashes the
        // wrong gesture (or .none) before correcting itself. A majority
        // vote over a small window must tolerate that instead of losing
        // the real gesture entirely.
        let stabilizer = HandGestureStabilizer()
        let sequence: [DetectedGesture] = [.openPalm, .openPalm, .none, .openPalm, .openPalm, .pointing, .openPalm]
        var last: DetectedGesture = .none
        for gesture in sequence { last = stabilizer.push(gesture) }
        XCTAssertEqual(last, .openPalm)
    }

    func testSwitchesToANewGestureOnceItDominatesTheWindow() {
        let stabilizer = HandGestureStabilizer()
        for _ in 0..<5 { _ = stabilizer.push(.openPalm) }
        var last: DetectedGesture = .none
        for _ in 0..<5 { last = stabilizer.push(.closedFist) }
        XCTAssertEqual(last, .closedFist)
    }

    func testKeepsEachHandsVotesApartWhenTheDetectionOrderFlips() {
        var stabilizers = HandStabilizers()
        let left = (handedness: Handedness.left, gesture: ShownGesture.builtIn(.openPalm))
        let right = (handedness: Handedness.right, gesture: ShownGesture.custom("Foguetão"))
        var shown: [ShownGesture] = []
        for i in 0..<7 { shown = stabilizers.push(i.isMultiple(of: 2) ? [left, right] : [right, left]) }
        XCTAssertEqual(shown, [.builtIn(.openPalm), .custom("Foguetão")])
        _ = stabilizers.push([])
        XCTAssertEqual(stabilizers.push([left]), [.none])
    }

    func testAWrongLeftRightLabelForOneFrameKeepsTheVotes() {
        var stabilizers = HandStabilizers()
        let palm = ShownGesture.builtIn(.openPalm), fist = ShownGesture.builtIn(.closedFist)
        for _ in 0..<5 { _ = stabilizers.push([(.right, palm)]) }
        XCTAssertEqual(stabilizers.push([(.left, palm)]), [palm])
        XCTAssertEqual(stabilizers.push([(.right, palm)]), [palm])
        for _ in 0..<5 { _ = stabilizers.push([(.right, palm), (.left, fist)]) }
        XCTAssertEqual(stabilizers.push([(.right, palm), (.right, fist)]), [palm, fist])
    }
}
