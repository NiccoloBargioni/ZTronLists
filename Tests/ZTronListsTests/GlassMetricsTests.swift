import CoreGraphics
import Testing
@testable import ZTronLists

/// The iOS 26 table against the numbers read from native lists on iOS 26.5 (iPhone 15, 3x: docs/parity/README.md,
/// "iOS 26"), so that a change made for the older generations cannot silently move it, nor the other way round.
@Suite struct GlassMetricsTests {
    private typealias Surroundings = ZTronListMetrics.Surroundings

    /// iPhone 15, portrait: 393 pt wide at 3x.
    private let phone = Surroundings(width: 393, displayScale: 3, hasWideMargins: true)
    /// iPhone 15, landscape: 852 pt wide, 59 pt of safe area on each side.
    private let phoneLandscape = Surroundings(width: 852, leadingSafeArea: 59, trailingSafeArea: 59, displayScale: 3, hasWideMargins: true)

    private func glass(_ style: ZTronListMetrics.Style, _ surroundings: Surroundings) -> ZTronListMetrics {
        ZTronListMetrics.resolve(style: style, generation: .glass26, surroundings: surroundings)
    }

    private func classic(_ style: ZTronListMetrics.Style, _ surroundings: Surroundings) -> ZTronListMetrics {
        ZTronListMetrics.resolve(style: style, generation: .classic, surroundings: surroundings)
    }

    @Test func onlyTheGenerationsFromIOS26AreGlass() {
        #expect(!ZTronListGeneration.classic.isGlass)
        #expect(!ZTronListGeneration.classic18.isGlass)
        #expect(ZTronListGeneration.glass26.isGlass)
        #expect(ZTronListGeneration.glass27.isGlass)
    }

    @Test func iOS27DiffersFromIOS26OnlyInTheTintOfASidebarLabelsIcon() {
        // Measured on iOS 27.0: every pair that matches on iOS 26.5 matches, except the sidebar style's labels,
        // whose icons are in the tint colour again.
        for style in ZTronListMetrics.Style.allCases {
            for surroundings in [phone, phoneLandscape] {
                var expected = glass(style, surroundings)
                if style == .sidebar {
                    #expect(!expected.labelIconIsTinted)
                    expected.labelIconIsTinted = true
                }
                #expect(ZTronListMetrics.resolve(style: style, generation: .glass27, surroundings: surroundings) == expected)
            }
        }
    }

