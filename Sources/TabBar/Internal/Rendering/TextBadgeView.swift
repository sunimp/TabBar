//
//  TextBadgeView.swift
//  TabBar
//
//  Created by Sun on 2026/4/21.
//

import UIKit

/// 文字角标视图，用于显示未读消息数等信息。
///
/// 使用原生圆角胶囊背景 + `UILabel` 渲染，避免手动离屏位图分配，
/// 并自动响应字体与动态颜色变化。
@MainActor
final class TextBadgeView: UIView {
    private let textLabel = UILabel()

    override init(frame: CGRect) {
        super.init(frame: frame)

        layer.cornerCurve = .continuous
        clipsToBounds = true

        textLabel.textAlignment = .center
        textLabel.numberOfLines = 1
        addSubview(textLabel)
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    /// 更新角标内容和样式，返回计算后的尺寸。
    ///
    /// 宽度至少等于高度，确保单字符时显示为正圆。
    func update(
        text: String,
        font: UIFont,
        background: UIColor,
        foreground: UIColor,
        insets: UIEdgeInsets,
        availableSize: CGSize,
        transition: ViewTransition
    ) -> CGSize {
        textLabel.text = text
        textLabel.font = font
        textLabel.textColor = foreground
        backgroundColor = background

        let rawSize = textLabel.sizeThatFits(availableSize)
        let textSize = CGSize(width: ceil(rawSize.width), height: ceil(rawSize.height))

        var size = CGSize(
            width: textSize.width + insets.left + insets.right,
            height: textSize.height + insets.top + insets.bottom
        )
        size.width = max(size.width, size.height)

        transition.setCornerRadius(layer: layer, cornerRadius: size.height * 0.5)

        let textFrame = CGRect(
            x: floorToScreenPixels((size.width - textSize.width) * 0.5, in: traitCollection),
            y: floorToScreenPixels((size.height - textSize.height) * 0.5, in: traitCollection),
            width: textSize.width,
            height: textSize.height
        )
        transition.setFrame(view: textLabel, frame: textFrame)

        return size
    }
}
