// swift-tools-version: 6.4

import PackageDescription

// The package manager looks for a constant with this very name.
// swiftlint:disable:next prefixed_toplevel_constant
let package = Package(
    name: "Notation",
    platforms: [.iOS(.v26)],
    products: [
        .library(name: "Notation", targets: ["Notation"])
    ],
    targets: [
        .target(name: "Notation"),
        .testTarget(name: "NotationTests", dependencies: ["Notation"], exclude: ["Pictures"])
    ],
    swiftLanguageModes: [.v6]
)

// Every target is checked as strictly as the compiler can.
for target in package.targets {
    target.swiftSettings = [
        .treatAllWarnings(as: .error),
        .strictMemorySafety(),
        .enableUpcomingFeature("ExistentialAny"),
        .enableUpcomingFeature("InternalImportsByDefault"),
        .enableUpcomingFeature("MemberImportVisibility"),
        .enableUpcomingFeature("InferIsolatedConformances"),
        .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
        .enableUpcomingFeature("ImmutableWeakCaptures")
    ]
}
