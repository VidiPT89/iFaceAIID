import XCTest
@testable import SharedKit

final class PracticeRoundTests: XCTestCase {
    func testScoresOnlyAHeldTarget() {
        var round = PracticeRound()
        let first = round.target
        round.push([.builtIn(first)], at: 0)
        round.push([.builtIn(first)], at: 0.5)
        // Letting go starts the hold over; a custom gesture never counts.
        round.push([.custom("Olá")], at: 0.55)
        round.push([.builtIn(first)], at: 0.7)
        XCTAssertEqual(round.score, 0)
        round.push([.none, .builtIn(first)], at: 1.31)
        XCTAssertEqual(round.score, 1)
        XCTAssertNotEqual(round.target, first)
    }

    func testGoesThroughEveryGestureBeforeRepeatingOne() {
        var round = PracticeRound()
        var seen = [round.target]
        for _ in 1..<PracticeRound.targets.count * 3 {
            round.skip()
            XCTAssertNotEqual(round.target, seen.last)
            seen.append(round.target)
        }
        XCTAssertEqual(Set(seen.prefix(PracticeRound.targets.count)).count, PracticeRound.targets.count)
        XCTAssertEqual(round.score, 0)
    }

    func testEveryTargetSaysHowToMakeIt() {
        for target in PracticeRound.targets { XCTAssertNotNil(target.howToKey) }
    }
}
