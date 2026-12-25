/// Which release's list a `ZTronList` reproduces. Every OS version renders its own generation by default.
public enum ZTronListGeneration: Hashable, Sendable, CaseIterable {
    /// iOS 15 through iOS 17.
    case classic
    /// iOS 18: the look of `classic`, with a `Label`'s icon and title each centred in the row, and the separator
    /// above a section's first row starting where that row's other separators start.
    case classic18
    /// iOS 26.
    case glass26
    /// iOS 27: the look of `glass26`, with the icon of a `Label` tinted in the sidebar style too.
    case glass27

    /// Whether this is one of the generations that began with iOS 26.
    var isGlass: Bool {
        self == .glass26 || self == .glass27
    }

    /// The generation the given major OS version renders natively.
    public static func generation(forMajorVersion major: Int) -> ZTronListGeneration {
        if major >= 27 { return .glass27 }
        if major >= 26 { return .glass26 }
        if major >= 18 { return .classic18 }
        return .classic
    }
}
