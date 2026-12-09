import SwiftUI

struct HGDetailView: View {
    let series: HGSeries
    /// 从播放页打开时：点播放交回播放页自己切集，不再开一个新播放页
    var onPlay: ((HGPlayerRequest) -> Void)? = nil
    /// 推荐页进来的：双指左滑回推荐页那部剧接着放
    var fromFeed = false
    @State private var detail: HGDetail?
    @State private var error: String?
    @State private var playing: HGPlayerRequest?
    @State private var library = HGLibrary.shared
    @State private var info: HGSeriesInfo?
    @State private var seasons: [HGSeason] = []
    @State private var reviews: [HGSeriesReview] = []
    @State private var reviewTotal = 0
    @State private var tint: Color = HGTheme.background
    @State private var expanded = false
    @Environment(\.dismiss) private var dismiss
    @Environment(\.colorScheme) private var scheme

    private let grid = [GridItem(.adaptive(minimum: 56), spacing: 8)]

    private var resolvedSeries: HGSeries {
        var s = series
        if let d = detail {
            if (s.cover ?? "").isEmpty { s.cover = d.cover }
            if (s.description ?? "").isEmpty { s.description = d.description }
            s.episode_count = d.episodes.count
        }
        return s
    }

    var body: some View {
        GeometryReader { geo in
            if let crease = HGTabletop.crease(geo) {
                HGDetailTabletop(series: resolvedSeries, detail: detail, crease: crease,
                                 current: library.progress(for: series.id)?.episodeIndex,
                                 resumeTitle: continueTitle, backToVideo: onPlay != nil || fromFeed) { start(at: $0, resume: $1) }
            } else {
                regular(geo)
            }
        }
        .background(HGTheme.background)
        // 从视频进来的详情（播放页 / 推荐页）：双指左滑或右滑 = 回视频接着放。半折叠和展开都管
        .overlay { if onPlay != nil || fromFeed { HGTwoFingerSwipeCatcher { dismiss() }.allowsHitTesting(false) } }
        .navigationBarTitleDisplayMode(.inline)
        // 发现页把导航栏藏了（官方剧场排版），详情要显示回来，不然没有返回键
        .toolbarVisibility(.visible, for: .navigationBar)
        .task { HGTrace.log("ui 打开详情 \(series.series_title)"); if detail == nil { await load() } }
        .task { await loadExtras() }

        .hgPresentsPlayer($playing)
    }

