//
//  TabBarTests.swift
//  TabBarTests
//
//  Created by Sun on 2026/3/30.
//

@testable import TabBar
import TabBarLottie
import Testing
import UIKit

@MainActor
@Test func nativeGlassUpdatesAppearanceWithoutChangingGeometry() {
    guard #available(iOS 26.0, *) else { return }
    let glass = GlassBackgroundView()
    for isDark in [false, true, false] {
        glass.update(size: CGSize(width: 64, height: 180), cornerRadius: 32,
                     isDark: isDark, transition: .immediate)
        let effects = descendants(of: glass).compactMap { $0 as? UIVisualEffectView }
        #expect(!effects.isEmpty)
        #expect(effects.allSatisfy { $0.overrideUserInterfaceStyle == (isDark ? .dark : .light) })
    }
}

@MainActor
private func descendants(of view: UIView) -> [UIView] {
    view.subviews.flatMap { [$0] + descendants(of: $0) }
}

@MainActor
@Test func verticalContentKeepsItemsUprightAndPreservesSelection() {
    let content = TabBarContentView()
    var activated: [Int] = []
    let items = makeItems(count: 3).enumerated().map { index, item in
        TabBarContentView.Item(tabBarItem: item, action: { _ in activated.append(index) },
                               doubleTapAction: nil, contextAction: nil)
    }
    for vertical in [false, true, false] {
        let size = content.update(items: items,
                                  params: .init(theme: .dark, selectedIndex: 1, isVertical: vertical),
                                  availableSize: CGSize(width: vertical ? TabBarView.verticalBarExtent : 360, height: 300),
                                  transition: .immediate)
        #expect(size.height == (vertical ? 152 : 64))
        let accessibleItems = descendants(of: content).compactMap { $0 as? TabBarItemContentView }.filter(\.isAccessibilityElement)
        #expect(accessibleItems.count == 3)
        let selected = accessibleItems.first { $0.accessibilityTraits.contains(.selected) }
        #expect(selected?.accessibilityLabel == "Tab 1")
        #expect(selected?.transform == .identity)
        #expect(selected?.accessibilityActivate() == true)
        if vertical {
            #expect(Set(accessibleItems.map { $0.frame.minY }).count == 3)
            #expect(accessibleItems.allSatisfy { $0.frame.width == 40 && $0.frame.height == 48 })
            #expect(descendants(of: content).compactMap { $0 as? UILabel }.allSatisfy { $0.isHidden })
        }
    }
    #expect(activated == [1, 1, 1])

    // 纵向长按展开：item 恢复横向高度并显示标题；收起后标题再次隐藏。
    let expandedSize = content.update(items: items,
                                      params: .init(theme: .dark, selectedIndex: 1, isVertical: true, isExpanded: true),
                                      availableSize: CGSize(width: 80, height: 300),
                                      transition: .immediate)
    #expect(expandedSize.height == 176)
    #expect(descendants(of: content).compactMap { $0 as? UILabel }.allSatisfy { !$0.isHidden && $0.alpha == 1 })
    _ = content.update(items: items,
                       params: .init(theme: .dark, selectedIndex: 1, isVertical: true),
                       availableSize: CGSize(width: TabBarView.verticalBarExtent, height: 300),
                       transition: .immediate)
    #expect(descendants(of: content).compactMap { $0 as? UILabel }.allSatisfy { $0.isHidden })
}

@MainActor
@Test func barLayoutAvoidsCameraAndFoldWithoutCoveringReservedRegions() {
    let regions = [CGRect(x: 340, y: 0, width: 40, height: 520)]
    let bottom = CGRect(x: 8, y: 440, width: 700, height: 64)
    let result = TabBarController.availableBarRegion(in: bottom, avoiding: regions)
    #expect(result.height == 64)
    #expect(regions.allSatisfy { !result.intersects($0) })
}

