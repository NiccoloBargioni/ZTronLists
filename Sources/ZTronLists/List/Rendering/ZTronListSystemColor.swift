#if os(iOS)
import SwiftUI
import UIKit

/// The package's only UIKit touchpoint: the system's dynamic colours and (below) the device's screen class.
///
/// A native list is painted with `UIColor`'s semantic colours, which change with the appearance, the contrast
/// setting and the elevation (a list in a sheet is lighter in dark mode). SwiftUI exposes the appearance and the
/// contrast but not the elevation, so fixed RGB tables could not follow a native list everywhere; resolving the
/// same colours UIKit uses does.
enum ZTronListSystemColor {
    static var separator: Color { Color(uiColor: .separator) }
    static var secondaryLabel: Color { Color(uiColor: .secondaryLabel) }
    /// The background of a row while it is pressed.
    static var highlight: Color { Color(uiColor: .systemGray4) }

    static func color(_ fill: ZTronListMetrics.Fill) -> Color {
        switch fill {
        case .clear: return Color.clear
        case .systemBackground: return Color(uiColor: .systemBackground)
        case .systemGroupedBackground: return Color(uiColor: .systemGroupedBackground)
        case .secondarySystemGroupedBackground: return Color(uiColor: .secondarySystemGroupedBackground)
        }
    }
}
/// What UIKit picks a list's margins by, which SwiftUI does not expose: the kind of device and the size of its
/// screen (not of the window or of the list: an iPhone 13 mini keeps its narrow margins in landscape, 812 pt wide).
enum ZTronListSystemDevice {
    /// Whether lists on this device have 20 pt margins rather than 16 pt: phones whose screen is wider than 375 pt.
    @MainActor static var hasWideListMargins: Bool {
        guard UIDevice.current.userInterfaceIdiom == .phone else { return false }
        let screen = UIScreen.main.bounds.size
        return min(screen.width, screen.height) > 375
    }
}
#endif
