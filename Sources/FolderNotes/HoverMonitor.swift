import AppKit
import ApplicationServices

/// Watches the mouse and asks Accessibility which Finder item is under it.
final class HoverMonitor {
    static let shared = HoverMonitor()

    var paused = false { didSet { if paused { tooltip.hide() } } }

    private let tooltip = TooltipPanel()
    private let systemWide = AXUIElementCreateSystemWide()
    private var timer: Timer?
    private var lastMouse = NSPoint(x: -1, y: -1)
    private var restingSince = Date()
    private var candidatePath: String?
    private let restDelay: TimeInterval = 0.45

    func start() {
        AXUIElementSetMessagingTimeout(systemWide, 0.25)
        timer = Timer.scheduledTimer(withTimeInterval: 0.12, repeats: true) { [weak self] _ in self?.tick() }
        RunLoop.main.add(timer!, forMode: .common)
    }

    private func tick() {
        guard !paused, AXIsProcessTrusted() else { tooltip.hide(); return }
        let mouse = NSEvent.mouseLocation

        if mouse != lastMouse {
            lastMouse = mouse
            restingSince = Date()
            // Keep the tooltip while the cursor stays on the same item.
            if let shown = tooltip.shownPath, folderPath(at: mouse) != shown { tooltip.hide() }
            return
        }
        guard Date().timeIntervalSince(restingSince) >= restDelay, tooltip.shownPath == nil else { return }
        // Only check once per rest.
        restingSince = .distantFuture

        guard let path = folderPath(at: mouse),
              let note = NoteStore.shared.note(for: URL(fileURLWithPath: path)) else { return }
        tooltip.show(title: note.name, text: note.text, path: path, at: mouse)
    }

    // MARK: Accessibility lookup

    func folderPath(at mouse: NSPoint) -> String? {
        guard let primary = NSScreen.screens.first else { return nil }
        let axPoint = CGPoint(x: mouse.x, y: primary.frame.maxY - mouse.y)
        var element: AXUIElement?
        guard AXUIElementCopyElementAtPosition(systemWide, Float(axPoint.x), Float(axPoint.y), &element) == .success,
              let hit = element else { return nil }

        var pid: pid_t = 0
        AXUIElementGetPid(hit, &pid)
        guard NSRunningApplication(processIdentifier: pid)?.bundleIdentifier == "com.apple.finder" else { return nil }

        guard let url = itemURL(from: hit) else { return nil }
        var isDir: ObjCBool = false
        guard FileManager.default.fileExists(atPath: url.path, isDirectory: &isDir), isDir.boolValue else { return nil }
        return NoteStore.key(url)
    }

    private func itemURL(from hit: AXUIElement) -> URL? {
        var current: AXUIElement? = hit
        var depth = 0
        while let el = current, depth < 6 {
            if let url = urlAttr(el) { return url }
            let role = string(el, kAXRoleAttribute)
            // List / column view: the row holds cells, one of which carries the URL.
            // Icon view: AXGroup > [AXImage, AXTextField(url)]. List view: AXRow > AXCell > AXTextField(url).
            let levels = role == kAXRowRole ? 2 : (role == kAXCellRole || role == kAXGroupRole) ? 1 : 0
            if levels > 0, let url = urlInChildren(el, levels: levels) { return url }
            if role == kAXWindowRole || role == kAXOutlineRole || role == kAXListRole
                || role == kAXScrollAreaRole || role == kAXBrowserRole { break }
            current = parent(el)
            depth += 1
        }
        return nil
    }

    private func urlInChildren(_ el: AXUIElement, levels: Int) -> URL? {
        guard levels > 0, let kids = children(el) else { return nil }
        for k in kids.prefix(12) {
            if let url = urlAttr(k) { return url }
        }
        for k in kids.prefix(12) {
            if let url = urlInChildren(k, levels: levels - 1) { return url }
        }
        return nil
    }

    private func urlAttr(_ el: AXUIElement) -> URL? {
        var value: AnyObject?
        guard AXUIElementCopyAttributeValue(el, kAXURLAttribute as CFString, &value) == .success, let v = value else { return nil }
        // Finder hands out file reference URLs (file:///.file/id=...); turn them into path URLs.
        var url: URL?
        if let u = v as? URL { url = u } else if let s = v as? String { url = URL(string: s) }
        guard let u = url, u.isFileURL else { return nil }
        return (u as NSURL).filePathURL ?? u
    }

    private func string(_ el: AXUIElement, _ attr: String) -> String? {
        var value: AnyObject?
        AXUIElementCopyAttributeValue(el, attr as CFString, &value)
        return value as? String
    }

    private func parent(_ el: AXUIElement) -> AXUIElement? {
        var value: AnyObject?
        guard AXUIElementCopyAttributeValue(el, kAXParentAttribute as CFString, &value) == .success,
              let v = value, CFGetTypeID(v) == AXUIElementGetTypeID() else { return nil }
        return (v as! AXUIElement)
    }

    private func children(_ el: AXUIElement) -> [AXUIElement]? {
        var value: AnyObject?
        guard AXUIElementCopyAttributeValue(el, kAXChildrenAttribute as CFString, &value) == .success else { return nil }
        return value as? [AXUIElement]
    }
}
