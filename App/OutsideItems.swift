import AppKit

/// A returned app stays outside the pocket even when MenuBarAgent omits its button.
@MainActor
final class OutsideItems: NSObject {
    private var panels: [String: TrayPanel] = [:]
    private var activate: ((String, Bool) -> Void)?

    func clear() {
        for panel in panels.values { panel.orderOut(nil) }
        panels.removeAll()
    }

    func update(_ keys: [String], before edge: CGFloat, open: @escaping (String, Bool) -> Void) {
        activate = open
        for key in Set(panels.keys).subtracting(keys) {
            panels.removeValue(forKey: key)?.orderOut(nil)
        }
        var left = edge
        for key in keys {
            guard let app = NSRunningApplication.runningApplications(withBundleIdentifier: key)
                .first
            else {
                continue
            }
            let panel = panels[key] ?? TrayPanel()
            panels[key] = panel
            let button = panel.icon
            button.identifier = NSUserInterfaceItemIdentifier(key)
            button.target = self
            button.action = #selector(pressed)
            button.sendAction(on: [.leftMouseUp, .rightMouseUp])
            button.toolTip = app.localizedName ?? key
            button.setAccessibilityLabel(app.localizedName ?? key)
            button.contentTintColor = nil
            button.imageScaling = .scaleProportionallyDown
            button.image = app.icon ?? NSImage(
                systemSymbolName: "app",
                accessibilityDescription: key,
            )
            panel.place(before: left)
            left = panel.isVisible ? panel.frame.minX : 0
        }
    }

    @objc
    private func pressed(_ sender: NSButton) {
        guard let key = sender.identifier?.rawValue else {
            return
        }
        activate?(key, NSApp.currentEvent?.type == .rightMouseUp)
    }
}
