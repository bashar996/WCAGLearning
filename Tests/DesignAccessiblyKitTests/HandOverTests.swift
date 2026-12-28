import XCTest
@testable import DesignAccessiblyKit

/// The one-time copy from the old app into Quarto.
@MainActor
final class HandOverTests: XCTestCase {
    private var old: UserDefaults!
    private var quarto: UserDefaults!
    private var folder: URL!
    private var suites: [String] = []

    override func setUp() async throws {
        old = suite()
        quarto = suite()
        folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
    }

    override func tearDown() async throws {
        for name in suites { UserDefaults().removePersistentDomain(forName: name) }
        try? FileManager.default.removeItem(at: folder)
    }

    private func suite() -> UserDefaults {
        let name = "hand-over-\(UUID().uuidString)"
        suites.append(name)
        return UserDefaults(suiteName: name)!
    }

    /// Three lit, one of them due, a quick answer, settings and a track, made through the store itself.
    @discardableResult
    private func fillOldApp() -> AppStore {
        let store = AppStore(defaults: old)
        store.skipPlacement()
        store.setLearned("1.1.1", true)
        store.setLearned("1.4.3", true)
        store.answerQuick("2.5.8", Library.lessons["2.5.8"]!.quiz.answer)
        store.reviews["1.4.3"] = ReviewState(stage: 2, due: Date().addingTimeInterval(-60))
        store.setTextScale(1.15)
        store.setTheme(.dark)
        store.toggleMirror()
        store.switchTrack(.cognitive)
        store.switchTrack(.full)
        return store
    }

    private func handOver() throws -> HandOver {
        try HandOver(reading: old).write(to: folder)
        return try HandOver(folder: folder)
    }

    private func assertNothingImported(file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertNil(quarto.data(forKey: SavedState.key), file: file, line: line)
        XCTAssertNil(quarto.string(forKey: SavedState.trackKey), file: file, line: line)
        XCTAssertNil(HandOverImport.done(in: quarto), file: file, line: line)
    }

    // MARK: A good copy

    func testGoodCopyMatchesInEveryPart() throws {
        fillOldApp()
        let result = try HandOverImport.run(handOver(), into: quarto)
        guard case .copied(let summary) = result else { return XCTFail("\(result)") }
        XCTAssertEqual(summary.learned, 3)
        XCTAssertEqual(summary.reviewsDue, 1)
        XCTAssertEqual(quarto.data(forKey: SavedState.key), old.data(forKey: SavedState.key))
        XCTAssertEqual(quarto.string(forKey: SavedState.trackKey), "full")

        let store = AppStore(defaults: quarto), was = AppStore(defaults: old)
        XCTAssertEqual(store.learned, was.learned)
        XCTAssertEqual(store.reviews, was.reviews)
        XCTAssertEqual(store.quick, was.quick)
        XCTAssertEqual(store.textScale, 1.15)
        XCTAssertEqual(store.theme, .dark)
        XCTAssertTrue(store.mirror)
        XCTAssertFalse(store.showPlacement)
    }

    func testOldAppIsOnlyRead() throws {
        fillOldApp()
        let before = old.dictionaryRepresentation() as NSDictionary
        _ = try HandOverImport.run(handOver(), into: quarto)
        XCTAssertEqual(old.dictionaryRepresentation() as NSDictionary, before)
    }

    func testCognitiveTrackCountsOnlyItsOwnReviews() throws {
        let store = fillOldApp()
        store.reviews["1.1.1"] = ReviewState(stage: 0, due: Date().addingTimeInterval(-60))
        store.switchTrack(.cognitive)
        store.save()
        guard case .copied(let summary) = try HandOverImport.run(handOver(), into: quarto) else { return XCTFail() }
        XCTAssertEqual(summary.reviewsDue, store.due.count)
        XCTAssertEqual(quarto.string(forKey: SavedState.trackKey), "cognitive")
    }

    func testOneFileCarriesTheSameCopy() throws {
        fillOldApp()
        let copy = try HandOver(reading: old)
        XCTAssertEqual(try HandOver(file: copy.file()), copy)
        guard case .copied = try HandOverImport.run(HandOver(file: copy.file()), into: quarto) else { return XCTFail() }
        XCTAssertEqual(quarto.data(forKey: SavedState.key), old.data(forKey: SavedState.key))
    }

    // MARK: A bad copy

    func testDamagedStateImportsNothing() throws {
        fillOldApp()
        try HandOver(reading: old).write(to: folder)
        let file = folder.appendingPathComponent("state.json")
        var data = try Data(contentsOf: file)
        data[data.count / 2] ^= 1
        try data.write(to: file)
        XCTAssertThrowsError(try HandOverImport.run(HandOver(folder: folder), into: quarto)) {
            XCTAssertEqual($0 as? HandOver.Problem, .damaged)
        }
        assertNothingImported()
    }

    func testMissingStateFileImportsNothing() throws {
        fillOldApp()
        try HandOver(reading: old).write(to: folder)
        try FileManager.default.removeItem(at: folder.appendingPathComponent("state.json"))
        XCTAssertThrowsError(try HandOverImport.run(HandOver(folder: folder), into: quarto)) {
            XCTAssertEqual($0 as? HandOver.Problem, .damaged)
        }
        assertNothingImported()
    }

    func testCopyCutShortBeforeItsManifestImportsNothing() throws {
        let store = fillOldApp()
        try HandOver(reading: old).write(to: folder)
        store.setLearned("1.4.1", true)
        try old.data(forKey: SavedState.key)!.write(to: folder.appendingPathComponent("state.json"))
        XCTAssertThrowsError(try HandOverImport.run(HandOver(folder: folder), into: quarto)) {
            XCTAssertEqual($0 as? HandOver.Problem, .damaged)
        }
        assertNothingImported()
    }

