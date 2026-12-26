import SwiftUI

struct IconControl: NSViewRepresentable {
    final class IconButton: NSButton {
        var open: ((Bool) -> Void)?

        override func rightMouseDown(with _: NSEvent) { open?(true) }
        @objc
        func invoke() { open?(NSApp.currentEvent?.modifierFlags.contains(.control) == true) }
    }

    let image: NSImage
    let name: String
    let open: (Bool) -> Void

    func makeNSView(context _: Context) -> IconButton {
        let button = IconButton()
        button.target = button
        button.action = #selector(IconButton.invoke)
        button.isBordered = false
        button.imagePosition = .imageOnly
        button.imageScaling = .scaleProportionallyUpOrDown
        return button
    }

    func updateNSView(_ button: IconButton, context _: Context) {
        button.image = image
        button.open = open
        button.setAccessibilityLabel(name)
    }
}
