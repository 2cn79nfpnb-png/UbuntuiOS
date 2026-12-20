// SPDX-License-Identifier: GPL-2.0-or-later

import Combine
import Foundation
import UIKit

/// The JIT engine's handshake with StikDebug (the `universal.js` script of the
/// debugger attached to this process), ported from Andarium's `JitDebugger`.
///
/// The runtime prepares its executable memory once per process, for one guest
/// memory size and vCPU count, before a run starts. A start whose request
/// states KERNARIUM_RUNTIME_ENGINE_JIT then runs on the JIT engine; everything
/// else stays on the gadget engine, which is what this app used to do always.
@MainActor
final class JitAcceleration: ObservableObject {
    static let shared = JitAcceleration()

    struct Shape: Equatable, Sendable {
        var memoryMiB: Int
        var vCPUCount: Int
    }

    enum State: Equatable {
        /// No debugger is attached, or a debugger that does not serve us is.
        case off
        /// StikDebug is preparing the executable memory.
        case preparing
        /// The memory is prepared for this guest: the next start uses the JIT.
        case active
        /// The memory is prepared for another memory size or vCPU count. The
        /// next start runs on gadgets until the app is opened again.
        case needsReopen
        /// The debugger did not prepare the memory; gadgets for this process.
        case failed
        /// The app asked StikDebug to attach and waits for it.
        case waitingForDebugger
    }

    /// Environment gate: "0" turns the JIT off; Debug builds need "1".
    static let servesSetting = "UBUNTUIOS_JIT_DEBUGGER"

    @Published private(set) var state: State = .off
    @Published private(set) var debuggerAttached = false

    private var flavor: UInt32?
    private var shape: Shape?
    private var preparation: Task<Void, Never>?
    private var poll: Task<Void, Never>?
    private var prepared = false
    private var failed = false
    private var waiting = false

    private init() {}

    static var isAvailable: Bool {
        #if targetEnvironment(simulator)
        return false
        #else
        return true
        #endif
    }

    private var environment: [String: String] {
        ProcessInfo.processInfo.environment
    }

    /// Release builds are launched from StikDebug, which serves the request.
    var serves: Bool {
        #if DEBUG
        return environment[Self.servesSetting] == "1"
        #else
        return environment[Self.servesSetting] != "0"
        #endif
    }

    /// The guest and flavor currently configured, as the launcher will see it.
    static func currentLaunch() -> (flavor: UInt32, shape: Shape)? {
        let configuration = EmulatorConfiguration.load()
        guard let name = RootfsImage.selectedFilename(
            configuredFilename: configuration.rootfsFilename
        ), let selection = RootfsImage.selection(named: name) else {
            return nil
        }
        return (
            selection.flavor.rawValue,
            Shape(
                memoryMiB: configuration.guestMemoryMiB,
                vCPUCount: configuration.vCPUCount
            )
        )
    }

    /// Called when the app opens, becomes active, shows settings, and at a
    /// start: an attached StikDebug is asked for the executable memory once.
    func prepareIfAttached() {
        guard let launch = Self.currentLaunch() else {
            refreshState()
            return
        }
        prepareIfAttached(flavor: launch.flavor, shape: launch.shape)
    }

    func prepareIfAttached(flavor: UInt32, shape: Shape) {
        guard Self.isAvailable, serves else {
            state = .off
            return
        }
        self.flavor = flavor
        self.shape = shape
        let attached = kernarium_runtime_loader_debugger_attached() != 0
        if debuggerAttached != attached { debuggerAttached = attached }
        if preparation != nil || prepared || failed {
            refreshState()
            return
        }
        guard attached else {
            refreshState()
            return
        }
        state = .preparing
        preparation = Task { [weak self] in
            let memory = UInt32(clamping: shape.memoryMiB)
            let vCPU = UInt32(clamping: shape.vCPUCount)
            let answer: Int32 = await Task.detached(priority: .userInitiated) {
                guard kernarium_runtime_loader_select(flavor) == 0 else {
                    return 1  // UNSUPPORTED
                }
                return kernarium_runtime_loader_prepare_jit(1, memory, vCPU)
            }.value
            guard let self else { return }
            switch answer {
            case 0, 4:  // READY / OTHER_SETTINGS: the memory is prepared
                self.prepared = true
            case 2:  // NO_DEBUGGER: the debugger left; a later attach retries
                break
            default:
                self.failed = true
            }
            self.preparation = nil
            self.refreshState()
            print("UbuntuiOS: JIT prepare answer \(answer)")
            SystemLog.shared.append("Kernarium: JIT prepare answer \(answer)")
        }
    }

