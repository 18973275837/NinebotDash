// Copyright (c) 2026 Fancy (zyfzsi) <https://github.com/zyfzsi/NinebotDash>
// SPDX-License-Identifier: GPL-3.0-only
// Licensed under the GNU General Public License v3.0 with additional terms under Section 7 (see NOTICE).

#if os(iOS)
import Darwin
import SwiftUI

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
                .preferredColorScheme(.dark)
        }
    }
}
#endif
