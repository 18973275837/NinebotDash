// Copyright (c) 2026 Fancy (zyfzsi) <https://github.com/zyfzsi/NinebotDash>
// SPDX-License-Identifier: GPL-3.0-only
// Licensed under the GNU General Public License v3.0 with additional terms under Section 7 (see NOTICE).
// Modified 2026-12-03 for the proposed bike connection shortcut.

#if os(iOS)
import AppIntents
import Darwin
import SwiftUI

@available(iOS 16.0, *)
struct OpenNinebotDashIntent: AppIntent {
    static let title: LocalizedStringResource = "打开 NinebotDash"
    static let openAppWhenRun = true

    func perform() async throws -> some IntentResult {
        // Shortcuts opens the panel. The dashboard controller owns casting and reconnection.
        .result()
    }
}

@main
struct NinebotDashApp: App {
    init() {
        // Prevent sudden process termination if a dashboard/HTTP peer resets a socket mid-write.
        signal(SIGPIPE, SIG_IGN)
        UpdateNotificationManager.shared.install()
    }

    var body: some Scene {
        WindowGroup {
            ContentView()
        }
    }
}
#endif
