import CoreGraphics

/// The measured geometry of a native list, per style, release generation and layout: every number here was read
/// from UIKit's live view hierarchy (the demo's dump instrument) and then pixel-compared.
struct ZTronListMetrics: Hashable, Sendable {
    enum Style: Hashable, Sendable, CaseIterable {
        case plain, inset, grouped, insetGrouped, sidebar
    }

    /// A system colour, named so that the model stays free of UI frameworks.
    enum Fill: Hashable, Sendable {
        case clear
        case systemBackground
        case systemGroupedBackground
        case secondarySystemGroupedBackground
    }

    /// How the text of a header or footer is styled.
    enum TextStyle: Hashable, Sendable {
        /// 13 pt footnote, uppercased, secondary colour (grouped headers through iOS 18).
        case uppercaseFootnote
        /// 13 pt footnote, secondary colour (grouped footers).
        case footnote
        /// 15 pt semibold subheadline, secondary colour (plain headers).
        case semiboldSubheadline
        /// 17 pt semibold body, secondary colour, as written (every header from iOS 26).
        case semiboldBody
        /// Body text in the primary colour, as a row's (plain footers).
        case body
    }

    struct Insets: Hashable, Sendable {
        var top: CGFloat
        var leading: CGFloat
        var bottom: CGFloat
        var trailing: CGFloat

        init(top: CGFloat, leading: CGFloat, bottom: CGFloat, trailing: CGFloat) {
            self.top = top
            self.leading = leading
            self.bottom = bottom
            self.trailing = trailing
        }
    }

    var style: Style
    /// The list's own background.
    var background: Fill
    /// The background of a row.
    var rowBackground: Fill
    /// Distance from the list's leading and trailing edges to its rows, headers and footers.
    var leadingMargin: CGFloat
    var trailingMargin: CGFloat
    /// Corner radius of the first and last row of a section (0: square rows).
    var rowCornerRadius: CGFloat
    /// Padding around a row's content, replaced by `ztronListRowInsets`. See `ZTronListRowSizing` for how the
    /// vertical values combine with the minimum height.
    var rowInsets: Insets
    /// The horizontal safe area a row runs under (the styles whose rows go from edge to edge of the list): the
    /// row's content, with its insets, and a background of the row's own stay clear of it.
    var rowLeadingSafeArea: CGFloat = 0
    var rowTrailingSafeArea: CGFloat = 0
    var minimumRowHeight: CGFloat
    /// The room a row at minimum height keeps free around its content, both edges together, whatever insets the
    /// row asked for (through iOS 18: 4 pt each); `nil` when a row simply grows as soon as its content and insets
    /// no longer fit the minimum height (from iOS 26). See `ZTronListRowSizing`.
    var rowFitSlack: CGFloat? = 8
    /// Width of the column a row's `Label` centres its icon in, so that the titles of consecutive rows line up.
    var labelIconWidth: CGFloat = 28
    /// Distance from that column to the label's title.
    var labelSpacing: CGFloat = 16

    /// How a `Label`'s icon and title line up.
    enum LabelAlignment: Hashable, Sendable {
        /// On their first text baselines; the two together are centred in the row (iOS 17).
        case firstTextBaseline
        /// Each on the row's centre, and the label is as tall as its title: the title sits where a bare `Text`
        /// would, whatever the icon (from iOS 18).
        case center
    }

    var labelAlignment: LabelAlignment = .firstTextBaseline
    /// What a list style does to the label of a row's `Button`.
    enum ButtonLabel: Hashable, Sendable {
        /// Tint colour; red for a destructive button, dimmed for a disabled one (the grouped styles).
        case tinted
        /// Left as it is; red for a destructive button, dimmed for a disabled one (plain, inset).
        case primary
        /// Left as it is, whatever the button's role or state (sidebar).
        case untouched
    }

