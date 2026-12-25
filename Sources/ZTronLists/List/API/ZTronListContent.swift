#if os(iOS)
public import SwiftUI

/// What a `ZTronList` lays out: rows and sections, in order.
///
/// Conformers are produced by `ZTronListBuilder`: any `View` (one row), `ZTronSection`, `ZTronForEach` and the
/// builder's own pair / optional / either nodes. The protocol is typed end to end, so the rows keep their identity
/// and a lazy list builds only the rows SwiftUI asks for.
@MainActor
public protocol ZTronListContent {
    associatedtype ZTronListBody: View

    /// What this type always produces, when the type alone decides it.
    static var ztronListKind: ZTronListKind { get }

    /// What this value produces, without evaluating any row.
    var ztronListShape: ZTronListShape { get }

    /// The rows, headers and footers, each already decorated for the list's style and its position.
    func ztronListBody(_ context: ZTronListContext) -> ZTronListBody
}

// MARK: - Builder nodes

/// One row: any view written as a statement of a `ZTronListBuilder` block.
public struct _ZTronListRow<Content: View>: ZTronListContent {
    let content: Content

    public static var ztronListKind: ZTronListKind { .rows }
    public var ztronListShape: ZTronListShape { .rows }

    public func ztronListBody(_ context: ZTronListContext) -> some View {
        ZTronListRowContainer(position: context.rowPosition, inSection: context.inSection, content: self.content)
    }
}

/// Two contents in sequence.
public struct _ZTronListPair<First: ZTronListContent, Second: ZTronListContent>: ZTronListContent {
    let first: First
    let second: Second

    public static var ztronListKind: ZTronListKind { First.ztronListKind.followed(by: Second.ztronListKind) }

    public var ztronListShape: ZTronListShape {
        self.first.ztronListShape.followed(by: self.second.ztronListShape)
    }

    public func ztronListBody(_ context: ZTronListContext) -> TupleView<(First.ZTronListBody, Second.ZTronListBody)> {
        // Each half learns what the other begins or ends with, so a row knows whether it is first or last in its
        // section without the list ever enumerating its rows.
        TupleView((
            self.first.ztronListBody(context.leading(before: self.second.ztronListShape).scoped(context.scope.first())),
            self.second.ztronListBody(context.trailing(after: self.first.ztronListShape).scoped(context.scope.second()))
        ))
    }
}

/// An `if` without `else` inside the builder.
public struct _ZTronListOptional<Wrapped: ZTronListContent>: ZTronListContent {
    let wrapped: Wrapped?

    public static var ztronListKind: ZTronListKind { .dynamic }
    public var ztronListShape: ZTronListShape { self.wrapped?.ztronListShape ?? .empty }

    public func ztronListBody(_ context: ZTronListContext) -> Wrapped.ZTronListBody? {
        self.wrapped?.ztronListBody(context)
    }
}

/// An `if` / `else` (or `switch`) inside the builder.
public struct _ZTronListEither<First: ZTronListContent, Second: ZTronListContent>: ZTronListContent {
    enum Storage {
        case first(First)
        case second(Second)
    }
    let storage: Storage

    public static var ztronListKind: ZTronListKind { First.ztronListKind.followed(by: Second.ztronListKind) }

    public var ztronListShape: ZTronListShape {
        switch self.storage {
        case .first(let content): return content.ztronListShape
        case .second(let content): return content.ztronListShape
        }
    }

    @ViewBuilder
    public func ztronListBody(_ context: ZTronListContext) -> some View {
        switch self.storage {
        case .first(let content): content.ztronListBody(context)
        case .second(let content): content.ztronListBody(context)
        }
    }
}

/// Nothing (an empty builder block).
public struct _ZTronListEmpty: ZTronListContent {
    public static var ztronListKind: ZTronListKind { .dynamic }
    public var ztronListShape: ZTronListShape { .empty }
    public func ztronListBody(_ context: ZTronListContext) -> EmptyView { EmptyView() }
}
#endif
