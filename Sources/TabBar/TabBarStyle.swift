//
//  TabBarStyle.swift
//  TabBar
//
//  Created by Sun on 2026/3/30.
//

import UIKit

// MARK: - TabBarAppearance

/// TabBar 外观模式。
public enum TabBarAppearance: Equatable, Sendable {
    /// 自动跟随系统浅色 / 深色外观。
    case automatic
    /// 强制浅色。
    case light
    /// 强制深色。
    case dark
}

// MARK: - TabBarStyle

/// TabBar 的主题样式配置。
///
/// 定义了 TabBar 各元素的颜色、字体与尺寸。
/// 预置 `.automatic`（跟随系统）、`.default`（亮色）和 `.dark`（暗色）三套主题。
public struct TabBarStyle: Equatable {
    /// 控制器背景色（TabBar 后方的页面背景）。
    public var backgroundColor: UIColor
    /// 未选中状态的图标颜色（UIImage 模板模式生效；`.alwaysOriginal` 保持原色）。
    public var iconColor: UIColor
    /// 选中状态的图标颜色（UIImage 模板模式生效；`.alwaysOriginal` 保持原色）。
    public var selectedIconColor: UIColor
    /// 未选中状态的标题和自定义/动画图标颜色。
    public var textColor: UIColor
    /// 选中状态的标题和自定义/动画图标颜色。
    public var selectedTextColor: UIColor
    /// 角标背景色。
    public var badgeBackgroundColor: UIColor
    /// 角标文字颜色。
    public var badgeTextColor: UIColor
    /// 标题字体（支持 Dynamic Type 时传入 `UIFontMetrics` 缩放后的字体）。
    public var titleFont: UIFont
    /// 角标字体。
    public var badgeFont: UIFont
    /// 单个横向 tab 项高度（默认 56pt）。
    public var itemHeight: CGFloat
    /// 胶囊内边距（默认 4pt）。
    public var innerInset: CGFloat
    /// 横向胶囊最大宽度（默认 500pt）。
    public var maxBarWidth: CGFloat
    /// 外观模式（自动 / 亮色 / 深色）。
    public var appearance: TabBarAppearance

    /// 是否强制暗色外观（与 `appearance` 同步，兼容旧用法）。
    public var isDark: Bool {
        get { appearance == .dark }
        set { appearance = newValue ? .dark : .light }
    }

    /// 结合当前 `UITraitCollection` 解析最终是否为暗色外观。
    public func resolvedIsDark(for traitCollection: UITraitCollection) -> Bool {
        switch appearance {
        case .automatic:
            traitCollection.userInterfaceStyle == .dark
        case .light:
            false
        case .dark:
            true
        }
    }

    public init(
        backgroundColor: UIColor = .systemBackground,
        iconColor: UIColor = UIColor(red: 0.6, green: 0.6, blue: 0.65, alpha: 1.0),
        selectedIconColor: UIColor = UIColor(red: 0.0, green: 0.48, blue: 1.0, alpha: 1.0),
        textColor: UIColor = UIColor(red: 0.6, green: 0.6, blue: 0.65, alpha: 1.0),
        selectedTextColor: UIColor = UIColor(red: 0.0, green: 0.48, blue: 1.0, alpha: 1.0),
        badgeBackgroundColor: UIColor = UIColor(red: 1.0, green: 0.23, blue: 0.19, alpha: 1.0),
        badgeTextColor: UIColor = .white,
        titleFont: UIFont = .systemFont(ofSize: 10.0, weight: .semibold),
        badgeFont: UIFont = .systemFont(ofSize: 13.0, weight: .regular),
        itemHeight: CGFloat = 56.0,
        innerInset: CGFloat = 4.0,
        maxBarWidth: CGFloat = 500.0,
        appearance: TabBarAppearance = .light
    ) {
        self.backgroundColor = backgroundColor
        self.iconColor = iconColor
        self.selectedIconColor = selectedIconColor
        self.textColor = textColor
        self.selectedTextColor = selectedTextColor
        self.badgeBackgroundColor = badgeBackgroundColor
        self.badgeTextColor = badgeTextColor
        self.titleFont = titleFont
        self.badgeFont = badgeFont
        self.itemHeight = itemHeight
        self.innerInset = innerInset
        self.maxBarWidth = maxBarWidth
        self.appearance = appearance
    }

    /// 自动跟随系统浅色 / 深色外观的主题。
    public static var automatic: TabBarStyle {
        let unselected = UIColor { traits in
            traits.userInterfaceStyle == .dark
                ? UIColor(red: 0.55, green: 0.55, blue: 0.58, alpha: 1.0)
                : UIColor(red: 0.6, green: 0.6, blue: 0.65, alpha: 1.0)
        }
        let selected = UIColor { traits in
            traits.userInterfaceStyle == .dark
                ? UIColor(red: 0.35, green: 0.58, blue: 1.0, alpha: 1.0)
                : UIColor(red: 0.0, green: 0.48, blue: 1.0, alpha: 1.0)
        }
        return TabBarStyle(
            backgroundColor: .systemBackground,
            iconColor: unselected,
            selectedIconColor: selected,
            textColor: unselected,
            selectedTextColor: selected,
            badgeBackgroundColor: UIColor(red: 1.0, green: 0.23, blue: 0.19, alpha: 1.0),
            badgeTextColor: .white,
            appearance: .automatic
        )
    }

    /// 默认亮色主题。
    public static var `default`: TabBarStyle {
        TabBarStyle(
            backgroundColor: .systemBackground,
            iconColor: UIColor(red: 0.6, green: 0.6, blue: 0.65, alpha: 1.0),
            selectedIconColor: UIColor(red: 0.0, green: 0.48, blue: 1.0, alpha: 1.0),
            textColor: UIColor(red: 0.6, green: 0.6, blue: 0.65, alpha: 1.0),
            selectedTextColor: UIColor(red: 0.0, green: 0.48, blue: 1.0, alpha: 1.0),
            badgeBackgroundColor: UIColor(red: 1.0, green: 0.23, blue: 0.19, alpha: 1.0),
            badgeTextColor: .white,
            appearance: .light
        )
    }

    /// 暗色主题。
    public static var dark: TabBarStyle {
        TabBarStyle(
            backgroundColor: UIColor(red: 0.11, green: 0.11, blue: 0.12, alpha: 1.0),
            iconColor: UIColor(red: 0.55, green: 0.55, blue: 0.58, alpha: 1.0),
            selectedIconColor: UIColor(red: 0.35, green: 0.58, blue: 1.0, alpha: 1.0),
            textColor: UIColor(red: 0.55, green: 0.55, blue: 0.58, alpha: 1.0),
            selectedTextColor: UIColor(red: 0.35, green: 0.58, blue: 1.0, alpha: 1.0),
            badgeBackgroundColor: UIColor(red: 1.0, green: 0.23, blue: 0.19, alpha: 1.0),
            badgeTextColor: .white,
            appearance: .dark
        )
    }
}
