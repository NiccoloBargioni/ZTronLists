#if os(iOS)
import SwiftUI

/// How a list row draws a `Label`: the icon, tinted and at the large symbol scale, centred in a column of fixed
/// width so that the titles of consecutive rows line up, the title after it. The row's separator starts at the
/// title.
///
/// Applied to every row by the row container; a `labelStyle` set inside the row still wins.
struct ZTronListLabelStyle: LabelStyle {
    func makeBody(configuration: Configuration) -> some View {
        ZTronListLabelBody(configuration: configuration)
    }
}

/// Reads the environment for the style: a style's own environment properties are not reliable on iOS 15.
private struct ZTronListLabelBody: View {
    let configuration: LabelStyleConfiguration

    @Environment(\.ztronListMetrics) private var metrics

    var body: some View {
        Group {
            switch self.metrics.labelAlignment {
            case .firstTextBaseline:
                HStack(alignment: .firstTextBaseline, spacing: self.metrics.labelSpacing) {
                    self.icon
                    // A hair above first-baseline alignment, as in a native list (`ZTronListRowSizing.labelTitleLift`).
                    self.configuration.title
                        .alignmentGuide(.firstTextBaseline) { $0[.firstTextBaseline] + ZTronListRowSizing.labelTitleLift }
                }
            case .center:
                HStack(alignment: .center, spacing: self.metrics.labelSpacing) {
                    // The icon takes no height: the label is as tall as its title, whatever the symbol.
                    self.icon.frame(height: 0)
                    self.configuration.title
                }
            }
        }
        .transformPreference(ZTronListRowSeparatorKey.self) { traits in
            traits.leadingIsExplicit = true
        }
    }

    @ViewBuilder
    private var icon: some View {
        if self.metrics.labelIconIsTinted {
            self.configuration.icon
                .imageScale(.large)
                .foregroundStyle(.tint)
                .frame(width: self.metrics.labelIconWidth)
        } else {
            self.configuration.icon
                .imageScale(.large)
                .frame(width: self.metrics.labelIconWidth)
        }
    }
}
#endif