@MainActor
@Test func controllerPreservesCallerInsetsWhenHidingAndSwitchingTabs() {
    let controller = TabBarController()
    let children = makeViewControllers(count: 2)
    let original = UIEdgeInsets(top: 3, left: 5, bottom: 7, right: 9)
    children[0].additionalSafeAreaInsets = original
    let window = attachToWindow(controller)
    controller.setViewControllers(children, items: makeItems(count: 2))
    controller.view.layoutIfNeeded()
    controller.setTabBarHidden(true, animated: false)
    #expect(children[0].additionalSafeAreaInsets == original)
    controller.setTabBarHidden(false, animated: false)
    controller.selectedIndex = 1
    #expect(children[0].additionalSafeAreaInsets == original)
    withExtendedLifetime(window) {}
}

@Test func stylePresetsExposeDistinctLightAndDarkDefaults() {
    let light = TabBarStyle.default
    let dark = TabBarStyle.dark

    #expect(light.isDark == false)
    #expect(dark.isDark == true)
    #expect(light.backgroundColor != dark.backgroundColor)
    #expect(light.selectedIconColor != light.iconColor)
    #expect(dark.selectedIconColor != dark.iconColor)
}

@Test func styleEqualityReflectsConfigurationChanges() {
    let original = TabBarStyle.default
    var changed = TabBarStyle.default

    #expect(original == changed)

    changed.isDark = true

    #expect(original != changed)
}

@Test func tabBarItemAnimationUsesExpectedDefaults() {
    let animation = TabBarItemAnimation(name: "TabChats")

    #expect(animation.name == "TabChats")
    #expect(animation.offset == .zero)
    #expect(animation.playbackMode == .playOnce)
}

@Test func tabBarItemStoresExplicitConfiguration() {
    let image = UIImage(systemName: "message")
    let selectedImage = UIImage(systemName: "message.fill")
    let animation = TabBarItemAnimation(name: "TabChats", bundle: .main, offset: CGPoint(x: 1.0, y: -2.0), playbackMode: .loop)

    let item = TabBarItem(
        id: "chats",
        title: "聊天",
        image: image,
        selectedImage: selectedImage,
        badgeValue: "9",
        animation: animation,
        accessibilityIdentifier: "tab.chats"
    )

    #expect(item.id == "chats")
    #expect(item.title == "聊天")
    #expect(item.image == image)
    #expect(item.selectedImage == selectedImage)
    #expect(item.badgeValue == "9")
    #expect(item.customIcon == animation.makeCustomIcon())
    #expect(item.accessibilityIdentifier == "tab.chats")
}

@MainActor
@Test func tabBarViewClampsSelectedIndexToAvailableItems() {
    let tabBar = TabBarView(style: .default)
    tabBar.setItems(makeItems(count: 2), selectedIndex: 10)

    #expect(tabBar.selectedIndex == 1)

    tabBar.selectedIndex = -3

    #expect(tabBar.selectedIndex == 0)
}

@MainActor
@Test func tabBarViewEnabledStateControlsInteractionAndOpacity() {
    let tabBar = TabBarView(style: .default)

    tabBar.isTabBarEnabled = false

    #expect(tabBar.isUserInteractionEnabled == false)
    #expect(tabBar.alpha.isApproximatelyEqual(to: 0.7))

    tabBar.isTabBarEnabled = true

    #expect(tabBar.isUserInteractionEnabled == true)
    #expect(tabBar.alpha == 1.0)
}

@MainActor
@Test func tabBarViewContentHeightFallsBackToEstimatedHeightBeforeLayout() {
    let tabBar = TabBarView(style: .default)

    #expect(tabBar.contentHeight == 64.0)
    #expect(tabBar.intrinsicContentSize.height == 64.0)
}

@MainActor
@Test func controllerSetsInitialSelectionAndClampsOutOfRangeInitialIndex() {
    let controller = TabBarController(style: .default)
    let viewControllers = makeViewControllers(count: 2)

    controller.setViewControllers(viewControllers, items: makeItems(count: 2), selectedIndex: 99)

    #expect(controller.viewControllers == viewControllers)
    #expect(controller.selectedIndex == 1)
    #expect(controller.selectedViewController === viewControllers[1])
    #expect(viewControllers[1].parent === controller)
}

