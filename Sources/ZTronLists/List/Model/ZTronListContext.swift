/// Where a piece of list content sits, handed down while the list is built: whether a loose row comes right before
/// it and right after it in the same run of rows (an explicit section, or the rows between two sections).
public struct ZTronListContext: Hashable {
    /// A row directly precedes this content in its section.
    public var precededByRow: Bool
    /// A row directly follows this content in its section.
    public var followedByRow: Bool
    /// Something (a row or a section) comes before this content in the list.
    public var precededByContent: Bool
    /// Something (a row or a section) comes after this content in the list.
    public var followedByContent: Bool
    /// A section directly precedes this content.
    public var precededBySection: Bool
    /// A section with a header directly follows this content.
    public var followedByHeader: Bool
    /// The content belongs to a `ZTronSection` (as opposed to the loose rows of the list's top level).
    public var inSection: Bool
    /// The section the content belongs to has a header.
    public var sectionHasHeader: Bool
    /// The section the content belongs to has a footer.
    public var sectionHasFooter: Bool
    /// Where the content sits in the list's structure (see `ZTronListScope`).
    public var scope: ZTronListScope

    public init(
        precededByRow: Bool = false, followedByRow: Bool = false,
        precededByContent: Bool = false, followedByContent: Bool = false,
        precededBySection: Bool = false, followedByHeader: Bool = false, inSection: Bool = false,
        sectionHasHeader: Bool = false, sectionHasFooter: Bool = false, scope: ZTronListScope = ZTronListScope()
    ) {
        self.precededByRow = precededByRow
        self.followedByRow = followedByRow
        self.precededByContent = precededByContent
        self.followedByContent = followedByContent
        self.precededBySection = precededBySection
        self.followedByHeader = followedByHeader
        self.inSection = inSection
        self.sectionHasHeader = sectionHasHeader
        self.sectionHasFooter = sectionHasFooter
        self.scope = scope
    }

    /// The same context at another place in the list's structure.
    public func scoped(_ scope: ZTronListScope) -> ZTronListContext {
        var copy = self
        copy.scope = scope
        return copy
    }

    /// The context of the first of two contents in sequence, given the shape of the second.
    public func leading(before next: ZTronListShape) -> ZTronListContext {
        var copy = self
        if !next.isEmpty {
            copy.followedByRow = next.start == .row
            copy.followedByContent = true
            copy.followedByHeader = next.start == .headedSection
        }
        return copy
    }

    /// The context of the second of two contents in sequence, given the shape of the first.
    public func trailing(after previous: ZTronListShape) -> ZTronListContext {
        var copy = self
        if !previous.isEmpty {
            copy.precededByRow = previous.end == .row
            copy.precededByContent = true
            copy.precededBySection = previous.end.isSection
        }
        return copy
    }

    /// The context of the rows of a section placed in this context.
    public func enteringSection(hasHeader: Bool, hasFooter: Bool = false) -> ZTronListContext {
        ZTronListContext(
            precededByContent: self.precededByContent, followedByContent: self.followedByContent, inSection: true,
            sectionHasHeader: hasHeader, sectionHasFooter: hasFooter, scope: self.scope
        )
    }

    /// The position of a row placed in this context.
    public var rowPosition: ZTronListRowPosition {
        ZTronListRowPosition(
            isFirst: !self.precededByRow, isLast: !self.followedByRow,
            opensList: !self.precededByContent, closesList: !self.followedByContent,
            followsHeader: self.sectionHasHeader, precedesFooter: self.sectionHasFooter
        )
    }

    /// The position of a section placed in this context.
    public var sectionPosition: ZTronListSectionPosition {
        ZTronListSectionPosition(
            opensList: !self.precededByContent, closesList: !self.followedByContent,
            followsSection: self.precededBySection, precedesHeader: self.followedByHeader
        )
    }
}

/// Where a row sits in its section, and whether that section opens or closes the list.
public struct ZTronListRowPosition: Hashable, Sendable {
    /// No row comes before it in its section.
    public var isFirst: Bool
    /// No row comes after it in its section.
    public var isLast: Bool
    /// It is the first row of its section and nothing comes before that section.
    public var opensList: Bool
    /// It is the last row of its section and nothing comes after that section.
    public var closesList: Bool
    /// It is the first row of a section that has a header.
    public var followsHeader: Bool
    /// It is the last row of a section that has a footer.
    public var precedesFooter: Bool

    public init(
        isFirst: Bool, isLast: Bool, opensList: Bool = false, closesList: Bool = false, followsHeader: Bool = false,
        precedesFooter: Bool = false
    ) {
        self.isFirst = isFirst
        self.isLast = isLast
        self.opensList = isFirst && opensList
        self.closesList = isLast && closesList
        self.followsHeader = isFirst && followsHeader
        self.precedesFooter = isLast && precedesFooter
    }
}

/// Whether a section is the first or the last thing in the list, and what it touches.
public struct ZTronListSectionPosition: Hashable, Sendable {
    public var opensList: Bool
    public var closesList: Bool
    /// A section comes right before this one.
    public var followsSection: Bool
    /// A section with a header comes right after this one.
    public var precedesHeader: Bool

    public init(opensList: Bool, closesList: Bool, followsSection: Bool = false, precedesHeader: Bool = false) {
        self.opensList = opensList
        self.closesList = closesList
        self.followsSection = followsSection
        self.precedesHeader = precedesHeader
    }
}
