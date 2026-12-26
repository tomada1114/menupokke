import Foundation
import Observation

struct Layout: Codable {
    static let currentVersion = 2
    var version = Self.currentVersion
    var items: [String] = []
    var outside: Set<String> = []
    var hover = false

    func hidden(running: Set<String>) -> Set<String> { running.intersection(items) }

    mutating func move(_ key: String, stored: Bool, before anchor: String?) {
        guard key != anchor else {
            return
        }
        items.removeAll { $0 == key }
        if stored {
            outside.remove(key)
            let position = anchor.flatMap { items.firstIndex(of: $0) } ?? items.count
            items.insert(key, at: position)
        } else {
            outside.insert(key)
        }
    }
}

private struct LegacyLayout: Decodable {
    struct Section: Decodable {
        let items: [String]
    }

    let version: Int
    let groups: [Section]
    let hover: Bool

    var flattened: Layout {
        var seen: Set<String> = []
        let unique = groups.flatMap(\.items).filter { seen.insert($0).inserted }
        return Layout(items: unique, hover: hover)
    }
}

/// The native session owns transient visibility and never edits system preferences.
@MainActor
public protocol BarSession: AnyObject, Sendable {
    func restore()
    func hide(_ ids: Set<String>, completion: @escaping @MainActor (Bool) -> Void)
}

/// Keeps the saved arrangement independent of the processes currently running.
@Observable
@MainActor
public final class Pocket {
    private static let key = "pokke.layout.v1"

    private let session: any BarSession
    private let defaults: UserDefaults
    private var layout: Layout
    private var active: Set<String> = []
    private var generation = 0
    private var selected: String?
    package private(set) var running: Set<String> = []
    package private(set) var known: Set<String> = []
    /// True while the original bar is in use.
    public private(set) var paused = false
    package private(set) var failed = false
    package private(set) var invalid = false
    /// Whether this system supports discovery with its current grant.
    public private(set) var trusted = false
    package var login = false
    package var loginError = false
    /// Reflects registration so the UI never advertises an unavailable shortcut.
    public var shortcut = true

    package var visible: [String] { known.subtracting(layout.items).sorted() }
    /// Active owners eligible for automatic storage.
    public var tucked: Set<String> { layout.hidden(running: running) }

    /// Opt-in hover preference shared with the status item.
    public var hover: Bool {
        get { layout.hover }
        set { layout.hover = newValue; save() }
    }

    /// Saved order includes apps that will launch later.
    public var items: [String] { layout.items }

    /// Loads the saved order without applying it before authorization.
    public init(session: any BarSession, defaults: UserDefaults = .standard) {
        self.session = session
        self.defaults = defaults
        layout = Layout()
        if let data = defaults.data(forKey: Self.key) {
            let decoder = JSONDecoder()
            let decoded = try? decoder.decode(Layout.self, from: data)
            let previous = try? decoder.decode(LegacyLayout.self, from: data)
            if let saved = decoded, saved.version == Layout.currentVersion {
                layout = saved
            } else if let previous, previous.version == 1, !previous.groups.isEmpty {
                layout = previous.flattened
                save()
            } else {
                invalid = true
            }
        }
    }

    /// Only explicitly removed owners missing from a valid menu bar scan need a substitute.
    public func replacements(displayed: Set<String>) -> [String] {
        guard trusted, !paused, !tucked.isEmpty else {
            return []
        }
        let missing = layout.outside.intersection(running).subtracting(displayed)
        return missing.subtracting(tucked).sorted()
    }

    /// Reconciles the current desktop with the saved order.
    public func update(
        trusted: Bool,
        running: Set<String>,
        found: Set<String>,
        refresh: Bool = false,
    ) {
        self.trusted = trusted
        self.running = running
        known = known.union(found).union(layout.outside).intersection(running)
        apply(refresh: refresh)
    }

    package func move(_ key: String, stored: Bool, before anchor: String?) {
        guard known.contains(key) || items.contains(key) else {
            return
        }
        layout.move(key, stored: stored, before: anchor)
        save()
    }

    /// Exempt only the requested owner until the interaction ends.
    public func select(_ key: String?) {
        selected = key
        apply(refresh: false)
    }

    /// Recover when macOS stops enforcing a successful request.
    public func reconcile(displayed: Set<String>) {
        guard !active.isEmpty, active.isSubset(of: displayed) else {
            return
        }
        apply(refresh: true)
    }

    /// Restores or reapplies the plan without discarding it.
    public func pause(_ value: Bool) {
        paused = value
        failed = false
        apply(refresh: true)
    }

    private func save() {
        guard !invalid, let data = try? JSONEncoder().encode(layout) else {
            return
        }
        defaults.set(data, forKey: Self.key)
        apply(refresh: false)
    }

    private func apply(refresh: Bool) {
        var target: Set<String> = paused || !trusted || invalid ? [] : tucked
        if let selected { target.remove(selected) }
        guard refresh || target != active else {
            return
        }
        generation += 1
        let token = generation
        active = target
        guard !target.isEmpty else {
            session.restore()
            return
        }
        session.hide(target) { [weak self] success in
            guard let self, token == generation, !success else {
                return
            }
            pause(true)
            failed = true
        }
    }
}
