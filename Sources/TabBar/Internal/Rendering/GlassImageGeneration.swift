//
//  GlassImageGeneration.swift
//  TabBar
//
//  Created by Sun on 2026/4/21.
//

import UIKit

// MARK: - Legacy Glass Image

extension GlassBackgroundView {
    static func generateLegacyGlassImage(
        size: CGSize,
        inset: CGFloat,
        borderWidthFactor: CGFloat = 1.0,
        isDark: Bool,
        fillColor: UIColor
    ) -> UIImage {
        let innerSize = size == .zero ? CGSize(width: 2.0, height: 2.0) : size
        let canvasSize = CGSize(width: innerSize.width + inset * 2.0, height: innerSize.height + inset * 2.0)

        return UIGraphicsImageRenderer(size: canvasSize).image { ctx in
            let context = ctx.cgContext
            context.clear(CGRect(origin: .zero, size: canvasSize))

            let addOuterShadow: (CGFloat, UIColor) -> Void = { blur, shadowColor in
                context.beginTransparencyLayer(auxiliaryInfo: nil)
                context.saveGState()
                defer {
                    context.restoreGState()
                    context.endTransparencyLayer()
                }

                let spreadRect = CGRect(origin: CGPoint(x: inset, y: inset), size: innerSize).insetBy(dx: 0.25, dy: 0.25)
                let spreadPath = UIBezierPath(roundedRect: spreadRect, cornerRadius: min(spreadRect.width, spreadRect.height) * 0.5).cgPath

                context.setShadow(offset: .zero, blur: blur, color: shadowColor.cgColor)
                context.setFillColor(UIColor.black.cgColor)
                context.addPath(spreadPath)
                context.fillPath()

                let cleanRect = CGRect(origin: CGPoint(x: inset, y: inset), size: innerSize)
                let cleanPath = UIBezierPath(roundedRect: cleanRect, cornerRadius: min(cleanRect.width, cleanRect.height) * 0.5).cgPath
                context.setBlendMode(.copy)
                context.setFillColor(UIColor.clear.cgColor)
                context.addPath(cleanPath)
                context.fillPath()
                context.setBlendMode(.normal)
            }

            addOuterShadow(30.0, UIColor(white: 0.0, alpha: 0.045))
            addOuterShadow(20.0, UIColor(white: 0.0, alpha: 0.01))

            var alpha: CGFloat = 0.0
            var brightness: CGFloat = 0.0
            var saturation: CGFloat = 0.0
            fillColor.getHue(nil, saturation: &saturation, brightness: &brightness, alpha: &alpha)

            let innerImage = UIGraphicsImageRenderer(size: canvasSize).image { innerCtx in
                let cgContext = innerCtx.cgContext
                let baseRect = CGRect(origin: .zero, size: canvasSize).insetBy(dx: inset, dy: inset)

                cgContext.setFillColor(fillColor.cgColor)
                cgContext.fillEllipse(in: baseRect)

                let lineWidth: CGFloat = 0.8 * borderWidthFactor
                let baseAlpha: CGFloat = isDark ? 0.3 : 0.6
                let strokeColor: UIColor
                let blendMode: CGBlendMode

                if saturation == 0.0, abs(alpha - 0.7) < 0.1, !isDark {
                    blendMode = .normal
                    strokeColor = UIColor(white: 1.0, alpha: baseAlpha)
                } else if saturation <= 0.3, !isDark {
                    blendMode = .normal
                    strokeColor = UIColor(white: 1.0, alpha: 0.7 * baseAlpha)
                } else if brightness >= 0.2 {
                    let maxAlpha: CGFloat = isDark ? 0.7 : 0.8
                    blendMode = .overlay
                    strokeColor = UIColor(white: 1.0, alpha: max(0.5, min(1.0, maxAlpha * saturation)) * baseAlpha)
                } else {
                    blendMode = .normal
                    strokeColor = UIColor(white: 1.0, alpha: 0.5 * baseAlpha)
                }

                cgContext.setStrokeColor(strokeColor.cgColor)
                cgContext.addEllipse(in: baseRect)
                cgContext.clip()

                let strokeRect = baseRect.insetBy(dx: lineWidth * 0.5, dy: lineWidth * 0.5)
                cgContext.setBlendMode(blendMode)

                let radius = strokeRect.height * 0.5
                let smallerRadius = radius - lineWidth * 1.33
                cgContext.move(to: CGPoint(x: strokeRect.minX, y: strokeRect.minY + radius))
                cgContext.addArc(tangent1End: CGPoint(x: strokeRect.minX, y: strokeRect.minY), tangent2End: CGPoint(x: strokeRect.minX + radius, y: strokeRect.minY), radius: radius)
                cgContext.addLine(to: CGPoint(x: strokeRect.maxX - smallerRadius, y: strokeRect.minY))
                cgContext.addArc(tangent1End: CGPoint(x: strokeRect.maxX, y: strokeRect.minY), tangent2End: CGPoint(x: strokeRect.maxX, y: strokeRect.minY + smallerRadius), radius: smallerRadius)
                cgContext.addLine(to: CGPoint(x: strokeRect.maxX, y: strokeRect.maxY - radius))
                cgContext.addArc(tangent1End: CGPoint(x: strokeRect.maxX, y: strokeRect.maxY), tangent2End: CGPoint(x: strokeRect.maxX - radius, y: strokeRect.maxY), radius: radius)
                cgContext.addLine(to: CGPoint(x: strokeRect.minX + smallerRadius, y: strokeRect.maxY))
                cgContext.addArc(tangent1End: CGPoint(x: strokeRect.minX, y: strokeRect.maxY), tangent2End: CGPoint(x: strokeRect.minX, y: strokeRect.maxY - smallerRadius), radius: smallerRadius)
                cgContext.closePath()
                cgContext.strokePath()
            }
            innerImage.draw(in: CGRect(origin: .zero, size: canvasSize))
        }.stretchableImage(withLeftCapWidth: Int(canvasSize.width * 0.5), topCapHeight: Int(canvasSize.height * 0.5))
    }
}
