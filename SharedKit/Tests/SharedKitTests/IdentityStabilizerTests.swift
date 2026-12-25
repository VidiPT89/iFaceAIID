import XCTest
@testable import SharedKit

final class IdentityStabilizerTests: XCTestCase {
    func testSwitchesOnlyAfterANameWinsMostRecentChecks() {
        var stabilizer = IdentityStabilizer()
        XCTAssertNil(stabilizer.push("Ana"))
        XCTAssertNil(stabilizer.push("Ana"))
        XCTAssertEqual(stabilizer.push("Ana"), "Ana")
        // A single stray check doesn't flip the answer.
        XCTAssertEqual(stabilizer.push("Rui"), "Ana")
        XCTAssertEqual(stabilizer.push(nil), "Ana")
        stabilizer.reset()
        XCTAssertNil(stabilizer.shown)
    }

    func testAnswerExpiresWhenTheFaceCanNoLongerBeJudged() {
        var tracker = IdentityTracker()
        XCTAssertEqual(tracker.judged("Ana", at: 0), .checking)
        _ = tracker.judged("Ana", at: 0.3)
        XCTAssertEqual(tracker.judged("Ana", at: 0.6), .known("Ana"))
        XCTAssertEqual(tracker.idle(faceIsClear: false, at: 2), .known("Ana"))
        // A slow device may take long between checks of a clear face.
        XCTAssertEqual(tracker.idle(faceIsClear: true, at: 4), .known("Ana"))
        XCTAssertEqual(tracker.idle(faceIsClear: false, at: 4), .checking)
        for t in [5.0, 5.3] { _ = tracker.judged(nil, at: t) }
        XCTAssertEqual(tracker.judged(nil, at: 5.6), .unknown)
    }
}
