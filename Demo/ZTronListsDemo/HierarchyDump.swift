import SwiftUI
import UIKit

/// Demo-only instrument (UIKit is allowed in the demo, not in the package): writes the window's view hierarchy
/// with frames, fonts, colours, symbol configurations and effects to Documents/dump.txt, so the native list's exact
/// geometry can be read instead of estimated from screenshots. Triggered by `-ZTDump 1`.
@MainActor
enum HierarchyDump {
    static func schedule(after seconds: Double) {
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: UInt64(max(seconds, 0) * 1_000_000_000))
            run()
        }
    }

    static var keyWindow: UIWindow? {
        let windows = UIApplication.shared.connectedScenes.compactMap { $0 as? UIWindowScene }.flatMap { $0.windows }
        return windows.first(where: { $0.isKeyWindow }) ?? windows.first
    }

    static func run() {
        let url = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("dump.txt")
        run(to: url)
    }

    static func run(to url: URL) {
        guard let window = keyWindow else { return }
        let traits = window.traitCollection
        var lines = ["window \(fmt(window.bounds)) scale=\(window.screen.scale) h=\(sizeClass(traits.horizontalSizeClass)) v=\(sizeClass(traits.verticalSizeClass)) safe=\(fmt(window.safeAreaInsets)) style=\(traits.userInterfaceStyle == .dark ? "dark" : "light")"]
        walk(window, depth: 0, window: window, into: &lines)
        try? (lines.joined(separator: "\n") + "\n").write(to: url, atomically: true, encoding: .utf8)
    }

    /// Puts the list cell at `index` (top to bottom) in UIKit's highlighted state: what a pressed row looks like.
    static func highlightCell(at index: Int) {
        guard let window = keyWindow else { return }
        var cells: [UICollectionViewCell] = []
        func collect(_ view: UIView) {
            if let cell = view as? UICollectionViewCell { cells.append(cell) }
            view.subviews.forEach(collect)
        }
        collect(window)
        cells.sort { $0.convert($0.bounds, to: window).minY < $1.convert($1.bounds, to: window).minY }
        guard cells.indices.contains(index) else { return }
        cells[index].isHighlighted = true
    }

    /// Scrolls the list (either engine: the first scroll view that has something to scroll) `points` down from its
    /// top, so both engines are compared at exactly the same offset.
    static func scroll(by points: CGFloat) {
        guard let window = keyWindow, let scroll = firstScrollView(in: window) else { return }
        scroll.setContentOffset(CGPoint(x: scroll.contentOffset.x, y: points - scroll.adjustedContentInset.top), animated: false)
    }

    private static func firstScrollView(in view: UIView) -> UIScrollView? {
        if let scroll = view as? UIScrollView, scroll.contentSize.height > scroll.bounds.height { return scroll }
        for sub in view.subviews {
            if let found = firstScrollView(in: sub) { return found }
        }
        return nil
    }

    private static func walk(_ view: UIView, depth: Int, window: UIWindow, into lines: inout [String]) {
        let frame = view.convert(view.bounds, to: window)
        var parts = ["\(String(repeating: "  ", count: depth))\(type(of: view))", "frame=\(fmt(frame))"]
        if view.alpha != 1 { parts.append("alpha=\(num(view.alpha))") }
        if view.isHidden { parts.append("hidden") }
        if let bg = view.backgroundColor, bg != .clear { parts.append("bg=\(describe(bg, window, in: view))") }
        if view.layer.cornerRadius != 0 {
            parts.append("corner=\(num(view.layer.cornerRadius))/\(view.layer.cornerCurve.rawValue)")
            if view.layer.maskedCorners.rawValue != 15 { parts.append("masked=\(view.layer.maskedCorners.rawValue)") }
        }
        if view.layer.shadowOpacity > 0 {
            parts.append("shadow=op\(num(CGFloat(view.layer.shadowOpacity))),r\(num(view.layer.shadowRadius)),off\(num(view.layer.shadowOffset.width)),\(num(view.layer.shadowOffset.height))")
        }
        if view.layer.borderWidth > 0 { parts.append("border=\(num(view.layer.borderWidth))") }
        if view.clipsToBounds { parts.append("clips") }
        // A material (UIKit's blur view or SwiftUI's `Material`) draws through a backdrop layer.
        let layerClass = String(describing: type(of: view.layer))
        if layerClass.contains("Backdrop") { parts.append("backdrop") }
        if view.layer.compositingFilter != nil { parts.append("filter=\(String(describing: view.layer.compositingFilter!))") }
        if let label = view as? UILabel {
            parts.append("text=\"\(label.text ?? "")\" font=\(label.font.fontName)@\(num(label.font.pointSize)) color=\(describe(label.textColor, window)) lines=\(label.numberOfLines)")
        }
        if let imageView = view as? UIImageView, let image = imageView.image {
            parts.append("image=\(fmt(image.size)) tint=\(describe(imageView.tintColor, window)) mode=\(imageView.contentMode.rawValue)")
            if let config = image.symbolConfiguration {
                parts.append("symbol=\(String(describing: config).replacingOccurrences(of: "\n", with: " "))")
            }
            if image.isSymbolImage { parts.append("isSymbol") }
        }
        if let effectView = view as? UIVisualEffectView {
            parts.append("effect=\(effectView.effect.map { String(describing: $0) } ?? "nil")")
        }
        if let scroll = view as? UIScrollView {
            parts.append("offset=\(fmt(scroll.contentOffset)) contentSize=\(fmt(scroll.contentSize)) adjInset=\(fmt(scroll.adjustedContentInset))")
        }
        let name = String(describing: type(of: view))
        if name.contains("Cell") || name.contains("CollectionView") || name.contains("TableView") {
            parts.append("margins=\(fmt(view.layoutMargins))")
        }
        for layer in view.layer.sublayers ?? [] where layer.delegate == nil {
            var l = "layer:\(type(of: layer))\(fmt(layer.frame))"
            if let shape = layer as? CAShapeLayer { l += "fill=\(shape.fillColor.map { describe(UIColor(cgColor: $0), window) } ?? "nil")" }
            if let bg = layer.backgroundColor { l += "bg=\(describe(UIColor(cgColor: bg), window))" }
            if layer.cornerRadius != 0 { l += "corner=\(num(layer.cornerRadius))" }
            parts.append(l)
        }
        lines.append(parts.joined(separator: " "))
        // From iOS 26 SwiftUI draws text, shapes and fills in layers of its own, without a view each.
        if #available(iOS 26.0, *) {
            for layer in view.layer.sublayers ?? [] where !(layer.delegate is UIView) {
                walk(layer, depth: depth + 1, window: window, into: &lines)
            }
        }
        for sub in view.subviews { walk(sub, depth: depth + 1, window: window, into: &lines) }
    }

    /// A layer that belongs to no view, and the layers under it.
    private static func walk(_ layer: CALayer, depth: Int, window: UIWindow, into lines: inout [String]) {
        let frame = layer.convert(layer.bounds, to: window.layer)
        var parts = ["\(String(repeating: "  ", count: depth))L:\(type(of: layer))", "frame=\(fmt(frame))"]
        if layer.opacity != 1 { parts.append("alpha=\(num(CGFloat(layer.opacity)))") }
        if layer.isHidden { parts.append("hidden") }
        if let bg = layer.backgroundColor, bg.alpha > 0 { parts.append("bg=\(describe(UIColor(cgColor: bg), window))") }
        if let shape = layer as? CAShapeLayer, let fill = shape.fillColor {
            parts.append("fill=\(describe(UIColor(cgColor: fill), window))")
        }
        if layer.cornerRadius != 0 { parts.append("corner=\(num(layer.cornerRadius))/\(layer.cornerCurve.rawValue)") }
        if layer.contents != nil { parts.append("contents") }
        if layer.mask != nil { parts.append("mask") }
        if layer.masksToBounds { parts.append("clips") }
        if String(describing: type(of: layer)).contains("Backdrop") { parts.append("backdrop") }
        if let filters = layer.filters, !filters.isEmpty { parts.append("filters=\(filters.count)") }
        if layer.borderWidth > 0 { parts.append("border=\(num(layer.borderWidth))") }
        lines.append(parts.joined(separator: " "))
        for sub in layer.sublayers ?? [] where !(sub.delegate is UIView) {
            walk(sub, depth: depth + 1, window: window, into: &lines)
        }
    }

    private static func sizeClass(_ c: UIUserInterfaceSizeClass) -> String {
        switch c {
        case .compact: return "compact"
        case .regular: return "regular"
        default: return "unspecified"
        }
    }

    private static func num(_ v: CGFloat) -> String {
        guard v.isFinite, abs(v) < 1e9 else { return v.isNaN ? "nan" : (v < 0 ? "-inf" : "inf") }
        let r = (v * 100).rounded() / 100
        return r == r.rounded() ? String(Int(r)) : String(format: "%.2f", r)
    }

    private static func fmt(_ r: CGRect) -> String { "(\(num(r.minX)),\(num(r.minY)) \(num(r.width))x\(num(r.height)))" }
    private static func fmt(_ s: CGSize) -> String { "\(num(s.width))x\(num(s.height))" }
    private static func fmt(_ p: CGPoint) -> String { "(\(num(p.x)),\(num(p.y)))" }
    private static func fmt(_ i: UIEdgeInsets) -> String { "t\(num(i.top)) l\(num(i.left)) b\(num(i.bottom)) r\(num(i.right))" }

    /// `view`'s own traits resolve the colour: `preferredColorScheme` overrides the appearance below the window.
    private static func describe(_ color: UIColor?, _ window: UIWindow, in view: UIView? = nil) -> String {
        guard let color else { return "nil" }
        let resolved = color.resolvedColor(with: (view ?? window).traitCollection)
        var r: CGFloat = 0, g: CGFloat = 0, b: CGFloat = 0, a: CGFloat = 0
        if resolved.getRed(&r, green: &g, blue: &b, alpha: &a) {
            return "rgba(\(Int((r * 255).rounded())),\(Int((g * 255).rounded())),\(Int((b * 255).rounded())),\(num(a)))"
        }
        return String(describing: resolved)
    }
}
