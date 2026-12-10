import SwiftUI
import ServiceManagement

final class AppDelegate: NSObject, NSApplicationDelegate {
    func applicationDidFinishLaunching(_ notification: Notification) {
        HoverMonitor.shared.start()
        if !Permissions.trusted { Permissions.request() }
        // Folders may have been moved while the app was closed, or while it ran.
        NSWorkspace.shared.notificationCenter.addObserver(
            forName: NSWorkspace.didActivateApplicationNotification, object: nil, queue: .main
        ) { note in
            let app = note.userInfo?[NSWorkspace.applicationUserInfoKey] as? NSRunningApplication
            if app?.bundleIdentifier == "com.apple.finder" { NoteStore.shared.refreshPathsFromBookmarks() }
        }
    }
}

@main
struct FolderNotesApp: App {
    @NSApplicationDelegateAdaptor(AppDelegate.self) var delegate

    var body: some Scene {
        Window("FolderNotes", id: "editor") {
            EditorView()
        }
        .windowResizability(.contentMinSize)

        MenuBarExtra("FolderNotes", systemImage: "text.bubble") {
            MenuContent()
        }
    }
}

struct MenuContent: View {
    @Environment(\.openWindow) private var openWindow
    @State private var paused = HoverMonitor.shared.paused
    @State private var atLogin = SMAppService.mainApp.status == .enabled

    var body: some View {
        Button("Edit Descriptions…") {
            openWindow(id: "editor")
            NSApp.activate(ignoringOtherApps: true)
        }
        .keyboardShortcut("e")
        Toggle("Pause Hover", isOn: $paused)
            .onChange(of: paused) { HoverMonitor.shared.paused = $0 }
        Toggle("Open at Login", isOn: $atLogin)
            .onChange(of: atLogin) { on in
                do { on ? try SMAppService.mainApp.register() : try SMAppService.mainApp.unregister() }
                catch { atLogin = SMAppService.mainApp.status == .enabled }
            }
        if !Permissions.trusted {
            Divider()
            Button("Grant Accessibility Access…") { Permissions.request(); Permissions.openSettings() }
        }
        Divider()
        Button("Quit FolderNotes") { NSApp.terminate(nil) }.keyboardShortcut("q")
    }
}
