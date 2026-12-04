//
//  LensFlexDynamics.swift
//  TabBar
//
//  Created by Sun on 2026/12/4.
//

import CoreGraphics
import Foundation
import QuartzCore

/// 透镜移动过程中的形变状态（轴向拉伸/挤压与尾缘滞后漂移）。
struct LensFlex: Equatable, Sendable {
    var scaleX: CGFloat
    var scaleY: CGFloat
    var driftX: CGFloat
    var driftY: CGFloat

    static let identity = LensFlex(scaleX: 1.0, scaleY: 1.0, driftX: 0.0, driftY: 0.0)

    /// 转换为作用在透镜与 punchout 图层上的 `CATransform3D`。
    var transform: CATransform3D {
        CATransform3DTranslate(CATransform3DMakeScale(scaleX, scaleY, 1.0), driftX, driftY, 0.0)
    }

    /// 根据透镜尺寸、当前速度与速率变化率计算目标形变（左右/上下严格镜像对称）。
    static func target(size: CGSize, velocity: CGPoint, acceleration: CGPoint) -> LensFlex {
        let spec = LensFlexSpec(size: size)
        let rangeX = spec.scaleRange(for: size.width)
        let rangeY = spec.scaleRange(for: size.height)
        let normX = acceleration.x / spec.normalizationFactor
        let normY = acceleration.y / spec.normalizationFactor

        var result = LensFlex.identity
        if normX != 0.0, !normX.isNaN {
            let stretch = softClamp(lerp(normX, 1.0, rangeX.max), rangeX.min, rangeX.max)
            result.scaleX += stretch - 1.0
            result.driftX += (1.0 - stretch) * 0.5 * size.width * signDirection(velocity.x)
            result.scaleY += softClamp(lerp(normX, 1.0, rangeY.min), rangeY.min, rangeY.max) - 1.0
        }
        if normY != 0.0, !normY.isNaN {
            let stretch = softClamp(lerp(normY, 1.0, rangeY.max), rangeY.min, rangeY.max)
            result.scaleY += stretch - 1.0
            result.driftY += (1.0 - stretch) * 0.5 * size.height * signDirection(velocity.y)
            result.scaleX += softClamp(lerp(normY, 1.0, rangeX.min), rangeX.min, rangeX.max) - 1.0
        }
        return result
    }
}

/// 基于 120Hz 归一化指数滑动平均的速度与加速度估计器，不受掉帧影响。
struct LensMotionTracker: Equatable, Sendable {
    private(set) var velocity: CGPoint = .zero
    private(set) var acceleration: CGPoint = .zero

    private var position: CGPoint?
    private var timestamp: Double = 0.0
    private var hasVelocity = false
    private var hasAcceleration = false

    mutating func sample(position samplePosition: CGPoint, at timestamp: Double) {
        guard let previousPosition = position else {
            position = samplePosition
            self.timestamp = timestamp
            return
        }
        let dt = timestamp - self.timestamp
        guard dt > 0.0 else { return }

        let weight = 1.0 - pow(0.7, dt * 120.0)
        let filteredPosition = CGPoint(
            x: lerp(weight, previousPosition.x, samplePosition.x),
            y: lerp(weight, previousPosition.y, samplePosition.y)
        )
        let sampleVelocity = CGPoint(
            x: (filteredPosition.x - previousPosition.x) / dt,
            y: (filteredPosition.y - previousPosition.y) / dt
        )
        let nextVelocity = hasVelocity
            ? CGPoint(x: lerp(weight, velocity.x, sampleVelocity.x), y: lerp(weight, velocity.y, sampleVelocity.y))
            : sampleVelocity

        let sampleAcceleration = CGPoint(
            x: (abs(nextVelocity.x) - abs(velocity.x)) / dt,
            y: (abs(nextVelocity.y) - abs(velocity.y)) / dt
        )
        let nextAcceleration = hasAcceleration
            ? CGPoint(
                x: lerp(weight, acceleration.x, sampleAcceleration.x),
                y: lerp(weight, acceleration.y, sampleAcceleration.y)
            )
            : sampleAcceleration

        position = filteredPosition
        self.timestamp = timestamp
        velocity = nextVelocity
        acceleration = nextAcceleration
        hasVelocity = true
        hasAcceleration = true
    }
}

/// 驱动 `LensFlex` 追踪目标形变并自然回弹到 `.identity` 的四通道弹簧积分器。
struct LensFlexSpringAnimator: Equatable, Sendable {
    private(set) var flex: LensFlex = .identity
    private var velocity = LensFlex(scaleX: 0.0, scaleY: 0.0, driftX: 0.0, driftY: 0.0)