@MainActor
@Test func controllerSelectedIndexIgnoresInvalidValuesAndSwitchesValidValues() {
    let controller = TabBarController(style: .default)
    let viewControllers = makeViewControllers(count: 2)
    controller.setViewControllers(viewControllers, items: makeItems(count: 2), selectedIndex: 0)

    controller.selectedIndex = 9

    #expect(controller.selectedIndex == 0)
    #expect(controller.selectedViewController === viewControllers[0])

    controller.selectedIndex = 1

    #expect(controller.selectedIndex == 1)
    #expect(controller.tabBar.selectedIndex == 1)
    #expect(controller.selectedViewController === viewControllers[1])
}

@MainActor
@Test func controllerReloadsItemsWithoutChangingSelectedIndex() {
    let controller = TabBarController(style: .default)
    controller.setViewControllers(makeViewControllers(count: 2), items: makeItems(count: 2), selectedIndex: 1)

    let updatedItems = [
        TabBarItem(id: "tab-0", title: "首页", badgeValue: "1"),
        TabBarItem(id: "tab-1", title: "设置", badgeValue: "2"),
    ]
    controller.reloadTabBarItems(updatedItems)

    #expect(controller.selectedIndex == 1)
    #expect(controller.tabBar.items == updatedItems)
}

@MainActor
@Test func controllerHiddenStateUpdatesTabBarVisibilityAndChildInsets() {
    let controller = TabBarController(style: .default)
    let child = UIViewController()
    attachToWindow(controller)
    controller.setViewControllers([child], items: makeItems(count: 1), selectedIndex: 0)
    controller.view.layoutIfNeeded()

    let visibleInset = child.additionalSafeAreaInsets.bottom

    controller.setTabBarHidden(true, animated: false)

    #expect(controller.tabBar.alpha == 0.0)
    #expect(controller.tabBarTotalHeight == 0.0)
    #expect(child.additionalSafeAreaInsets.bottom == 0.0)

    controller.setTabBarHidden(false, animated: false)

    #expect(controller.tabBar.alpha == 1.0)
    #expect(controller.tabBarTotalHeight > 0.0)
    #expect(child.additionalSafeAreaInsets.bottom == visibleInset)
}

@MainActor
@Test func controllerStyleSetterUpdatesTabBarAndBackground() {
    let controller = TabBarController(style: .default)
    controller.loadViewIfNeeded()

    controller.style = .dark

    #expect(controller.tabBar.style == .dark)
    #expect(controller.view.backgroundColor == TabBarStyle.dark.backgroundColor)
}

@MainActor
@Test func controllerForwardsSelectionDecisionToDelegate() {
    let controller = TabBarController(style: .default)
    let delegate = ControllerDelegateSpy()
    let viewControllers = makeViewControllers(count: 2)
    controller.delegate = delegate
    controller.setViewControllers(viewControllers, items: makeItems(count: 2), selectedIndex: 0)

    delegate.shouldSelectResult = false

    let shouldSelect = controller.tabBarView(controller.tabBar, shouldSelect: controller.tabBar.items[1], at: 1)

    #expect(shouldSelect == false)
    #expect(delegate.shouldSelectCalls == [1])
}

@MainActor
@Test func controllerSelectCallbackSwitchesSelectionAndNotifiesDelegate() {
    let controller = TabBarController(style: .default)
    let delegate = ControllerDelegateSpy()
    let viewControllers = makeViewControllers(count: 2)
    controller.delegate = delegate
    controller.setViewControllers(viewControllers, items: makeItems(count: 2), selectedIndex: 0)

    controller.tabBarView(controller.tabBar, didSelect: controller.tabBar.items[1], at: 1)

    #expect(controller.selectedViewController === viewControllers[1])
    #expect(delegate.didSelectCalls == [1])
}

