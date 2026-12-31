// SPDX-License-Identifier: GPL-2.0-or-later

import Foundation
import SwiftUI
import UIKit

struct EmulatorSettingsView: View {
    @Environment(\.dismiss) private var dismiss
    @ObservedObject private var microphone = MicrophoneSetting.shared
    @ObservedObject private var jit = JitAcceleration.shared

    @State private var configuration: EmulatorConfiguration
    @State private var backgroundMode: BackgroundMode

    private let maximumVCPUCount: Int
    private let defaults: UserDefaults
    private let rootfsFilenames: [String]
    private let documentsDirectory: URL

    /// The most guest RAM the memory limit leaves at the chosen vCPU count.
    private var maximumGuestMemoryMiB: Int {
        configuration.maximumGuestMemoryMiB(
            vCPUCount: configuration.vCPUCount
        )
    }

    private var androidBundleSelected: Bool {
        RootfsImage.selection(
            named: configuration.rootfsFilename,
            in: documentsDirectory
        )?.flavor == .android
    }

    init(
        defaults: UserDefaults = .standard,
        physicalProcessorCount: Int = EmulatorConfiguration.physicalProcessorCount,
        documentsDirectory: URL = RootfsImage.documentsDirectory
    ) {
        let loaded = EmulatorConfiguration.load(
            defaults: defaults,
            physicalProcessorCount: physicalProcessorCount,
            documentsDirectory: documentsDirectory
        )
        self.maximumVCPUCount = EmulatorConfiguration.maximumVCPUCount(
            physicalProcessorCount: physicalProcessorCount
        )
        self.defaults = defaults
        self.documentsDirectory = documentsDirectory
        let availableRootfsFilenames = RootfsImage.availableFilenames(
            in: documentsDirectory
        )
        self.rootfsFilenames =
            availableRootfsFilenames.contains(
                loaded.rootfsFilename
            ) ? availableRootfsFilenames : [loaded.rootfsFilename] + availableRootfsFilenames
        _configuration = State(initialValue: loaded)
        let background = BackgroundSettings(defaults: defaults)
        _backgroundMode = State(
            initialValue: background.mode(forGuest: loaded.rootfsFilename)
        )
    }

    /// The window is offered only where iOS can show it; a guest that already
    /// chose it keeps showing as chosen.
    private var offeredBackgroundModes: [BackgroundMode] {
        BackgroundMode.allCases.filter {
            $0 != .pictureInPicture || $0 == backgroundMode || GuestPictureInPicture.isSupported
        }
    }

