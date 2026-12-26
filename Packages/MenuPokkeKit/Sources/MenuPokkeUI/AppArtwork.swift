import SwiftUI

struct AppArtwork {
    let image: NSImage
    let name: String

    @MainActor
    init(_ key: String) {
        let app = NSRunningApplication.runningApplications(withBundleIdentifier: key).first
        let url = NSWorkspace.shared.urlForApplication(withBundleIdentifier: key)
        name = app?.localizedName ?? url?.deletingPathExtension().lastPathComponent ?? key
        image = app?.icon ?? url.map { NSWorkspace.shared.icon(forFile: $0.path) } ?? NSWorkspace
            .shared.icon(for: .application)
    }
}
