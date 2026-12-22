package com.gymrat.tracker.gymrat_tracker

import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        private const val OVERLAY_CHANNEL = "com.gymrat.tracker/rest_overlay"
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(
            flutterEngine.dartExecutor.binaryMessenger,
            OVERLAY_CHANNEL
        ).setMethodCallHandler { call, result ->
            when (call.method) {
                "hasPermission" -> {
                    val granted = Build.VERSION.SDK_INT < Build.VERSION_CODES.M ||
                        Settings.canDrawOverlays(this)
                    result.success(granted)
                }
                "requestPermission" -> {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M && !Settings.canDrawOverlays(this)) {
                        val intent = Intent(
                            Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                            Uri.parse("package:$packageName")
                        ).apply {
                            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        }
                        startActivity(intent)
                    }
                    result.success(true)
                }
                "startOverlay" -> {
                    val granted = Build.VERSION.SDK_INT < Build.VERSION_CODES.M ||
                        Settings.canDrawOverlays(this)
                    if (!granted) {
                        result.success(false)
                        return@setMethodCallHandler
                    }
                    val remainingSeconds = call.argument<Int>("remainingSeconds") ?: 60
                    val exerciseLabel = call.argument<String>("exerciseLabel") ?: "Descanso"
                    val serviceIntent = Intent(this, RestTimerOverlayService::class.java).apply {
                        putExtra(RestTimerOverlayService.EXTRA_REMAINING_SECONDS, remainingSeconds)
                        putExtra(RestTimerOverlayService.EXTRA_EXERCISE_LABEL, exerciseLabel)
                    }
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                        startForegroundService(serviceIntent)
                    } else {
                        startService(serviceIntent)
                    }
                    result.success(true)
                }
                "stopOverlay" -> {
                    val wasRunning = RestTimerOverlayService.isRunning
                    val remaining = RestTimerOverlayService.remainingSecondsSnapshot
                    val dismissed = RestTimerOverlayService.dismissedByUser
                    stopService(Intent(this, RestTimerOverlayService::class.java))
                    RestTimerOverlayService.dismissedByUser = false
                    result.success(
                        mapOf(
                            "wasRunning" to wasRunning,
                            "remainingSeconds" to remaining,
                            "dismissed" to dismissed
                        )
                    )
                }
                else -> result.notImplemented()
            }
        }
    }
}
