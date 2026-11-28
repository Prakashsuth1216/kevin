package com.kevin.app

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.IBinder
import android.os.PowerManager
import android.util.Log
import androidx.core.app.NotificationCompat
import io.flutter.plugin.common.MethodChannel

/**
 * Foreground service that keeps the Porcupine wake-word engine running in the
 * background so Kevin can be activated by saying "Hey Kevin".
 *
 * Shows a persistent notification with Kevin's current status and manages
 * battery-optimisation safeguards to avoid being killed by the OS.
 */
class WakeWordService : Service() {

    companion object {
        private const val TAG = "KevinWakeWordService"

        const val CHANNEL_NAME = "com.kevin.app/wakeword"
        private const val NOTIFICATION_CHANNEL_ID = "kevin_wakeword_channel"
        private const val NOTIFICATION_ID = 9001
        private const val WAKELOCK_TAG = "kevin:wakeword"

        /** Actions that can be sent via Intent to control the service. */
        const val ACTION_START = "com.kevin.app.action.START_WAKEWORD"
        const val ACTION_STOP = "com.kevin.app.action.STOP_WAKEWORD"
        const val ACTION_UPDATE_SENSITIVITY = "com.kevin.app.action.UPDATE_SENSITIVITY"

        const val EXTRA_SENSITIVITY = "sensitivity"
        private const val DEFAULT_SENSITIVITY = 0.5f

        @Volatile
        var methodChannel: MethodChannel? = null

        @Volatile
        var isRunning: Boolean = false
            private set
    }

    private var wakeLock: PowerManager.WakeLock? = null
    private var sensitivity: Float = DEFAULT_SENSITIVITY

    // In a production build, this would be the actual Porcupine handle.
    // private var porcupineManager: PorcupineManager? = null

    // ──────────────────────────────────────────────
    // Service lifecycle
    // ──────────────────────────────────────────────

    override fun onCreate() {
        super.onCreate()
        Log.d(TAG, "WakeWordService created")
        createNotificationChannel()
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        when (intent?.action) {
            ACTION_STOP -> {
                Log.d(TAG, "Received STOP action")
                stopWakeWordDetection()
                stopForeground(STOP_FOREGROUND_REMOVE)
                stopSelf()
                return START_NOT_STICKY
            }

            ACTION_UPDATE_SENSITIVITY -> {
                sensitivity = intent.getFloatExtra(EXTRA_SENSITIVITY, DEFAULT_SENSITIVITY)
                Log.d(TAG, "Sensitivity updated to $sensitivity")
                restartPorcupineEngine()
                return START_STICKY
            }

            ACTION_START, null -> {
                Log.d(TAG, "Starting wake-word detection")
                sensitivity = intent?.getFloatExtra(EXTRA_SENSITIVITY, DEFAULT_SENSITIVITY)
                    ?: DEFAULT_SENSITIVITY
                startForegroundWithNotification()
                acquireWakeLock()
                startWakeWordDetection()
                return START_STICKY
            }

            else -> return START_STICKY
        }
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onDestroy() {
        Log.d(TAG, "WakeWordService destroyed")
        stopWakeWordDetection()
        releaseWakeLock()
        isRunning = false
        super.onDestroy()
    }

    // ──────────────────────────────────────────────
    // Foreground notification
    // ──────────────────────────────────────────────

    private fun startForegroundWithNotification() {
        val notification = buildNotification("Kevin is listening for wake word…")

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            startForeground(
                NOTIFICATION_ID,
                notification,
                ServiceInfo.FOREGROUND_SERVICE_TYPE_MICROPHONE
            )
        } else {
            startForeground(NOTIFICATION_ID, notification)
        }
    }

