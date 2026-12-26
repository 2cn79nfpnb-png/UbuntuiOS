// swift-tools-version: 6.0
// SPDX-License-Identifier: GPL-2.0-or-later
// Generated copy of GuestHost/Core for the xtool build: its xcstrings file is
// precompiled into .lproj/Localizable.strings by make_lproj.py because the
// Linux Darwin SDK has no xcstringstool, and test targets are omitted.
import PackageDescription

let package = Package(
    name: "GuestHostCore",
    defaultLocalization: "en",
    platforms: [.macOS("27.0"), .iOS("26.0")],
    products: [
        .library(name: "GuestHostCore", targets: ["GuestHostCore"]),
    ],
    targets: [
        .target(
            name: "GuestHostCore",
            resources: [.process("Resources")]
        ),
    ]
)
