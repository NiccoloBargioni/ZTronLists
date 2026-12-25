import SwiftUI
import ZTronLists

/// The candidate: `ZTronList` with the scenario's style and content, written statement for statement like
/// `NativeHarness`.
struct ZTronHarness: View {
    let scenario: Scenario
    @State private var airplane = true
    @State private var second = true
    @State private var taps = 0
    @State private var edits = 0
    @State private var size = CGSize.zero
    @State private var contentSize = CGSize.zero

    var body: some View {
        ScrollViewReader { proxy in
            hosted
                .ztronListStyle(style)
                .ztronListLazyLoading(scenario.lazy)
                .ztronListSize($size)
                .ztronListContentSize($contentSize)
                .overlay(alignment: .bottom) { badge }
                .onAppear { jump(proxy) }
        }
    }

    @ViewBuilder
    private var badge: some View {
        if scenario.sizeBadge {
            Text(verbatim: "size \(Int(size.width))x\(Int(size.height)) content \(Int(contentSize.width))x\(Int(contentSize.height))")
                .font(.caption.monospacedDigit())
                .padding(6)
                .background(Color.yellow)
                .accessibilityIdentifier("size-badge")
        }
    }

    private func jump(_ proxy: ScrollViewProxy) {
        guard let target = scenario.scrollTo else { return }
        Task { @MainActor in
            try? await Task.sleep(nanoseconds: UInt64(max(scenario.dumpDelay / 2, 0) * 1_000_000_000))
            ProbeLog.mark("scrollTo \(target)")
            proxy.scrollTo(target, anchor: .top)
        }
    }

    private var style: ZTronListStyle {
        switch scenario.style {
        case .automatic: return .automatic
        case .plain: return .plain
        case .inset: return .inset
        case .grouped: return .grouped
        case .insetGrouped: return .insetGrouped
        case .sidebar: return .sidebar
        }
    }

    @ViewBuilder
    private var hosted: some View {
        if scenario.embedded {
            ScrollView {
                Text("Above the list").padding()
                list.ztronListScrollContainer(.none)
                Text("Below the list").padding()
            }
        } else {
            list
        }
    }

