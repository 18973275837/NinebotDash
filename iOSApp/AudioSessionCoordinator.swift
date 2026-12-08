// Copyright (c) 2026 Fancy (zyfzsi) <https://github.com/zyfzsi/NinebotDash>
// SPDX-License-Identifier: GPL-3.0-only
// Licensed under the GNU General Public License v3.0 with additional terms under Section 7 (see NOTICE).
// Voice architecture ported from Mostiiima/NinebotDash-VoiceiOS (GPL-3.0).

import AVFoundation
import Foundation

#if canImport(NinebotDashCore)
import NinebotDashCore
#endif

/// The single entry point for every `AVAudioSession` mutation triggered by voice guidance.
///
/// Key iOS gotcha: `.duckOthers` is only reliably released by RE-ISSUING `setCategory` WITHOUT
/// the `.duckOthers` option. Calling `setActive(false)` alone frequently leaves the rider's music
/// ducked. This coordinator applies that pattern on every speech start/stop.
final class AudioSessionCoordinator {
    static let shared = AudioSessionCoordinator()

    /// Diagnostic sink; never carries audio content.
    var onLog: ((String) -> Void)?

    /// Probe installed by the dashboard controller: returns whether `BackgroundKeepAlive` is
    /// currently playing its sub-audible keep-alive tone. While keep-alive owns the session we
    /// must NOT call `setActive(false)` at the end of a line — that would deactivate the whole
    /// session and kill lock-screen/background screen-cast keep-alive. We only re-issue
    /// `setCategory` without `.duckOthers` to un-duck the rider's music and keep the session up.
    var isKeepAliveRunning: () -> Bool = { false }

    private let lock = NSLock()
    private let queue = DispatchQueue(label: "NinebotDash.audio.session", qos: .userInitiated)
    private var speechWanted = false
    private var speechRestoreWork: DispatchWorkItem?
    /// Last successfully applied `speechWanted`, used to suppress redundant syscalls.
    private var appliedSpeech: Bool?

    private init() {}

    /// Called immediately before and after speaking.
    ///
    /// Deactivation is delayed (300 ms) so back-to-back announcements do not toggle the category
    /// repeatedly — each toggle fires a route-change notification and can wedge the restore.
    func setSpeechActive(_ active: Bool) {
        if active {
            lock.lock()
            speechRestoreWork?.cancel()
            speechRestoreWork = nil
            let changed = !speechWanted
            speechWanted = true
            lock.unlock()
            guard changed else { return }
            apply(reason: "语音播报开始")
        } else {
            let work = DispatchWorkItem { [weak self] in
                guard let self else { return }
                self.lock.lock()
                self.speechRestoreWork = nil
                let changed = self.speechWanted
                self.speechWanted = false
                self.lock.unlock()
                guard changed else { return }
                self.apply(reason: "语音播报结束")
            }
            lock.lock()
            speechRestoreWork?.cancel()
            speechRestoreWork = work
            lock.unlock()
            queue.asyncAfter(deadline: .now() + 0.3, execute: work)
        }
    }

    /// Forces release (interruption .began / teardown) — no debounce.
    func forceRelease() {
        lock.lock()
        speechRestoreWork?.cancel()
        speechRestoreWork = nil
        let changed = speechWanted
        speechWanted = false
        lock.unlock()
        guard changed else { return }
        apply(reason: "语音会话强制释放")
    }

    private func apply(reason: String) {
        queue.async { [weak self] in
            self?.applyNow(reason: reason)
        }
    }

    private func applyNow(reason: String) {
        lock.lock()
        let speech = speechWanted
        let previous = appliedSpeech
        lock.unlock()

        if let previous, previous == speech { return }

        let session = AVAudioSession.sharedInstance()
        let options: AVAudioSession.CategoryOptions = speech
            ? [.mixWithOthers, .duckOthers]
            : [.mixWithOthers]

        do {
            if speech {
                try session.setCategory(.playback, mode: .default, options: options)
                try session.setActive(true)
            } else if isKeepAliveRunning() {
                // Keep-alive still owns the session: only clear `.duckOthers` to un-duck the
                // rider's music while keeping the session active so the keep-alive player keeps
                // running (this is what preserves lock-screen screen-cast).
                try session.setCategory(.playback, mode: .default, options: [.mixWithOthers])
            } else {
                // No keep-alive: fully release the session. Clearing `.duckOthers` via a fresh
                // setCategory is what reliably restores the rider's music.
                try session.setCategory(.playback, mode: .default, options: options)
                try session.setActive(false, options: .notifyOthersOnDeactivation)
            }
            lock.lock()
            appliedSpeech = speech
            lock.unlock()
        } catch {
            // Never leave a stale cache behind on failure: the next request must retry.
            lock.lock()
            appliedSpeech = nil
            lock.unlock()
            onLog?("音频会话配置失败（\(reason)）：\(error.localizedDescription)")
        }
    }
}
