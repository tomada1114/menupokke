import AppKit

/// A local build can lose its own status item when macOS applies the lease.
/// Keep the same control next to the remaining items on the primary screen.
@MainActor
final class TrayPanel: NSPanel {
    private static let inset: CGFloat = 6
    private static let diameter: CGFloat = 26
    private static let half: CGFloat = 0.5
    let icon = NSButton()

    init() {
        super.init(
            contentRect: .zero,
            styleMask: [.borderless, .nonactivatingPanel],
            backing: .buffered,
            defer: false,
        )
        level = NSWindow.Level(rawValue: NSWindow.Level.statusBar.rawValue + 1)
        collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .ignoresCycle]
        isOpaque = false
        hasShadow = false
        backgroundColor = .clear
        isReleasedWhenClosed = false
        hidesOnDeactivate = false
        icon.isBordered = false
        icon.imagePosition = .imageOnly
        icon.contentTintColor = .white
        icon.wantsLayer = true
        icon.layer?.backgroundColor = NSColor.darkGray.cgColor
        icon.layer?.cornerRadius = Self.diameter * Self.half
        contentView = icon
    }

    func place(before left: CGFloat) {
        guard let screen = NSScreen.screens.first, left > Self.diameter + Self.inset else {
            if isVisible { orderOut(nil) }
            return
        }
        let height = NSStatusBar.system.thickness
        let size = min(Self.diameter, height)
        let rect = NSRect(
            x: left - size - Self.inset,
            y: screen.frame.maxY - (height + size) * Self.half,
            width: size,
            height: size,
        )
        if frame != rect { setFrame(rect, display: true) }
        if !isVisible { orderFrontRegardless() }
    }
}
