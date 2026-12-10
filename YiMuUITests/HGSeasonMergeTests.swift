import XCTest

/// 系列剧归并：搜索结果里同一部剧只留一张卡；详情页前三季直接点，再多的收进「更多」下拉；换季在本页里就地换
final class HGSeasonMergeTests: XCTestCase {
    private func shot(_ n: String) { let a = XCTAttachment(screenshot: XCUIScreen.main.screenshot()); a.name = n; a.lifetime = .keepAlways; add(a) }
    private let show = "十八岁太奶奶驾到，重整家族荣耀"

    /// 搜这部剧，点进它的详情，等选季条出来
    private func openShow(_ app: XCUIApplication) -> XCUIElement {
        app.launchEnvironment["HG_START_TAB"] = "search"
        XCUIDevice.shared.orientation = .portrait
        app.launch()
        let field = app.textFields["hg.search.field"]
        XCTAssertTrue(field.waitForExistence(timeout: 30))
        field.tap()
        _ = app.keyboards.firstMatch.waitForExistence(timeout: 3)
        field.typeText("十八岁太奶奶驾到\n")
        let cards = app.descendants(matching: .any).matching(identifier: "hg.card")
        XCTAssertTrue(cards.firstMatch.waitForExistence(timeout: 25), "搜索没有结果")
        sleep(3); shot("1-search")
        let sameShow = cards.matching(NSPredicate(format: "label CONTAINS %@", show))
        XCTAssertEqual(sameShow.count, 1, "同一部剧的各季没并成一张卡")
        sameShow.firstMatch.tap()
        let more = app.buttons["hg.season.more"]
        XCTAssertTrue(more.waitForExistence(timeout: 30), "超过三季没有「更多」")
        return more
    }

    func testSeasonsMergeInDetail() throws {
        let app = XCUIApplication()
        let more = openShow(app)
        for n in 1...3 { XCTAssertTrue(app.buttons["hg.season.\(n)"].exists, "没有第 \(n) 季") }
        XCTAssertFalse(app.buttons["hg.season.4"].exists, "第四季该收在「更多」里")
        sleep(2); shot("2-detail")

        // 换到第二季：还在这一页，剧名、选集换成第二季的
        app.buttons["hg.season.2"].tap()
        XCTAssertTrue(app.staticTexts[show + "第二部"].waitForExistence(timeout: 20), "没换到第二季")
        XCTAssertTrue(app.buttons["hg.episode.1"].waitForExistence(timeout: 20), "第二季没出选集")
        XCTAssertTrue(app.buttons["hg.season.2"].isSelected)
        XCTAssertTrue(more.exists, "换季后选季条没了")
        sleep(2); shot("3-season-2")

        // 「更多」下拉里选第四季：下拉上显示第四季
        more.tap()
        let fourth = app.buttons["hg.season.4"]
        XCTAssertTrue(fourth.waitForExistence(timeout: 5), "「更多」里没有第四季")
        sleep(1); shot("4-more-menu")
        fourth.tap()
        XCTAssertTrue(app.staticTexts[show + "第四部"].waitForExistence(timeout: 20), "没换到第四季")
        XCTAssertTrue(app.buttons["hg.episode.1"].waitForExistence(timeout: 20))
        XCTAssertFalse(app.buttons["hg.season.2"].isSelected)
        XCTAssertEqual(more.label, "第四季，更多季")
        sleep(2); shot("5-season-4")
    }

    /// 播放页盖在搜索点进来的那页详情上面，两页详情的元素同名：要正在屏幕上能点的那个
    private func onScreen(_ app: XCUIApplication, _ type: XCUIElement.ElementType, _ name: String, timeout: TimeInterval) -> XCUIElement? {
        let deadline = Date().addingTimeInterval(timeout)
        repeat {
            let byID = app.descendants(matching: type).matching(identifier: name).allElementsBoundByIndex
            if let hit = byID.first(where: { $0.isHittable }) { return hit }
            sleep(1)
        } while Date() < deadline
        return nil
    }

    /// 播放页里进详情（双指左滑）换一季再点集：换成新一季的播放页，不是在原来那部里切集
    func testSwitchSeasonFromPlayer() throws {
        let app = XCUIApplication()
        app.launchEnvironment["HG_DEMO_PLAYER_DETAIL"] = "1"
        _ = openShow(app)
        // 从第一季开播（搜索点进来的不一定是哪一季）
        app.buttons["hg.season.1"].tap()
        XCTAssertTrue(app.staticTexts[show].waitForExistence(timeout: 20), "没换到第一季")
        let first = app.buttons["hg.episode.1"]
        XCTAssertTrue(first.waitForExistence(timeout: 20))
        first.tap()
        let surface = app.descendants(matching: .any)["hg.player.surface"].firstMatch
        XCTAssertTrue(surface.waitForExistence(timeout: 20), "没进播放页")
        // 开播 3 秒后自动进详情（HG_DEMO_PLAYER_DETAIL）
        let third = try XCTUnwrap(onScreen(app, .button, "hg.season.3", timeout: 60), "播放页没进详情")
        sleep(1); shot("6-detail-from-player")
        third.tap()
        XCTAssertNotNil(onScreen(app, .staticText, show + "第三部", timeout: 20), "没换到第三季")
        app.swipeUp()   // 选集在简介、剧评下面
        let fifth = try XCTUnwrap(onScreen(app, .button, "hg.episode.5", timeout: 20), "第三季没出选集")
        fifth.tap()
        let playing = NSPredicate(format: "value == %@", "playing-5")
        XCTAssertEqual(XCTWaiter.wait(for: [XCTNSPredicateExpectation(predicate: playing, object: surface)], timeout: 60), .completed,
                       "换季后没播第三季第 5 集")
        XCTAssertNil(onScreen(app, .button, "hg.season.3", timeout: 1), "详情没收起来")
        sleep(2); shot("7-season-3-playing")
        // 退出播放页回到的是搜索点进来的那页详情，底下没有压着原来那一场播放页
        // 沉浸式播放几秒后按钮会收起来：点一下画面（暂停）按钮就回来
        sleep(6)
        surface.tap()
        try XCTUnwrap(onScreen(app, .button, "hg.player.close", timeout: 10), "播放页没有关闭键").tap()
        XCTAssertNotNil(onScreen(app, .button, "hg.season.more", timeout: 10), "关掉播放页没回到详情")
        XCTAssertFalse(surface.exists, "底下还压着原来那一场播放页")
        XCTAssertTrue(app.staticTexts[show].exists, "回到的不是搜索点进来的那页详情")
        shot("8-closed")
    }
}
