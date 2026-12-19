// SPDX-License-Identifier: GPL-2.0-or-later

import SwiftUI

/// Shared visual identity for the UbuntuiOS shell: Ubuntu orange and
/// aubergine, used by the settings hero card, notices and the boot splash.
enum UbuntuiOSTheme {
    static let orange = Color(red: 0.914, green: 0.329, blue: 0.125)
    static let lightOrange = Color(red: 0.957, green: 0.400, blue: 0.165)
    static let aubergine = Color(red: 0.173, green: 0.075, blue: 0.141)
    static let grape = Color(red: 0.463, green: 0.145, blue: 0.302)

    static let brandGradient = LinearGradient(
        colors: [orange, grape],
        startPoint: .topLeading,
        endPoint: .bottomTrailing
    )
}

/// A small translucent capsule naming one capability of the port.
struct FeatureChip: View {
    let systemName: String
    let title: String

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: systemName)
                .font(.caption2.weight(.semibold))
            Text(title)
                .font(.caption2.weight(.semibold))
                .lineLimit(1)
        }
        .foregroundStyle(.white)
        .padding(.horizontal, 8)
        .padding(.vertical, 5)
        .background(.white.opacity(0.18), in: Capsule())
        .overlay {
            Capsule().strokeBorder(.white.opacity(0.22), lineWidth: 0.5)
        }
    }
}

/// The banner at the top of Emulator settings.
struct SettingsHeroCard: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 14) {
                Image("BrandLogo")
                    .resizable()
                    .scaledToFit()
                    .frame(width: 62, height: 62)
                    .clipShape(
                        RoundedRectangle(cornerRadius: 15, style: .continuous)
                    )
                    .overlay {
                        RoundedRectangle(cornerRadius: 15, style: .continuous)
                            .strokeBorder(.white.opacity(0.28), lineWidth: 1)
                    }
                    .shadow(color: .black.opacity(0.28), radius: 8, y: 4)
                VStack(alignment: .leading, spacing: 3) {
                    Text("UbuntuiOS")
                        .font(.title2.weight(.bold))
                        .foregroundStyle(.white)
                    Text("Ubuntu 26.04 LTS · arm64 · on iOS")
                        .font(.footnote.weight(.medium))
                        .foregroundStyle(.white.opacity(0.86))
                }
                Spacer(minLength: 0)
            }
            HStack(spacing: 6) {
                FeatureChip(systemName: "cube.transparent", title: "3D GPU")
                FeatureChip(systemName: "bolt.fill", title: "CPU JIT")
                FeatureChip(systemName: "internaldrive", title: "ext4")
            }
        }
        .padding(18)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            RoundedRectangle(cornerRadius: 22, style: .continuous)
                .fill(UbuntuiOSTheme.brandGradient)
                .overlay {
                    RoundedRectangle(cornerRadius: 22, style: .continuous)
                        .strokeBorder(.white.opacity(0.16), lineWidth: 1)
                }
                .shadow(
                    color: UbuntuiOSTheme.orange.opacity(0.30),
                    radius: 12,
                    y: 5
                )
        }
    }
}

/// A section header with an SF Symbol, used throughout Emulator settings.
struct SettingsSectionHeader: View {
    let title: String
    let systemName: String

    var body: some View {
        Label(title, systemImage: systemName)
    }
}

/// Shown over the black guest framebuffer while the runtime is about to
/// start, so the first thing on screen is the UbuntuiOS mark rather than an
/// empty display.
struct BootSplashView: View {
    var body: some View {
        VStack(spacing: 14) {
            Image("BrandLogo")
                .resizable()
                .scaledToFit()
                .frame(width: 78, height: 78)
                .clipShape(
                    RoundedRectangle(cornerRadius: 19, style: .continuous)
                )
                .overlay {
                    RoundedRectangle(cornerRadius: 19, style: .continuous)
                        .strokeBorder(.white.opacity(0.25), lineWidth: 1)
                }
                .shadow(
                    color: UbuntuiOSTheme.lightOrange.opacity(0.40),
                    radius: 14,
                    y: 6
                )
            Text("UbuntuiOS")
                .font(.title2.weight(.bold))
            HStack(spacing: 8) {
                ProgressView()
                    .controlSize(.small)
                    .tint(UbuntuiOSTheme.lightOrange)
                Text("Starting Ubuntu 26.04…")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
            }
        }
        .padding(24)
        .glassEffect(.regular, in: .rect(cornerRadius: 26))
        .allowsHitTesting(false)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("bootSplash")
    }
}