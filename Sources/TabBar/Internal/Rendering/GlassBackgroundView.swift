//
//  GlassBackgroundView.swift
//  TabBar
//
//  Created by Sun on 2026/3/30.
//

import UIKit

/// 胶囊毛玻璃背景视图。
///
/// - iOS 26+：使用系统原生 `UIGlassEffect` 配合亮度范围控制。
/// - iOS 15–25：使用 `LegacyGlassView`（`CABackdropLayer` + 高斯模糊）配合高光描边与投影前景图。
@MainActor
final class GlassBackgroundView: UIView {
    private struct Params: Equatable {
        let cornerRadius: CGFloat
        let isDark: Bool
        let isInteractive: Bool
    }

    private let nativeParamsView: EffectSettingsContainerView?
    private let nativeEffectView: UIVisualEffectView?
    private let legacyGlassView: LegacyGlassView?
    private let legacyForegroundView: UIImageView?
    private let legacyContentContainer: UIView?

    private var currentSize: CGSize = .zero
    private var params: Params?

    var contentView: UIView {
        if let nativeEffectView {
            return nativeEffectView.contentView
        }
        return legacyContentContainer ?? self
    }

    override init(frame: CGRect) {
        if #available(iOS 26.0, *) {
            let glassEffect = UIGlassEffect(style: .regular)
            glassEffect.isInteractive = false
            let effectView = UIVisualEffectView(effect: glassEffect)
            let paramsView = EffectSettingsContainerView(frame: .zero)
            paramsView.addSubview(effectView)

            nativeEffectView = effectView
            nativeParamsView = paramsView
            legacyGlassView = nil
            legacyForegroundView = nil
            legacyContentContainer = nil
        } else {
            nativeEffectView = nil
            nativeParamsView = nil
            legacyGlassView = LegacyGlassView(frame: .zero)
            legacyForegroundView = UIImageView()
            legacyContentContainer = UIView()
        }

        super.init(frame: frame)

        if let nativeParamsView {
            addSubview(nativeParamsView)
        }
        if let legacyGlassView {
            addSubview(legacyGlassView)
        }
        if let legacyForegroundView {
            legacyForegroundView.isUserInteractionEnabled = false
            addSubview(legacyForegroundView)
        }
        if let legacyContentContainer {
            addSubview(legacyContentContainer)
        }
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    override func hitTest(_ point: CGPoint, with event: UIEvent?) -> UIView? {
        guard isUserInteractionEnabled, !isHidden, alpha > 0.0 else { return nil }
        if let nativeEffectView {
            return nativeEffectView.hitTest(convert(point, to: nativeEffectView), with: event)
        }
        if let legacyContentContainer {
            return legacyContentContainer.hitTest(convert(point, to: legacyContentContainer), with: event)
        }
        return nil
    }

    func update(
        size: CGSize,
        cornerRadius: CGFloat,
        isDark: Bool,
        isInteractive: Bool = false,
        transition: ViewTransition
    ) {
        let frame = CGRect(origin: .zero, size: size)
        let shadowInset: CGFloat = 32.0
        let sizeChanged = currentSize != size
        currentSize = size

        let nextParams = Params(cornerRadius: cornerRadius, isDark: isDark, isInteractive: isInteractive)
        let appearanceChanged = params != nextParams
        params = nextParams

        if let nativeParamsView, let nativeEffectView {
            // 外观变化不依赖几何变化，保证同尺寸切换亮/暗色时立即同步。
            nativeEffectView.overrideUserInterfaceStyle = isDark ? .dark : .light
            transition.setFrame(view: nativeParamsView, frame: frame)

            if sizeChanged || appearanceChanged {
                transition.setCornerRadius(layer: nativeEffectView.layer, cornerRadius: cornerRadius)
                if transition.animation.isImmediate {
                    nativeEffectView.frame = frame
                } else {
                    transition.animateView {
                        nativeEffectView.frame = frame
                    }
                }
            }

            if #available(iOS 26.0, *), appearanceChanged {
                let glassEffect = UIGlassEffect(style: .regular)
                glassEffect.tintColor = isDark
                    ? UIColor(white: 1.0, alpha: 0.025)
                    : UIColor(white: 1.0, alpha: 0.1)
                glassEffect.isInteractive = isInteractive
                if transition.animation.isImmediate {
                    nativeEffectView.effect = glassEffect
                } else {
                    transition.animateView {
                        nativeEffectView.effect = glassEffect
                    }
                }

                if isDark {
                    nativeParamsView.lumaMin = 0.0
                    nativeParamsView.lumaMax = 0.15
                } else {
                    nativeParamsView.lumaMin = 0.8
                    nativeParamsView.lumaMax = 0.801
                }
            }
        } else {
            if let legacyGlassView {
                legacyGlassView.update(size: size, cornerRadius: cornerRadius, isDark: isDark, transition: transition)
                transition.setFrame(view: legacyGlassView, frame: frame)
            }
            if let legacyForegroundView {
                if appearanceChanged {
                    let fillColor = isDark
                        ? UIColor(white: 0.11, alpha: 0.85)
                        : UIColor(white: 1.0, alpha: 0.7)
                    legacyForegroundView.image = Self.generateLegacyGlassImage(
                        size: CGSize(width: cornerRadius * 2.0, height: cornerRadius * 2.0),
                        inset: shadowInset,
                        borderWidthFactor: 1.0,
                        isDark: isDark,
                        fillColor: fillColor
                    )
                }
                transition.setFrame(view: legacyForegroundView, frame: frame.insetBy(dx: -shadowInset, dy: -shadowInset))
            }
            if let legacyContentContainer {
                transition.setFrame(view: legacyContentContainer, frame: frame)
            }
        }
    }
}
