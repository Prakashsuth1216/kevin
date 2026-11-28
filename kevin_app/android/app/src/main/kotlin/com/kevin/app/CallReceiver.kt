package com.kevin.app

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.os.CountDownTimer
import android.os.Handler
import android.os.Looper
import android.telephony.TelephonyManager
import android.util.Log
import io.flutter.plugin.common.MethodChannel

/**
 * BroadcastReceiver that listens for telephony state changes.
 *
 * Detects incoming calls (RINGING), answered calls (OFFHOOK), and ended calls
 * (IDLE). Forwards all events to the Flutter layer via [MethodChannel] and
 * manages the auto-answer countdown timer.
 */
class CallReceiver : BroadcastReceiver() {

    companion object {
        private const val TAG = "KevinCallReceiver"

        /** Default auto-answer delay in milliseconds. */
        const val DEFAULT_AUTO_ANSWER_DELAY_MS = 15_000L

        /** Tick interval for the countdown (1 second). */
        private const val TICK_INTERVAL_MS = 1_000L

        @Volatile
        var methodChannel: MethodChannel? = null

        @Volatile
        var isKevinEnabled: Boolean = true

        @Volatile
        var autoAnswerDelayMs: Long = DEFAULT_AUTO_ANSWER_DELAY_MS

        /** Phone numbers that should never be auto-answered by Kevin. */
        val vipContacts: MutableSet<String> = mutableSetOf()

        private var autoAnswerTimer: CountDownTimer? = null
        private var lastState: String = TelephonyManager.EXTRA_STATE_IDLE
        private var incomingNumber: String? = null
    }

    override fun onReceive(context: Context?, intent: Intent?) {
        if (intent?.action != TelephonyManager.ACTION_PHONE_STATE_CHANGED) return

        val state = intent.getStringExtra(TelephonyManager.EXTRA_STATE) ?: return
        val number = intent.getStringExtra(TelephonyManager.EXTRA_INCOMING_NUMBER)

        // Some devices fire duplicate events; ignore them.
        if (state == lastState && number == incomingNumber) return

        Log.d(TAG, "Phone state changed: $state | number=$number | lastState=$lastState")

        when (state) {
            TelephonyManager.EXTRA_STATE_RINGING -> handleRinging(context, number)
            TelephonyManager.EXTRA_STATE_OFFHOOK -> handleOffHook(context)
            TelephonyManager.EXTRA_STATE_IDLE -> handleIdle(context)
        }

        lastState = state
    }

    // ──────────────────────────────────────────────
    // State handlers
    // ──────────────────────────────────────────────

    /**
     * Incoming call detected — start the auto-answer countdown if Kevin is
     * enabled and the caller is not a VIP contact.
     */
    private fun handleRinging(context: Context?, number: String?) {
        incomingNumber = number ?: "Unknown"
        Log.d(TAG, "Incoming call from $incomingNumber")

        notifyFlutter("onPhoneStateChanged", mapOf(
            "state" to "RINGING",
            "number" to incomingNumber
        ))

        // Skip auto-answer for VIP contacts or when Kevin is disabled.
        if (!isKevinEnabled) {
            Log.d(TAG, "Kevin is disabled — skipping auto-answer")
            return
        }

        if (incomingNumber != null && vipContacts.contains(normalizeNumber(incomingNumber!!))) {
            Log.d(TAG, "VIP contact detected — skipping auto-answer")
            notifyFlutter("onVipContactCall", mapOf("number" to incomingNumber))
            return
        }

        startAutoAnswerTimer(context)
    }

    /**
     * Call answered (by user or by Kevin). Cancel any pending auto-answer timer.
     */
    private fun handleOffHook(context: Context?) {
        Log.d(TAG, "Call answered (OFFHOOK)")
        cancelAutoAnswerTimer()

        notifyFlutter("onPhoneStateChanged", mapOf(
            "state" to "OFFHOOK",
            "number" to (incomingNumber ?: "Unknown")
        ))
    }

    /**
     * Call ended or missed. Cancel timer and reset state.
     */
    private fun handleIdle(context: Context?) {
        Log.d(TAG, "Call ended (IDLE)")
        cancelAutoAnswerTimer()

        notifyFlutter("onPhoneStateChanged", mapOf(
            "state" to "IDLE",
            "number" to (incomingNumber ?: "Unknown")
        ))

        incomingNumber = null
    }

    // ──────────────────────────────────────────────
    // Auto-answer timer
    // ──────────────────────────────────────────────

    /**
     * Starts a countdown timer. If the user does not answer within
     * [autoAnswerDelayMs] ms, Kevin auto-answers the call.
     */
    private fun startAutoAnswerTimer(context: Context?) {
        cancelAutoAnswerTimer()

        Log.d(TAG, "Starting auto-answer timer: ${autoAnswerDelayMs}ms")

        notifyFlutter("onAutoAnswerTimerStarted", mapOf(
            "delayMs" to autoAnswerDelayMs,
            "number" to (incomingNumber ?: "Unknown")
        ))

        autoAnswerTimer = object : CountDownTimer(autoAnswerDelayMs, TICK_INTERVAL_MS) {
            override fun onTick(millisUntilFinished: Long) {
                val secondsRemaining = (millisUntilFinished / 1000).toInt()
                notifyFlutter("onAutoAnswerCountdown", mapOf(
                    "secondsRemaining" to secondsRemaining,
                    "number" to (incomingNumber ?: "Unknown")
                ))
            }

            override fun onFinish() {
                Log.d(TAG, "Auto-answer timer expired — Kevin answering call")
                triggerKevinAutoAnswer(context)
            }
        }.start()
    }

    /**
     * Cancels a running auto-answer countdown, if any.
     */
    private fun cancelAutoAnswerTimer() {
        autoAnswerTimer?.cancel()
        autoAnswerTimer = null
    }

    /**
     * Instructs the [CallService] to answer the call and activate Kevin.
     */
    private fun triggerKevinAutoAnswer(context: Context?) {
        Log.d(TAG, "Kevin auto-answering call from $incomingNumber")

        notifyFlutter("onKevinAutoAnswer", mapOf(
            "number" to (incomingNumber ?: "Unknown")
        ))

        // Answer via the active Connection, if present.
        CallService.activeConnection?.let { connection ->
            connection.onAnswer()
            connection.activateKevin()
        } ?: run {
            Log.w(TAG, "No active connection — sending auto-answer via method channel")
            notifyFlutter("onAutoAnswerRequested", mapOf(
                "number" to (incomingNumber ?: "Unknown")
            ))
        }
    }

    // ──────────────────────────────────────────────
    // Utilities
    // ──────────────────────────────────────────────

    /**
     * Posts a method-channel invocation on the main thread so it reaches the
     * Flutter engine safely.
     */
    private fun notifyFlutter(method: String, arguments: Map<String, Any?>) {
        try {
            Handler(Looper.getMainLooper()).post {
                methodChannel?.invokeMethod(method, arguments)
            }
        } catch (e: Exception) {
            Log.e(TAG, "Error notifying Flutter: ${e.message}", e)
        }
    }

    /**
     * Normalises a phone number by stripping non-digit characters so VIP
     * look-ups are consistent.
     */
    private fun normalizeNumber(number: String): String {
        return number.replace(Regex("[^0-9+]"), "")
    }
}