    /// 沉浸式：封面铺满上半屏（从屏幕最上沿、铺到右缘）往下淡进页面，剧名和主按钮压在淡出的底边上。
    /// 宽屏（内屏 / iPad）竖海报撑不满一整条：同一张封面糊开做底，上面还是「海报 + 剧名 + 按钮」
    private func regular(_ geo: GeometryProxy) -> some View {
        let w = geo.size.width
        let compact = w < 600
        let bleed = geo.safeAreaInsets.trailing
        let screenH = geo.size.height + geo.safeAreaInsets.top + geo.safeAreaInsets.bottom
        let imageH = compact ? max(260, min((w + bleed) * 1.05, screenH * 0.56)) : min(380, max(300, screenH * 0.42))
        return ScrollView {
            VStack(alignment: .leading, spacing: 18) {
                Group {
                    if compact { compactHeader(width: w, bleed: bleed, imageH: imageH) }
                    else { wideHeader(width: w, bleed: bleed, imageH: imageH, top: geo.safeAreaInsets.top) }
                }
                .frame(width: w, alignment: .leading)

                VStack(alignment: .leading, spacing: 18) {
                    infoBlock
                    if seasons.count > 1 { seasonBar }

                    if let text = resolvedSeries.description, !text.isEmpty {
                        Text(text).font(.footnote).foregroundStyle(HGTheme.textSecondary).lineSpacing(3)
                            .lineLimit(expanded ? nil : 4)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .contentShape(Rectangle())
                            .onTapGesture { withAnimation(.easeOut(duration: 0.2)) { expanded.toggle() } }
                            .accessibilityAddTraits(.isButton)
                            .accessibilityHint(expanded ? "收起简介" : "展开简介")
                    }

                    if !reviews.isEmpty { reviewBlock }

                    if let error { HGErrorView(message: error) { Task { await load() } } }

                    if let d = detail {
                        HStack(alignment: .firstTextBaseline, spacing: 8) {
                            Text("选集").font(.headline).foregroundStyle(HGTheme.textPrimary)
                            Text("共 \(d.episodes.count) 集").font(.footnote).foregroundStyle(HGTheme.textSecondary)
                            Spacer()
                        }
                        let current = library.progress(for: series.id)?.episodeIndex
                        LazyVGrid(columns: grid, spacing: 8) {
                            ForEach(Array(d.episodes.enumerated()), id: \.element.id) { i, ep in
                                Button {
                                    start(at: i, resume: i == current)
                                } label: {
                                    let on = i == current
                                    Text("\(ep.number)").font(.subheadline.monospacedDigit().weight(on ? .semibold : .regular))
                                        .frame(maxWidth: .infinity, minHeight: 40)
                                        .background(on ? HGTheme.primaryFill : HGTheme.surface,
                                                    in: RoundedRectangle(cornerRadius: HGTheme.radiusSmall, style: .continuous))
                                        .foregroundStyle(on ? HGTheme.primaryText : (ep.locked == true ? HGTheme.textTertiary : HGTheme.textPrimary))
                                        .overlay(alignment: .topTrailing) { badge(ep) }
                                }
                                .accessibilityIdentifier("hg.episode.\(ep.number)")
                                .accessibilityAddTraits(i == current ? .isSelected : [])
                            }
                        }
                    } else if error == nil {
                        ProgressView().frame(maxWidth: .infinity).padding(.top, 40)
                    }
                }
                .padding(.horizontal, 16)
            }
            .padding(.bottom, 24)
            .frame(width: w, alignment: .leading)
        }
        // 封面顶到屏幕上沿，导航栏（返回键）浮在图上
        .ignoresSafeArea(.container, edges: .top)
        .background {
            ZStack {
                HGTheme.background
                // 封面主色从顶上铺下来渐变成底色（跟首页同款）；白天模式只淡淡染一层
                LinearGradient(stops: [.init(color: tint.opacity(scheme == .dark ? 1 : 0.28), location: 0), .init(color: HGTheme.background, location: 0.7)],
                               startPoint: .top, endPoint: .bottom)
            }
            .ignoresSafeArea()
        }
        .task(id: resolvedSeries.coverURL) {
            guard let url = resolvedSeries.coverURL, let c = await HGHeroTint.color(url), !Task.isCancelled else { return }
            withAnimation(.easeOut(duration: 0.4)) { tint = c }
        }
    }

