// swift-tools-version: 6.0
import PackageDescription

// Strictness shared by every target (same rules as ZTronTabView): no `unsafeFlags`, so the package stays usable as a
// dependency. Warnings-as-errors is applied by CI / Scripts, not here.
let strict: [SwiftSetting] = [
    .enableUpcomingFeature("ExistentialAny"),
    .enableUpcomingFeature("MemberImportVisibility"),
    .enableUpcomingFeature("InternalImportsByDefault"),
]

let package = Package(
    name: "ZTronLists",
    platforms: [.iOS(.v15)],
    products: [
        .library(name: "ZTronLists", targets: ["ZTronLists"]),
    ],
    targets: [
        .target(name: "ZTronLists", swiftSettings: strict),
        .testTarget(name: "ZTronListsTests", dependencies: ["ZTronLists"], swiftSettings: strict),
    ],
    swiftLanguageModes: [.v6]
)
