package com.kelompok6.mova

import android.Manifest
import android.content.Intent
import android.content.pm.PackageManager
import android.os.Build
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * MainActivity — menjembatani Flutter dengan MOVA background posture monitoring
 * (foreground service Android) melalui MethodChannel.
 *
 * Nama channel harus sama persis dengan di Dart:
 *   lib/core/background/background_posture_service.dart
 */
class MainActivity : FlutterActivity() {
    private val channelName = "com.kelompok6.mova/background_service"
    private val usageChannelName = "com.kelompok6.mova/usage_stats"

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        // --- Screen Time Monitoring (independen dari pemantauan postur) --------
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, usageChannelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "hasUsageAccess" -> {
                        result.success(UsageStatsBridge.hasUsageAccess(this))
                    }

                    "openUsageAccessSettings" -> {
                        UsageStatsBridge.openUsageAccessSettings(this)
                        result.success(true)
                    }

                    "queryScreenTimeByDay" -> {
                        val days = (call.argument<Int>("days")) ?: 7
                        result.success(UsageStatsBridge.screenTimeByDay(this, days))
                    }

                    "postReminder" -> {
                        val title = call.argument<String>("title") ?: "MOVA"
                        val message = call.argument<String>("message") ?: ""
                        UsageStatsBridge.postReminder(this, title, message)
                        result.success(true)
                    }

                    else -> result.notImplemented()
                }
            }

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "startForegroundService" -> {
                        val intent = Intent(this, MovaForegroundService::class.java).apply {
                            putExtra(
                                "baselineTiltDeg",
                                (call.argument<Double>("baselineTiltDeg")) ?: 60.0
                            )
                            putExtra(
                                "downwardToleranceDeg",
                                (call.argument<Double>("downwardToleranceDeg")) ?: 15.0
                            )
                            putExtra(
                                "level1Seconds",
                                (call.argument<Int>("level1Seconds")) ?: 60
                            )
                            putExtra(
                                "level2Seconds",
                                (call.argument<Int>("level2Seconds")) ?: 180
                            )
                            putExtra(
                                "level3Seconds",
                                (call.argument<Int>("level3Seconds")) ?: 300
                            )
                            putExtra(
                                "repeatCooldownSeconds",
                                (call.argument<Int>("repeatCooldownSeconds")) ?: 300
                            )
                            putExtra(
                                "snoozeSeconds",
                                (call.argument<Int>("snoozeSeconds")) ?: 300
                            )
                            putExtra(
                                "vibrate",
                                (call.argument<Boolean>("vibrate")) ?: true
                            )
                            putExtra(
                                "sound",
                                (call.argument<Boolean>("sound")) ?: false
                            )
                        }
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
                            startForegroundService(intent)
                        } else {
                            startService(intent)
                        }
                        result.success(true)
                    }

                    "stopForegroundService" -> {
                        stopService(Intent(this, MovaForegroundService::class.java))
                        result.success(true)
                    }

                    "isServiceRunning" -> {
                        result.success(MovaForegroundService.isRunning)
                    }

                    "isMonitoringPaused" -> {
                        result.success(MovaForegroundService.isPaused)
                    }

                    "showNotification" -> {
                        val title = call.argument<String>("title") ?: "MOVA"
                        val message = call.argument<String>("message") ?: ""
                        val vibrate = call.argument<Boolean>("vibrate") ?: true
                        MovaForegroundService.postWarning(this, title, message, vibrate, 0)
                        result.success(true)
                    }

                    "requestNotificationPermission" -> {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                            val granted = checkSelfPermission(Manifest.permission.POST_NOTIFICATIONS) ==
                                PackageManager.PERMISSION_GRANTED
                            if (!granted) {
                                requestPermissions(
                                    arrayOf(Manifest.permission.POST_NOTIFICATIONS),
                                    4242
                                )
                            }
                            result.success(granted)
                        } else {
                            result.success(true)
                        }
                    }

                    else -> result.notImplemented()
                }
            }
    }
}
