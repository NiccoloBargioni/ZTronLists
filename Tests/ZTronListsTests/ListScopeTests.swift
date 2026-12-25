import Testing
@testable import ZTronLists

/// A lazy stack shows one row per identifier, so the scope a `ZTronForEach` element is identified by has to differ
/// wherever two elements are different rows, and to stay equal for the same row from one update to the next.
@Suite struct ListScopeTests {
    @Test func theSamePathGivesTheSameScope() {
        let one = ZTronListScope().first().second().element(3)
        let other = ZTronListScope().first().second().element(3)
        #expect(one == other)
        #expect(one.hashValue == other.hashValue)
    }

    @Test func siblingsWithTheSameElementIdentifierDiffer() {
        // ZTronList { ZTronForEach(0..<8) { ... }; ZTronForEach(0..<8) { ... } }
        let root = ZTronListScope()
        #expect(root.first().element(0) != root.second().element(0))
    }

    @Test func everyStatementOfABlockHasItsOwnScope() {
        // Four statements nest as (((a, b), c), d).
        let root = ZTronListScope()
        let scopes = [
            root.first().first().first().element(0),
            root.first().first().second().element(0),
            root.first().second().element(0),
            root.second().element(0),
        ]
        #expect(Set(scopes).count == 4)
    }

    @Test func theSameInnerIdentifierUnderDifferentOuterElementsDiffers() {
        // ZTronForEach(sections) { section in ZTronSection { ZTronForEach(0..<12) { ... } } }
        let root = ZTronListScope()
        #expect(root.element("a").element(0) != root.element("b").element(0))
        #expect(root.element("a").element(0) != root.element("a").element(1))
    }

    @Test func aStructuralStepIsNeverMistakenForAnIdentifier() {
        // An element identified by an integer and a step into a sequence are different things, whatever the number.
        let root = ZTronListScope()
        #expect(root.first().element(1) != root.element(1).first())
        #expect(root.element(0).element(1) != root.element(1).element(0))
        #expect(root.second().element(0) != root.element(0).second())
        #expect(root.first().first().element(0) != root.first().element(0))
    }

    @Test func identifiersOfDifferentTypesDoNotCollide() {
        let root = ZTronListScope()
        #expect(root.element(1) != root.element("1"))
    }

    @Test func aContextCarriesItsScopeIntoASection() {
        let scope = ZTronListScope().second().element(7)
        let context = ZTronListContext(scope: scope)
        #expect(context.enteringSection(hasHeader: true).scope == scope)
        #expect(context.leading(before: .rows).scope == scope)
        #expect(context.trailing(after: .rows).scope == scope)
        #expect(context.scoped(scope.first()).scope == scope.first())
    }
}
