import Testing
import CoreGraphics
@testable import ZTronLists

/// The rules measured on a native inset list (iPhone 15, iOS 17.5): viewport 759 pt high (window y 59…818), headers
/// and footers 26 pt high, 22 pt of space above each header.
@Suite struct FloatingTests {
    private typealias Drawing = ZTronListFloating.Drawing
    private typealias Placement = ZTronListFloating.Placement

    private let height: CGFloat = 759
    private let gap: CGFloat = 22

    // MARK: At rest

    @Test func aHeaderRestsUntilItsOwnPlaceGoesAboveTheTop() {
        #expect(ZTronListFloating.headerRests(top: 22))
        // Scrolled by exactly the 22 pt above the first header, a native header has no material yet.
        #expect(ZTronListFloating.headerRests(top: 0))
        #expect(!ZTronListFloating.headerRests(top: -1))
        #expect(!ZTronListFloating.headerRests(top: -300))
    }

    @Test func aFooterRestsOnceItsOwnPlaceHasComeUpToTheBottom() {
        // Scrolled by 444 pt the second footer still floats (its own place ends 1 pt below the bottom); at 446 it
        // is 1 pt above and scrolls with the rows.
        #expect(!ZTronListFloating.footerRests(bottom: self.height + 1, viewportHeight: self.height))
        #expect(ZTronListFloating.footerRests(bottom: self.height, viewportHeight: self.height))
        #expect(ZTronListFloating.footerRests(bottom: self.height - 1, viewportHeight: self.height))
    }

    // MARK: Lazy list (the stack holds the anchors)

    @Test func aHeldHeaderIsDrawnAtItsAnchorAndFloatsOnceItsOwnPlaceIsAboveTheTop() {
        // Following the list, below the top: at rest.
        #expect(Placement.heldHeader(rests: true).drawing(anchor: 22, viewportHeight: self.height) == Drawing(shift: 0, floats: false))
        // Whatever the flow last said: an anchor below the top is at the header's own place.
        #expect(Placement.heldHeader(rests: false).drawing(anchor: 22, viewportHeight: self.height) == Drawing(shift: 0, floats: false))
        // At the top the anchor cannot tell whether it is held there.
        #expect(Placement.heldHeader(rests: true).drawing(anchor: 0, viewportHeight: self.height) == Drawing(shift: 0, floats: false))
        #expect(Placement.heldHeader(rests: false).drawing(anchor: 0, viewportHeight: self.height) == Drawing(shift: 0, floats: true))
        // Above the top the next header has reached the top: the stack is taking this anchor away.
        #expect(Placement.heldHeader(rests: false).drawing(anchor: -1, viewportHeight: self.height) == nil)
    }

    @Test func aHeldFooterAtRestIsDrawnAboveTheSpaceItsSectionEndsWith() {
        let footer = Placement.heldFooter(gapAbove: self.gap, gapBelow: self.gap, rests: true)
        #expect(footer.drawing(anchor: 400, viewportHeight: self.height) == Drawing(shift: -22, floats: false))
        // The last section ends with its footer.
        let last = Placement.heldFooter(gapAbove: self.gap, gapBelow: 0, rests: true)
        #expect(last.drawing(anchor: 400, viewportHeight: self.height) == Drawing(shift: 0, floats: false))
    }

    @Test func aHeldFooterFloatsAtTheBottomUntilItsOwnPlaceComesUp() {
        let floating = Placement.heldFooter(gapAbove: self.gap, gapBelow: self.gap, rests: false)
        #expect(floating.drawing(anchor: self.height, viewportHeight: self.height) == Drawing(shift: 0, floats: true))
        // Its own place has come up to the bottom while the anchor, under the space the section ends with, is
        // still held there: the flow draws it.
        let resting = Placement.heldFooter(gapAbove: self.gap, gapBelow: self.gap, rests: true)
        #expect(resting.drawing(anchor: self.height, viewportHeight: self.height) == nil)
    }

