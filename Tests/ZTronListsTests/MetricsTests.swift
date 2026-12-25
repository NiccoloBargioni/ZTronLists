import CoreGraphics
import Testing
@testable import ZTronLists

/// The metrics table against the numbers read from native lists (docs/parity): a regression net for the table, so
/// that a change made for one style, device or OS generation cannot silently move another.
@Suite struct MetricsTests {
    private typealias Surroundings = ZTronListMetrics.Surroundings

    /// iPhone 15, portrait: 393 pt wide at 3x.
    private let phone = Surroundings(width: 393, displayScale: 3, hasWideMargins: true)
    /// iPhone 15, landscape: 852 pt wide, 59 pt of safe area on each side.
    private let phoneLandscape = Surroundings(width: 852, leadingSafeArea: 59, trailingSafeArea: 59, displayScale: 3, hasWideMargins: true)
    /// iPhone SE (3rd generation), portrait: 375 pt wide at 2x.
    private let smallPhone = Surroundings(width: 375, displayScale: 2, hasWideMargins: false)
    /// iPad (10th generation), portrait: 820 pt wide at 2x.
    private let pad = Surroundings(width: 820, displayScale: 2, hasWideMargins: false)

    private func metrics(_ style: ZTronListMetrics.Style, _ surroundings: Surroundings) -> ZTronListMetrics {
        ZTronListMetrics.resolve(style: style, generation: .classic, surroundings: surroundings)
    }

    // MARK: Generations

    @Test func everyMajorVersionHasItsGeneration() {
        #expect(ZTronListGeneration.generation(forMajorVersion: 15) == .classic)
        #expect(ZTronListGeneration.generation(forMajorVersion: 17) == .classic)
        #expect(ZTronListGeneration.generation(forMajorVersion: 18) == .classic18)
        #expect(ZTronListGeneration.generation(forMajorVersion: 26) == .glass26)
        #expect(ZTronListGeneration.generation(forMajorVersion: 27) == .glass27)
    }

    @Test func iOS18DiffersFromIOS17InItsLabelsItsDisabledButtonsAndTheSeparatorAboveAPlainSection() {
        // Measured on iOS 18.6 (iPhone 15):
        // - the title of a `Label` is where a bare `Text` is whatever the icon, except in the sidebar style, which
        //   keeps the baseline alignment of iOS 17;
        // - the separator above a first row starts at the row's text (64 pt for a label, 79 pt in landscape) where
        //   iOS 17.5 starts it at the list's inset (20 pt);
        // - a disabled button is the primary colour at 25 % in every style (12.5 % in plain and inset on iOS 17);
        // - the sidebar style draws a destructive button red and dims a disabled one (iOS 17 leaves both alone).
        for style in ZTronListMetrics.Style.allCases {
            for surroundings in [phone, phoneLandscape, smallPhone, pad] {
                var expected = ZTronListMetrics.resolve(style: style, generation: .classic, surroundings: surroundings)
                #expect(expected.labelAlignment == .firstTextBaseline)
                #expect(!expected.topSeparatorFollowsRow)
                if style != .sidebar {
                    expected.labelAlignment = .center
                } else {
                    #expect(expected.buttonLabel == .untouched)
                    expected.buttonLabel = .primary
                }
                if style == .plain || style == .inset {
                    #expect(expected.disabledButtonOpacity == 0.125)
                    expected.topSeparatorFollowsRow = true
                }
                expected.disabledButtonOpacity = 0.25
                #expect(ZTronListMetrics.resolve(style: style, generation: .classic18, surroundings: surroundings) == expected)
            }
        }
    }

    // MARK: The horizontal unit

    @Test func largePhonesHaveTwentyPointMarginsInBothOrientations() {
        #expect(ZTronListMetrics.horizontalUnit(phone) == 20)
        #expect(ZTronListMetrics.horizontalUnit(phoneLandscape) == 20)
    }

    @Test func aListOfAtMost360PointsFallsBackToSixteen() {
        // Measured on iPhone 15 with the list framed: 360 pt wide has 16 pt margins, 361 pt has 20 pt.
        #expect(ZTronListMetrics.horizontalUnit(Surroundings(width: 360, displayScale: 3, hasWideMargins: true)) == 16)
        #expect(ZTronListMetrics.horizontalUnit(Surroundings(width: 361, displayScale: 3, hasWideMargins: true)) == 20)
    }

