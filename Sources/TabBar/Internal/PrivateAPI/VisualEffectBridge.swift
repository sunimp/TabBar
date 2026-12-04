//
//  VisualEffectBridge.swift
//  TabBar
//
//  Created by Sun on 2026/4/22.
//

import Foundation
import UIKit

// MARK: - EffectSettingsBridge

/// `UIView` 的私有亮度范围 API 桥接（配合 iOS 26+ `UIGlassEffect` / `UIGlassContainerEffect` 控制对比度）。
@MainActor
enum EffectSettingsBridge {
    private enum Obfuscated {
        /// "_setBackgroundLuminanceMin:"
        static let setLumaMin = "X3NldEJhY2tncm91bmRMdW1pbmFuY2VNaW46"
        /// "_setBackgroundLuminanceMax:"
        static let setLumaMax = "X3NldEJhY2tncm91bmRMdW1pbmFuY2VNYXg6"
    }

    private static let minSel = Selector(decode(Obfuscated.setLumaMin))
    private static let maxSel = Selector(decode(Obfuscated.setLumaMax))

    static func setLuminanceRange(view: UIView, min: CGFloat, max: CGFloat) {
        if view.responds(to: minSel) {
            _ = view.perform(minSel, with: NSNumber(value: Double(min)))
        }
        if view.responds(to: maxSel) {
            _ = view.perform(maxSel, with: NSNumber(value: Double(max)))
        }
    }

    private static func decode(_ base64: String) -> String {
        guard let data = Data(base64Encoded: base64),
              let string = String(data: data, encoding: .utf8)
        else { return "" }
        return string
    }
}

// MARK: - EffectSettingsContainerView

/// 亮度范围控制容器视图，限制内部玻璃效果的亮度输出范围。
@MainActor
final class EffectSettingsContainerView: UIView {
    var lumaMin: CGFloat = 0.0 {
        didSet { if lumaMin != oldValue { updateSettings() } }
    }

    var lumaMax: CGFloat = 1.0 {
        didSet { if lumaMax != oldValue { updateSettings() } }
    }

    override init(frame: CGRect) {
        super.init(frame: frame)
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    private func updateSettings() {
        EffectSettingsBridge.setLuminanceRange(view: self, min: lumaMin, max: lumaMax)
    }
}

// MARK: - VisualEffectBridge

/// `UIVisualEffectView` 内部子视图识别（供 `RestingBackgroundView` 隐藏内置 tint 视图）。
@MainActor
enum VisualEffectBridge {
    private enum Obfuscated {
        /// "VisualEffectSubview"
        static let subviewIdentifier = "VmlzdWFsRWZmZWN0U3Vidmlldw=="
    }

    private static let identifier = decode(Obfuscated.subviewIdentifier)

    static func isEffectSubview(_ view: UIView) -> Bool {
        view.description.contains(identifier)
    }

    private static func decode(_ base64: String) -> String {
        guard let data = Data(base64Encoded: base64),
              let string = String(data: data, encoding: .utf8)
        else { return "" }
        return string
    }
}
