#if os(iOS)
public import SwiftUI

extension View {
    /// Replaces the background of the row this view is, as `listRowBackground(_:)` does. `nil` keeps the style's.
    public func ztronListRowBackground<Background: View>(_ view: Background?) -> some View {
        self.preference(key: ZTronListRowBackgroundKey.self, value: view.map { ZTronListRowBackground($0) })
    }

    /// Replaces the padding around the content of the row this view is, as `listRowInsets(_:)` does.
    /// `nil` keeps the style's.
    public func ztronListRowInsets(_ insets: EdgeInsets?) -> some View {
        self.modifier(ZTronListRowInsetsModifier(insets: insets))
    }

    /// Shows or hides the separators of the row this view is, as `listRowSeparator(_:edges:)` does.
    public func ztronListRowSeparator(_ visibility: Visibility, edges: VerticalEdge.Set = .all) -> some View {
        self.transformPreference(ZTronListRowSeparatorKey.self) { traits in
            if edges.contains(.top) { traits.topVisibility = visibility }
            if edges.contains(.bottom) { traits.bottomVisibility = visibility }
        }
    }

    /// Tints the separators of the row this view is, as `listRowSeparatorTint(_:edges:)` does.
    public func ztronListRowSeparatorTint(_ color: Color?, edges: VerticalEdge.Set = .all) -> some View {
        self.transformPreference(ZTronListRowSeparatorKey.self) { traits in
            if edges.contains(.top) { traits.topTint = color }
            if edges.contains(.bottom) { traits.bottomTint = color }
        }
    }

    /// Highlights the row this view is, as a list highlights a row while its button is pressed. For rows whose
    /// control is not a `Button` (a gesture of your own): pass whether it is being pressed.
    public func ztronListRowHighlighted(_ isHighlighted: Bool) -> some View {
        self.transformPreference(ZTronListRowHighlightKey.self) { value in
            value = value || isHighlighted
        }
    }
}

/// Hands the requested insets to the row. From iOS 16 the row's layout reads them; on iOS 15, which has no `Layout`,
/// the padding the row container applied is turned into the requested one by padding the difference (negative
/// where the content has to move into the container's padding).
struct ZTronListRowInsetsModifier: ViewModifier {
    let insets: EdgeInsets?

    @Environment(\.ztronListAppliedRowInsets) private var applied

    func body(content: Content) -> some View {
        if #available(iOS 16.0, *) {
            content.layoutValue(key: ZTronListRowInsetsLayoutKey.self, value: self.insets)
        } else if let insets = self.insets {
            content
                .environment(\.ztronListAppliedRowInsets, insets)
                .padding(EdgeInsets(
                    top: insets.top - self.applied.top,
                    leading: insets.leading - self.applied.leading,
                    bottom: insets.bottom - self.applied.bottom,
                    trailing: insets.trailing - self.applied.trailing
                ))
        } else {
            content
        }
    }
}
#endif
