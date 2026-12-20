// SPDX-License-Identifier: GPL-2.0-or-later

import Foundation

/// Host-side startup messages shown in the serial console before the guest
/// produces output, and whenever a start is refused. The console replays the
/// buffer when it is created, so nothing logged before the view exists is lost.
final class SystemLog {
    static let shared = SystemLog()
    static let didAppend = Notification.Name("KernariumSystemLogDidAppend")

    private(set) var text = ""

    func append(_ line: String) {
        let normalized = line.hasSuffix("\n") ? line : line + "\n"
        text += normalized
        NotificationCenter.default.post(
            name: Self.didAppend,
            object: nil,
            userInfo: ["text": normalized]
        )
    }
}