    var body: some View {
        NavigationStack {
            Form {
                Section {
                    SettingsHeroCard()
                        .listRowInsets(EdgeInsets())
                        .listRowBackground(Color.clear)
                        .listRowSeparator(.hidden)
                }
                .listSectionSpacing(12)

                Section {
                    Toggle("Retina mode (2x, GPU-friendly)", isOn: $configuration.retinaMode)
                        .accessibilityIdentifier("retinaModeToggle")

                    Text(
                        "Renders the guest at 2x instead of the display's " +
                            "native 3x and lets the display scale it up. " +
                            "Uses under half of the virtual GPU work and " +
                            "keeps a crisp 804-pixel-wide Ubuntu desktop."
                    )
                    .font(.footnote)
                    .foregroundStyle(.secondary)

                    Toggle(
                        "Automatically resize guest display",
                        isOn: $configuration.autoResizeGuest
                    )
                    .accessibilityIdentifier("autoResizeGuestToggle")

                    Text(
                        "When off, the guest keeps its resolution and is "
                            + "fitted to the view. A resolution set in the "
                            + "guest pauses automatic resizing until the " + "guest restarts."
                    )
                    .font(.footnote)
                    .foregroundStyle(.secondary)

                    Stepper(
                        "vCPUs: \(configuration.vCPUCount)",
                        value: $configuration.vCPUCount,
                        in: 1...maximumVCPUCount
                    )
                    .accessibilityIdentifier("vCPUCountStepper")
                    .onChange(of: configuration.vCPUCount) { oldCount, _ in
                        configuration.vCPUCountChanged(from: oldCount)
                    }

                    // Where no size fits (the bound is zero) the stepper has no
                    // size to offer, so it is left out.
                    if maximumGuestMemoryMiB > 0 {
                        Stepper(
                            "Guest RAM: \(configuration.guestMemoryMiB) MiB",
                            value: $configuration.guestMemoryMiB,
                            in: EmulatorConfiguration.guestMemoryRangeMiB
                                .lowerBound...maximumGuestMemoryMiB,
                            step: EmulatorConfiguration.guestMemoryStepMiB
                        )
                        .accessibilityIdentifier("guestMemoryStepper")
                    }

                    if maximumGuestMemoryMiB > 0, maximumGuestMemoryMiB < EmulatorConfiguration.guestMemoryCeilingMiB {
                        Text(
                            "With \(configuration.vCPUCount) \(configuration.vCPUCount == 1 ? "vCPU" : "vCPUs"), "
                                + "guest RAM can be at most " + "\(maximumGuestMemoryMiB) MiB. More "
                                + "vCPUs lower it."
                        )
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .accessibilityIdentifier("guestMemoryLimitNote")
                    }

                    Stepper(
                        "Overlay FS: \(configuration.overlaySizeGiB) GiB",
                        value: $configuration.overlaySizeGiB,
                        in: EmulatorConfiguration.overlaySizeRangeGiB
                    )
                    .accessibilityIdentifier("overlaySizeStepper")

                    Text("When you type, only English letters, numbers and symbols reach Linux.")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .accessibilityIdentifier("keyboardLanguageNote")
                } header: {
                    SettingsSectionHeader(title: "Hardware", systemName: "cpu")
                }

                Section {
                    HStack(alignment: .top, spacing: 10) {
                        Circle()
                            .fill(jitStatusColor)
                            .frame(width: 8, height: 8)
                            .padding(.top, 5)
                            .accessibilityHidden(true)
                        Text(jitStatusText)
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                            .accessibilityIdentifier("jitStatusText")
                    }

                    if jit.canOpenStikDebug,
                        jit.state == .off || jit.state == .waitingForDebugger {
                        Button("Turn on JIT with StikDebug") {
                            jit.turnOnWithStikDebug()
                        }
                        .disabled(jit.state == .waitingForDebugger)
                        .accessibilityIdentifier("turnOnJITButton")
                    }
                } header: {
                    SettingsSectionHeader(
                        title: "Acceleration", systemName: "bolt.fill"
                    )
                }

                // Unlike the rest of the form this applies at once, whatever
                // Save or Cancel does: turning it on is when iOS asks for
                // access (see MicrophoneSetting).
                Section {
                    Toggle(
                        "Microphone",
                        isOn: Binding(
                            get: { microphone.isOn },
                            set: { microphone.setOn($0) }
                        )
                    )
                    .accessibilityIdentifier("microphoneToggle")

                    Text(
                        MicrophoneSetting.explanation(
                            isOn: microphone.isOn,
                            access: microphone.access
                        )
                    )
                    .font(.footnote)
                    .foregroundStyle(.secondary)

                    if microphone.isOn, microphone.access == .denied {
                        Button("Open Settings") {
                            if let url = URL(
                                string: UIApplication.openSettingsURLString
                            ) {
                                UIApplication.shared.open(url)
                            }
                        }
                        .accessibilityIdentifier("microphoneOpenSettingsButton")
                    }
                } header: {
                    SettingsSectionHeader(
                        title: "Microphone", systemName: "mic.fill"
                    )
                }

                Section {
                    Picker(
                        "Root filesystem",
                        selection: $configuration.rootfsFilename
                    ) {
                        ForEach(rootfsFilenames, id: \.self) { filename in
                            Text(filename).tag(filename)
                        }
                    }
                    .accessibilityIdentifier("rootfsPicker")

                    if androidBundleSelected {
                        Stepper(
                            "Android disk: \(configuration.androidDiskSizeGiB) GiB",
                            value: $configuration.androidDiskSizeGiB,
                            in: EmulatorConfiguration.androidDiskSizeRangeGiB
                        )
                        .accessibilityIdentifier("androidDiskSizeStepper")

                        Picker(
                            "Android boot",
                            selection: $configuration.androidBootMode
                        ) {
                            ForEach(AndroidBootMode.allCases) { mode in
                                Text(mode.title).tag(mode)
                            }
                        }
                        .accessibilityIdentifier("androidBootModePicker")
                    }

                    Text(
                        "EROFS images and .\(GuestBundle.pathExtension) " + "guest bundles are loaded from Documents."
                    )
                } header: {
                    SettingsSectionHeader(
                        title: "Storage", systemName: "internaldrive"
                    )
                }

                Section {
                    Picker(
                        "When Kernarium is in the background",
                        selection: $backgroundMode
                    ) {
                        ForEach(offeredBackgroundModes) { mode in
                            Text(mode.title).tag(mode)
                        }
                    }
                    .accessibilityIdentifier("backgroundModePicker")

                    Text(backgroundMode.explanation)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                } header: {
                    SettingsSectionHeader(
                        title: "Background",
                        systemName: "circle.lefthalf.filled"
                    )
                }
                .onChange(of: configuration.rootfsFilename) { _, filename in
                    let background = BackgroundSettings(defaults: defaults)
                    backgroundMode = background.mode(forGuest: filename)
                }

                Section {
                    Text("Changes take effect the next time the app launches.")
                }
            }
            .task {
                jit.prepareIfAttached()
            }
            .navigationTitle("Emulator settings")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        dismiss()
                    }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Save") {
                        save()
                    }
                    .accessibilityIdentifier("settingsSaveButton")
                }
            }
        }
    }

    private var jitStatusColor: Color {
        switch jit.state {
        case .active:
            return .green
        case .preparing, .waitingForDebugger:
            return UbuntuiOSTheme.lightOrange
        case .failed, .needsReopen:
            return .orange
        case .off:
            return .gray
        }
    }

    private var jitStatusText: String {
        switch jit.state {
        case .off:
            return "CPU JIT is off: the guest runs on the slower gadget " +
                "engine. GPU 3D (OpenGL/GLES/Vulkan over Virtio-GPU + " +
                "KosmicKrisp) is always on. Open UbuntuiOS from StikDebug " +
                "or tap the button below to prepare the JIT."
        case .preparing:
            return "CPU JIT: preparing executable memory with the debugger…"
        case .active:
            return "CPU JIT is active: the next start runs on the JIT " +
                "engine. GPU 3D is on."
        case .needsReopen:
            return "CPU JIT was prepared for another guest RAM / vCPU " +
                "size. Reopen UbuntuiOS from StikDebug to prepare it again."
        case .failed:
            return "CPU JIT could not be prepared; this session runs on " +
                "the gadget engine. GPU 3D is on."
        case .waitingForDebugger:
            return "Waiting for StikDebug to attach to UbuntuiOS…"
        }
    }

    private func save() {
        configuration.save(defaults: defaults)
        let background = BackgroundSettings(defaults: defaults)
        background.setMode(
            backgroundMode,
            forGuest: configuration.rootfsFilename
        )
        dismiss()
    }
}
