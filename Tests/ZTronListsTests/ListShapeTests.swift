import Testing
@testable import ZTronLists

/// The position model is what lets a lazy list decorate rows without enumerating them, so every rule a row's
/// rounding, separator and spacing depend on is pinned here.
@Suite struct ListShapeTests {
    @Test func emptyContentDisappearsFromASequence() {
        #expect(ZTronListShape.empty.followed(by: .rows) == .rows)
        #expect(ZTronListShape.sections.followed(by: .empty) == .sections)
        #expect(ZTronListShape.empty.followed(by: .empty).isEmpty)
    }

    @Test func aSequenceBeginsWithItsFirstAndEndsWithItsLastContent() {
        let mixed = ZTronListShape.rows.followed(by: .sections)
        #expect(mixed.start == .row)
        #expect(mixed.end == .section)
        #expect(!mixed.isEmpty)
    }

    @Test func kindsCombineOnlyWhenEqual() {
        #expect(ZTronListKind.rows.followed(by: .rows) == .rows)
        #expect(ZTronListKind.sections.followed(by: .sections) == .sections)
        #expect(ZTronListKind.rows.followed(by: .sections) == .dynamic)
        #expect(ZTronListKind.rows.followed(by: .dynamic) == .dynamic)
        #expect(ZTronListKind.rows.shape == .rows)
        #expect(ZTronListKind.sections.shape == .sections)
        #expect(ZTronListKind.dynamic.shape == nil)
    }
}

@Suite struct ListContextTests {
    @Test func aLoneRowIsFirstAndLastAndOpensAndClosesTheList() {
        let position = ZTronListContext().rowPosition
        #expect(position == ZTronListRowPosition(isFirst: true, isLast: true, opensList: true, closesList: true))
    }

    @Test func twoRowsInSequenceShareOneSection() {
        let outer = ZTronListContext()
        let first = outer.leading(before: .rows).rowPosition
        let second = outer.trailing(after: .rows).rowPosition
        #expect(first.isFirst && !first.isLast && first.opensList && !first.closesList)
        #expect(!second.isFirst && second.isLast && !second.opensList && second.closesList)
    }

    @Test func aRowBeforeASectionEndsItsRunButNotTheList() {
        let position = ZTronListContext().leading(before: .sections).rowPosition
        #expect(position.isFirst && position.isLast)
        #expect(position.opensList)
        #expect(!position.closesList)
    }

    @Test func aRowAfterASectionStartsANewRun() {
        let position = ZTronListContext().trailing(after: .sections).rowPosition
        #expect(position.isFirst && position.isLast)
        #expect(!position.opensList)
        #expect(position.closesList)
    }

    @Test func emptyNeighboursChangeNothing() {
        let outer = ZTronListContext(precededByRow: true, followedByRow: true, precededByContent: true, followedByContent: true)
        #expect(outer.leading(before: .empty) == outer)
        #expect(outer.trailing(after: .empty) == outer)
    }

    @Test func aSectionForgetsTheRowsAroundItButNotItsPlaceInTheList() {
        let outer = ZTronListContext(precededByRow: true, followedByRow: true, precededByContent: true, followedByContent: false)
        let inner = outer.enteringSection(hasHeader: true)
        #expect(inner.inSection && inner.sectionHasHeader)
        #expect(!inner.precededByRow && !inner.followedByRow)
        #expect(inner.precededByContent && !inner.followedByContent)
        #expect(outer.sectionPosition == ZTronListSectionPosition(opensList: false, closesList: true))
    }

    @Test func onlyTheFirstRowOfASectionFollowsItsHeader() {
        let section = ZTronListContext().enteringSection(hasHeader: true)
        #expect(section.leading(before: .rows).rowPosition.followsHeader)
        #expect(!section.trailing(after: .rows).rowPosition.followsHeader)
        #expect(!ZTronListContext().enteringSection(hasHeader: false).rowPosition.followsHeader)
    }

    @Test func opensAndClosesListNeedTheRowToBeAtThatEndOfItsSection() {
        let middle = ZTronListRowPosition(isFirst: false, isLast: false, opensList: true, closesList: true, followsHeader: true)
        #expect(!middle.opensList && !middle.closesList && !middle.followsHeader)
    }

    @Test func onlyTheLastRowOfASectionWithAFooterPrecedesIt() {
        let section = ZTronListContext().enteringSection(hasHeader: false, hasFooter: true)
        #expect(section.trailing(after: .rows).rowPosition.precedesFooter)
        #expect(!section.leading(before: .rows).rowPosition.precedesFooter)
        #expect(!ZTronListContext().enteringSection(hasHeader: true).rowPosition.precedesFooter)
        // Loose rows have no footer to precede.
        #expect(!ZTronListContext().rowPosition.precedesFooter)
        let middle = ZTronListRowPosition(isFirst: true, isLast: false, precedesFooter: true)
        #expect(!middle.precedesFooter)
    }
}

