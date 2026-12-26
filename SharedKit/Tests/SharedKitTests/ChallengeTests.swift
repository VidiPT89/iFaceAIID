import XCTest
@testable import SharedKit

final class ChallengeTests: XCTestCase {
    func testScoresOnlyAHeldTarget() {
        var round = ChallengeRound()
        let first = round.target
        round.push([.builtIn(first)], at: 0)
        round.push([.builtIn(first)], at: 0.3)
        XCTAssertEqual(round.held, 0.5, accuracy: 0.001)
        // Letting go starts the hold over; a custom gesture never counts.
        round.push([.custom("Olá")], at: 0.55)
        XCTAssertEqual(round.held, 0)
        round.push([.builtIn(first)], at: 0.7)
        XCTAssertEqual(round.score, 0)
        round.push([.none, .builtIn(first)], at: 1.31)
        XCTAssertEqual(round.score, 1)
        XCTAssertNotEqual(round.target, first)
    }

    func testStopsCountingWhenTheTimeIsUp() {
        var round = ChallengeRound()
        round.push([], at: 100)
        XCTAssertEqual(round.secondsLeft, 60)
        round.push([.builtIn(round.target)], at: 159.4)
        XCTAssertFalse(round.isOver)
        round.push([.builtIn(round.target)], at: 160)
        XCTAssertTrue(round.isOver)
        XCTAssertEqual(round.score, 0)
    }

    func testGoesThroughEveryGestureBeforeRepeatingOne() {
        XCTAssertEqual(Set(ChallengeRound.targets), Set(DetectedGesture.allCases).subtracting([.none]))
        var round = ChallengeRound()
        var seen = [round.target]
        for _ in 1..<ChallengeRound.targets.count * 3 {
            round.skip()
            XCTAssertNotEqual(round.target, seen.last)
            seen.append(round.target)
        }
        XCTAssertEqual(Set(seen.prefix(ChallengeRound.targets.count)).count, ChallengeRound.targets.count)
        XCTAssertEqual(round.score, 0)
    }

    func testEveryTargetSaysHowToMakeItInBothLanguages() {
        for target in ChallengeRound.targets { XCTAssertNotNil(target.howToKey) }
    }

    @MainActor
    func testCollectsWhatIsHeldAndKeepsTheBestScore() {
        let suite = "ChallengeTests-\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: suite)!
        defer { defaults.removePersistentDomain(forName: suite) }
        let store = CollectionStore(defaults: defaults)
        var collector = Collector()
        collector.push(["angry"], at: 0, into: store)
        collector.push(["smile"], at: 0.3, into: store)
        XCTAssertEqual(store.found, [])
        collector.push(["smile"], at: 0.8, into: store)
        XCTAssertEqual(collector.firsts, ["smile"])
        collector.push([], at: 1, into: store)
        collector.push(["smile"], at: 1.1, into: store)
        collector.push(["smile"], at: 2, into: store)
        XCTAssertEqual(collector.firsts, [])

        XCTAssertEqual(store.finish(score: 3), ChallengeResult(score: 3, isRecord: true))
        XCTAssertEqual(store.finish(score: 3), ChallengeResult(score: 3, isRecord: false))
        let reopened = CollectionStore(defaults: defaults)
        XCTAssertEqual(reopened.found, ["smile"])
        XCTAssertEqual(reopened.bestScore, 3)
    }

    /// The camera couldn't start: a later plain start mustn't open a challenge.
    @MainActor
    func testAChallengeAskedForWithoutCameraIsForgotten() {
        let capture = CaptureService(authorizationStatus: { .denied }, requestAccess: { _ in })
        capture.startChallenge()
        XCTAssertEqual(capture.status, .denied)
        XCTAssertNil(capture.challenge)
    }

    func testFiguresFitTheirBoxAndHaveThePointsTheirLinesNeed() {
        let figures = ChallengeRound.targets.map(Figure.gesture)
            + (FaceFinding.expressions + FaceFinding.movements).map(\.figure)
        for figure in figures {
            XCTAssertEqual(figure.points.count, figure.kind == .hand ? 21 : 32)
            XCTAssertEqual(figure.lines.flatMap { [$0.0, $0.1] }.max(), figure.points.count - 1)
            for point in figure.points {
                XCTAssertTrue((4...118).contains(point.x) && (4...118).contains(point.y))
            }
        }
        XCTAssertEqual(Set(figures.map { "\($0.points)\(String(describing: $0.arrow))" }).count, figures.count, "each has its own drawing")
    }
}
