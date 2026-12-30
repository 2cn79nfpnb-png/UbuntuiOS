// SPDX-License-Identifier: GPL-2.0-or-later

import Foundation
import GuestHostCore

extension GamepadGuideButtonNotice {
    /// The system Guide-button setting is an iOS 27 API; this build targets the
    /// iOS 26.5 SDK, where the setting does not exist, so there is no notice.
    static func system(scope: String? = nil, defaults: UserDefaults = .standard) -> GamepadGuideButtonNotice? {
        nil
    }
}
