// swift-tools-version: 6.2
import PackageDescription

/// Strictness from day one: Swift 6 language mode (data-race safety as errors)
/// and every warning treated as an error. There is never a "legacy" codebase.
let strictSettings: [SwiftSetting] = [
    .swiftLanguageMode(.v6),
    .treatAllWarnings(as: .error),
]

let package = Package(
    name: "MenuPokkeKit",
    // The language the String Catalog is written in, and the one a reader falls back to
    // when the catalog lacks theirs. A second language is a design change (`localizing-the-app`).
    defaultLocalization: "en",
    platforms: [.macOS(.v14)],
    products: [
        .library(name: "MenuPokkeCore", targets: ["MenuPokkeCore"]),
        .library(name: "MenuPokkeUI", targets: ["MenuPokkeUI"]),
        .library(name: "MenuPokkePlatform", targets: ["MenuPokkePlatform"]),
    ],
    targets: [
        .target(name: "PokkeNative", linkerSettings: [.linkedFramework("Carbon")]),
        // Core owns the user-facing wording (it returns `LocalizedStringResource`), so the
        // one String Catalog lives here. xcodebuild compiles it into Core's resource
        // bundle; `swift build` only copies it, so tests read English from `defaultValue`.
        .target(
            name: "MenuPokkeCore",
            resources: [.process("Resources/Localizable.xcstrings")],
            swiftSettings: strictSettings,
        ),
        .target(
            name: "MenuPokkeUI",
            dependencies: ["MenuPokkeCore"],
            swiftSettings: strictSettings,
        ),
        // OS-integration adapters behind Core-declared ports. Depends on MenuPokkeCore
        // only: it must not see MenuPokkeUI, and MenuPokkeUI must not see it (enforced by
        // ArchitectureBoundaryTests, since SwiftPM cannot stop a system framework
        // import and this graph alone would not stop a later dependency edit).
        .target(
            name: "MenuPokkePlatform",
            dependencies: ["MenuPokkeCore", "PokkeNative"],
            swiftSettings: strictSettings,
        ),
        // Test code the test targets share: the fake of each Core port and the contract
        // function every implementation of that port must pass. It is a library target
        // only because a test target cannot be depended on, and it is test code all the
        // same: no product exports it, so `App/` cannot link it, ArchitectureBoundaryTests
        // fails if a shipped module imports it, and its sources sit under Tests/ — outside
        // scripts/coverage.sh's Sources/MenuPokkeCore filter, so it is never counted as Core.
        .target(
            name: "MenuPokkeTestSupport",
            dependencies: ["MenuPokkeCore"],
            path: "Tests/MenuPokkeTestSupport",
            swiftSettings: strictSettings,
        ),
        .testTarget(
            name: "MenuPokkeCoreTests",
            dependencies: ["MenuPokkeCore", "MenuPokkeTestSupport"],
            swiftSettings: strictSettings,
        ),
        // Offscreen previews exercise the real views with fake data, without launching App.
        .testTarget(
            name: "MenuPokkeRenderingTests",
            dependencies: ["MenuPokkeCore", "MenuPokkeUI", "MenuPokkeTestSupport"],
            swiftSettings: strictSettings,
        ),
        // Local-machine tests for the adapters: they talk to the real OS, which a CI
        // runner cannot (no logged-in GUI session, and no way to grant Accessibility,
        // Input Monitoring, or Screen Recording). Every suite here carries the
        // `.requiresLocalMachine` trait, so the tests are reported as skipped unless
        // RUN_LOCAL_MACHINE_TESTS=1 is set — `just test-local` sets it. Linking
        // MenuPokkePlatform does not put it inside the coverage floor: scripts/coverage.sh
        // measures Sources/MenuPokkeCore and nothing else.
        .testTarget(
            name: "MenuPokkePlatformTests",
            dependencies: ["MenuPokkePlatform", "MenuPokkeCore", "MenuPokkeTestSupport"],
            swiftSettings: strictSettings,
        ),
    ],
)