    var buttonLabel: ButtonLabel = .tinted
    /// Opacity of the primary colour a disabled `Button` draws its label in.
    var disabledButtonOpacity: CGFloat = 0.25
    /// Whether a `Label`'s icon takes the tint (not in the sidebar style from iOS 26, where it is the text's colour).
    var labelIconIsTinted = true
    /// Whether the separator of a row whose content does not say where it starts (a `Color`, an `Image`) keeps
    /// clear of the leading safe area (from iOS 26; before, it starts one inset from the row's edge, under it).
    var separatorStartsInsideSafeArea = false
    /// The height up to which the content of a `LabeledContent` (the switch of a `Toggle`, a `Stepper`) does not
    /// make its row taller; `nil` where it always counts (before iOS 26).
    var compactLabeledContentLimit: CGFloat?
    /// Whether the rounded end of a section is the corner of a shape as tall as the row alone (from iOS 26, where
    /// a 52 pt row cuts a 26 pt continuous corner short), rather than of a shape with room to spare.
    var cornersFitRow = false
    /// How far down everything is drawn, in points, so that what falls exactly halfway between two pixels goes
    /// to the one below whatever the floating-point error of the sum that put it there (from iOS 26, whose 17.5 pt
    /// section spacing is half a pixel at 3x). Far below anything a display shows. docs/parity/README.md, "Half
    /// pixels".
    var halfPixelNudge: CGFloat = 0
    /// Which first rows have a separator above them.
    enum TopSeparator: Hashable, Sendable {
        /// None (inset grouped).
        case never
        /// The first row of a section that has a header (plain, inset).
        case afterHeader
        /// The first row of every section (grouped).
        case always
    }

    var topSeparator: TopSeparator
    /// Whether the last row of a section has a separator below it.
    var separatesLastRow: Bool
    /// Whether it still has one when a footer follows (not in the inset style from iOS 26).
    var separatesLastRowBeforeFooter: Bool = true
    /// Whether the separator under the last row of a section runs the full width (grouped) rather than from the
    /// row's text.
    var lastSeparatorIsFullWidth: Bool
    /// Where the separator above a section's first row starts, from the row's leading edge: the list's own inset,
    /// whatever the row holds and whatever safe area the row's content keeps clear of (plain), or 0 (grouped).
    var topSeparatorLeading: CGFloat
    /// Whether the separator above a first row that follows a header starts and ends where the row's other
    /// separators do (iOS 18) rather than at `topSeparatorLeading` (iOS 17).
    var topSeparatorFollowsRow: Bool = false

    /// How thick a separator is.
    enum SeparatorThickness: Hashable, Sendable {
        /// One pixel: 1/3 pt at 3x (through iOS 18).
        case pixel
        /// One point (from iOS 26).
        case point
    }

    var separatorThickness: SeparatorThickness = .pixel
    /// How far from the row's trailing edge a separator between two rows ends (from iOS 26: the list's inset,
    /// beyond the safe area the row runs under); 0 runs it to the edge.
    var separatorTrailingInset: CGFloat = 0

    /// The height of a separator on a display of `scale` pixels per point.
    func separatorHeight(scale: CGFloat) -> CGFloat {
        switch self.separatorThickness {
        case .pixel: return 1 / max(scale, 1)
        case .point: return 1
        }
    }
    var headerText: TextStyle
    /// Padding around a header's content, inside the horizontal margin.
    var headerInsets: Insets
    /// Space above a header that is not part of it: it scrolls away when the header is pinned (plain: 22 pt).
    var headerTopPadding: CGFloat
    var footerText: TextStyle
    /// Padding around a footer's content, inside the horizontal margin.
    var footerInsets: Insets
    /// Whether a footer is drawn as a row: on the row background, with a separator under it (plain).
    var footerIsRowLike: Bool
    /// Space above the rows of a section without header; `opening` applies to the list's first section.
    var headerlessSpacing: CGFloat
    var openingHeaderlessSpacing: CGFloat
    /// Space below the rows of a section without footer; `closing` applies to the list's last section.
    var footerlessSpacing: CGFloat
    var closingFooterlessSpacing: CGFloat
    /// Whether section headers stay pinned to the top while their rows scroll under them (plain, inset). A header
    /// or footer that is held away from its own place is drawn on the bar material; at rest it has no background.
    var pinsHeaders: Bool
    /// Whether section footers stay pinned to the bottom while their section runs below it (inset; a plain footer
    /// is a row and scrolls with the rows).
    var pinsFooters: Bool

    /// Where a list is: what its metrics depend on besides its style and the OS generation.
    struct Surroundings: Hashable, Sendable {
        /// The list's own width, edge to edge (the horizontal safe area it extends under included).
        var width: CGFloat
        /// The horizontal safe area the list extends under: rows keep their content clear of it, and the styles
        /// that inset their rows inset them from it.
        var leadingSafeArea: CGFloat
        var trailingSafeArea: CGFloat
        /// Pixels per point.
        var displayScale: CGFloat
        /// Whether the device is one UIKit gives wide list margins: a phone whose screen is wider than 375 pt.
        var hasWideMargins: Bool

        init(
            width: CGFloat, leadingSafeArea: CGFloat = 0, trailingSafeArea: CGFloat = 0, displayScale: CGFloat,
            hasWideMargins: Bool
        ) {
            self.width = width
            self.leadingSafeArea = leadingSafeArea
            self.trailingSafeArea = trailingSafeArea
            self.displayScale = displayScale
            self.hasWideMargins = hasWideMargins
        }
    }

