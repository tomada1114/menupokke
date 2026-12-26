import AppKit
import MenuPokkeCore
import PokkeNative
import ServiceManagement

/// Owns the OS lease and cancels it on timeout or termination.
@MainActor
public final class Desktop: BarSession {
    private static let version = 27
    private static let limit = 3
    private let native = PokkeSession()
    private var timeout: Task<Void, Never>?

    /// Constructs the instance without prompting for system access.
    public init() {
        // No system resources are acquired until the first request.
    }

    /// Releases any previous lease, including pending activation.
    public func restore() { timeout?.cancel(); native.restore() }
    public func hide(_ ids: Set<String>, completion: @escaping @MainActor (Bool) -> Void) {
        restore()
        guard !ids.isEmpty, native.hide(Array(ids), completion: { [weak self] success in
            self?.timeout?.cancel()
            completion(success)
        }) else { completion(false)
            return
        }
        timeout = Task {
            try? await Task.sleep(for: .seconds(Self.limit))
            guard !Task.isCancelled else {
                return
            }
            completion(false)
        }
    }

    /// Resolves current owners independently of the persisted assignments.
    public func displayedOwners() -> Set<String> {
        Set(
            MPItemPIDs()
                .compactMap { owner in
                    NSRunningApplication(processIdentifier: owner.int32Value)?.bundleIdentifier
                },
        )
    }

    /// A negative edge means the native tray is already visible.
    public func fallbackAnchor() -> CGFloat { MPAnchor() }

    /// Asks macOS to show its own Accessibility prompt.
    public func request() {
        let options = ["AXTrustedCheckOptionPrompt": true] as CFDictionary
        AXIsProcessTrustedWithOptions(options)
    }

    /// Refreshes owner identifiers and permission state from the current desktop.
    public func scan(_ model: Pocket, refresh: Bool) {
        let trusted = AXIsProcessTrusted() && ProcessInfo.processInfo.operatingSystemVersion
            .majorVersion == Self.version
        let apps = NSWorkspace.shared.runningApplications
        let running = Set(apps.compactMap(\.bundleIdentifier))
        let owners = Set(trusted ? MPItemPIDs().map(\.int32Value) : [])
        let found = Set(
            apps.filter { owners.contains($0.processIdentifier) }
                .compactMap(\.bundleIdentifier)
                .filter { identifier in
                    !identifier.hasPrefix("com.apple.") && identifier != Bundle.main
                        .bundleIdentifier
                },
        )
        model.login = SMAppService.mainApp.status == .enabled
        model.update(trusted: trusted, running: running, found: found, refresh: refresh)
    }

    /// Updates the main app login item and reports approval requirements.
    public func login(_ enabled: Bool, model: Pocket) {
        do {
            if enabled {
                try SMAppService.mainApp.register()
            } else {
                try SMAppService.mainApp.unregister()
            }
            model.login = SMAppService.mainApp.status == .enabled
            model.loginError = model.login != enabled
        } catch { model.loginError = true }
    }

    /// If macOS suppresses the original status item, request a normal app reopen.
    public func activate(_ key: String) {
        guard let app = NSRunningApplication.runningApplications(withBundleIdentifier: key).first,
              let url = app.bundleURL
        else {
            return
        }
        NSWorkspace.shared.openApplication(at: url, configuration: NSWorkspace.OpenConfiguration())
    }

    /// Requests the native action for the first matching icon.
    public func open(_ key: String, secondary: Bool) {
        guard let app = NSRunningApplication.runningApplications(withBundleIdentifier: key).first
        else {
            return
        }
        MPOpen(app.processIdentifier, secondary)
    }

    /// Reserves the shortcut only when no other app owns it.
    public func install(_ action: @escaping @MainActor () -> Void) -> Bool { MPShortcut { action() }
    }

    /// Detaches both global resources before process exit.
    public func stop() { MPStopShortcut(); restore() }
}
