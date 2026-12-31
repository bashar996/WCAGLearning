import SwiftUI
import UniformTypeIdentifiers

/// Save a copy and Bring back, side by side; one above the other when the text is too large for that.
struct CopyButtons: View {
    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(spacing: 8) { buttons }
            VStack(spacing: 8) { buttons }
        }
    }

    @ViewBuilder private var buttons: some View {
        SaveCopyButton()
        BringBackButton(title: "Bring back")
    }
}

// MARK: - The file

extension UTType {
    /// The app declares it; a host that doesn't still finds the file by its ending.
    static var progressCopy: UTType {
        UTType(HandOver.fileType) ?? UTType(filenameExtension: HandOver.fileExtension) ?? .data
    }
}

/// The hand-over file, for the system's save screen.
struct CopyDocument: FileDocument {
    static var readableContentTypes: [UTType] { [.progressCopy] }
    let data: Data

    init(_ copy: HandOver) throws { data = try copy.fileData() }

    init(configuration: ReadConfiguration) throws {
        guard let data = configuration.file.regularFileContents else { throw HandOver.Problem.damaged }
        self.data = data
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}

private struct CopyLabel: View {
    let title: String
    let symbol: String
    var body: some View {
        HStack(spacing: 9) {
            Image(systemName: symbol).font(.system(size: 17, weight: .semibold))
            Text(title).lineLimit(1).fixedSize()
        }
    }
}

private extension View {
    /// One plain button for VoiceOver. The symbols inside would add words of their own: a checkmark says "selected".
    func spoken(_ label: String, action: @escaping () -> Void) -> some View {
        accessibilityRepresentation { Button(label, action: action) }
    }
}

// MARK: - The two buttons

struct SaveCopyButton: View {
    @Environment(AppStore.self) private var store
    @Environment(CopyFlow.self) private var flow

    var body: some View {
        if store.isCopied {
            Button { flow.save(from: store) } label: { SavedLabel() }
                .buttonStyle(PressStyle())
                .spoken("Copy saved, \(store.learnedCount) learned. Save again") { flow.save(from: store) }
        } else {
            Button { flow.save(from: store) } label: { CopyLabel(title: "Save a copy", symbol: "square.and.arrow.down") }
                .buttonStyle(PillButtonStyle(fill: T.accent, onFill: T.card, size: 15))
                .spoken("Save a copy") { flow.save(from: store) }
        }
    }
}

struct BringBackButton: View {
    let title: String
    var filled = false
    @Environment(CopyFlow.self) private var flow

    var body: some View {
        Button { flow.choosing = true } label: { CopyLabel(title: title, symbol: "folder") }
            .buttonStyle(PillButtonStyle(fill: filled ? T.accent : nil, onFill: T.card, size: 15))
            .spoken("Bring back a copy") { flow.choosing = true }
            .accessibilityInputLabels([title, "Bring back a copy"])
    }
}

private struct SavedLabel: View {
    @Environment(AppStore.self) private var store

    var body: some View {
        HStack(spacing: 10) {
            CopyThumbnail()
            VStack(alignment: .leading, spacing: 0) {
                HStack(spacing: 5) {
                    Image(systemName: "checkmark").font(.system(size: 12, weight: .bold))
                    Text("Saved").face(.sansBold, 15).lineLimit(1).fixedSize()
                }
                .foregroundStyle(T.green)
                Text("\(store.learnedCount) learned").face(.sans, 14).foregroundStyle(T.muted).lineLimit(1).fixedSize()
            }
        }
        .padding(.leading, 18).padding(.trailing, 12).padding(.vertical, 6)
        .frame(maxWidth: .infinity, minHeight: 52, alignment: .leading)
        .background(Capsule().fill(T.card))
        .overlay(Capsule().strokeBorder(T.green, lineWidth: 1.5))
        .contentShape(Capsule())
    }
}

/// The saved copy as a small card: the 86 criteria, lit ones in their principle's colour.
private struct CopyThumbnail: View {
    @Environment(AppStore.self) private var store
    private static let step: CGFloat = 3.108

    var body: some View {
        ZStack(alignment: .topLeading) {
            ForEach(Array(WCAG.order.enumerated()), id: \.element) { i, num in
                let on = store.isLearned(num)
                let size: CGFloat = on ? 2.27 : 0.92
                Circle()
                    .fill(on ? WCAG.criterion(num).principle.tint.color : T.line2)
                    .frame(width: size, height: size)
                    .position(x: Self.step * (CGFloat(i % 8) + 0.5), y: Self.step * (CGFloat(i / 8) + 0.5))
            }
        }
        .frame(width: Self.step * 8, height: Self.step * 11)
        .frame(width: 31, height: 38.6)
        .background(RoundedRectangle(cornerRadius: 3.4).fill(T.card).shadow(color: Color(rgb: 0x3C2D14, opacity: 0.14), radius: 4, y: 2))
        .overlay(RoundedRectangle(cornerRadius: 3.4).strokeBorder(T.line2, lineWidth: 1))
        // The dots keep the map's order when the layout is mirrored.
        .environment(\.layoutDirection, .leftToRight)
        .accessibilityHidden(true)
    }
}

// MARK: - What happens after a tap

/// Saving a copy and bringing one back, from the tap to the last message. It belongs to the root view, so the
/// system's screens stay open when the phone is folded, opened or turned and the page under them is rebuilt.
@MainActor
@Observable
final class CopyFlow {
    var saving = false
    var choosing = false
    var asking = false
    var failed = false

