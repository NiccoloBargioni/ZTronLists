#if os(iOS)
import SwiftUI

/// One row as a native list draws it: the content inside the row's insets, at least the minimum row height tall,
/// on the row background, with its separators, clipped to the rounded ends of its section.
struct ZTronListRowContainer<Content: View>: View {
    let position: ZTronListRowPosition
    let inSection: Bool
    let content: Content

    @Environment(\.ztronListMetrics) private var metrics
    @Environment(\.ztronDefaultMinListRowHeight) private var minimumRowHeight
    @Environment(\.displayScale) private var displayScale
    /// Taps on the row itself, handed down to its buttons (`ZTronListRowButtonStyle`).
    @State private var taps = 0
    /// Whether the row holds a switch that a button behind it would take the touches of (`ZTronListToggleStyle`).
    @State private var holdsSwitch = false

    var body: some View {
        let metrics = self.metrics
        let insets = metrics.rowInsets.edgeInsets
        let position = self.position
        let hairline = metrics.separatorHeight(scale: self.displayScale)
        let holdsSwitch = self.$holdsSwitch
        self.sized(insets: insets, minimumHeight: self.minimumRowHeight ?? metrics.minimumRowHeight)
            .frame(maxWidth: .infinity, alignment: .leading)
            .environment(\.ztronListRowTaps, self.taps)
            .environment(\.ztronListRowHoldsSwitch, self.holdsSwitch)
            .onPreferenceChange(ZTronListRowSwitchKey.self) { newValue in
                if holdsSwitch.wrappedValue != newValue { holdsSwitch.wrappedValue = newValue }
            }
            .overlayPreferenceValue(ZTronListRowSeparatorKey.self) { traits in
                ZTronListRowSeparators(traits: traits, position: position, metrics: metrics, hairline: hairline)
            }
            // A row that holds a button to run answers a touch anywhere no control of its own takes it. Not
            // around a switch before iOS 26: the button behind would take the switch's touches too.
            .backgroundPreferenceValue(ZTronListRowButtonKey.self) { hasButton in
                if hasButton, !self.holdsSwitch {
                    ZTronListRowTouch(taps: self.$taps)
                }
            }
            .backgroundPreferenceValue(ZTronListRowHighlightKey.self) { highlighted in
                ZTronListRowHighlight(isOn: highlighted)
            }
            .backgroundPreferenceValue(ZTronListRowBackgroundKey.self) { custom in
                if let custom {
                    // A background of the row's own stays inside the safe area; the style's runs under it.
                    custom.view
                        .padding(.leading, metrics.rowLeadingSafeArea)
                        .padding(.trailing, metrics.rowTrailingSafeArea)
                } else {
                    ZTronListSystemColor.color(metrics.rowBackground)
                }
            }
            .contentShape(Rectangle())
            .clipShape(
                ZTronListRowShape(
                    radius: metrics.rowCornerRadius, roundsTop: position.isFirst, roundsBottom: position.isLast,
                    fitsRow: metrics.cornersFitRow
                )
            )
            .padding(.leading, metrics.leadingMargin)
            .padding(.trailing, metrics.trailingMargin)
            .padding(.top, self.topSpacing)
            .padding(.bottom, self.bottomSpacing)
    }

    /// The content inside the row's insets, at least the minimum row height tall.
    @ViewBuilder
    private func sized(insets: EdgeInsets, minimumHeight: CGFloat) -> some View {
        if #available(iOS 16.0, *) {
            ZTronListRow(
                defaultInsets: insets,
                leadingSafeArea: self.metrics.rowLeadingSafeArea,
                trailingSafeArea: self.metrics.rowTrailingSafeArea,
                minimumHeight: minimumHeight,
                displayScale: self.displayScale,
                separatorTrailingInset: self.metrics.separatorTrailingInset,
                fitSlack: self.metrics.rowFitSlack,
                separatorStartsInsideSafeArea: self.metrics.separatorStartsInsideSafeArea,
                content: self.content
                    .labelStyle(ZTronListLabelStyle())
                    .buttonStyle(ZTronListRowButtonStyle())
                    .modifier(ZTronListSwitchGuard())
                    .modifier(ZTronListLabeledContentModifier(limit: self.metrics.compactLabeledContentLimit))
            )
        } else {
            // iOS 15 has no `Layout`: plain padding, which differs from a native row for content that stretches
            // vertically or that sets vertical insets on a short row; and without the separator guides (iOS 16) the
            // separator starts at the style's inset whatever the row holds. Not run on any device (no iOS 15
            // runtime was available): docs/DECISIONS.md D-8.
            self.content
                .labelStyle(ZTronListLabelStyle())
                .buttonStyle(ZTronListRowButtonStyle())
                .modifier(ZTronListSwitchGuard())
                .environment(\.ztronListAppliedRowInsets, insets)
                .padding(insets)
                .padding(.leading, self.metrics.rowLeadingSafeArea)
                .padding(.trailing, self.metrics.rowTrailingSafeArea)
                .frame(minHeight: minimumHeight)
                // The row's own origin for pixel rounding, as on iOS 16 and later (`ZTronListRow`).
                .transformEffect(.identity)
        }
    }

    /// Loose rows form a section of their own: the first one carries the space a section without header has above.
    private var topSpacing: CGFloat {
        guard !self.inSection, self.position.isFirst else { return 0 }
        return self.position.opensList ? self.metrics.openingHeaderlessSpacing : self.metrics.headerlessSpacing
    }

    private var bottomSpacing: CGFloat {
        guard !self.inSection, self.position.isLast else { return 0 }
        return self.position.closesList ? self.metrics.closingFooterlessSpacing : self.metrics.footerlessSpacing
    }
}

