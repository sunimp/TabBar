//
//  LiquidLensBridge.swift
//  TabBar
//
//  Created by Sun on 2026/4/22.
//

import Foundation
import UIKit

/// `_UILiquidLensView` 私有 API 桥接。
///
/// 所有反射调用均先检查 `responds(to:)`，任意 selector 缺失时通过 `isAvailable` 或安全早退降级，避免运行时崩溃。
@MainActor
enum LiquidLensBridge {
    private enum Obfuscated {
        /// "_UILiquidLensView"
        static let className = "X1VJTGlxdWlkTGVuc1ZpZXc="
        /// "initWithRestingBackground:"
        static let initSelector = "aW5pdFdpdGhSZXN0aW5nQmFja2dyb3VuZDo="
        /// "setLiftedContainerView:"
        static let setLiftedContainer = "c2V0TGlmdGVkQ29udGFpbmVyVmlldzo="
        /// "setLiftedContentView:"
        static let setLiftedContent = "c2V0TGlmdGVkQ29udGVudFZpZXc6"
        /// "setOverridePunchoutView:"
        static let setOverridePunchout = "c2V0T3ZlcnJpZGVQdW5jaG91dFZpZXc6"
        /// "setLiftedContentMode:"
        static let setLiftedContentMode = "c2V0TGlmdGVkQ29udGVudE1vZGU6"
        /// "setStyle:"
        static let setStyle = "c2V0U3R5bGU6"
        /// "setWarpsContentBelow:"
        static let setWarpsContentBelow = "c2V0V2FycHNDb250ZW50QmVsb3c6"
        /// "setLifted:animated:alongsideAnimations:completion:"
        static let setLifted = "c2V0TGlmdGVkOmFuaW1hdGVkOmFsb25nc2lkZUFuaW1hdGlvbnM6Y29tcGxldGlvbjo="
        /// "_lifted"
        static let isLifted = "X2xpZnRlZA=="
        /// "flexInteraction"
        static let flexInteraction = "ZmxleEludGVyYWN0aW9u"
        /// "setPreferredFlexSources:"
        static let setPreferredFlexSources = "c2V0UHJlZmVycmVkRmxleFNvdXJjZXM6"
        /// "preferredFlexSources"
        static let preferredFlexSources = "cHJlZmVycmVkRmxleFNvdXJjZXM="
    }

    private static let lensClass: AnyClass? = NSClassFromString(decode(Obfuscated.className))
    private static let allocSel = NSSelectorFromString("alloc")
    private static let initSel = Selector(decode(Obfuscated.initSelector))
    private static let setLiftedContainerSel = Selector(decode(Obfuscated.setLiftedContainer))
    private static let setLiftedContentSel = Selector(decode(Obfuscated.setLiftedContent))
    private static let setOverridePunchoutSel = Selector(decode(Obfuscated.setOverridePunchout))
    private static let setLiftedContentModeSel = Selector(decode(Obfuscated.setLiftedContentMode))
    private static let setStyleSel = Selector(decode(Obfuscated.setStyle))
    private static let setWarpsContentBelowSel = Selector(decode(Obfuscated.setWarpsContentBelow))
    private static let setLiftedSel = Selector(decode(Obfuscated.setLifted))
    private static let isLiftedSel = Selector(decode(Obfuscated.isLifted))
    private static let flexInteractionKey = decode(Obfuscated.flexInteraction)
    private static let flexInteractionSel = Selector(flexInteractionKey)
    private static let setPreferredFlexSourcesSel = Selector(decode(Obfuscated.setPreferredFlexSources))
    private static let preferredFlexSourcesKey = decode(Obfuscated.preferredFlexSources)

