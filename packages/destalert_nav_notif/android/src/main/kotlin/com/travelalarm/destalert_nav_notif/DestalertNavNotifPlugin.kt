package com.travelalarm.destalert_nav_notif

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.Canvas
import android.media.AudioAttributes
import android.media.AudioDeviceInfo
import android.media.AudioManager
import android.os.Build
import android.os.Bundle
import android.os.PowerManager
import android.speech.tts.TextToSpeech
import android.widget.RemoteViews
import androidx.core.app.NotificationCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.Locale

class DestalertNavNotifPlugin : FlutterPlugin, MethodChannel.MethodCallHandler {
    private lateinit var channel: MethodChannel
    private lateinit var appContext: Context

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        appContext = binding.applicationContext
        channel = MethodChannel(
            binding.binaryMessenger,
            "com.travelalarm.travel_alarm_app/navigation_notification"
        )
        channel.setMethodCallHandler(this)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel.setMethodCallHandler(null)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "showNavigationNotification" -> {
                val instruction = call.argument<String>("instruction") ?: "Head along route"
                val metaLine = call.argument<String>("metaLine") ?: ""
                val progress = call.argument<Int>("progress") ?: 0
                showNavigationNotification(appContext, instruction, metaLine, progress)
                result.success(true)
            }
            "cancelNavigationNotification" -> {
                cancelNavigationNotification(appContext)
                result.success(true)
            }
            "acquireWakeLock" -> {
                acquireWakeLock(appContext)
                result.success(true)
            }
            "releaseWakeLock" -> {
                releaseWakeLock()
                result.success(true)
            }
            "getBluetoothAudioStatus" -> {
                result.success(detectBluetoothAudioOutput(appContext))
            }
            "speakTts" -> {
                val text = call.argument<String>("text")
                    ?: "Wake up! Your destination is approaching!"
                val useBluetoothMedia = call.argument<Boolean>("useBluetoothMedia") ?: false
                speakTts(appContext, text, useBluetoothMedia)
                result.success(true)
            }
            "stopTts" -> {
                stopTts()
                result.success(true)
            }
            else -> result.notImplemented()
        }
    }

    companion object {
        const val CHANNEL_ID = "travel_alarm_tracking"
        const val NOTIFICATION_ID = 888
        const val ACTION_REQUEST_EXIT_NAVIGATION =
            "com.travelalarm.travel_alarm_app.ACTION_REQUEST_EXIT_NAVIGATION"

        private var wakeLock: PowerManager.WakeLock? = null
        private var bgTts: TextToSpeech? = null
        private var bgTtsReady = false

        @Synchronized
        fun acquireWakeLock(context: Context) {
            try {
                if (wakeLock?.isHeld == true) return
                val pm = context.getSystemService(Context.POWER_SERVICE) as? PowerManager ?: return
                wakeLock = pm.newWakeLock(
                    PowerManager.PARTIAL_WAKE_LOCK,
                    "DestAlert::NavigationTrackingWakeLock"
                ).apply {
                    setReferenceCounted(false)
                    acquire(6 * 60 * 60 * 1000L)
                }
            } catch (_: Exception) {}
        }

        @Synchronized
        fun releaseWakeLock() {
            try {
                if (wakeLock?.isHeld == true) {
                    wakeLock?.release()
                }
            } catch (_: Exception) {}
            wakeLock = null
        }

        fun detectBluetoothAudioOutput(context: Context): Map<String, Any> {
            val audioManager = context.getSystemService(Context.AUDIO_SERVICE) as? AudioManager
                ?: return mapOf(
                    "hasAudioOutput" to false,
                    "deviceName" to "",
                    "isBleAudio" to false,
                    "profileType" to "none",
                    "speakerActive" to true
                )
            if (Build.VERSION.SDK_INT < Build.VERSION_CODES.M) {
                @Suppress("DEPRECATION")
                val a2dpOn = audioManager.isBluetoothA2dpOn
                @Suppress("DEPRECATION")
                val scoOn = audioManager.isBluetoothScoOn
                return mapOf(
                    "hasAudioOutput" to (a2dpOn || scoOn),
                    "deviceName" to if (a2dpOn || scoOn) "Bluetooth Audio" else "",
                    "isBleAudio" to false,
                    "profileType" to if (a2dpOn) "A2DP" else if (scoOn) "SCO" else "none",
                    "speakerActive" to !(a2dpOn || scoOn)
                )
            }
            val outputs = audioManager.getDevices(AudioManager.GET_DEVICES_OUTPUTS)
            for (dev in outputs) {
                val type = dev.type
                val isClassicBtAudio =
                    type == AudioDeviceInfo.TYPE_BLUETOOTH_A2DP ||
                        type == AudioDeviceInfo.TYPE_BLUETOOTH_SCO
                val isBleAudio = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.S) {
                    type == AudioDeviceInfo.TYPE_BLE_HEADSET ||
                        type == AudioDeviceInfo.TYPE_BLE_SPEAKER ||
                        (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU &&
                            type == AudioDeviceInfo.TYPE_BLE_BROADCAST)
                } else {
                    false
                }
                if (isClassicBtAudio || isBleAudio) {
                    val name = dev.productName?.toString()?.trim().orEmpty()
                    val profile = when (type) {
                        AudioDeviceInfo.TYPE_BLUETOOTH_A2DP -> "A2DP"
                        AudioDeviceInfo.TYPE_BLUETOOTH_SCO -> "SCO"
                        else -> "LE_AUDIO"
                    }
                    return mapOf(
                        "hasAudioOutput" to true,
                        "deviceName" to if (name.isNotEmpty()) name else "Bluetooth Audio Device",
                        "isBleAudio" to isBleAudio,
                        "profileType" to profile,
                        "speakerActive" to false
                    )
                }
            }
            return mapOf(
                "hasAudioOutput" to false,
                "deviceName" to "",
                "isBleAudio" to false,
                "profileType" to "none",
                "speakerActive" to true
            )
        }

        private fun speakTts(context: Context, text: String, useBluetoothMedia: Boolean) {
            if (bgTts == null) {
                bgTts = TextToSpeech(context.applicationContext) { status ->
                    if (status == TextToSpeech.SUCCESS) {
                        bgTts?.language = Locale.US
                        bgTts?.setSpeechRate(0.95f)
                        bgTtsReady = true
                        dispatchTts(text, useBluetoothMedia)
                    }
                }
            } else if (bgTtsReady) {
                dispatchTts(text, useBluetoothMedia)
            }
        }

        private fun dispatchTts(text: String, useBluetoothMedia: Boolean) {
            try {
                val attrs = AudioAttributes.Builder()
                    .setUsage(
                        if (useBluetoothMedia) AudioAttributes.USAGE_MEDIA
                        else AudioAttributes.USAGE_ALARM
                    )
                    .setContentType(AudioAttributes.CONTENT_TYPE_SPEECH)
                    .build()
                bgTts?.setAudioAttributes(attrs)
                val params = Bundle().apply {
                    putInt(
                        TextToSpeech.Engine.KEY_PARAM_STREAM,
                        if (useBluetoothMedia) AudioManager.STREAM_MUSIC
                        else AudioManager.STREAM_ALARM
                    )
                }
                bgTts?.speak(text, TextToSpeech.QUEUE_FLUSH, params, "destalert_bg_tts")
            } catch (_: Exception) {}
        }

        private fun stopTts() {
            try {
                bgTts?.stop()
            } catch (_: Exception) {}
        }

        private fun loadLauncherBitmap(context: Context, resId: Int): Bitmap? {
            if (resId == 0) return null
            val decoded = BitmapFactory.decodeResource(context.resources, resId)
            if (decoded != null) return decoded
            return try {
                val drawable = ContextCompat.getDrawable(context, resId) ?: return null
                val sizePx = (48 * context.resources.displayMetrics.density).toInt().coerceAtLeast(96)
                val bitmap = Bitmap.createBitmap(sizePx, sizePx, Bitmap.Config.ARGB_8888)
                val canvas = Canvas(bitmap)
                drawable.setBounds(0, 0, canvas.width, canvas.height)
                drawable.draw(canvas)
                bitmap
            } catch (_: Exception) {
                null
            }
        }

        fun showNavigationNotification(
            context: Context,
            instruction: String,
            metaLine: String,
            progressPercent: Int
        ) {
            val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
                ?: return
            val pkg = context.packageName
            val res = context.resources

            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                if (manager.getNotificationChannel(CHANNEL_ID) == null) {
                    val channel = NotificationChannel(
                        CHANNEL_ID,
                        "Live Journey Tracking",
                        NotificationManager.IMPORTANCE_LOW
                    ).apply {
                        description = "Keeps GPS destination tracking active in the background."
                    }
                    manager.createNotificationChannel(channel)
                }
            }

            val clampedProgress = progressPercent.coerceIn(0, 100)
            val mainActivityClass = Class.forName("$pkg.MainActivity")

            val openIntent = Intent(context, mainActivityClass).apply {
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or
                    Intent.FLAG_ACTIVITY_SINGLE_TOP or
                    Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            val openPendingIntent = PendingIntent.getActivity(
                context,
                1001,
                openIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )

            val exitIntent = Intent(context, mainActivityClass).apply {
                action = ACTION_REQUEST_EXIT_NAVIGATION
                flags = Intent.FLAG_ACTIVITY_NEW_TASK or
                    Intent.FLAG_ACTIVITY_SINGLE_TOP or
                    Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            val exitPendingIntent = PendingIntent.getActivity(
                context,
                1002,
                exitIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )

            val collapsedLayoutId = res.getIdentifier("notification_navigation_collapsed", "layout", pkg)
            val expandedLayoutId = res.getIdentifier("notification_navigation_expanded", "layout", pkg)
            val navInstructionId = res.getIdentifier("nav_instruction", "id", pkg)
            val navMetaId = res.getIdentifier("nav_meta", "id", pkg)
            val navProgressId = res.getIdentifier("nav_progress", "id", pkg)
            val exitBtnId = res.getIdentifier("btn_exit_navigation", "id", pkg)
            val smallIconId = res.getIdentifier("ic_stat_arrivio", "drawable", pkg)
            val largeIconId = res.getIdentifier("ic_launcher", "mipmap", pkg)

            val collapsedView = RemoteViews(pkg, collapsedLayoutId).apply {
                setTextViewText(navInstructionId, instruction)
                setTextViewText(navMetaId, metaLine)
                setProgressBar(navProgressId, 100, clampedProgress, false)
            }

            val expandedView = RemoteViews(pkg, expandedLayoutId).apply {
                setTextViewText(navInstructionId, instruction)
                setTextViewText(navMetaId, metaLine)
                setProgressBar(navProgressId, 100, clampedProgress, false)
                setOnClickPendingIntent(exitBtnId, exitPendingIntent)
            }

            val builder = NotificationCompat.Builder(context, CHANNEL_ID)
                .setSmallIcon(if (smallIconId != 0) smallIconId else android.R.drawable.ic_menu_mylocation)
                .setColor(0xFF005EB2.toInt())
                .setStyle(NotificationCompat.DecoratedCustomViewStyle())
                .setContentTitle(instruction)
                .setContentText(metaLine)
                .setCustomContentView(collapsedView)
                .setCustomBigContentView(expandedView)
                .setOngoing(true)
                .setAutoCancel(false)
                .setOnlyAlertOnce(true)
                .setCategory(NotificationCompat.CATEGORY_NAVIGATION)
                .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
                .setContentIntent(openPendingIntent)

            if (largeIconId != 0) {
                val bmp = loadLauncherBitmap(context, largeIconId)
                if (bmp != null) {
                    builder.setLargeIcon(bmp)
                }
            }

            manager.notify(NOTIFICATION_ID, builder.build())
        }

        fun cancelNavigationNotification(context: Context) {
            val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
                ?: return
            manager.cancel(NOTIFICATION_ID)
        }
    }
}
