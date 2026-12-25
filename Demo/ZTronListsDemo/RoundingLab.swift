import SwiftUI

/// Demo-only experiment (`-ZTEngine lab -ZTLab kind -ZTContent ties|nested`): rows built by hand in one SwiftUI
/// coordinate space, each wrapped in a modifier, to find out whether any of them makes SwiftUI round the positions
/// inside a row from the row's own origin, as a native list does (each of its rows is a hosting view of its own).
struct RoundingLab: View {
    let scenario: Scenario

    var body: some View {
        if scenario.lab == "metrics", #available(iOS 16.0, *) {
            // Exact sizes and baselines of every demo symbol and of its title, written to the probe log.
            VStack(alignment: .leading, spacing: 0) {
                ForEach(Array(DemoSymbols.names.enumerated()), id: \.offset) { _, name in
                    MetricsLogger(name: name) {
                        Image(systemName: name).imageScale(.large)
                        Text(name)
                    }
                }
            }
        } else if scenario.lab == "sizes", #available(iOS 16.0, *) {
            // Exact sizes of the row contents whose native row is a pixel taller than the sum of their parts.
            VStack(alignment: .leading, spacing: 0) {
                MetricsLogger(name: "below") {
                    VStack(alignment: .leading) { Color.red.frame(width: 60, height: 30); Text("Below") }
                    Text("Below")
                }
                MetricsLogger(name: "star") {
                    Image(systemName: "star").font(.largeTitle)
                    Text("Below").font(.largeTitle)
                }
                MetricsLogger(name: "spaced") {
                    VStack(alignment: .leading, spacing: 0) { Color.red.frame(width: 60, height: 30); Text("Below") }
                    VStack(alignment: .leading) { Text("Below"); Color.red.frame(width: 60, height: 30) }
                }
                MetricsLogger(name: "titles") {
                    TitleSubtitleRow()
                    Text("Subtitle").font(.subheadline)
                }
            }
        } else if scenario.lab == "controls", #available(iOS 16.0, *) {
            // What the system's controls answer to a row's proposals, outside a list and in a native list's row.
            VStack(spacing: 0) {
                VStack(alignment: .leading, spacing: 0) {
                    ForEach(0..<ControlRow.count, id: \.self) { index in
                        ProposalLogger(name: "stack \(index)") { ControlRow(index: index) }
                    }
                }
                .frame(height: 300)
                .clipped()
                List {
                    // The last ones first: a list builds only the rows it shows.
                    ForEach(Array((0..<ControlRow.count).reversed()), id: \.self) { index in
                        ProposalLogger(name: "list \(index)") { ControlRow(index: index) }
                    }
                }
            }
        } else if scenario.lab == "labeled", #available(iOS 16.0, *) {
            // Do the system's controls lay themselves out through the labeled content style of the environment?
            VStack(alignment: .leading, spacing: 0) {
                ForEach(0..<ControlRow.count, id: \.self) { index in
                    ProposalLogger(name: "styled \(index)") { ControlRow(index: index) }
                }
            }
            .labeledContentStyle(ProbeLabeledContentStyle())
        } else if scenario.lab.hasPrefix("twofor") {
            // Two `ForEach` over the same identifiers in one lazy stack: are both shown?
            ScrollViewReader { proxy in
                ScrollView {
                    LazyVStack(alignment: .leading, spacing: 0) {
                        self.pair
                    }
                }
                .task {
                    guard let target = scenario.scrollTo else { return }
                    try? await Task.sleep(nanoseconds: 1_000_000_000)
                    proxy.scrollTo(target, anchor: .top)
                }
            }
        } else {
            self.single
        }
    }

    private var count: Int { scenario.rows == 200 ? 8 : scenario.rows }

    private func labRow(_ shorterBy: Int, _ index: Int) -> some View {
        HStack {
            TieRow(index: (index % 8) * 2, shorterBy: shorterBy)
            Text("\(shorterBy)-\(index)")
        }
        .frame(height: 44)
    }

    private func block(_ shorterBy: Int, offset: Int = 0) -> some View {
        ForEach(offset..<(offset + count), id: \.self) { index in
            labRow(shorterBy, index)
        }
    }

    private struct Scoped: Hashable {
        var scope: Int
        var id: Int
    }

    private func scoped(_ shorterBy: Int, withID: Bool) -> some View {
        ForEach((0..<count).map { Scoped(scope: shorterBy, id: $0) }, id: \.self) { element in
            if withID {
                labRow(shorterBy, element.id).id(element.id)
            } else {
                labRow(shorterBy, element.id)
            }
        }
    }

    @ViewBuilder
    private var pair: some View {
        switch scenario.lab {
        case "twofor-id":
            self.block(1).id("a")
            self.block(5).id("b")
        case "twofor-group":
            Group { self.block(1) }
            Group { self.block(5) }
        case "twofor-section":
            Section { self.block(1) }
            Section { self.block(5) }
        case "twofor-inner-scoped":
            ForEach(0..<count, id: \.self) { index in labRow(1, index).id(Scoped(scope: 1, id: index)) }
            ForEach(0..<count, id: \.self) { index in labRow(5, index).id(Scoped(scope: 5, id: index)) }
        case "twofor-distinct":
            self.block(1)
            self.block(5, offset: 100)
        case "twofor-scoped":
            self.scoped(1, withID: false)
            self.scoped(5, withID: false)
        case "twofor-scoped-id":
            self.scoped(1, withID: true)
            self.scoped(5, withID: true)
        case "twofor-outer":
            ForEach([1], id: \.self) { _ in self.block(1) }
            ForEach([2], id: \.self) { _ in self.block(5) }
        case "twofor-tuple":
            TupleView((self.block(1), self.block(5)))
        default:
            self.block(1)
            self.block(5)
        }
    }

    private var single: some View {
        ScrollView {
            VStack(spacing: 0) {
                ForEach(0..<(scenario.content == .manual ? DemoSymbols.names.count : 17), id: \.self) { index in
                    wrapped(index)
                }
            }
        }
    }

    @ViewBuilder
    private func content(_ index: Int) -> some View {
        if scenario.content == .nested {
            TieRow(index: (index % 8) * 2, shorterBy: index < 8 ? 1 : 5)
        } else if scenario.content == .manual {
            ManualLabelRow(name: DemoSymbols.names[index])
        } else {
            TieRow(index: index)
        }
    }

    private func row(_ index: Int) -> some View {
        content(index)
            .frame(maxWidth: .infinity, minHeight: 44, maxHeight: 44, alignment: .leading)
            .padding(.leading, 20)
    }

    /// The row with the origin its pixels are counted from `base` points below its top: the content is centred in
    /// what is left of the 44 points, as it is in the whole row.
    private func rooted(_ index: Int, base: CGFloat) -> some View {
        content(index)
            .frame(maxWidth: .infinity, minHeight: 44 - 2 * base, maxHeight: 44 - 2 * base, alignment: .leading)
            .padding(.leading, 20)
            .transformEffect(.identity)
            .padding(.vertical, base)
    }

    @ViewBuilder
    private func wrapped(_ index: Int) -> some View {
        switch scenario.lab {
        case "chainP":
            // The content inside 11 pt of padding, the padded content centred in the 44 pt row.
            content(index)
                .padding(.vertical, 11)
                .frame(maxWidth: .infinity, minHeight: 44, maxHeight: 44, alignment: .leading)
                .padding(.leading, 20)
                .transformEffect(.identity)
        case "root0": rooted(index, base: 0)
        case "root4": rooted(index, base: 4)
        case "root8": rooted(index, base: 8)
        case "root11": rooted(index, base: 11)
        case "transform": row(index).transformEffect(.identity)
        case "translate": row(index).transformEffect(CGAffineTransform(translationX: 0, y: 0))
        case "scale": row(index).scaleEffect(1)
        case "offset": row(index).offset(x: 0, y: 0)
        case "rotation": row(index).rotationEffect(.zero)
        case "projection": row(index).projectionEffect(ProjectionTransform(CGAffineTransform.identity))
        case "compositing": row(index).compositingGroup()
        case "drawing": row(index).drawingGroup()
        case "clipped": row(index).clipped()
        case "geometryGroup":
            if #available(iOS 17.0, *) { row(index).geometryGroup() } else { row(index) }
        case "reader": GeometryReader { _ in row(index) }.frame(height: 44)
        case "scroll": ScrollView { row(index) }.frame(height: 44)
        case "space": row(index).coordinateSpace(name: "row-\(index)")
        default: row(index)
        }
    }
}

