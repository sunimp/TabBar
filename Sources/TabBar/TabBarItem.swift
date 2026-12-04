//
//  TabBarItem.swift
//  TabBar
//
//  Created by Sun on 2026/4/20.
//

import UIKit

// MARK: - TabBarIconView

/// 可插拔的自定义 Tab 图标视图协议。
///
/// 实现此协议即可将任意自定义视图（如 Lottie、Rive、SF Symbol 动画等）接入 `TabBarItem`，
/// 无需让核心 `TabBar` 模块耦合第三方渲染库。
@MainActor
public protocol TabBarIconView: UIView {
    /// 更新图标的选中状态、主题样式与尺寸。
    func update(isSelected: Bool, style: TabBarStyle, size: CGSize)
    /// 选中该 tab 时播放一次交互动画。
    func playSelectionAnimation()
}

// MARK: - TabBarCustomIcon

/// 自定义图标描述模型，封装图标标识、尺寸偏移与视图工厂。
public struct TabBarCustomIcon: Equatable {
    /// 稳定标识，用于决定是否需要重建图标视图（例如动画名 + 播放模式）。
    public var id: String
    /// 图标尺寸（默认 48 × 48pt）。
    public var size: CGSize
    /// 图标相对于默认位置的偏移量，用于微调对齐。
    public var offset: CGPoint
    /// 图标视图构造工厂（每个 tab 会分别为未选中态和选中态各构造一个实例）。
    public var makeView: @MainActor () -> any TabBarIconView

    public init(
        id: String,
        size: CGSize = CGSize(width: 48.0, height: 48.0),
        offset: CGPoint = .zero,
        makeView: @escaping @MainActor () -> any TabBarIconView
    ) {
        self.id = id
        self.size = size
        self.offset = offset
        self.makeView = makeView
    }

    public static func == (lhs: TabBarCustomIcon, rhs: TabBarCustomIcon) -> Bool {
        lhs.id == rhs.id && lhs.size == rhs.size && lhs.offset == rhs.offset
    }
}

// MARK: - TabBarItem

/// TabBar 中单个 tab 的数据模型。
///
/// 每个 `TabBarItem` 描述一个 tab 的标题、图标、角标和自定义图标配置。
/// 与 `TabBarController` 中的子控制器通过数组索引一一对应。
public struct TabBarItem: Equatable {
    /// 用于内部视图复用的稳定标识符。
    ///
    /// 默认使用 UUID 自动生成。如果需要跨 `setItems` / `reloadTabBarItems` 调用保持视图复用
    /// （例如仅更新 `badgeValue` 而不重建视图），请传入稳定的 id。
    public var id: String

    /// tab 标题，显示在图标下方。为空字符串时不显示标题。
    public var title: String
    /// 未选中状态的图标。当 `customIcon` 不为 nil 时此属性被忽略。
    ///
    /// 若 `image.renderingMode` 为 `.automatic`，默认按 `.alwaysTemplate` 着色；
    /// 传入 `.withRenderingMode(.alwaysOriginal)` 时保留原图色彩（如多色图标 / 头像）。
    public var image: UIImage?
    /// 选中状态的图标。当 `customIcon` 不为 nil 时此属性被忽略。
    public var selectedImage: UIImage?
    /// 角标文本（如未读消息数）。为 nil 或空字符串时不显示角标。
    public var badgeValue: String?
    /// 可插拔自定义图标（如 `TabBarLottie` 提供的 Lottie 动画图标）。设置后会替代 `image` / `selectedImage`。
    public var customIcon: TabBarCustomIcon?
    /// 无障碍标识符，用于 UI 测试。
    public var accessibilityIdentifier: String?

    public init(
        id: String = UUID().uuidString,
        title: String,
        image: UIImage? = nil,
        selectedImage: UIImage? = nil,
        badgeValue: String? = nil,
        customIcon: TabBarCustomIcon? = nil,
        accessibilityIdentifier: String? = nil
    ) {
        self.id = id
        self.title = title
        self.image = image
        self.selectedImage = selectedImage
        self.badgeValue = badgeValue
        self.customIcon = customIcon
        self.accessibilityIdentifier = accessibilityIdentifier
    }
}
