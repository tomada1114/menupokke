import MenuPokkeCore
import MenuPokkePlatform
import MenuPokkeUI
import SwiftUI

@MainActor
final class Agent: NSObject, NSApplicationDelegate {
    private enum Timing {
        static let poll = 4
        static let reveal = 30
        static let settle = 500
        static let hover = 240
    }

    private let desktop = Desktop()
    private lazy var model = Pocket(session: desktop)
    private let status = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
    private let spare = TrayPanel()
    private let popover = NSPopover()
    private var panel: NSWindow?
    private var timer: Task<Void, Never>?
    private var pending: Task<Void, Never>?
    private var hovering: Task<Void, Never>?
    private let outside = OutsideItems()

    func applicationDidFinishLaunching(_: Notification) {
        guard let button = status.button else {
            return
        }
        configure(button)
        configure(spare.icon)
        start()
    }

    private func configure(_ button: NSButton) {
        button.image = NSImage(
            systemSymbolName: "tray.full.fill",
            accessibilityDescription: "MenuPokke",
        )
        button.toolTip = "MenuPokke"
        button.target = self
        button.action = #selector(toggle)
        button.sendAction(on: [.leftMouseUp, .rightMouseUp])
        button.addTrackingArea(NSTrackingArea(
            rect: .zero,
            options: [.activeAlways, .inVisibleRect, .mouseEnteredAndExited],
            owner: self,
        ))
    }

    private func start() {
        popover.behavior = .transient
        popover.contentViewController = NSHostingController(rootView: view(false))
        guard !CommandLine.arguments.contains("--ui-test") else {
            return
        }
        model.shortcut = desktop.install { [weak self] in self?.toggle() }
        desktop.scan(model, refresh: false)
        let center = NSWorkspace.shared.notificationCenter
        for event in [
            NSWorkspace.didLaunchApplicationNotification,
            NSWorkspace.didTerminateApplicationNotification,
            NSWorkspace.didWakeNotification,
        ] {
            center.addObserver(self, selector: #selector(changed), name: event, object: nil)
        }
        NotificationCenter.default.addObserver(
            self,
            selector: #selector(changed),
            name: NSApplication.didChangeScreenParametersNotification,
            object: nil,
        )
        timer = Task { [weak self] in
            while !Task.isCancelled {
                try? await Task.sleep(for: .seconds(Timing.poll))
                guard let self, !Task.isCancelled else {
                    return
                }
                syncTray()
                if !model.trusted || panel?.isVisible == true || !AXIsProcessTrusted() {
                    desktop.scan(model, refresh: false)
                }
            }
        }
        if model.items.isEmpty { settings() }
    }

    func applicationShouldHandleReopen(
        _: NSApplication,
        hasVisibleWindows _: Bool,
    ) -> Bool {
        settings()
        return true
    }

    func applicationWillTerminate(_: Notification) {
        timer?.cancel()
        pending?.cancel()
        hovering?.cancel()
        NSWorkspace.shared.notificationCenter.removeObserver(self)

        desktop.stop()
    }

    @objc
    private func changed() {
        desktop.scan(model, refresh: !model.tucked.isEmpty)
    }

    @objc(mouseEntered:)
    private func mouseEntered(with _: NSEvent) {
        guard model.hover else {
            return
        }
        hovering = Task {
            try? await Task.sleep(for: .milliseconds(Timing.hover))
            if !Task.isCancelled, !popover.isShown { toggle() }
        }
    }

    @objc(mouseExited:)
    private func mouseExited(with _: NSEvent) { hovering?.cancel() }

    @objc
    private func toggle() {
        hovering?.cancel()
        if NSApp.currentEvent?.type == .rightMouseUp {
            settings()
        } else if popover.isShown {
            popover.performClose(nil)
        } else if let button = spare.isVisible ? spare.icon : status.button {
            popover.animates = !NSWorkspace.shared.accessibilityDisplayShouldReduceMotion
            popover.show(relativeTo: button.bounds, of: button, preferredEdge: .minY)
        }
    }

    private func syncTray() {
        let needed = model.trusted && !model.paused && !model.tucked.isEmpty
        let edge = needed ? desktop.fallbackAnchor() : 0
        spare.place(before: edge)
        let left = spare.isVisible ? spare.frame.minX : abs(edge)
        let displayed = needed ? desktop.displayedOwners() : []
        model.reconcile(displayed: displayed)
        let keys = needed && left > 0 ? model.replacements(displayed: displayed) : []
        outside.update(keys, before: left) { [weak self] key, secondary in
            self?.reveal(key, secondary: secondary)
        }
    }

    private func view(_ editing: Bool) -> PocketView {
        PocketView(model: model, editing: editing) { [weak self] in self?.perform($0) }
    }

    private func settings() {
        popover.performClose(nil)
        desktop.scan(model, refresh: false)
        if panel == nil {
            let window = NSWindow(contentViewController: NSHostingController(rootView: view(true)))
            window.title = "MenuPokke"
            window.styleMask = [.titled, .closable, .miniaturizable]
            window.isReleasedWhenClosed = false
            window.center()
            panel = window
        }
        NSApp.activate(ignoringOtherApps: true)
        panel?.makeKeyAndOrderFront(nil)
    }

    private func perform(_ action: PocketAction) {
        switch action {
        case .grant:
            desktop.request()

        case .settings:
            settings()

        case .quit:
            NSApp.terminate(nil)

        case .refresh:
            changed()

        case let .login(value):
            desktop.login(value, model: model)

        case let .open(key, secondary):
            reveal(key, secondary: secondary)
        }
    }

    private func reveal(_ key: String, secondary: Bool) {
        popover.performClose(nil)
        pending?.cancel()
        model.select(key)
        pending = Task {
            try? await Task.sleep(for: .milliseconds(Timing.settle))
            guard !Task.isCancelled else {
                return
            }
            if desktop.displayedOwners().contains(key) {
                desktop.open(key, secondary: secondary)
            } else {
                desktop.activate(key)
            }
            try? await Task.sleep(for: .seconds(Timing.reveal))
            if !Task.isCancelled {
                model.select(nil)
            }
        }
    }
}
