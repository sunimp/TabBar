//
//  LiquidLensView.swift
//  TabBar
//
//  Created by Sun on 2026/3/30.
//

import UIKit

/// 透镜静止态选中底色视图（对齐 iOS 27 `_UITabSelectionView` 参数）：
/// 四分之一分辨率采样 + 2pt 边缘归一化高斯模糊 + YCC 色彩矩阵 + 独立 backdrop group。
@MainActor
private final class RestingBackgroundView: UIVisualEffectView {
    private var isDark: Bool?

    private static func colorMatrix(isDark: Bool) -> [Float32] {
        if isDark {
            return [1.1298, -0.2361, -0.0237, 0.0, -0.07, -0.0701, 0.964, -0.0238, 0.0, -0.07, -0.0702, -0.236, 1.1762, 0.0, -0.07, 0.0, 0.0, 0.0, 1.0, 0.0]
        } else {
            return [1.1851, -0.0502, -0.005, 0.0, -0.2, -0.0149, 1.1499, -0.0051, 0.0, -0.2, -0.0149, -0.05, 1.1949, 0.0, -0.2, 0.0, 0.0, 0.0, 1.0, 0.0]
        }
    }

    init() {
        super.init(effect: UIBlurEffect(style: .light))

        for subview in subviews where VisualEffectBridge.isEffectSubview(subview) {
            subview.isHidden = true
        }
        clipsToBounds = true
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    func update(isDark: Bool) {
        guard self.isDark != isDark else { return }
        self.isDark = isDark

        if let sublayer = layer.sublayers?.first, sublayer.filters != nil {
            sublayer.backgroundColor = nil
            sublayer.isOpaque = false

            if let blurFilter = CAFilterBridge.makeGaussianBlur(),
               let colorMatrixFilter = CAFilterBridge.makeColorMatrix()
            {
                blurFilter.setValue(2.0 as NSNumber, forKey: CAFilterInputKey.radius)
                blurFilter.setValue(true as NSNumber, forKey: CAFilterInputKey.normalizeEdges)

                var matrix = Self.colorMatrix(isDark: isDark)
                colorMatrixFilter.setValue(
                    NSValue(bytes: &matrix, objCType: "{CAColorMatrix=ffffffffffffffffffff}"),
                    forKey: CAFilterInputKey.colorMatrix
                )

                sublayer.filters = [blurFilter, colorMatrixFilter]
                sublayer.setValue(0.25, forKey: "scale")
                sublayer.setValue("RestingBackgroundView-\(UInt(bitPattern: ObjectIdentifier(self)))", forKey: "groupName")
            }
        }
    }
}

/// 将 `ViewTransition.Animation` 转换为可供 `LensPositionSegment` 采样的连续进度函数。
private func lensMoveCurve(_ animation: ViewTransition.Animation) -> (duration: Double, progress: @Sendable (Double) -> CGFloat)? {
    guard case let .curve(duration, curve) = animation, duration > 0.0 else {
        return nil
    }
    switch curve {
    case .spring:
        var useSpring = duration == 0.5
        if #available(iOS 26.0, *), abs(duration - 0.3832) <= 0.0001 {
            useSpring = true
        }
        if useSpring {
            let isModern: Bool
            if #available(iOS 26.0, *) { isModern = true } else { isModern = false }
            let mass = isModern ? 1.0 : 3.0
            let stiffness = isModern ? 555.027 : 1000.0
            let damping = isModern ? 47.118 : 500.0
            let simDuration = isModern ? duration : 0.5
            return (duration, { fraction in
                springProgress(mass: mass, stiffness: stiffness, damping: damping, duration: simDuration, fraction: fraction)
            })
        } else {
            return (duration, { cubicBezierProgress(0.380, 0.700, 0.125, 1.000, fraction: $0) })
        }
    case .easeInOut:
        return (duration, { cubicBezierProgress(0.42, 0.0, 0.58, 1.0, fraction: $0) })
    case .linear:
        return (duration, { CGFloat($0) })
    case let .custom(c1x, c1y, c2x, c2y):
        let x1 = Double(c1x), y1 = Double(c1y), x2 = Double(c2x), y2 = Double(c2y)
        return (duration, { cubicBezierProgress(x1, y1, x2, y2, fraction: $0) })
    case let .bounce(stiffness, damping):
        let k = Double(stiffness)
        let c = Double(damping)
        return (duration, { fraction in
            springProgress(mass: 5.0, stiffness: k, damping: c, duration: duration, fraction: fraction)
        })
    }
}