@MainActor
@Test func controllerForwardsReselectAndDoubleTapCallbacks() {
    let controller = TabBarController(style: .default)
    let delegate = ControllerDelegateSpy()
    controller.delegate = delegate
    controller.setViewControllers(makeViewControllers(count: 2), items: makeItems(count: 2), selectedIndex: 1)

    controller.tabBarView(controller.tabBar, didReselect: controller.tabBar.items[1], at: 1)
    controller.tabBarView(controller.tabBar, didDoubleTap: controller.tabBar.items[1], at: 1)
    controller.tabBarView(controller.tabBar, didLongPress: controller.tabBar.items[1], at: 1)

    #expect(delegate.didReselectCalls == [1])
    #expect(delegate.didDoubleTapCalls == [1])
    #expect(delegate.didLongPressCalls == [1])
}

@MainActor
@Test func controllerPreservesDisabledAlphaAcrossHideAndShow() {
    let controller = TabBarController(style: .default)
    attachToWindow(controller)
    controller.setViewControllers(makeViewControllers(count: 2), items: makeItems(count: 2))

    controller.setTabBarEnabled(false, animated: false)
    #expect(controller.tabBar.alpha.isApproximatelyEqual(to: 0.7))

    controller.setTabBarHidden(true, animated: false)
    #expect(controller.tabBar.alpha == 0.0)

    controller.setTabBarHidden(false, animated: false)
    #expect(controller.tabBar.alpha.isApproximatelyEqual(to: 0.7))
}

@MainActor
@Test func controllerForwardsStatusBarAndOrientationToSelectedChild() {
    let controller = TabBarController(style: .default)
    let children = makeViewControllers(count: 2)
    controller.setViewControllers(children, items: makeItems(count: 2), selectedIndex: 1)

    #expect(controller.childForStatusBarStyle === children[1])
    #expect(controller.childForStatusBarHidden === children[1])
    #expect(controller.childForHomeIndicatorAutoHidden === children[1])
}

@MainActor
@Test func styleAutomaticResolvesDarkAndLightFromTraitCollection() {
    let style = TabBarStyle.automatic
    let lightTraits = UITraitCollection(userInterfaceStyle: .light)
    let darkTraits = UITraitCollection(userInterfaceStyle: .dark)

    #expect(style.resolvedIsDark(for: lightTraits) == false)
    #expect(style.resolvedIsDark(for: darkTraits) == true)
}

@MainActor
@Test func liquidLensUpdatesWithoutCrashing() {
    let lens = LiquidLensView()
    lens.update(
        size: CGSize(width: 300, height: 64),
        selectionOrigin: .zero,
        selectionSize: CGSize(width: 100, height: 64),
        inset: 4.0,
        isDark: false,
        isLifted: false,
        transition: .immediate
    )
    #expect(lens.contentView.bounds.size == CGSize(width: 300, height: 64))
    #expect(lens.selectedContentView.bounds.size == CGSize(width: 300, height: 64))
}

@MainActor
@Test func itemRespectsOriginalRenderingModeAndCustomIcon() {
    let itemView = TabBarItemContentView()
    let originalImage = UIGraphicsImageRenderer(size: CGSize(width: 24, height: 24)).image { ctx in
        UIColor.red.setFill()
        ctx.fill(CGRect(x: 0, y: 0, width: 24, height: 24))
    }.withRenderingMode(.alwaysOriginal)

    let imageItem = TabBarItem(id: "orig", title: "原色", image: originalImage)
    itemView.update(item: imageItem, theme: .default, isSelected: false, availableSize: CGSize(width: 80, height: 56), transition: .immediate)
    let imageView = descendants(of: itemView).compactMap { $0 as? UIImageView }.first
    #expect(imageView?.image?.renderingMode == .alwaysOriginal)

    final class SpyIconView: UIView, TabBarIconView {
        var updateCount = 0
        var playCount = 0
        func update(isSelected _: Bool, style _: TabBarStyle, size _: CGSize) { updateCount += 1 }
        func playSelectionAnimation() { playCount += 1 }
    }

    var createdSpies: [SpyIconView] = []
    let customItem = TabBarItem(
        id: "custom",
        title: "自定义",
        customIcon: TabBarCustomIcon(id: "spy", makeView: {
            let spy = SpyIconView()
            createdSpies.append(spy)
            return spy
        })
    )
    itemView.update(item: customItem, theme: .default, isSelected: true, availableSize: CGSize(width: 80, height: 56), transition: .immediate)
    itemView.playSelectionAnimation()
    #expect(createdSpies.count == 1)
    #expect(createdSpies[0].updateCount == 1)
    #expect(createdSpies[0].playCount == 1)
}

