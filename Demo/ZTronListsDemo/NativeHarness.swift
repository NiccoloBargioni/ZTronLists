import SwiftUI

/// The reference: SwiftUI's own `List` with the scenario's style and content.
struct NativeHarness: View {
    let scenario: Scenario
    @State private var airplane = true
    @State private var second = true
    @State private var taps = 0
    @State private var edits = 0

    var body: some View {
        ScrollViewReader { proxy in
            styled
                .onAppear { jump(proxy) }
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

    @ViewBuilder
    private var styled: some View {
        switch scenario.style {
        case .automatic: list
        case .plain: list.listStyle(.plain)
        case .inset: list.listStyle(.inset)
        case .grouped: list.listStyle(.grouped)
        case .insetGrouped: list.listStyle(.insetGrouped)
        case .sidebar: list.listStyle(.sidebar)
        }
    }

    @ViewBuilder
    private var list: some View {
        switch scenario.content {
        case .basic:
            List {
                Text(DemoText.basic[0])
                Text(DemoText.basic[1])
                Text(DemoText.basic[2])
                Text(DemoText.basic[3])
                Text(DemoText.basic[4])
            }
        case .sections:
            List {
                Section("Fruits") {
                    ForEach(DemoText.fruits, id: \.self) { Text($0) }
                }
                Section {
                    ForEach(DemoText.vegetables, id: \.self) { Text($0) }
                } header: {
                    Text("Vegetables")
                } footer: {
                    Text(DemoText.vegetablesFooter)
                }
                Section {
                    Text("Solo")
                }
                Text("Loose A")
                Text("Loose B")
                Section {
                    Text("Milk")
                } footer: {
                    Text("Footer only")
                }
            }
        case .long:
            List(0..<scenario.rows, id: \.self) { index in
                Text("Row \(index)")
            }
        case .pinned:
            // Four headed sections of twelve rows, to look at headers and rows after a jump (`-ZTScrollTo 17`).
            List {
                ForEach(0..<4, id: \.self) { section in
                    Section {
                        ForEach(0..<12, id: \.self) { row in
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
            List {
                ForEach(DemoSymbols.names, id: \.self) { name in
                    Label(name, systemImage: name)
                }
            }
        case .manual:
            List {
                ForEach(DemoSymbols.names, id: \.self) { name in
                    ManualLabelRow(name: name)
                }
            }
        case .ties:
            List {
                ForEach(0..<17, id: \.self) { index in
                    TieRow(index: index)
                }
            }
        case .nested:
            List {
                ForEach(0..<8, id: \.self) { index in
                    TieRow(index: index * 2, shorterBy: 1)
                }
                ForEach(0..<8, id: \.self) { index in
                    TieRow(index: index * 2, shorterBy: 5)
                }
            }
        case .tall:
            List {
                ForEach(0..<TallRow.cases.count, id: \.self) { index in
                    TallRow(index: index)
                }
            }
        case .picker:
            List {
                Text("Before")
                PickerRow(recipe: false)
                Text("After")
            }
        case .controls:
            List {
                ForEach(0..<ControlRow.count, id: \.self) { index in
                    ControlRow(index: index)
                }
            }
        case .steps:
            List {
                ForEach(0..<StepRow.heights.count, id: \.self) { index in
                    StepRow(index: index)
                }
            }
        case .labels:
            List {
                Section("Network") {
                    Label("Wi-Fi", systemImage: "wifi")
                    Label("Bluetooth", systemImage: "dot.radiowaves.left.and.right")
                    CarrierRow()
                    Toggle("Airplane Mode", isOn: $airplane)
                    Label(DemoText.longRow, systemImage: "star")
                }
                Section("Text") {
                    Text(DemoText.longRow)
                    TitleSubtitleRow()
                    Button("Action") {}
                    Image(systemName: "star.fill")
                }
            }
        case .buttons:
            List {
                Section("Buttons") {
                    Button("Action") {}
                    Button("Highlighted") {}
                    Button("Delete", role: .destructive) {}
                    Button("Disabled") {}.disabled(true)
                    Button {} label: { Label("Add", systemImage: "plus") }
                    HStack { Text("Title"); Spacer(); Button("Edit") {} }
                    Button {} label: { TitleSubtitleRow() }
                }
                Section("Labels") {
                    Label("Add", systemImage: "plus")
                    Button {} label: { Label("Wi-Fi", systemImage: "wifi") }
                    Label("Star", systemImage: "star")
                    Button {} label: { Label("Star", systemImage: "star") }
                }
            }
        case .interactive:
            List {
                Section("Interactive") {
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
            List {
                Section("Backgrounds") {
                    Text("Red").listRowBackground(Color.red)
                    Text("Clear").listRowBackground(Color.clear)
                    Text("Default")
                }
                Section("Insets") {
                    Text("Zero insets").listRowInsets(EdgeInsets())
                    Text("Big insets").listRowInsets(EdgeInsets(top: 20, leading: 40, bottom: 20, trailing: 40))
                }
                Section("Separators") {
                    Text("Hidden").listRowSeparator(.hidden)
                    Text("Tinted").listRowSeparatorTint(.red)
                    Text("Plain")
                }
            }
        case .edge:
            List {
                Section("Separator edge") {
                    HStack { Image(systemName: "star"); Text("Icon then text") }
                    Color.blue.frame(width: 30, height: 20)
                    Image(systemName: "star.fill")
                    CarrierRow()
                    Text("Last")
                }
                Section("Insets") {
                    Text(DemoText.longRow).listRowInsets(EdgeInsets())
                    Text(DemoText.longRow).listRowInsets(EdgeInsets(top: 20, leading: 40, bottom: 20, trailing: 40))
                    Text("Asymmetric").listRowInsets(EdgeInsets(top: 30, leading: 20, bottom: 0, trailing: 20))
                    Color.green
                    Text("Tall").frame(height: 80)
                }
            }
        case .insets:
            List {
                Section("Custom insets") {
                    Text("Single 20").listRowInsets(EdgeInsets(top: 20, leading: 20, bottom: 20, trailing: 20))
                    Text("Single 40").listRowInsets(EdgeInsets(top: 40, leading: 20, bottom: 40, trailing: 20))
                    Color.green.listRowInsets(EdgeInsets(top: 20, leading: 20, bottom: 20, trailing: 20))
                    Color.green.frame(height: 30).listRowInsets(EdgeInsets(top: 20, leading: 20, bottom: 20, trailing: 20))
                    Text("Framed 30").frame(height: 30).listRowInsets(EdgeInsets(top: 20, leading: 20, bottom: 20, trailing: 20))
                    TitleSubtitleRow().listRowInsets(EdgeInsets(top: 20, leading: 20, bottom: 20, trailing: 20))
                    HStack { Text("Left"); Text("Right") }.listRowInsets(EdgeInsets(top: 20, leading: 20, bottom: 20, trailing: 20))
                    Toggle("Toggle zero", isOn: $airplane).listRowInsets(EdgeInsets())
                    Text("Top 8").listRowInsets(EdgeInsets(top: 8, leading: 16, bottom: 8, trailing: 16))
                }
                Section("Default insets") {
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
            List(0..<scenario.rows, id: \.self) { index in
                ProbeRow(index: index)
            }
        }
    }
}
