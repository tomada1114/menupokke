/// Commands shared by both windows.
public enum PocketAction {
    /// Ask for Accessibility only after an explicit click.
    case grant
    /// Update automatic startup.
    case login(Bool)
    /// Forward the requested mouse button to the owner.
    case open(String, Bool)
    /// End the session and restore the menu bar.
    case quit
    /// Discover recently launched owners.
    case refresh
    /// Open the layout editor.
    case settings
    /// Pause or resume hiding.
    case toggle
}
