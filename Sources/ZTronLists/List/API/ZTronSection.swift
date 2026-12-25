#if os(iOS)
public import SwiftUI

/// A group of rows with an optional header and footer, the counterpart of SwiftUI's `Section` inside a `List`.
public struct ZTronSection<Header: View, Content: ZTronListContent, Footer: View>: ZTronListContent {
    let header: Header
    let content: Content
    let footer: Footer

    public init(@ZTronListBuilder content: () -> Content, @ViewBuilder header: () -> Header, @ViewBuilder footer: () -> Footer) {
        self.header = header()
        self.content = content()
        self.footer = footer()
    }

    public static var ztronListKind: ZTronListKind { Header.self != EmptyView.self ? .headedSections : .sections }
    public var ztronListShape: ZTronListShape { Header.self != EmptyView.self ? .headedSections : .sections }

    public func ztronListBody(_ context: ZTronListContext) -> some View {
        let hasHeader = Header.self != EmptyView.self
        let hasFooter = Footer.self != EmptyView.self
        return ZTronListSectionView(
            position: context.sectionPosition,
            hasHeader: hasHeader,
            hasFooter: hasFooter,
            header: self.header,
            rows: self.content.ztronListBody(context.enteringSection(hasHeader: hasHeader, hasFooter: hasFooter)),
            footer: self.footer
        )
    }
}

extension ZTronSection where Footer == EmptyView {
    public init(@ZTronListBuilder content: () -> Content, @ViewBuilder header: () -> Header) {
        self.init(content: content, header: header, footer: { EmptyView() })
    }
}

extension ZTronSection where Header == EmptyView {
    public init(@ZTronListBuilder content: () -> Content, @ViewBuilder footer: () -> Footer) {
        self.init(content: content, header: { EmptyView() }, footer: footer)
    }
}

extension ZTronSection where Header == EmptyView, Footer == EmptyView {
    public init(@ZTronListBuilder content: () -> Content) {
        self.init(content: content, header: { EmptyView() }, footer: { EmptyView() })
    }
}

extension ZTronSection where Header == Text, Footer == EmptyView {
    /// A section whose header is a localized title.
    public init(_ titleKey: LocalizedStringKey, @ZTronListBuilder content: () -> Content) {
        self.init(content: content, header: { Text(titleKey) }, footer: { EmptyView() })
    }

    /// A section whose header is a title shown as it is.
    @_disfavoredOverload
    public init<Title: StringProtocol>(_ title: Title, @ZTronListBuilder content: () -> Content) {
        self.init(content: content, header: { Text(title) }, footer: { EmptyView() })
    }
}
#endif
