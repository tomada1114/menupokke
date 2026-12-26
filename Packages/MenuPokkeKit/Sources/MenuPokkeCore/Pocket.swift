import Foundation
import Observation

struct Layout: Codable {
    struct Section: Codable {
        var title: String
        var items: [String] = []
    }

    var version = 1
    var groups = [Section(title: "")]
    var hover = false

    mutating func add(_ title: String) {
        guard !title.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return
        }
        groups.append(Section(title: title))
    }

    mutating func remove(_ index: Int) {
        guard index > 0, groups.indices.contains(index) else {
            return
        }
        let moved = groups.remove(at: index)
        groups[0].items += moved.items
    }

    mutating func move(_ key: String, to index: Int?, before anchor: String?) {
        guard key != anchor, index.map(groups.indices.contains) ?? true else {
            return
        }
        for offset in groups.indices { groups[offset].items.removeAll { $0 == key } }
        guard let index else {
            return
        }
        let position = anchor.flatMap { groups[index].items.firstIndex(of: $0) } ?? groups[index]
            .items.count
        groups[index].items.insert(key, at: position)
    }

    func hidden(running: Set<String>) -> Set<String> {
        running.intersection(groups.flatMap(\.items))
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

    package var visible: [String] { known.subtracting(layout.groups.flatMap(\.items)).sorted() }
    /// Active owners eligible for automatic storage.
    public var tucked: Set<String> { layout.hidden(running: running) }

    /// Opt-in hover preference shared with the status item.
    public var hover: Bool {
        get { layout.hover }
        set { layout.hover = newValue; save() }
    }

    /// Ordered group positions including the permanent pocket.
    public var sections: Range<Int> { layout.groups.indices }

    /// Loads the saved order without applying it before authorization.
    public init(session: any BarSession, defaults: UserDefaults = .standard) {
        self.session = session
        self.defaults = defaults
        layout = Layout()
        if let data = defaults.data(forKey: Self.key) {
            let decoded = try? JSONDecoder().decode(Layout.self, from: data)
            if let saved = decoded, saved.version == 1, !saved.groups.isEmpty {
                layout = saved
            } else { invalid = true }
        }
    }

    package func title(_ index: Int) -> String { index == 0 ? String(localized: Words.pocket) :
        layout.groups[index].title
    }

    /// Returns the saved order even while an owner is offline.
    public func items(_ index: Int) -> [String] { layout.groups[index].items }
    /// Reconciles the current desktop with the saved order.
    public func update(
        trusted: Bool,
        running: Set<String>,
        found: Set<String>,
        refresh: Bool = false,
    ) {
        self.trusted = trusted
        self.running = running
        known = known.union(found).intersection(running)
        apply(refresh: refresh)
    }

    package func add(_ name: String) { layout.add(name); save() }
    package func remove(_ index: Int) { layout.remove(index); save() }
    package func move(_ key: String, to index: Int?, before anchor: String?) {
        guard known.contains(key) || layout.groups.contains(where: { $0.items.contains(key) })
        else {
            return
        }
        layout.move(key, to: index, before: anchor)
        save()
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
        let target: Set<String> = paused || !trusted || invalid ? [] : tucked
        guard refresh || target != active else {
            return
        }
        generation += 1
        let token = generation
        active = target
        guard !target.isEmpty else { session.restore()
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
