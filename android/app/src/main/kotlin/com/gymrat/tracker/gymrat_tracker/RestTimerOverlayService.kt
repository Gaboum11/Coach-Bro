package com.gymrat.tracker.gymrat_tracker

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.graphics.Color
import android.graphics.PixelFormat
import android.graphics.Typeface
import android.graphics.drawable.GradientDrawable
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.SystemClock
import android.os.VibrationEffect
import android.os.Vibrator
import android.os.VibratorManager
import android.provider.Settings
import android.text.TextUtils
import android.util.TypedValue
import android.view.Gravity
import android.view.MotionEvent
import android.view.View
import android.view.WindowManager
import android.widget.LinearLayout
import android.widget.TextView
import kotlin.math.abs
import kotlin.math.max

/**
 * Servicio ligero en primer plano que dibuja una píldora flotante arrastrable
 * del temporizador de descanso sobre cualquier otra aplicación (WhatsApp,
 * Instagram, Spotify, etc.) usando WindowManager + SYSTEM_ALERT_WINDOW.
 */
class RestTimerOverlayService : Service() {

    companion object {
        const val EXTRA_REMAINING_SECONDS = "remaining_seconds"
        const val EXTRA_EXERCISE_LABEL = "exercise_label"
        private const val CHANNEL_ID = "gymrat_rest_timer_overlay"
        private const val NOTIFICATION_ID = 4109

        @Volatile
        var isRunning: Boolean = false

        @Volatile
        var remainingSecondsSnapshot: Int = 0

        @Volatile
        var dismissedByUser: Boolean = false
    }

    private var windowManager: WindowManager? = null
    private var overlayView: LinearLayout? = null
    private var layoutParams: WindowManager.LayoutParams? = null
    private var timeTextView: TextView? = null
    private var labelTextView: TextView? = null
    private var dotView: View? = null

    private val handler = Handler(Looper.getMainLooper())
    private var endElapsedMs: Long = 0L
    private var exerciseLabel: String = "Descanso"
    private var finishedNotified: Boolean = false

    private val tickRunnable = object : Runnable {
        override fun run() {
            val remainingMs = endElapsedMs - SystemClock.elapsedRealtime()
            val sec = max(0, ((remainingMs + 999L) / 1000L).toInt())
            remainingSecondsSnapshot = sec
            updateUi(sec)

            if (sec <= 0) {
                if (!finishedNotified) {
                    finishedNotified = true
                    triggerFinishVibration()
                    updateNotification("¡Descanso terminado! Toca para volver")
                }
            } else {
                updateNotification("Descanso: ${formatSeconds(sec)} · $exerciseLabel")
                handler.postDelayed(this, 500L)
            }
        }
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M && !Settings.canDrawOverlays(this)) {
            stopSelf()
            return START_NOT_STICKY
        }

        val seconds = intent?.getIntExtra(EXTRA_REMAINING_SECONDS, 60) ?: 60
        exerciseLabel = intent?.getStringExtra(EXTRA_EXERCISE_LABEL)?.takeIf { it.isNotBlank() }
            ?: "Descanso"
        endElapsedMs = SystemClock.elapsedRealtime() + (max(0, seconds) * 1000L)
        remainingSecondsSnapshot = max(0, seconds)
        dismissedByUser = false
        finishedNotified = seconds <= 0
        isRunning = true

