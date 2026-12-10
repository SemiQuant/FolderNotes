import AppKit
import SwiftUI

struct TooltipView: View {
    let title: String
    let text: String

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            Label(title, systemImage: "folder.fill")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(.secondary)
            Text(text)
                .font(.system(size: 13))
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 9)
        .background(.regularMaterial, in: RoundedRectangle(cornerRadius: 10))
        .overlay(RoundedRectangle(cornerRadius: 10).strokeBorder(.separator, lineWidth: 0.5))
    }
}

final class TooltipPanel {
    private let panel: NSPanel
    private let host = NSHostingView(rootView: TooltipView(title: "", text: ""))
    private(set) var shownPath: String?

    init() {
        panel = NSPanel(contentRect: .zero, styleMask: [.borderless, .nonactivatingPanel],
                        backing: .buffered, defer: true)
        panel.isOpaque = false
        panel.backgroundColor = .clear
        panel.hasShadow = true
        panel.level = .statusBar
        panel.ignoresMouseEvents = true
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
        // Size the panel ourselves; otherwise SwiftUI resizes the window after it is placed
        // and the card drifts away from the cursor.
        host.sizingOptions = []
        panel.contentView = host
    }

    func show(title: String, text: String, path: String, at mouse: NSPoint) {
        host.rootView = TooltipView(title: title, text: text)
        let measurer = NSHostingController(rootView: host.rootView)
        var fit = measurer.sizeThatFits(in: CGSize(width: CGFloat.infinity, height: CGFloat.infinity))
        if fit.width > 340 { fit = measurer.sizeThatFits(in: CGSize(width: 340, height: CGFloat.infinity)) }
        let size = CGSize(width: ceil(fit.width), height: ceil(fit.height))
        var origin = NSPoint(x: mouse.x + 14, y: mouse.y - 18 - size.height)
        if let screen = NSScreen.screens.first(where: { NSMouseInRect(mouse, $0.frame, false) }) {
            let vf = screen.visibleFrame
            if origin.x + size.width > vf.maxX { origin.x = mouse.x - 14 - size.width }
            if origin.y < vf.minY { origin.y = mouse.y + 18 }
            origin.x = max(vf.minX, origin.x)
        }
        panel.setFrame(NSRect(origin: origin, size: size), display: true)
        panel.orderFrontRegardless()
        shownPath = path
    }

    func hide() {
        guard shownPath != nil else { return }
        panel.orderOut(nil)
        shownPath = nil
    }
}
