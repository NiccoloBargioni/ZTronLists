#if os(iOS)
public import SwiftUI

/// A pure-SwiftUI reproduction of SwiftUI's `List`: the same rows, sections, separators and backgrounds, measured
/// against the native list on iPhone and iPad, in both orientations and both appearances.
///
/// Unlike `List`, it lets you choose how rows are loaded (`ztronListLazyLoading(_:)`: lazily, as SwiftUI's lazy
/// stacks do, or all at once), publishes its width and height (`ztronListSize(_:)`, `ztronListContentSize(_:)` or
/// the preference keys behind them), and can give up its own scroll view to sit inside another scroll container
/// (`ztronListScrollContainer(_:)`).
///
/// ```swift
/// ZTronList {
///     ZTronSection("Fruits") {
///         ZTronForEach(fruits) { fruit in
///             Text(fruit.name)
///         }
///     }
///     Text("A loose row")
/// }
/// .ztronListStyle(.insetGrouped)
/// .ztronListLazyLoading(false)
/// .ztronListSize($size)
/// ```
public struct ZTronList<Content: ZTronListContent>: View {
    let content: Content

    /// A list of the rows and sections the builder produces: every `View` statement is one row.
    public init(@ZTronListBuilder content: () -> Content) {
        self.content = content()
    }

    /// A list with one run of rows per element of `data`.
    public init<Data: RandomAccessCollection, RowContent: ZTronListContent>(
        _ data: Data, @ZTronListBuilder rowContent: @escaping (Data.Element) -> RowContent
    ) where Data.Element: Identifiable, Content == ZTronForEach<Data, Data.Element.ID, RowContent> {
        self.content = ZTronForEach(data, content: rowContent)
    }

    /// A list with one run of rows per element of `data`, identified by `id`.
    public init<Data: RandomAccessCollection, ID: Hashable, RowContent: ZTronListContent>(
        _ data: Data, id: KeyPath<Data.Element, ID>, @ZTronListBuilder rowContent: @escaping (Data.Element) -> RowContent
    ) where Content == ZTronForEach<Data, ID, RowContent> {
        self.content = ZTronForEach(data, id: id, content: rowContent)
    }

    /// A list with one run of rows per integer of a constant range.
    public init<RowContent: ZTronListContent>(
        _ data: Range<Int>, @ZTronListBuilder rowContent: @escaping (Int) -> RowContent
    ) where Content == ZTronForEach<Range<Int>, Int, RowContent> {
        self.content = ZTronForEach(data, content: rowContent)
    }

    public var body: some View {
        ZTronListHost(content: self.content)
    }
}
#endif