    private func compactHeader(width: CGFloat, bleed: CGFloat, imageH: CGFloat) -> some View {
        let fullW = width + bleed
        return ZStack(alignment: .bottom) {
            Color.clear.frame(width: fullW, height: imageH)
                // 贴顶裁：人物在上半截；下半截的剧名艺术字淡掉，剧名自己写
                .overlay(alignment: .top) {
                    HGCoverFill(url: resolvedSeries.coverURL).frame(width: fullW, height: max(imageH, fullW * 4 / 3))
                }
                .clipped()
                .overlay(alignment: .top) {
                    LinearGradient(colors: [.black.opacity(0.45), .clear], startPoint: .top, endPoint: .bottom).frame(height: 120)
                }
                .mask {
                    LinearGradient(stops: [.init(color: .black, location: 0), .init(color: .black, location: 0.42),
                                           .init(color: .black.opacity(0.4), location: 0.6),
                                           .init(color: .black.opacity(0.08), location: 0.74),
                                           .init(color: .clear, location: 0.84)],
                                   startPoint: .top, endPoint: .bottom)
                }
                .accessibilityHidden(true)
                .frame(maxHeight: .infinity, alignment: .top)

            VStack(alignment: .leading, spacing: 10) {
                Text(series.series_title).font(.system(size: 28, weight: .heavy)).foregroundStyle(HGTheme.textPrimary)
                    .lineLimit(3).minimumScaleFactor(0.75)
                    .frame(maxWidth: .infinity, alignment: .leading)
                if let n = detail?.episodes.count ?? series.episode_count, n > 0 {
                    Text("全 \(n) 集").font(.subheadline).foregroundStyle(HGTheme.textSecondary)
                }
                actionRow(height: 50).padding(.top, 4)
            }
            .padding(.horizontal, 16)
            .frame(width: width)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .frame(width: fullW, height: imageH + Self.headerBelow)
    }

    /// 窄屏：图下面给主按钮留的高度（剧名压在图淡出的那截上）
    private static let headerBelow: CGFloat = 64

    private func wideHeader(width: CGFloat, bleed: CGFloat, imageH: CGFloat, top: CGFloat) -> some View {
        let fullW = width + bleed
        let posterH = imageH - top - 56
        return ZStack(alignment: .bottomLeading) {
            HGCoverFill(url: resolvedSeries.coverURL)
                .frame(width: fullW, height: imageH)
                .blur(radius: 30, opaque: true)
                .scaleEffect(1.15)
                .clipped()
                .overlay { Color.black.opacity(0.35) }
                .mask {
                    LinearGradient(stops: [.init(color: .black, location: 0), .init(color: .black, location: 0.6), .init(color: .clear, location: 1)],
                                   startPoint: .top, endPoint: .bottom)
                }
                .accessibilityHidden(true)
            HStack(alignment: .bottom, spacing: 24) {
                Color.clear.frame(width: posterH * 3 / 4, height: posterH)
                    .overlay { HGCoverFill(url: resolvedSeries.coverURL) }
                    .clipShape(RoundedRectangle(cornerRadius: HGTheme.radius, style: .continuous))
                    .shadow(color: .black.opacity(0.45), radius: 16, y: 8)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: 10) {
                    Text(series.series_title).font(.system(size: 32, weight: .heavy)).foregroundStyle(.white)
                        .lineLimit(3).minimumScaleFactor(0.7)
                        .shadow(color: .black.opacity(0.4), radius: 6, y: 2)
                    if let n = detail?.episodes.count ?? series.episode_count, n > 0 {
                        Text("全 \(n) 集").font(.subheadline).foregroundStyle(.white.opacity(0.8))
                    }
                    actionRow(height: 50, onImage: true).frame(maxWidth: 360).padding(.top, 6)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            .padding(.horizontal, 24).padding(.bottom, 28)
            .frame(width: width)
        }
        .frame(width: fullW, height: imageH)
    }

    /// 主按钮（反色大胶囊：继续播放 / 第几集）+ 圆形玻璃追剧键
    private func actionRow(height: CGFloat, onImage: Bool = false) -> some View {
        let fav = library.isFavorite(series.id)
        let p = library.progress(for: series.id)
        return HStack(spacing: 12) {
            Button { start(at: p?.episodeIndex ?? 0, resume: true) } label: {
                VStack(spacing: 1) {
                    Label(p == nil ? "开始播放" : "继续播放", systemImage: "play.fill").font(.headline)
                    Text("第 \((p?.episodeIndex ?? 0) + 1) 集").font(.caption2).opacity(0.6)
                }
                .foregroundStyle(onImage ? Color.black : HGTheme.primaryText)
                .frame(maxWidth: .infinity).frame(height: height)
                .background(onImage ? Color.white : HGTheme.primaryFill, in: Capsule())
            }
            .disabled(detail == nil)
            .opacity(detail == nil ? 0.5 : 1)
            .accessibilityIdentifier("hg.detail.play")
            .accessibilityLabel(continueTitle)
            Button { library.toggleFavorite(resolvedSeries) } label: {
                Image(systemName: fav ? "heart.fill" : "heart").font(.title3)
                    .foregroundStyle(fav ? HGTheme.accent : (onImage ? Color.white : HGTheme.textPrimary))
                    .frame(width: height, height: height)
                    .hgGlassPill(height / 2)
            }
            .accessibilityIdentifier("hg.detail.favorite")
            .accessibilityLabel(fav ? "取消追剧" : "追剧")
        }
        .buttonStyle(.plain)
    }

    // MARK: 补充信息 / 选季 / 剧评

    private static func count(_ n: Int) -> String {
        n >= 100_000_000 ? String(format: "%.1f亿", Double(n) / 1e8) : n >= 10_000 ? "\(n / 10_000)万" : "\(n)"
    }

    @ViewBuilder private var infoBlock: some View {
        if let info {
            VStack(alignment: .leading, spacing: 8) {
                HStack(spacing: 14) {
                    if let h = info.heat, h > 0 { stat("flame.fill", Self.count(h) + "热度") }
                    if let p = info.plays, p > 0 { stat("play.fill", Self.count(p) + "播放") }
                    if let f = info.followers, f > 0 { stat("heart.fill", Self.count(f) + "在追") }
                    if let b = info.badge {
                        Text(b).font(.caption2.weight(.bold)).foregroundStyle(.white)
                            .padding(.horizontal, 6).padding(.vertical, 2).background(HGTheme.accentGradient, in: Capsule())
                    }
                }
                if let tags = info.tags, !tags.isEmpty {
                    ScrollView(.horizontal, showsIndicators: false) {
                        HStack(spacing: 6) {
                            ForEach(tags, id: \.self) { t in
                                Text(t).font(.caption).foregroundStyle(HGTheme.textSecondary)
                                    .padding(.horizontal, 8).padding(.vertical, 4)
                                    .background(HGTheme.surface, in: RoundedRectangle(cornerRadius: HGTheme.radiusSmall, style: .continuous))
                            }
                        }
                    }
                }
                if let a = info.actors, !a.isEmpty {
                    Text("演员：\(a)").font(.caption).foregroundStyle(HGTheme.textTertiary).lineLimit(1)
                }
            }
            .accessibilityIdentifier("hg.detail.info")
        }
    }

    private func stat(_ icon: String, _ text: String) -> some View {
        Label(text, systemImage: icon).font(.caption.weight(.medium)).foregroundStyle(HGTheme.textSecondary).labelStyle(.titleAndIcon)
    }

    private var seasonBar: some View {
        VStack(alignment: .leading, spacing: 8) {
            Text("选季").font(.headline).foregroundStyle(HGTheme.textPrimary)
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(seasons) { s in
                        let on = s.series_id == series.series_id
                        NavigationLink(value: s.series) {
                            Text("第\(s.season)季").font(.subheadline.weight(on ? .semibold : .regular))
                                .padding(.horizontal, 14).padding(.vertical, 7)
                                .background(on ? HGTheme.primaryFill : HGTheme.surface, in: Capsule())
                                .foregroundStyle(on ? HGTheme.primaryText : HGTheme.textSecondary)
                        }
                        .disabled(on)
                        .accessibilityIdentifier("hg.season.\(s.season)")
                    }
                }
            }
        }
    }