    @Test func theMarginIsTwentyPointsInAListWiderThan402PointsWithoutAHorizontalSafeArea() {
        typealias Surroundings = ZTronListMetrics.Surroundings
        // The device does not count (iOS 17 gives an iPad 16 pt and an iPhone 15 20 pt): measured on an iPad and
        // on an iPhone 15 Pro Max, with the list at its full width and framed narrower.
        for hasWideMargins in [false, true] {
            func unit(_ width: CGFloat, safeArea: CGFloat = 0, scale: CGFloat = 3) -> CGFloat {
                ZTronListMetrics.horizontalUnit(
                    Surroundings(width: width, leadingSafeArea: safeArea, trailingSafeArea: safeArea, displayScale: scale, hasWideMargins: hasWideMargins),
                    generation: .glass26
                )
            }
            #expect(unit(393) == 16)
            #expect(unit(402) == 16)
            #expect(unit(403) == 20)
            #expect(unit(430) == 20)
            #expect(unit(820, scale: 2) == 20)
            #expect(unit(1180, scale: 2) == 20)
            // In landscape a phone's list runs under the safe area and keeps 16 pt inside it, however wide.
            #expect(unit(852, safeArea: 59) == 16)
            #expect(unit(932, safeArea: 59) == 16)
        }
        // One side is enough.
        #expect(ZTronListMetrics.horizontalUnit(
            Surroundings(width: 932, leadingSafeArea: 59, displayScale: 3, hasWideMargins: true), generation: .glass27
        ) == 16)
        // An iPad's inset grouped cells: x = 20, text at 40, separator from 40 to 20 pt short of the cell's end.
        let pad = ZTronListMetrics.resolve(
            style: .insetGrouped, generation: .glass26,
            surroundings: Surroundings(width: 820, displayScale: 2, hasWideMargins: false)
        )
        #expect(pad.leadingMargin == 20)
        #expect(pad.trailingMargin == 20)
        #expect(pad.rowInsets.leading == 20)
        #expect(pad.separatorTrailingInset == 20)
    }

    @Test func theMarginIsSixteenPointsInBothOrientations() {
        // iOS 17 has 20 pt on this phone; iOS 26 has 16 pt, text at 16 in portrait and at 59 + 16 in landscape.
        #expect(ZTronListMetrics.horizontalUnit(phone, generation: .glass26) == 16)
        #expect(ZTronListMetrics.horizontalUnit(phoneLandscape, generation: .glass26) == 16)
        #expect(glass(.plain, phone).rowInsets.leading == 16)
        #expect(glass(.plain, phoneLandscape).rowInsets.leading + glass(.plain, phoneLandscape).rowLeadingSafeArea == 75)
        // Inset grouped cells in landscape: x = 75, 702 pt wide.
        let cells = glass(.insetGrouped, phoneLandscape)
        #expect(cells.leadingMargin == 75)
        #expect(852 - cells.leadingMargin - cells.trailingMargin == 702)
        #expect(cells.rowInsets.leading == 16)
    }

    @Test func rowsAreAtLeast52PointsTallWithFifteenAboveAndBelow() {
        for style in ZTronListMetrics.Style.allCases {
            let metrics = glass(style, phone)
            #expect(metrics.minimumRowHeight == 52)
            #expect(metrics.rowInsets.top == 15)
            #expect(metrics.rowInsets.bottom == 15)
        }
    }

    @Test func aRowGrowsAsSoonAsItsContentAndInsetsPassTheMinimum() {
        // Boxes of 20, 21 and 22 pt keep a 52 pt row; 23 pt makes it 53, 24 pt makes it 54 (iOS 17 lets content
        // reach 8 pt into the insets before the row grows).
        #expect(glass(.plain, phone).rowFitSlack == nil)
        #expect(classic(.plain, phone).rowFitSlack == 8)
        // No slack of its own: the row layout then takes the insets themselves.
        let sizing = ZTronListRowSizing(minimumHeight: 52, top: 15, bottom: 15, fitSlack: 30)
        #expect(sizing.rowHeight(idealContentHeight: 20) == 52)
        #expect(sizing.rowHeight(idealContentHeight: 22) == 52)
        #expect(sizing.rowHeight(idealContentHeight: 23) == 53)
        #expect(sizing.rowHeight(idealContentHeight: 24) == 54)
    }

    @Test func separatorsAreAPointThickAndStopSixteenPointsShortOfTheTrailingEdge() {
        let portrait = glass(.plain, phone)
        #expect(portrait.separatorThickness == .point)
        #expect(portrait.separatorHeight(scale: 3) == 1)
        #expect(portrait.separatorHeight(scale: 2) == 1)
        #expect(portrait.separatorTrailingInset == 16)
        // Edge to edge rows run under the safe area: their separators stop 16 pt short of it.
        #expect(glass(.plain, phoneLandscape).separatorTrailingInset == 75)
        #expect(glass(.grouped, phoneLandscape).separatorTrailingInset == 75)
        // Inset grouped cells are already clear of it.
        #expect(glass(.insetGrouped, phoneLandscape).separatorTrailingInset == 16)
        // A row that does not say where its separator starts (a `Color`): 75 pt in landscape, not 16.
        #expect(glass(.plain, phoneLandscape).separatorStartsInsideSafeArea)
        #expect(!classic(.plain, phoneLandscape).separatorStartsInsideSafeArea)
        // Before iOS 26: a pixel, to the row's trailing edge.
        #expect(classic(.plain, phone).separatorThickness == .pixel)
        #expect(classic(.plain, phone).separatorHeight(scale: 3) == 1.0 / 3)
        #expect(classic(.plain, phone).separatorTrailingInset == 0)
    }

    @Test func headersAreSemiboldBodyTextWithTenPointsAboveAndBelowInEveryStyle() {
        for style in ZTronListMetrics.Style.allCases {
            let metrics = glass(style, phone)
            #expect(metrics.headerText == .semiboldBody)
            #expect(metrics.headerInsets.top == 10)
            #expect(metrics.headerInsets.bottom == 10)
        }
        // 16 pt from the list's edge, 32 pt where the cells are inset.
        #expect(glass(.plain, phone).headerInsets.leading == 16)
        #expect(glass(.grouped, phone).headerInsets.leading == 16)
        #expect(glass(.insetGrouped, phone).leadingMargin + glass(.insetGrouped, phone).headerInsets.leading == 32)
    }

    @Test func aFooterIsFootnoteTextExceptInThePlainStyleWhereItIsARow() {
        for style in [ZTronListMetrics.Style.inset, .grouped, .insetGrouped, .sidebar] {
            let metrics = glass(style, phone)
            #expect(metrics.footerText == .footnote)
            #expect(metrics.footerInsets.top == 8)
            #expect(metrics.footerInsets.bottom == 6)
        }
        let plain = glass(.plain, phone)
        #expect(plain.footerIsRowLike)
        #expect(plain.footerText == .body)
        #expect(plain.footerInsets.top == 15)
        #expect(plain.footerInsets.bottom == 15)
    }

    @Test func insetGroupedRoundsItsSectionsBy26PointsOnAShapeAsTallAsTheRow() {
        for style in [ZTronListMetrics.Style.insetGrouped, .sidebar] {
            #expect(glass(style, phone).rowCornerRadius == 26)
            #expect(glass(style, phone).cornersFitRow)
        }
        #expect(glass(.grouped, phone).rowCornerRadius == 0)
        #expect(!classic(.insetGrouped, phone).cornersFitRow)
    }

    @Test func sectionSpacingIsSeventeenAndAHalfPointsOffThePixelGrid() {
        // Gaps of 17.67, 17.33 and 35 pt between the same kinds of section: the 17.5 is added as it is, and what
        // lands on half a pixel is rounded afterwards. iOS 17 rounds the spacing itself (17.67 at 3x).
        for style in [ZTronListMetrics.Style.grouped, .insetGrouped, .sidebar] {
            let metrics = glass(style, phone)
            #expect(metrics.headerlessSpacing == 17.5)
            #expect(metrics.footerlessSpacing == 17.5)
            #expect(metrics.openingHeaderlessSpacing == 35)
            #expect(metrics.closingFooterlessSpacing == 20)
        }
        #expect(classic(.insetGrouped, phone).headerlessSpacing == 17 + 2.0 / 3)
    }

    @Test func whatFallsOnHalfAPixelIsDrawnOnTheLowerOne() {
        // Far above floating-point error at any offset a list reaches, far below a pixel at any scale.
        let nudge = glass(.insetGrouped, phone).halfPixelNudge
        #expect(nudge > 1e-6)
        #expect(nudge < 1.0 / 3 / 100)
        #expect(classic(.insetGrouped, phone).halfPixelNudge == 0)
    }

    @Test func plainIsClearAndNeitherPlainNorInsetSeparatesAHeaderFromItsFirstRow() {
        #expect(glass(.plain, phone).background == .clear)
        #expect(glass(.inset, phone).background == .systemBackground)
        for style in [ZTronListMetrics.Style.plain, .inset] {
            #expect(glass(style, phone).topSeparator == .never)
            #expect(!glass(style, phone).topSeparatorFollowsRow)
            #expect(glass(style, phone).headerTopPadding == 22)
            #expect(glass(style, phone).separatesLastRow)
        }
        // Under the last row of a section: always in the plain style, not before a footer in the inset one.
        #expect(glass(.plain, phone).separatesLastRowBeforeFooter)
        #expect(!glass(.inset, phone).separatesLastRowBeforeFooter)
        #expect(classic(.inset, phone).separatesLastRowBeforeFooter)
    }

    @Test func groupedClosesASectionWithASeparatorAcrossTheWholeWidth() {
        #expect(glass(.grouped, phone).topSeparator == .always)
        #expect(glass(.grouped, phone).lastSeparatorIsFullWidth)
        #expect(glass(.grouped, phone).separatesLastRow)
    }

    @Test func aLabelCentresItsIconInA24PointColumnSixteenPointsFromTheTitle() {
        for style in ZTronListMetrics.Style.allCases {
            let metrics = glass(style, phone)
            #expect(metrics.labelIconWidth == 24)
            #expect(metrics.labelSpacing == 16)
            #expect(metrics.labelAlignment == .center)
        }
    }

    @Test func theSidebarStyleColoursButtonsAsThePlainOneAndLeavesIconsInTheTextsColour() {
        #expect(glass(.sidebar, phone).buttonLabel == .primary)
        #expect(!glass(.sidebar, phone).labelIconIsTinted)
        #expect(glass(.insetGrouped, phone).buttonLabel == .tinted)
        #expect(glass(.insetGrouped, phone).labelIconIsTinted)
        #expect(glass(.plain, phone).buttonLabel == .primary)
        #expect(glass(.plain, phone).labelIconIsTinted)
        // iOS 17 left a sidebar button's label alone and tinted the icon.
        #expect(classic(.sidebar, phone).buttonLabel == .untouched)
        #expect(classic(.sidebar, phone).labelIconIsTinted)
    }

    @Test func aDisabledButtonIsAQuarterOpaqueInEveryStyle() {
        // 191 of 255 on white in the plain style, where iOS 17 measured an eighth.
        for style in ZTronListMetrics.Style.allCases {
            #expect(glass(style, phone).disabledButtonOpacity == 0.25)
        }
        #expect(classic(.plain, phone).disabledButtonOpacity == 0.125)
    }

    @Test func aSwitchOrAStepperDoesNotMakeItsRowTaller() {
        // A switch is 28 pt and a stepper 32 pt; both leave a row at 52 pt where 30 pt of insets would not.
        for style in ZTronListMetrics.Style.allCases {
            #expect(glass(style, phone).compactLabeledContentLimit == 32)
            #expect(classic(style, phone).compactLabeledContentLimit == nil)
        }
    }
}
