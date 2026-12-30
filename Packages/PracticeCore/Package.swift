// swift-tools-version: 6.4

import PackageDescription

// The package manager looks for a constant with this very name.
// swiftlint:disable:next prefixed_toplevel_constant
let package = Package(
    name: "PracticeCore",
    platforms: [.iOS(.v26)],
    products: [
        .library(name: "PracticeCore", targets: ["PracticeCore"])
    ],
    targets: [
        .target(name: "PracticeCore"),
        .testTarget(name: "PracticeCoreTests", dependencies: ["PracticeCore"])
    ],
    swiftLanguageModes: [.v6]
)

// Every target is checked as strictly as the compiler can.
for target in package.targets {
    target.swiftSettings = [
        .treatAllWarnings(as: .error),
        // The compiler leaves these groups off by default. The group PerformanceHints
        // stays off: it flags every function that returns an array.
        .treatWarning("ExplicitSendable", as: .error),
        .treatWarning("PreconcurrencyImport", as: .error),
        .treatWarning("UnrecognizedStrictLanguageFeatures", as: .error),
        .treatWarning("UseAnyAppleOSAvailability", as: .error),
        .strictMemorySafety(),
        .enableUpcomingFeature("ExistentialAny"),
        .enableUpcomingFeature("InternalImportsByDefault"),
        .enableUpcomingFeature("MemberImportVisibility"),
        .enableUpcomingFeature("InferIsolatedConformances"),
        .enableUpcomingFeature("NonisolatedNonsendingByDefault"),
        .enableUpcomingFeature("ImmutableWeakCaptures")
    ]
}