@MainActor
@Test func longPressGestureOnlyBeginsInVerticalLayout() {
    let content = TabBarContentView()
    let items = makeItems(count: 2).map { item in
        TabBarContentView.Item(
            tabBarItem: item,
            action: { _ in },
            doubleTapAction: nil,
            contextAction: { _, _ in }
        )
    }
    let longPress = UILongPressGestureRecognizer()

    _ = content.update(
        items: items,
        params: .init(theme: .default, selectedIndex: 0, isVertical: false),
        availableSize: CGSize(width: 300, height: 64),
        transition: .immediate
    )
    #expect(content.gestureRecognizerShouldBegin(longPress) == false)

    _ = content.update(
        items: items,
        params: .init(theme: .default, selectedIndex: 0, isVertical: true),
        availableSize: CGSize(width: TabBarView.verticalBarExtent, height: 200),
        transition: .immediate
    )
    #expect(content.gestureRecognizerShouldBegin(longPress) == true)
}

@MainActor
@Test func horizontalContentSupportsRTLLayout() {
    let content = TabBarContentView()
    content.semanticContentAttribute = .forceRightToLeft
    let items = makeItems(count: 2).map { item in
        TabBarContentView.Item(tabBarItem: item, action: { _ in }, doubleTapAction: nil, contextAction: nil)
    }
    _ = content.update(
        items: items,
        params: .init(theme: .default, selectedIndex: 0, isVertical: false),
        availableSize: CGSize(width: 300, height: 64),
        transition: .immediate
    )
    let views = descendants(of: content)
        .compactMap { $0 as? TabBarItemContentView }
        .filter(\.isAccessibilityElement)
    let first = views.first { $0.accessibilityLabel == "Tab 0" }
    let second = views.first { $0.accessibilityLabel == "Tab 1" }
    #expect(first != nil && second != nil)
    #expect(first!.frame.minX > second!.frame.minX)
}

@Test func lensFlexIsMirrorSymmetricForOppositeDirections() {
    let size = CGSize(width: 110, height: 56)
    let right = LensFlex.target(size: size, velocity: CGPoint(x: 800, y: 0), acceleration: CGPoint(x: 1500, y: 0))
    let left = LensFlex.target(size: size, velocity: CGPoint(x: -800, y: 0), acceleration: CGPoint(x: 1500, y: 0))

    #expect(right.scaleX.isApproximatelyEqual(to: left.scaleX))
    #expect(right.scaleY.isApproximatelyEqual(to: left.scaleY))
    #expect(right.driftX.isApproximatelyEqual(to: -left.driftX))
    #expect(right.scaleX > 1.0)
    #expect(right.scaleY < 1.0)
}

@Test func lensMotionPlanCarriesMomentumAndSettlesAtTarget() {
    let segment = LensPositionSegment(
        from: CGPoint(x: 50, y: 32),
        to: CGPoint(x: 250, y: 32),
        startTime: 0.0,
        duration: 0.4,
        progress: { cubicBezierProgress(0.380, 0.700, 0.125, 1.000, fraction: $0) },
        initialVelocity: CGPoint(x: 400, y: 0)
    )
    let plan = LensMotionPlan(
        start: LensMotionState(time: 0.0),
        segment: segment,
        isFlexActive: true,
        size: CGSize(width: 100, height: 56)
    )

    #expect(plan.hasFlex == true)
    #expect(plan.positionKeyframes.first?.position == CGPoint(x: 50, y: 32))
    #expect(plan.positionKeyframes.last?.position == CGPoint(x: 250, y: 32))
    #expect(plan.states.last?.animator.isSettled == true)
}

