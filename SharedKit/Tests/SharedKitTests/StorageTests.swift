import XCTest
@testable import SharedKit

@MainActor
final class StorageTests: XCTestCase {
    private var directory: URL!
    private var defaults: UserDefaults!
    private let suite = "faceaiid.tests.\(UUID().uuidString)"

    override func setUp() async throws {
        directory = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        defaults = try XCTUnwrap(UserDefaults(suiteName: suite))
    }

    override func tearDown() async throws {
        try? FileManager.default.removeItem(at: directory)
        defaults.removePersistentDomain(forName: suite)
    }

    private func print(_ name: String, _ byte: UInt8) -> KnownFacePrint { KnownFacePrint(name: name, data: Data([byte])) }

    func testFacesMoveOutOfUserDefaultsAndMergeSpellings() throws {
        let old = [print("Ana", 1), print("Rui", 2), print("ana ", 3)]
        defaults.set(try JSONEncoder().encode(old), forKey: FaceIdentityStore.legacyStorageKey)
        let file = PrivateFile(name: "faces.json", directory: directory)

        let store = FaceIdentityStore(file: file, defaults: defaults)
        XCTAssertEqual(store.knownFaces, ["Ana", "Rui"])
        XCTAssertEqual(store.sampleCount(for: "ANA"), 2)
        XCTAssertNil(defaults.data(forKey: FaceIdentityStore.legacyStorageKey))
        XCTAssertEqual(try file.url.resourceValues(forKeys: [.isExcludedFromBackupKey]).isExcludedFromBackup, true)

        // Still there next launch, and gone for good once removed.
        FaceIdentityStore(file: file, defaults: defaults).remove(name: "ana")
        XCTAssertEqual(FaceIdentityStore(file: file, defaults: defaults).knownFaces, ["Rui"])
    }

    func testFacesStayInUserDefaultsWhenTheyCannotBeMoved() throws {
        defaults.set(try JSONEncoder().encode([print("Ana", 1)]), forKey: FaceIdentityStore.legacyStorageKey)
        // A folder that can be read but not written to.
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true, attributes: [.posixPermissions: 0o500])
        let file = PrivateFile(name: "faces.json", directory: directory)
        XCTAssertEqual(FaceIdentityStore(file: file, defaults: defaults).knownFaces, ["Ana"])
        XCTAssertNotNil(defaults.data(forKey: FaceIdentityStore.legacyStorageKey))
    }

    func testKeepsTheNewestSamplesPerPerson() {
        let merged = FaceIdentityStore.mergingSpellings((0..<8).map { print($0.isMultiple(of: 2) ? "Ana" : "ana", $0) })
        XCTAssertEqual(merged.map { $0.data.first }, [3, 4, 5, 6, 7])
        XCTAssertEqual(Set(merged.map(\.name)), ["Ana"])
    }

    func testCustomGesturesPersistAndAddUp() throws {
        let points = Dictionary(uniqueKeysWithValues: HandLandmarks.Joint.allCases.enumerated().map { index, joint in
            (joint, HandPoint(x: CGFloat(index), y: CGFloat(index * 2), confidence: 1))
        })
        let shape = try XCTUnwrap(HandShape(HandLandmarks(points: points), handedness: .right))
        let file = PrivateFile(name: "gestures.json", directory: directory)
        let store = CustomGestureStore(file: file)
        XCTAssertTrue(store.add(name: " Olá ", samples: [shape]))
        for _ in 0..<50 { store.add(name: "olá", samples: [shape]) }
        XCTAssertEqual(store.gestures.map(\.name), ["Olá"])
        XCTAssertEqual(store.gestures.first?.samples.count, CustomGesture.maxSamples)
        XCTAssertEqual(CustomGestureStore(file: file).gestures, store.gestures)
    }

    func testRecordingCountsDownThenCaptures() throws {
        var recording = GestureRecording(name: "Olá")
        XCTAssertEqual(recording.push(nil, at: 10), .countdown(3))
        XCTAssertEqual(recording.push(nil, at: 12.5), .countdown(1))
        XCTAssertEqual(recording.push(nil, at: 13), .capturing)
        XCTAssertEqual(recording.push(nil, at: 18), .noHand)
    }

    /// Regression: an unreadable file looked empty, and the next save wiped it.
    func testAnUnreadableFileIsNeverOverwritten() throws {
        let file = PrivateFile(name: "faces.json", directory: directory)
        file.write(try JSONEncoder().encode([print("Ana", 1)]))
        let gestures = PrivateFile(name: "gestures.json", directory: directory)
        gestures.write(Data("[]".utf8))
        let setMode = { (mode: Int, url: URL) in
            try FileManager.default.setAttributes([.posixPermissions: mode], ofItemAtPath: url.path)
        }
        try setMode(0, file.url)
        try setMode(0, gestures.url)

        let store = FaceIdentityStore(file: file, defaults: defaults)
        let gestureStore = CustomGestureStore(file: gestures)
        XCTAssertEqual(store.knownFaces, [])
        store.remove(name: "Rui")
        XCTAssertFalse(gestureStore.add(name: "Olá", samples: []))

        try setMode(0o600, file.url)
        try setMode(0o600, gestures.url)
        store.loadIfNeeded()
        XCTAssertEqual(store.knownFaces, ["Ana"])
        XCTAssertTrue(gestureStore.add(name: "Olá", samples: []))
    }

    func testADamagedFileIsKeptAside() throws {
        let file = PrivateFile(name: "gestures.json", directory: directory)
        file.write(Data("{oops".utf8))
        XCTAssertTrue(CustomGestureStore(file: file).add(name: "Olá", samples: []))
        let names = try FileManager.default.contentsOfDirectory(atPath: directory.path)
        XCTAssertEqual(names.filter { $0.contains("damaged") }.count, 1)
    }
}