    @ViewBuilder
    private var list: some View {
        switch scenario.content {
        case .basic:
            ZTronList {
                Text(DemoText.basic[0])
                Text(DemoText.basic[1])
                Text(DemoText.basic[2])
                Text(DemoText.basic[3])
                Text(DemoText.basic[4])
            }
        case .sections:
            ZTronList {
                ZTronSection("Fruits") {
                    ZTronForEach(DemoText.fruits, id: \.self) { Text($0) }
                }
                ZTronSection {
                    ZTronForEach(DemoText.vegetables, id: \.self) { Text($0) }
                } header: {
                    Text("Vegetables")
                } footer: {
                    Text(DemoText.vegetablesFooter)
                }
                ZTronSection {
                    Text("Solo")
                }
                Text("Loose A")
                Text("Loose B")
                ZTronSection {
                    Text("Milk")
                } footer: {
                    Text("Footer only")
                }
            }
        case .long:
            ZTronList(0..<scenario.rows, id: \.self) { index in
                Text("Row \(index)")
            }
        case .pinned:
            // Four headed sections of twelve rows, to look at headers and rows after a jump (`-ZTScrollTo 17`).
            ZTronList {
                ZTronForEach(0..<4, id: \.self) { section in
                    ZTronSection {
                        ZTronForEach(0..<12, id: \.self) { row in
                            Text("Row \(section * 12 + row)").id(section * 12 + row)
                        }
                    } header: {
                        Text("Section \(section)")
                    } footer: {
                        Text("Footer \(section)")
                    }
                }
            }
        case .symbols:
            ZTronList {
                ZTronForEach(DemoSymbols.names, id: \.self) { name in
                    Label(name, systemImage: name)
                }
            }
        case .manual:
            ZTronList {
                ZTronForEach(DemoSymbols.names, id: \.self) { name in
                    ManualLabelRow(name: name)
                }
            }
        case .ties:
            ZTronList {
                ZTronForEach(0..<17, id: \.self) { index in
                    TieRow(index: index)
                }
            }
        case .nested:
            ZTronList {
                ZTronForEach(0..<8, id: \.self) { index in
                    TieRow(index: index * 2, shorterBy: 1)
                }
                ZTronForEach(0..<8, id: \.self) { index in
                    TieRow(index: index * 2, shorterBy: 5)
                }
            }
        case .tall:
            ZTronList {
                ZTronForEach(0..<TallRow.cases.count, id: \.self) { index in
                    TallRow(index: index)
                }
            }
        case .picker:
            ZTronList {
                Text("Before")
                PickerRow(recipe: true)
                Text("After")
            }
        case .controls:
            ZTronList {
                ZTronForEach(0..<ControlRow.count, id: \.self) { index in
                    ControlRow(index: index)
                }
            }
        case .steps:
            ZTronList {
                ZTronForEach(0..<StepRow.heights.count, id: \.self) { index in
                    StepRow(index: index)
                }
            }
        case .labels:
            ZTronList {
                ZTronSection("Network") {
                    Label("Wi-Fi", systemImage: "wifi")
                    Label("Bluetooth", systemImage: "dot.radiowaves.left.and.right")
                    CarrierRow()
                    Toggle("Airplane Mode", isOn: $airplane)
                    Label(DemoText.longRow, systemImage: "star")
                }
                ZTronSection("Text") {
                    Text(DemoText.longRow)
                    TitleSubtitleRow()
                    Button("Action") {}
                    Image(systemName: "star.fill")
                }
            }
        case .buttons:
            ZTronList {
                ZTronSection("Buttons") {
                    Button("Action") {}
                    Button("Highlighted") {}.ztronListRowHighlighted(true)
                    Button("Delete", role: .destructive) {}
                    Button("Disabled") {}.disabled(true)
                    Button {} label: { Label("Add", systemImage: "plus") }
                    HStack { Text("Title"); Spacer(); Button("Edit") {} }
                    Button {} label: { TitleSubtitleRow() }
                }
                ZTronSection("Labels") {
                    Label("Add", systemImage: "plus")
                    Button {} label: { Label("Wi-Fi", systemImage: "wifi") }
                    Label("Star", systemImage: "star")
                    Button {} label: { Label("Star", systemImage: "star") }
                }
            }
        case .interactive:
            ZTronList {
                ZTronSection("Interactive") {
                    Button("Increment") { taps += 1 }
                    Text("Neighbour")
                    HStack { Text("Inline"); Spacer(); Button("Edit") { edits += 1 } }
                    Toggle("Switch", isOn: $airplane)
                    HStack {
                        Button("Beside") { taps += 100 }
                        Spacer()
                        Toggle("Second", isOn: $second).labelsHidden().accessibilityIdentifier("second-switch")
                    }
                    HStack {
                        Button("One") { taps += 1000 }
                        Spacer()
                        Button("Two") { taps += 10000 }
                    }
                }
            }
            .overlay(alignment: .bottom) {
                VStack(spacing: 4) {
                    Text(verbatim: "second \(second ? "on" : "off")")
                        .font(.caption.monospacedDigit())
                        .padding(6)
                        .background(Color.yellow)
                        .accessibilityIdentifier("second")
                    Text(verbatim: "taps \(taps) edits \(edits) switch \(airplane ? "on" : "off")")
                        .font(.caption.monospacedDigit())
                        .padding(6)
                        .background(Color.yellow)
                        .accessibilityIdentifier("counter")
                }
            }
        case .custom:
            ZTronList {
                ZTronSection("Backgrounds") {
                    Text("Red").ztronListRowBackground(Color.red)
                    Text("Clear").ztronListRowBackground(Color.clear)
                    Text("Default")
                }
                ZTronSection("Insets") {
                    Text("Zero insets").ztronListRowInsets(EdgeInsets())
                    Text("Big insets").ztronListRowInsets(EdgeInsets(top: 20, leading: 40, bottom: 20, trailing: 40))
                }
                ZTronSection("Separators") {
                    Text("Hidden").ztronListRowSeparator(.hidden)
                    Text("Tinted").ztronListRowSeparatorTint(.red)
                    Text("Plain")
                }
            }
        case .edge:
            ZTronList {
                ZTronSection("Separator edge") {
                    HStack { Image(systemName: "star"); Text("Icon then text") }
                    Color.blue.frame(width: 30, height: 20)
                    Image(systemName: "star.fill")
                    CarrierRow()
                    Text("Last")
                }
                ZTronSection("Insets") {
                    Text(DemoText.longRow).ztronListRowInsets(EdgeInsets())
                    Text(DemoText.longRow).ztronListRowInsets(EdgeInsets(top: 20, leading: 40, bottom: 20, trailing: 40))
                    Text("Asymmetric").ztronListRowInsets(EdgeInsets(top: 30, leading: 20, bottom: 0, trailing: 20))
                    Color.green
                    Text("Tall").frame(height: 80)
                }
            }
        case .insets:
            ZTronList {
                ZTronSection("Custom insets") {
                    Text("Single 20").ztronListRowInsets(EdgeInsets(top: 20, leading: 20, bottom: 20, trailing: 20))
                    Text("Single 40").ztronListRowInsets(EdgeInsets(top: 40, leading: 20, bottom: 40, trailing: 20))
                    Color.green.ztronListRowInsets(EdgeInsets(top: 20, leading: 20, bottom: 20, trailing: 20))
                    Color.green.frame(height: 30).ztronListRowInsets(EdgeInsets(top: 20, leading: 20, bottom: 20, trailing: 20))
                    Text("Framed 30").frame(height: 30).ztronListRowInsets(EdgeInsets(top: 20, leading: 20, bottom: 20, trailing: 20))
                    TitleSubtitleRow().ztronListRowInsets(EdgeInsets(top: 20, leading: 20, bottom: 20, trailing: 20))
                    HStack { Text("Left"); Text("Right") }.ztronListRowInsets(EdgeInsets(top: 20, leading: 20, bottom: 20, trailing: 20))
                    Toggle("Toggle zero", isOn: $airplane).ztronListRowInsets(EdgeInsets())
                    Text("Top 8").ztronListRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                }
                ZTronSection("Default insets") {
                    Text("Single")
                    Color.green
                    Color.green.frame(height: 50)
                    Toggle("Toggle", isOn: $airplane)
                    Text("Tall").frame(height: 80)
                    Image(systemName: "star").font(.largeTitle)
                    HStack { Color.red.frame(width: 20, height: 60); Text("Mixed") }
                    VStack(alignment: .leading) { Color.red.frame(width: 60, height: 30); Text("Below") }
                }
            }
        case .diag:
            SizingDiagnostic()
        case .probe:
            ZTronList(0..<scenario.rows, id: \.self) { index in
                ProbeRow(index: index)
            }
        }
    }
}
