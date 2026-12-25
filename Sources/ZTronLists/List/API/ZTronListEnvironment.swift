#if os(iOS)
public import SwiftUI

private struct ZTronListStyleKey: EnvironmentKey {
    static let defaultValue = ZTronListStyle.automatic
}

private struct ZTronListLazyLoadingKey: EnvironmentKey {
    static let defaultValue = true
}

private struct ZTronListScrollContainerKey: EnvironmentKey {
    static let defaultValue = ZTronListScrollContainer.automatic
}

private struct ZTronListGenerationKey: EnvironmentKey {
    static let defaultValue: ZTronListGeneration? = nil
}

private struct ZTronDefaultMinListRowHeightKey: EnvironmentKey {
    static let defaultValue: CGFloat? = nil
}

extension EnvironmentValues {
    /// The style of the `ZTronList`s in this environment.
    public var ztronListStyle: ZTronListStyle {
        get { self[ZTronListStyleKey.self] }
        set { self[ZTronListStyleKey.self] = newValue }
    }

    /// Whether `ZTronList`s build their rows lazily (`true`, the default) or all at once.
    public var ztronListLazyLoading: Bool {
        get { self[ZTronListLazyLoadingKey.self] }
        set { self[ZTronListLazyLoadingKey.self] = newValue }
    }

    /// Whether `ZTronList`s scroll their rows themselves.
    public var ztronListScrollContainer: ZTronListScrollContainer {
        get { self[ZTronListScrollContainerKey.self] }
        set { self[ZTronListScrollContainerKey.self] = newValue }
    }

    /// The release whose list is reproduced; `nil` (the default) is the release the app runs on.
    public var ztronListGeneration: ZTronListGeneration? {
        get { self[ZTronListGenerationKey.self] }
        set { self[ZTronListGenerationKey.self] = newValue }
    }

    /// The minimum height of a row, the counterpart of `defaultMinListRowHeight`; `nil` is the style's own (44 pt).
    public var ztronDefaultMinListRowHeight: CGFloat? {
        get { self[ZTronDefaultMinListRowHeightKey.self] }
        set { self[ZTronDefaultMinListRowHeightKey.self] = newValue }
    }
}

extension View {
    /// Sets the style of the `ZTronList`s in this view, as `listStyle(_:)` does for `List`.
    public func ztronListStyle(_ style: ZTronListStyle) -> some View {
        self.environment(\.ztronListStyle, style)
    }

    /// Chooses how the `ZTronList`s in this view load their rows.
    ///
    /// - `true` (the default): rows are built when SwiftUI brings them near the visible area, and only those, the
    ///   strategy of SwiftUI's lazy stacks. The list's content height is then an estimate until every row was seen.
    /// - `false`: every row is built at once, so the content's height is exact from the first layout.
    public func ztronListLazyLoading(_ isLazy: Bool) -> some View {
        self.environment(\.ztronListLazyLoading, isLazy)
    }

    /// Chooses whether the `ZTronList`s in this view scroll their rows themselves.
    public func ztronListScrollContainer(_ container: ZTronListScrollContainer) -> some View {
        self.environment(\.ztronListScrollContainer, container)
    }

    /// Reproduces another release's list on the current one (`nil`: the release the app runs on).
    public func ztronListGeneration(_ generation: ZTronListGeneration?) -> some View {
        self.environment(\.ztronListGeneration, generation)
    }
}
#endif