    @Test func smallPhonesAndPadsHaveSixteenPointMarginsWhateverTheirWidth() {
        #expect(ZTronListMetrics.horizontalUnit(smallPhone) == 16)
        // iPhone 13 mini in landscape: 812 pt wide at 3x, still 16.
        #expect(ZTronListMetrics.horizontalUnit(Surroundings(width: 812, leadingSafeArea: 50, trailingSafeArea: 50, displayScale: 3, hasWideMargins: false)) == 16)
        #expect(ZTronListMetrics.horizontalUnit(pad) == 16)
    }

    // MARK: Inset grouped

    @Test func insetGroupedInsetsItsRowsAndThenTheirContent() {
        let m = metrics(.insetGrouped, phone)
        #expect(m.leadingMargin == 20)
        #expect(m.trailingMargin == 20)
        #expect(m.rowInsets == ZTronListMetrics.Insets(top: 11, leading: 20, bottom: 11, trailing: 20))
        #expect(m.rowCornerRadius == 10)
        #expect(m.minimumRowHeight == 44)
        #expect(m.topSeparator == .never)
        #expect(!m.separatesLastRow)
        #expect(m.headerInsets == ZTronListMetrics.Insets(top: 17, leading: 20, bottom: 6, trailing: 20))
        #expect(m.footerInsets == ZTronListMetrics.Insets(top: 6, leading: 20, bottom: 12, trailing: 20))
        #expect(m.background == .systemGroupedBackground)
        #expect(m.rowBackground == .secondarySystemGroupedBackground)
        #expect(!m.pinsHeaders)
    }

    @Test func insetGroupedOnAnIPadUsesTheSmallUnit() {
        let m = metrics(.insetGrouped, pad)
        #expect(m.leadingMargin == 16)
        #expect(m.rowInsets.leading == 16)
        #expect(m.headerInsets.leading == 16)
    }

    @Test func insetGroupedKeepsItsRowsOutOfTheSafeArea() {
        // Measured in landscape: rows from 79 to 773 of 852 pt, text at 99.
        let m = metrics(.insetGrouped, phoneLandscape)
        #expect(m.leadingMargin == 79)
        #expect(m.trailingMargin == 79)
        #expect(m.rowInsets.leading == 20)
        #expect(m.rowLeadingSafeArea == 0)
    }

    // MARK: Section spacing

    @Test func sectionSpacingIsSeventeenAndAHalfPointsOnThePixelGrid() {
        #expect(abs(metrics(.insetGrouped, phone).headerlessSpacing - 53.0 / 3) < 1e-9)
        #expect(metrics(.insetGrouped, pad).headerlessSpacing == 17.5)
        #expect(metrics(.grouped, pad).footerlessSpacing == 17.5)
        #expect(metrics(.insetGrouped, phone).openingHeaderlessSpacing == 35)
        #expect(metrics(.insetGrouped, phone).closingFooterlessSpacing == 20)
    }

    @Test func pixelRoundingSendsHalvesAwayFromZero() {
        #expect(abs(ZTronListMetrics.pixelRounded(17.5, scale: 3) - 53.0 / 3) < 1e-9)
        #expect(ZTronListMetrics.pixelRounded(17.5, scale: 2) == 17.5)
        #expect(ZTronListMetrics.pixelRounded(17.5, scale: 1) == 18)
        #expect(ZTronListMetrics.pixelRounded(17.2, scale: 0) == 17)
    }

    // MARK: Grouped

    @Test func groupedRunsItsRowsEdgeToEdgeWithFullWidthSeparatorsAtBothEnds() {
        let m = metrics(.grouped, phone)
        #expect(m.leadingMargin == 0)
        #expect(m.rowCornerRadius == 0)
        #expect(m.rowInsets.leading == 20)
        #expect(m.topSeparator == .always)
        #expect(m.topSeparatorLeading == 0)
        #expect(m.separatesLastRow)
        #expect(m.lastSeparatorIsFullWidth)
        #expect(m.headerInsets.top == 17)
    }

