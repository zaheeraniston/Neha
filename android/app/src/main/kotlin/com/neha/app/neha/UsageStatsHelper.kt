package com.neha.app.neha

import android.app.AppOpsManager
import android.app.usage.UsageEvents
import android.app.usage.UsageStatsManager
import android.content.Context
import android.content.pm.PackageManager
import android.os.Process
import java.text.SimpleDateFormat
import java.util.Calendar
import java.util.Locale

object UsageStatsHelper {

    fun hasUsageStatsPermission(context: Context): Boolean {
        val appOps = context.getSystemService(Context.APP_OPS_SERVICE) as AppOpsManager
        val mode = appOps.checkOpNoThrow(
            AppOpsManager.OPSTR_GET_USAGE_STATS,
            Process.myUid(),
            context.packageName
        )
        return mode == AppOpsManager.MODE_ALLOWED
    }

    fun getDayRange(dateStr: String): Pair<Long, Long> {
        val sdf = SimpleDateFormat("yyyy-MM-dd", Locale.US)
        val parsed = sdf.parse(dateStr)
        val cal = Calendar.getInstance()
        if (parsed != null) {
            cal.time = parsed
        }
        cal.set(Calendar.HOUR_OF_DAY, 0)
        cal.set(Calendar.MINUTE, 0)
        cal.set(Calendar.SECOND, 0)
        cal.set(Calendar.MILLISECOND, 0)
        val start = cal.timeInMillis

        cal.set(Calendar.HOUR_OF_DAY, 23)
        cal.set(Calendar.MINUTE, 59)
        cal.set(Calendar.SECOND, 59)
        cal.set(Calendar.MILLISECOND, 999)
        val end = minOf(cal.timeInMillis, System.currentTimeMillis())
        return Pair(start, maxOf(start, end))
    }

