#if os(iOS)
import SwiftUI

/// Tells a row that it holds a `Toggle`, and otherwise leaves the toggle to the style around the list.
///
/// Before iOS 26 a SwiftUI button behind a `UISwitch`, in a scroll view, gets the touches meant for the switch:
/// on iOS 17 both answer, on iOS 18 the switch does not answer at all (measured; a stepper, a slider and a text
/// field keep their touches). A row that holds a toggle therefore gets no button of its own behind it
/// (`ZTronListRowTouch`), and its buttons answer on their own labels.
struct ZTronListToggleStyle: ToggleStyle {
    func makeBody(configuration: Configuration) -> some View {
        // The toggle of the next style out: the system's, or one set on the list.
        Toggle(configuration)
            .preference(key: ZTronListRowSwitchKey.self, value: true)
    }
}

/// Sets `ZTronListToggleStyle` on a row where a switch needs it.
struct ZTronListSwitchGuard: ViewModifier {
    func body(content: Content) -> some View {
        if #available(iOS 26.0, *) {
            content
        } else {
            content.toggleStyle(ZTronListToggleStyle())
        }
    }
}
#endif
