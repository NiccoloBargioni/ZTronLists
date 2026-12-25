#if os(iOS)
public import SwiftUI

/// `ForEach` for list content: the rows (or sections) of every element of a collection.
///
/// In a lazy `ZTronList` the `content` closure runs only for the elements SwiftUI brings near the visible area; the
/// collection itself is read for its identifiers, as `List` reads it.
///
/// Identifiers have to be unique within one `ZTronForEach`, as in `ForEach`; two `ZTronForEach` in the same list may
/// use the same ones, as in `List`. `ScrollViewProxy.scrollTo(_:)` takes the identifiers given here.
///
/// A `ZTronForEach` should produce either rows or sections. When its content depends on a condition, the closure
/// also runs for the first and last elements that produce something, to learn where the run of rows begins and
/// ends.
public struct ZTronForEach<Data: RandomAccessCollection, ID: Hashable, Content: ZTronListContent>: ZTronListContent {
    let data: Data
    let id: KeyPath<Data.Element, ID>
    let content: (Data.Element) -> Content

    public init(_ data: Data, id: KeyPath<Data.Element, ID>, @ZTronListBuilder content: @escaping (Data.Element) -> Content) {
        self.data = data
        self.id = id
        self.content = content
    }

    public init(_ data: Data, @ZTronListBuilder content: @escaping (Data.Element) -> Content)
    where Data.Element: Identifiable, ID == Data.Element.ID {
        self.init(data, id: \.id, content: content)
    }

    public init(_ data: Range<Int>, @ZTronListBuilder content: @escaping (Int) -> Content)
    where Data == Range<Int>, ID == Int {
        self.init(data, id: \.self, content: content)
    }

    public static var ztronListKind: ZTronListKind { .dynamic }

    public var ztronListShape: ZTronListShape { self.bounds.shape }

    public func ztronListBody(_ context: ZTronListContext) -> some View {
        let bounds = self.bounds
        let id = self.id
        let content = self.content
        return ForEach(self.data, id: id) { element in
            let elementID = element[keyPath: id]
            let scope = context.scope.element(elementID)
            content(element)
                .ztronListBody(bounds.context(for: elementID, in: context).scoped(scope))
                // A lazy stack shows one row per identifier: two `ZTronForEach` over the same identifiers (two
                // sections that each count from 0) would leave the second one blank. The scope is unique in the
                // list; the `ForEach` keeps the caller's identifier, which is what `scrollTo(_:)` looks for.
                .id(scope)
        }
    }

    /// The first and last elements that produce something, and what they begin and end with.
    private var bounds: ZTronForEachBounds<ID> {
        if let shape = Content.ztronListKind.shape {
            // The type says every element is rows (or sections): no element has to be built to know the ends.
            guard let first = self.data.first, let last = self.data.last else { return .empty }
            return ZTronForEachBounds(firstID: first[keyPath: self.id], lastID: last[keyPath: self.id], shape: shape, interior: shape)
        }
        guard let first = self.data.first(where: { !self.content($0).ztronListShape.isEmpty }),
              let last = self.data.last(where: { !self.content($0).ztronListShape.isEmpty })
        else { return .empty }
        let start = self.content(first).ztronListShape
        let end = self.content(last).ztronListShape
        return ZTronForEachBounds(
            firstID: first[keyPath: self.id], lastID: last[keyPath: self.id],
            shape: ZTronListShape(start: start.start, end: end.end), interior: start
        )
    }
}
#endif
