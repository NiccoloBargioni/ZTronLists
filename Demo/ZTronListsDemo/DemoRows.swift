import SwiftUI

/// Row contents shared by both harnesses.
struct CarrierRow: View {
    var body: some View {
        HStack {
            Text("Carrier")
            Spacer()
            Text("ZTron").foregroundColor(.secondary)
        }
    }
}

struct TitleSubtitleRow: View {
    var body: some View {
        VStack(alignment: .leading) {
            Text("Title")
            Text("Subtitle").font(.subheadline).foregroundColor(.secondary)
        }
    }
}

/// A row that records when SwiftUI builds it, evaluates its body, shows it and removes it (`-ZTContent probe`).
struct ProbeRow: View {
    let index: Int

    init(index: Int) {
        self.index = index
        ProbeLog.record("init", index)
    }

    var body: some View {
        let _ = ProbeLog.record("body", index)
        Text("Row \(index)")
            .onAppear { ProbeLog.record("appear", index) }
            .onDisappear { ProbeLog.record("disappear", index) }
    }
}

/// Symbols of many heights and baselines, to check how a list row places a `Label`'s icon against its title
/// (`-ZTContent symbols`).
enum DemoSymbols {
    static let names = [
        "wifi", "dot.radiowaves.left.and.right", "plus", "minus", "star.fill", "folder", "airplane", "bell",
        "trash", "square.and.arrow.up", "gearshape", "person.crop.circle", "ellipsis", "chevron.right",
        "arrow.up.and.down", "bolt.horizontal", "textformat.size", "battery.100", "iphone", "figure.walk",
    ]
}

/// A `Label` laid out by hand the way `ZTronList` lays one out, to tell a difference in how a row places its
/// content from a difference in how the list's label style arranges icon and title (`-ZTContent manual`).
struct ManualLabelRow: View {
    let name: String

    var body: some View {
        HStack(alignment: .firstTextBaseline, spacing: 16) {
            Image(systemName: name)
                .imageScale(.large)
                .foregroundStyle(.tint)
                .frame(width: 28)
            Text(name)
        }
    }
}

/// Boxes whose height is an odd number of pixels, so that centring them in a 44 pt row puts their top exactly
/// between two pixels: which way does the row round? (`-ZTContent ties`, `-ZTContent nested`.)
struct TieRow: View {
    let index: Int
    /// 0: one box. Otherwise a second box shorter by this odd number of pixels, centred beside the first: its top
    /// is then on a whole pixel if positions are rounded once, at the leaf, and on a half if the pair is rounded
    /// first.
    var shorterBy: Int = 0

    @Environment(\.displayScale) private var displayScale

    private var pixels: Int { (displayScale >= 3 ? 61 : 41) + 2 * index }

    var body: some View {
        HStack(spacing: 4) {
            Color.blue.frame(width: 30, height: CGFloat(pixels) / displayScale)
            if shorterBy > 0 {
                Color.green.frame(width: 30, height: CGFloat(pixels - shorterBy) / displayScale)
            }
        }
    }
}

/// A box too tall for a 44 pt row beside one shorter by an odd number of pixels: the shorter one's top falls
/// exactly between two pixels, and which way it goes tells from where a row that grew rounds its content
/// (`-ZTContent tall`).
/// A box of a whole number of points, around the height at which a row starts to grow (`-ZTContent steps`).
struct StepRow: View {
    static let heights: [CGFloat] = [20, 21, 22, 23, 24, 26, 28, 30, 32, 34, 36, 37, 38, 40]

    let index: Int

    var body: some View {
        Color.blue.frame(width: 30, height: Self.heights[index])
    }
}

/// The system's controls as rows, to see which of them make a row grow (`-ZTContent controls`). `index` picks one.
struct ControlRow: View {
    static let count = 18

    let index: Int

    @State private var isOn = true
    @State private var number = 3
    @State private var level = 0.4
    @State private var choice = 1
    @State private var text = ""
    @State private var date = Date(timeIntervalSinceReferenceDate: 0)

    var body: some View {
        switch index {
        case 0: Toggle("Toggle", isOn: $isOn)
        case 1: HStack { Text("Hidden label"); Spacer(); Toggle("Hidden", isOn: $isOn).labelsHidden() }
        case 2: Stepper("Stepper", value: $number)
        case 3: Slider(value: $level)
        case 4: Picker("Picker", selection: $choice) { Text("One").tag(1); Text("Two").tag(2) }
        case 5: TextField("Field", text: $text)
        case 6: DatePicker("Date", selection: $date, displayedComponents: .date)
        case 7: HStack { Text("Box"); Spacer(); Color.blue.frame(width: 51, height: 28) }
        case 8: Button("Bordered") {}.buttonStyle(.bordered)
        case 9: Toggle("Tinted", isOn: $isOn).tint(.red)
        case 10: HStack { Image(systemName: "star"); Toggle("Nested", isOn: $isOn) }
        case 11: Toggle(isOn: $isOn) { VStack(alignment: .leading) { Text("Two"); Text("lines").font(.caption) } }
        case 12: HStack { Text("Beside"); Stepper("Nested", value: $number) }
        case 13: Toggle(DemoText.longRow, isOn: $isOn)
        default:
            if #available(iOS 16.0, *) {
                switch index {
                case 14: LabeledContent("Labeled") { Color.blue.frame(width: 51, height: 28) }
                case 15: LabeledContent("Tall") { Color.blue.frame(width: 51, height: 34) }
                case 16: LabeledContent("Short") { Color.blue.frame(width: 51, height: 20) }
                default: LabeledContent("Text", value: "Value")
                }
            } else {
                Text("Labeled")
            }
        }
    }
}

/// A `Picker` row (`-ZTContent picker`). Outside a native list the menu style draws no title, so `recipe` is what
/// the README tells a `ZTronList` to hold instead: the picker, its label hidden, as the content of a
/// `LabeledContent` with the same title.
struct PickerRow: View {
    let recipe: Bool

    @State private var choice = 1

    var body: some View {
        if recipe, #available(iOS 16.0, *) {
            LabeledContent("Picker") { self.picker.labelsHidden() }
        } else if recipe {
            HStack { Text("Picker"); Spacer(); self.picker.labelsHidden() }
        } else {
            self.picker
        }
    }

    private var picker: some View {
        Picker("Picker", selection: $choice) { Text("One").tag(1); Text("Two").tag(2) }
    }
}

struct TallRow: View {
    static let cases: [(pixels: Int, shorterBy: Int)] = [
        (110, 5), (110, 11), (110, 17), (111, 5), (111, 19), (113, 5), (113, 11), (113, 23),
        // One more than a multiple of three: at 3x a native row is one pixel taller than box and insets.
        (112, 5), (115, 11), (121, 7),
    ]

    let index: Int

    @Environment(\.displayScale) private var displayScale

    var body: some View {
        let entry = Self.cases[index]
        HStack(spacing: 4) {
            Color.blue.frame(width: 30, height: CGFloat(entry.pixels) / displayScale)
            Color.green.frame(width: 30, height: CGFloat(entry.pixels - entry.shorterBy) / displayScale)
        }
    }
}
