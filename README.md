# TabBar

[![CI](https://github.com/sunimp/TabBar/actions/workflows/ci.yml/badge.svg)](https://github.com/sunimp/TabBar/actions/workflows/ci.yml)
[![SwiftPM](https://img.shields.io/badge/SwiftPM-compatible-brightgreen.svg)](https://swift.org/package-manager/)
[![License](https://img.shields.io/badge/license-MIT-blue.svg)](LICENSE)

UIKit 自定义 TabBar，支持浮动胶囊、液态选中效果、角标和 Lottie 图标动画，并适配 iPhone Duo 的侧边纵向布局。

## 特性

- iOS 15+、Swift 6 严格并发、Swift Package Manager。
- 核心库 `TabBar` **零第三方依赖**，独立可选模块 `TabBarLottie` 提供 Lottie 动画图标支持。
- 支持 `UIImage`（兼容模板着色与 `.alwaysOriginal` 原色图）、可插拔自定义图标协议 `TabBarIconView` 与自定义 `Bundle` 加载。
- 预置 `.automatic`（自动跟随系统浅色/深色）、`.default`、`.dark` 与可定制字体、尺寸、圆角内边距样式；支持 RTL 布局。
- 选中、重选、双击和长按回调。
- iPhone Duo 适配：跟随系统纵向栏轨道、避让摄像头与折叠区域、双栏 Demo。

## 安装

在 Xcode 中添加：

```text
https://github.com/sunimp/TabBar.git
```

或在 `Package.swift` 中添加：

```swift
.package(url: "https://github.com/sunimp/TabBar.git", from: "0.3.0")
```

按需链接 product：
- `TabBar`：核心组件，零第三方依赖。
- `TabBarLottie`（可选）：接入 `lottie-ios` 动画图标时额外链接。

> **注意**：为实现与系统一致的液态玻璃透镜与低版本毛玻璃效果，内部在运行时使用了少量私有 UIKit / QuartzCore API（如 `_UILiquidLensView`、`CABackdropLayer`、`CAFilter`），不可用时会自动降级到公开 API 实现。上架 App Store 前请自行评估审核风险。

## 快速开始

```swift
import TabBar
import UIKit

let controller = TabBarController()
controller.setViewControllers(
    [UIViewController(), UIViewController()],
    items: [
        TabBarItem(title: "首页", image: UIImage(systemName: "house")),
        TabBarItem(title: "设置", image: UIImage(systemName: "gear")),
    ]
)
```

主要类型：`TabBarController`、`TabBarView`、`TabBarItem`、`TabBarIconView`、`TabBarStyle`、`TabBarItemAnimation`（`TabBarLottie`）。

## iPhone Duo

使用 iOS 27.1 SDK（Xcode 27.1+）构建时，`TabBarController` 按 [Designing for iPhone Duo](https://developer.apple.com/design/human-interface-guidelines/designing-for-iphone-duo) 自动适配，无需额外配置：

| 姿态 | TabBar 布局 |
| --- | --- |
| 闭合外屏（任意方向） | 纵向，位于系统纵向栏轨道底部，与摄像头、状态栏同列 |
| 展开内屏横握 | 纵向，位于屏幕侧边，与状态栏同列；分屏时位于本 App 一侧的系统纵向栏列 |
| 展开内屏竖握 | 横向，位于底部 |

- 纵向与否、所在侧和轨道 frame 均来自系统：`UITraitCollection.verticalBarEdge` 与 window 上的 `UIView.layoutGuide(for: .bar(onEdge:extent:))`。轨道宽 48pt，与系统纵向栏按钮一致；纵向时只显示图标。
- 纵向时长按以轨道为中心整体放大，item 恢复「图标 + 标题」样式，上下滑动切换高亮，松手选中并收起；展开覆盖在内容之上，不改变 safe area，也不回调 `didLongPress`。横向布局交互不受影响。
- 横向布局按 `reservedRegions(kind:)` 避开摄像头遮挡和折叠区域。
- TabBar 通过子控制器的 `additionalSafeAreaInsets` 避让；内容请约束到 `safeAreaLayoutGuide`，不要贴 `view` 边缘。
- 双栏布局推荐 `UISplitViewController`。Demo 的聊天、设置仅在 Duo 展开内屏（横纵 size class 均为 regular）显示列表 + 详情双栏；其它 iPhone 与 Duo 外屏为单栏，详情使用系统 push/pop，TabBar 随前一页一起移出。

## Demo

打开 `Demo/TabBarDemo.xcodeproj`，运行 `TabBarDemo` scheme。

| iOS 15+ 亮色 | iOS 15+ 暗色 |
| --- | --- |
| <img src="Screenshots/ios15+_light.png" alt="iOS 15+ 亮色" width="280"> | <img src="Screenshots/ios15+_dark.png" alt="iOS 15+ 暗色" width="280"> |

| iOS 26+ 亮色 | iOS 26+ 暗色 |
| --- | --- |
| <img src="Screenshots/ios26+_light.png" alt="iOS 26+ 亮色" width="280"> | <img src="Screenshots/ios26+_dark.png" alt="iOS 26+ 暗色" width="280"> |

iPhone Duo（Xcode Device Hub）：

| 闭合外屏 · 竖握 | 闭合外屏 · 横握 |
| --- | --- |
| <img src="Screenshots/iphone-duo-closed-1.png" alt="iPhone Duo 闭合外屏竖握" width="280"> | <img src="Screenshots/iphone-duo-closed-2.png" alt="iPhone Duo 闭合外屏横握" width="390"> |

| 展开内屏 · 横握 | 展开内屏 · 竖握 |
| --- | --- |
| <img src="Screenshots/iphone-duo-open-1.png" alt="iPhone Duo 展开内屏横握" width="390"> | <img src="Screenshots/iphone-duo-open-2.png" alt="iPhone Duo 展开内屏竖握" width="280"> |

| 半折叠 |
| --- |
| <img src="Screenshots/iphone-duo-open-3.png" alt="iPhone Duo 半折叠" width="390"> |

| 展开内屏 · 分屏右侧 | 展开内屏 · 分屏左侧 |
| --- | --- |
| <img src="Screenshots/iphone-duo-open-4.png" alt="iPhone Duo 展开内屏分屏右侧" width="390"> | <img src="Screenshots/iphone-duo-open-5.png" alt="iPhone Duo 展开内屏分屏左侧" width="390"> |

闭合外屏：TabBar 纵向位于摄像头所在列，摄像头在上时贴轨道底部、在下时位于摄像头上方。展开内屏横握及半折叠：会话列表与详情双栏，TabBar 位于状态栏所在列。展开内屏分屏：TabBar 位于本 App 一侧的系统纵向栏列，与另一侧 App 的纵向栏对称。展开内屏竖握：TabBar 回到底部横向。

## 验证

CI 在 GitHub Actions 上使用 Xcode 26.6（macos-26）与 Xcode 27.1（xcode-27，preview 镜像）运行测试并构建 Demo。iPhone Duo 相关代码以 `#if compiler(>=6.4)` 隔离，只有 Xcode 27.1 会编译这部分，26.6 用于确认旧工具链仍可编译。iPhone Duo 姿态需本地使用 Xcode 27.1+ 的 Device Hub 验证。

运行测试：

```bash
xcodebuild test \
  -scheme TabBar-Package \
  -destination "platform=iOS Simulator,id=${DESTINATION_ID}"
```

构建 Demo：

```bash
xcodebuild build \
  -project Demo/TabBarDemo.xcodeproj \
  -scheme TabBarDemo \
  -destination "generic/platform=iOS Simulator" \
  CODE_SIGNING_ALLOWED=NO
```

如需重新生成 Demo 工程：

```bash
cd Demo && xcodegen generate
```

## License

MIT，详见 [LICENSE](LICENSE)。
