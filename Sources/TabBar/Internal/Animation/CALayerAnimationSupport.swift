//
//  CALayerAnimationSupport.swift
//  TabBar
//
//  Created by Sun on 2026/4/21.
//

import UIKit

@MainActor
private func makeSpringAnimation(_ keyPath: String, duration: Double) -> CASpringAnimation {
    let animation = CASpringAnimation(keyPath: keyPath)
    if #available(iOS 26.0, *) {
        animation.mass = 1.0
        animation.stiffness = 555.027
        animation.damping = 47.118
        animation.duration = duration
        animation.allowsOverdamping = false
        animation.preferredFrameRateRange = CAFrameRateRange(minimum: 80.0, maximum: 120.0, preferred: 120.0)
    } else {
        animation.mass = 3.0
        animation.stiffness = 1000.0
        animation.damping = 500.0
        animation.duration = 0.5
    }
    animation.timingFunction = CAMediaTimingFunction(name: .linear)
    return animation
}

@MainActor
private func makeSpringBounceAnimation(_ keyPath: String, _ initialVelocity: CGFloat, _ damping: CGFloat) -> CASpringAnimation {
    let animation = CASpringAnimation(keyPath: keyPath)
    animation.mass = 5.0
    animation.stiffness = 900.0
    animation.damping = damping
    animation.initialVelocity = initialVelocity
    animation.duration = animation.settlingDuration
    animation.timingFunction = CAMediaTimingFunction(name: .linear)
    return animation
}

@MainActor
extension CALayer {
    func makeAnimation(
        from: Any?,
        to: Any,
        keyPath: String,
        timingFunction: String,
        duration: Double,
        delay: Double = 0.0,
        mediaTimingFunction: CAMediaTimingFunction? = nil,
        removeOnCompletion: Bool = true,
        additive: Bool = false,
        completion: ((Bool) -> Void)? = nil
    ) -> CAAnimation {
        let factor = Float(UIView.animationDurationFactor)
        let baseSpeed: Float = (factor != 0 && factor != 1) ? (1.0 / factor) : 1.0

        if timingFunction == kCAMediaTimingFunctionSpring {
            if duration == 0.5 {
                let animation = makeSpringAnimation(keyPath, duration: duration)
                animation.fromValue = from
                animation.toValue = to
                animation.isRemovedOnCompletion = removeOnCompletion
                animation.fillMode = .forwards
                animation.completion = completion
                animation.speed = baseSpeed * Float(animation.duration / duration)
                animation.isAdditive = additive
                if !delay.isZero {
                    animation.beginTime = convertTime(CACurrentMediaTime(), from: nil) + delay * UIView.animationDurationFactor
                    animation.fillMode = .both
                }
                adjustFrameRate(animation: animation)
                return animation
            } else {
                let animation = CABasicAnimation(keyPath: keyPath)
                animation.fromValue = from
                animation.toValue = to
                animation.duration = duration
                animation.timingFunction = CAMediaTimingFunction(controlPoints: 0.380, 0.700, 0.125, 1.000)
                animation.isRemovedOnCompletion = removeOnCompletion
                animation.fillMode = .forwards
                animation.speed = baseSpeed
                animation.isAdditive = additive
                animation.completion = completion
                if !delay.isZero {
                    animation.beginTime = convertTime(CACurrentMediaTime(), from: nil) + delay * UIView.animationDurationFactor
                    animation.fillMode = .both
                }
                adjustFrameRate(animation: animation)
                return animation
            }
        } else {
            let animation = CABasicAnimation(keyPath: keyPath)
            animation.fromValue = from
            animation.toValue = to
            animation.duration = duration
            if let mediaTimingFunction {
                animation.timingFunction = mediaTimingFunction
            } else {
                switch timingFunction {
                case CAMediaTimingFunctionName.linear.rawValue,
                     CAMediaTimingFunctionName.easeIn.rawValue,
                     CAMediaTimingFunctionName.easeOut.rawValue,
                     CAMediaTimingFunctionName.easeInEaseOut.rawValue,
                     CAMediaTimingFunctionName.default.rawValue:
                    animation.timingFunction = CAMediaTimingFunction(name: CAMediaTimingFunctionName(rawValue: timingFunction))
                default:
                    animation.timingFunction = CAMediaTimingFunction(name: .easeInEaseOut)
                }
            }
            animation.isRemovedOnCompletion = removeOnCompletion
            animation.fillMode = .forwards
            animation.speed = baseSpeed
            animation.isAdditive = additive
            animation.completion = completion
            if !delay.isZero {
                animation.beginTime = convertTime(CACurrentMediaTime(), from: nil) + delay * UIView.animationDurationFactor
                animation.fillMode = .both
            }
            adjustFrameRate(animation: animation)
            return animation
        }
    }

    func animate(
        from: Any?,
        to: Any,
        keyPath: String,
        timingFunction: String,
        duration: Double,
        delay: Double = 0.0,
        mediaTimingFunction: CAMediaTimingFunction? = nil,
        removeOnCompletion: Bool = true,
        additive: Bool = false,
        completion: ((Bool) -> Void)? = nil,
        key: String? = nil
    ) {
        let animation = makeAnimation(
            from: from,
            to: to,
            keyPath: keyPath,
            timingFunction: timingFunction,
            duration: duration,
            delay: delay,
            mediaTimingFunction: mediaTimingFunction,
            removeOnCompletion: removeOnCompletion,
            additive: additive,
            completion: completion
        )
        add(animation, forKey: key ?? (additive ? nil : keyPath))
    }

    func animateSpring(
        from: Any,
        to: Any,
        keyPath: String,
        duration: Double,
        delay: Double = 0.0,
        initialVelocity: CGFloat = 0.0,
        stiffness: CGFloat = 900.0,
        damping: CGFloat = 88.0,
        removeOnCompletion: Bool = true,
        additive: Bool = false,
        completion: ((Bool) -> Void)? = nil,
        key: String? = nil
    ) {
        let animation = makeSpringBounceAnimation(keyPath, initialVelocity, damping)
        animation.stiffness = stiffness
        animation.fromValue = from
        animation.toValue = to
        animation.isRemovedOnCompletion = removeOnCompletion
        animation.fillMode = .forwards
        animation.completion = completion

        let factor = Float(UIView.animationDurationFactor)
        let baseSpeed: Float = (factor != 0 && factor != 1) ? (1.0 / factor) : 1.0

        if !delay.isZero {
            animation.beginTime = convertTime(CACurrentMediaTime(), from: nil) + delay * UIView.animationDurationFactor
            animation.fillMode = .both
        }

        animation.speed = baseSpeed * Float(animation.duration / duration)
        animation.isAdditive = additive

        adjustFrameRate(animation: animation)
        add(animation, forKey: additive ? key : (key ?? keyPath))
    }
}
