package com.travelalarm.destalert_nav_notif

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.graphics.BitmapFactory
import android.os.Build
import android.widget.RemoteViews
import androidx.core.app.NotificationCompat
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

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
                val instruction = call.argument<String>("instruction") ?: "DestAlert Navigation"
                val metaLine = call.argument<String>("metaLine") ?: ""
                val progress = call.argument<Int>("progress") ?: 0
                showNavigationNotification(appContext, instruction, metaLine, progress)
                result.success(true)
            }
            "cancelNavigationNotification" -> {
                cancelNavigationNotification(appContext)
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
                flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
            }
            val openPendingIntent = PendingIntent.getActivity(
                context,
                1001,
                openIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )

            val exitIntent = Intent(context, mainActivityClass).apply {
                action = ACTION_REQUEST_EXIT_NAVIGATION
                flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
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
                val bmp = BitmapFactory.decodeResource(res, largeIconId)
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
