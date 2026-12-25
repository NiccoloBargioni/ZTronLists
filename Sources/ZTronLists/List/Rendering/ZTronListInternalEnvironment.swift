#if os(iOS)
import SwiftUI

private struct ZTronListMetricsKey: EnvironmentKey {
    static let defaultValue = ZTronListMetrics.resolve(
        style: .insetGrouped, generation: .classic, surroundings: ZTronListMetrics.Surroundings(width: 393, displayScale: 3, hasWideMargins: true)
    )
}

/// The part of the list's own scroll view that shows its content: where pinned headers and footers are held.
struct ZTronListViewport: Hashable, Sendable {
    /// The coordinate space of the list's scroll view.
    static let space = "ZTronList.viewport"
    /// The viewport's height; its top is the origin of `space`.
    var height: CGFloat
    /// Whether the list builds its rows on demand: a lazy stack holds a section's header and footer in view by
    /// itself, a plain stack does not.
    var isLazy: Bool
}

private struct ZTronListViewportKey: EnvironmentKey {
    static let defaultValue: ZTronListViewport? = nil
}

private struct ZTronListAppliedRowInsetsKey: EnvironmentKey {
    static let defaultValue = EdgeInsets()
}

private struct ZTronListRowTapsKey: EnvironmentKey {
    static let defaultValue = 0
}

private struct ZTronListRowHoldsSwitchKey: EnvironmentKey {
    static var defaultValue: Bool { false }
}

extension EnvironmentValues {
    /// How many times the enclosing row has been tapped: a button in the list's style runs at each change.
    var ztronListRowTaps: Int {
        get { self[ZTronListRowTapsKey.self] }
        set { self[ZTronListRowTapsKey.self] = newValue }
    }

    /// Whether the enclosing row holds a switch and so has no button of its own behind it
    /// (`ZTronListToggleStyle`): its buttons then answer on their own labels.
    var ztronListRowHoldsSwitch: Bool {
        get { self[ZTronListRowHoldsSwitchKey.self] }
        set { self[ZTronListRowHoldsSwitchKey.self] = newValue }
    }

    /// The metrics the enclosing `ZTronList` resolved for its style, the OS generation and its width.
    var ztronListMetrics: ZTronListMetrics {
        get { self[ZTronListMetricsKey.self] }
        set { self[ZTronListMetricsKey.self] = newValue }
    }

    /// The viewport of the list's own scroll view; `nil` in a list without one (`ztronListScrollContainer(.none)`).
    var ztronListViewport: ZTronListViewport? {
        get { self[ZTronListViewportKey.self] }
        set { self[ZTronListViewportKey.self] = newValue }
    }

    /// The padding the row container has already put around the row's content; `ztronListRowInsets` corrects it.
    var ztronListAppliedRowInsets: EdgeInsets {
        get { self[ZTronListAppliedRowInsetsKey.self] }
        set { self[ZTronListAppliedRowInsetsKey.self] = newValue }
    }
}

extension ZTronListMetrics.Insets {
    var edgeInsets: EdgeInsets {
        EdgeInsets(top: self.top, leading: self.leading, bottom: self.bottom, trailing: self.trailing)
    }
}

extension ZTronListGeneration {
    /// The generation of the OS the app is running on.
    static var current: ZTronListGeneration {
        if #available(iOS 27.0, *) { return .glass27 }
        if #available(iOS 26.0, *) { return .glass26 }
        if #available(iOS 18.0, *) { return .classic18 }
        return .classic
    }
}
#endif