    private var reviewBlock: some View {
        VStack(alignment: .leading, spacing: 10) {
            NavigationLink(value: HGReviewsRoute(seriesID: series.series_id, title: series.series_title)) {
                HStack {
                    Text("剧评").font(.headline).foregroundStyle(HGTheme.textPrimary)
                    Text("\(reviewTotal)").font(.subheadline).foregroundStyle(HGTheme.textTertiary)
                    Spacer()
                    Text("全部").font(.subheadline).foregroundStyle(HGTheme.textSecondary)
                    Image(systemName: "chevron.right").font(.caption).foregroundStyle(HGTheme.textTertiary)
                }
                // 整行可点（中间 Spacer 默认点不中）
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("hg.detail.reviews")
            ForEach(reviews.prefix(2)) { r in HGSeriesReviewRow(review: r, lines: 3) }
        }
    }

    private func loadExtras() async {
        guard series.source == .hongguo else { return }
        async let i = try? HGAPI.seriesInfo(series.series_id)
        async let r = try? HGAPI.reviews(series.series_id, offset: 0)
        info = await i
        if let r = await r { reviews = r.items; reviewTotal = r.total }
        if let album = info?.album, let s = try? await HGAPI.seasons(series.series_id, album: album) { seasons = s.results }
    }

    @ViewBuilder private func badge(_ ep: HGEpisode) -> some View {
        if ep.locked == true {
            Image(systemName: "lock.fill").font(.system(size: 8)).padding(4).foregroundStyle(HGTheme.textTertiary)
        }
    }

    private var continueTitle: String {
        if let p = library.progress(for: series.id) { return "续播第 \(p.episodeIndex + 1) 集" }
        return "播放"
    }

    private func start(at index: Int, resume: Bool) {
        guard let d = detail else { return }
        let pos = resume ? (library.progress(for: series.id)?.position ?? 0) : 0
        let r = HGPlayerRequest(series: resolvedSeries, episodes: d.episodes, index: index, startAt: pos)
        if let onPlay { onPlay(r) } else { playing = r }
    }

    private func load() async {
        error = nil
        do { detail = try await HGAPI.detail(series.series_id) }
        catch { self.error = error.localizedDescription }
    }
}

/// 一条剧评
struct HGSeriesReviewRow: View {
    let review: HGSeriesReview
    var lines: Int? = nil
    var body: some View {
        HStack(alignment: .top, spacing: 10) {
            HGCachedImage(url: review.avatar.flatMap(URL.init(string:))) { Circle().fill(HGTheme.surfaceHigh) }
            .frame(width: 30, height: 30).clipShape(Circle())
            VStack(alignment: .leading, spacing: 4) {
                HStack(spacing: 6) {
                    Text(review.author).font(.caption.weight(.medium)).foregroundStyle(HGTheme.textSecondary)
                    if let s = review.score, s > 0 {
                        Text(String(format: "%.0f分", Double(s))).font(.caption2.weight(.semibold)).foregroundStyle(HGTheme.textPrimary)
                    }
                    Spacer()
                    if let l = review.likes, l > 0 {
                        Label("\(l)", systemImage: "hand.thumbsup").font(.caption2).foregroundStyle(HGTheme.textTertiary)
                    }
                }
                Text(review.content).font(.subheadline).foregroundStyle(HGTheme.textPrimary).lineLimit(lines)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

/// 全部剧评
struct HGReviewsScreen: View {
    let seriesID: String
    let title: String
    @State private var items: [HGSeriesReview] = []
    @State private var total = 0
    @State private var next = 0
    @State private var hasMore = true
    @State private var loading = false
    @State private var error: String?
    var body: some View {
        List {
            if let error, items.isEmpty { Text(error).foregroundStyle(HGTheme.textSecondary).listRowBackground(HGTheme.background) }
            ForEach(items) { r in
                HGSeriesReviewRow(review: r).listRowBackground(HGTheme.background)
                    .onAppear { if r.id == items.last?.id { Task { await load() } } }
            }
            if loading { ProgressView().frame(maxWidth: .infinity).listRowBackground(HGTheme.background) }
        }
        .listStyle(.plain).scrollContentBackground(.hidden).background(HGTheme.background)
        .toolbarVisibility(.visible, for: .navigationBar)
        .accessibilityIdentifier("hg.reviews.list")
        .navigationTitle(total > 0 ? "剧评 \(total)" : "剧评").navigationBarTitleDisplayMode(.inline)
        .task { if items.isEmpty { await load() } }
    }
    private func load() async {
        guard !loading, hasMore else { return }
        loading = true; defer { loading = false }
        do {
            let r = try await HGAPI.reviews(seriesID, offset: next)
            let seen = Set(items.map(\.id))
            items += r.items.filter { !seen.contains($0.id) }
            total = r.total; next = r.next; hasMore = r.hasMore
        } catch { self.error = error.localizedDescription; hasMore = false }
    }
}

/// 剧评页路由（跟剧集详情一样走根导航栈的 value 导航）
struct HGReviewsRoute: Hashable { let seriesID: String; let title: String }
