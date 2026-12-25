import SwiftUI

/// Demo-only instrument (`-ZTContent diag`): what SwiftUI views answer when they are proposed heights smaller than
/// they need, written to Documents/probe.txt. A native list sizes its rows from answers like these, so they explain
/// row heights that no simple padding rule reproduces.
@available(iOS 16.0, *)
struct SizingProbeLayout: Layout {
    let label: String

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard let view = subviews.first else { return .zero }
        var parts: [String] = []
        for height in [nil, 0, 4, 14, 22, 36, 44] as [CGFloat?] {
            let size = view.sizeThatFits(ProposedViewSize(width: 313, height: height))
            parts.append("\(height.map { String(format: "%g", $0) } ?? "nil")->\(String(format: "%.2f", size.height))")
        }
        let spacing = view.spacing
        let toText = spacing.distance(to: ViewSpacing(), along: .vertical)
        let fromZero = ViewSpacing.zero.distance(to: spacing, along: .vertical)
        let toZero = spacing.distance(to: .zero, along: .vertical)
        MainActor.assumeIsolated {
            ProbeLog.note("\(label): \(parts.joined(separator: " ")) | spacing default \(toText) zero-above \(fromZero) zero-below \(toZero)")
        }
        return view.sizeThatFits(ProposedViewSize(width: proposal.width, height: nil))
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        subviews.first?.place(at: bounds.origin, proposal: ProposedViewSize(width: bounds.width, height: bounds.height))
    }
}

struct SizingDiagnostic: View {
    @State private var flag = true

    var body: some View {
        if #available(iOS 16.0, *) {
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    SizingProbeLayout(label: "text-single") { Text("Single") }
                    SizingProbeLayout(label: "text-two-lines") { Text("Two lines\nof text") }
                    SizingProbeLayout(label: "text-long") { Text(DemoText.longRow) }
                    SizingProbeLayout(label: "text-single-padded-20") { Text("Single").padding(.vertical, 20) }
                    SizingProbeLayout(label: "text-two-lines-padded-20") { Text("Two lines\nof text").padding(.vertical, 20) }
                    SizingProbeLayout(label: "color") { Color.green }
                    SizingProbeLayout(label: "color-50") { Color.green.frame(height: 50) }
                    SizingProbeLayout(label: "toggle") { Toggle("Toggle", isOn: $flag) }
                    SizingProbeLayout(label: "text-frame-80") { Text("Tall").frame(height: 80) }
                    SizingProbeLayout(label: "title-subtitle") { TitleSubtitleRow() }
                    SizingProbeLayout(label: "label") { Label("Wi-Fi", systemImage: "wifi") }
                    SizingProbeLayout(label: "image") { Image(systemName: "star.fill") }
                }
            }
        } else {
            Text("iOS 16 or later")
        }
    }
}
