import CoreGraphics
import Testing
@testable import ZTronLists

/// The row sizing rule and the metrics table, both measured on native lists (docs/parity).
@Suite struct RowSizingTests {
    private let standard = ZTronListRowSizing(minimumHeight: 44, top: 11, bottom: 11)

    @Test func contentThatFitsKeepsTheMinimumHeightAndIsCentred() {
        // One line of body text.
        #expect(standard.fits(idealContentHeight: 20 + 1.0 / 3))
        #expect(standard.rowHeight(idealContentHeight: 20 + 1.0 / 3) == 44)
        #expect(standard.contentCenter(idealContentHeight: 20 + 1.0 / 3) == 22)
        // A switch: 31 pt, still a 44 pt row (padding would have made it 53).
        #expect(standard.rowHeight(idealContentHeight: 31) == 44)
    }

    @Test func theFittingHeightLeavesFourPointsOnEachSide() {
        #expect(standard.fittingHeight == 36)
        #expect(standard.fits(idealContentHeight: 36))
        #expect(!standard.fits(idealContentHeight: 36.01))
    }

    @Test func contentThatDoesNotFitGrowsTheRowByTheInsets() {
        // Two lines of body text (40.67) and a three-line paragraph (64.33), as measured: 62.67 and 86.33.
        #expect(abs(standard.rowHeight(idealContentHeight: 40 + 2.0 / 3) - (62 + 2.0 / 3)) < 1e-9)
        #expect(abs(standard.rowHeight(idealContentHeight: 64 + 1.0 / 3) - (86 + 1.0 / 3)) < 1e-9)
        #expect(standard.contentCenter(idealContentHeight: 50) == 36)
    }

    @Test func verticalInsetsOnlyShiftContentThatFits() {
        // Insets 30/0 around one line: the row stays 44 and the text moves down by half the difference.
        let shifted = ZTronListRowSizing(minimumHeight: 44, top: 30, bottom: 0)
        #expect(shifted.rowHeight(idealContentHeight: 20) == 44)
        #expect(shifted.contentCenter(idealContentHeight: 20) == 37)
    }

    @Test func aRowIsNeverShorterThanItsInsets() {
        // Insets 40/40 around one line: measured 80, the content centred.
        let tall = ZTronListRowSizing(minimumHeight: 44, top: 40, bottom: 40)
        #expect(tall.rowHeight(idealContentHeight: 20) == 80)
        let zero = ZTronListRowSizing(minimumHeight: 44, top: 0, bottom: 0)
        #expect(zero.rowHeight(idealContentHeight: 31) == 44)
        #expect(zero.rowHeight(idealContentHeight: 50) == 50)
    }

    @Test func contentThatDoesNotFitStillGetsAtLeastTheMinimumHeight() {
        // Two lines of body text (42.33) without insets: measured 44, the text 0.83 pt down (1 pt on the pixel grid).
        let zero = ZTronListRowSizing(minimumHeight: 44, top: 0, bottom: 0)
        let twoLines: CGFloat = 42 + 1.0 / 3
        #expect(!zero.fits(idealContentHeight: twoLines))
        #expect(zero.rowHeight(idealContentHeight: twoLines) == 44)
        #expect(zero.contentCenter(idealContentHeight: twoLines) == 22)
    }

    @Test func aCustomMinimumHeightMovesTheThreshold() {
        let compact = ZTronListRowSizing(minimumHeight: 30, top: 11, bottom: 11)
        #expect(compact.fittingHeight == 22)
        #expect(compact.rowHeight(idealContentHeight: 20) == 30)
        #expect(compact.rowHeight(idealContentHeight: 24) == 46)
        #expect(compact.contentCenter(idealContentHeight: 24) == 23)
        let none = ZTronListRowSizing(minimumHeight: 0, top: 11, bottom: 11)
        #expect(none.fittingHeight == 0)
        #expect(none.rowHeight(idealContentHeight: 10) == 32)
    }

    /// SwiftUI's pixel snapping (`roundToNearestOrUp(toMultipleOf:)`), as measured: `floor((x + pixel / 2) / pixel)`.
    private func pixel(_ x: CGFloat, scale: CGFloat) -> Int {
        let length = 1 / scale
        return Int(((x + length / 2) / length).rounded(.down))
    }

    @Test func aBoxOfAnOddNumberOfPixelsLandsWhereANativeRowPutsIt() {
        // Measured on iOS 17.5 at 3x (iPhone 15): a box n pixels tall alone in a plain row of 44 pt with 11 pt
        // insets; its top is exactly between two pixels. Top pixel and height in pixels, from the row's top.
        let native: [(pixels: Int, top: Int, height: Int)] = [
            (61, 36, 61), (63, 35, 63), (65, 33, 65), (67, 33, 66), (69, 32, 69), (71, 30, 72), (73, 30, 72),
            (75, 29, 75), (77, 27, 78), (79, 27, 78), (81, 26, 81), (83, 24, 84), (85, 24, 84), (87, 23, 87),
            (89, 22, 89), (91, 21, 90), (93, 20, 93),
        ]
        let sizing = ZTronListRowSizing(minimumHeight: 44, top: 11, bottom: 11)
        for box in native {
            let height = CGFloat(box.pixels) / 3
            let top = sizing.contentTop(idealContentHeight: height, placedHeight: height, scale: 3)
            #expect(self.pixel(top, scale: 3) == box.top, "top of a \(box.pixels) px box")
            #expect(self.pixel(top + height, scale: 3) - self.pixel(top, scale: 3) == box.height, "height of a \(box.pixels) px box")
        }
    }

