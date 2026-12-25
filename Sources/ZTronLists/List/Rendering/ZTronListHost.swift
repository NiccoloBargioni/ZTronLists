#if os(iOS)
import SwiftUI

/// Resolves the list's environment into metrics and lays the rows out: in a lazy or an eager stack, inside the
/// list's own scroll view or bare.
struct ZTronListHost<Content: ZTronListContent>: View {
    let content: Content

    @Environment(\.ztronListStyle) private var style
    @Environment(\.ztronListLazyLoading) private var isLazy
    @Environment(\.ztronListScrollContainer) private var scrollContainer
    @Environment(\.ztronListGeneration) private var generation
    /// The width last measured, for a list without scroll view of its own (it cannot read its width while it lays out).
    @State private var measuredWidth: CGFloat = 0
    @Environment(\.displayScale) private var displayScale

    var body: some View {
        switch self.scrollContainer {
        case .automatic:
            // A list takes all the space it is offered, so reading that space costs nothing and gives the size and
            // the width-dependent metrics in the same layout pass.
            GeometryReader { proxy in
                // Like a native list, this one runs under the horizontal safe area (the sides of a notched phone in
                // landscape): its rows reach the screen's edges and keep only their content clear of it.
                let safeArea = proxy.safeAreaInsets
                let metrics = self.metrics(
                    width: proxy.size.width + safeArea.leading + safeArea.trailing,
                    leadingSafeArea: safeArea.leading,
                    trailingSafeArea: safeArea.trailing
                )
                ScrollView(.vertical) {
                    self.stack(metrics)
                        .environment(\.ztronListViewport, ZTronListViewport(height: proxy.size.height, isLazy: self.isLazy))
                }
                .coordinateSpace(name: ZTronListViewport.space)
                .ignoresSafeArea(.container, edges: .horizontal)
                .background(ZTronListSystemColor.color(metrics.background).ignoresSafeArea())
                .preference(key: ZTronListSizePreferenceKey.self, value: proxy.size)
            }
        case .none:
            let metrics = self.metrics(width: self.measuredWidth, leadingSafeArea: 0, trailingSafeArea: 0)
            self.stack(metrics)
                .background(ZTronListSystemColor.color(metrics.background))
                .background(
                    GeometryReader { proxy in
                        Color.clear
                            .preference(key: ZTronListSizePreferenceKey.self, value: proxy.size)
                            .onAppear { self.measuredWidth = proxy.size.width }
                            .onChange(of: proxy.size.width) { self.measuredWidth = $0 }
                    }
                )
        }
    }

    private func metrics(width: CGFloat, leadingSafeArea: CGFloat, trailingSafeArea: CGFloat) -> ZTronListMetrics {
        ZTronListMetrics.resolve(
            style: self.style.resolved,
            generation: self.generation ?? .current,
            surroundings: ZTronListMetrics.Surroundings(
                width: width,
                leadingSafeArea: leadingSafeArea,
                trailingSafeArea: trailingSafeArea,
                displayScale: self.displayScale,
                hasWideMargins: ZTronListSystemDevice.hasWideListMargins
            )
        )
    }

    private static func pinnedViews(_ metrics: ZTronListMetrics) -> PinnedScrollableViews {
        var views: PinnedScrollableViews = []
        if metrics.pinsHeaders { views.insert(.sectionHeaders) }
        if metrics.pinsFooters { views.insert(.sectionFooters) }
        return views
    }

    @ViewBuilder
    private func stack(_ metrics: ZTronListMetrics) -> some View {
        Group {
            if self.isLazy {
                LazyVStack(alignment: .leading, spacing: 0, pinnedViews: Self.pinnedViews(metrics)) {
                    self.content.ztronListBody(ZTronListContext())
                }
            } else {
                VStack(alignment: .leading, spacing: 0) {
                    self.content.ztronListBody(ZTronListContext())
                }
            }
        }
        // Drawn a hair lower, never laid out lower: `ZTronListMetrics.halfPixelNudge`.
        .offset(y: metrics.halfPixelNudge)
        .environment(\.ztronListMetrics, metrics)
        .background(
            GeometryReader { proxy in
                Color.clear.preference(key: ZTronListContentSizePreferenceKey.self, value: proxy.size)
            }
        )
    }
}
#endif