    /// The distance UIKit keeps between a list's edge and its content, the unit every horizontal metric is built
    /// from. Through iOS 18 it is 20 pt on the larger phones (iPhone 15, 11, 15 Pro Max: in both orientations)
    /// while the list is wider than 360 pt, and 16 pt on the 375 pt phones (iPhone SE, 13 mini), on iPad and in a
    /// narrower list. From iOS 26 the device no longer counts: it is 20 pt in a list wider than 402 pt that has no
    /// horizontal safe area to extend under (an iPad, a large phone in portrait) and 16 pt otherwise (a 393 pt
    /// phone, any phone in landscape) (docs/parity/README.md).
    static func horizontalUnit(_ surroundings: Surroundings, generation: ZTronListGeneration = .classic) -> CGFloat {
        if generation.isGlass {
            let safeArea = max(surroundings.leadingSafeArea, surroundings.trailingSafeArea)
            return surroundings.width > Self.glassWideListWidth && safeArea == 0 ? 20 : 16
        }
        return surroundings.hasWideMargins && surroundings.width > 360 ? 20 : 16
    }

    /// The widest list that keeps 16 pt margins from iOS 26: measured on an iPad and on an iPhone 15 Pro Max, with
    /// lists framed to 402 pt (16) and to 403 pt (20).
    static let glassWideListWidth: CGFloat = 402

    /// `value` on the pixel grid, halves away from zero, as UIKit lays a list's sections out.
    static func pixelRounded(_ value: CGFloat, scale: CGFloat) -> CGFloat {
        let scale = max(scale, 1)
        return (value * scale).rounded() / scale
    }

    /// The metrics of `style` on the given release generation, for a list in the given surroundings.
    static func resolve(style: Style, generation: ZTronListGeneration, surroundings: Surroundings) -> ZTronListMetrics {
        let unit = Self.horizontalUnit(surroundings, generation: generation)
        let leadingSafe = surroundings.leadingSafeArea
        let trailingSafe = surroundings.trailingSafeArea
        // Half the distance between two sections: 17.5 pt, which is 17.67 at 3x and 17.5 at 2x.
        // From iOS 26 the 17.5 pt are added as they are and the sum is what lands on a pixel.
        let sectionSpacing = generation.isGlass ? 17.5 : Self.pixelRounded(17.5, scale: surroundings.displayScale)
        // The inset grouped look, iOS 15 to 18: the rows are inset from the list (and from the safe area), their
        // content by one more unit.
        var metrics = ZTronListMetrics(
            style: style,
            background: .systemGroupedBackground,
            rowBackground: .secondarySystemGroupedBackground,
            leadingMargin: unit + leadingSafe,
            trailingMargin: unit + trailingSafe,
            rowCornerRadius: 10,
            rowInsets: Insets(top: 11, leading: unit, bottom: 11, trailing: unit),
            minimumRowHeight: 44,
            topSeparator: .never,
            separatesLastRow: false,
            lastSeparatorIsFullWidth: false,
            topSeparatorLeading: 0,
            headerText: .uppercaseFootnote,
            headerInsets: Insets(top: 17, leading: unit, bottom: 6, trailing: unit),
            headerTopPadding: 0,
            footerText: .footnote,
            footerInsets: Insets(top: 6, leading: unit, bottom: 12, trailing: unit),
            footerIsRowLike: false,
            headerlessSpacing: sectionSpacing,
            openingHeaderlessSpacing: 35,
            footerlessSpacing: sectionSpacing,
            closingFooterlessSpacing: 20,
            pinsHeaders: false,
            pinsFooters: false
        )
        // The other styles run their rows from edge to edge of the list, under the safe area, and keep only the
        // content clear of it.
        let edgeToEdge = Insets(top: 11, leading: unit + leadingSafe, bottom: 11, trailing: unit + trailingSafe)
        if generation == .classic18, style != .sidebar {
            // The sidebar style of iOS 18 keeps the alignment of iOS 17.
            metrics.labelAlignment = .center
        } else if generation.isGlass {
            metrics.labelAlignment = .center
        }
        if style != .insetGrouped, style != .sidebar {
            metrics.rowLeadingSafeArea = leadingSafe
            metrics.rowTrailingSafeArea = trailingSafe
        }
        switch style {
        case .insetGrouped:
            break
        case .sidebar:
            // On an iPhone the sidebar style is the inset grouped one, except that it leaves button labels alone:
            // whatever the role or state on iOS 17, but for a destructive or a disabled one from iOS 18.
            metrics.buttonLabel = generation == .classic ? .untouched : .primary
        case .grouped:
            metrics.leadingMargin = 0
            metrics.trailingMargin = 0
            metrics.rowCornerRadius = 0
            metrics.headerInsets.leading = edgeToEdge.leading
            metrics.headerInsets.trailing = edgeToEdge.trailing
            metrics.footerInsets.leading = edgeToEdge.leading
            metrics.footerInsets.trailing = edgeToEdge.trailing
            metrics.topSeparator = .always
            metrics.separatesLastRow = true
            metrics.lastSeparatorIsFullWidth = true
        case .plain, .inset:
            metrics.background = .systemBackground
            metrics.rowBackground = .systemBackground
            metrics.buttonLabel = .primary
            // A disabled button is fainter than in the grouped styles on iOS 17, the same from iOS 18.
            metrics.disabledButtonOpacity = generation == .classic ? 0.125 : 0.25
            metrics.leadingMargin = 0
            metrics.trailingMargin = 0
            metrics.rowCornerRadius = 0
            metrics.topSeparator = .afterHeader
            metrics.topSeparatorLeading = unit
            metrics.topSeparatorFollowsRow = generation != .classic
            metrics.separatesLastRow = true
            metrics.headerText = .semiboldSubheadline
            metrics.headerInsets = Insets(top: 4, leading: edgeToEdge.leading, bottom: 4, trailing: edgeToEdge.trailing)
            metrics.headerTopPadding = 22
            if style == .plain {
                // A plain footer is one more row: body text on the row background, with a separator under it.
                metrics.footerText = .body
                metrics.footerInsets = edgeToEdge
                metrics.footerIsRowLike = true
            } else {
                metrics.footerText = .semiboldSubheadline
                metrics.footerInsets = Insets(top: 4, leading: edgeToEdge.leading, bottom: 4, trailing: edgeToEdge.trailing)
                metrics.pinsFooters = true
            }
            metrics.headerlessSpacing = 0
            metrics.openingHeaderlessSpacing = 0
            metrics.footerlessSpacing = 0
            metrics.closingFooterlessSpacing = 0
            metrics.pinsHeaders = true
        }
        if generation.isGlass {
            Self.applyGlass(to: &metrics, unit: unit, generation: generation)
        }
        return metrics
    }

