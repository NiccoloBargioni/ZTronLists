#if os(iOS)
public import SwiftUI

/// The result builder behind `ZTronList { ... }`, `ZTronSection { ... }` and `ZTronForEach(...) { ... }`.
///
/// Every statement that is a `View` becomes one row; `ZTronSection` and `ZTronForEach` contribute their own rows.
/// `if`, `if/else` and `switch` are supported. `if #available` is not: it would need the rows to be type-erased,
/// which would cost them their identity.
///
/// SwiftUI's own `ForEach` and `Section` are rejected at compile time rather than silently laid out as a single
/// row: a list needs to reach each row to give it its background, its separator and its place in the section.
@resultBuilder
@MainActor
public enum ZTronListBuilder {
    public static func buildExpression<Content: View>(_ content: Content) -> _ZTronListRow<Content> {
        _ZTronListRow(content: content)
    }

    public static func buildExpression<Content: ZTronListContent>(_ content: Content) -> Content { content }

    @available(*, unavailable, message: "Use ZTronForEach: ZTronList decorates and measures each row, which SwiftUI's ForEach does not let it reach")
    public static func buildExpression<Data, ID, Content: View>(_ content: ForEach<Data, ID, Content>) -> _ZTronListRow<ForEach<Data, ID, Content>> {
        _ZTronListRow(content: content)
    }

    @available(*, unavailable, message: "Use ZTronSection: ZTronList cannot reach the header, rows and footer of SwiftUI's Section")
    public static func buildExpression<Parent: View, Content: View, Footer: View>(_ content: Section<Parent, Content, Footer>) -> _ZTronListRow<Section<Parent, Content, Footer>> {
        _ZTronListRow(content: content)
    }

    public static func buildBlock() -> _ZTronListEmpty { _ZTronListEmpty() }

    public static func buildPartialBlock<Content: ZTronListContent>(first: Content) -> Content { first }

    public static func buildPartialBlock<Accumulated: ZTronListContent, Next: ZTronListContent>(
        accumulated: Accumulated, next: Next
    ) -> _ZTronListPair<Accumulated, Next> {
        _ZTronListPair(first: accumulated, second: next)
    }

    public static func buildOptional<Content: ZTronListContent>(_ content: Content?) -> _ZTronListOptional<Content> {
        _ZTronListOptional(wrapped: content)
    }

    public static func buildEither<First: ZTronListContent, Second: ZTronListContent>(first: First) -> _ZTronListEither<First, Second> {
        _ZTronListEither(storage: .first(first))
    }

    public static func buildEither<First: ZTronListContent, Second: ZTronListContent>(second: Second) -> _ZTronListEither<First, Second> {
        _ZTronListEither(storage: .second(second))
    }
}
#endif
