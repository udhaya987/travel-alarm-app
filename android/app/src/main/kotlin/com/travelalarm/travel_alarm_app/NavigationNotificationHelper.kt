package com.travelalarm.travel_alarm_app

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.graphics.BitmapFactory
import android.os.Build
import android.widget.RemoteViews
import androidx.core.app.NotificationCompat

object NavigationNotificationHelper {
    const val CHANNEL_ID = "travel_alarm_tracking"
    const val NOTIFICATION_ID = 888
    const val ACTION_REQUEST_EXIT_NAVIGATION = "com.travelalarm.travel_alarm_app.ACTION_REQUEST_EXIT_NAVIGATION"

    fun showNavigationNotification(
        context: Context,
        instruction: String,
        metaLine: String,
        progressPercent: Int
    ) {
        val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
            ?: return

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val existing = manager.getNotificationChannel(CHANNEL_ID)
            if (existing == null) {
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

        val openIntent = Intent(context, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val openPendingIntent = PendingIntent.getActivity(
            context,
            1001,
            openIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val exitIntent = Intent(context, MainActivity::class.java).apply {
            action = ACTION_REQUEST_EXIT_NAVIGATION
            flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val exitPendingIntent = PendingIntent.getActivity(
            context,
            1002,
            exitIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val collapsedView = RemoteViews(context.packageName, R.layout.notification_navigation_collapsed).apply {
            setTextViewText(R.id.nav_instruction, instruction)
            setTextViewText(R.id.nav_meta, metaLine)
            setProgressBar(R.id.nav_progress, 100, clampedProgress, false)
        }

        val expandedView = RemoteViews(context.packageName, R.layout.notification_navigation_expanded).apply {
            setTextViewText(R.id.nav_instruction, instruction)
            setTextViewText(R.id.nav_meta, metaLine)
            setProgressBar(R.id.nav_progress, 100, clampedProgress, false)
            setOnClickPendingIntent(R.id.btn_exit_navigation, exitPendingIntent)
        }

        val notification = NotificationCompat.Builder(context, CHANNEL_ID)
            .setSmallIcon(R.drawable.ic_stat_arrivio)
            .setLargeIcon(BitmapFactory.decodeResource(context.resources, R.drawable.ic_arrivio_notification_badge))
            .setContentTitle(instruction)
            .setContentText(metaLine)
            .setCustomContentView(collapsedView)
            .setCustomBigContentView(expandedView)
            .setStyle(NotificationCompat.DecoratedCustomViewStyle())
            .setOngoing(true)
            .setAutoCancel(false)
            .setOnlyAlertOnce(true)
            .setCategory(NotificationCompat.CATEGORY_NAVIGATION)
            .setVisibility(NotificationCompat.VISIBILITY_PUBLIC)
            .setContentIntent(openPendingIntent)
            .build()

        manager.notify(NOTIFICATION_ID, notification)
    }

    fun cancelNavigationNotification(context: Context) {
        val manager = context.getSystemService(Context.NOTIFICATION_SERVICE) as? NotificationManager
            ?: return
        manager.cancel(NOTIFICATION_ID)
    }
}
