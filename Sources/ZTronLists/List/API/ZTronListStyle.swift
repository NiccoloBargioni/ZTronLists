/// The look of a `ZTronList`, the counterpart of SwiftUI's `ListStyle`.
public struct ZTronListStyle: Hashable, Sendable {
    enum Kind: Hashable, Sendable {
        case automatic, plain, inset, grouped, insetGrouped, sidebar
    }

    let kind: Kind

    /// The platform's default: inset grouped on iPhone and iPad, as `List` resolves `.automatic`.
    public static let automatic = ZTronListStyle(kind: .automatic)
    /// Edge-to-edge rows on the plain background, with section headers that stay pinned while their rows scroll.
    public static let plain = ZTronListStyle(kind: .plain)
    /// Plain rows inset from the list's edges.
    public static let inset = ZTronListStyle(kind: .inset)
    /// Edge-to-edge rows grouped by section on the grouped background.
    public static let grouped = ZTronListStyle(kind: .grouped)
    /// Rounded groups of rows inset from the list's edges.
    public static let insetGrouped = ZTronListStyle(kind: .insetGrouped)
    /// The sidebar look.
    public static let sidebar = ZTronListStyle(kind: .sidebar)

    /// The model's name for this style, with `.automatic` resolved.
    var resolved: ZTronListMetrics.Style {
        switch self.kind {
        case .automatic, .insetGrouped: return .insetGrouped
        case .plain: return .plain
        case .inset: return .inset
        case .grouped: return .grouped
        case .sidebar: return .sidebar
        }
    }
}

/// Where the rows of a `ZTronList` scroll.
public enum ZTronListScrollContainer: Hashable, Sendable {
    /// The list scrolls its rows in its own `ScrollView` and fills the space it is offered, as `List` does.
    case automatic
    /// The list has no scroll view of its own: it is as tall as its rows, to sit inside another scroll container.
    /// Lazy loading then follows that container (SwiftUI's lazy stacks are lazy only inside a SwiftUI `ScrollView`).
    case none
}
