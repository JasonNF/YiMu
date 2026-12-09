import XCTest

/// 扫一扫入口：「我的」右上图标；长按 App 图标快捷菜单（模拟 HG_SHORTCUT）
final class HGScanEntryTests: XCTestCase {
    private func shot(_ n: String) { let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot()); a.name = n; a.lifetime = .keepAlways; add(a) }

    func testMineScanIcon() throws {
        let app = XCUIApplication()
        app.launchEnvironment["HG_START_TAB"] = "mine"
        XCUIDevice.shared.orientation = .portrait
        app.launch()
        let scan = app.buttons["hg.mine.scan"]
        XCTAssertTrue(scan.waitForExistence(timeout: 20), "我的右上没有扫一扫")
        sleep(2); shot("mine")
        scan.tap()
        XCTAssertTrue(app.buttons["hg.scan.close"].waitForExistence(timeout: 5), "没弹出扫码")
        sleep(1); shot("scanner")
        app.buttons["hg.scan.close"].tap()
    }

    func testShortcutScan() throws {
        let app = XCUIApplication()
        app.launchEnvironment["HG_SHORTCUT"] = "com.jasonnf.yimu.scan"
        app.launch()
        XCTAssertTrue(app.buttons["hg.scan.close"].waitForExistence(timeout: 10))
    }
}
