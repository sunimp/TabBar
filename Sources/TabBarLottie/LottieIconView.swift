//
//  LottieIconView.swift
//  TabBarLottie
//
//  Created by Sun on 2026/12/4.
//

import Lottie
import TabBar
import UIKit

/// Lottie 动画图标视图，实现 `TabBarIconView` 协议。
///
/// 支持指定 Bundle 加载动画资源、动态着色、`.playOnce` 与 `.loop` 播放模式。
/// 使用主线程渲染引擎以确保与 Core Animation 容器动画同步。
@MainActor
public final class LottieIconView: UIView, TabBarIconView {
    private let config: TabBarItemAnimation
    private var animationView: LottieAnimationView?
    private var currentColor: UIColor?

    public init(animation: TabBarItemAnimation) {
        config = animation
        super.init(frame: .zero)
        loadAnimationIfNeeded()
    }

    @available(*, unavailable)
    public required init?(coder _: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    public func update(isSelected: Bool, style: TabBarStyle, size: CGSize) {
        loadAnimationIfNeeded()

        let rawColor = isSelected ? style.selectedTextColor : style.textColor
        let resolvedColor = rawColor.resolvedColor(with: traitCollection)
        if currentColor != resolvedColor {
            currentColor = resolvedColor
            animationView?.setValueProvider(
                ColorValueProvider(resolvedColor.lottieColorValue),
                keypath: AnimationKeypath(keypath: "**.Color")
            )
        }

        animationView?.frame = CGRect(origin: .zero, size: size)
    }

    public func playSelectionAnimation() {
        guard let animationView else { return }
        if config.playbackMode == .loop {
            if !animationView.isAnimationPlaying {
                animationView.play()
            }
        } else {
            animationView.currentProgress = 0.0
            animationView.play()
        }
    }

    private func loadAnimationIfNeeded() {
        guard animationView == nil else { return }

        let loaded: LottieAnimation? = if let bundle = config.bundle {
            LottieAnimation.named(config.name, bundle: bundle)
        } else {
            LottieAnimation.named(config.name, bundle: Bundle.main) ?? LottieAnimation.named(config.name)
        }

        guard let animation = loaded else { return }

        let view = LottieAnimationView(
            animation: animation,
            configuration: LottieConfiguration(renderingEngine: .mainThread)
        )
        let isLoop = config.playbackMode == .loop
        view.loopMode = isLoop ? .loop : .playOnce
        view.contentMode = .scaleAspectFit
        view.isUserInteractionEnabled = false
        view.currentProgress = isLoop ? 0.0 : 1.0
        addSubview(view)
        animationView = view

        if isLoop {
            view.play()
        }
    }
}
