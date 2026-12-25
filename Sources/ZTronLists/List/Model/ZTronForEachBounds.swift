/// The ends of a `ZTronForEach`: the identifiers of the first and last elements that produce something, what the
/// whole run begins and ends with, and what an element in the middle is assumed to look like.
///
/// It lets an element learn its neighbours from its identifier alone, which is all a lazy `ForEach` hands out.
public struct ZTronForEachBounds<ID: Hashable> {
    public var firstID: ID?
    public var lastID: ID?
    public var shape: ZTronListShape
    /// The shape taken for the elements around a given one (a `ZTronForEach` is expected to be homogeneous).
    public var interior: ZTronListShape

    public init(firstID: ID?, lastID: ID?, shape: ZTronListShape, interior: ZTronListShape) {
        self.firstID = firstID
        self.lastID = lastID
        self.shape = shape
        self.interior = interior
    }

    public static var empty: ZTronForEachBounds<ID> {
        ZTronForEachBounds(firstID: nil, lastID: nil, shape: .empty, interior: .empty)
    }

    /// The context of the element identified by `id`, given the context of the whole `ZTronForEach`.
    public func context(for id: ID, in outer: ZTronListContext) -> ZTronListContext {
        var context = outer
        if id != self.firstID { context = context.trailing(after: self.interior) }
        if id != self.lastID { context = context.leading(before: self.interior) }
        return context
    }
}
