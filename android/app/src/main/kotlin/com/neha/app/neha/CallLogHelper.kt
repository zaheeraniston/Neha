package com.neha.app.neha

import android.Manifest
import android.content.Context
import android.content.pm.PackageManager
import android.provider.CallLog
import androidx.core.content.ContextCompat
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

object CallLogHelper {

    fun syncRecentCallsNow(context: Context) {
        if (!hasCallLogPermission(context)) return
        val sdf = SimpleDateFormat("yyyy-MM-dd", Locale.US)
        val todayStr = sdf.format(Date())
        getDailyCallLogs(context, todayStr)
    }

    fun hasCallLogPermission(context: Context): Boolean {
        return ContextCompat.checkSelfPermission(
            context,
            Manifest.permission.READ_CALL_LOG
        ) == PackageManager.PERMISSION_GRANTED
    }

    fun hasContactsPermission(context: Context): Boolean {
        return ContextCompat.checkSelfPermission(
            context,
            Manifest.permission.READ_CONTACTS
        ) == PackageManager.PERMISSION_GRANTED
    }

    fun getDailyCallLogs(context: Context, dateStr: String): List<Map<String, Any>> {
        if (!hasCallLogPermission(context)) {
            return emptyList()
        }

        val (startTime, endTime) = UsageStatsHelper.getDayRange(dateStr)
        val result = mutableListOf<Map<String, Any>>()

        val projection = arrayOf(
            CallLog.Calls._ID,
            CallLog.Calls.NUMBER,
            CallLog.Calls.CACHED_NAME,
            CallLog.Calls.TYPE,
            CallLog.Calls.DATE,
            CallLog.Calls.DURATION
        )

        val selection = "${CallLog.Calls.DATE} >= ? AND ${CallLog.Calls.DATE} <= ?"
        val selectionArgs = arrayOf(startTime.toString(), endTime.toString())

        try {
            val cursor = context.contentResolver.query(
                CallLog.Calls.CONTENT_URI,
                projection,
                selection,
                selectionArgs,
                "${CallLog.Calls.DATE} DESC"
            )

            cursor?.use {
                val idIdx = it.getColumnIndex(CallLog.Calls._ID)
                val numIdx = it.getColumnIndex(CallLog.Calls.NUMBER)
                val nameIdx = it.getColumnIndex(CallLog.Calls.CACHED_NAME)
                val typeIdx = it.getColumnIndex(CallLog.Calls.TYPE)
                val dateIdx = it.getColumnIndex(CallLog.Calls.DATE)
                val durIdx = it.getColumnIndex(CallLog.Calls.DURATION)

                while (it.moveToNext()) {
                    val id = if (idIdx >= 0) it.getLong(idIdx) else 0L
                    val number = if (numIdx >= 0) it.getString(numIdx) ?: "Unknown" else "Unknown"
                    val cachedName = if (nameIdx >= 0) it.getString(nameIdx) else null
                    val rawType = if (typeIdx >= 0) it.getInt(typeIdx) else CallLog.Calls.INCOMING_TYPE
                    val timestamp = if (dateIdx >= 0) it.getLong(dateIdx) else 0L
                    val duration = if (durIdx >= 0) it.getLong(durIdx) else 0L

                    val callType = when (rawType) {
                        CallLog.Calls.INCOMING_TYPE -> "Incoming"
                        CallLog.Calls.OUTGOING_TYPE -> "Outgoing"
                        CallLog.Calls.MISSED_TYPE -> "Missed"
                        CallLog.Calls.REJECTED_TYPE -> "Rejected"
                        CallLog.Calls.BLOCKED_TYPE -> "Blocked"
                        else -> "Other"
                    }

                    val entry = mapOf(
                        "id" to id,
                        "number" to number,
                        "contactName" to (if (!cachedName.isNullOrBlank()) cachedName else number),
                        "callType" to callType,
                        "callSource" to "Phone",
                        "timestamp" to timestamp,
                        "durationSeconds" to duration
                    )
                    result.add(entry)
                    NehaDatabaseHelper.getInstance(context).insertCallLog(
                        number = number,
                        contactName = entry["contactName"] as String,
                        callType = callType,
                        timestamp = timestamp,
                        durationSeconds = duration,
                        dateStr = dateStr,
                        callSource = "Phone"
                    )
                }
            }
        } catch (_: SecurityException) {
            return NehaDatabaseHelper.getInstance(context).getStoredCallLogsForDate(dateStr)
        }

        // Always return from SQLite so Phone + WhatsApp calls + previously deleted dialer calls are all preserved!
        val stored = NehaDatabaseHelper.getInstance(context).getStoredCallLogsForDate(dateStr)
        return if (stored.isNotEmpty()) stored else result
    }
}
