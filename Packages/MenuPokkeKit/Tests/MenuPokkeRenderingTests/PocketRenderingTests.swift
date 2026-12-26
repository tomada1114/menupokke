import AppKit
import MenuPokkeCore
import MenuPokkeTestSupport
import MenuPokkeUI
import SwiftUI
import Testing

@MainActor
@Suite(.enabled(if: ProcessInfo.processInfo.environment["PREVIEW_OUTPUT"] != nil))
struct PocketRenderingTests {
    @Test
    func `editor and tray`() throws {
        let directory = try #require(ProcessInfo.processInfo.environment["PREVIEW_OUTPUT"])
        let output = URL(filePath: directory, directoryHint: .isDirectory)
        let defaults = try #require(UserDefaults(suiteName: UUID().uuidString))
        let model = Pocket(session: FakeSession(), defaults: defaults)
        let apps: Set = [
            "com.apple.Safari",
            "com.apple.mail",
            "com.apple.Notes",
            "com.apple.Terminal",
        ]
        model.update(trusted: true, running: apps, found: apps)
        model.add("Work")
        model.move("com.apple.Safari", to: 0, before: nil)
        model.move("com.apple.mail", to: 1, before: nil)
        let editor = try render(
            PocketView(model: model, editing: true) { _ in Issue.record("Unexpected action") },
            named: "editor",
            to: output,
        )
        let tray = try render(
            PocketView(model: model, editing: false) { _ in Issue.record("Unexpected action") },
            named: "tray",
            to: output,
        )
        #expect(editor != tray)
    }

    /// NSViewRepresentable and ScrollView need a hosting view to draw AppKit content.
    private func render(_ view: some View, named name: String, to output: URL) throws -> [Data] {
        _ = NSApplication.shared
        let images = try [ColorScheme.light, .dark].map { scheme in
            let host = NSHostingView(
                rootView: view
                    .background(Color(nsColor: .windowBackgroundColor)).environment(
                        \.colorScheme,
                        scheme,
                    ),
            )
            let window = NSWindow(
                contentRect: NSRect(origin: .zero, size: host.fittingSize),
                styleMask: .borderless,
                backing: .buffered,
                defer: false,
            )
            let dark = scheme == .dark
            window.appearance = NSAppearance(named: dark ? .darkAqua : .aqua)
            window.contentView = host
            host.layoutSubtreeIfNeeded()
            let rep = try #require(host.bitmapImageRepForCachingDisplay(in: host.bounds))
            host.cacheDisplay(in: host.bounds, to: rep)
            let data = try #require(rep.representation(using: .png, properties: [:]))
            let suffix = dark ? "-dark.png" : "-light.png"
            try data.write(to: output.appending(path: name + suffix))
            return data
        }
        #expect(images.first != images.last)
        return images
    }
}
