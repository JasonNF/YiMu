import XCTest

/// 首页顶栏：往下滑分类药丸收起，往上滑弹回；logo 行位置
final class HGHomeHeaderTests: XCTestCase {
    private func shot(_ n: String) { let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot()); a.name = n; a.lifetime = .keepAlways; add(a) }
    func testHotRankHeroPages() throws {
        let app = XCUIApplication()
        app.launchEnvironment["HG_START_TAB"] = "discover"
        let ranks = (1...6).map { ["series_id": String($0), "series_title": "榜单剧\($0)"] }
        app.launchEnvironment["HG_HOME_HOT_RANK"] = String(decoding: try JSONEncoder().encode(ranks), as: UTF8.self)
        app.launchArguments += ["-hg.update.dismissed.v1", "1.1.8", "-hg.home.zone", ""]
        app.launch()
        let hero = app.scrollViews["hg.home.hero"].firstMatch
        XCTAssertTrue(hero.waitForExistence(timeout: 30))
        let second = NSPredicate(format: "value == %@", "第2张，共5张，榜单剧2")
        XCTAssertEqual(XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: second, object: hero)], timeout: 25), .completed)
        hero.swipeRight()
        let first = NSPredicate(format: "value == %@", "第1张，共5张，榜单剧1")
        XCTAssertEqual(XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: first, object: hero)], timeout: 5), .completed)
        shot("home-hot-carousel")
    }

    func testAllFavoritesIncludesCloudOnlySeries() throws {
        let app = XCUIApplication()
        app.launchEnvironment["HG_START_TAB"] = "discover"
        app.launchEnvironment["HG_HOME_CLOUD_FAVORITES"] = #"[{"series_id":"fixture-cloud-a","series_title":"云端追剧甲"},{"series_id":"fixture-cloud-b","series_title":"云端追剧乙"},{"series_id":"fixture-cloud-a","series_title":"重复记录"}]"#
        app.launchArguments += ["-hg.update.dismissed.v1", "1.1.8", "-hg.home.zone", ""]
        app.launch()
        let all = app.buttons["hg.home.row.favorites.all"].firstMatch
        XCTAssertTrue(all.waitForExistence(timeout: 40))
        for _ in 0..<4 where !all.isHittable { app.swipeUp() }
        XCTAssertTrue(all.isHittable)
        all.tap()
        let first = app.buttons["hg.favorites.item.fixture-cloud-a"]
        XCTAssertTrue(first.waitForExistence(timeout: 15))
        XCTAssertTrue(app.buttons["hg.favorites.item.fixture-cloud-b"].exists)
        XCTAssertEqual(app.buttons.matching(identifier: "hg.favorites.item.fixture-cloud-a").count, 1)
        XCTAssertTrue(first.isHittable)
        shot("all-favorites-cloud-only")
        // 「全部」是被压进来的一页：点一部进的是它的详情（不是详情排到下面、上面又盖回一页列表）
        first.tap()
        XCTAssertTrue(app.buttons["hg.detail.favorite"].waitForExistence(timeout: 10), "追剧全部里点不进详情")
    }

    func testChipsHideOnScroll() throws {
        let app = XCUIApplication()
        app.launchEnvironment["HG_START_TAB"] = "discover"
        app.launchArguments += ["-hg.home.style.v1", "netflix", "-hg.home.zone", ""]
        XCUIDevice.shared.orientation = .portrait
        app.launch()
        let chip = app.buttons["hg.home.chip.真人剧"]
        XCTAssertTrue(chip.waitForExistence(timeout: 30))
        sleep(4)
        let logoTop = app.staticTexts["一幕"].firstMatch.frame
        print("HDR start chip=\(chip.frame) title=\(logoTop) hittable=\(chip.isHittable)")
        shot("top")
        let w = app.windows.firstMatch
        w.coordinate(withNormalizedOffset: CGVector(dx: 0.4, dy: 0.8)).press(forDuration: 0.05, thenDragTo: w.coordinate(withNormalizedOffset: CGVector(dx: 0.4, dy: 0.35)))
        sleep(2)
        print("HDR down chipHittable=\(chip.isHittable) title=\(app.staticTexts["一幕"].firstMatch.frame)")
        shot("down")
        XCTAssertFalse(chip.isHittable, "往下滑药丸没收起")
        w.coordinate(withNormalizedOffset: CGVector(dx: 0.4, dy: 0.4)).press(forDuration: 0.05, thenDragTo: w.coordinate(withNormalizedOffset: CGVector(dx: 0.4, dy: 0.6)))
        sleep(2)
        print("HDR up chipHittable=\(chip.isHittable)")
        shot("up")
        XCTAssertTrue(chip.isHittable, "往上滑药丸没弹回")
    }
}
