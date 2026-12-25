#if os(iOS)
import SwiftUI

/// The insets a row asked for with `ztronListRowInsets(_:)`, read by the row's content layout.
@available(iOS 16.0, *)
struct ZTronListRowInsetsLayoutKey: LayoutValueKey {
    static let defaultValue: EdgeInsets? = nil
}

/// What a child of the row's layout is: the row's content, or one of the two invisible markers the layout puts
/// where the row's separator starts and ends.
enum ZTronListRowRole: Hashable, Sendable {
    case content
    case separatorLeading
    case separatorTrailing
}

@available(iOS 16.0, *)
struct ZTronListRowRoleKey: LayoutValueKey {
    static let defaultValue = ZTronListRowRole.content
}

/// One row: its content, inside the row's insets, and the two markers of its separator.
///
/// ## Why an effect that does nothing
///
/// SwiftUI snaps every view to the pixel grid, edge by edge, with `floor((x + pixel / 2) / pixel)` computed in
/// floating point, and `x` is counted from the nearest enclosing origin. In a native list every row is a hosting view
/// of its own, so that origin is the row; in one SwiftUI hierarchy it is the list, and `row origin + x` is a sum
/// whose rounding error decides every position that falls halfway between two pixels (a line of body text centred
/// in a 44 pt row at 3x is one) differently from row to row. A geometry effect starts a new origin, even one that
/// changes nothing (measured: `transformEffect`, `scaleEffect`, `rotationEffect`; not `offset`, `clipped`,
/// `compositingGroup`, `GeometryReader`). With the origin on the row, `ZTronListRowSizing.contentTop` repeats the
/// arithmetic of a native row and the halves fall the same way. See docs/parity/README.md, "Pixel rounding".
@available(iOS 16.0, *)
struct ZTronListRow<Content: View>: View {
    /// The style's insets, for a row that did not ask for its own.
    let defaultInsets: EdgeInsets
    /// The horizontal safe area the row runs under: its content stays clear of it, whatever the row's insets.
    var leadingSafeArea: CGFloat = 0
    var trailingSafeArea: CGFloat = 0
    let minimumHeight: CGFloat
    let displayScale: CGFloat
    /// Whether the row reports where its separator starts and ends (`ZTronListRowSeparatorKey`).
    var marksSeparator = true
    /// How far from the row's trailing edge its separator ends, unless the content says otherwise.
    var separatorTrailingInset: CGFloat = 0
    /// `ZTronListMetrics.rowFitSlack`.
    var fitSlack: CGFloat? = 8
    /// `ZTronListMetrics.separatorStartsInsideSafeArea`.
    var separatorStartsInsideSafeArea = false
    let content: Content

    var body: some View {
        ZTronListRowLayout(
            defaultInsets: self.defaultInsets,
            leadingSafeArea: self.leadingSafeArea,
            trailingSafeArea: self.trailingSafeArea,
            minimumHeight: self.minimumHeight,
            displayScale: self.displayScale,
            separatorTrailingInset: self.separatorTrailingInset,
            fitSlack: self.fitSlack,
            separatorStartsInsideSafeArea: self.separatorStartsInsideSafeArea
        ) {
            self.content.padding(.leading, ZTronListRowLayout.probe)
            if self.marksSeparator {
                ZTronListSeparatorMarkers()
            }
        }
        .transformEffect(.identity)
    }
}

/// Sizes a row and places its content as a native list does (`ZTronListRowSizing`), and puts the two markers of
/// the row's separator. Its content child arrives padded by `probe` on the leading side.
@available(iOS 16.0, *)
struct ZTronListRowLayout: Layout {
    let defaultInsets: EdgeInsets
    var leadingSafeArea: CGFloat = 0
    var trailingSafeArea: CGFloat = 0
    let minimumHeight: CGFloat
    let displayScale: CGFloat
    var separatorTrailingInset: CGFloat = 0
    var fitSlack: CGFloat? = 8
    var separatorStartsInsideSafeArea = false

    /// The padding the content arrives with on its leading side (see `separatorLeading`). The layout takes it back,
    /// so the content is sized and placed as if it were not there. A whole number of pixels at every scale.
    static let probe: CGFloat = 1

    /// Everything about one row at one width.
    private struct Plan {
        var insets: EdgeInsets
        var ideal: CGSize
        var offered: ProposedViewSize
        var rowHeight: CGFloat
        var contentTop: CGFloat
    }

    private func content(_ subviews: Subviews) -> LayoutSubview? {
        subviews.first { $0[ZTronListRowRoleKey.self] == .content }
    }

    /// The row's insets, from the row's own edges: its own or the style's, plus the safe area.
    private func insets(_ subview: LayoutSubview) -> EdgeInsets {
        var insets = subview[ZTronListRowInsetsLayoutKey.self] ?? self.defaultInsets
        insets.leading += self.leadingSafeArea
        insets.trailing += self.trailingSafeArea
        return insets
    }

