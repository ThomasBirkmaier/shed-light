// swift-tools-version: 6.4

import PackageDescription

// The package manager looks for a constant with this very name.
// swiftlint:disable:next prefixed_toplevel_constant
let package = Package(
    name: "AudioEngine",
    platforms: [.iOS(.v26)],
    products: [
        .library(name: "AudioEngine", targets: ["AudioEngine"])
    ],
    targets: [
        .target(
            name: "AudioCore",
            // The highest warning level of the C++ compiler; every warning is an error.
            cxxSettings: [
                .unsafeFlags([
                    "-Weverything",
                    "-Werror",
                    // Warns about every feature that C++98 lacks; the code is C++20.
                    "-Wno-c++98-compat",
                    "-Wno-c++98-compat-pedantic",
                    // Reports the gaps that the compiler leaves in a struct for alignment; they are harmless.
                    "-Wno-padded",
                    // Demands that every caller states that it does not hold a private lock.
                    "-Wno-thread-safety-negative",
                    // The build system names folders for generated sources without creating them.
                    "-Wno-missing-include-dirs",
                    // Without optimization, a debug build is too slow for the audio callback.
                    "-O2"
                ]),
                // The standard library checks every index and ends the app instead of reading foreign
                // memory. In a debug build, the build system turns this on itself.
                .define(
                    "_LIBCPP_HARDENING_MODE",
                    to: "_LIBCPP_HARDENING_MODE_EXTENSIVE",
                    .when(configuration: .release)
                )
            ]
        ),
        .target(name: "AudioEngine", dependencies: ["AudioCore"]),
        .testTarget(name: "AudioEngineTests", dependencies: ["AudioEngine"])
    ],
    swiftLanguageModes: [.v6],
    cxxLanguageStandard: .cxx20
)

// Every Swift target is checked as strictly as the compiler can.
for target in package.targets where target.name != "AudioCore" {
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