/// The hairlines above and below a row.
struct ZTronListRowSeparators: View {
    let traits: ZTronListRowSeparatorTraits
    let position: ZTronListRowPosition
    let metrics: ZTronListMetrics
    let hairline: CGFloat

    var body: some View {
        GeometryReader { proxy in
            let size = proxy.size
            let leading = self.traits.leading.map { proxy[$0].x } ?? self.metrics.rowInsets.leading + self.metrics.rowLeadingSafeArea
            let trailing = self.traits.trailing.map { proxy[$0].x } ?? size.width - self.metrics.separatorTrailingInset
            if self.showsBottom {
                let closesSection = self.metrics.lastSeparatorIsFullWidth && self.position.isLast
                let spansRow = closesSection && !self.traits.leadingIsExplicit
                let start = spansRow ? 0 : min(leading, trailing)
                // The separator that closes a grouped section reaches the trailing edge wherever it starts, unless
                // the row moved that end itself (the layout always reports one: the default is told by its place).
                let trailingIsDefault = abs(trailing - (size.width - self.metrics.separatorTrailingInset)) < 0.01
                let end = closesSection && trailingIsDefault ? size.width : max(leading, trailing)
                Path(CGRect(x: start, y: size.height - self.hairline, width: end - start, height: self.hairline))
                    .fill(self.traits.bottomTint ?? ZTronListSystemColor.separator)
            }
            if self.showsTop {
                // The separator above a first row starts at the list's own inset (or edge), whatever the row holds
                // (iOS 17), or runs where the row's other separators do (iOS 18).
                let follows = self.metrics.topSeparatorFollowsRow && self.metrics.topSeparator == .afterHeader
                let start = follows ? min(leading, trailing) : self.metrics.topSeparatorLeading
                let end = follows ? max(leading, trailing) : size.width
                // Full width (grouped) or to the trailing edge whatever the generation: only iOS 17 and 18 draw one.
                Path(CGRect(x: start, y: 0, width: max(end - start, 0), height: self.hairline))
                    .fill(self.traits.topTint ?? ZTronListSystemColor.separator)
            }
        }
        .allowsHitTesting(false)
        .accessibilityHidden(true)
    }

    private var showsBottom: Bool {
        guard self.traits.bottomVisibility != .hidden else { return false }
        guard self.position.isLast else { return true }
        if self.position.precedesFooter, !self.metrics.separatesLastRowBeforeFooter { return false }
        return self.metrics.separatesLastRow
    }

    private var showsTop: Bool {
        guard self.traits.topVisibility != .hidden else { return false }
        guard self.position.isFirst else { return false }
        switch self.metrics.topSeparator {
        case .never: return false
        case .afterHeader: return self.position.followsHeader
        case .always: return true
        }
    }
}

/// The fill a list lays over a row's background while the row is pressed. It appears at once and fades on release.
struct ZTronListRowHighlight: View {
    let isOn: Bool

    var body: some View {
        // Nothing at all while the row is at rest: a list of thousands of rows should not carry a layer each.
        ZStack {
            if self.isOn {
                ZTronListSystemColor.highlight
                    .transition(.asymmetric(insertion: .identity, removal: .opacity))
            }
        }
        .animation(.easeOut(duration: 0.25), value: self.isOn)
    }
}

/// A row's outline: square, or rounded at the top (first row), at the bottom (last row) or both.
struct ZTronListRowShape: Shape {
    var radius: CGFloat
    var roundsTop: Bool
    var roundsBottom: Bool
    /// `ZTronListMetrics.cornersFitRow`.
    var fitsRow = false

    func path(in rect: CGRect) -> Path {
        guard self.radius > 0, self.roundsTop || self.roundsBottom else { return Path(rect) }
        if self.fitsRow, self.roundsTop != self.roundsBottom {
            // The corners of a shape that is the row and no more: a continuous corner that has less than about
            // 1.5 radii of edge to bend is drawn tighter, and a 52 pt row leaves a 26 pt one a single radius. The
            // other half of the row is square.
            let half = rect.height / 2
            let rounded = CGRect(x: rect.minX, y: self.roundsTop ? rect.minY : rect.midY, width: rect.width, height: half)
            let square = CGRect(x: rect.minX, y: self.roundsTop ? rect.midY : rect.minY, width: rect.width, height: half)
            var path = Path()
            // Two pieces that only touch, so the result does not depend on how overlapping outlines are filled.
            path.addPath(ZTronListRowShape.half(of: rect, radius: self.radius, in: rounded))
            path.addRect(square)
            return path
        }
        // A continuous corner bends the edge for about 1.5 radii, so the square ends are pushed two radii out of
        // the row, where their corners can no longer reach it.
        var extended = rect
        if !self.roundsTop {
            extended.origin.y -= 2 * self.radius
            extended.size.height += 2 * self.radius
        }
        if !self.roundsBottom {
            extended.size.height += 2 * self.radius
        }
        return Path(roundedRect: extended, cornerRadius: self.radius, style: .continuous)
    }

    /// The part of `rect`'s continuous rounded outline that lies inside `half`.
    private static func half(of rect: CGRect, radius: CGFloat, in half: CGRect) -> Path {
        let whole = Path(roundedRect: rect, cornerRadius: radius, style: .continuous)
        if #available(iOS 17.0, *) {
            return whole.intersection(Path(half))
        }
        // Before iOS 17 a path cannot be cut; no generation that old asks for corners that fit the row.
        return whole
    }
}
#endif
