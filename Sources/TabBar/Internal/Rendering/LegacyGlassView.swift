//
//  LegacyGlassView.swift
//  TabBar
//
//  Created by Sun on 2026/3/30.
//

import UIKit

private final class BackdropLayerDelegate: NSObject, CALayerDelegate {
    func action(for _: CALayer, forKey _: String) -> CAAction? {
        NSNull()
    }
}

/// iOS 26 以下的毛玻璃背景视图。
///
/// 优先通过 `CABackdropLayer` + 2pt 高斯模糊实现轻量清透模糊；
/// 若运行环境无法创建 `CABackdropLayer`，自动回退到系统 `UIVisualEffectView`。
@MainActor
final class LegacyGlassView: UIView {
    private struct Params: Equatable {
        let size: CGSize
        let cornerRadius: CGFloat
    }

    private var params: Params?
    private let backdropLayer: CALayer?
    private let backdropLayerDelegate = BackdropLayerDelegate()
    private let fallbackBlurView: UIVisualEffectView?

    override init(frame: CGRect) {
        let layer = CAFilterBridge.makeBackdropLayer()
        backdropLayer = layer
        fallbackBlurView = layer == nil ? UIVisualEffectView(effect: UIBlurEffect(style: .systemChromeMaterial)) : nil

        super.init(frame: frame)

        self.layer.cornerCurve = .circular
        clipsToBounds = true

        if let backdropLayer {
            self.layer.addSublayer(backdropLayer)
            backdropLayer.delegate = backdropLayerDelegate
            CAFilterBridge.setBackdropScale(backdropLayer, scale: 1.0)
            backdropLayer.rasterizationScale = 1.0
            if let blurFilter = CAFilterBridge.makeGaussianBlur() {
                blurFilter.setValue(2.0 as NSNumber, forKey: CAFilterInputKey.radius)
                backdropLayer.filters = [blurFilter]
            }
        } else if let fallbackBlurView {
            addSubview(fallbackBlurView)
        }
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func update(size: CGSize, cornerRadius: CGFloat, isDark: Bool, transition: ViewTransition) {
        fallbackBlurView?.overrideUserInterfaceStyle = isDark ? .dark : .light

        let nextParams = Params(size: size, cornerRadius: cornerRadius)
        guard params != nextParams else { return }
        params = nextParams

        transition.setCornerRadius(layer: layer, cornerRadius: cornerRadius)
        let boundsRect = CGRect(origin: .zero, size: size)
        if let backdropLayer {
            transition.setFrame(layer: backdropLayer, frame: boundsRect)
        } else if let fallbackBlurView {
            transition.setFrame(view: fallbackBlurView, frame: boundsRect)
        }
    }
}