    fun getDailyUsageData(context: Context, dateStr: String): Map<String, Any> {
        if (!hasUsageStatsPermission(context)) {
            return mapOf(
                "totalScreenTimeSeconds" to 0L,
                "appSummaries" to emptyList<Map<String, Any>>(),
                "appSessions" to emptyList<Map<String, Any>>()
            )
        }

        val (startTime, endTime) = getDayRange(dateStr)
        if (endTime <= startTime) {
            return mapOf(
                "totalScreenTimeSeconds" to 0L,
                "appSummaries" to emptyList<Map<String, Any>>(),
                "appSessions" to emptyList<Map<String, Any>>()
            )
        }

        val usageStatsManager =
            context.getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager
        val events = usageStatsManager.queryEvents(startTime, endTime)
        val event = UsageEvents.Event()

        val appNameCache = mutableMapOf<String, String>()
        val activeStart = mutableMapOf<String, Long>()
        val sessions = mutableListOf<Map<String, Any>>()
        val totalDurationByPkg = mutableMapOf<String, Long>()
        val launchCountByPkg = mutableMapOf<String, Int>()
        val lastUsedByPkg = mutableMapOf<String, Long>()

        val ignoredPackages = setOf(
            "com.android.systemui",
            "android",
            "com.google.android.apps.nexuslauncher",
            "com.sec.android.app.launcher",
            "com.miui.home",
            "com.oppo.launcher",
            "com.vivo.launcher",
            "com.oneplus.launcher",
            "com.android.launcher",
            "com.android.launcher3"
        )

        while (events.hasNextEvent()) {
            events.getNextEvent(event)
            val pkg = event.packageName ?: continue
            if (ignoredPackages.contains(pkg) || pkg.contains("launcher")) continue

            when (event.eventType) {
                UsageEvents.Event.ACTIVITY_RESUMED,
                UsageEvents.Event.MOVE_TO_FOREGROUND -> {
                    if (!activeStart.containsKey(pkg)) {
                        activeStart[pkg] = event.timeStamp
                        launchCountByPkg[pkg] = (launchCountByPkg[pkg] ?: 0) + 1
                    }
                    lastUsedByPkg[pkg] = maxOf(lastUsedByPkg[pkg] ?: 0L, event.timeStamp)
                }

                UsageEvents.Event.ACTIVITY_PAUSED,
                UsageEvents.Event.MOVE_TO_BACKGROUND -> {
                    val start = activeStart.remove(pkg)
                    if (start != null && event.timeStamp > start) {
                        val durSec = (event.timeStamp - start) / 1000L
                        if (durSec >= 1L) {
                            val appName = resolveAppName(context, pkg, appNameCache)
                            sessions.add(
                                mapOf(
                                    "packageName" to pkg,
                                    "appName" to appName,
                                    "startTime" to start,
                                    "endTime" to event.timeStamp,
                                    "durationSeconds" to durSec
                                )
                            )
                            totalDurationByPkg[pkg] = (totalDurationByPkg[pkg] ?: 0L) + durSec
                        }
                        lastUsedByPkg[pkg] = maxOf(lastUsedByPkg[pkg] ?: 0L, event.timeStamp)
                    }
                }
            }
        }

        // Close any currently open foreground session up to endTime
        for ((pkg, start) in activeStart) {
            if (endTime > start) {
                val durSec = (endTime - start) / 1000L
                if (durSec >= 1L) {
                    val appName = resolveAppName(context, pkg, appNameCache)
                    sessions.add(
                        mapOf(
                            "packageName" to pkg,
                            "appName" to appName,
                            "startTime" to start,
                            "endTime" to endTime,
                            "durationSeconds" to durSec
                        )
                    )
                    totalDurationByPkg[pkg] = (totalDurationByPkg[pkg] ?: 0L) + durSec
                }
            }
        }

        val summaries = totalDurationByPkg.entries
            .sortedByDescending { it.value }
            .map { (pkg, dur) ->
                mapOf(
                    "packageName" to pkg,
                    "appName" to resolveAppName(context, pkg, appNameCache),
                    "totalDurationSeconds" to dur,
                    "launchCount" to (launchCountByPkg[pkg] ?: 1),
                    "lastUsedTime" to (lastUsedByPkg[pkg] ?: 0L)
                )
            }

        val totalScreenTime = totalDurationByPkg.values.sum()
        val sortedSessions = sessions.sortedByDescending { it["startTime"] as Long }

        // Persist sessions permanently in SQLite so Android's 7-14 day window never loses history
        val db = NehaDatabaseHelper.getInstance(context)
        for (s in sortedSessions) {
            db.insertAppSession(
                packageName = s["packageName"] as String,
                appName = s["appName"] as String,
                startTime = s["startTime"] as Long,
                endTime = s["endTime"] as Long,
                durationSeconds = s["durationSeconds"] as Long,
                dateStr = dateStr
            )
        }

        // If Android's UsageStatsManager has already rotated old days, fall back to permanently stored sessions
        val finalSessions = if (sortedSessions.isNotEmpty()) {
            sortedSessions
        } else {
            db.getStoredAppSessionsForDate(dateStr)
        }

        val finalSummaries = if (summaries.isNotEmpty()) {
            summaries
        } else {
            val storedByPkg = mutableMapOf<String, Long>()
            val storedNameByPkg = mutableMapOf<String, String>()
            val storedCountByPkg = mutableMapOf<String, Int>()
            val storedLastByPkg = mutableMapOf<String, Long>()
            for (s in finalSessions) {
                val pkg = s["packageName"] as String
                val dur = (s["durationSeconds"] as Number).toLong()
                val end = (s["endTime"] as Number).toLong()
                storedByPkg[pkg] = (storedByPkg[pkg] ?: 0L) + dur
                storedNameByPkg[pkg] = s["appName"] as String
                storedCountByPkg[pkg] = (storedCountByPkg[pkg] ?: 0) + 1
                storedLastByPkg[pkg] = maxOf(storedLastByPkg[pkg] ?: 0L, end)
            }
            storedByPkg.entries.sortedByDescending { it.value }.map { (pkg, dur) ->
                mapOf(
                    "packageName" to pkg,
                    "appName" to (storedNameByPkg[pkg] ?: pkg),
                    "totalDurationSeconds" to dur,
                    "launchCount" to (storedCountByPkg[pkg] ?: 1),
                    "lastUsedTime" to (storedLastByPkg[pkg] ?: 0L)
                )
            }
        }

        val finalTotal = if (totalScreenTime > 0L) {
            totalScreenTime
        } else {
            finalSessions.sumOf { (it["durationSeconds"] as Number).toLong() }
        }

        return mapOf(
            "totalScreenTimeSeconds" to finalTotal,
            "appSummaries" to finalSummaries,
            "appSessions" to finalSessions
        )
    }

    private fun resolveAppName(
        context: Context,
        packageName: String,
        cache: MutableMap<String, String>
    ): String {
        cache[packageName]?.let { return it }
        val resolved = try {
            val pm = context.packageManager
            val info = pm.getApplicationInfo(packageName, PackageManager.GET_META_DATA)
            pm.getApplicationLabel(info).toString()
        } catch (_: Exception) {
            packageName
        }
        cache[packageName] = resolved
        return resolved
    }
}
