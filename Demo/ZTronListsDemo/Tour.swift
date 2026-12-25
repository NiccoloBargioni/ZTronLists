import SwiftUI
import UIKit

/// Demo-only instrument (`-ZTTour 1`): renders every scenario in turn inside one launch and writes, for each, the
/// view-hierarchy dump and a PNG of the window to `Documents/tour/<orientation>-<scheme>/<engine>-<style>-<content>`.
///
/// Relaunching the app per scenario and asking the simulator for screenshots costs most of a minute each on a busy
/// machine; a tour covers both engines, every style, content, appearance and orientation in a few minutes.
/// `-ZTTourStyles "plain inset"`, `-ZTTourContents "basic edge"`, `-ZTTourSchemes "light"`,
/// `-ZTTourOrientations "portrait"` and `-ZTTourEngines "native"` restrict it; `-ZTTourSettle 1.2` sets the wait.
@MainActor
final class Tour: ObservableObject {
    @Published var scenario: Scenario
    @Published var step = 0
    let enabled: Bool
    private let base: Scenario

    init(base: Scenario, defaults: UserDefaults = .standard) {
        self.base = base
        self.scenario = base
        self.enabled = defaults.bool(forKey: "ZTTour")
    }

    private func list(_ key: String, _ fallback: [String]) -> [String] {
        guard let value = UserDefaults.standard.string(forKey: key) else { return fallback }
        return value.split(separator: " ").map(String.init)
    }

    func run() async {
        let root = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("tour")
        try? FileManager.default.removeItem(at: root)
        let styles = list("ZTTourStyles", ["plain", "inset", "grouped", "insetGrouped", "sidebar"]).compactMap(Scenario.Style.init(rawValue:))
        let contents = list("ZTTourContents", ["basic", "sections", "pinned", "long", "labels", "symbols", "manual", "buttons", "custom", "edge", "insets", "ties", "nested", "tall", "steps", "controls"]).compactMap(Scenario.Content.init(rawValue:))
        let engines = list("ZTTourEngines", ["native", "ztron"]).compactMap(Scenario.Engine.init(rawValue:))
        // `-ZTScrollBy 300`: before each snapshot, scroll the list that many points down from its top.
        let scrollBy = UserDefaults.standard.object(forKey: "ZTScrollBy") == nil ? nil : Optional(CGFloat(UserDefaults.standard.double(forKey: "ZTScrollBy")))
        let schemes = list("ZTTourSchemes", ["light", "dark"])
        let orientations = list("ZTTourOrientations", ["portrait", "landscape"])
        let settle = UserDefaults.standard.object(forKey: "ZTTourSettle") != nil ? UserDefaults.standard.double(forKey: "ZTTourSettle") : 1.0
        for orientation in orientations {
            await rotate(landscape: orientation == "landscape")
            for scheme in schemes {
                let folder = root.appendingPathComponent("\(orientation)-\(scheme)")
                try? FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
                for style in styles {
                    for content in contents {
                        for engine in engines {
                            var next = base
                            next.engine = engine
                            next.style = style
                            next.content = content
                            next.scheme = scheme == "dark" ? .dark : .light
                            scenario = next
                            step += 1
                            try? await Task.sleep(nanoseconds: UInt64(settle * 1_000_000_000))
                            if content == .buttons, engine == .native {
                                // The reference for a pressed row: UIKit's own highlighted state on the second cell.
                                HierarchyDump.highlightCell(at: 2)
                                try? await Task.sleep(nanoseconds: 400_000_000)
                            }
                            if let points = scrollBy {
                                HierarchyDump.scroll(by: points)
                                try? await Task.sleep(nanoseconds: UInt64(settle * 1_000_000_000))
                            }
                            let name = "\(engine.rawValue)-\(style.rawValue)-\(content.rawValue)"
                            HierarchyDump.run(to: folder.appendingPathComponent(name + ".txt"))
                            snapshot(to: folder.appendingPathComponent(name + ".png"))
                        }
                    }
                }
            }
        }
        await rotate(landscape: false)
        try? "done\n".write(to: root.appendingPathComponent("done"), atomically: true, encoding: .utf8)
    }

    private func rotate(landscape: Bool) async {
        guard let scene = HierarchyDump.keyWindow?.windowScene else { return }
        if #available(iOS 16.0, *) {
            scene.requestGeometryUpdate(.iOS(interfaceOrientations: landscape ? .landscapeRight : .portrait))
        } else {
            UIDevice.current.setValue((landscape ? UIInterfaceOrientation.landscapeRight : .portrait).rawValue, forKey: "orientation")
        }
        try? await Task.sleep(nanoseconds: 2_000_000_000)
    }

    private func snapshot(to url: URL) {
        guard let window = HierarchyDump.keyWindow else { return }
        let renderer = UIGraphicsImageRenderer(bounds: window.bounds)
        let image = renderer.image { _ in
            window.drawHierarchy(in: window.bounds, afterScreenUpdates: true)
        }
        try? image.pngData()?.write(to: url)
    }
}
