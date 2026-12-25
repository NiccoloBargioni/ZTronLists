import Foundation

/// Demo-only instrument: the order in which rows are built, evaluated, shown and removed, written to
/// Documents/probe.txt, so the loading strategy of the native list and of `ZTronList` can be compared row by row.
@MainActor
enum ProbeLog {
    private static var events: [String] = []
    private static var marks = 0

    static func record(_ kind: String, _ index: Int) {
        events.append("\(kind) \(index)")
    }

    /// How many different rows recorded `kind` so far.
    static func distinct(_ kind: String) -> Int {
        Set(events.filter { $0.hasPrefix(kind + " ") }).count
    }

    /// A free-form line (the sizing diagnostic).
    static func note(_ text: String) {
        if !events.contains(text) { events.append(text) }
    }

    /// Separates the phases of a run (launch, after a jump, ...).
    static func mark(_ label: String) {
        marks += 1
        events.append("--- \(label)")
    }

    static func write() {
        let url = FileManager.default.urls(for: .documentDirectory, in: .userDomainMask)[0].appendingPathComponent("probe.txt")
        try? (events.joined(separator: "\n") + "\n").write(to: url, atomically: true, encoding: .utf8)
    }
}
