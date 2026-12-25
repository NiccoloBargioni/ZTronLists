import SwiftUI

/// One demo configuration, read from launch arguments (`-ZTEngine native -ZTStyle plain ...`), so the same screen can
/// be rendered by SwiftUI's `List` ("native") and by `ZTronList` ("ztron") for pixel comparison.
struct Scenario {
    enum Engine: String { case native, ztron, lab }
    enum Style: String, CaseIterable { case automatic, plain, inset, grouped, insetGrouped, sidebar }
    enum Content: String, CaseIterable { case basic, sections, long, pinned, labels, symbols, manual, ties, nested, tall, steps, controls, buttons, custom, edge, insets, interactive, picker, probe, diag }

    var engine: Engine = .native
    /// `-ZTLab kind` (engine `lab`): the modifier `RoundingLab` wraps each row in.
    var lab = "none"
    var style: Style = .automatic
    var content: Content = .basic
    var scheme: ColorScheme? = nil
    /// `-ZTLazy 0` asks `ZTronList` to build every row at once (the native list is always lazy).
    var lazy: Bool = true
    /// `-ZTRows N`: row count of the `long` and `probe` contents.
    var rows: Int = 200
    /// `-ZTScrollTo N`: after half the dump delay, jump to row N (probe and long contents).
    var scrollTo: Int? = nil
    /// `-ZTEmbedded 1` (ztron only): the list does not scroll itself and sits in the demo's own `ScrollView`.
    var embedded: Bool = false
    /// `-ZTNav 1` hosts the list in a navigation view with a large title.
    var nav: Bool = false
    /// `-ZTSizeBadge 1` (ztron only) overlays the published width and height.
    var sizeBadge: Bool = false
    /// `-ZTWidth 300` frames the list (either engine) to that width, centred: does a metric follow the list's own
    /// width or the screen's?
    var width: Double? = nil
    /// `-ZTProbeBadge 1` overlays how many probe rows were built and shown so far (UI tests read it).
    var probeBadge: Bool = false
    var dump: Bool = false
    /// `-ZTDumpDelay 8` waits that long before dumping, leaving time to interact first.
    var dumpDelay: Double = 2.5

    static func fromLaunchArguments(_ defaults: UserDefaults = .standard) -> Scenario {
        var s = Scenario()
        if let v = defaults.string(forKey: "ZTEngine"), let e = Engine(rawValue: v) { s.engine = e }
        if let v = defaults.string(forKey: "ZTLab") { s.lab = v }
        if let v = defaults.string(forKey: "ZTStyle"), let e = Style(rawValue: v) { s.style = e }
        if let v = defaults.string(forKey: "ZTContent"), let e = Content(rawValue: v) { s.content = e }
        switch defaults.string(forKey: "ZTScheme") {
        case "dark": s.scheme = .dark
        case "light": s.scheme = .light
        default: break
        }
        if defaults.object(forKey: "ZTLazy") != nil { s.lazy = defaults.bool(forKey: "ZTLazy") }
        if defaults.object(forKey: "ZTRows") != nil { s.rows = max(0, defaults.integer(forKey: "ZTRows")) }
        if defaults.object(forKey: "ZTScrollTo") != nil { s.scrollTo = defaults.integer(forKey: "ZTScrollTo") }
        s.embedded = defaults.bool(forKey: "ZTEmbedded")
        s.nav = defaults.bool(forKey: "ZTNav")
        s.sizeBadge = defaults.bool(forKey: "ZTSizeBadge")
        if defaults.object(forKey: "ZTWidth") != nil { s.width = defaults.double(forKey: "ZTWidth") }
        s.probeBadge = defaults.bool(forKey: "ZTProbeBadge")
        s.dump = defaults.bool(forKey: "ZTDump")
        if defaults.object(forKey: "ZTDumpDelay") != nil { s.dumpDelay = defaults.double(forKey: "ZTDumpDelay") }
        return s
    }
}

/// The copy both harnesses render, so a wording change cannot make the two engines differ.
enum DemoText {
    static let basic = ["Alpha", "Bravo", "Charlie", "Delta", "Echo"]
    static let fruits = ["Apple", "Banana", "Cherry"]
    static let vegetables = ["Carrot", "Potato"]
    static let vegetablesFooter = "Vegetables are parts of plants that are consumed by humans or other animals as food."
    static let longRow = "A long row whose text wraps over several lines so that the row grows beyond the minimum height of the list style in use."
}
