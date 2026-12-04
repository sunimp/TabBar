//
//  AnimationSupport.swift
//  TabBar
//
//  Created by Sun on 2026/4/21.
//

import UIKit

// MARK: - 模拟器动画速度系数

#if targetEnvironment(simulator)
    /// 模拟器调试辅助，返回动画拖拽系数（Slow Animations 开启时 > 1）。
    @_silgen_name("UIAnimationDragCoefficient") private func UIAnimationDragCoefficient() -> Float
#endif

/// 内部 Spring 曲线标识（用于 `CALayer.makeAnimation` 分流）。
let kCAMediaTimingFunctionSpring = "TabBarSpringCurve"

// MARK: - CALayerAnimationDelegate

/// `CAAnimation` 的 delegate 封装，用于在动画完成时执行回调。
///
/// 通过 keyPath 匹配确保回调只响应对应的动画，避免同一 layer 上多个动画的回调混淆。
@objc private final class CALayerAnimationDelegate: NSObject, CAAnimationDelegate {
    private let keyPath: String?
    var completion: ((Bool) -> Void)?

    init(animation: CAAnimation, completion: ((Bool) -> Void)?) {
        if let animation = animation as? CABasicAnimation {
            keyPath = animation.keyPath
        } else {
            keyPath = nil
        }
        self.completion = completion
        super.init()
    }

    @objc func animationDidStop(_ anim: CAAnimation, finished flag: Bool) {
        if let anim = anim as? CABasicAnimation, anim.keyPath != keyPath {
            return
        }
        if let completion {
            completion(flag)
            self.completion = nil
        }
    }
}

extension CAAnimation {
    var completion: ((Bool) -> Void)? {
        get {
            (delegate as? CALayerAnimationDelegate)?.completion
        }
        set {
            if let delegate = delegate as? CALayerAnimationDelegate {
                delegate.completion = newValue
            } else {
                delegate = CALayerAnimationDelegate(animation: self, completion: newValue)
            }
        }
    }
}

extension UIView {
    /// 动画时长系数。模拟器开启 Slow Animations 时返回拖拽系数，真机始终为 1.0。
    static var animationDurationFactor: Double {
        #if targetEnvironment(simulator)
            Double(UIAnimationDragCoefficient())
        #else
            1.0
        #endif
    }
}

/// 是否支持 ProMotion（120Hz）。
private let supportsHighFrameRate: Bool =
    Bundle.main.object(forInfoDictionaryKey: "CADisableMinimumFrameDurationOnPhone") as? Bool ?? false

/// 为动画设置 ProMotion 高帧率（120Hz，公开 `CAFrameRateRange` API）。
///
/// 仅在 Info.plist 中声明了 `CADisableMinimumFrameDurationOnPhone = true` 时生效。
/// opacity 动画不需要高帧率，跳过处理。
func adjustFrameRate(animation: CAAnimation) {
    guard supportsHighFrameRate else { return }
    if let animation = animation as? CABasicAnimation, animation.keyPath == "opacity" {
        return
    }
    animation.preferredFrameRateRange = CAFrameRateRange(minimum: 30.0, maximum: 120.0, preferred: 120.0)
}
