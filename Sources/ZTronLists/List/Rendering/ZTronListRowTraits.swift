#if os(iOS)
import SwiftUI

/// A row's custom background, sent from the row's content up to the container that draws the row.
///
/// The one place where a view is type-erased: a preference value has a single type, while the background can be
/// any view (SwiftUI's own `listRowBackground` stores an `AnyView` for the same reason). Only this decoration is
/// erased, never a row's content, so rows keep their identity.
struct ZTronListRowBackground {
    let view: AnyView

    init<Background: View>(_ view: Background) {
        self.view = AnyView(view)
    }
}

struct ZTronListRowBackgroundKey: PreferenceKey {
    static var defaultValue: ZTronListRowBackground? { nil }

    static func reduce(value: inout ZTronListRowBackground?, nextValue: () -> ZTronListRowBackground?) {
        value = value ?? nextValue()
    }
}

/// What a row says about its separators, plus where the container found the separator's ends.
struct ZTronListRowSeparatorTraits {
    var topVisibility: Visibility = .automatic
    var bottomVisibility: Visibility = .automatic
    var topTint: Color?
    var bottomTint: Color?
    /// The leading end of the separator (the row's text), resolved by the container.
    var leading: Anchor<CGPoint>?
    /// The trailing end of the separator, resolved by the container.
    var trailing: Anchor<CGPoint>?
    /// Whether the row moved the separator's leading end itself (a `Label` does, to its title). The grouped style
    /// draws the separator under the last row of a section across the whole width, except for such a row.
    var leadingIsExplicit = false

    mutating func merge(_ other: ZTronListRowSeparatorTraits) {
        if self.topVisibility == .automatic { self.topVisibility = other.topVisibility }
        if self.bottomVisibility == .automatic { self.bottomVisibility = other.bottomVisibility }
        self.topTint = self.topTint ?? other.topTint
        self.bottomTint = self.bottomTint ?? other.bottomTint
        self.leading = self.leading ?? other.leading
        self.trailing = self.trailing ?? other.trailing
        self.leadingIsExplicit = self.leadingIsExplicit || other.leadingIsExplicit
    }
}

struct ZTronListRowSeparatorKey: PreferenceKey {
    static var defaultValue: ZTronListRowSeparatorTraits { ZTronListRowSeparatorTraits() }

    static func reduce(value: inout ZTronListRowSeparatorTraits, nextValue: () -> ZTronListRowSeparatorTraits) {
        value.merge(nextValue())
    }
}

/// Whether the row holds a button drawn in the list's own style that can be run: such a row is highlighted while
/// it is pressed.
struct ZTronListRowButtonKey: PreferenceKey {
    static var defaultValue: Bool { false }

    static func reduce(value: inout Bool, nextValue: () -> Bool) {
        value = value || nextValue()
    }
}

/// Whether the row holds a `Toggle` in a style of the system's (`ZTronListToggleStyle`, before iOS 26).
struct ZTronListRowSwitchKey: PreferenceKey {
    static var defaultValue: Bool { false }

    static func reduce(value: inout Bool, nextValue: () -> Bool) {
        value = value || nextValue()
    }
}

/// Whether the row asked to be highlighted (`ztronListRowHighlighted`), as a list highlights a pressed row.
struct ZTronListRowHighlightKey: PreferenceKey {
    static var defaultValue: Bool { false }

    static func reduce(value: inout Bool, nextValue: () -> Bool) {
        value = value || nextValue()
    }
}
#endif