    private func plan(width: CGFloat?, _ subview: LayoutSubview) -> Plan {
        let insets = self.insets(subview)
        let sizing = ZTronListRowSizing(
            minimumHeight: self.minimumHeight, top: insets.top, bottom: insets.bottom,
            fitSlack: self.fitSlack ?? insets.top + insets.bottom
        )
        let contentWidth = width.map { max($0 - insets.leading - insets.trailing, 0) + Self.probe }
        let ideal = subview.sizeThatFits(ProposedViewSize(width: contentWidth, height: nil))
        let fits = sizing.fits(idealContentHeight: ideal.height)
        let offered = ProposedViewSize(width: contentWidth, height: fits ? sizing.fittingHeight : ideal.height)
        let placed = subview.sizeThatFits(offered)
        return Plan(
            insets: insets,
            ideal: ideal,
            offered: offered,
            rowHeight: sizing.rowHeight(idealContentHeight: ideal.height, scale: self.displayScale),
            contentTop: sizing.contentTop(idealContentHeight: ideal.height, placedHeight: placed.height, scale: self.displayScale)
        )
    }

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard let subview = self.content(subviews) else {
            return CGSize(width: proposal.width ?? 0, height: self.minimumHeight)
        }
        let plan = self.plan(width: proposal.width, subview)
        let horizontal = plan.insets.leading + plan.insets.trailing
        return CGSize(width: proposal.width ?? plan.ideal.width - Self.probe + horizontal, height: plan.rowHeight)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard let subview = self.content(subviews) else { return }
        let plan = self.plan(width: bounds.width, subview)
        subview.place(
            at: CGPoint(x: bounds.minX + plan.insets.leading - Self.probe, y: bounds.minY + plan.contentTop),
            anchor: .topLeading,
            proposal: plan.offered
        )

        let dimensions = subview.dimensions(in: plan.offered)
        let start = plan.insets.leading - Self.probe
        // A row whose content does not say starts its separator one inset from its leading edge, whatever its own
        // insets and the safe area (measured: a `Color` or an `Image` row in landscape, a `Color` row with insets
        // of its own on iPad); from iOS 26, one inset from the safe area.
        let unsaid = self.defaultInsets.leading + (self.separatorStartsInsideSafeArea ? self.leadingSafeArea : 0)
        let leading = self.separatorLeading(dimensions).map { start + $0 } ?? unsaid
        let trailing = dimensions[explicit: .listRowSeparatorTrailing].map { start + $0 } ?? bounds.width - self.separatorTrailingInset
        for marker in subviews {
            let x: CGFloat
            switch marker[ZTronListRowRoleKey.self] {
            case .content: continue
            case .separatorLeading: x = leading
            case .separatorTrailing: x = trailing
            }
            marker.place(at: CGPoint(x: bounds.minX + x, y: bounds.midY), anchor: .center, proposal: .zero)
        }
    }

    /// Where the content wants the separator to start, from the padded content's leading edge; `nil` when it does
    /// not say.
    ///
    /// SwiftUI's `listRowSeparatorLeading` guide carries it: `Text` puts it on its leading edge, a `Label` on its
    /// title, a row can move it with `alignmentGuide`. Read from a layout, the guide of a row that never set it and
    /// the guide of a row whose text starts at the content's edge are both 0, and `dimensions[explicit:]` is `nil`
    /// for both (measured, iOS 17.5). The content therefore arrives padded by `probe` on its leading side: a guide
    /// that was set moves with the padding, one that was not stays at 0.
    private func separatorLeading(_ dimensions: ViewDimensions) -> CGFloat? {
        let guide = dimensions[.listRowSeparatorLeading]
        if dimensions[explicit: .listRowSeparatorLeading] == nil, guide == 0 { return nil }
        return guide
    }
}

/// The two markers `ZTronListRowLayout` places at the ends of the row's separator. Each reports where it was put.
@available(iOS 16.0, *)
struct ZTronListSeparatorMarkers: View {
    var body: some View {
        Color.clear
            .frame(width: 0, height: 0)
            .transformAnchorPreference(key: ZTronListRowSeparatorKey.self, value: .center) { traits, anchor in
                traits.leading = anchor
            }
            .layoutValue(key: ZTronListRowRoleKey.self, value: .separatorLeading)
        Color.clear
            .frame(width: 0, height: 0)
            .transformAnchorPreference(key: ZTronListRowSeparatorKey.self, value: .center) { traits, anchor in
                traits.trailing = anchor
            }
            .layoutValue(key: ZTronListRowRoleKey.self, value: .separatorTrailing)
    }
}
#endif
