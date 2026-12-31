import XCTest
@testable import DesignAccessiblyKit

/// Save a copy and Bring back: the person's own copy, as a file, as often as they like.
@MainActor
final class BringBackTests: XCTestCase {
    private var old: UserDefaults!
    private var new: UserDefaults!
    private var suites: [String] = []
    private var folder: URL!

    override func setUp() async throws {
        old = suite()
        new = suite()
        folder = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString, isDirectory: true)
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
    }

    override func tearDown() async throws {
        for name in suites { UserDefaults().removePersistentDomain(forName: name) }
        try? FileManager.default.removeItem(at: folder)
    }

    private func suite() -> UserDefaults {
        let name = "bring-back-\(UUID().uuidString)"
        suites.append(name)
        return UserDefaults(suiteName: name)!
    }

    /// Three lit, one of them due, an answer, practice, settings and the Cognitive track.
    private func filled(_ defaults: UserDefaults) -> AppStore {
        let store = AppStore(defaults: defaults)
        store.skipPlacement()
        store.setLearned("1.1.1", true)
        store.setLearned("1.4.3", true)
        store.answerQuick("2.5.8", Library.lessons["2.5.8"]!.quiz.answer)
        store.reviews["1.4.3"] = ReviewState(stage: 2, due: Date().addingTimeInterval(-60))
        store.answerPractice(0)
        store.setTextScale(1.15)
        store.setTheme(.dark)
        store.switchTrack(.cognitive)
        return store
    }

    /// Saves a copy as the save screen does, and gives the file back.
    private func savedFile(from store: AppStore) throws -> URL {
        let made = try store.makeCopy()
        let file = folder.appendingPathComponent("\(UUID().uuidString).\(HandOver.fileExtension)")
        try CopyDocument(made.copy).data.write(to: file)
        made.wasSaved()
        return file
    }

    /// Everything stored, to show that nothing at all changed.
    private func stored(_ defaults: UserDefaults) -> NSDictionary {
        let mine = defaults.dictionaryRepresentation().filter { $0.key.hasPrefix("wcagfd") }
        return mine as NSDictionary
    }

    // MARK: Round trip

    func testRoundTripGivesTheSameProgress() throws {
        let was = filled(old)
        let file = try savedFile(from: was)

        let store = AppStore(defaults: new)
        XCTAssertTrue(store.showPlacement)
        var saves = 0
        store.onSave = { saves += 1 }
        XCTAssertTrue(try store.bringBack(HandOver(file: file)))

        XCTAssertEqual(new.data(forKey: SavedState.key), old.data(forKey: SavedState.key))
        XCTAssertEqual(store.saved, was.saved)
        XCTAssertEqual(store.track, .cognitive)
        XCTAssertEqual(store.due, was.due)
        // Straight to You, with no placement, now and at the next launch.
        XCTAssertFalse(store.showPlacement)
        XCTAssertEqual(store.tab, .you)
        XCTAssertFalse(AppStore(defaults: new).showPlacement)
        // The host hears about it, as after any save.
        XCTAssertEqual(saves, 1)
    }

    func testProgressGoesOnFromTheCopy() throws {
        let file = try savedFile(from: filled(old))
        let store = AppStore(defaults: new)
        _ = try store.bringBack(HandOver(file: file))
        store.setLearned("3.3.8", true)
        XCTAssertEqual(AppStore(defaults: new).learnedCount, 4)
    }

    func testTheSessionStartsAfresh() throws {
        let file = try savedFile(from: filled(old))
        let store = AppStore(defaults: new)
        store.skipPlacement()
        store.tab = .learn
        store.open(.criterion("1.1.1"))
        store.depthOverride = .lead
        _ = try store.bringBack(HandOver(file: file))
        XCTAssertTrue(store.stacks.isEmpty)
        XCTAssertNil(store.depthOverride)
        XCTAssertEqual(store.tab, .you)
    }

    // MARK: Progress here already

    func testProgressHereIsKeptUntilReplaceIsChosen() throws {
        let file = try savedFile(from: filled(old))
        let store = AppStore(defaults: new)
        store.skipPlacement()
        store.setLearned("4.1.2", true)
        let before = stored(new), session = store.saved

        // Asked, then cancelled: nothing more is called.
        XCTAssertFalse(try store.bringBack(HandOver(file: file)))
        XCTAssertEqual(stored(new), before)
        XCTAssertEqual(store.saved, session)

        XCTAssertTrue(try store.bringBack(HandOver(file: file), replacing: true))
        XCTAssertEqual(store.learnedCount, 3)
        XCTAssertFalse(store.isLearned("4.1.2"))
    }

    func testCancelInTheAlertChangesNothing() throws {
        let file = try savedFile(from: filled(old))
        let store = AppStore(defaults: new)
        store.skipPlacement()
        store.setLearned("4.1.2", true)
        let before = stored(new), session = store.saved
        let flow = CopyFlow()
        flow.chose(.success(file), for: store)
        XCTAssertTrue(flow.asking)
        XCTAssertEqual(flow.waiting?.manifest.learned, 3)
        flow.cancelReplace()
        XCTAssertNil(flow.waiting)
        XCTAssertEqual(stored(new), before)
        XCTAssertEqual(store.saved, session)
    }

    func testReplaceWorksTwice() throws {
        let was = filled(old)
        let first = try savedFile(from: was)
        was.setLearned("1.3.1", true)
        let second = try savedFile(from: was)

        let store = AppStore(defaults: new)
        store.skipPlacement()
        store.setLearned("4.1.2", true)
        XCTAssertTrue(try store.bringBack(HandOver(file: first), replacing: true))
        XCTAssertEqual(store.learnedCount, 3)
        XCTAssertTrue(try store.bringBack(HandOver(file: second), replacing: true))
        XCTAssertEqual(store.learnedCount, 4)
        XCTAssertEqual(store.saved, was.saved)
    }

    /// Quarto's one-time copy and the person's own copies don't get in each other's way.
    func testQuartosOneTimeCopyIsLeftAlone() throws {
        let was = filled(old)
        let file = try savedFile(from: was)
        _ = try HandOverImport.bringBack(HandOver(file: file), into: new)
        XCTAssertNil(HandOverImport.done(in: new))

        let quarto = suite()
        _ = try HandOverImport.run(HandOver(reading: old), into: quarto)
        let mark = HandOverImport.done(in: quarto)
        XCTAssertNotNil(mark)
        XCTAssertEqual(try HandOverImport.bringBack(HandOver(file: file), into: quarto), .workHere)
        guard case .copied = try HandOverImport.bringBack(HandOver(file: file), replacing: true, into: quarto) else { return XCTFail() }
        XCTAssertEqual(HandOverImport.done(in: quarto), mark)
    }

    // MARK: A bad file

    func testABadFileChangesNothing() throws {
        let file = try savedFile(from: filled(old))
        let good = try Data(contentsOf: file)
        var newer = try HandOver(file: file)
        newer.manifest.format += 1
        var miscounted = try HandOver(file: file)
        miscounted.manifest.learned += 1
        var changed = try HandOver(file: file)
        changed.state![changed.state!.count / 2] ^= 1
        let empty = try HandOver(reading: suite())
        let bad: [(Data, HandOver.Problem)] = [
            (good.prefix(good.count / 2), .damaged), (Data(), .damaged), (Data("hello".utf8), .damaged),
            (try changed.fileData(), .damaged), (try miscounted.fileData(), .wrongCount),
            (try newer.fileData(), .newerFormat), (try empty.fileData(), .nothingThere),
        ]

        let store = AppStore(defaults: new)
        store.skipPlacement()
        store.setLearned("4.1.2", true)
        let before = stored(new), session = store.saved
        for (data, problem) in bad {
            try data.write(to: file)
            for replacing in [false, true] {
                XCTAssertThrowsError(try store.bringBack(HandOver(file: file), replacing: replacing)) {
                    XCTAssertEqual($0 as? HandOver.Problem, problem)
                }
            }
            let flow = CopyFlow()
            flow.chose(.success(file), for: store)
            XCTAssertTrue(flow.failed)
            XCTAssertFalse(flow.asking)
            XCTAssertEqual(stored(new), before)
            XCTAssertEqual(store.saved, session)
        }
    }

    /// The store that takes the copy keeps something else: what was there is put back.
    func testACopyThatIsNotKeptPutsBackWhatWasThere() throws {
        let copy = try HandOver(file: savedFile(from: filled(old)))
        let name = "bring-back-\(UUID().uuidString)"
        suites.append(name)
        let failing = FailingDefaults(suiteName: name)!
        let store = AppStore(defaults: failing)
        store.skipPlacement()
        store.setLearned("4.1.2", true)
        store.switchTrack(.cognitive)
        store.switchTrack(.full)
        let before = stored(failing), session = store.saved
        failing.spoilNext = true
        XCTAssertThrowsError(try store.bringBack(copy, replacing: true)) {
            XCTAssertEqual($0 as? HandOver.Problem, .notKept)
        }
        XCTAssertFalse(failing.spoilNext)
        XCTAssertEqual(stored(failing), before)
        XCTAssertEqual(store.saved, session)
        XCTAssertEqual(store.track, .full)
    }

    // MARK: The Saved button

    func testSavedShowsOnlyAfterARealSaveAndUntilProgressChanges() throws {
        let store = filled(old)
        let flow = CopyFlow()
        XCTAssertFalse(store.isCopied)

        flow.save(from: store)
        XCTAssertTrue(flow.saving)
        XCTAssertFalse(store.isCopied, "Only opened: it may still be cancelled")
        flow.saveEnded(.failure(CocoaError(.fileWriteOutOfSpace)))
        XCTAssertFalse(store.isCopied)

        flow.save(from: store)
        flow.saveEnded(.success(folder))
        XCTAssertTrue(store.isCopied)
        store.setTheme(.light)
        XCTAssertTrue(store.isCopied, "A setting isn't progress")
        store.setLearned("1.3.1", true)
        XCTAssertFalse(store.isCopied)
    }

    func testBringingBackShowsSaveACopyAgain() throws {
        let store = filled(old)
        let file = try savedFile(from: store)
        XCTAssertTrue(store.isCopied)
        _ = try store.bringBack(HandOver(file: file), replacing: true)
        XCTAssertFalse(store.isCopied)
    }
}

/// Keeps something else than it is given, once.
private final class FailingDefaults: UserDefaults {
    var spoilNext = false

    override func set(_ value: Any?, forKey key: String) {
        if spoilNext, key == SavedState.key {
            spoilNext = false
            super.set(Data("spoiled".utf8), forKey: key)
        } else {
            super.set(value, forKey: key)
        }
    }
}
