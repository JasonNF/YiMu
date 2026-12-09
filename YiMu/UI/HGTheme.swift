import SwiftUI

/// 夜晚：冷炭底；白天：浅灰白底。界面只用黑白灰，主按钮 / 选中态是反色实心块；
/// 彩色只留给进度条和角标（图标同款晚霞渐变）。所有颜色/圆角从这里取，不在页面里写死。
/// 颜色按当前外观（白天 / 夜晚）自动取对应的一套。
enum HGTheme {
    static let background = dynamic(light: UIColor(red: 0.96, green: 0.96, blue: 0.97, alpha: 1), dark: UIColor(red: 0.06, green: 0.06, blue: 0.07, alpha: 1))
    static let surface = dynamic(light: .white, dark: UIColor(red: 0.11, green: 0.11, blue: 0.12, alpha: 1))
    static let surfaceHigh = dynamic(light: UIColor(red: 0.90, green: 0.90, blue: 0.92, alpha: 1), dark: UIColor(red: 0.16, green: 0.16, blue: 0.18, alpha: 1))
    /// 奈飞首页滚动后顶栏的底色
    static let headerBar = dynamic(light: UIColor(white: 0.98, alpha: 1), dark: UIColor(white: 0.137, alpha: 1))
    /// 晚霞中段的珊瑚色：只给红心（点赞、追剧）和报错用
    static let accent = Color(red: 0.98, green: 0.38, blue: 0.34)
    /// 图标同款晚霞渐变（玫红 → 珊瑚 → 琥珀）：进度条、角标底
    static let accentGradient = LinearGradient(
        colors: [Color(red: 0.93, green: 0.22, blue: 0.41), Color(red: 0.99, green: 0.42, blue: 0.33), Color(red: 0.99, green: 0.69, blue: 0.31)],
        startPoint: .leading, endPoint: .trailing)
    /// 主按钮 / 选中态：夜晚白底黑字，白天黑底白字
    static let primaryFill = dynamic(light: UIColor(white: 0.08, alpha: 1), dark: .white)
    static let primaryText = dynamic(light: .white, dark: .black)
    static let textPrimary = dynamic(light: UIColor(white: 0.07, alpha: 1), dark: UIColor(white: 0.96, alpha: 1))
    static let textSecondary = dynamic(light: UIColor(white: 0.38, alpha: 1), dark: UIColor(white: 0.62, alpha: 1))
    /// 玻璃面板里的选项块：选中 = 实心反色块（夜晚白底黑字、白天黑底白字），未选 = 薄片
    static let tileOnFill = dynamic(light: UIColor(white: 0.10, alpha: 0.88), dark: UIColor(white: 1, alpha: 0.92))
    static let tileOnText = dynamic(light: UIColor(white: 1, alpha: 1), dark: UIColor(white: 0, alpha: 1))
    static let tileOffFill = dynamic(light: UIColor(white: 0, alpha: 0.06), dark: UIColor(white: 1, alpha: 0.10))
    static let tileOffStroke = dynamic(light: UIColor(white: 0, alpha: 0.08), dark: UIColor(white: 1, alpha: 0.08))
    static let textTertiary = dynamic(light: UIColor(white: 0.58, alpha: 1), dark: UIColor(white: 0.42, alpha: 1))
    static let radius: CGFloat = 14
    static let radiusSmall: CGFloat = 8

    private static func dynamic(light: UIColor, dark: UIColor) -> Color {
        Color(uiColor: UIColor { $0.userInterfaceStyle == .dark ? dark : light })
    }
}

/// 主按钮：反色实心胶囊（夜晚白底黑字、白天黑底白字）
struct HGPrimaryButtonStyle: ButtonStyle {
    var compact = false
    /// 压在视频 / 黑底上：不跟外观走，固定白底黑字
    var onVideo = false
    @Environment(\.isEnabled) private var enabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(compact ? .subheadline.weight(.semibold) : .headline)
            .foregroundStyle(onVideo ? Color.black : HGTheme.primaryText)
            .padding(.horizontal, compact ? 14 : 20)
            .frame(minHeight: compact ? 32 : 44)
            .background(onVideo ? Color.white : HGTheme.primaryFill, in: Capsule())
            .opacity(enabled ? (configuration.isPressed ? 0.7 : 1) : 0.4)
    }
}

