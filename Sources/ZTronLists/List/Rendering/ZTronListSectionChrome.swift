#if os(iOS)
import SwiftUI

/// A section as a native list lays it out: the header (or the space a section without header has above its rows),
/// the rows, and the footer (or the space below).
struct ZTronListSectionView<Header: View, Rows: View, Footer: View>: View {
    let position: ZTronListSectionPosition
    let hasHeader: Bool
    let hasFooter: Bool
    let header: Header
    let rows: Rows
    let footer: Footer

    @Environment(\.ztronListMetrics) private var metrics
    @Environment(\.displayScale) private var displayScale
    @Environment(\.ztronListViewport) private var viewport
    /// Lazy list: the header's own place is not above the top of the viewport (its anchor cannot tell).
    @State private var headerRests = false
    /// Lazy list: the footer's own place has come up to the bottom of the viewport (its anchor cannot tell).
    @State private var footerRests = false
    /// List that loads everything at once: the section's end is at or above the top of the viewport.
    @State private var hasLeftTheTop = false
    /// List that loads everything at once: the footer before this section's is at rest.
    @State private var hasReachedTheBottom = false

    var body: some View {
        let metrics = self.metrics
        if metrics.pinsHeaders {
            self.floating(metrics)
        } else {
            self.flowing(metrics)
        }
    }

    /// A style whose headers and footers scroll with the rows.
    @ViewBuilder
    private func flowing(_ metrics: ZTronListMetrics) -> some View {
        if self.hasHeader, metrics.headerTopPadding > 0 {
            Color.clear.frame(height: metrics.headerTopPadding)
        }
        Section {
            self.rows
        } header: {
            if self.hasHeader {
                self.headerBody(metrics)
            } else {
                ZTronListSpacer(height: self.position.opensList ? metrics.openingHeaderlessSpacing : metrics.headerlessSpacing)
            }
        } footer: {
            if self.hasFooter {
                self.footerChrome(metrics)
            } else {
                ZTronListSpacer(height: self.position.closesList ? metrics.closingFooterlessSpacing : metrics.footerlessSpacing)
            }
        }
    }

    /// A style that keeps the header (and, inset, the footer) of the section in view (see `ZTronListFloating`).
    ///
    /// Everything that takes room is the section's content, and the stack's own header and footer are the
    /// zero-height anchors that draw them. The space above the next header closes this section's content: that is
    /// what keeps this header in view until the next one reaches the top.
    @ViewBuilder
    private func floating(_ metrics: ZTronListMetrics) -> some View {
        let gapAbove = self.hasHeader ? metrics.headerTopPadding : 0
        let gapBelow = self.position.precedesHeader ? metrics.headerTopPadding : 0
        let floatsFooter = self.hasFooter && metrics.pinsFooters
        let isLazy = self.viewport?.isLazy ?? true
        if gapAbove > 0, !self.position.followsSection {
            // No section before this one to end with it.
            Color.clear.frame(height: gapAbove)
        }
        Section {
            if !isLazy, floatsFooter {
                ZTronListScrollMarker(line: .bottom(gapAbove: gapAbove), isCrossed: self.$hasReachedTheBottom)
            }
            if self.hasHeader {
                ZTronListAccessoryPlace(edge: .top, rests: isLazy ? self.$headerRests : nil, content: self.headerBody(metrics))
            } else {
                ZTronListSpacer(height: self.position.opensList ? metrics.openingHeaderlessSpacing : metrics.headerlessSpacing)
            }
            self.rows
            if floatsFooter {
                ZTronListAccessoryPlace(
                    edge: .bottom, rests: isLazy ? self.$footerRests : nil, gapBelow: isLazy ? gapBelow : nil,
                    content: self.footerChrome(metrics)
                )
            } else if self.hasFooter {
                self.footerChrome(metrics)
            } else {
                ZTronListSpacer(height: self.position.closesList ? metrics.closingFooterlessSpacing : metrics.footerlessSpacing)
            }
            if gapBelow > 0 {
                Color.clear.frame(height: gapBelow)
            }
            if !isLazy, self.hasHeader {
                ZTronListScrollMarker(line: .top, isCrossed: self.$hasLeftTheTop)
            }
        } header: {
            if self.hasHeader {
                ZTronListAccessoryAnchor(
                    placement: isLazy ? .heldHeader(rests: self.headerRests) : .trackedHeader(hasLeft: self.hasLeftTheTop),
                    content: self.headerBody(metrics)
                )
            }
        } footer: {
            if floatsFooter {
                ZTronListAccessoryAnchor(
                    placement: isLazy
                        ? .heldFooter(gapAbove: gapAbove, gapBelow: gapBelow, rests: self.footerRests)
                        : .trackedFooter(gapBelow: gapBelow, hasArrived: self.hasReachedTheBottom),
                    content: self.footerChrome(metrics)
                )
            }
        }
    }