    /// What iOS 26 changed, on top of the iOS 18 table (measured on iOS 26.5): taller rows with larger insets and
    /// rounder sections, separators one point thick that stop short of the trailing edge, headers in semibold
    /// body text as written, and no separator between a plain header and its first row.
    private static func applyGlass(to metrics: inout ZTronListMetrics, unit: CGFloat, generation: ZTronListGeneration) {
        metrics.minimumRowHeight = 52
        metrics.rowFitSlack = nil
        metrics.rowInsets.top = 15
        metrics.rowInsets.bottom = 15
        metrics.labelIconWidth = 24
        metrics.separatorThickness = .point
        metrics.separatorTrailingInset = unit + metrics.rowTrailingSafeArea
        metrics.headerText = .semiboldBody
        metrics.disabledButtonOpacity = 0.25
        metrics.cornersFitRow = true
        metrics.halfPixelNudge = 1.0 / 1024
        metrics.separatorStartsInsideSafeArea = true
        metrics.compactLabeledContentLimit = 32
        if metrics.style == .sidebar {
            // The sidebar style colours buttons as the plain one does. On iOS 26 it leaves a label's icon in the
            // text's colour; iOS 27 tints it again (measured on 27.0).
            metrics.buttonLabel = .primary
            metrics.labelIconIsTinted = generation != .glass26
        }
        metrics.headerInsets.top = 10
        metrics.headerInsets.bottom = 10
        switch metrics.style {
        case .insetGrouped, .sidebar:
            metrics.rowCornerRadius = 26
            metrics.footerInsets.top = 8
            metrics.footerInsets.bottom = 6
        case .grouped:
            metrics.footerInsets.top = 8
            metrics.footerInsets.bottom = 6
        case .plain:
            metrics.background = .clear
            metrics.topSeparator = .never
            metrics.topSeparatorFollowsRow = false
            metrics.footerInsets.top = 15
            metrics.footerInsets.bottom = 15
        case .inset:
            metrics.topSeparator = .never
            metrics.topSeparatorFollowsRow = false
            metrics.separatesLastRowBeforeFooter = false
            // An inset footer is a grouped one: footnote text in the same insets.
            metrics.footerText = .footnote
            metrics.footerInsets.top = 8
            metrics.footerInsets.bottom = 6
        }
    }
}