@MainActor
private func makeLensKeyframeAnimation(
    keyPath: String,
    values: [Any],
    times: [Double],
    duration: Double,
    beginTime: Double,
    timeScale: Double
) -> CAKeyframeAnimation {
    let animation = CAKeyframeAnimation(keyPath: keyPath)
    animation.values = values
    animation.keyTimes = times.map { NSNumber(value: min(1.0, max(0.0, $0 / duration))) }
    animation.calculationMode = .linear
    animation.duration = duration
    animation.beginTime = beginTime
    animation.speed = Float(1.0 / timeScale)
    animation.fillMode = .both
    animation.isRemovedOnCompletion = true
    animation.preferredFrameRateRange = CAFrameRateRange(minimum: 30.0, maximum: 120.0, preferred: 120.0)
    return animation
}

/// TabBar 选中指示器容器。
///
/// - iOS 26+：默认使用系统 `_UILiquidLensView` 配合自建 `destOut` `punchoutView`、
///   120Hz `CAKeyframeAnimation` 运动与形变规划（零 `CADisplayLink`）、0.22s 最短抬起滞留，
///   以及 iOS 27 同款 `RestingBackgroundView` 参数。
/// - iOS 15–25（或私有透镜不可用时）：自动降级为 `CAShapeLayer`（`evenOdd` 挖空 + 胶囊路径）与半透明胶囊背景。
@MainActor
final class LiquidLensView: UIView {
    private struct Params: Equatable {
        var size: CGSize
        var cornerRadius: CGFloat
        var selectionOrigin: CGPoint
        var selectionSize: CGSize
        var inset: CGFloat
        var liftedInset: CGFloat
        var isDark: Bool
        var isLifted: Bool
    }

    private struct LensParams: Equatable {
        var baseFrame: CGRect
        var inset: CGFloat
        var liftedInset: CGFloat
        var isLifted: Bool
    }

    private static let lensHangTime: Double = 0.22
    private static let liftSpringResponse: Double = 0.25
    private static let immediateVelocityWindow: Double = 0.1
    private static let minImmediateVelocityInterval: Double = 0.03
    private static let maxCarriedSpeed: CGFloat = 3000.0

    private let backgroundContainerView = UIView()
    private let backgroundView = GlassBackgroundView()
    private let containerView = UIView()

    /// 未选中态 item 容器（胶囊区域外可见）。
    let contentView = UIView()
    /// 选中态 item 容器（胶囊区域内可见）。
    let selectedContentView = UIView()

    // MARK: - iOS 26+ 液态透镜与自管挖空

    private let lensView: UIView?
    private let restingBackgroundView = RestingBackgroundView()
    /// 自建挖空层（`compositingFilter = "destOut"`），与 `lensView` 共享 bounds 与关键帧动画，严丝合缝贴合透镜玻璃。
    private let punchoutView = UIView()
    /// 隐藏空壳，承接 UIKit 自身的 `overridePunchoutView`，避免 UIKit 滞后挖空干扰。
    private let uikitPunchoutSinkView = UIView()
    private let uikitPunchoutTargetView = UIView()

    private var appliedLensParams: LensParams?
    private var isLensLifted = false
    private var liftTimestamp: Double = 0.0
    private var pendingUnliftTransition: ViewTransition?
    private var pendingUnliftToken: UUID?
    private nonisolated(unsafe) var unliftTimer: Foundation.Timer?

    private var isFlexActive = false
    private var lensSegment: LensPositionSegment?
    private var lensPlan: LensMotionPlan?
    private var immediateLensPositions: [(time: Double, position: CGPoint)] = []

    // MARK: - 低版本降级遮罩

    private let fallbackSelectionView = UIView()
    private let unselectedMaskLayer = CAShapeLayer()
    private let selectedMaskLayer = CAShapeLayer()

    private var params: Params?

    override init(frame: CGRect) {
        if #available(iOS 26.0, *) {
            lensView = LiquidLensBridge.makeLensView(restingBackground: UIView())
        } else {
            lensView = nil
        }

        super.init(frame: frame)

        addSubview(backgroundContainerView)
        backgroundContainerView.addSubview(backgroundView)
        backgroundView.contentView.addSubview(containerView)
        containerView.isUserInteractionEnabled = false