    @Test func atTwoPixelsPerPointEveryHalfGoesDownTheScreen() {
        // Measured on iOS 17.5 at 2x (iPad 10th generation), same rows: every box keeps its height and a top
        // exactly between two pixels takes the lower one. The last box (36.5 pt) no longer fits: the row grows and
        // the box sits on the top inset.
        let native: [(pixels: Int, top: Int)] = [
            (41, 24), (43, 23), (45, 22), (47, 21), (49, 20), (51, 19), (53, 18), (55, 17), (57, 16), (59, 15),
            (61, 14), (63, 13), (65, 12), (67, 11), (69, 10), (71, 9), (73, 22),
        ]
        let sizing = ZTronListRowSizing(minimumHeight: 44, top: 11, bottom: 11)
        for box in native {
            let height = CGFloat(box.pixels) / 2
            let top = sizing.contentTop(idealContentHeight: height, placedHeight: height, scale: 2)
            #expect(self.pixel(top, scale: 2) == box.top, "top of a \(box.pixels) px box")
            #expect(self.pixel(top + height, scale: 2) - self.pixel(top, scale: 2) == box.pixels)
        }
    }

    @Test func theContentsTopIsItsCentreMinusHalfItsHeight() {
        let symmetric = ZTronListRowSizing(minimumHeight: 44, top: 11, bottom: 11)
        #expect(symmetric.contentTop(idealContentHeight: 20, placedHeight: 20, scale: 3) == 12)
        // Stretched to the 36 pt it is offered (a `Color` row): centred in the row.
        #expect(symmetric.contentTop(idealContentHeight: 10, placedHeight: 36, scale: 3) == 4)
        let shifted = ZTronListRowSizing(minimumHeight: 44, top: 20, bottom: 4)
        #expect(shifted.contentTop(idealContentHeight: 10, placedHeight: 10, scale: 3) == shifted.contentCenter(idealContentHeight: 10) - 5)
        #expect(shifted.contentTop(idealContentHeight: 30, placedHeight: 30, scale: 3) == shifted.contentCenter(idealContentHeight: 30) - 15)
    }

    @Test func aRowThatGrewKeepsItsContentOnTheTopInset() {
        let sizing = ZTronListRowSizing(minimumHeight: 44, top: 11, bottom: 11)
        #expect(sizing.contentTop(idealContentHeight: 40, placedHeight: 40, scale: 3) == 11)
        // Two lines of text without insets: the row stays at its minimum and the content sits in the middle.
        let bare = ZTronListRowSizing(minimumHeight: 44, top: 0, bottom: 0)
        #expect(!bare.fits(idealContentHeight: 41))
        #expect(bare.contentTop(idealContentHeight: 41, placedHeight: 41, scale: 3) == 1.5)
    }

    @Test func aRowThatGrowsIsRoundedUpTheWayAHostingViewRoundsItsSize() {
        // Measured on iOS 17.5 at 3x: a box of n pixels beside a shorter one, default insets (66 px). The pixel is
        // 1/3 in floating point, a little under a third, so a third of the heights come out one pixel taller.
        let sizing = ZTronListRowSizing(minimumHeight: 44, top: 11, bottom: 11)
        let native: [(pixels: Int, row: Int)] = [(110, 176), (111, 177), (113, 179), (112, 179), (115, 182), (121, 188)]
        for box in native {
            let height = sizing.rowHeight(idealContentHeight: CGFloat(box.pixels) / 3, scale: 3)
            #expect((height * 3).rounded() == CGFloat(box.row), "row of a \(box.pixels) px box")
            #expect(abs(height * 3 - CGFloat(box.row)) < 1e-9, "row of a \(box.pixels) px box")
        }
        // The same rows of text and images, with the heights SwiftUI reports for them.
        #expect(abs(sizing.rowHeight(idealContentHeight: 40.666666666666664, scale: 3) * 3 - 188) < 1e-9)   // two lines of body
        #expect(abs(sizing.rowHeight(idealContentHeight: 64.33333333333333, scale: 3) * 3 - 259) < 1e-9)    // three lines
        #expect(abs(sizing.rowHeight(idealContentHeight: 40.333333333333336, scale: 3) * 3 - 188) < 1e-9)   // a large title symbol
        let inset = ZTronListRowSizing(minimumHeight: 44, top: 20, bottom: 20)
        #expect(abs(inset.rowHeight(idealContentHeight: 40.666666666666664, scale: 3) * 3 - 242) < 1e-9)    // title over subtitle
        // At 2x the pixel is exactly a half and nothing of the kind happens.
        for pixels in 73...90 {
            #expect(sizing.rowHeight(idealContentHeight: CGFloat(pixels) / 2, scale: 2) == CGFloat(pixels + 44) / 2)
        }
    }

