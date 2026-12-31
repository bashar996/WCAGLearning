import CryptoKit
import Foundation

/// A copy of everything Design Accessibly keeps, handed from the old app (WCAG for Designers) to Quarto.
///
/// It holds the saved state exactly as the old app stored it, the learning track, and a small manifest
/// that lets Quarto check the copy before it uses it. The old app's own data is only ever read.
public struct HandOver: Codable, Equatable {
    public struct Manifest: Codable, Equatable {
        /// The hand-over's own format, not the app's version.
        public var format: Int
        public var date: Date
        /// Criteria lit when the copy was made.
        public var learned: Int
        /// Reviews due when the copy was made, on the track in use.
        public var reviewsDue: Int
        /// SHA-256 of the state and the track.
        public var checksum: String
    }

    public var manifest: Manifest
    /// The saved state, byte for byte. Nil when the old app has nothing saved yet.
    public var state: Data?
    /// The learning track. Nil when none was chosen.
    public var track: String?

    public static let format = 1
    public static let appGroup = "group.app.slipbox.Slipbox"
    /// The old app's own link, which Quarto opens.
    public static let oldAppLink = URL(string: "designaccessibly-old://hand-over")!
    /// The way back.
    public static let quartoLink = URL(string: "quarto://design-accessibly")!
    /// A hand-over saved as one file, for when the shared folder can't be reached.
    public static let fileExtension = "designaccessibly"
    public static let fileType = "app.wcagfordesigners.hand-over"

    private static let folderName = "Design Accessibly hand-over"
    private static let stateFile = "state.json"
    private static let trackFile = "track.txt"
    private static let manifestFile = "manifest.json"

    public enum Problem: Error, Equatable {
        /// No hand-over there.
        case nothingThere
        /// The old app's saved state can't be read, so nothing was handed over.
        case unreadableState
        /// The data doesn't match its checksum, or a part is missing.
        case damaged
        /// The data reads well, but not with the counts the manifest promises.
        case wrongCount
        /// Made by a newer version than this one understands.
        case newerFormat
        /// The shared folder can't be reached.
        case noSharedFolder
        /// It was saved, but reading it back gave something else.
        case notKept
    }

    // MARK: Making one

    /// Reads the app's saved data (and changes nothing).
    public init(reading defaults: UserDefaults, now: Date = Date()) throws {
        let state = defaults.data(forKey: SavedState.key)
        let track = defaults.string(forKey: SavedState.trackKey)
        let saved: SavedState
        if let state {
            guard let decoded = try? SavedState.decode(state) else { throw Problem.unreadableState }
            saved = decoded
        } else {
            saved = SavedState()
        }
        self.state = state
        self.track = track
        manifest = Manifest(format: Self.format, date: now, learned: saved.learned.count,
                            reviewsDue: saved.due(on: Track(saved: track), at: now).count,
                            checksum: Self.checksum(state: state, track: track))
    }

    static func checksum(state: Data?, track: String?) -> String {
        var hash = SHA256()
        // A marker for each part, so a missing part differs from an empty one.
        for part in [state, track.map { Data($0.utf8) }] {
            var count = Int64(part?.count ?? -1).littleEndian
            withUnsafeBytes(of: &count) { hash.update(bufferPointer: $0) }
            if let part { hash.update(data: part) }
        }
        return hash.finalize().map { String(format: "%02x", $0) }.joined()
    }

    // MARK: Checking one

    /// Checks the format, the checksum, that the state reads, and both counts. Returns the state.
    @discardableResult
    func checked() throws -> SavedState {
        guard manifest.format <= Self.format else { throw Problem.newerFormat }
        guard manifest.checksum == Self.checksum(state: state, track: track) else { throw Problem.damaged }
        let saved: SavedState
        if let state {
            guard let decoded = try? SavedState.decode(state) else { throw Problem.unreadableState }
            saved = decoded
        } else {
            saved = SavedState()
        }
        guard saved.learned.count == manifest.learned,
              saved.due(on: Track(saved: track), at: manifest.date).count == manifest.reviewsDue
        else { throw Problem.wrongCount }
        return saved
    }

    // MARK: The shared folder

    /// The hand-over's folder in the App Group, or nil when the group can't be reached.
    public static var sharedFolder: URL? {
        FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: appGroup)?
            .appendingPathComponent(folderName, isDirectory: true)
    }

    /// Data first, manifest last, each file whole or not at all: a copy cut short fails its checksum.
    public func write(to folder: URL) throws {
        let files = FileManager.default
        try files.createDirectory(at: folder, withIntermediateDirectories: true)
        try Self.put(state, in: folder.appendingPathComponent(Self.stateFile))
        try Self.put(track.map { Data($0.utf8) }, in: folder.appendingPathComponent(Self.trackFile))
        try JSONEncoder().encode(manifest).write(to: folder.appendingPathComponent(Self.manifestFile), options: .atomic)
    }

    private static func put(_ data: Data?, in file: URL) throws {
        if let data {
            try data.write(to: file, options: .atomic)
        } else if FileManager.default.fileExists(atPath: file.path) {
            try FileManager.default.removeItem(at: file)
        }
    }

    public init(folder: URL) throws {
        let manifestURL = folder.appendingPathComponent(Self.manifestFile)
        guard FileManager.default.fileExists(atPath: manifestURL.path) else { throw Problem.nothingThere }
        guard let data = try? Data(contentsOf: manifestURL),
              let manifest = try? JSONDecoder().decode(Manifest.self, from: data) else { throw Problem.damaged }
        self.manifest = manifest
        state = try? Data(contentsOf: folder.appendingPathComponent(Self.stateFile))
        track = (try? Data(contentsOf: folder.appendingPathComponent(Self.trackFile))).flatMap { String(data: $0, encoding: .utf8) }
    }

    // MARK: One file, for the share sheet and the save screen

    public static let fileName = "Design Accessibly progress"

    public init(file: URL) throws {
        guard let data = try? Data(contentsOf: file) else { throw Problem.nothingThere }
        guard let copy = try? JSONDecoder().decode(HandOver.self, from: data) else { throw Problem.damaged }
        self = copy
    }

    /// What the one file holds.
    func fileData() throws -> Data { try JSONEncoder().encode(self) }

    /// Writes the same copy as one file in a temporary folder and returns where it is.
    public func file() throws -> URL {
        let url = FileManager.default.temporaryDirectory
            .appendingPathComponent("\(Self.fileName).\(Self.fileExtension)")
        try fileData().write(to: url, options: .atomic)
        return url
    }
}
