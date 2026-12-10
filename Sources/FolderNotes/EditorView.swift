import SwiftUI
import UniformTypeIdentifiers

struct EditorView: View {
    @ObservedObject var store = NoteStore.shared
    @State private var folder: URL?
    @State private var draft = ""
    @State private var dropTargeted = false
    @State private var search = ""
    @State private var trusted = Permissions.trusted
    @FocusState private var editingDescription: Bool
    private let poll = Timer.publish(every: 1.5, on: .main, in: .common).autoconnect()

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            if !trusted { permissionBanner }
            dropZone
            if let folder { editor(for: folder) }
            Divider()
            list
        }
        .padding(18)
        .frame(minWidth: 460, minHeight: 560)
        .onReceive(poll) { _ in trusted = Permissions.trusted }
    }

    private var permissionBanner: some View {
        HStack(alignment: .top, spacing: 10) {
            Image(systemName: "hand.raised.fill").foregroundStyle(.orange)
            VStack(alignment: .leading, spacing: 6) {
                Text("Hover needs Accessibility access").bold()
                Text("FolderNotes reads which Finder item is under the mouse. Turn it on in System Settings > Privacy & Security > Accessibility.")
                    .font(.callout).foregroundStyle(.secondary)
                Button("Open Settings") { Permissions.request(); Permissions.openSettings() }
            }
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.orange.opacity(0.1), in: RoundedRectangle(cornerRadius: 10))
    }

    private var dropZone: some View {
        VStack(spacing: 8) {
            Image(systemName: folder == nil ? "folder.badge.plus" : "folder.fill")
                .font(.system(size: 34))
                .foregroundStyle(dropTargeted ? Color.accentColor : .secondary)
            Text(folder?.lastPathComponent ?? "Drop a folder here")
                .font(.headline)
            if let folder {
                Text(folder.deletingLastPathComponent().path)
                    .font(.caption).foregroundStyle(.secondary).lineLimit(1).truncationMode(.middle)
            }
            Button("Choose Folder…", action: chooseFolder).buttonStyle(.link)
        }
        .frame(maxWidth: .infinity, minHeight: 130)
        .background(
            RoundedRectangle(cornerRadius: 12)
                .strokeBorder(style: StrokeStyle(lineWidth: 2, dash: [7]))
                .foregroundStyle(dropTargeted ? Color.accentColor : Color.secondary.opacity(0.5))
        )
        .contentShape(Rectangle())
        .onDrop(of: [.fileURL], isTargeted: $dropTargeted) { providers in
            guard let p = providers.first else { return false }
            _ = p.loadObject(ofClass: URL.self) { url, _ in
                guard let url else { return }
                var isDir: ObjCBool = false
                guard FileManager.default.fileExists(atPath: url.path, isDirectory: &isDir), isDir.boolValue else { return }
                DispatchQueue.main.async { select(url) }
            }
            return true
        }
    }

    private func editor(for url: URL) -> some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("Description").font(.subheadline).foregroundStyle(.secondary)
            TextEditor(text: $draft)
                .focused($editingDescription)
                .font(.body)
                .frame(height: 90)
                .scrollContentBackground(.hidden)
                .padding(6)
                .background(Color(nsColor: .textBackgroundColor), in: RoundedRectangle(cornerRadius: 8))
                .overlay(RoundedRectangle(cornerRadius: 8).strokeBorder(.separator))
            HStack {
                Button("Cancel") { folder = nil; draft = "" }
                Spacer()
                Button("Save") {
                    store.set(draft, for: url)
                    folder = nil; draft = ""
                }
                .keyboardShortcut(.return, modifiers: .command)
                .buttonStyle(.borderedProminent)
            }
        }
    }

    private var filtered: [Note] {
        guard !search.isEmpty else { return store.notes }
        return store.notes.filter {
            $0.name.localizedCaseInsensitiveContains(search) || $0.text.localizedCaseInsensitiveContains(search)
        }
    }

    private var list: some View {
        VStack(alignment: .leading, spacing: 8) {
            HStack {
                Text("Described folders (\(store.notes.count))").font(.headline)
                Spacer()
                TextField("Search", text: $search).textFieldStyle(.roundedBorder).frame(width: 170)
            }
            if store.notes.isEmpty {
                Text("Nothing yet. Drop a folder above to add one.")
                    .foregroundStyle(.secondary).frame(maxWidth: .infinity, maxHeight: .infinity)
            } else {
                List(filtered) { note in
                    HStack(alignment: .top) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(note.name).bold()
                            Text(note.text).font(.callout).lineLimit(2)
                            Text(note.path).font(.caption2).foregroundStyle(.secondary)
                                .lineLimit(1).truncationMode(.middle)
                        }
                        Spacer()
                        Button { select(note.url) } label: { Image(systemName: "pencil") }
                            .buttonStyle(.borderless).help("Edit")
                        Button { NSWorkspace.shared.activateFileViewerSelecting([note.url]) } label: {
                            Image(systemName: "magnifyingglass")
                        }.buttonStyle(.borderless).help("Reveal in Finder")
                        Button(role: .destructive) { store.delete(note) } label: { Image(systemName: "trash") }
                            .buttonStyle(.borderless).help("Delete")
                    }
                    .padding(.vertical, 3)
                }
                .listStyle(.inset)
            }
        }
    }

    private func select(_ url: URL) {
        folder = url
        draft = store.note(for: url)?.text ?? ""
        NSApp.activate(ignoringOtherApps: true)
        DispatchQueue.main.async { editingDescription = true }
    }

    private func chooseFolder() {
        let panel = NSOpenPanel()
        panel.canChooseDirectories = true
        panel.canChooseFiles = false
        panel.allowsMultipleSelection = false
        if panel.runModal() == .OK, let url = panel.url { select(url) }
    }
}