        ensureNotificationChannel()
        val notification = buildNotification("Descanso: ${formatSeconds(remainingSecondsSnapshot)}")
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.UPSIDE_DOWN_CAKE) {
            startForeground(
                NOTIFICATION_ID,
                notification,
                ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE
            )
        } else {
            startForeground(NOTIFICATION_ID, notification)
        }

        if (overlayView == null) {
            createOverlayView()
        } else {
            labelTextView?.text = exerciseLabel
        }

        handler.removeCallbacks(tickRunnable)
        handler.post(tickRunnable)
        return START_NOT_STICKY
    }

    override fun onDestroy() {
        handler.removeCallbacks(tickRunnable)
        overlayView?.let { view ->
            try {
                windowManager?.removeView(view)
            } catch (_: Exception) {
            }
        }
        overlayView = null
        isRunning = false
        super.onDestroy()
    }

    private fun dp(value: Int): Int =
        TypedValue.applyDimension(
            TypedValue.COMPLEX_UNIT_DIP,
            value.toFloat(),
            resources.displayMetrics
        ).toInt()

    private fun createOverlayView() {
        windowManager = getSystemService(Context.WINDOW_SERVICE) as WindowManager

        val container = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL
            gravity = Gravity.CENTER_VERTICAL
            setPadding(dp(14), dp(10), dp(10), dp(10))
            elevation = dp(10).toFloat()
            background = makePillDrawable(Color.parseColor("#1E2226"), Color.parseColor("#34C759"))
        }

        val dot = View(this).apply {
            layoutParams = LinearLayout.LayoutParams(dp(9), dp(9)).apply {
                marginEnd = dp(9)
            }
            background = GradientDrawable().apply {
                shape = GradientDrawable.OVAL
                setColor(Color.parseColor("#34C759"))
            }
        }
        dotView = dot

        val textColumn = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.WRAP_CONTENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            ).apply {
                marginEnd = dp(10)
            }
        }

        val timeTv = TextView(this).apply {
            text = formatSeconds(remainingSecondsSnapshot)
            setTextColor(Color.WHITE)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 19f)
            typeface = Typeface.create("sans-serif-black", Typeface.BOLD)
            includeFontPadding = false
        }
        timeTextView = timeTv

        val labelTv = TextView(this).apply {
            text = exerciseLabel
            setTextColor(Color.parseColor("#A1A8B3"))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 10.5f)
            maxLines = 1
            maxWidth = dp(125)
            ellipsize = TextUtils.TruncateAt.END
            includeFontPadding = false
        }
        labelTextView = labelTv

        textColumn.addView(timeTv)
        textColumn.addView(labelTv)

        val plusBtn = TextView(this).apply {
            text = "+15s"
            setTextColor(Color.WHITE)
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 11.5f)
            typeface = Typeface.DEFAULT_BOLD
            setPadding(dp(9), dp(5), dp(9), dp(5))
            background = GradientDrawable().apply {
                cornerRadius = dp(99).toFloat()
                setColor(Color.parseColor("#33FFFFFF"))
            }
            layoutParams = LinearLayout.LayoutParams(
                LinearLayout.LayoutParams.WRAP_CONTENT,
                LinearLayout.LayoutParams.WRAP_CONTENT
            ).apply {
                marginEnd = dp(6)
            }
            setOnClickListener {
                val base = max(SystemClock.elapsedRealtime(), endElapsedMs)
                endElapsedMs = base + 15_000L
                finishedNotified = false
                handler.removeCallbacks(tickRunnable)
                handler.post(tickRunnable)
            }
        }

        val closeBtn = TextView(this).apply {
            text = "✕"
            setTextColor(Color.parseColor("#A1A8B3"))
            setTextSize(TypedValue.COMPLEX_UNIT_SP, 13f)
            typeface = Typeface.DEFAULT_BOLD
            setPadding(dp(7), dp(4), dp(7), dp(4))
            setOnClickListener {
                dismissedByUser = true
                remainingSecondsSnapshot = 0
                stopSelf()
            }
        }

        container.addView(dot)
        container.addView(textColumn)
        container.addView(plusBtn)
        container.addView(closeBtn)

        val overlayType = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            WindowManager.LayoutParams.TYPE_APPLICATION_OVERLAY
        } else {
            @Suppress("DEPRECATION")
            WindowManager.LayoutParams.TYPE_PHONE
        }

        val params = WindowManager.LayoutParams(
            WindowManager.LayoutParams.WRAP_CONTENT,
            WindowManager.LayoutParams.WRAP_CONTENT,
            overlayType,
            WindowManager.LayoutParams.FLAG_NOT_FOCUSABLE or
                WindowManager.LayoutParams.FLAG_LAYOUT_IN_SCREEN,
            PixelFormat.TRANSLUCENT
        ).apply {
            gravity = Gravity.TOP or Gravity.START
            x = dp(18)
            y = dp(96)
        }

        var initialX = 0
        var initialY = 0
        var initialTouchX = 0f
        var initialTouchY = 0f
        var isDragging = false

        container.setOnTouchListener { _, event ->
            when (event.action) {
                MotionEvent.ACTION_DOWN -> {
                    initialX = params.x
                    initialY = params.y
                    initialTouchX = event.rawX
                    initialTouchY = event.rawY
                    isDragging = false
                    true
                }
                MotionEvent.ACTION_MOVE -> {
                    val dx = (event.rawX - initialTouchX).toInt()
                    val dy = (event.rawY - initialTouchY).toInt()
                    if (abs(dx) > 10 || abs(dy) > 10) {
                        isDragging = true
                    }
                    if (isDragging) {
                        params.x = initialX + dx
                        params.y = initialY + dy
                        windowManager?.updateViewLayout(container, params)
                    }
                    true
                }
                MotionEvent.ACTION_UP -> {
                    if (!isDragging) {
                        openGymRatApp()
                    }
                    true
                }
                else -> false
            }
        }

        overlayView = container
        layoutParams = params
        windowManager?.addView(container, params)
    }

    private fun updateUi(seconds: Int) {
        val container = overlayView ?: return
        if (seconds <= 0) {
            container.background = makePillDrawable(
                Color.parseColor("#34C759"),
                Color.parseColor("#1E2226")
            )
            timeTextView?.text = "¡LISTO!"
            timeTextView?.setTextColor(Color.parseColor("#1E2226"))
            labelTextView?.text = "Toca para volver"
            labelTextView?.setTextColor(Color.parseColor("#1E2226"))
            (dotView?.background as? GradientDrawable)?.setColor(Color.parseColor("#1E2226"))
        } else {
            container.background = makePillDrawable(
                Color.parseColor("#1E2226"),
                Color.parseColor("#34C759")
            )
            timeTextView?.text = formatSeconds(seconds)
            timeTextView?.setTextColor(Color.WHITE)
            labelTextView?.text = exerciseLabel
            labelTextView?.setTextColor(Color.parseColor("#A1A8B3"))
            (dotView?.background as? GradientDrawable)?.setColor(Color.parseColor("#34C759"))
        }
    }

    private fun makePillDrawable(fillColor: Int, strokeColor: Int): GradientDrawable {
        return GradientDrawable().apply {
            cornerRadius = dp(99).toFloat()
            setColor(fillColor)
            setStroke(dp(2), strokeColor)
        }
    }

    private fun openGymRatApp() {
        val launchIntent = Intent(this, MainActivity::class.java).apply {
            addFlags(
                Intent.FLAG_ACTIVITY_NEW_TASK or
                    Intent.FLAG_ACTIVITY_SINGLE_TOP or
                    Intent.FLAG_ACTIVITY_REORDER_TO_FRONT
            )
        }
        startActivity(launchIntent)
    }

    private fun triggerFinishVibration() {
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                val manager = getSystemService(Context.VIBRATOR_MANAGER_SERVICE) as VibratorManager
                manager.defaultVibrator.vibrate(
                    VibrationEffect.createOneShot(450, VibrationEffect.DEFAULT_AMPLITUDE)
                )
            } else {
                @Suppress("DEPRECATION")
                val vibrator = getSystemService(Context.VIBRATOR_SERVICE) as Vibrator
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                    vibrator.vibrate(
                        VibrationEffect.createOneShot(450, VibrationEffect.DEFAULT_AMPLITUDE)
                    )
                } else {
                    @Suppress("DEPRECATION")
                    vibrator.vibrate(450)
                }
            }
        } catch (_: Exception) {
        }
    }

    private fun ensureNotificationChannel() {
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                CHANNEL_ID,
                "Temporizador de descanso flotante",
                NotificationManager.IMPORTANCE_LOW
            ).apply {
                description = "Mantiene activo el cronómetro flotante sobre otras apps."
                setShowBadge(false)
            }
            val nm = getSystemService(NotificationManager::class.java)
            nm.createNotificationChannel(channel)
        }
    }

    private fun buildNotification(text: String): Notification {
        val tapIntent = Intent(this, MainActivity::class.java).apply {
            addFlags(Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_REORDER_TO_FRONT)
        }
        val pi = PendingIntent.getActivity(
            this,
            0,
            tapIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this)
        }
        return builder
            .setContentTitle("GymRat Tracker")
            .setContentText(text)
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentIntent(pi)
            .setOngoing(true)
            .build()
    }

    private fun updateNotification(text: String) {
        try {
            val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            nm.notify(NOTIFICATION_ID, buildNotification(text))
        } catch (_: Exception) {
        }
    }

    private fun formatSeconds(total: Int): String {
        val mins = total / 60
        val secs = total % 60
        return String.format("%02d:%02d", mins, secs)
    }
}
