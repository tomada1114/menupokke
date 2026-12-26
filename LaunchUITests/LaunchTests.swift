import XCTest

final class LaunchTests: XCTestCase {
    @MainActor
    func testStatusItem() {
        let app = XCUIApplication()
        app.launchArguments = ["--ui-test"]
        app.launch()
        XCTAssertTrue(app.menuBars.statusItems.firstMatch.waitForExistence(timeout: 10))
    }
}