/// Says when it is used, and lays the content out with no height of its own.
@available(iOS 16.0, *)
private struct ProbeLabeledContentStyle: LabeledContentStyle {
    func makeBody(configuration: Configuration) -> some View {
        ProbeLog.note("labeled content style used")
        return HStack {
            configuration.label
            Spacer()
            configuration.content.frame(height: 0)
        }
    }
}

/// Logs what its child answers to a few proposed heights, and otherwise behaves as the child alone would.
@available(iOS 16.0, *)
private struct ProposalLogger: Layout {
    let name: String

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        guard let subview = subviews.first else { return .zero }
        let size = subview.sizeThatFits(proposal)
        let line = String(
            format: "asked %@ | w=%@ h=%@ -> %.17g x %.17g", self.name,
            proposal.width.map { String(format: "%.17g", $0) } ?? "nil",
            proposal.height.map { String(format: "%.17g", $0) } ?? "nil", size.width, size.height
        )
        Task { @MainActor in ProbeLog.note(line) }
        return size
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        guard let subview = subviews.first else { return }
        var parts: [String] = []
        for height in [nil, 0, 22, 36, 44] as [CGFloat?] {
            let size = subview.sizeThatFits(ProposedViewSize(width: bounds.width, height: height))
            parts.append(String(format: "%@=%.17g", height.map { String(format: "%g", $0) } ?? "nil", size.height))
        }
        let line = String(format: "answers %@ | placed in %.17g x %.17g | ", self.name, bounds.width, bounds.height) + parts.joined(separator: " ")
        Task { @MainActor in ProbeLog.note(line) }
        subview.place(at: bounds.origin, proposal: ProposedViewSize(bounds.size))
    }
}

/// Logs the exact size and baselines of its two children (an icon and a title) once, then lays them out in a row.
@available(iOS 16.0, *)
private struct MetricsLogger: Layout {
    let name: String

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        CGSize(width: 300, height: 30)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        var parts: [String] = []
        for (index, subview) in subviews.enumerated() {
            let d = subview.dimensions(in: .unspecified)
            parts.append(String(
                format: "%@ w=%.17g h=%.17g first=%.17g last=%.17g",
                index == 0 ? "icon" : "title", d.width, d.height, d[.firstTextBaseline], d[.lastTextBaseline]
            ))
            subview.place(at: CGPoint(x: bounds.minX + CGFloat(index) * 60, y: bounds.minY), proposal: .unspecified)
        }
        let line = "metrics \(name) | " + parts.joined(separator: " | ")
        Task { @MainActor in ProbeLog.note(line) }
    }
}