    @Test func aFooterAtRestIsDrawnByTheFlowOrByItsAnchorNeverBoth() {
        // The anchor is 22 pt under the footer's own place, held at the bottom until that place is 22 pt above it.
        for above in stride(from: CGFloat(-10), through: 40, by: 0.25) {
            let bottom = self.height - above
            let anchor = min(bottom + self.gap, self.height)
            let rests = ZTronListFloating.footerRests(bottom: bottom, viewportHeight: self.height)
            let fromAnchor = Placement.heldFooter(gapAbove: self.gap, gapBelow: self.gap, rests: rests)
                .drawing(anchor: anchor, viewportHeight: self.height)
            let inFlow = ZTronListFloating.footerIsDrawnInFlow(bottom: bottom, gapBelow: self.gap, viewportHeight: self.height)
            #expect((fromAnchor != nil) != inFlow, "\(above) pt above the bottom")
            if let fromAnchor {
                // Wherever it is drawn from, it is drawn at its own place or at the bottom, whichever is higher.
                #expect(anchor + fromAnchor.shift == min(bottom, self.height), "\(above) pt above the bottom")
                #expect(fromAnchor.floats == !rests, "\(above) pt above the bottom")
            }
        }
    }

    @Test func aHeldFooterShowsAsSoonAsTheFooterBeforeItRests() {
        // The footer before it rests when the space above this section's header starts at the bottom; the stack
        // only holds this footer's anchor once the header itself is in, and until then pushes it below the bottom.
        let footer = Placement.heldFooter(gapAbove: self.gap, gapBelow: self.gap, rests: false)
        #expect(footer.drawing(anchor: self.height + 22, viewportHeight: self.height) == Drawing(shift: -22, floats: true))
        #expect(footer.drawing(anchor: self.height + 10, viewportHeight: self.height) == Drawing(shift: -10, floats: true))
        // Further down the footer before it is still the one in view.
        #expect(footer.drawing(anchor: self.height + 23, viewportHeight: self.height) == nil)
        // A section without header has no space above it.
        let bare = Placement.heldFooter(gapAbove: 0, gapBelow: self.gap, rests: false)
        #expect(bare.drawing(anchor: self.height + 10, viewportHeight: self.height) == nil)
    }

    // MARK: List that loads everything at once (the anchors scroll with the list)

    @Test func aTrackedHeaderIsDrawnBackAtTheTopUntilTheNextOneArrives() {
        let header = Placement.trackedHeader(hasLeft: false)
        #expect(header.drawing(anchor: 22, viewportHeight: self.height) == Drawing(shift: 0, floats: false))
        #expect(header.drawing(anchor: 0, viewportHeight: self.height) == Drawing(shift: 0, floats: false))
        #expect(header.drawing(anchor: -581, viewportHeight: self.height) == Drawing(shift: 581, floats: true))
        // The next header has reached the top (native, scrolled by 643 pt: the first header is gone).
        #expect(Placement.trackedHeader(hasLeft: true).drawing(anchor: -584, viewportHeight: self.height) == nil)
    }

    @Test func aTrackedFooterIsDrawnBackAtTheBottomBetweenTheFooterBeforeItAndItsOwnPlace() {
        let footer = Placement.trackedFooter(gapBelow: self.gap, hasArrived: true)
        // Its own place ends 300 pt below the bottom; the anchor is 22 pt further down.
        #expect(footer.drawing(anchor: self.height + 322, viewportHeight: self.height) == Drawing(shift: -322, floats: true))
        // Its own place ends 1 pt below the bottom, then at the bottom, then above.
        #expect(footer.drawing(anchor: self.height + 23, viewportHeight: self.height) == Drawing(shift: -23, floats: true))
        #expect(footer.drawing(anchor: self.height + 22, viewportHeight: self.height) == Drawing(shift: -22, floats: false))
        #expect(footer.drawing(anchor: 400, viewportHeight: self.height) == Drawing(shift: -22, floats: false))
        // The footer before it still floats.
        let early = Placement.trackedFooter(gapBelow: self.gap, hasArrived: false)
        #expect(early.drawing(anchor: self.height + 322, viewportHeight: self.height) == nil)
    }

    @Test func theLinesASectionCrosses() {
        // Its end at the top: its header gives way to the next one (native: between 641 and 643 pt of scroll).
        #expect(!ZTronListFloating.Line.top.isCrossed(by: 1, viewportHeight: self.height))
        #expect(ZTronListFloating.Line.top.isCrossed(by: 0, viewportHeight: self.height))
        #expect(ZTronListFloating.Line.top.isCrossed(by: -1, viewportHeight: self.height))
        // Its start at the bottom, the space above its header included: the footer before it rests there (native:
        // the third footer takes the bottom between 444 and 446 pt of scroll, its header still 22 pt further down).
        let bottom = ZTronListFloating.Line.bottom(gapAbove: self.gap)
        #expect(!bottom.isCrossed(by: self.height + 23, viewportHeight: self.height))
        #expect(bottom.isCrossed(by: self.height + 22, viewportHeight: self.height))
        #expect(bottom.isCrossed(by: self.height, viewportHeight: self.height))
    }
}
