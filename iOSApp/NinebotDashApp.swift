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
