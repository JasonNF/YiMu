# 维护备忘

记录改代码前要知道的约束、限制和已知问题。截至 2026-12-10，对应版本 1.0.0（3）。

## 各季归并

- 首页榜单、发现、找剧、搜索里，同一部剧只留一张卡；详情页前三季是胶囊，其余进「更多」下拉，在本页就地换季。
- 从播放页进详情后换季再点集，会换成新一季的播放页。
- 相关代码：`core/season-number.cjs`（从剧名里认季号）、`HGSeries.seasonGroup` 和 `mergingSeasons`（`YiMu/Core/HGModels.swift`）、`HGSeasonBar`（`YiMu/UI/HGDetailView.swift`）。
- 限制：
  - 列表归并只按剧名认。季号夹在剧名中间的、只有副标题不同的，仍然各占一张卡。
  - 还没上线的季不显示。
  - 历史和收藏仍按季分开存。
  - 推荐流没有归并。

## 详情接口要换设备号重试

- `video_detail` 对一部分随机生成的设备号固定返回 110001，实测约一半。
- `core/video-detail.cjs` 遇到 110001 会换一个设备号重试，最多 6 次。
- 换号用的 `renewMetadataDevice()` 是加在 `core/upstream/app-source.js` 里的。跑 `scripts/upstream_sync.py` 会覆盖这个文件，同步后要把它加回去，否则详情页会随机打不开。

## 压进导航栈的页面怎么跳详情

- 现象：搜索、排行榜、筛选、「全部」、详情这些被压进导航栈的页面里，如果直接用 `NavigationLink(value:)`，新页会排到当前页下面，上面盖回一页重建的旧页，看起来像点了没反应。
- 规矩：
  - 列表页加 `.hgOpensSeries()`，卡片用 `HGSeriesLink`。
  - 搜索页用 `linked`。
  - 详情页里跳剧评用 `navigationDestination(isPresented:)`。
- 只在 iOS 27.1 模拟器上复现和验证过，真机还没确认。

## UI 测试约定

- 依赖发现页频道或两列大卡的用例，启动参数带 `"-hg.home.style.v1", "classic"`（红果首页风格）。
- 测手动沉浸式的用例，启动参数带 `"-hg.immersive.auto.v2", "NO"`。
- `HG_DEMO_LIBRARY` 会在模拟器里留下收藏和历史。依赖干净数据的用例先卸载 App。
- xcodebuild 收尾偶尔挂住，结果包会缺 `Info.plist`，附件导不出来。需要中间画面时，让用例把截图直接写到 `/private/tmp`。

## 已知问题

- `HGFlowTests` 的弹幕加载、`HGMineShelfTests/testShelvesAndFooter` 的历史网格，各偶发失败过一次，原因没查。
