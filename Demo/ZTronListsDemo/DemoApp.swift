import SwiftUI

@main
struct DemoApp: App {
    var body: some Scene {
        WindowGroup { RootView() }
    }
}

struct RootView: View {
    @StateObject private var tour = Tour(base: Scenario.fromLaunchArguments())

    var body: some View {
        ScenarioView(scenario: tour.scenario)
            // A tour rebuilds the whole screen for each scenario, so nothing carries over from the previous one.
            .id(tour.step)
            .task {
                if tour.enabled { await tour.run() }
            }
    }
}

struct ScenarioView: View {
    let scenario: Scenario

    var body: some View {
        hosted
            .overlay(alignment: .top) { probeBadge }
            .preferredColorScheme(scenario.scheme)
            .onAppear {
                guard scenario.dump else { return }
                HierarchyDump.schedule(after: scenario.dumpDelay)
                Task { @MainActor in
                    try? await Task.sleep(nanoseconds: UInt64(max(scenario.dumpDelay, 0) * 1_000_000_000))
                    ProbeLog.write()
                }
            }
    }

    /// What the probe rows recorded, refreshed twice a second, for the UI tests to read.
    @ViewBuilder
    private var probeBadge: some View {
        if scenario.probeBadge {
            TimelineView(.periodic(from: Date(), by: 0.5)) { _ in
                Text(verbatim: "built \(ProbeLog.distinct("body")) shown \(ProbeLog.distinct("appear"))")
                    .font(.caption.monospacedDigit())
                    .padding(6)
                    .background(Color.yellow)
                    .accessibilityIdentifier("probe-badge")
            }
        }
    }

    @ViewBuilder
    private var hosted: some View {
        if scenario.nav {
            NavigationView { engine.navigationTitle("Lists") }.navigationViewStyle(.stack)
        } else {
            engine
        }
    }

    @ViewBuilder
    private var engine: some View {
        if let width = scenario.width {
            framed.frame(width: width)
        } else {
            framed
        }
    }

    @ViewBuilder
    private var framed: some View {
        switch scenario.engine {
        case .native: NativeHarness(scenario: scenario)
        case .ztron: ZTronHarness(scenario: scenario)
        case .lab: RoundingLab(scenario: scenario)
        }
    }
}
