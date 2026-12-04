//
//  CAFilterBridge.swift
//  TabBar
//
//  Created by Sun on 2026/4/21.
//

import Foundation
import QuartzCore
import UIKit

// MARK: - CAFilterBridge

/// 私有 `CAFilter` / `CABackdropLayer` 桥接。
@MainActor
enum CAFilterBridge {
    private enum Obfuscated {
        /// "CAFilter"
        static let filterClassName = "Q0FGaWx0ZXI="
        /// "filterWithName:"
        static let filterWithNameSelector = "ZmlsdGVyV2l0aE5hbWU6"
        /// "gaussianBlur"
        static let gaussianBlur = "Z2F1c3NpYW5CbHVy"
        /// "colorMatrix"
        static let colorMatrix = "Y29sb3JNYXRyaXg="
        /// "CABackdropLayer"
        static let backdropLayerClassName = "Q0FCYWNrZHJvcExheWVy"
        /// "setScale:"
        static let setScaleSelector = "c2V0U2NhbGU6"
    }

    private static let filterClass: AnyClass? = NSClassFromString(decode(Obfuscated.filterClassName))
    private static let backdropLayerClass: AnyClass? = NSClassFromString(decode(Obfuscated.backdropLayerClassName))

    private static let filterWithNameSelector = Selector(decode(Obfuscated.filterWithNameSelector))
    private static let setScaleSelector = Selector(decode(Obfuscated.setScaleSelector))
    private static let allocSelector = NSSelectorFromString("alloc")
    private static let initSelector = #selector(NSObject.init)

    private static func makeFilter(name: String) -> NSObject? {
        guard let cls = (filterClass as AnyObject?) as? NSObjectProtocol,
              cls.responds(to: filterWithNameSelector)
        else { return nil }
        let decoded = decode(name)
        guard !decoded.isEmpty else { return nil }
        return cls.perform(filterWithNameSelector, with: decoded)?.takeUnretainedValue() as? NSObject
    }

    /// 构造 `gaussianBlur` 私有 `CAFilter`。
    static func makeGaussianBlur() -> NSObject? {
        makeFilter(name: Obfuscated.gaussianBlur)
    }

    /// 构造 `colorMatrix` 私有 `CAFilter`。
    static func makeColorMatrix() -> NSObject? {
        makeFilter(name: Obfuscated.colorMatrix)
    }

    /// 通过反射创建一个 `CABackdropLayer` 实例。
    static func makeBackdropLayer() -> CALayer? {
        guard let cls = (backdropLayerClass as AnyObject?) as? NSObjectProtocol,
              cls.responds(to: allocSelector),
              let allocatedUnmanaged = cls.perform(allocSelector)
        else { return nil }
        let allocated = allocatedUnmanaged.takeUnretainedValue() as AnyObject
        guard allocated.responds(to: initSelector) else {
            allocatedUnmanaged.release()
            return nil
        }
        return (allocated as? NSObjectProtocol)?.perform(initSelector)?.takeRetainedValue() as? CALayer
    }

    /// 调用 `CABackdropLayer` 的私有 `setScale:` 方法。
    static func setBackdropScale(_ layer: NSObject, scale: Double) {
        guard layer.responds(to: setScaleSelector),
              let method = layer.method(for: setScaleSelector)
        else { return }
        let fn = unsafeBitCast(method, to: (@convention(c) (AnyObject, Selector, Double) -> Void).self)
        fn(layer, setScaleSelector, scale)
    }

    private static func decode(_ base64: String) -> String {
        guard let data = Data(base64Encoded: base64),
              let string = String(data: data, encoding: .utf8)
        else { return "" }
        return string
    }
}

// MARK: - CAFilterInputKey

enum CAFilterInputKey {
    /// "inputRadius"
    static let radius = decode("aW5wdXRSYWRpdXM=")
    /// "inputNormalizeEdges"
    static let normalizeEdges = decode("aW5wdXROb3JtYWxpemVFZGdlcw==")
    /// "inputColorMatrix"
    static let colorMatrix = decode("aW5wdXRDb2xvck1hdHJpeA==")

    private static func decode(_ base64: String) -> String {
        guard let data = Data(base64Encoded: base64),
              let string = String(data: data, encoding: .utf8)
        else { return "" }
        return string
    }
}