@MainActor
@Test func controllerEnabledStateDelegatesToTabBarView() {
    let controller = TabBarController(style: .default)

    controller.setTabBarEnabled(false, animated: false)

    #expect(controller.tabBar.isTabBarEnabled == false)
    #expect(controller.tabBar.isUserInteractionEnabled == false)
    #expect(controller.tabBar.alpha.isApproximatelyEqual(to: 0.7))

    controller.setTabBarEnabled(true, animated: false)

    #expect(controller.tabBar.isTabBarEnabled == true)
    #expect(controller.tabBar.isUserInteractionEnabled == true)
    #expect(controller.tabBar.alpha == 1.0)
}

@MainActor
@Test func controllerLaysOutVisibleTabBarAtExpectedBottomSpacing() {
    let controller = TabBarController(style: .default)
    attachToWindow(controller, frame: CGRect(x: 0, y: 0, width: 402, height: 874))
    controller.setViewControllers(makeViewControllers(count: 1), items: makeItems(count: 1), selectedIndex: 0)
    controller.view.layoutIfNeeded()

    let expectedBottomSpacing = expectedTabBarBottomSpacing(for: controller.view.safeAreaInsets.bottom)

    #expect(controller.tabBar.frame.height > 0.0)
    #expect(controller.tabBar.frame.maxY == controller.view.bounds.maxY - expectedBottomSpacing)
}

private func makeItems(count: Int) -> [TabBarItem] {
    (0 ..< count).map { index in
        TabBarItem(
            id: "tab-\(index)",
            title: "Tab \(index)",
            image: UIImage(systemName: "circle"),
            selectedImage: UIImage(systemName: "circle.fill")
        )
    }
}

@MainActor
private func makeViewControllers(count: Int) -> [UIViewController] {
    (0 ..< count).map { index in
        let viewController = UIViewController()
        viewController.view.accessibilityIdentifier = "view-controller-\(index)"
        return viewController
    }
}

@MainActor
@discardableResult
private func attachToWindow(
    _ controller: UIViewController,
    frame: CGRect = CGRect(x: 0, y: 0, width: 390, height: 844)
) -> UIWindow {
    let window = UIWindow(frame: frame)
    window.rootViewController = controller
    window.makeKeyAndVisible()
    controller.loadViewIfNeeded()
    controller.view.frame = window.bounds
    controller.view.setNeedsLayout()
    controller.view.layoutIfNeeded()
    return window
}

private func expectedTabBarBottomSpacing(for bottomSafeArea: CGFloat) -> CGFloat {
    let navigationHeight: CGFloat
    if #available(iOS 26.0, *) {
        navigationHeight = bottomSafeArea.isLessThanOrEqualTo(0.0) ? 0.0 : min(bottomSafeArea, 20.0)
    } else {
        navigationHeight = bottomSafeArea.isLessThanOrEqualTo(0.0) ? 0.0 : bottomSafeArea
    }
    return max(navigationHeight, 8.0)
}

private extension CGFloat {
    func isApproximatelyEqual(to value: CGFloat, tolerance: CGFloat = 0.001) -> Bool {
        abs(self - value) <= tolerance
    }
}

@MainActor
private final class ControllerDelegateSpy: @MainActor TabBarControllerDelegate {
    var shouldSelectResult = true
    var shouldSelectCalls: [Int] = []
    var didSelectCalls: [Int] = []
    var didReselectCalls: [Int] = []
    var didDoubleTapCalls: [Int] = []
    var didLongPressCalls: [Int] = []

    func tabBarController(_: TabBarController, shouldSelect _: UIViewController, at index: Int) -> Bool {
        shouldSelectCalls.append(index)
        return shouldSelectResult
    }

    func tabBarController(_: TabBarController, didSelect _: UIViewController, at index: Int) {
        didSelectCalls.append(index)
    }

    func tabBarController(_: TabBarController, didReselect _: UIViewController, at index: Int) {
        didReselectCalls.append(index)
    }

    func tabBarController(_: TabBarController, didDoubleTap _: UIViewController, at index: Int) {
        didDoubleTapCalls.append(index)
    }

    func tabBarController(_: TabBarController, didLongPress _: UIViewController, at index: Int) {
        didLongPressCalls.append(index)
    }
}
