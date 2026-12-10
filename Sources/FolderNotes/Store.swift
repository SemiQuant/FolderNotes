import Foundation

struct Note: Codable, Identifiable, Equatable {
    var id = UUID()
    var path: String
    var text: String
    var bookmark: Data?

    var url: URL { URL(fileURLWithPath: path) }
    var name: String { url.lastPathComponent }
}

final class NoteStore: ObservableObject {
    static let shared = NoteStore()

    @Published private(set) var notes: [Note] = []
    private var byPath: [String: Note] = [:]

    private let fileURL: URL = {
        let dir = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("FolderNotes", isDirectory: true)
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("notes.json")
    }()

    private init() {
        load()
        refreshPathsFromBookmarks()
    }

    static func key(_ url: URL) -> String {
        url.standardizedFileURL.resolvingSymlinksInPath().path
    }

    func note(for url: URL) -> Note? {
        byPath[Self.key(url)]
    }

    func set(_ text: String, for url: URL) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        let key = Self.key(url)
        if trimmed.isEmpty {
            notes.removeAll { $0.path == key }
        } else if let i = notes.firstIndex(where: { $0.path == key }) {
            notes[i].text = trimmed
        } else {
            let bm = try? url.bookmarkData(options: [], includingResourceValuesForKeys: nil, relativeTo: nil)
            notes.append(Note(path: key, text: trimmed, bookmark: bm))
        }
        commit()
    }

    func delete(_ note: Note) {
        notes.removeAll { $0.id == note.id }
        commit()
    }

    /// Follow bookmarks so renamed or moved folders keep their notes.
    func refreshPathsFromBookmarks() {
        var changed = false
        for i in notes.indices {
            guard let bm = notes[i].bookmark else { continue }
            var stale = false
            guard let resolved = try? URL(resolvingBookmarkData: bm, options: [.withoutUI, .withoutMounting],
                                          relativeTo: nil, bookmarkDataIsStale: &stale) else { continue }
            let key = Self.key(resolved)
            if key != notes[i].path {
                notes[i].path = key
                changed = true
            }
            if stale, let fresh = try? resolved.bookmarkData() {
                notes[i].bookmark = fresh
                changed = true
            }
        }
        if changed { commit() } else { reindex() }
    }

    private func reindex() {
        byPath = Dictionary(notes.map { ($0.path, $0) }, uniquingKeysWith: { a, _ in a })
    }

    private func commit() {
        notes.sort { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }
        reindex()
        if let data = try? JSONEncoder().encode(notes) {
            try? data.write(to: fileURL, options: .atomic)
        }
    }

    private func load() {
        guard let data = try? Data(contentsOf: fileURL),
              let decoded = try? JSONDecoder().decode([Note].self, from: data) else { return }
        notes = decoded
        reindex()
    }
}