    @Test func edgeToEdgeStylesRunUnderTheSafeAreaAndKeepOnlyTheirContentClear() {
        // Measured in landscape: row backgrounds from 0 to 852, text at 79.
        for style in [ZTronListMetrics.Style.grouped, .plain, .inset] {
            let m = metrics(style, phoneLandscape)
            #expect(m.leadingMargin == 0)
            #expect(m.trailingMargin == 0)
            // The insets stay the style's own; the safe area comes on top, also for a row with insets of its own.
            #expect(m.rowInsets.leading == 20)
            #expect(m.rowLeadingSafeArea == 59)
            #expect(m.rowTrailingSafeArea == 59)
            #expect(m.headerInsets.leading == 79)
            #expect(m.footerInsets.leading == 79)
        }
    }

    // MARK: Plain and inset

    @Test func plainHasPinnedHeadersNoSectionSpacingAndARowLikeFooter() {
        let m = metrics(.plain, phone)
        #expect(m.background == .systemBackground)
        #expect(m.rowBackground == .systemBackground)
        #expect(m.pinsHeaders)
        // Its footer is one more row: it scrolls with the rows.
        #expect(!m.pinsFooters)
        #expect(metrics(.inset, phone).pinsFooters)
        #expect(!metrics(.insetGrouped, phone).pinsHeaders)
        #expect(!metrics(.insetGrouped, phone).pinsFooters)
        #expect(m.headerText == .semiboldSubheadline)
        #expect(m.headerInsets == ZTronListMetrics.Insets(top: 4, leading: 20, bottom: 4, trailing: 20))
        #expect(m.headerTopPadding == 22)
        #expect(m.headerlessSpacing == 0)
        #expect(m.closingFooterlessSpacing == 0)
        #expect(m.footerIsRowLike)
        #expect(m.footerText == .body)
        #expect(m.topSeparator == .afterHeader)
        #expect(m.separatesLastRow)
        #expect(!m.lastSeparatorIsFullWidth)
    }

    @Test func theSeparatorAboveAPlainSectionStartsAtTheListsInsetNotAtTheSafeArea() {
        // Measured in landscape: from x = 20 although the text starts at 79.
        #expect(metrics(.plain, phoneLandscape).topSeparatorLeading == 20)
        #expect(metrics(.plain, pad).topSeparatorLeading == 16)
    }

    @Test func insetDiffersFromPlainOnlyInItsFooter() {
        var plain = metrics(.plain, phone)
        let inset = metrics(.inset, phone)
        #expect(!inset.footerIsRowLike)
        #expect(inset.footerText == .semiboldSubheadline)
        #expect(inset.footerInsets == ZTronListMetrics.Insets(top: 4, leading: 20, bottom: 4, trailing: 20))
        plain.style = .inset
        plain.footerIsRowLike = inset.footerIsRowLike
        plain.footerText = inset.footerText
        plain.footerInsets = inset.footerInsets
        // A footer that is not a row is pinned to the bottom while its section runs below it.
        #expect(inset.pinsFooters)
        plain.pinsFooters = inset.pinsFooters
        #expect(plain == inset)
    }

    // MARK: Buttons

    @Test func eachStyleTreatsButtonLabelsItsOwnWay() {
        #expect(metrics(.insetGrouped, phone).buttonLabel == .tinted)
        #expect(metrics(.grouped, phone).buttonLabel == .tinted)
        #expect(metrics(.plain, phone).buttonLabel == .primary)
        #expect(metrics(.inset, phone).buttonLabel == .primary)
        #expect(metrics(.sidebar, phone).buttonLabel == .untouched)
        #expect(metrics(.insetGrouped, phone).disabledButtonOpacity == 0.25)
        #expect(metrics(.plain, phone).disabledButtonOpacity == 0.125)
    }

    @Test func sidebarOnAPhoneIsInsetGroupedExceptForButtons() {
        var sidebar = metrics(.sidebar, phone)
        sidebar.style = .insetGrouped
        sidebar.buttonLabel = .tinted
        #expect(sidebar == metrics(.insetGrouped, phone))
    }

    @Test func labelsReserveAColumnForTheirIcon() {
        for style in ZTronListMetrics.Style.allCases {
            #expect(metrics(style, phone).labelIconWidth == 28)
            #expect(metrics(style, phone).labelSpacing == 16)
        }
    }
}