    private(set) var document: CopyDocument?
    @ObservationIgnored private var wasSaved: (() -> Void)?
    /// A good copy, waiting for a yes: there is progress here already.
    private(set) var waiting: HandOver?
    private(set) var problem = (title: "", text: "")

    // MARK: Save a copy

    func save(from store: AppStore) {
        do {
            let made = try store.makeCopy()
            document = try CopyDocument(made.copy)
            wasSaved = made.wasSaved
            saving = true
        } catch {
            saveFailed()
        }
    }

    /// Called only when the save screen really saved or failed, not when it is cancelled.
    func saveEnded(_ result: Swift.Result<URL, Error>) {
        switch result {
        case .success: wasSaved?()
        case .failure: saveFailed()
        }
        document = nil
        wasSaved = nil
    }

    private func saveFailed() {
        problem = ("Couldn’t save a copy", "No copy was made. Your progress is still here.")
        failed = true
    }

    // MARK: Bring back

    func chose(_ result: Swift.Result<URL, Error>, for store: AppStore) {
        do { try bringBack(Self.read(result.get()), replacing: false, in: store) } catch { bringBackFailed(error) }
    }

    func replace(with copy: HandOver, in store: AppStore) {
        waiting = nil
        do { try bringBack(copy, replacing: true, in: store) } catch { bringBackFailed(error) }
    }

    func cancelReplace() { waiting = nil }

    /// Another app is coming to the front: this one's screens shouldn't stay over it.
    func close() {
        saving = false
        choosing = false
        asking = false
        waiting = nil
    }

    /// Reads a file the person picked, which may be outside the app's own folders.
    private static func read(_ url: URL) throws -> HandOver {
        let scoped = url.startAccessingSecurityScopedResource()
        defer { if scoped { url.stopAccessingSecurityScopedResource() } }
        return try HandOver(file: url)
    }

    private func bringBack(_ copy: HandOver, replacing: Bool, in store: AppStore) throws {
        guard try store.bringBack(copy, replacing: replacing) else {
            waiting = copy
            asking = true
            return
        }
        // Once the system's screen has gone, so the message is seen and VoiceOver isn't cut off.
        Task {
            try? await Task.sleep(for: .milliseconds(700))
            store.say("Your progress is back.")
        }
    }

    private func bringBackFailed(_ error: Error) {
        problem = ("Couldn’t bring it back", Self.words(for: error))
        failed = true
    }

    static func words(for error: Error) -> String {
        switch error as? HandOver.Problem {
        case .damaged, .unreadableState, .wrongCount: "This copy is damaged. Nothing here was changed."
        case .newerFormat: "This copy is from a newer version of the app. Update the app, then try again. Nothing here was changed."
        case .notKept: "The copy couldn’t be stored. What was here is still here."
        default: "There is no progress to read in this file. Nothing here was changed."
        }
    }
}

/// The system's save screen, file picker and alerts for `CopyFlow`.
struct CopyScreens: ViewModifier {
    @Bindable var flow: CopyFlow
    @Environment(AppStore.self) private var store
    @Environment(\.isFront) private var isFront

    func body(content: Content) -> some View {
        content
            .environment(flow)
            // Each on a view of its own: the save screen and the file picker can hide one another.
            .background {
                Color.clear.fileExporter(isPresented: $flow.saving, document: flow.document, contentType: .progressCopy,
                                         defaultFilename: HandOver.fileName) { flow.saveEnded($0) }
            }
            .background {
                Color.clear.fileImporter(isPresented: $flow.choosing, allowedContentTypes: [.progressCopy]) {
                    flow.chose($0, for: store)
                }
            }
            .alert("Replace what’s here?", isPresented: $flow.asking, presenting: flow.waiting) { copy in
                Button("Cancel", role: .cancel) { flow.cancelReplace() }
                Button("Replace", role: .destructive) { flow.replace(with: copy, in: store) }
            } message: { copy in
                Text("\(store.learnedCount) learned here. \(copy.manifest.learned) in your copy.")
            }
            .alert(flow.problem.title, isPresented: $flow.failed) {
                Button("OK") {}
            } message: {
                Text(flow.problem.text)
            }
            .onChange(of: isFront) { _, front in if !front { flow.close() } }
    }
}
