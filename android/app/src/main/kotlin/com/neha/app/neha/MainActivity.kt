package com.neha.app.neha

import android.Manifest
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.Looper
import android.os.PowerManager
import android.provider.Settings
import androidx.core.app.ActivityCompat
import androidx.core.content.FileProvider
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.util.concurrent.Executors

class MainActivity : FlutterActivity() {

    private val channelName = "com.neha.app/activity"
    private val executor = Executors.newSingleThreadExecutor()
    private val mainHandler = Handler(Looper.getMainLooper())
    private var pendingPermResult: MethodChannel.Result? = null
    private val permRequestCode = 1001

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "checkPermissions" -> {
                        val pm = getSystemService(Context.POWER_SERVICE) as PowerManager
                        val ignoringBattery = pm.isIgnoringBatteryOptimizations(packageName)
                        val hasStorage = MediaVaultWatcher.hasStorageAccess(this)
                        if (hasStorage) {
                            MediaVaultWatcher.startWatching(this)
                        }
                        result.success(
                            mapOf(
                                "usageStats" to UsageStatsHelper.hasUsageStatsPermission(this),
                                "notificationListener" to NehaNotificationListener.isNotificationAccessEnabled(this),
                                "accessibility" to NehaAccessibilityService.isAccessibilityEnabled(this),
                                "callLog" to CallLogHelper.hasCallLogPermission(this),
                                "contacts" to CallLogHelper.hasContactsPermission(this),
                                "batteryOptimization" to ignoringBattery,
                                "storageAccess" to hasStorage
                            )
                        )
                    }

                    "openUsageSettings" -> {
                        val intent = Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS).apply {
                            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        }
                        startActivity(intent)
                        result.success(true)
                    }

                    "openNotificationSettings" -> {
                        val intent = Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS).apply {
                            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        }
                        startActivity(intent)
                        result.success(true)
                    }

                    "openAccessibilitySettings" -> {
                        val intent = Intent(Settings.ACTION_ACCESSIBILITY_SETTINGS).apply {
                            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        }
                        startActivity(intent)
                        result.success(true)
                    }

                    "requestIgnoreBatteryOptimization" -> {
                        val intent = Intent(
                            Settings.ACTION_REQUEST_IGNORE_BATTERY_OPTIMIZATIONS,
                            Uri.parse("package:$packageName")
                        ).apply {
                            addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                        }
                        startActivity(intent)
                        result.success(true)
                    }

                    "openAllFilesSettings" -> {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
                            try {
                                val intent = Intent(
                                    Settings.ACTION_MANAGE_APP_ALL_FILES_ACCESS_PERMISSION,
                                    Uri.parse("package:$packageName")
                                ).apply {
                                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                                }
                                startActivity(intent)
                            } catch (_: Exception) {
                                val intent = Intent(Settings.ACTION_MANAGE_ALL_FILES_ACCESS_PERMISSION).apply {
                                    addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                                }
                                startActivity(intent)
                            }
                            result.success(true)
                        } else {
                            pendingPermResult = result
                            ActivityCompat.requestPermissions(
                                this,
                                arrayOf(Manifest.permission.READ_EXTERNAL_STORAGE),
                                permRequestCode
                            )
                        }
                    }

                    "requestRuntimePermissions" -> {
                        val perms = mutableListOf(
                            Manifest.permission.READ_CALL_LOG,
                            Manifest.permission.READ_CONTACTS
                        )
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                            perms.add(Manifest.permission.POST_NOTIFICATIONS)
                        }
                        pendingPermResult = result
                        ActivityCompat.requestPermissions(
                            this,
                            perms.toTypedArray(),
                            permRequestCode
                        )
                    }

                    "getDailyReport" -> {
                        val dateStr = call.argument<String>("dateStr")
                        if (dateStr.isNullOrBlank()) {
                            result.error("INVALID_ARG", "dateStr is required", null)
                            return@setMethodCallHandler
                        }

                        executor.execute {
                            try {
                                val db = NehaDatabaseHelper.getInstance(this)
                                val usageData = UsageStatsHelper.getDailyUsageData(this, dateStr)
                                val callLogs = CallLogHelper.getDailyCallLogs(this, dateStr)
                                val messageLogs = db.getMessagesForDate(dateStr)
                                val activityEvents = db.getActivityEventsForDate(dateStr)
                                val deletedItems = db.getDeletedItemsForDate(dateStr)

                                val payload = mapOf(
                                    "dateStr" to dateStr,
                                    "totalScreenTimeSeconds" to (usageData["totalScreenTimeSeconds"] ?: 0L),
                                    "appSummaries" to (usageData["appSummaries"] ?: emptyList<Any>()),
                                    "appSessions" to (usageData["appSessions"] ?: emptyList<Any>()),
                                    "callLogs" to callLogs,
                                    "messageLogs" to messageLogs,
                                    "activityEvents" to activityEvents,
                                    "deletedItems" to deletedItems
                                )
                                mainHandler.post { result.success(payload) }
                            } catch (e: Exception) {
                                mainHandler.post {
                                    result.error("REPORT_ERROR", e.message, null)
                                }
                            }
                        }
                    }

                    "clearMessageLogs" -> {
                        executor.execute {
                            NehaDatabaseHelper.getInstance(this).clearAllMessages()
                            mainHandler.post { result.success(true) }
                        }
                    }

                    "openPdfFile", "openLocalFile" -> {
                        val path = call.argument<String>("path")
                        val mimeType = call.argument<String>("mimeType") ?: "application/pdf"
                        if (path.isNullOrBlank()) {
                            result.error("INVALID_ARG", "path is required", null)
                            return@setMethodCallHandler
                        }
                        try {
                            val file = File(path)
                            val uri = FileProvider.getUriForFile(
                                this,
                                "${packageName}.fileprovider",
                                file
                            )
                            val intent = Intent(Intent.ACTION_VIEW).apply {
                                setDataAndType(uri, mimeType)
                                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                                addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
                            }
                            startActivity(Intent.createChooser(intent, "Open with"))
                            result.success(true)
                        } catch (e: Exception) {
                            result.error("OPEN_ERROR", e.message, null)
                        }
                    }

                    else -> result.notImplemented()
                }
            }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int,
        permissions: Array<out String>,
        grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == permRequestCode) {
            pendingPermResult?.success(true)
            pendingPermResult = null
        }
    }

    override fun onDestroy() {
        executor.shutdown()
        super.onDestroy()
    }
}
