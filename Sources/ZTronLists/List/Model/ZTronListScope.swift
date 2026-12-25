/// Where a piece of list content sits in the list's structure: which side of each sequence it is on and which
/// element of each enclosing `ZTronForEach` it belongs to.
///
/// It exists to tell apart rows that carry the same identifier in different places, such as two sections that each
/// number their rows from 0. A lazy stack shows only the first of the rows that share an identifier (measured on
/// iOS 17.5: the others keep their space and stay blank), where a native list shows them all. `ZTronForEach`
/// therefore gives every element its scope as a second identifier, which is unique in the list, and keeps the
/// caller's identifier on the `ForEach`, so `ScrollViewProxy.scrollTo(_:)` still finds the row.
public struct ZTronListScope: Hashable {
    private enum Step: Hashable {
        /// The second of two contents in sequence, reached after this many "first" steps.
        case second(afterFirsts: Int)
        /// "First" steps taken right before an element.
        case firsts(Int)
    }

    private var components: [AnyHashable] = []
    /// "First" steps not yet written down. A block of n statements nests n - 1 sequences on its first side:
    /// counting them keeps the scope of its first statement as short as the scope of its last.
    private var pendingFirsts = 0

    public init() {}

    /// The scope of the first of two contents in sequence.
    public func first() -> ZTronListScope {
        var copy = self
        copy.pendingFirsts += 1
        return copy
    }

    /// The scope of the second of two contents in sequence.
    public func second() -> ZTronListScope {
        var copy = self
        copy.components.append(Step.second(afterFirsts: self.pendingFirsts))
        copy.pendingFirsts = 0
        return copy
    }

    /// The scope of the element of a `ZTronForEach` identified by `id`.
    public func element<ID: Hashable>(_ id: ID) -> ZTronListScope {
        var copy = self
        if self.pendingFirsts > 0 {
            copy.components.append(Step.firsts(self.pendingFirsts))
            copy.pendingFirsts = 0
        }
        copy.components.append(id)
        return copy
    }
}
