//
//  TabBarItemAnimation.swift
//  TabBarLottie
//
//  Created by Sun on 2026/12/4.
//

import TabBar
import UIKit

// MARK: - TabBarItemAnimation

/// TabBar 项的 Lottie 动画配置（由可选模块 `TabBarLottie` 提供）。
public struct TabBarItemAnimation: Equatable, @unchecked Sendable {
    /// 动画播放模式。
    public enum PlaybackMode: Equatable, Sendable {
        /// 播放一次后停留在最后一帧。
        case playOnce
        /// 循环播放。
        case loop
    }

    /// Lottie 动画资源名称。
    public var name: String
    /// 查找动画资源的 Bundle；为 nil 时依次查找 `Bundle.main` 与默认 Bundle。
    public var bundle: Bundle?
    /// 动画视图相对于默认位置的偏移量，用于微调对齐。
    public var offset: CGPoint
    /// 播放模式，默认为 `.playOnce`。
    public var playbackMode: PlaybackMode

    public init(
        name: String,
        bundle: Bundle? = nil,
        offset: CGPoint = .zero,
        playbackMode: PlaybackMode = .playOnce
    ) {
        self.name = name
        self.bundle = bundle
        self.offset = offset
        self.playbackMode = playbackMode
    }

    /// 转换为核心库 `TabBarCustomIcon` 描述。
    public func makeCustomIcon() -> TabBarCustomIcon {
        let animation = self
        let bundleId = bundle?.bundleIdentifier ?? bundle?.bundlePath ?? "default"
        let modeId = playbackMode == .loop ? "loop" : "once"
        return TabBarCustomIcon(
            id: "lottie:\(bundleId):\(name):\(modeId)",
            offset: offset,
            makeView: {
                LottieIconView(animation: animation)
            }
        )
    }
}

// MARK: - TabBarItem + Lottie

extension TabBarItem {
    /// 使用 Lottie 动画配置创建 `TabBarItem` 的便捷构造器。
    public init(
        id: String = UUID().uuidString,
        title: String,
        image: UIImage? = nil,
        selectedImage: UIImage? = nil,
        badgeValue: String? = nil,
        animation: TabBarItemAnimation?,
        accessibilityIdentifier: String? = nil
    ) {
        self.init(
            id: id,
            title: title,
            image: image,
            selectedImage: selectedImage,
            badgeValue: badgeValue,
            customIcon: animation?.makeCustomIcon(),
            accessibilityIdentifier: accessibilityIdentifier
        )
    }
}
