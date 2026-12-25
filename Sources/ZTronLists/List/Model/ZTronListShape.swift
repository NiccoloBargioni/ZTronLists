/// What a piece of list content looks like from outside, without evaluating any row: whether it produces anything,
/// and whether it begins and ends with a loose row or with a section.
///
/// `ZTronList` needs it to decorate rows by position (the rounded first and last row of an inset grouped section,
/// the separator missing under a last row) while rows are still created lazily.
public struct ZTronListShape: Hashable, Sendable {
    /// What the content begins or ends with.
    public enum Edge: Hashable, Sendable {
        case nothing
        case row
        /// A section without a header.
        case section
        /// A section with a header. A style that keeps headers in view (plain, inset) has to know that the next
        /// thing is one: the space above that header belongs to the section before it for as long as its own
        /// header stays in view.
        case headedSection

        public var isSection: Bool { self == .section || self == .headedSection }
    }

    public var start: Edge
    public var end: Edge

    public init(start: Edge, end: Edge) {
        self.start = start
        self.end = end
    }

    /// Content that produces nothing (an empty collection, an `if` whose condition is false).
    public static let empty = ZTronListShape(start: .nothing, end: .nothing)
    /// One or more loose rows.
    public static let rows = ZTronListShape(start: .row, end: .row)
    /// One or more sections without header.
    public static let sections = ZTronListShape(start: .section, end: .section)
    /// One or more sections with a header.
    public static let headedSections = ZTronListShape(start: .headedSection, end: .headedSection)

    public var isEmpty: Bool { self.start == .nothing }

    /// The shape of `self` followed by `next`.
    public func followed(by next: ZTronListShape) -> ZTronListShape {
        if self.isEmpty { return next }
        if next.isEmpty { return self }
        return ZTronListShape(start: self.start, end: next.end)
    }
}

/// What a content type always produces, known from the type alone, so that a `ZTronForEach` of rows never has to call
/// its row closure just to learn its shape.
public enum ZTronListKind: Hashable, Sendable {
    /// Always at least one loose row, never a section.
    case rows
    /// Always at least one section without header, never a loose row.
    case sections
    /// Always at least one section with a header, never a loose row.
    case headedSections
    /// Depends on the value (conditions, mixed content, collections that may be empty).
    case dynamic

    /// The kind of two contents in sequence.
    public func followed(by next: ZTronListKind) -> ZTronListKind {
        self == next ? self : .dynamic
    }

    /// The shape of content of this kind, when the kind alone decides it.
    public var shape: ZTronListShape? {
        switch self {
        case .rows: return .rows
        case .sections: return .sections
        case .headedSections: return .headedSections
        case .dynamic: return nil
        }
    }
}
