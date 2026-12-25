// ZTronLists
//
// Pure-SwiftUI list containers for ZombieTron. First component: `ZTronList`, a reproduction of SwiftUI's `List`
// (plain, inset, grouped, inset grouped and sidebar styles) measured against the native one on iPhone and iPad, whose
// rows can be loaded lazily (SwiftUI's own strategy) or all at once, and whose width and height are published.
//
// Isolation rules (enforced by Scripts/check-bans.sh): no UIKit, no Combine, no ObservableObject family, no classes,
// no reflection or private API. State lives in @State / @Binding / @Environment / PreferenceKey only.
