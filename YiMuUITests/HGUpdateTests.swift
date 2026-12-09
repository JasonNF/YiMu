import XCTest

final class HGUpdateTests: XCTestCase {
    func testManualUpdateFromAbout() throws {
        let app = XCUIApplication()
        app.launchEnvironment["HG_FAKEUPDATE"] = "1"
        app.launchEnvironment["HG_START_TAB"] = "mine"
        app.launch()

        let settings = app.buttons["hg.mine.settings"]
        XCTAssertTrue(settings.waitForExistence(timeout: 25))
        settings.tap()
        let about = app.buttons["hg.about.entry"]
        for _ in 0..<6 where !about.isHittable { app.swipeUp() }
        about.tap()
        let check = app.buttons["hg.about.check"]
        XCTAssertTrue(check.waitForExistence(timeout: 10))
        let open = app.buttons["hg.update.open"]
        XCTAssertFalse(open.exists)
        attach(app, "about-section")
        check.tap()
        XCTAssertTrue(open.waitForExistence(timeout: 15), "手动检查更新没有弹窗")
        XCTAssertEqual(open.label, "在 GitHub 查看发行版")
        XCTAssertTrue(app.staticTexts["v9.9.9"].exists)
        attach(app, "update-sheet-manual")
        app.buttons["hg.update.later"].tap()
    }

    private func attach(_ app: XCUIApplication, _ name: String) {
        let a = XCTAttachment(screenshot: app.screenshot())
        a.name = name; a.lifetime = .keepAlways; add(a)
    }
}
