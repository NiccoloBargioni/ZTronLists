import CoreGraphics

/// Where the header and the footer of a section are drawn in a style that keeps them in view (plain, inset).
///
/// Measured on a native list (iOS 17.5), with the viewport's top at 0 and its bottom at its height:
/// - the header in view is the last one whose own place is above the top. It stays at the top, unmoved, until the
///   next header reaches the top and replaces it: no header ever pushes another one out;
/// - the footer in view is the first one whose own place ends below the bottom. It stays at the bottom until its own
///   place comes up to it; the next footer takes the bottom at that very moment;
/// - a header or footer held away from its own place is drawn on the bar material, one at its own place on nothing;
/// - headers and footers are drawn over the rows, and a later one over an earlier one whether it floats or not (the
///   footer of a section passes over that section's floating header).
///
/// So every header and footer is drawn from a zero-height anchor that belongs to the stack's header and footer
/// layer, and only leaves room for itself in the list's flow.
enum ZTronListFloating {
    /// What two positions may differ by and still be the same place: sums of floating-point heights, far under a
    /// pixel.
    static let slack: CGFloat = 0.05

    /// Whether a header whose own place has its top at `top` is at rest there.
    static func headerRests(top: CGFloat) -> Bool {
        top >= -self.slack
    }

    /// Whether a footer whose own place has its bottom at `bottom` is at rest there.
    static func footerRests(bottom: CGFloat, viewportHeight: CGFloat) -> Bool {
        bottom <= viewportHeight + self.slack
    }

    /// Whether a lazy list draws a footer at rest from its place in the flow rather than from its anchor: while the
    /// anchor, `gapBelow` under the footer's own place, is still held at the bottom of the viewport.
    static func footerIsDrawnInFlow(bottom: CGFloat, gapBelow: CGFloat, viewportHeight: CGFloat) -> Bool {
        self.footerRests(bottom: bottom, viewportHeight: viewportHeight) && bottom + gapBelow >= viewportHeight - self.slack
    }

    /// Where an anchor draws its header or footer.
    struct Drawing: Hashable, Sendable {
        /// How far from the anchor: a header hangs below its anchor, a footer stands on it.
        var shift: CGFloat
        /// Held away from its own place: on the bar material.
        var floats: Bool
    }

    /// How the anchor of a header or footer moves, and what it cannot tell from its own position.
    enum Placement: Hashable, Sendable {
        /// The header of a lazy list. The stack holds the anchor at the top while the section's content crosses it;
        /// the content runs up to the next header. `rests` says that the header's own place is at the top, not
        /// above it: from the top the anchor cannot tell.
        case heldHeader(rests: Bool)
        /// The header of a list that loads everything at once: the anchor scrolls with the list. `hasLeft` says
        /// that the section's end (the next header) is at or above the top.
        case trackedHeader(hasLeft: Bool)
        /// The footer of a lazy list; its anchor is `gapBelow` under the footer's own place (the space above the
        /// next header). The stack holds the anchor at the bottom from the moment the section's content comes in,
        /// which is `gapAbove` later than a native footer shows: until then the anchor is pushed below the bottom
        /// and the footer is drawn back up. `rests` says that the footer's own place has come up to the bottom,
        /// where the flow draws it (`footerIsDrawnInFlow`).
        case heldFooter(gapAbove: CGFloat, gapBelow: CGFloat, rests: Bool)
        /// The footer of a list that loads everything at once: the anchor scrolls with the list, `gapBelow` under
        /// the footer's own place. `hasArrived` says that the footer before this one is at rest.
        case trackedFooter(gapBelow: CGFloat, hasArrived: Bool)

        var isHeader: Bool {
            switch self {
            case .heldHeader, .trackedHeader: return true
            case .heldFooter, .trackedFooter: return false
            }
        }

        /// What the anchor at `anchor` draws, or `nil` when it draws nothing.
        func drawing(anchor: CGFloat, viewportHeight: CGFloat) -> Drawing? {
            let slack = ZTronListFloating.slack
            switch self {
            case .heldHeader(let rests):
                // Above the top the next header has taken over and the stack is taking this anchor away.
                if anchor < -slack { return nil }
                if anchor > slack { return Drawing(shift: 0, floats: false) }
                return Drawing(shift: 0, floats: !rests)
            case .trackedHeader(let hasLeft):
                if hasLeft { return nil }
                if ZTronListFloating.headerRests(top: anchor) { return Drawing(shift: 0, floats: false) }
                return Drawing(shift: -anchor, floats: true)
            case .heldFooter(let gapAbove, let gapBelow, let rests):
                // The anchor follows the list: the footer is at its own place, above the space the section ends with.
                if anchor < viewportHeight - slack { return Drawing(shift: -gapBelow, floats: false) }
                if anchor <= viewportHeight + slack { return rests ? nil : Drawing(shift: 0, floats: true) }
                if anchor <= viewportHeight + gapAbove + slack { return Drawing(shift: viewportHeight - anchor, floats: true) }
                return nil
            case .trackedFooter(let gapBelow, let hasArrived):
                if ZTronListFloating.footerRests(bottom: anchor - gapBelow, viewportHeight: viewportHeight) {
                    return Drawing(shift: -gapBelow, floats: false)
                }
                return hasArrived ? Drawing(shift: viewportHeight - anchor, floats: true) : nil
            }
        }
    }

    /// A line a list that loads everything at once watches its sections cross.
    enum Line: Hashable, Sendable {
        /// The viewport's top: crossed by the end of a section, when its header gives the top to the next one.
        case top
        /// The viewport's bottom, for the start of a section that has `gapAbove` of space above it: crossed when
        /// the footer before it comes to rest.
        case bottom(gapAbove: CGFloat)

        func isCrossed(by position: CGFloat, viewportHeight: CGFloat) -> Bool {
            switch self {
            case .top: return position <= ZTronListFloating.slack
            case .bottom(let gapAbove): return position - gapAbove <= viewportHeight + ZTronListFloating.slack
            }
        }
    }
}