    func testWrongCountsImportNothing() throws {
        fillOldApp()
        for change in [{ (m: inout HandOver.Manifest) in m.learned += 1 }, { $0.reviewsDue += 1 }] {
            var copy = try HandOver(reading: old)
            change(&copy.manifest)
            XCTAssertThrowsError(try HandOverImport.run(copy, into: quarto)) {
                XCTAssertEqual($0 as? HandOver.Problem, .wrongCount)
            }
            assertNothingImported()
        }
    }

    func testNewerFormatAndMissingHandOver() throws {
        fillOldApp()
        var copy = try HandOver(reading: old)
        copy.manifest.format += 1
        XCTAssertThrowsError(try HandOverImport.run(copy, into: quarto)) {
            XCTAssertEqual($0 as? HandOver.Problem, .newerFormat)
        }
        XCTAssertThrowsError(try HandOver(folder: folder)) { XCTAssertEqual($0 as? HandOver.Problem, .nothingThere) }
        assertNothingImported()
    }

    // MARK: Newer work is never overwritten

    func testSecondImportAfterNewerWorkChangesNothing() throws {
        let oldStore = fillOldApp()
        _ = try HandOverImport.run(handOver(), into: quarto)
        let store = AppStore(defaults: quarto)
        store.setLearned("3.3.8", true)
        let newer = quarto.data(forKey: SavedState.key)
        oldStore.setLearned("1.3.1", true)
        XCTAssertEqual(try HandOverImport.run(handOver(), into: quarto), .alreadyCopied)
        XCTAssertEqual(quarto.data(forKey: SavedState.key), newer)
    }

    func testWorkAfterAFreshStartIsKept() throws {
        fillOldApp()
        let store = AppStore(defaults: quarto)
        store.skipPlacement()
        store.setLearned("3.3.8", true)
        let here = quarto.data(forKey: SavedState.key)
        XCTAssertEqual(try HandOverImport.run(handOver(), into: quarto), .workHere)
        XCTAssertEqual(quarto.data(forKey: SavedState.key), here)
    }

    func testAnEmptyFreshStartCanStillTakeTheCopy() throws {
        fillOldApp()
        AppStore(defaults: quarto).skipPlacement()
        guard case .copied(let summary) = try HandOverImport.run(handOver(), into: quarto) else { return XCTFail() }
        XCTAssertEqual(summary.learned, 3)
    }

    // MARK: Nothing lit

    func testNothingLit() throws {
        AppStore(defaults: old).skipPlacement()
        guard case .copied(let summary) = try HandOverImport.run(handOver(), into: quarto) else { return XCTFail() }
        XCTAssertEqual(summary.learned, 0)
        XCTAssertEqual(summary.reviewsDue, 0)
        XCTAssertFalse(AppStore(defaults: quarto).showPlacement)
    }

    func testNothingSavedAtAll() throws {
        guard case .copied(let summary) = try HandOverImport.run(handOver(), into: quarto) else { return XCTFail() }
        XCTAssertEqual(summary.learned, 0)
        XCTAssertNil(quarto.data(forKey: SavedState.key))
        XCTAssertTrue(AppStore(defaults: quarto).showPlacement)
    }

    // MARK: Saves from other versions of the old app

    /// The App Store branch saves a profile with only a name.
    func testProfileWithOnlyANameStillReads() throws {
        let store = fillOldApp()
        store.signIn(name: "Test Person", email: "test@example.com", via: "Email")
        var json = try JSONSerialization.jsonObject(with: old.data(forKey: SavedState.key)!) as! [String: Any]
        json["account"] = ["name": "Test Person"]
        old.set(try JSONSerialization.data(withJSONObject: json), forKey: SavedState.key)

        let again = AppStore(defaults: old)
        XCTAssertEqual(again.learnedCount, 3)
        XCTAssertEqual(again.account?.name, "Test Person")
        guard case .copied(let summary) = try HandOverImport.run(handOver(), into: quarto) else { return XCTFail() }
        XCTAssertEqual(summary.learned, 3)
    }

    func testStateThatCannotBeReadIsKeptAsideAndNeverHandedOver() throws {
        let strange = Data(#"{"learned":"not a list"}"#.utf8)
        old.set(strange, forKey: SavedState.key)
        XCTAssertThrowsError(try HandOver(reading: old)) { XCTAssertEqual($0 as? HandOver.Problem, .unreadableState) }
        AppStore(defaults: old).skipPlacement()
        XCTAssertEqual(old.data(forKey: SavedState.unreadKey), strange)
        XCTAssertNotEqual(old.data(forKey: SavedState.key), strange)
    }

    // MARK: The session

    func testSessionTellsTheShelfWhatItNeeds() throws {
        fillOldApp()
        let session = DesignAccessiblySession(defaults: old)
        XCTAssertEqual(session.learnedCount, 3)
        XCTAssertEqual(session.total, 86)
        XCTAssertEqual(session.reviewsDue, 1)
        XCTAssertEqual(session.dots.filter(\.isLit).count, 3)
        XCTAssertEqual(session.dots.filter(\.isToday).map(\.id), [session.lesson.number])
        session.beginLesson()
        XCTAssertEqual(session.store.currentStack, [.criterion(session.lesson.number)])
    }

    func testEverySaveMakesANewCopyPossible() {
        let store = AppStore(defaults: old)
        var saves = 0
        store.onSave = { saves += 1 }
        store.setLearned("1.1.1", true)
        store.switchTrack(.cognitive)
        XCTAssertEqual(saves, 2)
    }
}
