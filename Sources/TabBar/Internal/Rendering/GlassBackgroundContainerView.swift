//
//  GlassBackgroundContainerView.swift
//  TabBar
//
//  Created by Sun on 2026/4/21.
//

import UIKit

/// 毛玻璃背景的外层容器视图。
///
/// - iOS 26+：使用 `UIGlassContainerEffect` 配合亮度范围控制容器。
/// - iOS 15–25：使用普通 `UIView` 作为内容容器。
@MainActor
final class GlassBackgroundContainerView: UIView {
    private let legacyContentView: UIView?
    private let nativeParamsView: EffectSettingsContainerView?
    private let nativeEffectView: UIVisualEffectView?

    /// 承载子内容的容器视图。
    var contentView: UIView {
        if let nativeEffectView {
            return nativeEffectView.contentView
        }
        return legacyContentView ?? self
    }

    override init(frame: CGRect) {
        if #available(iOS 26.0, *) {
            let effect = UIGlassContainerEffect()
            effect.spacing = 7.0
            let effectView = UIVisualEffectView(effect: effect)
            let paramsView = EffectSettingsContainerView(frame: .zero)
            paramsView.addSubview(effectView)
            nativeEffectView = effectView
            nativeParamsView = paramsView
            legacyContentView = nil
        } else {
            nativeEffectView = nil
            nativeParamsView = nil
            legacyContentView = UIView()
        }

        super.init(frame: frame)

        if let nativeParamsView {
            addSubview(nativeParamsView)
        } else if let legacyContentView {
            addSubview(legacyContentView)
        }
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        guard !alpha.isZero, !isHidden, isUserInteractionEnabled else { return nil }

        for view in contentView.subviews.reversed() {
            if let result = view.hitTest(convert(point, to: view), with: event), result.isUserInteractionEnabled {
                return result
            }
        }

        guard let result = contentView.hitTest(point, with: event), result !== contentView else {
            return nil
        }
        return result
    }

    /// 更新容器尺寸与外观。
    func update(size: CGSize, isDark: Bool, transition: ViewTransition) {
        let frame = CGRect(origin: .zero, size: size)
        if let nativeParamsView, let nativeEffectView {
            nativeEffectView.overrideUserInterfaceStyle = isDark ? .dark : .light
            if isDark {
                nativeParamsView.lumaMin = 0.0
                nativeParamsView.lumaMax = 0.15
            } else {
                nativeParamsView.lumaMin = 0.8
                nativeParamsView.lumaMax = 0.801
            }
            transition.setFrame(view: nativeParamsView, frame: frame)
            transition.animateView {
                nativeEffectView.frame = frame
            }
        } else if let legacyContentView {
            transition.setFrame(view: legacyContentView, frame: frame)
        }
    }
}