    /// The header in its text style and insets.
    private func headerBody(_ metrics: ZTronListMetrics) -> some View {
        self.header
            .modifier(ZTronListAccessoryTextStyle(style: metrics.headerText))
            .padding(metrics.headerInsets.edgeInsets)
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.leading, metrics.leadingMargin)
            .padding(.trailing, metrics.trailingMargin)
    }

    /// The footer as the style draws it: a row (plain) or a line of text in its insets.
    private func footerChrome(_ metrics: ZTronListMetrics) -> some View {
        self.footerBody(metrics)
            .modifier(ZTronListRowLikeFooter(enabled: metrics.footerIsRowLike, metrics: metrics))
            .padding(.leading, metrics.leadingMargin)
            .padding(.trailing, metrics.trailingMargin)
    }
}

extension ZTronListSectionView {
    /// The footer inside its insets. A row-like footer is sized and placed as a row is.
    @ViewBuilder
    fileprivate func footerBody(_ metrics: ZTronListMetrics) -> some View {
        let styled = self.footer.modifier(ZTronListAccessoryTextStyle(style: metrics.footerText))
        if #available(iOS 16.0, *), metrics.footerIsRowLike {
            ZTronListRow(
                defaultInsets: metrics.footerInsets.edgeInsets,
                minimumHeight: metrics.minimumRowHeight,
                displayScale: self.displayScale,
                marksSeparator: false,
                fitSlack: metrics.rowFitSlack,
                content: styled
            )
            .frame(maxWidth: .infinity, alignment: .leading)
        } else {
            styled
                .padding(metrics.footerInsets.edgeInsets)
                .frame(maxWidth: .infinity, minHeight: metrics.footerIsRowLike ? metrics.minimumRowHeight : nil, alignment: .leading)
        }
    }
}

/// Vertical space between sections; nothing at all when the style has none.
struct ZTronListSpacer: View {
    let height: CGFloat

    var body: some View {
        if self.height > 0 {
            Color.clear.frame(height: self.height)
        }
    }
}

/// The text style a list gives its headers and footers.
struct ZTronListAccessoryTextStyle: ViewModifier {
    let style: ZTronListMetrics.TextStyle

    func body(content: Content) -> some View {
        switch self.style {
        case .uppercaseFootnote:
            content.font(.footnote.leading(.tight)).textCase(.uppercase).foregroundColor(ZTronListSystemColor.secondaryLabel)
        case .footnote:
            // Tight leading: a native footer's lines are 16 pt apart, not the text style's 18 pt.
            content.font(.footnote.leading(.tight)).foregroundColor(ZTronListSystemColor.secondaryLabel)
        case .semiboldSubheadline:
            content.font(.subheadline.weight(.semibold)).foregroundColor(ZTronListSystemColor.secondaryLabel)
        case .semiboldBody:
            content.font(.body.weight(.semibold)).foregroundColor(ZTronListSystemColor.secondaryLabel)
        case .body:
            content
        }
    }
}

/// The plain styles draw a footer as one more row: on the row background, with a separator under it.
struct ZTronListRowLikeFooter: ViewModifier {
    let enabled: Bool
    let metrics: ZTronListMetrics

    @Environment(\.displayScale) private var displayScale

    func body(content: Content) -> some View {
        if self.enabled {
            let hairline = self.metrics.separatorHeight(scale: self.displayScale)
            let leading = self.metrics.footerInsets.leading
            let trailing = self.metrics.separatorTrailingInset
            content
                .overlay(
                    GeometryReader { proxy in
                        Path(CGRect(x: leading, y: proxy.size.height - hairline, width: max(proxy.size.width - leading - trailing, 0), height: hairline))
                            .fill(ZTronListSystemColor.separator)
                    }
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
                )
                .background(ZTronListSystemColor.color(self.metrics.rowBackground))
        } else {
            content
        }
    }
}
#endif
