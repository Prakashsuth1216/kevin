package com.kevin.app

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import android.os.Bundle
import android.telecom.PhoneAccount
import android.telecom.PhoneAccountHandle
import android.telecom.TelecomManager
import android.util.Log
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * Main activity for the Kevin AI Call Assistant.
 *
 * Sets up Flutter method channels for call operations and wake-word control,
 * handles runtime permission requests, and registers the phone account with
 * the Android Telecom framework.
 */
class MainActivity : FlutterActivity() {

    companion object {
        private const val TAG = "KevinMainActivity"
        private const val CALL_CHANNEL = "com.kevin.app/call"
        private const val WAKEWORD_CHANNEL = "com.kevin.app/wakeword"
        private const val PERMISSIONS_REQUEST_CODE = 1001
    }

    private lateinit var callChannel: MethodChannel
    private lateinit var wakeWordChannel: MethodChannel

    // ──────────────────────────────────────────────
    // Flutter engine configuration
    // ──────────────────────────────────────────────

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        // ── Call channel ─────────────────────────
        callChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CALL_CHANNEL)
        callChannel.setMethodCallHandler { call, result ->
            when (call.method) {
                "answerCall" -> {
                    answerActiveCall()
                    result.success(true)
                }

                "rejectCall" -> {
                    rejectActiveCall()
                    result.success(true)
                }

                "endCall" -> {
                    endActiveCall()
                    result.success(true)
                }

                "activateKevin" -> {
                    CallService.activeConnection?.activateKevin()
                    result.success(true)
                }

                "deactivateKevin" -> {
                    CallService.activeConnection?.deactivateKevin()
                    result.success(true)
                }

                "holdCall" -> {
                    CallService.activeConnection?.onHold()
                    result.success(true)
                }

                "unholdCall" -> {
                    CallService.activeConnection?.onUnhold()
                    result.success(true)
                }

                "isCallActive" -> {
                    result.success(CallService.activeConnection != null)
                }

                "isKevinHandling" -> {
                    result.success(CallService.activeConnection?.isKevinHandling ?: false)
                }

                "setAutoAnswerDelay" -> {
                    val delayMs = call.argument<Int>("delayMs")?.toLong()
                        ?: CallReceiver.DEFAULT_AUTO_ANSWER_DELAY_MS
                    CallReceiver.autoAnswerDelayMs = delayMs
                    result.success(true)
                }

                "setKevinEnabled" -> {
                    val enabled = call.argument<Boolean>("enabled") ?: true
                    CallReceiver.isKevinEnabled = enabled
                    result.success(true)
                }

                "addVipContact" -> {
                    val number = call.argument<String>("number")
                    if (number != null) {
                        CallReceiver.vipContacts.add(number)
                        result.success(true)
                    } else {
                        result.error("INVALID_ARGUMENT", "Number is required", null)
                    }
                }

                "removeVipContact" -> {
                    val number = call.argument<String>("number")
                    if (number != null) {
                        CallReceiver.vipContacts.remove(number)
                        result.success(true)
                    } else {
                        result.error("INVALID_ARGUMENT", "Number is required", null)
                    }
                }

                "requestPermissions" -> {
                    requestRequiredPermissions()
                    result.success(true)
                }

                "checkPermissions" -> {
                    result.success(checkAllPermissions())
                }

                "registerPhoneAccount" -> {
                    registerPhoneAccount()
                    result.success(true)
                }

                else -> result.notImplemented()
            }
        }

        // Share the channel with services and receivers.
        CallService.methodChannel = callChannel
        CallReceiver.methodChannel = callChannel

        // ── Wake-word channel ────────────────────
        wakeWordChannel = MethodChannel(flutterEngine.dartExecutor.binaryMessenger, WAKEWORD_CHANNEL)
        wakeWordChannel.setMethodCallHandler { call, result ->
            when (call.method) {
                "startListening" -> {
                    val sensitivity = call.argument<Double>("sensitivity")?.toFloat() ?: 0.5f
                    startWakeWordService(sensitivity)
                    result.success(true)
                }

                "stopListening" -> {
                    stopWakeWordService()
                    result.success(true)
                }

                "isListening" -> {
                    result.success(WakeWordService.isRunning)
                }

                "updateSensitivity" -> {
                    val sensitivity = call.argument<Double>("sensitivity")?.toFloat() ?: 0.5f
                    updateWakeWordSensitivity(sensitivity)
                    result.success(true)
                }

                else -> result.notImplemented()
            }
        }

        // Share with the wake-word service.
        WakeWordService.methodChannel = wakeWordChannel
    }

    // ──────────────────────────────────────────────
    // Call operations
    // ──────────────────────────────────────────────

    private fun answerActiveCall() {
        CallService.activeConnection?.onAnswer()
            ?: Log.w(TAG, "answerActiveCall: no active connection")
    }

    private fun rejectActiveCall() {
        CallService.activeConnection?.onReject()
            ?: Log.w(TAG, "rejectActiveCall: no active connection")
    }

    private fun endActiveCall() {
        CallService.activeConnection?.onDisconnect()
            ?: Log.w(TAG, "endActiveCall: no active connection")
    }

    // ──────────────────────────────────────────────
    // Wake-word service control
    // ──────────────────────────────────────────────

    private fun startWakeWordService(sensitivity: Float) {
        val intent = Intent(this, WakeWordService::class.java).apply {
            action = WakeWordService.ACTION_START
            putExtra(WakeWordService.EXTRA_SENSITIVITY, sensitivity)
        }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            startForegroundService(intent)
        } else {
            startService(intent)
        }
    }

    private fun stopWakeWordService() {
        val intent = Intent(this, WakeWordService::class.java).apply {
            action = WakeWordService.ACTION_STOP
        }
        startService(intent)
    }

    private fun updateWakeWordSensitivity(sensitivity: Float) {
        val intent = Intent(this, WakeWordService::class.java).apply {
            action = WakeWordService.ACTION_UPDATE_SENSITIVITY
            putExtra(WakeWordService.EXTRA_SENSITIVITY, sensitivity)
        }
        startService(intent)
    }

    // ──────────────────────────────────────────────
    // Telecom registration
    // ──────────────────────────────────────────────

    /**
     * Registers a [PhoneAccount] with the system so the Telecom framework
     * routes calls through [CallService].
     */
    private fun registerPhoneAccount() {
        try {
            val telecomManager = getSystemService(TELECOM_SERVICE) as TelecomManager
            val handle = CallService.getPhoneAccountHandle(this)

            val phoneAccount = PhoneAccount.builder(handle, "Kevin AI Assistant")
                .setCapabilities(
                    PhoneAccount.CAPABILITY_CALL_PROVIDER or
                            PhoneAccount.CAPABILITY_CONNECTION_MANAGER
                )
                .setShortDescription("Kevin AI Call Assistant")
                .build()

            telecomManager.registerPhoneAccount(phoneAccount)
            Log.d(TAG, "Phone account registered successfully")
        } catch (e: Exception) {
            Log.e(TAG, "Failed to register phone account: ${e.message}", e)
        }
    }

    // ──────────────────────────────────────────────
    // Permissions
    // ──────────────────────────────────────────────

    /**
     * Requests all runtime permissions Kevin needs.
     */
    private fun requestRequiredPermissions() {
        val permissions = mutableListOf(
            Manifest.permission.RECORD_AUDIO,
            Manifest.permission.READ_PHONE_STATE,
            Manifest.permission.CALL_PHONE,
            Manifest.permission.READ_CONTACTS,
            Manifest.permission.READ_CALL_LOG
        )

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            permissions.add(Manifest.permission.ANSWER_PHONE_CALLS)
        }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            permissions.add(Manifest.permission.POST_NOTIFICATIONS)
        }

        val needed = permissions.filter {
            ContextCompat.checkSelfPermission(this, it) != PackageManager.PERMISSION_GRANTED
        }

        if (needed.isNotEmpty()) {
            ActivityCompat.requestPermissions(this, needed.toTypedArray(), PERMISSIONS_REQUEST_CODE)
        }
    }

    /**
     * Returns a map of each permission to its granted status.
     */
    private fun checkAllPermissions(): Map<String, Boolean> {
        val permissions = mutableMapOf(
            "RECORD_AUDIO" to isPermissionGranted(Manifest.permission.RECORD_AUDIO),
            "READ_PHONE_STATE" to isPermissionGranted(Manifest.permission.READ_PHONE_STATE),
            "CALL_PHONE" to isPermissionGranted(Manifest.permission.CALL_PHONE),
            "READ_CONTACTS" to isPermissionGranted(Manifest.permission.READ_CONTACTS),
            "READ_CALL_LOG" to isPermissionGranted(Manifest.permission.READ_CALL_LOG)
        )

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            permissions["ANSWER_PHONE_CALLS"] =
                isPermissionGranted(Manifest.permission.ANSWER_PHONE_CALLS)
        }

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            permissions["POST_NOTIFICATIONS"] =
                isPermissionGranted(Manifest.permission.POST_NOTIFICATIONS)
        }

        return permissions
    }

    private fun isPermissionGranted(permission: String): Boolean {
        return ContextCompat.checkSelfPermission(this, permission) == PackageManager.PERMISSION_GRANTED
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)

        if (requestCode == PERMISSIONS_REQUEST_CODE) {
            val permissionResults = mutableMapOf<String, Boolean>()
            permissions.forEachIndexed { index, permission ->
                permissionResults[permission] = grantResults[index] == PackageManager.PERMISSION_GRANTED
            }

            callChannel.invokeMethod("onPermissionsResult", permissionResults)
        }
    }
}