        if let lensView {
            backgroundContainerView.layer.zPosition = 1
            lensView.layer.zPosition = 10.0

            selectedContentView.addSubview(restingBackgroundView)

            punchoutView.isUserInteractionEnabled = false
            punchoutView.backgroundColor = .black
            punchoutView.layer.compositingFilter = "destOut"

            uikitPunchoutSinkView.isHidden = true
            uikitPunchoutSinkView.isUserInteractionEnabled = false
            uikitPunchoutSinkView.addSubview(uikitPunchoutTargetView)

            containerView.addSubview(selectedContentView)
            containerView.addSubview(lensView)
            containerView.addSubview(contentView)
            containerView.addSubview(punchoutView)
            containerView.addSubview(uikitPunchoutSinkView)

            LiquidLensBridge.setLiftedContainerView(lensView, view: backgroundContainerView)
            LiquidLensBridge.setLiftedContentView(lensView, view: selectedContentView)
            LiquidLensBridge.setOverridePunchoutView(lensView, view: uikitPunchoutTargetView)
            LiquidLensBridge.setLiftedContentMode(lensView, mode: 1)
            LiquidLensBridge.setStyle(lensView, style: 1)
            LiquidLensBridge.setWarpsContentBelow(lensView, warps: true)
            LiquidLensBridge.disableBuiltInFlex(lensView)
        } else {
            fallbackSelectionView.isUserInteractionEnabled = false
            fallbackSelectionView.clipsToBounds = true
            fallbackSelectionView.layer.cornerCurve = .continuous
            containerView.addSubview(fallbackSelectionView)

            unselectedMaskLayer.fillRule = .evenOdd
            unselectedMaskLayer.fillColor = UIColor.black.cgColor
            selectedMaskLayer.fillColor = UIColor.black.cgColor

            containerView.addSubview(contentView)
            containerView.addSubview(selectedContentView)
            contentView.layer.mask = unselectedMaskLayer
            selectedContentView.layer.mask = selectedMaskLayer
        }
    }

    @available(*, unavailable)
    required init?(coder _: NSCoder) {
        fatalError("init(coder:) has not been implemented")
    }

    deinit {
        unliftTimer?.invalidate()
    }

    func update(
        size: CGSize,
        cornerRadius: CGFloat? = nil,
        selectionOrigin: CGPoint,
        selectionSize: CGSize,
        inset: CGFloat,
        liftedInset: CGFloat = 4.0,
        isDark: Bool,
        isLifted: Bool,
        transition: ViewTransition
    ) {
        let resolvedRadius = cornerRadius ?? (min(size.width, size.height) * 0.5)
        let nextParams = Params(
            size: size,
            cornerRadius: resolvedRadius,
            selectionOrigin: selectionOrigin,
            selectionSize: selectionSize,
            inset: inset,
            liftedInset: liftedInset,
            isDark: isDark,
            isLifted: isLifted
        )
        if params == nextParams {
            return
        }

        let isFirstTime = params == nil
        let effectiveTransition: ViewTransition = isFirstTime ? .immediate : transition
        params = nextParams

        let boundsRect = CGRect(origin: .zero, size: size)
        effectiveTransition.setFrame(view: backgroundContainerView, frame: boundsRect)
        effectiveTransition.setFrame(view: backgroundView, frame: boundsRect)
        effectiveTransition.setFrame(view: containerView, frame: boundsRect)

        backgroundView.update(
            size: size,
            cornerRadius: resolvedRadius,
            isDark: isDark,
            isInteractive: true,
            transition: effectiveTransition
        )

        if contentView.bounds.size != size {
            contentView.clipsToBounds = true
            effectiveTransition.setFrame(view: contentView, frame: boundsRect) { [weak self] completed in
                guard let self, completed else { return }
                self.contentView.clipsToBounds = false
            }
            effectiveTransition.setCornerRadius(layer: contentView.layer, cornerRadius: resolvedRadius)

            selectedContentView.clipsToBounds = true
            effectiveTransition.setFrame(view: selectedContentView, frame: boundsRect) { [weak self] completed in
                guard let self, completed else { return }
                self.selectedContentView.clipsToBounds = false
            }
            effectiveTransition.setCornerRadius(layer: selectedContentView.layer, cornerRadius: resolvedRadius)
        }

        let baseLensFrame = CGRect(origin: selectionOrigin, size: selectionSize)
        if lensView != nil {
            updateNativeLens(baseFrame: baseLensFrame, params: nextParams, transition: effectiveTransition)
            effectiveTransition.setFrame(view: restingBackgroundView, frame: boundsRect)
            restingBackgroundView.update(isDark: isDark)
            updateRestingBackgroundAlpha(transition: effectiveTransition)
        } else {
            updateFallbackLens(baseFrame: baseLensFrame, params: nextParams, transition: effectiveTransition)
        }
    }

    // MARK: - iOS 26+ 液态透镜更新

    private func lensBounds(for params: LensParams, isLifted: Bool) -> CGRect {
        let inset: CGFloat = isLifted ? params.liftedInset : (-params.inset)
        return CGRect(
            origin: .zero,
            size: CGSize(
                width: max(0.0, params.baseFrame.width + inset * 2.0),
                height: max(0.0, params.baseFrame.height + inset * 2.0)
            )
        )
    }

    private func applyLensBounds(_ bounds: CGRect) {
        guard let lensView else { return }
        lensView.bounds = bounds
        punchoutView.bounds = bounds
        punchoutView.layer.cornerRadius = min(bounds.width, bounds.height) * 0.5
    }

    private func updateNativeLens(baseFrame: CGRect, params: Params, transition: ViewTransition) {
        guard lensView != nil else { return }
        let lensParams = LensParams(
            baseFrame: baseFrame,
            inset: params.inset,
            liftedInset: params.liftedInset,
            isLifted: params.isLifted
        )
        appliedLensParams = lensParams

        if lensParams.isLifted {
            cancelPendingUnlift()
            if !isLensLifted {
                setLensLifted(true, params: lensParams, transition: transition)
                return
            }
        } else if isLensLifted {
            let remainingHangTime = liftTimestamp + Self.lensHangTime * UIView.animationDurationFactor - CACurrentMediaTime()
            if !transition.animation.isImmediate, remainingHangTime > 0.0 {
                scheduleUnlift(after: remainingHangTime, transition: transition)
            } else {
                cancelPendingUnlift()
                setLensLifted(false, params: lensParams, transition: transition)
                return
            }
        }
        moveLens(params: lensParams, transition: transition)
    }

    private func setLensLifted(_ isLifted: Bool, params: LensParams, transition: ViewTransition) {
        guard let lensView else { return }
        let animated = !transition.animation.isImmediate
        isLensLifted = isLifted

        var resetsMotion = false
        if isLifted {
            liftTimestamp = CACurrentMediaTime()
            if !isFlexActive {
                isFlexActive = true
                resetsMotion = true
            }
        }

        LiquidLensBridge.setLifted(
            lensView,
            lifted: isLifted,
            animated: animated,
            alongside: nil,
            completion: { [weak self] in
                MainActor.assumeIsolated {
                    guard let self else { return }
                    if !self.isLensLifted {
                        self.setFlexActive(false)
                    }
                }
            }
        )

        let targetBounds = lensBounds(for: params, isLifted: isLifted)
        if animated {
            if #available(iOS 17.0, *) {
                UIView.animate(
                    springDuration: Self.liftSpringResponse,
                    bounce: 0.0,
                    initialSpringVelocity: 0.0,
                    delay: 0.0,
                    options: [.allowUserInteraction, .beginFromCurrentState]
                ) {
                    self.applyLensBounds(targetBounds)
                }
            } else {
                UIView.animate(
                    withDuration: Self.liftSpringResponse,
                    delay: 0.0,
                    usingSpringWithDamping: 1.0,
                    initialSpringVelocity: 0.0,
                    options: [.allowUserInteraction, .beginFromCurrentState]
                ) {
                    self.applyLensBounds(targetBounds)
                }
            }
        } else {
            applyLensBounds(targetBounds)
        }

        let resetsFlex = !animated && !isLifted
        if resetsFlex {
            isFlexActive = false
        }
        setLensPosition(
            CGPoint(x: params.baseFrame.midX, y: params.baseFrame.midY),
            transition: transition,
            replans: true,
            resetsMotion: resetsMotion,
            resetsFlex: resetsFlex
        )
        updateRestingBackgroundAlpha(transition: transition)
    }

    private func scheduleUnlift(after delay: Double, transition: ViewTransition) {
        pendingUnliftTransition = transition
        guard unliftTimer == nil else { return }

        let token = UUID()
        pendingUnliftToken = token
        let timer = Foundation.Timer(timeInterval: delay + 1.0 / 120.0, repeats: false) { [weak self] _ in
            MainActor.assumeIsolated {
                guard let self, self.pendingUnliftToken == token else { return }
                let transition = self.pendingUnliftTransition ?? .spring(duration: 0.4)
                self.cancelPendingUnlift()
                guard let params = self.appliedLensParams, !params.isLifted, self.isLensLifted else { return }
                self.setLensLifted(false, params: params, transition: transition)
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        unliftTimer = timer
    }

    private func cancelPendingUnlift() {
        unliftTimer?.invalidate()
        unliftTimer = nil
        pendingUnliftToken = nil
        pendingUnliftTransition = nil
    }

    private func moveLens(params: LensParams, transition: ViewTransition) {
        guard let lensView else { return }
        let targetBounds = lensBounds(for: params, isLifted: isLensLifted)
        let targetCenter = CGPoint(x: params.baseFrame.midX, y: params.baseFrame.midY)
        let boundsChanged = lensView.bounds != targetBounds

        if boundsChanged {
            transition.animateView {
                self.applyLensBounds(targetBounds)
            }
        }
        setLensPosition(targetCenter, transition: transition, replans: boundsChanged)
    }

    private func setFlexActive(_ isActive: Bool) {
        guard isFlexActive != isActive else { return }
        isFlexActive = isActive
        replanLens(now: lensTime(), resetsMotion: isActive)
    }

    private func lensTimeScale() -> Double {
        max(0.01, UIView.animationDurationFactor)
    }

    private func lensTime() -> Double {
        CACurrentMediaTime() / lensTimeScale()
    }

    private func setLensPosition(
        _ center: CGPoint,
        transition: ViewTransition,
        replans: Bool,
        resetsMotion: Bool = false,
        resetsFlex: Bool = false
    ) {
        guard let lensView else { return }
        let now = lensTime()
        var movesLens = false

        if lensSegment?.to != center {
            let current = lensSegment?.position(at: now) ?? lensView.center
            let segment: LensPositionSegment
            if let curve = lensMoveCurve(transition.animation), current != center {
                segment = LensPositionSegment(
                    from: current,
                    to: center,
                    startTime: now,
                    duration: curve.duration,
                    progress: curve.progress,
                    initialVelocity: currentVelocity(at: now)
                )
                immediateLensPositions.removeAll()
            } else {
                segment = .resting(at: center, time: now)
                immediateLensPositions.append((now, center))
                immediateLensPositions.removeAll { now - $0.time > Self.immediateVelocityWindow }
            }
            lensSegment = segment
            UIView.performWithoutAnimation {
                lensView.center = center
                self.punchoutView.center = center
            }
            movesLens = true
        }

        if movesLens || replans {
            replanLens(now: now, resetsMotion: resetsMotion, resetsFlex: resetsFlex)
        }
    }

    private func currentVelocity(at time: Double) -> CGPoint {
        var velocity = CGPoint.zero
        if let segment = lensSegment, time < segment.endTime {
            velocity = segment.velocity(at: time)
        } else {
            let recent = immediateLensPositions.filter { time - $0.time <= Self.immediateVelocityWindow }
            if let first = recent.first,
               let last = recent.last,
               recent.count > 1,
               time - last.time <= Self.immediateVelocityWindow * 0.5
            {
                let interval = max(last.time - first.time, Self.minImmediateVelocityInterval)
                velocity = CGPoint(
                    x: (last.position.x - first.position.x) / CGFloat(interval),
                    y: (last.position.y - first.position.y) / CGFloat(interval)
                )
            }
        }
        let speed = hypot(velocity.x, velocity.y)
        if speed > Self.maxCarriedSpeed {
            let scale = Self.maxCarriedSpeed / speed
            velocity = CGPoint(x: velocity.x * scale, y: velocity.y * scale)
        }
        return velocity
    }

    private func replanLens(now: Double, resetsMotion: Bool = false, resetsFlex: Bool = false) {
        guard let lensView else { return }
        let segment = lensSegment ?? .resting(at: lensView.center, time: now)
        var start = lensPlan?.state(at: now) ?? LensMotionState(time: now)
        start.time = now
        if resetsMotion {
            start.tracker = LensMotionTracker()
        }
        if resetsFlex {
            start.animator.reset()
        }

        let plan = LensMotionPlan(start: start, segment: segment, isFlexActive: isFlexActive, size: lensView.bounds.size)
        lensPlan = plan

        let timeScale = lensTimeScale()
        let positionKeyframes = plan.positionKeyframes

        for layer in [lensView.layer, punchoutView.layer] {
            let beginTime = layer.convertTime(plan.startTime * timeScale, from: nil)

            if positionKeyframes.count > 1, let duration = positionKeyframes.last?.time, duration > 0.0 {
                let animation = makeLensKeyframeAnimation(
                    keyPath: "position",
                    values: positionKeyframes.map { NSValue(cgPoint: $0.position) },
                    times: positionKeyframes.map(\.time),
                    duration: duration,
                    beginTime: beginTime,
                    timeScale: timeScale
                )
                layer.add(animation, forKey: "liquidLensPosition")
            } else {
                layer.removeAnimation(forKey: "liquidLensPosition")
            }

            let flexKeys = ["liquidLensFlexScaleX", "liquidLensFlexScaleY", "liquidLensFlexTranslationX", "liquidLensFlexTranslationY"]
            if plan.hasFlex, plan.endTime > plan.startTime {
                // 使用分解 keyPath（transform.scale.x/y、transform.translation.x/y）而非复合 "transform"，
                // 避免与 _UILiquidLensView 内部同时运行的分解式 transform 动画冲突产生 CA 警告。
                let times = plan.states.map { $0.time - plan.startTime }
                let duration = plan.endTime - plan.startTime
                let specs: [(key: String, keyPath: String, values: [Any])] = [
                    (flexKeys[0], "transform.scale.x", plan.states.map { NSNumber(value: Double($0.animator.flex.scaleX)) }),
                    (flexKeys[1], "transform.scale.y", plan.states.map { NSNumber(value: Double($0.animator.flex.scaleY)) }),
                    (flexKeys[2], "transform.translation.x", plan.states.map { NSNumber(value: Double($0.animator.flex.scaleX * $0.animator.flex.driftX)) }),
                    (flexKeys[3], "transform.translation.y", plan.states.map { NSNumber(value: Double($0.animator.flex.scaleY * $0.animator.flex.driftY)) }),
                ]
                for spec in specs {
                    let animation = makeLensKeyframeAnimation(
                        keyPath: spec.keyPath,
                        values: spec.values,
                        times: times,
                        duration: duration,
                        beginTime: beginTime,
                        timeScale: timeScale
                    )
                    layer.add(animation, forKey: spec.key)
                }
            } else {
                for key in flexKeys {
                    layer.removeAnimation(forKey: key)
                }
            }
        }
    }

    private func updateRestingBackgroundAlpha(transition: ViewTransition) {
        guard let params else { return }
        let isLifted = lensView != nil ? isLensLifted : params.isLifted
        transition.setAlpha(view: restingBackgroundView, alpha: isLifted ? 0.0 : 1.0)
    }

    // MARK: - 低版本降级更新

    private func updateFallbackLens(baseFrame: CGRect, params: Params, transition: ViewTransition) {
        let lensFrame = baseFrame.insetBy(dx: params.inset, dy: params.inset)
        let liftExpansion: CGFloat = params.isLifted ? -2.0 : 0.0
        let effectiveFrame = lensFrame.insetBy(dx: liftExpansion, dy: liftExpansion)
        let capsuleRadius = min(effectiveFrame.width, effectiveFrame.height) * 0.5

        fallbackSelectionView.backgroundColor = params.isDark
            ? UIColor(white: 1.0, alpha: 0.1)
            : UIColor(white: 0.0, alpha: 0.075)
        transition.setFrame(view: fallbackSelectionView, frame: effectiveFrame)
        transition.setCornerRadius(layer: fallbackSelectionView.layer, cornerRadius: capsuleRadius)

        let boundsRect = CGRect(origin: .zero, size: params.size)
        let pillPath = UIBezierPath(roundedRect: effectiveFrame, cornerRadius: capsuleRadius)
        let invertedPath = UIBezierPath(rect: boundsRect)
        invertedPath.append(pillPath)

        unselectedMaskLayer.frame = boundsRect
        selectedMaskLayer.frame = boundsRect
        applyMaskPath(pillPath.cgPath, to: selectedMaskLayer, transition: transition)
        applyMaskPath(invertedPath.cgPath, to: unselectedMaskLayer, transition: transition)
    }

    private func applyMaskPath(_ path: CGPath, to layer: CAShapeLayer, transition: ViewTransition) {
        guard case let .curve(duration, curve) = transition.animation, let previousPath = layer.path else {
            layer.removeAnimation(forKey: "path")
            layer.path = path
            return
        }
        let fromPath = layer.presentation()?.path ?? previousPath
        layer.path = path
        layer.animate(
            from: fromPath,
            to: path,
            keyPath: "path",
            duration: duration,
            delay: 0.0,
            curve: curve,
            removeOnCompletion: true,
            additive: false
        )
    }
}