    /// 检测当前系统是否具备完整可用的 `_UILiquidLensView` 及其必需方法。
    static var isAvailable: Bool {
        guard #available(iOS 26.0, *), let cls = lensClass as? NSObject.Type else {
            return false
        }
        return cls.instancesRespond(to: initSel)
            && cls.instancesRespond(to: setLiftedContainerSel)
            && cls.instancesRespond(to: setLiftedContentSel)
            && cls.instancesRespond(to: setOverridePunchoutSel)
            && cls.instancesRespond(to: setLiftedSel)
    }

    /// 创建 `_UILiquidLensView` 实例。
    static func makeLensView(restingBackground: UIView) -> UIView? {
        guard isAvailable, let cls = (lensClass as AnyObject?) as? NSObjectProtocol else { return nil }
        guard cls.responds(to: allocSel),
              let allocatedUnmanaged = cls.perform(allocSel)
        else { return nil }
        // `alloc` 返回 +1 对象，`initWithRestingBackground:` 消费该 +1 并返回新的 +1 对象。
        let allocated = allocatedUnmanaged.takeUnretainedValue() as AnyObject
        guard allocated.responds(to: initSel) else {
            allocatedUnmanaged.release()
            return nil
        }
        return (allocated as? NSObjectProtocol)?.perform(initSel, with: restingBackground)?.takeRetainedValue() as? UIView
    }

    static func setLiftedContainerView(_ lens: UIView, view: UIView) {
        guard lens.responds(to: setLiftedContainerSel) else { return }
        _ = lens.perform(setLiftedContainerSel, with: view)
    }

    static func setLiftedContentView(_ lens: UIView, view: UIView) {
        guard lens.responds(to: setLiftedContentSel) else { return }
        _ = lens.perform(setLiftedContentSel, with: view)
    }

    static func setOverridePunchoutView(_ lens: UIView, view: UIView) {
        guard lens.responds(to: setOverridePunchoutSel) else { return }
        _ = lens.perform(setOverridePunchoutSel, with: view)
    }

    static func setLiftedContentMode(_ lens: UIView, mode: Int32) {
        guard lens.responds(to: setLiftedContentModeSel),
              let method = lens.method(for: setLiftedContentModeSel)
        else { return }
        let fn = unsafeBitCast(method, to: (@convention(c) (AnyObject, Selector, Int32) -> Void).self)
        fn(lens, setLiftedContentModeSel, mode)
    }

    static func setStyle(_ lens: UIView, style: Int32) {
        guard lens.responds(to: setStyleSel),
              let method = lens.method(for: setStyleSel)
        else { return }
        let fn = unsafeBitCast(method, to: (@convention(c) (AnyObject, Selector, Int32) -> Void).self)
        fn(lens, setStyleSel, style)
    }

    static func setWarpsContentBelow(_ lens: UIView, warps: Bool) {
        guard lens.responds(to: setWarpsContentBelowSel),
              let method = lens.method(for: setWarpsContentBelowSel)
        else { return }
        let fn = unsafeBitCast(method, to: (@convention(c) (AnyObject, Selector, Bool) -> Void).self)
        fn(lens, setWarpsContentBelowSel, warps)
    }

    /// 禁用 UIKit 内置 `_UIFlexInteraction` 采样形变，交由 `LensMotionPlan` 精确驱动。
    static func disableBuiltInFlex(_ lens: UIView) {
        guard lens.responds(to: flexInteractionSel),
              let interaction = lens.value(forKey: flexInteractionKey) as? NSObject,
              interaction.responds(to: setPreferredFlexSourcesSel)
        else { return }
        interaction.setValue(0 as NSNumber, forKey: preferredFlexSourcesKey)
    }

    /// 读取当前透镜实际 lifted 状态（`-[_UILiquidLensView _lifted]`）。
    static func isLifted(_ lens: UIView) -> Bool? {
        guard lens.responds(to: isLiftedSel),
              let method = lens.method(for: isLiftedSel)
        else { return nil }
        let fn = unsafeBitCast(method, to: (@convention(c) (AnyObject, Selector) -> Bool).self)
        return fn(lens, isLiftedSel)
    }

    static func setLifted(
        _ lens: UIView,
        lifted: Bool,
        animated: Bool,
        alongside: (@convention(block) () -> Void)? = nil,
        completion: (@convention(block) () -> Void)? = nil
    ) {
        guard isLifted(lens) != lifted,
              lens.responds(to: setLiftedSel),
              let method = lens.method(for: setLiftedSel)
        else {
            alongside?()
            completion?()
            return
        }
        let fn = unsafeBitCast(
            method,
            to: (@convention(c) (AnyObject, Selector, Bool, Bool, (@convention(block) () -> Void)?, (@convention(block) () -> Void)?) -> Void).self
        )
        fn(lens, setLiftedSel, lifted, animated, alongside, completion)
    }

    private static func decode(_ base64: String) -> String {
        guard let data = Data(base64Encoded: base64),
              let string = String(data: data, encoding: .utf8)
        else { return "" }
        return string
    }
}
