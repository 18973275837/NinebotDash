// Copyright (c) 2026 Fancy (zyfzsi) <https://github.com/zyfzsi/NinebotDash>
// SPDX-License-Identifier: GPL-3.0-only
// Licensed under the GNU General Public License v3.0 with additional terms under Section 7 (see NOTICE).
// Voice architecture ported from Mostiiima/NinebotDash-VoiceiOS (GPL-3.0).

package com.zyfzsi.ninebotdash.service

import android.content.Context
import android.media.AudioAttributes
import android.media.AudioFocusRequest
import android.media.AudioManager
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.speech.tts.TextToSpeech
import android.speech.tts.UtteranceProgressListener
import com.zyfzsi.ninebotdash.core.navigation.NavigationHUDState
import com.zyfzsi.ninebotdash.core.navigation.NavigationStatus
import com.zyfzsi.ninebotdash.core.navigation.VoiceAnnounceDensity
import com.zyfzsi.ninebotdash.core.navigation.VoiceAnnouncement
import com.zyfzsi.ninebotdash.core.navigation.VoiceAnnouncementPlanner
import java.util.Locale
import java.util.concurrent.atomic.AtomicLong

/**
 * Speaks the turn-by-turn lines produced by [VoiceAnnouncementPlanner].
 *
 * - The planner decides *what* to say and *when*;
 * - this class owns the synthesizer, audio-focus hand-off and the settings surface.
 *
 * `onDone`/`onError` arrive asynchronously, so we simply flush the queue with
 * `QUEUE_FLUSH` and duck the music stream for the duration of each utterance.
 */
class NavigationVoiceCoach(context: Context) : TextToSpeech.OnInitListener {
    private val appContext = context.applicationContext
    private val mainHandler = Handler(Looper.getMainLooper())
    private val audioManager = appContext.getSystemService(Context.AUDIO_SERVICE) as AudioManager
    private val utteranceSeq = AtomicLong(0)

    private val tts = TextToSpeech(appContext, this)
    private var ready = false

    @Volatile
    var isEnabled: Boolean = false
        set(value) {
            field = value
            if (!value) clearQueue()
        }

    /** 0.3…1.0 relative to the media stream volume; hardware volume keys stay honored. */
    @Volatile
    var volume: Float = 0.8f
        set(value) {
            field = value.coerceIn(0.3f, 1.0f)
        }

    /** TextToSpeech speech rate (1.0 = normal). ~0.51 reads naturally at riding speed. */
    @Volatile
    var speechRate: Float = 0.51f
        set(value) {
            field = value.coerceIn(0.42f, 0.60f)
            if (ready) tts.setSpeechRate(field)
        }

    @Volatile
    var density: VoiceAnnounceDensity = VoiceAnnounceDensity.STANDARD
        set(value) {
            field = value
            planner.density = value
        }

    private val planner = VoiceAnnouncementPlanner(density)
    private var focusRequest: AudioFocusRequest? = null

    override fun onInit(status: Int) {
        if (status != TextToSpeech.SUCCESS) return
        ready = true
        tts.language = Locale.SIMPLIFIED_CHINESE
        tts.setSpeechRate(speechRate)
        tts.setOnUtteranceProgressListener(object : UtteranceProgressListener() {
            override fun onStart(utteranceId: String?) = Unit
            override fun onDone(utteranceId: String?) { mainHandler.post { abandonAudioFocus() } }
            @Deprecated("Deprecated in Java")
            override fun onError(utteranceId: String?) { mainHandler.post { abandonAudioFocus() } }
            override fun onError(utteranceId: String?, errorCode: Int) { mainHandler.post { abandonAudioFocus() } }
        })
    }

    /** Begins a voice session for a newly planned (or re-planned) route. */
    fun beginSession(destination: String, totalMeters: Double, isReroute: Boolean) {
        if (!isEnabled) return
        planner.beginRoute()
        val announcement = if (isReroute) {
            VoiceAnnouncementPlanner.rerouteSucceeded(destination)
        } else {
            VoiceAnnouncementPlanner.planningSucceeded(destination, totalMeters)
        }
        postSpeak(announcement)
    }

    fun endSession(keepSpeaking: Boolean = false) {
        planner.endRoute()
        if (!keepSpeaking) clearQueue()
    }

    /** Feeds one HUD sample; the planner decides whether anything is due. */
    fun consume(hud: NavigationHUDState) {
        if (!isEnabled) return
        // Planner also filters demo routes; double-guard cheaply.
        if (hud.isDemoRoute) return
        val announcement = planner.plan(hud, System.currentTimeMillis() / 1000.0) ?: return
        postSpeak(announcement)
    }

    /** Announces arrival, keeping the line audible even as the session ends. */
    fun announceArrival(destination: String) {
        if (!isEnabled) return
        postSpeak(VoiceAnnouncementPlanner.arrived())
    }

    /** Short preview used by the settings screen's "试听" button. */
    fun playSample() {
        if (!isEnabled) return
        postSpeak(VoiceAnnouncementPlanner.sample())
    }

    fun shutdown() {
        isEnabled = false
        mainHandler.post {
            abandonAudioFocus()
            runCatching { tts.stop() }
            runCatching { tts.shutdown() }
        }
    }

    private fun postSpeak(announcement: VoiceAnnouncement) {
        mainHandler.post {
            if (!isEnabled || !ready) return@post
            speak(announcement)
        }
    }

    private fun speak(announcement: VoiceAnnouncement) {
        if (announcement.text.isBlank()) return
        if (!requestAudioFocus()) return
        val id = "ninebot-nav-voice-${utteranceSeq.incrementAndGet()}"
        val params = Bundle().apply {
            putFloat(TextToSpeech.Engine.KEY_PARAM_VOLUME, volume)
        }
        runCatching {
            tts.setSpeechRate(speechRate)
            tts.speak(announcement.text, TextToSpeech.QUEUE_FLUSH, params, id)
        }
    }

    private fun clearQueue() {
        mainHandler.post {
            runCatching { tts.stop() }
            abandonAudioFocus()
        }
    }

    private fun requestAudioFocus(): Boolean {
        val attrs = AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_ASSISTANCE_NAVIGATION_GUIDANCE)
            .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
            .build()
        val request = AudioFocusRequest.Builder(AudioManager.AUDIOFOCUS_GAIN_TRANSIENT_MAY_DUCK)
            .setAudioAttributes(attrs)
            .setOnAudioFocusChangeListener { }
            .build()
        focusRequest = request
        return runCatching {
            audioManager.requestAudioFocus(request) == AudioManager.AUDIOFOCUS_REQUEST_GRANTED
        }.getOrDefault(false)
    }

    private fun abandonAudioFocus() {
        focusRequest?.let { request ->
            runCatching { audioManager.abandonAudioFocusRequest(request) }
        }
        focusRequest = null
    }
}