@Suite struct ForEachBoundsTests {
    private let rows = ZTronForEachBounds(firstID: 0, lastID: 9, shape: .rows, interior: .rows)

    @Test func theFirstElementInheritsWhatPrecedesTheRun() {
        let alone = self.rows.context(for: 0, in: ZTronListContext()).rowPosition
        #expect(alone.isFirst && !alone.isLast && alone.opensList)
        let afterRow = self.rows.context(for: 0, in: ZTronListContext(precededByRow: true, precededByContent: true)).rowPosition
        #expect(!afterRow.isFirst)
    }

    @Test func theLastElementInheritsWhatFollowsTheRun() {
        let alone = self.rows.context(for: 9, in: ZTronListContext()).rowPosition
        #expect(!alone.isFirst && alone.isLast && alone.closesList)
        let beforeRow = self.rows.context(for: 9, in: ZTronListContext(followedByRow: true, followedByContent: true)).rowPosition
        #expect(!beforeRow.isLast)
    }

    @Test func aMiddleElementIsNeitherFirstNorLast() {
        let position = self.rows.context(for: 4, in: ZTronListContext()).rowPosition
        #expect(!position.isFirst && !position.isLast && !position.opensList && !position.closesList)
    }

    @Test func aSingleElementIsBothEnds() {
        let single = ZTronForEachBounds(firstID: "a", lastID: "a", shape: .rows, interior: .rows)
        let position = single.context(for: "a", in: ZTronListContext()).rowPosition
        #expect(position.isFirst && position.isLast && position.opensList && position.closesList)
    }

    @Test func elementsThatAreSectionsNeverJoinTheirNeighboursRows() {
        let sections = ZTronForEachBounds(firstID: 0, lastID: 2, shape: .sections, interior: .sections)
        let middle = sections.context(for: 1, in: ZTronListContext())
        #expect(!middle.precededByRow && !middle.followedByRow)
        #expect(middle.sectionPosition == ZTronListSectionPosition(opensList: false, closesList: false, followsSection: true))
        #expect(sections.context(for: 0, in: ZTronListContext()).sectionPosition.opensList)
        #expect(sections.context(for: 2, in: ZTronListContext()).sectionPosition.closesList)
    }

    @Test func aSectionKnowsThatASectionPrecedesItAndThatAHeaderFollowsIt() {
        // A style that keeps headers in view gives the space above a header to the section before it.
        let headed = ZTronForEachBounds(firstID: 0, lastID: 2, shape: .headedSections, interior: .headedSections)
        let first = headed.context(for: 0, in: ZTronListContext()).sectionPosition
        #expect(!first.followsSection && first.precedesHeader)
        let middle = headed.context(for: 1, in: ZTronListContext()).sectionPosition
        #expect(middle.followsSection && middle.precedesHeader)
        let last = headed.context(for: 2, in: ZTronListContext()).sectionPosition
        #expect(last.followsSection && !last.precedesHeader)

        // Rows in between: the section after them opens its own space, the one before them ends without it.
        let beforeRows = ZTronListContext().leading(before: ZTronListShape.rows.followed(by: .headedSections)).sectionPosition
        #expect(!beforeRows.precedesHeader)
        let afterRows = ZTronListContext().trailing(after: ZTronListShape.headedSections.followed(by: .rows)).sectionPosition
        #expect(!afterRows.followsSection)

        // A section without header has no space above it to hand over.
        #expect(!ZTronListContext().leading(before: .sections).sectionPosition.precedesHeader)
        #expect(ZTronListContext().trailing(after: .sections).sectionPosition.followsSection)

        // Nothing in between (an `if` that is false) changes nothing.
        let outer = ZTronListContext().leading(before: .headedSections)
        #expect(outer.leading(before: .empty).sectionPosition.precedesHeader)
    }

    @Test func theKindOfASectionSaysWhetherItHasAHeader() {
        #expect(ZTronListKind.headedSections.shape == .headedSections)
        #expect(ZTronListKind.headedSections.followed(by: .headedSections) == .headedSections)
        #expect(ZTronListKind.headedSections.followed(by: .sections) == .dynamic)
        #expect(ZTronListShape.Edge.headedSection.isSection && ZTronListShape.Edge.section.isSection)
        #expect(!ZTronListShape.Edge.row.isSection && !ZTronListShape.Edge.nothing.isSection)
    }

    @Test func anEmptyRunHasNoEnds() {
        let empty = ZTronForEachBounds<Int>.empty
        #expect(empty.shape.isEmpty && empty.firstID == nil && empty.lastID == nil)
    }
}
