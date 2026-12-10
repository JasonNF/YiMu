<p align="center"><img src="docs/brand/app-icon.png" width="112" alt="一幕"></p>

# 一幕 · YiMu

一幕是用 SwiftUI 开发的第三方红果短剧客户端，支持 iPhone、iPhone Duo 和 iPad。

在设置的「关于」区域手动检查[正式版本](https://github.com/JasonNF/YiMu/releases)。使用未签名 IPA 时需自行签名。遇到问题可在 [GitHub Issues](https://github.com/JasonNF/YiMu/issues) 反馈。

## 功能

**全新首页（两套主题可切）**
- **奈飞主题**（默认）：热播前五轮播，整页底色跟着封面主色变；下面一排排横向滑动：继续观看、我的追剧、今日热播 Top 10（描边大数字）、各个榜单。
- 顶部分区：全部 / 真人剧 / 漫剧 / AI 剧 / 系列剧 / 西饭 / 河马。按屏幕宽度自动排，放不下的收进「类别」菜单。选中的分区字变色，其他分区照常显示。
- 往下滑时分区栏收起，往上滑时弹回来。折叠屏展开后，顶部那一行和右上角的时间对齐。
- **红果主题**：官方剧场同款的两列大卡瀑布流。在「设置 → 首页主题」里切换。

**搜索**
- 没输入时显示「热门搜索」和「为你推荐」，推荐的剧点右边的播放键直接开播。
- 边打字边出联想，剧名带封面和热度，演员带参演作品数。
- 搜索结果都有封面；粘贴红果分享链接也能直接打开那部剧。

**推荐**
- 竖滑一屏一部，后台提前备好，点进来就播；顶部频道：关注 / 合集 / 漫剧 / 真人剧 / 推荐。
- 右侧按钮栏和首页菜单一样宽；从首页进推荐、再退回首页，按钮栏从菜单的位置长出来、再缩回去，切换不突兀。

**播放**
- 竖滑切集，起播大约 0.5 秒；横滑快进快退（带预览）、长按加速、倍速、画中画。
- 清晰度：自动（按网速）/ 1080P / 720P / 480P / 360P，选一次全局记住。
- 黑边环境光：画面两侧的黑边会透出画面颜色的光（关 / 亮 / 中 / 暗 / 很暗）。
- 「更多」面板是液态玻璃效果：选集、弹幕、极简模式、铺满全屏、沉浸式、投到电视、倍速、弹幕密度 / 透明度 / 字号。
- 分集评论显示真实昵称和头像，滑到底自动加载更多。
- 听书模式：退出 App 后继续出声（默认关）。

**账号**
- 手机号 + 验证码登录，或扫码登录红果账号。
- 登录后同步个性化推荐、云端观看记录、收藏、预约。观看记录按账号分开存，换号各看各的。

**投屏与扫码**
- 在播放页点「更多 → 投到电视」，选择同一局域网内的 AirPlay 或 DLNA 设备。
- 在「我的」点「扫一扫」，或长按桌面图标打开扫码，识别红果剧集分享链接。

**折叠屏 / iPad**
- 桌面半折：上半屏放视频，下半屏是操作台（滑动快进 / 上下切换、弹幕、环境光投影）。
- 书本半折：左边放视频，右边常驻选集。
- 外屏、内屏、横竖屏都单独调过布局。

**我的 / 设置**
- 官方同款排版：头像、红果号、关注 / 粉丝 / 获赞；历史、收藏、点赞、预约。
- 设置页按 iOS 设置的样式分组：外观（首页主题）、播放（环境光 / 弹幕 / 听书）、存储、反馈、关于。
- 封面和头像缓存在本地，翻回来或重新打开 App 不用重新加载。「缓存管理」里能看到占了多少空间，一键清理。
- 关于页：版本、检查更新、开源致谢。

## 目录结构

- `Vendor/lvguo/`：绿果 Rust 核心（全集列表、取流、本地解密流），`YiMu/Core/LVCore.swift` 是它的 Swift 封装
- `core/upstream/`：取源核心（签名 / 设备注册 / 目录 / 搜索 / 取源），原样搬运自上游，只改了 transport 路径，版本见 `core/UPSTREAM_COMMIT`
- `core/account-feed.cjs`、`core/catalog-more.cjs`、`core/phone-login.cjs`：账号推荐流、云端记录、手机号登录、分集评论、搜索联想、扫码登录电视
- `core/shims/`：Node 内置模块在 JavaScriptCore 里的替身
- `core/entry.js`：导出给 Swift 调用的 `HG.*` 接口
- `YiMu/Core/HGCore.swift`：JSContext 宿主 + Native.*（网络、AES、摘要、gzip、计时器）
- `YiMu/Core/HGCencDecryptor.swift`：CENC AES-CTR MP4 解密

改代码前要知道的约束和已知问题见 [维护备忘](docs/maintenance-notes.md)。

## 本地构建

使用 Xcode 打开工程。首次构建前在仓库根目录准备依赖，修改工程配置后用 XcodeGen 从 `project.yml` 重新生成工程。

```sh
npm ci --prefix core
node core/build.cjs
xcodebuild -project YiMu.xcodeproj -scheme YiMu -configuration Debug -destination 'generic/platform=iOS Simulator' CODE_SIGNING_ALLOWED=NO build
```

## 打包

用 Xcode 构建 Release 真机版本后，指定生成的应用和空输出目录。脚本会检查 arm64 架构，生成未签名 IPA 和本地校验文件。

```sh
python3 scripts/package_unsigned.py /path/to/YiMu.app build/ipa
```

## 隐私与许可

本项目与内容平台无隶属关系，视频和图文版权归相应权利人所有。请遵守平台协议，使用自己的账号访问有权使用的内容。

[隐私说明](PRIVACY.md) · [GPL-3.0-only](LICENSE) · [来源与致谢](NOTICE)
