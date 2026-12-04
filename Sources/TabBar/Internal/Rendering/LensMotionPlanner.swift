//
//  LensMotionPlanner.swift
//  TabBar
//
//  Created by Sun on 2026/12/4.
//

import CoreGraphics
import Foundation

/// 描述透镜在一段时间内从 `from` 移动到 `to` 的位置轨迹，支持中途打断时平滑继承既有速度并在终点恰好归零。
struct LensPositionSegment: Sendable {
    private static let velocityDecayFactor: Double = 7.0

    let from: CGPoint
    let to: CGPoint
    let startTime: Double
    let duration: Double
    let progress: @Sendable (Double) -> CGFloat
    let initialVelocity: CGPoint

    private let carriedVelocity: CGPoint
    private let velocityDecay: Double

    init(
        from: CGPoint,
        to: CGPoint,
        startTime: Double,
        duration: Double,
        progress: @escaping @Sendable (Double) -> CGFloat,
        initialVelocity: CGPoint = .zero
    ) {
        self.from = from
        self.to = to
        self.startTime = startTime
        self.duration = max(0.0, duration)
        self.progress = progress
        self.initialVelocity = initialVelocity

        if self.duration > 0.0 {
            let eps = 1.0e-4
            let slope = Double(progress(eps) - progress(0.0)) / eps / self.duration
            let curveVelocity = CGPoint(
                x: (to.x - from.x) * CGFloat(slope),
                y: (to.y - from.y) * CGFloat(slope)
            )
            carriedVelocity = CGPoint(
                x: initialVelocity.x - curveVelocity.x,
                y: initialVelocity.y - curveVelocity.y
            )
            velocityDecay = Self.velocityDecayFactor / self.duration
        } else {
            carriedVelocity = .zero
            velocityDecay = 0.0
        }
    }

    static func resting(at position: CGPoint, time: Double) -> LensPositionSegment {
        LensPositionSegment(from: position, to: position, startTime: time, duration: 0.0, progress: { _ in 1.0 })
    }

    var endTime: Double {
        startTime + duration
    }

    func position(at time: Double) -> CGPoint {
        if duration <= 0.0 || time >= endTime {
            return to
        }
        if time <= startTime {
            return from
        }
        let elapsed = time - startTime
        let p = progress(elapsed / duration)
        let carried = CGFloat(carriedDisplacement(elapsed: elapsed))
        return CGPoint(
            x: from.x + (to.x - from.x) * p + carriedVelocity.x * carried,
            y: from.y + (to.y - from.y) * p + carriedVelocity.y * carried
        )
    }

    func velocity(at time: Double) -> CGPoint {
        guard duration > 0.0, time >= startTime, time < endTime else { return .zero }
        let step = min(1.0e-4, duration * 0.25)
        let lower = max(startTime, time - step)
        let upper = min(endTime, time + step)
        guard upper > lower else { return .zero }
        let a = position(at: lower)
        let b = position(at: upper)
        let invDt = 1.0 / CGFloat(upper - lower)
        return CGPoint(x: (b.x - a.x) * invDt, y: (b.y - a.y) * invDt)
    }

    private func carriedDisplacement(elapsed: Double) -> Double {
        guard carriedVelocity.x != 0.0 || carriedVelocity.y != 0.0 else { return 0.0 }
        let d = duration
        let decay = velocityDecay
        let endValue = d * exp(-decay * d)
        let endSlope = exp(-decay * d) * (1.0 - decay * d)
        let a = (3.0 * endValue - endSlope * d) / (d * d)
        let b = (endSlope - 2.0 * endValue / d) / (d * d)
        return elapsed * exp(-decay * elapsed) - (a * elapsed * elapsed + b * elapsed * elapsed * elapsed)
    }
}

/// 某一时刻的运动估计与形变弹簧快照。
struct LensMotionState: Sendable {
    var time: Double
    var tracker: LensMotionTracker
    var animator: LensFlexSpringAnimator

    init(
        time: Double,
        tracker: LensMotionTracker = LensMotionTracker(),
        animator: LensFlexSpringAnimator = LensFlexSpringAnimator()
    ) {
        self.time = time
        self.tracker = tracker
        self.animator = animator
    }

    mutating func advance(to targetTime: Double, segment: LensPositionSegment, isFlexActive: Bool, size: CGSize) {
        let dt = targetTime - time
        guard dt > 0.0 else { return }

        var target = LensFlex.identity
        if isFlexActive {
            tracker.sample(position: segment.position(at: targetTime), at: targetTime)
            target = LensFlex.target(size: size, velocity: tracker.velocity, acceleration: tracker.acceleration)
        }
        animator.step(toward: target, size: size, isTracking: isFlexActive, deltaTime: dt)
        time = targetTime
    }
}

/// 按 120Hz 预先展开位置与形变状态，直接交给 Core Animation 播放 `CAKeyframeAnimation`（零 `CADisplayLink`）。
struct LensMotionPlan: Sendable {
    static let frameDuration: Double = 1.0 / 120.0
    static let maxDuration: Double = 3.0

