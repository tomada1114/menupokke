import Foundation

package enum Words {
    package static var settings: LocalizedStringResource { LocalizedStringResource(
        "pokke.settings",
        defaultValue: "Settings",
        bundle: .module,
    ) }
    package static var pocket: LocalizedStringResource { LocalizedStringResource(
        "pokke.pocket",
        defaultValue: "Pocket",
        bundle: .module,
    ) }
    package static var visible: LocalizedStringResource { LocalizedStringResource(
        "pokke.visible",
        defaultValue: "Menu Bar",
        bundle: .module,
    ) }
    package static var quit: LocalizedStringResource { LocalizedStringResource(
        "pokke.quit",
        defaultValue: "Quit MenuPokke",
        bundle: .module,
    ) }
    package static var restore: LocalizedStringResource { LocalizedStringResource(
        "pokke.restore",
        defaultValue: "Show All",
        bundle: .module,
    ) }
    package static var resume: LocalizedStringResource { LocalizedStringResource(
        "pokke.resume",
        defaultValue: "Resume",
        bundle: .module,
    ) }
    package static var grant: LocalizedStringResource { LocalizedStringResource(
        "pokke.grant",
        defaultValue: "Allow Accessibility",
        bundle: .module,
    ) }
    package static var access: LocalizedStringResource { LocalizedStringResource(
        "pokke.access",
        defaultValue: "Allow MenuPokke in System Settings → Privacy & Security → Accessibility to find icons.",
        bundle: .module,
    ) }
    package static var hint: LocalizedStringResource { LocalizedStringResource(
        "pokke.hint",
        defaultValue: "Drag apps between groups or click + to tuck them away.",
        bundle: .module,
    ) }
    package static var warning: LocalizedStringResource { LocalizedStringResource(
        "pokke.warning",
        defaultValue: "macOS 27 may also hide Now Playing or User Switching. Show All restores them.",
        bundle: .module,
    ) }
    package static var empty: LocalizedStringResource { LocalizedStringResource(
        "pokke.empty",
        defaultValue: "Choose apps in Settings",
        bundle: .module,
    ) }
    package static var add: LocalizedStringResource { LocalizedStringResource(
        "pokke.add",
        defaultValue: "Add Group",
        bundle: .module,
    ) }
    package static var remove: LocalizedStringResource { LocalizedStringResource(
        "pokke.remove",
        defaultValue: "Remove Group",
        bundle: .module,
    ) }
    package static var group: LocalizedStringResource { LocalizedStringResource(
        "pokke.group",
        defaultValue: "Group name",
        bundle: .module,
    ) }
    package static var refresh: LocalizedStringResource { LocalizedStringResource(
        "pokke.refresh",
        defaultValue: "Refresh",
        bundle: .module,
    ) }
    package static var hover: LocalizedStringResource { LocalizedStringResource(
        "pokke.hover",
        defaultValue: "Open on hover",
        bundle: .module,
    ) }
    package static var login: LocalizedStringResource { LocalizedStringResource(
        "pokke.login",
        defaultValue: "Open at login",
        bundle: .module,
    ) }
    package static var loginError: LocalizedStringResource { LocalizedStringResource(
        "pokke.loginError",
        defaultValue: "Check Login Items in System Settings.",
        bundle: .module,
    ) }
    package static var failed: LocalizedStringResource { LocalizedStringResource(
        "pokke.failed",
        defaultValue: "Could not hide icons. All items have been restored.",
        bundle: .module,
    ) }
    package static var shortcut: LocalizedStringResource { LocalizedStringResource(
        "pokke.shortcut",
        defaultValue: "Open with ⌃⌥P",
        bundle: .module,
    ) }
    package static var conflict: LocalizedStringResource { LocalizedStringResource(
        "pokke.conflict",
        defaultValue: "Shortcut ⌃⌥P is unavailable",
        bundle: .module,
    ) }
    package static var paused: LocalizedStringResource { LocalizedStringResource(
        "pokke.paused",
        defaultValue: "Showing all icons",
        bundle: .module,
    ) }
    package static var move: LocalizedStringResource { LocalizedStringResource(
        "pokke.move",
        defaultValue: "Move to Pocket",
        bundle: .module,
    ) }
    package static var back: LocalizedStringResource { LocalizedStringResource(
        "pokke.back",
        defaultValue: "Return to menu bar",
        bundle: .module,
    ) }
    package static var offline: LocalizedStringResource { LocalizedStringResource(
        "pokke.offline",
        defaultValue: "Not running",
        bundle: .module,
    ) }
    package static var reveal: LocalizedStringResource { LocalizedStringResource(
        "pokke.reveal",
        defaultValue: "Click to open. If the menu does not open, use the original icon within 30 seconds.",
        bundle: .module,
    ) }
    package static var invalid: LocalizedStringResource { LocalizedStringResource(
        "pokke.invalid",
        defaultValue: "Settings could not be read. Saved data was preserved.",
        bundle: .module,
    ) }
}
