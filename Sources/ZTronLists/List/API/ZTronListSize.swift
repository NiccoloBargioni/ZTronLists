#if os(iOS)
public import SwiftUI

/// The width and height of a `ZTronList` itself: the frame it occupies (with its own scroll view, the visible area;
/// without one, all of its rows).
///
/// Read it from any ancestor with `onPreferenceChange(ZTronListSizePreferenceKey.self)`, or bind it with
/// `ztronListSize(_:)`.
public struct ZTronListSizePreferenceKey: PreferenceKey {
    public static var defaultValue: CGSize { .zero }

    public static func reduce(value: inout CGSize, nextValue: () -> CGSize) {
        let next = nextValue()
        if next != .zero { value = next }
    }
}

/// The width and height of everything a `ZTronList` lays out: its rows, headers, footers and the space around them.
///
/// For a list that loads its rows all at once this is exact from the first layout. For a lazy list it is SwiftUI's
/// running estimate, which settles as rows are scrolled into view (a native list's content size behaves the same).
public struct ZTronListContentSizePreferenceKey: PreferenceKey {
    public static var defaultValue: CGSize { .zero }

    public static func reduce(value: inout CGSize, nextValue: () -> CGSize) {
        let next = nextValue()
        if next != .zero { value = next }
    }
}

extension View {
    /// Keeps `size` equal to the width and height of the `ZTronList` in this view.
    public func ztronListSize(_ size: Binding<CGSize>) -> some View {
        self.onPreferenceChange(ZTronListSizePreferenceKey.self) { newValue in
            if size.wrappedValue != newValue { size.wrappedValue = newValue }
        }
    }

    /// Keeps `size` equal to the width and height of the content of the `ZTronList` in this view.
    public func ztronListContentSize(_ size: Binding<CGSize>) -> some View {
        self.onPreferenceChange(ZTronListContentSizePreferenceKey.self) { newValue in
            if size.wrappedValue != newValue { size.wrappedValue = newValue }
        }
    }
}
#endif
