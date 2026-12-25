#if os(iOS)
import SwiftUI

/// Says whether the view it is set on is at rest in the place the list's flow gives it, or past a line.
struct ZTronListRestsKey: PreferenceKey {
    static var defaultValue: Bool { false }

    static func reduce(value: inout Bool, nextValue: () -> Bool) {
        value = value || nextValue()
    }
}

/// The room a header or footer takes in the list's flow. The accessory itself is drawn from its anchor
/// (`ZTronListAccessoryAnchor`, see `ZTronListFloating` for why); this view only says where its own place is.
struct ZTronListAccessoryPlace<Content: View>: View {
    let edge: VerticalEdge
    /// Kept equal to whether the accessory is at rest here, for an anchor that cannot tell on its own.
    var rests: Binding<Bool>?
    /// A lazy list's footer: the space between this place and its anchor. While the anchor is held at the bottom
    /// of the viewport and the footer is at rest, the footer is drawn here.
    var gapBelow: CGFloat?
    let content: Content

    @Environment(\.ztronListViewport) private var viewport

    var body: some View {
        if let viewport = self.viewport {
            let rests = self.rests
            self.content
                .hidden()
                .overlay(
                    GeometryReader { proxy in
                        let frame = proxy.frame(in: .named(ZTronListViewport.space))
                        let isAtRest = self.edge == .top
                            ? ZTronListFloating.headerRests(top: frame.minY)
                            : ZTronListFloating.footerRests(bottom: frame.maxY, viewportHeight: viewport.height)
                        let isDrawnHere = self.gapBelow.map {
                            ZTronListFloating.footerIsDrawnInFlow(bottom: frame.maxY, gapBelow: $0, viewportHeight: viewport.height)
                        } ?? false
                        ZStack(alignment: .topLeading) {
                            if isDrawnHere { self.content }
                        }
                        .preference(key: ZTronListRestsKey.self, value: isAtRest)
                    }
                )
                .onPreferenceChange(ZTronListRestsKey.self) { isAtRest in
                    if let rests, rests.wrappedValue != isAtRest { rests.wrappedValue = isAtRest }
                }
                // A lazy list drops this view when it scrolls away: what it last said no longer holds.
                .onDisappear { rests?.wrappedValue = false }
        } else {
            // No scroll view of the list's own: nothing floats, and nothing needs an anchor.
            self.content
        }
    }
}

/// What draws a header or footer: a zero-height anchor in the stack's header or footer slot. The accessory hangs
/// below it (header) or stands on it (footer), on the bar material while it floats (UIKit's
/// `UIBlurEffect.Style.systemChromeMaterial` on a floating header).
struct ZTronListAccessoryAnchor<Content: View>: View {
    let placement: ZTronListFloating.Placement
    let content: Content

    @Environment(\.ztronListViewport) private var viewport

    var body: some View {
        if let viewport = self.viewport {
            GeometryReader { proxy in
                let anchor = proxy.frame(in: .named(ZTronListViewport.space)).minY
                if let drawing = self.placement.drawing(anchor: anchor, viewportHeight: viewport.height) {
                    self.content
                        .background(ZTronListFloatingBackground(floats: drawing.floats))
                        .fixedSize(horizontal: false, vertical: true)
                        .frame(height: 0, alignment: self.placement.isHeader ? .top : .bottom)
                        .offset(y: drawing.shift)
                }
            }
            .frame(height: 0)
            // A plain stack (a list that loads everything at once) draws later rows on top: lift the accessories
            // over the rows, where a lazy stack already has them.
            .zIndex(1)
        }
    }
}

private struct ZTronListFloatingBackground: View {
    let floats: Bool

    var body: some View {
        if self.floats {
            Rectangle().fill(.bar)
        }
    }
}

/// A place in the flow of a list that loads everything at once, which says when it has crossed a line: such a list
/// has no pinned views, so a section's anchors learn from markers where the section starts and ends.
struct ZTronListScrollMarker: View {
    let line: ZTronListFloating.Line
    let isCrossed: Binding<Bool>

    @Environment(\.ztronListViewport) private var viewport

    var body: some View {
        if let viewport = self.viewport {
            let isCrossed = self.isCrossed
            GeometryReader { proxy in
                let position = proxy.frame(in: .named(ZTronListViewport.space)).minY
                Color.clear.preference(
                    key: ZTronListRestsKey.self, value: self.line.isCrossed(by: position, viewportHeight: viewport.height)
                )
            }
            .frame(height: 0)
            .onPreferenceChange(ZTronListRestsKey.self) { crossed in
                if isCrossed.wrappedValue != crossed { isCrossed.wrappedValue = crossed }
            }
        }
    }
}
#endif
