package com.example.bunkkerrs

import android.Manifest
import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.pm.PackageManager
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.LinearGradient
import android.graphics.Paint
import android.graphics.Rect
import android.graphics.Shader
import android.graphics.Typeface
import android.media.AudioAttributes
import android.net.Uri
import android.os.Build
import android.provider.Settings
import androidx.core.app.ActivityCompat
import androidx.core.content.ContextCompat
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

class MainActivity : FlutterActivity() {
    companion object {
        private const val CHANNEL = "com.bunkkerrs.app/notifications"
        private const val OLD_CHANNEL_ID = "bunkkerrs_alerts_v1"
        private const val NOTIF_CHANNEL_ID = "bunkkerrs_alerts_v2"
        private const val NOTIF_CHANNEL_NAME = "Bunkkerrs Pop-ups & Sound"
        private const val REQ_POST_NOTIF = 4091
    }

    private var pendingPermissionResult: MethodChannel.Result? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        ensureNotificationChannel()

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, CHANNEL)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "initAndRequestPermission" -> {
                        ensureNotificationChannel()
                        requestNotificationPermissionAsync(result)
                    }
                    "hasNotificationPermission" -> {
                        result.success(isNotificationPermissionGranted())
                    }
                    "openNotificationSettings" -> {
                        ensureNotificationChannel()
                        openChannelSettings()
                        result.success(true)
                    }
                    "showNotification" -> {
                        val id = (call.argument<Number>("id")?.toInt())
                            ?: ((System.currentTimeMillis() % 100000).toInt())
                        val title = call.argument<String>("title") ?: "Bunkkerrs"
                        val body = call.argument<String>("body") ?: ""
                        val subtitle = call.argument<String>("subtitle") ?: "Bunkkerrs"
                        val senderName = call.argument<String>("senderName") ?: title
                        val avatarText = call.argument<String>("avatarText") ?: ""
                        val posted = showSystemNotification(
                            id = id,
                            title = title,
                            body = body,
                            subtitle = subtitle,
                            senderName = senderName,
                            avatarText = avatarText
                        )
                        result.success(posted)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun isNotificationPermissionGranted(): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.TIRAMISU) return true
        return ContextCompat.checkSelfPermission(
            this,
            Manifest.permission.POST_NOTIFICATIONS
        ) == PackageManager.PERMISSION_GRANTED
    }

    private fun requestNotificationPermissionAsync(result: MethodChannel.Result) {
        if (isNotificationPermissionGranted()) {
            result.success(true)
            return
        }
        pendingPermissionResult?.success(false)
        pendingPermissionResult = result
        ActivityCompat.requestPermissions(
            this,
            arrayOf(Manifest.permission.POST_NOTIFICATIONS),
            REQ_POST_NOTIF
        )
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == REQ_POST_NOTIF) {
            val granted = grantResults.isNotEmpty() &&
                grantResults[0] == PackageManager.PERMISSION_GRANTED
            pendingPermissionResult?.success(granted)
            pendingPermissionResult = null
        }
    }

    private fun ensureNotificationChannel() {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.O) return
        val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager

        // Remove older cached v1 channel so updated chime WAV always takes effect.
        if (nm.getNotificationChannel(OLD_CHANNEL_ID) != null) {
            nm.deleteNotificationChannel(OLD_CHANNEL_ID)
        }
        if (nm.getNotificationChannel(NOTIF_CHANNEL_ID) != null) return

        val chimeResId = R.raw.bunkkerrs_chime
        val soundUri = Uri.parse("android.resource://$packageName/$chimeResId")
        val audioAttrs = AudioAttributes.Builder()
            .setUsage(AudioAttributes.USAGE_NOTIFICATION)
            .setContentType(AudioAttributes.CONTENT_TYPE_SONIFICATION)
            .build()

        val channel = NotificationChannel(
            NOTIF_CHANNEL_ID,
            NOTIF_CHANNEL_NAME,
            NotificationManager.IMPORTANCE_HIGH
        ).apply {
            description = "Snapchat-style heads-up campus alerts with custom Bunkkerrs pop chime"
            enableVibration(true)
            vibrationPattern = longArrayOf(0L, 80L, 55L, 115L)
            enableLights(true)
            lightColor = 0xFF6842F5.toInt()
            lockscreenVisibility = Notification.VISIBILITY_PUBLIC
            setShowBadge(true)
            setSound(soundUri, audioAttrs)
        }
        nm.createNotificationChannel(channel)
    }

    private fun openChannelSettings() {
        val intent = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Intent(Settings.ACTION_CHANNEL_NOTIFICATION_SETTINGS).apply {
                putExtra(Settings.EXTRA_APP_PACKAGE, packageName)
                putExtra(Settings.EXTRA_CHANNEL_ID, NOTIF_CHANNEL_ID)
            }
        } else {
            Intent(Settings.ACTION_APPLICATION_DETAILS_SETTINGS).apply {
                data = Uri.parse("package:$packageName")
            }
        }
        intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        startActivity(intent)
    }

    private fun createAvatarBitmap(senderName: String, avatarText: String): Bitmap {
        val size = 144
        val bitmap = Bitmap.createBitmap(size, size, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)

        val palettes = arrayOf(
            intArrayOf(0xFF6842F5.toInt(), 0xFFEC4899.toInt()),
            intArrayOf(0xFF7C3AED.toInt(), 0xFF3B82F6.toInt()),
            intArrayOf(0xFFEC4899.toInt(), 0xFFF59E0B.toInt()),
            intArrayOf(0xFF10B981.toInt(), 0xFF06B6D4.toInt()),
        )
        val palette = palettes[(senderName.hashCode() and 0x7fffffff) % palettes.size]

        val bgPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            shader = LinearGradient(
                0f, 0f, size.toFloat(), size.toFloat(),
                palette[0], palette[1],
                Shader.TileMode.CLAMP
            )
        }
        canvas.drawCircle(size / 2f, size / 2f, size / 2f, bgPaint)

        val ringPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            style = Paint.Style.STROKE
            strokeWidth = 6f
            color = Color.argb(95, 255, 255, 255)
        }
        canvas.drawCircle(size / 2f, size / 2f, size / 2f - 3f, ringPaint)

        val label = avatarText.trim().ifEmpty {
            senderName.trim()
                .split(Regex("\\s+"))
                .filter { it.isNotEmpty() }
                .take(2)
                .joinToString("") { it.take(1).uppercase() }
                .ifEmpty { "B" }
        }

        val textPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            color = Color.WHITE
            textAlign = Paint.Align.CENTER
            typeface = Typeface.create(Typeface.DEFAULT, Typeface.BOLD)
            textSize = if (label.length <= 2) 56f else 44f
        }
        val bounds = Rect()
        textPaint.getTextBounds(label, 0, label.length, bounds)
        val y = (size / 2f) - (bounds.top + bounds.bottom) / 2f
        canvas.drawText(label, size / 2f, y, textPaint)

        return bitmap
    }

    private fun showSystemNotification(
        id: Int,
        title: String,
        body: String,
        subtitle: String,
        senderName: String,
        avatarText: String
    ): Boolean {
        ensureNotificationChannel()
        if (!isNotificationPermissionGranted()) return false

        val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        val launchIntent = Intent(this, MainActivity::class.java).apply {
            flags = Intent.FLAG_ACTIVITY_SINGLE_TOP or Intent.FLAG_ACTIVITY_CLEAR_TOP
        }
        val pendingFlags = PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        val pendingIntent = PendingIntent.getActivity(this, id, launchIntent, pendingFlags)

        val chimeResId = R.raw.bunkkerrs_chime
        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            Notification.Builder(this, NOTIF_CHANNEL_ID)
        } else {
            @Suppress("DEPRECATION")
            Notification.Builder(this).apply {
                setPriority(Notification.PRIORITY_HIGH)
                setSound(Uri.parse("android.resource://$packageName/$chimeResId"))
            }
        }

        val largeIcon = createAvatarBitmap(senderName, avatarText)

        builder
            .setSmallIcon(R.drawable.ic_notification)
            .setLargeIcon(largeIcon)
            .setContentTitle(title)
            .setContentText(body)
            .setSubText(subtitle)
            .setShowWhen(true)
            .setWhen(System.currentTimeMillis())
            .setColor(0xFF6842F5.toInt())
            .setCategory(Notification.CATEGORY_MESSAGE)
            .setOnlyAlertOnce(false)
            .setAutoCancel(true)
            .setContentIntent(pendingIntent)

        if (body.length > 36) {
            builder.setStyle(
                Notification.BigTextStyle()
                    .bigText(body)
                    .setBigContentTitle(title)
                    .setSummaryText(subtitle)
            )
        }

        nm.notify(id, builder.build())
        return true
    }
}