/// 开关：开 = 反色实心（夜晚白底黑钮、白天黑底白钮）。
/// 系统开关的滑钮固定是白的，夜晚配白底看不见，所以自己画；读屏和界面测试看到的仍是系统开关。
struct HGSwitchStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        let on = configuration.isOn
        return Button { configuration.isOn.toggle() } label: {
            Capsule().fill(on ? HGTheme.primaryFill : HGTheme.surfaceHigh)
                .frame(width: 51, height: 31)
                .overlay(alignment: on ? .trailing : .leading) {
                    Circle().fill(on ? HGTheme.primaryText : Color.white)
                        .shadow(color: .black.opacity(0.18), radius: 1.5, y: 1)
                        .padding(2)
                }
                .animation(.snappy(duration: 0.2), value: on)
        }
        .buttonStyle(.plain)
        .accessibilityRepresentation { Toggle(isOn: configuration.$isOn) { configuration.label } }
    }
}

/// 外观：跟随系统 / 白天 / 夜晚（默认夜晚）。只设在窗口上，窗口下所有界面（含已弹出的页面）一起变。
enum HGAppearance: String, CaseIterable, Identifiable {
    case system, light, dark

    static let key = "hg.appearance.v1"
    var id: String { rawValue }
    var title: String {
        switch self {
        case .system: "跟随系统"
        case .light: "白天"
        case .dark: "夜晚"
        }
    }
    var interfaceStyle: UIUserInterfaceStyle {
        switch self {
        case .system: .unspecified
        case .light: .light
        case .dark: .dark
        }
    }

    /// 当前实际外观（跟随系统时取系统）：给不跟窗口走的局部界面（如播放页弹出的玻璃面板）对齐用
    @MainActor static func resolvedScheme(_ raw: String) -> ColorScheme {
        switch HGAppearance(rawValue: raw) ?? .dark {
        case .light: return .light
        case .dark: return .dark
        case .system:
            let s = (UIApplication.shared.connectedScenes.first as? UIWindowScene)?.screen.traitCollection.userInterfaceStyle
            return s == .light ? .light : .dark
        }
    }

    @MainActor static func applyToWindows(_ raw: String) {
        let style = (HGAppearance(rawValue: raw) ?? .dark).interfaceStyle
        for case let scene as UIWindowScene in UIApplication.shared.connectedScenes {
            for window in scene.windows where window.overrideUserInterfaceStyle != style {
                window.overrideUserInterfaceStyle = style
            }
        }
    }
}

struct HGCover: View {
    let url: URL?
    var body: some View {
        // 本地缓存（HGImageCache）：翻回来 / 重开 App 不再重新加载
        Color.clear
            .overlay { HGCachedImage(url: url) { Rectangle().fill(HGTheme.surfaceHigh).overlay(Image(systemName: "film").foregroundStyle(HGTheme.textTertiary)) } }
            .aspectRatio(3 / 4, contentMode: .fit)
        .clipShape(RoundedRectangle(cornerRadius: HGTheme.radius, style: .continuous))
    }
}

struct HGSeriesCard: View {
    let series: HGSeries
    var subtitle: String?
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HGCover(url: series.coverURL)
                .overlay(alignment: .bottomTrailing) {
                    if let n = series.episode_count, n > 0 {
                        Text("\(n) 集").font(.caption2.weight(.semibold)).monospacedDigit()
                            .padding(.horizontal, 6).padding(.vertical, 3)
                            .background(.black.opacity(0.55), in: Capsule())
                            .foregroundStyle(HGTheme.textPrimary).padding(6)
                    }
                }
            Text(series.series_title).font(.subheadline.weight(.medium)).foregroundStyle(HGTheme.textPrimary).lineLimit(2)
            if let subtitle { Text(subtitle).font(.caption).foregroundStyle(HGTheme.textSecondary).lineLimit(1) }
        }
    }
}

struct HGErrorView: View {
    let message: String
    let retry: () -> Void
    var body: some View {
        VStack(spacing: 12) {
            Image(systemName: "wifi.exclamationmark").font(.title2).foregroundStyle(HGTheme.textTertiary)
            Text(message).font(.footnote).foregroundStyle(HGTheme.textSecondary).multilineTextAlignment(.center)
            Button("重试", action: retry).buttonStyle(HGPrimaryButtonStyle(compact: true))
        }
        .padding(32).frame(maxWidth: .infinity)
    }
}