    private fun createNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                NOTIFICATION_CHANNEL_ID,
                "Kevin Wake Word",
                NotificationManager.IMPORTANCE_LOW
            ).apply {
                description = "Shows when Kevin is listening for the wake word"
                setShowBadge(false)
                lockscreenVisibility = Notification.VISIBILITY_PUBLIC
            }

            val manager = getSystemService(NotificationManager::class.java)
            manager.createNotificationChannel(channel)
        }
    }

    private fun buildNotification(contentText: String): Notification {
        val launchIntent = Intent(this, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_SINGLE_TOP
        }
        val pendingIntent = PendingIntent.getActivity(
            this, 0, launchIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val stopIntent = Intent(this, WakeWordService::class.java).apply {
            action = ACTION_STOP
        }
        val stopPendingIntent = PendingIntent.getService(
            this, 1, stopIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        return NotificationCompat.Builder(this, NOTIFICATION_CHANNEL_ID)
            .setContentTitle("Kevin AI Assistant")
            .setContentText(contentText)
            .setSmallIcon(android.R.drawable.ic_btn_speak_now)
            .setOngoing(true)
            .setContentIntent(pendingIntent)
            .addAction(
                android.R.drawable.ic_media_pause,
                "Stop Listening",
                stopPendingIntent
            )
            .setCategory(NotificationCompat.CATEGORY_SERVICE)
            .setPriority(NotificationCompat.PRIORITY_LOW)
            .build()
    }

    /**
     * Updates the notification text to reflect current status.
     */
    private fun updateNotification(text: String) {
        val notification = buildNotification(text)
        val manager = getSystemService(NotificationManager::class.java)
        manager.notify(NOTIFICATION_ID, notification)
    }

    // ──────────────────────────────────────────────
    // Wake-word (Porcupine) engine
    // ──────────────────────────────────────────────

    /**
     * Initialises and starts the Porcupine wake-word engine.
     *
     * When the keyword "Hey Kevin" is detected, it notifies Flutter so the UI
     * can respond and the AI pipeline can spin up.
     */
    private fun startWakeWordDetection() {
        if (isRunning) {
            Log.d(TAG, "Wake-word detection already running")
            return
        }

        try {
            // ── Porcupine integration ──
            // In production, initialise PorcupineManager here:
            //
            // porcupineManager = PorcupineManager.Builder()
            //     .setAccessKey(BuildConfig.PORCUPINE_ACCESS_KEY)
            //     .setKeywordPath("hey_kevin_android.ppn")
            //     .setSensitivity(sensitivity)
            //     .build(this) { keywordIndex ->
            //         onWakeWordDetected()
            //     }
            // porcupineManager?.start()

            isRunning = true
            updateNotification("Kevin is listening — say \"Hey Kevin\"")

            notifyFlutter("onWakeWordServiceStarted", mapOf(
                "sensitivity" to sensitivity.toDouble()
            ))

            Log.d(TAG, "Wake-word detection started (sensitivity=$sensitivity)")
        } catch (e: Exception) {
            Log.e(TAG, "Failed to start Porcupine: ${e.message}", e)
            isRunning = false

            notifyFlutter("onWakeWordError", mapOf(
                "error" to (e.message ?: "Unknown error starting wake word engine")
            ))
        }
    }

    /**
     * Stops the Porcupine engine and releases microphone resources.
     */
    private fun stopWakeWordDetection() {
        try {
            // porcupineManager?.stop()
            // porcupineManager?.delete()
            // porcupineManager = null

            isRunning = false
            notifyFlutter("onWakeWordServiceStopped", emptyMap())

            Log.d(TAG, "Wake-word detection stopped")
        } catch (e: Exception) {
            Log.e(TAG, "Error stopping Porcupine: ${e.message}", e)
        }
    }

    /**
     * Restarts the engine with updated sensitivity or configuration.
     */
    private fun restartPorcupineEngine() {
        stopWakeWordDetection()
        startWakeWordDetection()
    }

    /**
     * Called by the Porcupine callback when "Hey Kevin" is detected.
     */
    @Suppress("unused")
    private fun onWakeWordDetected() {
        Log.d(TAG, "Wake word detected!")
        updateNotification("Kevin activated! Listening…")

        notifyFlutter("onWakeWordDetected", mapOf(
            "timestamp" to System.currentTimeMillis()
        ))
    }

    // ──────────────────────────────────────────────
    // Battery / wake-lock management
    // ──────────────────────────────────────────────

    /**
     * Acquires a partial wake-lock so the CPU stays on for audio processing
     * even when the screen is off.
     */
    private fun acquireWakeLock() {
        if (wakeLock == null) {
            val powerManager = getSystemService(Context.POWER_SERVICE) as PowerManager
            wakeLock = powerManager.newWakeLock(
                PowerManager.PARTIAL_WAKE_LOCK,
                WAKELOCK_TAG
            ).apply {
                acquire(10 * 60 * 1000L) // 10 min timeout, re-acquired as needed
            }
            Log.d(TAG, "Wake lock acquired")
        }
    }

    /**
     * Releases the partial wake-lock.
     */
    private fun releaseWakeLock() {
        wakeLock?.let {
            if (it.isHeld) {
                it.release()
                Log.d(TAG, "Wake lock released")
            }
        }
        wakeLock = null
    }

    // ──────────────────────────────────────────────
    // Flutter communication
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
}