    var isSettled: Bool {
        abs(flex.scaleX - 1.0) < 0.0005
            && abs(flex.scaleY - 1.0) < 0.0005
            && abs(flex.driftX) < 0.01
            && abs(flex.driftY) < 0.01
            && abs(velocity.scaleX) < 0.005
            && abs(velocity.scaleY) < 0.005
            && abs(velocity.driftX) < 0.1
            && abs(velocity.driftY) < 0.1
    }

    mutating func reset() {
        self = LensFlexSpringAnimator()
    }

    mutating func step(toward target: LensFlex, size: CGSize, isTracking: Bool, deltaTime: Double) {
        let spec = LensFlexSpec(size: size)
        let response = isTracking ? spec.trackingResponse : spec.response
        let dampingRatio = isTracking ? spec.trackingDampingRatio : spec.dampingRatio
        let stiffness = pow(2.0 * CGFloat.pi / response, 2.0)
        let damping = 4.0 * CGFloat.pi * dampingRatio / response

        var remaining = CGFloat(max(0.0, min(deltaTime, 0.1)))
        while remaining > 0.0 {
            let dt = min(remaining, 1.0 / 480.0)
            remaining -= dt
            integrateSpring(
                &flex.scaleX,
                &velocity.scaleX,
                target: target.scaleX,
                stiffness: stiffness,
                damping: damping,
                dt: dt
            )
            integrateSpring(
                &flex.scaleY,
                &velocity.scaleY,
                target: target.scaleY,
                stiffness: stiffness,
                damping: damping,
                dt: dt
            )
            integrateSpring(
                &flex.driftX,
                &velocity.driftX,
                target: target.driftX,
                stiffness: stiffness,
                damping: damping,
                dt: dt
            )
            integrateSpring(
                &flex.driftY,
                &velocity.driftY,
                target: target.driftY,
                stiffness: stiffness,
                damping: damping,
                dt: dt
            )
        }
    }
}

/// 按透镜短边在 37pt～70pt 之间线性插值的弹性参数规范。
private struct LensFlexSpec {
    let maxScalePoints: CGFloat
    let minScale: CGFloat
    let maxScale: CGFloat
    let normalizationFactor: CGFloat
    let response: CGFloat
    let dampingRatio: CGFloat
    let trackingResponse: CGFloat
    let trackingDampingRatio: CGFloat

    init(size: CGSize) {
        var t = (min(size.width, size.height) - 37.0) / (70.0 - 37.0)
        if !t.isFinite || t < 0.0 {
            t = 0.0
        }
        t = min(t, 1.0)

        maxScalePoints = lerp(t, 10.0, 100.0)
        minScale = lerp(t, 0.9, 0.75)
        maxScale = lerp(t, 1.1, 1.15)
        normalizationFactor = lerp(t, 2000.0, 2500.0)
        response = lerp(t, 0.444, 0.5)
        dampingRatio = lerp(t, 0.56, 1.0)
        trackingResponse = lerp(t, 0.444, 0.5)
        trackingDampingRatio = lerp(t, 0.56, 0.9)
    }

    func scaleRange(for dimension: CGFloat) -> (min: CGFloat, max: CGFloat) {
        guard dimension > 0.0 else { return (1.0, 1.0) }
        return (
            max(minScale, (dimension - maxScalePoints) / dimension),
            min((dimension + maxScalePoints) / dimension, maxScale)
        )
    }
}

private func lerp(_ t: CGFloat, _ a: CGFloat, _ b: CGFloat) -> CGFloat {
    (1.0 - t) * a + t * b
}

private func softClamp(_ value: CGFloat, _ lower: CGFloat, _ upper: CGFloat) -> CGFloat {
    let reach = (upper - lower) / 3.0
    guard reach > 0.0 else {
        return min(max(value, lower), upper)
    }
    if value < lower {
        return lower + reach * tanh(0.55 * (value - lower) / reach)
    } else if value > upper {
        return upper + reach * tanh(0.55 * (value - upper) / reach)
    }
    return value
}

private func signDirection(_ value: CGFloat) -> CGFloat {
    if value > 0.0 {
        return 1.0
    }
    if value < 0.0 {
        return -1.0
    }
    return 0.0
}

private func integrateSpring(
    _ value: inout CGFloat,
    _ velocity: inout CGFloat,
    target: CGFloat,
    stiffness: CGFloat,
    damping: CGFloat,
    dt: CGFloat
) {
    let force = -stiffness * (value - target) - damping * velocity
    velocity += force * dt
    value += velocity * dt
}