    @Test func aHeightBetweenTwoPixelsGoesUpAndTheContentIsCentredInTheRow() {
        // A box above a line of text: the stack's spacing is no whole number of pixels. Heights as SwiftUI reports
        // them, the text's top inside the stack is the box (30) plus that spacing.
        let sizing = ZTronListRowSizing(minimumHeight: 44, top: 11, bottom: 11)
        // 3x (iPhone 15): native row 237 px, box at 33 px, text at 143 px.
        let phone: CGFloat = 56.767252604166657
        #expect(abs(sizing.rowHeight(idealContentHeight: phone, scale: 3) * 3 - 237) < 1e-9)
        let phoneTop = sizing.contentTop(idealContentHeight: phone, placedHeight: phone, scale: 3)
        #expect(self.pixel(phoneTop, scale: 3) == 33)
        #expect(self.pixel(phoneTop + (phone - 20.333333333333332), scale: 3) == 143)
        // 2x (iPad 10th generation): native row 159 px, box at 22 px, text at 96 px.
        let pad: CGFloat = 57.1005859375
        #expect(sizing.rowHeight(idealContentHeight: pad, scale: 2) == 79.5)
        let padTop = sizing.contentTop(idealContentHeight: pad, placedHeight: pad, scale: 2)
        #expect(self.pixel(padTop, scale: 2) == 22)
        #expect(self.pixel(padTop + (pad - 20.5), scale: 2) == 96)
    }

    @Test func aRowThatGrewToAWholePixelKeepsItsContentExactlyOnTheTopInset() {
        // Exactly: a position halfway between two pixels inside such a row must not move by the last bit.
        let sizing = ZTronListRowSizing(minimumHeight: 44, top: 11, bottom: 11)
        for pixels in [110, 111, 113, 116, 119, 122] {
            let height = CGFloat(pixels) / 3
            #expect(sizing.contentTop(idealContentHeight: height, placedHeight: height, scale: 3) == 11, "\(pixels) px")
        }
        for pixels in 73...90 {
            let height = CGFloat(pixels) / 2
            #expect(sizing.contentTop(idealContentHeight: height, placedHeight: height, scale: 2) == 11, "\(pixels) px")
        }
    }

    @Test func theLabelsLiftStaysOutOfEveryRowHeight() {
        // An icon reaching as low as its title makes the label taller by the lift: the row must not notice.
        let lift = ZTronListRowSizing.labelTitleLift
        #expect(lift > 0)
        #expect(lift * 4 <= ZTronListRowSizing.tolerance)
        let sizing = ZTronListRowSizing(minimumHeight: 44, top: 11, bottom: 11)
        #expect(sizing.fits(idealContentHeight: 36 + lift))
        for scale in [1, 2, 3] as [CGFloat] {
            #expect(sizing.rowHeight(idealContentHeight: 36 + lift, scale: scale) == 44)
            #expect(sizing.rowHeight(idealContentHeight: 40 + lift, scale: scale) == 62)
        }
        // And it does what it is for: a title that would sit exactly between two pixels takes the one above.
        // (A 61 px label at 3x whose icon ends flush with its title: `textformat.size`.)
        let height: CGFloat = 61.0 / 3
        let plain = sizing.contentTop(idealContentHeight: height, placedHeight: height, scale: 3)
        let lifted = sizing.contentTop(idealContentHeight: height + lift, placedHeight: height + lift, scale: 3)
        #expect(self.pixel(plain, scale: 3) == 36)
        #expect(self.pixel(lifted, scale: 3) == 35)
    }

    @Test func aHairOverAThresholdDoesNotCross() {
        // The label style lets an icon hang a hair below its title's baseline: the row must not notice.
        let sizing = ZTronListRowSizing(minimumHeight: 44, top: 11, bottom: 11)
        let hair = ZTronListRowSizing.tolerance / 2
        #expect(sizing.fits(idealContentHeight: 36 + hair))
        #expect(!sizing.fits(idealContentHeight: 36 + 4 * hair))
    }

    @Test func onlyThisPackagesOwnHairIsDroppedFromARowsHeight() {
        let sizing = ZTronListRowSizing(minimumHeight: 44, top: 11, bottom: 11)
        let hair = ZTronListRowSizing.tolerance / 2
        // 40 pt of content: 62 pt, a whole pixel at every scale; the hair goes.
        #expect(sizing.rowHeight(idealContentHeight: 40 + hair, scale: 3) == 62)
        #expect(sizing.rowHeight(idealContentHeight: 40 + hair, scale: 2) == 62)
        // A height that is honestly between two pixels goes up: 40.25 pt at 2x is half a pixel.
        #expect(sizing.rowHeight(idealContentHeight: 40.25, scale: 2) == 62.5)
        // No scale, no grid.
        #expect(sizing.rowHeight(idealContentHeight: 40 + hair, scale: 0) == 62 + hair)
        // Content that fits never changes the row.
        #expect(sizing.rowHeight(idealContentHeight: 20.2, scale: 3) == 44)
    }
}
