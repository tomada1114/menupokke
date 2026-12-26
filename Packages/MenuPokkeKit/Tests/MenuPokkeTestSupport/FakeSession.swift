import MenuPokkeCore
import Testing

/// Records the last requested set for contract and lifecycle tests.
@MainActor
public final class FakeSession: BarSession {
    public var current: Set<String> = []
    public var succeeds = true

    /// Constructs the instance without prompting for system access.
    public init() {
        // No system resources are acquired until the first request.
    }

    /// Releases any previous lease, including pending activation.
    public func restore() { current = [] }
    public func hide(_ ids: Set<String>, completion: @MainActor (Bool) -> Void) {
        current = ids; completion(succeeds && !ids.isEmpty)
    }
}

/// An empty request must be rejected synchronously without affecting the desktop.
@MainActor
public func checkSession(_ session: any BarSession) {
    session.restore()
    session.restore()
    var result = true
    session.hide([]) { result = $0 }
    #expect(!result)
}