    let segment: LensPositionSegment
    let isFlexActive: Bool
    let size: CGSize
    let states: [LensMotionState]

    init(start: LensMotionState, segment: LensPositionSegment, isFlexActive: Bool, size: CGSize) {
        self.segment = segment
        self.isFlexActive = isFlexActive
        self.size = size

        var frames: [LensMotionState] = [start]
        if isFlexActive || !start.animator.isSettled {
            var state = start
            let maxFrames = Int(Self.maxDuration / Self.frameDuration)
            var frame = 1
            while frame <= maxFrames {
                let t = start.time + Double(frame) * Self.frameDuration
                state.advance(to: t, segment: segment, isFlexActive: isFlexActive, size: size)
                frames.append(state)
                if t >= segment.endTime || !isFlexActive,
                   state.animator.isSettled,
                   abs(state.tracker.velocity.x) < 1.0,
                   abs(state.tracker.velocity.y) < 1.0 {
                    break
                }
                frame += 1
            }
        }
        states = frames
    }

    var startTime: Double {
        states[0].time
    }

    var endTime: Double {
        states[states.count - 1].time
    }

    func state(at time: Double) -> LensMotionState {
        if time <= startTime {
            return states[0]
        }
        let index = min(states.count - 1, Int((time - startTime) / Self.frameDuration))
        var snapshot = states[index]
        snapshot.advance(to: time, segment: segment, isFlexActive: isFlexActive, size: size)
        return snapshot
    }

    var hasFlex: Bool {
        states.contains { $0.animator.flex != .identity }
    }

    var positionKeyframes: [(time: Double, position: CGPoint)] {
        let duration = segment.endTime - startTime
        guard duration > 0.0 else { return [] }
        let count = Int(ceil(duration / Self.frameDuration))
        var result: [(time: Double, position: CGPoint)] = []
        result.reserveCapacity(count + 1)
        for frame in 0...count {
            let t = min(duration, Double(frame) * Self.frameDuration)
            result.append((t, segment.position(at: startTime + t)))
        }
        return result
    }
}

// MARK: - 曲线进度求解

/// 三次贝塞尔曲线进度（与 `CAMediaTimingFunction` 一致）。
func cubicBezierProgress(_ x1: Double, _ y1: Double, _ x2: Double, _ y2: Double, fraction: Double) -> CGFloat {
    if fraction <= 0.0 {
        return 0.0
    }
    if fraction >= 1.0 {
        return 1.0
    }

    func sample(_ a: Double, _ b: Double, _ s: Double) -> Double {
        let u = 1.0 - s
        return 3.0 * u * u * s * a + 3.0 * u * s * s * b + s * s * s
    }

    func slope(_ a: Double, _ b: Double, _ s: Double) -> Double {
        let u = 1.0 - s
        return 3.0 * u * u * a + 6.0 * u * s * (b - a) + 3.0 * s * s * (1.0 - b)
    }

    var s = fraction
    for _ in 0..<8 {
        let err = sample(x1, x2, s) - fraction
        if abs(err) < 1.0e-7 {
            return CGFloat(sample(y1, y2, s))
        }
        let d = slope(x1, x2, s)
        if abs(d) < 1.0e-6 {
            break
        }
        s -= err / d
    }

    var low = 0.0
    var high = 1.0
    s = fraction
    for _ in 0..<40 {
        let val = sample(x1, x2, s)
        if abs(val - fraction) < 1.0e-7 {
            break
        }
        if val < fraction {
            low = s
        } else {
            high = s
        }
        s = (low + high) * 0.5
    }
    return CGFloat(sample(y1, y2, s))
}

/// 标准阻尼弹簧解析进度（替代私有 `CASpringAnimation._solveForInput:`）。
func springProgress(mass: Double, stiffness: Double, damping: Double, duration: Double, fraction: Double) -> CGFloat {
    if fraction <= 0.0 {
        return 0.0
    }
    if fraction >= 1.0 {
        return 1.0
    }
    let t = fraction * duration
    let omega0 = sqrt(stiffness / mass)
    let zeta = damping / (2.0 * sqrt(stiffness * mass))

    let value: Double
    if zeta < 1.0 - 1.0e-6 {
        let omegaD = omega0 * sqrt(1.0 - zeta * zeta)
        value = 1.0 - exp(-zeta * omega0 * t) * (cos(omegaD * t) + (zeta * omega0 / omegaD) * sin(omegaD * t))
    } else if zeta > 1.0 + 1.0e-6 {
        let sq = sqrt(zeta * zeta - 1.0)
        let r1 = -omega0 * (zeta - sq)
        let r2 = -omega0 * (zeta + sq)
        value = 1.0 - (r2 * exp(r1 * t) - r1 * exp(r2 * t)) / (r2 - r1)
    } else {
        value = 1.0 - exp(-omega0 * t) * (1.0 + omega0 * t)
    }
    return CGFloat(value)
}
