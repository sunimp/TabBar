//
//  PixelMetrics.swift
//  TabBar
//
//  Created by Sun on 2026/4/21.
//

import UIKit

/// 返回当前环境对应的屏幕像素密度（points per pixel），避免启动时一次性冻结 scale。
@MainActor
func currentDisplayScale(for traitCollection: UITraitCollection? = nil) -> CGFloat {
    if let scale = traitCollection?.displayScale, scale > 0.0 {
        return scale
    }
    if #available(iOS 17.0, *) {
        let scale = UITraitCollection.current.displayScale
        if scale > 0.0 {
            return scale
        }
    } else {
        let scale = UIScreen.main.scale
        if scale > 0.0 {
            return scale
        }
    }
    return 3.0
}

/// 将 point 值向下取整到最近的屏幕像素边界，避免亚像素渲染模糊。
@MainActor
func floorToScreenPixels(_ value: CGFloat, in traitCollection: UITraitCollection? = nil) -> CGFloat {
    let scale = currentDisplayScale(for: traitCollection)
    return floor(value * scale) / scale
}
