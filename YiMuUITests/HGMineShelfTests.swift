import XCTest

/// 「我的」：收藏 / 继续观看只露一排，点「全部」进完整网格；最底下 logo + 名字 + 仓库链接
final class HGMineShelfTests: XCTestCase {
    private func shot(_ app: XCUIApplication, _ n: String) {
        let a = XCTAttachment(screenshot: app.screenshot()); a.name = n; a.lifetime = .keepAlways; add(a)
    }
    func testReservationPremiereLabels() {
        let app = XCUIApplication()
        app.launchEnvironment["HG_START_TAB"] = "mine"
        app.launchArguments += ["-hg.update.dismissed.v1", "1.1.8"]
        app.launchEnvironment["HG_DEMO_RESERVATIONS"] = #"[{"series_id":"1","series_title":"定时剧","upcoming":true,"premiere":"12月18日 18:05 上线"},{"series_id":"2","series_title":"定日剧","upcoming":true,"premiere":"12月19日上线"},{"series_id":"3","series_title":"待定剧","upcoming":true},{"series_id":"4","series_title":"已播剧","upcoming":false}]"#
        app.launch()
        let tab = app.buttons["hg.mine.tab.预约"]
        XCTAssertTrue(tab.waitForExistence(timeout: 30))
        tab.tap()
        for (title, schedule) in [("定时剧", "12月18日 18:05 上线"), ("定日剧", "12月19日上线"), ("待定剧", "待上线"), ("已播剧", "已上线")] {
            let cell = app.buttons.matching(NSPredicate(format: "label CONTAINS %@ AND label CONTAINS %@", title, schedule)).firstMatch
            XCTAssertTrue(cell.waitForExistence(timeout: 5), title)
        }
        shot(app, "reservation-premiere")
    }

    func testShelvesAndFooter() throws {
        let app = XCUIApplication()
        app.launchEnvironment["HG_START_TAB"] = "mine"
        app.launchEnvironment["HG_DEMO_LIBRARY"] = "12"
        app.launchEnvironment["HG_DEMO_CLOUD"] = "15"
        XCUIDevice.shared.orientation = .portrait
        app.launch()
        // 官方排版：历史 / 收藏 / 点赞 / 预约 标签 + 封面网格（本机 + 云端合并）
        let shelf = app.descendants(matching: .any)["hg.shelf.history"].firstMatch
        XCTAssertTrue(shelf.waitForExistence(timeout: 15), "历史网格没出来")
        app.buttons["hg.mine.tab.收藏"].tap()
        XCTAssertTrue(app.descendants(matching: .any)["hg.shelf.favorites"].firstMatch.waitForExistence(timeout: 5), "收藏网格没出来")
        app.buttons["hg.mine.tab.历史"].tap()
        XCTAssertFalse(app.buttons["hg.mine.downloads"].exists, "「我的」里不应再有离线下载")
        shot(app, "mine-top")
        // 底部
        for _ in 0..<6 { app.swipeUp() }
        sleep(1)
        XCTAssertTrue(app.buttons["hg.footer.repo"].exists, "底部没有仓库链接")
        XCTAssertTrue(app.staticTexts["一幕"].exists)
        shot(app, "mine-footer")
    }
}
