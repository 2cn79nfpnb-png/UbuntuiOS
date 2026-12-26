// swift-tools-version: 6.0
// SPDX-License-Identifier: GPL-2.0-or-later
// xtool / SwiftPM adaptor for UbuntuiOS (Kernarium app target).
// The Xcode project remains the source of truth; tools/xtool/build-ipa.sh
// stages the two source folders into one Swift target and repacks the result.

import PackageDescription

let packageDir = Context.packageDirectory

let package = Package(
    name: "UbuntuiOS",
    platforms: [.iOS("26.0")],
    products: [
        .library(name: "Kernarium", targets: ["KernariumApp"]),
    ],
    dependencies: [
        .package(path: "tools/xtool/Vendor/Core"),
        .package(url: "https://github.com/Lakr233/libghostty-spm", exact: "1.6.20260922"),
    ],
    targets: [
        .target(
            name: "KernariumRuntimeLoader",
            path: "GuestHost/Sources",
            sources: ["KernariumRuntimeLoader.mm"],
            publicHeadersPath: "."
        ),
        .target(
            name: "KernariumApp",
            dependencies: [
                "KernariumRuntimeLoader",
                .product(name: "GuestHostCore", package: "Core"),
                .product(name: "GhosttyTerminal", package: "libghostty-spm"),
            ],
            path: "tools/xtool/Sources/KernariumApp",
            swiftSettings: [
                .unsafeFlags([
                    "-import-objc-header",
                    "\(packageDir)/Kernarium/Kernarium/Kernarium-Bridging-Header.h",
                ]),
            ]
        ),
    ],
    swiftLanguageModes: [.v5],
    cxxLanguageStandard: .cxx20
)
