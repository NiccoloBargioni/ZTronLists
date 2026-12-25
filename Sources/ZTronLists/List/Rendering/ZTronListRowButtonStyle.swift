#if os(iOS)
import SwiftUI

/// How a list row draws a `Button`: the label alone, in the list style's colour. It takes no touch of its own:
/// a touch on its label falls through to the row (`ZTronListRowTouch`), which runs every such button it holds, as
/// a native list does.
///
/// Applied to every row by the row container; a `buttonStyle` set inside the row still wins (and, as in a native
/// list, such a button is then touched on its own label only).
struct ZTronListRowButtonStyle: PrimitiveButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        ZTronListRowButtonLabel(configuration: configuration)
    }
}

/// Reads the environment for the style: a style's own environment properties are not reliable on iOS 15.
private struct ZTronListRowButtonLabel: View {
    let configuration: PrimitiveButtonStyleConfiguration

    @Environment(\.ztronListMetrics) private var metrics
    @Environment(\.isEnabled) private var isEnabled
    @Environment(\.ztronListRowTaps) private var taps
    @Environment(\.ztronListRowHoldsSwitch) private var rowHoldsSwitch

    var body: some View {
        self.touched
            // The row counts its taps; each one runs the button.
            .onChange(of: self.taps) { _ in
                if self.isEnabled {
                    self.configuration.trigger()
                }
            }
            .preference(key: ZTronListRowButtonKey.self, value: self.isEnabled)
    }

    @ViewBuilder
    private var touched: some View {
        if self.rowHoldsSwitch {
            // No button behind this row (`ZTronListToggleStyle`): the label answers for itself.
            self.colored
                .contentShape(Rectangle())
                .onTapGesture {
                    if self.isEnabled {
                        self.configuration.trigger()
                    }
                }
        } else {
            // The label lets the touch through to the row behind it, which shows the press over its whole width.
            self.colored.allowsHitTesting(false)
        }
    }

    @ViewBuilder
    private var colored: some View {
        let treatment = self.metrics.buttonLabel
        if treatment == .untouched {
            self.configuration.label
        } else if !self.isEnabled {
            self.configuration.label.foregroundStyle(Color.primary.opacity(self.metrics.disabledButtonOpacity))
        } else if self.configuration.role == .destructive {
            self.configuration.label.foregroundStyle(.red)
        } else if treatment == .tinted {
            self.configuration.label.foregroundStyle(.tint)
        } else {
            self.configuration.label
        }
    }
}

/// What answers a touch on a row that holds a button to run: a button behind the row's content, as large as the
/// row, highlighted while pressed. A touch reaches it wherever nothing in front has a use for it: the row's empty
/// parts, its texts and images, and the labels of its buttons (`ZTronListRowButtonStyle`).
///
/// A button is the one SwiftUI control that tells a press from the start of a scroll as a list row must. It is
/// behind the content, not around it, because a button makes one accessibility element of its label: around a row
/// it turned a text into a button and showed a switch twice (the UI tests caught both). A button's label cannot be
/// made to answer beyond its own bounds either (a larger `contentShape` is cut back to them), hence one of the
/// row's own.
struct ZTronListRowTouch: View {
    @Binding var taps: Int

    var body: some View {
        Button {
            self.taps += 1
        } label: {
            Color.clear
        }
            .buttonStyle(ZTronListRowTouchStyle())
            // The row's buttons are the elements; this one would be a second, nameless one. Hidden alone is not
            // enough: UI tests still find a hidden element inside a lazy stack.
            .accessibilityRepresentation { EmptyView() }
    }
}

private struct ZTronListRowTouchStyle: ButtonStyle {
    func makeBody(configuration: Configuration) -> some View {
        ZTronListRowHighlight(isOn: configuration.isPressed)
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .contentShape(Rectangle())
    }
}
#endif
