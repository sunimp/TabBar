# 更新日志

本文件记录项目的重要变更。

格式参考 [Keep a Changelog](https://keepachangelog.com/en/1.1.0/)，版本号遵循语义化版本。

## [Unreleased]

## [0.3.0] - 2026-12-04

### 新增

- 拆出独立可选模块 `TabBarLottie`，核心 `TabBar` 零第三方依赖；新增可插拔图标协议 `TabBarIconView` 与 `TabBarCustomIcon`，`TabBarItemAnimation` 支持指定 `Bundle`。
- `TabBarStyle` 新增 `.automatic`（自动跟随系统浅色/深色外观），开放 `titleFont`、`badgeFont`、`itemHeight`、`innerInset`、`maxBarWidth` 定制；支持 RTL 布局与 `UIImage.renderingMode` 原色图标。
- `TabBarController` 转发 `childForStatusBarStyle`、`childForStatusBarHidden`、`childForHomeIndicatorAutoHidden` 与 `supportedInterfaceOrientations`，并新增 `TabBarControllerDelegate.tabBarController(_:didLongPress:at:)`。
- 液态透镜升级：引入 120Hz 关键帧运动与形变规划（`LensFlexDynamics` / `LensMotionPlanner`）、自建 `destOut` `punchoutView`、0.22s 最短抬起滞留时间及 iOS 27 `RestingBackgroundView` 参数，彻底移除 `CADisplayLink` 轮询。

### 修复

- 修复 `TabBarController.selectedIndex` 赋值未同步 `tabBar.selectedIndex`、`TabBarView.setSelectedIndex(_:animated: false)` 仍带动画、`TabBarItemAnimation.playbackMode` 未透传、无双击回调时 `overrideSelectedItemId` 未清理、双击 `Timer` 在滚动时被阻塞、快速切 Tab 动画竞态、隐藏/禁用共享 `alpha` 冲突及 `TabSelectionRecognizer.translation(in:)` 坐标系问题。
- 修复液态透镜反射调用缺少 `responds(to:)` 保护与 `alloc`/`init` ARC 所有权隐患，以及复合 `transform` 动画与系统分解动画冲突产生的 Core Animation 警告。
- Demo：修复双栏与外层导航栏重复观察同一 `UIScrollView` 警告，以及 `SettingsViewController` 离窗 `reloadData` 警告。

### 变更

- 升级至 Swift 6 严格并发模式，移除历史移植残留的死代码与冗余抽象（`DisplayLinkDriver`、`ImageDrawing`、`SpringTimingBridge`、`RuntimeBridge`、`MonochromaticBridge`、`TabBarStyle` 未使用属性等），拆分 `TabBarItemContentView`。
- README 补充 `TabBarLottie` 可选接入方式、私有 API 使用说明与 `TabBar-Package` 测试 scheme。

## [0.2.1] - 2026-10-28

### 新增

- iPhone Duo 纵向 TabBar 长按以轨道为中心整体放大并显示标题，手指上下滑动切换高亮，松手选中并收起；横向 TabBar 交互不变（#4）。

### 修复

- iPhone Duo 分屏位于左侧时纵向 TabBar 偏离系统纵向栏所在列（#3）。

### 变更

- README 补充 iPhone Duo 展开内屏分屏截图（本 App 位于左侧、右侧）。

## [0.2.0] - 2026-10-27

### 新增

- iPhone Duo 适配：纵向 TabBar 跟随系统纵向栏轨道（宽 48pt），闭合外屏与摄像头同列、展开内屏横握与状态栏同列、展开内屏竖握回到底部横向；横向布局避开摄像头与折叠区域。
- Demo：聊天、设置在 Duo 展开内屏显示列表 + 详情双栏，其它 iPhone 为标准 push/pop。

### 修复

- 后台切换浅色/深色后，回到前台 TabBar 外观未同步（#1）。
- Duo 姿态切换后纵向 TabBar 首帧位置与宽度错误。
- Demo：大标题不跟随滚动、持续下拉回弹失效、会话列表标题缺失；设置页 Duo 上分组卡片无圆角、图标与详情文字不显示；单栏 push 时 TabBar 未随前一页移出。

### 变更

- Demo 移除自定义导航栏，全部使用系统导航栏；设置「外观」增加未读红点。
- CI 改为 Xcode 26.6 / 27.1 双版本测试并构建 Demo，27.1 覆盖 iPhone Duo 代码。
- 补充公开发布所需的仓库元信息与文档。

## [0.1.0]

- 首个版本：浮动胶囊 TabBar、液态选中效果、角标与 Lottie 图标动画。

[Unreleased]: https://github.com/sunimp/TabBar/compare/0.3.0...HEAD
[0.3.0]: https://github.com/sunimp/TabBar/compare/0.2.1...0.3.0
[0.2.1]: https://github.com/sunimp/TabBar/compare/0.2.0...0.2.1
[0.2.0]: https://github.com/sunimp/TabBar/compare/0.1.0...0.2.0
[0.1.0]: https://github.com/sunimp/TabBar/releases/tag/0.1.0
