package com.kevin.app

import android.net.Uri
import android.os.Bundle
import android.telecom.Connection
import android.telecom.ConnectionRequest
import android.telecom.ConnectionService
import android.telecom.DisconnectCause
import android.telecom.PhoneAccountHandle
import android.telecom.TelecomManager
import android.telecom.VideoProfile
import android.media.AudioManager
import android.content.Context
import android.content.Intent
import android.util.Log
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * Android ConnectionService for Kevin AI Call Assistant.
 *
 * Integrates with the Android Telecom framework to manage incoming and outgoing
 * calls. Provides a bridge between the native telephony stack and the Flutter
 * app via MethodChannel so Kevin's AI brain can handle calls.
 */
class CallService : ConnectionService() {

    companion object {
        private const val TAG = "KevinCallService"
        const val CHANNEL_NAME = "com.kevin.app/call"

        // Singleton reference so Flutter can interact with the active connection.
        @Volatile
        var activeConnection: KevinConnection? = null
            private set

        @Volatile
        var methodChannel: MethodChannel? = null

        /**
         * Provides a [PhoneAccountHandle] for registering with the Telecom framework.
         */
        fun getPhoneAccountHandle(context: Context): PhoneAccountHandle {
            val componentName = android.content.ComponentName(context, CallService::class.java)
            return PhoneAccountHandle(componentName, "kevin_account")
        }
    }

    // ──────────────────────────────────────────────
    // ConnectionService overrides
    // ──────────────────────────────────────────────

    override fun onCreateIncomingConnection(
        connectionManagerPhoneAccount: PhoneAccountHandle?,
        request: ConnectionRequest?
    ): Connection {
        Log.d(TAG, "onCreateIncomingConnection")

        val extras = request?.extras ?: Bundle()
        val callerNumber = request?.address?.schemeSpecificPart ?: "Unknown"
        val callerName = extras.getString("caller_name", "Unknown Caller")

        val connection = KevinConnection(this, callerNumber, callerName).apply {
            setInitializing()
            connectionCapabilities = Connection.CAPABILITY_MUTE or
                    Connection.CAPABILITY_SUPPORT_HOLD or
                    Connection.CAPABILITY_HOLD
            audioModeIsVoip = true
            setAddress(request?.address, TelecomManager.PRESENTATION_ALLOWED)
            setCallerDisplayName(callerName, TelecomManager.PRESENTATION_ALLOWED)
            setRinging()
        }

        activeConnection = connection

        // Notify Flutter of the incoming call.
        notifyFlutter("onIncomingCall", mapOf(
            "callerNumber" to callerNumber,
            "callerName" to callerName
        ))

        return connection
    }

    override fun onCreateIncomingConnectionFailed(
        connectionManagerPhoneAccount: PhoneAccountHandle?,
        request: ConnectionRequest?
    ) {
        Log.e(TAG, "onCreateIncomingConnectionFailed")
        notifyFlutter("onCallError", mapOf("error" to "Failed to create incoming connection"))
    }

    override fun onCreateOutgoingConnection(
        connectionManagerPhoneAccount: PhoneAccountHandle?,
        request: ConnectionRequest?
    ): Connection {
        Log.d(TAG, "onCreateOutgoingConnection")

        val callerNumber = request?.address?.schemeSpecificPart ?: "Unknown"

        val connection = KevinConnection(this, callerNumber, "Outgoing").apply {
            setInitializing()
            connectionCapabilities = Connection.CAPABILITY_MUTE or
                    Connection.CAPABILITY_SUPPORT_HOLD or
                    Connection.CAPABILITY_HOLD
            audioModeIsVoip = true
            setAddress(request?.address, TelecomManager.PRESENTATION_ALLOWED)
            setDialing()
        }

        activeConnection = connection
        return connection
    }

    override fun onCreateOutgoingConnectionFailed(
        connectionManagerPhoneAccount: PhoneAccountHandle?,
        request: ConnectionRequest?
    ) {
        Log.e(TAG, "onCreateOutgoingConnectionFailed")
        notifyFlutter("onCallError", mapOf("error" to "Failed to create outgoing connection"))
    }

    // ──────────────────────────────────────────────
    // Helpers
    // ──────────────────────────────────────────────

    private fun notifyFlutter(method: String, arguments: Map<String, Any?>) {
        try {
            android.os.Handler(mainLooper).post {
                methodChannel?.invokeMethod(method, arguments)
            }
        } catch (e: Exception) {
            Log.e(TAG, "Error notifying Flutter: ${e.message}", e)
        }
    }

    // ──────────────────────────────────────────────
    // KevinConnection — represents a single call
    // ──────────────────────────────────────────────

