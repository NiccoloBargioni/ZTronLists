#if os(iOS)
import SwiftUI

/// How a list row lays out labeled content from iOS 26: as the system does, except that content no taller than a
/// stepper does not make the row taller.
///
/// A native list keeps a `Toggle` or a `Stepper` row at the minimum height: the switch answers the row with the
/// height of its label alone and is drawn across the row's insets (measured on iOS 26.5, where the same switch
/// beside a `Text` in an `HStack` makes the row 6 pt taller; docs/parity/README.md, "Controls"). The list tells the
/// controls through something private. What is public is that both lay themselves out through the labeled content
/// style of the environment, so the row sets this one, which hands the system's own style the same label and the
/// same content with its height taken away.
///
/// It cannot tell a switch from any other content of that height: `LabeledContent("Size") { Color.red.frame(height:
/// 28) }` keeps a row at 52 pt here and makes it 58 pt in a native list.
@available(iOS 16.0, *)
struct ZTronListLabeledContentStyle: LabeledContentStyle {
    /// `ZTronListMetrics.compactLabeledContentLimit`.
    let limit: CGFloat

    func makeBody(configuration: Configuration) -> some View {
        LabeledContent {
            ZTronListCompactContent(limit: self.limit) { configuration.content }
        } label: {
            configuration.label
        }
        .labeledContentStyle(.automatic)
    }
}

/// Content that reports no height while it is at most `limit` tall, and is still drawn at its own size, centred.
@available(iOS 16.0, *)
struct ZTronListCompactContent: Layout {
    let limit: CGFloat

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        var size = CGSize.zero
        for subview in subviews {
            let own = subview.sizeThatFits(proposal)
            size.width = max(size.width, own.width)
            size.height = max(size.height, own.height)
        }
        if size.height <= self.limit + ZTronListRowSizing.tolerance {
            size.height = 0
        }
        return size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        for subview in subviews {
            // Its own size for the width it was given: `bounds` has no height to offer a switch.
            let own = subview.sizeThatFits(ProposedViewSize(width: bounds.width, height: nil))
            subview.place(
                at: CGPoint(x: bounds.midX, y: bounds.midY), anchor: .center,
                proposal: ProposedViewSize(width: bounds.width, height: max(own.height, bounds.height))
            )
        }
    }
}

/// Sets the list's labeled content style on a row where the generation has one.
struct ZTronListLabeledContentModifier: ViewModifier {
    let limit: CGFloat?

    func body(content: Content) -> some View {
        if #available(iOS 16.0, *), let limit = self.limit {
            content.labeledContentStyle(ZTronListLabeledContentStyle(limit: limit))
        } else {
            content
        }
    }
}
#endif