    /// Waits for an in-flight preparation, if any. A debugger that accepted
    /// the attachment but never finishes the handshake must not leave the
    /// application waiting forever: after `timeoutSeconds` the preparation is
    /// abandoned and the guest boots on the gadget engine.
    @discardableResult
    func waitForPreparation(timeoutSeconds: TimeInterval = 15) async -> Bool {
        guard let work = preparation else { return true }
        let finished = await withTaskGroup(of: Bool.self) { group in
            group.addTask {
                await work.value
                return true
            }
            group.addTask {
                try? await Task.sleep(
                    nanoseconds: UInt64(timeoutSeconds * 1_000_000_000)
                )
                return false
            }
            let first = (await group.next()) ?? false
            group.cancelAll()
            return first
        }
        if !finished {
            preparation = nil
            failed = true
            refreshState()
            let message = "Kernarium: JIT preparation timed out after \(Int(timeoutSeconds))s; booting on the gadget engine"
            print(message)
            SystemLog.shared.append(message)
        }
        return finished
    }

    /// Whether a start should wait for the preparation in flight.
    func isPreparing(for shape: Shape) -> Bool {
        preparation != nil && self.shape == shape
    }

    /// The next start boots on the JIT: the memory is prepared for this guest.
    func nextStartUsesJIT(for shape: Shape) -> Bool {
        guard Self.isAvailable, serves, prepared, self.shape == shape else {
            return false
        }
        return kernarium_runtime_loader_jit_matches_prepared(
            UInt32(clamping: shape.memoryMiB),
            UInt32(clamping: shape.vCPUCount)
        ) != 0
    }

    /// "Turn on JIT": asks StikDebug to attach to this process and serve the
    /// runtime's request, then polls for up to 90 seconds for the attachment.
    func turnOnWithStikDebug() {
        guard Self.isAvailable, serves, let flavor, let shape else { return }
        guard preparation == nil, !prepared, !failed, !waiting else { return }
        guard canOpenStikDebug else { return }
        guard let url = Self.stikDebugURL(
            bundleIdentifier: Bundle.main.bundleIdentifier ?? "",
            processIdentifier: getpid()
        ) else { return }
        waiting = true
        state = .waitingForDebugger
        let requestFlavor = flavor
        let requestShape = shape
        Task { [weak self] in
            let opened = await UIApplication.shared.open(url, options: [:])
            guard let self, !opened else { return }
            if self.waiting {
                self.waiting = false
                self.refreshState()
            }
        }
        poll?.cancel()
        poll = Task { [weak self] in
            let deadline = Date().addingTimeInterval(Self.waitLimit)
            while !Task.isCancelled, Date() < deadline {
                try? await Task.sleep(for: .milliseconds(500))
                guard let self else { return }
                if kernarium_runtime_loader_debugger_attached() != 0 {
                    self.debuggerAttached = true
                    self.waiting = false
                    self.poll = nil
                    self.prepareIfAttached(
                        flavor: requestFlavor, shape: requestShape
                    )
                    return
                }
                if self.preparation != nil || self.prepared || self.failed {
                    self.poll = nil
                    return
                }
            }
            guard let self, !Task.isCancelled else { return }
            self.waiting = false
            self.poll = nil
            self.refreshState()
        }
    }

    var canOpenStikDebug: Bool {
        UIApplication.shared.canOpenURL(Self.probe)
    }

    /// StikDebug takes this process's bundle identifier and pid and brings the
    /// app back once it is attached.
    static let scheme = "stikdebug"
    static let probe = URL(string: "\(scheme)://")!
    static let script = "universal.js"
    static let waitLimit: TimeInterval = 90

    static func stikDebugURL(
        bundleIdentifier: String, processIdentifier: Int32
    ) -> URL? {
        let unreserved = CharacterSet.alphanumerics.union(
            CharacterSet(charactersIn: "-._~")
        )
        guard let identifier = bundleIdentifier.addingPercentEncoding(
            withAllowedCharacters: unreserved
        ), !identifier.isEmpty else { return nil }
        return URL(
            string: "\(scheme)://enable-jit?bundle-id=\(identifier)" +
                "&pid=\(processIdentifier)&script-name=\(script)"
        )
    }

    private func refreshState() {
        guard Self.isAvailable, serves else {
            state = .off
            return
        }
        if preparation != nil {
            state = .preparing
        } else if prepared, let shape {
            let fits = kernarium_runtime_loader_jit_matches_prepared(
                UInt32(clamping: shape.memoryMiB),
                UInt32(clamping: shape.vCPUCount)
            ) != 0
            state = fits ? .active : .needsReopen
        } else if failed {
            state = .failed
        } else if waiting {
            state = .waitingForDebugger
        } else {
            state = .off
        }
    }
}