    /**
     * A single telephony connection managed by Kevin.
     *
     * Handles call lifecycle events (answer, hold, disconnect) and routes
     * audio so the AI engine can listen and speak during the call.
     */
    class KevinConnection(
        private val service: CallService,
        val callerNumber: String,
        val callerName: String
    ) : Connection() {

        companion object {
            private const val TAG = "KevinConnection"
        }

        /** Whether Kevin's AI is currently handling this call. */
        var isKevinHandling: Boolean = false
            private set

        private var callStartTime: Long = 0L

        // ── Call lifecycle ──────────────────────────

        override fun onAnswer(videoState: Int) {
            Log.d(TAG, "onAnswer videoState=$videoState")
            setActive()
            callStartTime = System.currentTimeMillis()
            configureAudioForCall()

            service.notifyFlutter("onCallAnswered", mapOf(
                "callerNumber" to callerNumber,
                "callerName" to callerName,
                "timestamp" to callStartTime
            ))
        }

        override fun onAnswer() {
            onAnswer(VideoProfile.STATE_AUDIO_ONLY)
        }

        override fun onReject() {
            Log.d(TAG, "onReject")
            setDisconnected(DisconnectCause(DisconnectCause.REJECTED))
            cleanup()

            service.notifyFlutter("onCallRejected", mapOf(
                "callerNumber" to callerNumber
            ))
            destroy()
        }

        override fun onDisconnect() {
            Log.d(TAG, "onDisconnect")
            val duration = if (callStartTime > 0)
                (System.currentTimeMillis() - callStartTime) / 1000 else 0

            setDisconnected(DisconnectCause(DisconnectCause.LOCAL))
            cleanup()

            service.notifyFlutter("onCallEnded", mapOf(
                "callerNumber" to callerNumber,
                "callerName" to callerName,
                "duration" to duration,
                "kevinHandled" to isKevinHandling
            ))
            destroy()
        }

        override fun onHold() {
            Log.d(TAG, "onHold")
            setOnHold()
            service.notifyFlutter("onCallHold", mapOf("callerNumber" to callerNumber))
        }

        override fun onUnhold() {
            Log.d(TAG, "onUnhold")
            setActive()
            service.notifyFlutter("onCallUnhold", mapOf("callerNumber" to callerNumber))
        }

        override fun onAbort() {
            Log.d(TAG, "onAbort")
            setDisconnected(DisconnectCause(DisconnectCause.CANCELED))
            cleanup()
            destroy()
        }

        // ── Kevin AI handoff ───────────────────────

        /**
         * Activates Kevin's AI to handle the call. Called when the auto-answer
         * timer expires and the user hasn't picked up.
         */
        fun activateKevin() {
            Log.d(TAG, "Kevin taking over call from $callerNumber")
            isKevinHandling = true
            configureAudioForAI()

            service.notifyFlutter("onKevinActivated", mapOf(
                "callerNumber" to callerNumber,
                "callerName" to callerName
            ))
        }

        /**
         * Deactivates Kevin and returns the call to the user.
         */
        fun deactivateKevin() {
            Log.d(TAG, "Kevin handing call back to user")
            isKevinHandling = false
            configureAudioForCall()

            service.notifyFlutter("onKevinDeactivated", mapOf(
                "callerNumber" to callerNumber
            ))
        }

        // ── Audio routing ──────────────────────────

        /**
         * Configures audio for a normal phone call (earpiece / speaker).
         */
        private fun configureAudioForCall() {
            try {
                val audioManager = service.getSystemService(Context.AUDIO_SERVICE) as AudioManager
                audioManager.mode = AudioManager.MODE_IN_COMMUNICATION
                audioManager.isSpeakerphoneOn = false
                setAudioRoute(ROUTE_EARPIECE)
                Log.d(TAG, "Audio routed for normal call")
            } catch (e: Exception) {
                Log.e(TAG, "Error configuring call audio: ${e.message}", e)
            }
        }

        /**
         * Configures audio so Kevin's AI engine (STT + TTS) can operate
         * on the call audio stream.
         */
        private fun configureAudioForAI() {
            try {
                val audioManager = service.getSystemService(Context.AUDIO_SERVICE) as AudioManager
                audioManager.mode = AudioManager.MODE_IN_COMMUNICATION
                // Route through speaker for STT/TTS processing.
                audioManager.isSpeakerphoneOn = true
                setAudioRoute(ROUTE_SPEAKER)
                Log.d(TAG, "Audio routed for AI processing")
            } catch (e: Exception) {
                Log.e(TAG, "Error configuring AI audio: ${e.message}", e)
            }
        }

        // ── Cleanup ────────────────────────────────

        private fun cleanup() {
            isKevinHandling = false
            callStartTime = 0L
            activeConnection = null

            try {
                val audioManager = service.getSystemService(Context.AUDIO_SERVICE) as AudioManager
                audioManager.mode = AudioManager.MODE_NORMAL
                audioManager.isSpeakerphoneOn = false
            } catch (e: Exception) {
                Log.e(TAG, "Error cleaning up audio: ${e.message}", e)
            }
        }
    }
}
