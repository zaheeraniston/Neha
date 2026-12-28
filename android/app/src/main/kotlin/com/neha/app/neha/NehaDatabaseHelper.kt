package com.neha.app.neha

import android.content.ContentValues
import android.content.Context
import android.database.sqlite.SQLiteDatabase
import android.database.sqlite.SQLiteOpenHelper

class NehaDatabaseHelper(context: Context) :
    SQLiteOpenHelper(context, DATABASE_NAME, null, DATABASE_VERSION) {

    companion object {
        private const val DATABASE_NAME = "neha_logs.db"
        private const val DATABASE_VERSION = 5
        private const val TABLE_MESSAGES = "message_logs"
        private const val TABLE_APP_SESSIONS = "app_sessions"
        private const val TABLE_CALL_LOGS = "call_logs"
        private const val TABLE_ACTIVITY_EVENTS = "activity_events"
        private const val TABLE_DELETED_ITEMS = "deleted_items"

        @Volatile
        private var instance: NehaDatabaseHelper? = null

        fun getInstance(context: Context): NehaDatabaseHelper {
            return instance ?: synchronized(this) {
                instance ?: NehaDatabaseHelper(context.applicationContext).also { instance = it }
            }
        }
    }

    override fun onCreate(db: SQLiteDatabase) {
        db.execSQL(
            """
            CREATE TABLE IF NOT EXISTS $TABLE_MESSAGES (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                package_name TEXT NOT NULL,
                app_name TEXT NOT NULL,
                sender TEXT NOT NULL,
                message TEXT NOT NULL,
                conversation_title TEXT,
                source TEXT DEFAULT 'Notification',
                timestamp INTEGER NOT NULL,
                date_str TEXT NOT NULL,
                dedupe_key TEXT UNIQUE
            )
            """.trimIndent()
        )
        db.execSQL(
            "CREATE INDEX IF NOT EXISTS idx_messages_date ON $TABLE_MESSAGES(date_str, timestamp DESC)"
        )

        db.execSQL(
            """
            CREATE TABLE IF NOT EXISTS $TABLE_APP_SESSIONS (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                package_name TEXT NOT NULL,
                app_name TEXT NOT NULL,
                start_time INTEGER NOT NULL,
                end_time INTEGER NOT NULL,
                duration_seconds INTEGER NOT NULL,
                date_str TEXT NOT NULL,
                dedupe_key TEXT UNIQUE
            )
            """.trimIndent()
        )
        db.execSQL(
            "CREATE INDEX IF NOT EXISTS idx_sessions_date ON $TABLE_APP_SESSIONS(date_str, start_time DESC)"
        )

        db.execSQL(
            """
            CREATE TABLE IF NOT EXISTS $TABLE_CALL_LOGS (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                number TEXT NOT NULL,
                contact_name TEXT NOT NULL,
                call_type TEXT NOT NULL,
                call_source TEXT DEFAULT 'Phone',
                timestamp INTEGER NOT NULL,
                duration_seconds INTEGER NOT NULL,
                date_str TEXT NOT NULL,
                dedupe_key TEXT UNIQUE
            )
            """.trimIndent()
        )
        db.execSQL(
            "CREATE INDEX IF NOT EXISTS idx_calls_date ON $TABLE_CALL_LOGS(date_str, timestamp DESC)"
        )

        db.execSQL(
            """
            CREATE TABLE IF NOT EXISTS $TABLE_ACTIVITY_EVENTS (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                package_name TEXT NOT NULL,
                app_name TEXT NOT NULL,
                event_type TEXT NOT NULL,
                title TEXT NOT NULL,
                details TEXT NOT NULL,
                timestamp INTEGER NOT NULL,
                date_str TEXT NOT NULL,
                dedupe_key TEXT UNIQUE
            )
            """.trimIndent()
        )
        db.execSQL(
            "CREATE INDEX IF NOT EXISTS idx_events_date ON $TABLE_ACTIVITY_EVENTS(date_str, timestamp DESC)"
        )

        db.execSQL(
            """
            CREATE TABLE IF NOT EXISTS $TABLE_DELETED_ITEMS (
                id INTEGER PRIMARY KEY AUTOINCREMENT,
                package_name TEXT NOT NULL,
                app_name TEXT NOT NULL,
                item_type TEXT NOT NULL,
                sender_or_chat TEXT NOT NULL,
                content TEXT NOT NULL,
                media_path TEXT,
                timestamp INTEGER NOT NULL,
                date_str TEXT NOT NULL,
                dedupe_key TEXT UNIQUE
            )
            """.trimIndent()
        )
        db.execSQL(
            "CREATE INDEX IF NOT EXISTS idx_deleted_date ON $TABLE_DELETED_ITEMS(date_str, timestamp DESC)"
        )
    }

    override fun onUpgrade(db: SQLiteDatabase, oldVersion: Int, newVersion: Int) {
        if (oldVersion < 2) {
            try {
                db.execSQL("ALTER TABLE $TABLE_MESSAGES ADD COLUMN source TEXT DEFAULT 'Notification'")
            } catch (_: Exception) {}
        }
        if (oldVersion < 4) {
            try {
                db.execSQL("ALTER TABLE $TABLE_CALL_LOGS ADD COLUMN call_source TEXT DEFAULT 'Phone'")
            } catch (_: Exception) {}
        }
        if (oldVersion < 5) {
            try {
                db.execSQL("ALTER TABLE $TABLE_DELETED_ITEMS ADD COLUMN media_path TEXT")
            } catch (_: Exception) {}
        }
        onCreate(db)
    }

    fun insertMessage(
        packageName: String,
        appName: String,
        sender: String,
        message: String,
        conversationTitle: String?,
        timestamp: Long,
        dateStr: String,
        source: String = "Notification"
    ) {
        val bucket = if (source == "In-App") timestamp / 60000L else timestamp / 4000L
        val dedupeKey = "$source|$packageName|$sender|$message|$bucket"
        val values = ContentValues().apply {
            put("package_name", packageName)
            put("app_name", appName)
            put("sender", sender)
            put("message", message)
            put("conversation_title", conversationTitle)
            put("source", source)
            put("timestamp", timestamp)
            put("date_str", dateStr)
            put("dedupe_key", dedupeKey)
        }
        writableDatabase.insertWithOnConflict(
            TABLE_MESSAGES,
            null,
            values,
            SQLiteDatabase.CONFLICT_IGNORE
        )
    }

    fun findLatestMessageForSender(packageName: String, senderOrChat: String): String? {
        val cursor = readableDatabase.query(
            TABLE_MESSAGES,
            arrayOf("message"),
            "package_name = ? AND (sender = ? OR conversation_title = ?) AND message NOT LIKE '%deleted%'",
            arrayOf(packageName, senderOrChat, senderOrChat),
            null,
            null,
            "timestamp DESC",
            "1"
        )
        cursor.use {
            if (it.moveToFirst()) {
                return it.getString(0)
            }
        }
        return null
    }

    fun insertAppSessionsBatch(sessions: List<Map<String, Any>>, dateStr: String) {
        if (sessions.isEmpty()) return
        val db = writableDatabase
        db.beginTransaction()
        try {
            for (s in sessions) {
                val pkg = s["packageName"] as? String ?: continue
                val appName = s["appName"] as? String ?: pkg
                val startTime = (s["startTime"] as? Number)?.toLong() ?: continue
                val endTime = (s["endTime"] as? Number)?.toLong() ?: continue
                val durSec = (s["durationSeconds"] as? Number)?.toLong() ?: continue
                val dedupeKey = "$pkg|${startTime / 2000L}|${endTime / 2000L}"
                val values = ContentValues().apply {
                    put("package_name", pkg)
                    put("app_name", appName)
                    put("start_time", startTime)
                    put("end_time", endTime)
                    put("duration_seconds", durSec)
                    put("date_str", dateStr)
                    put("dedupe_key", dedupeKey)
                }
                db.insertWithOnConflict(
                    TABLE_APP_SESSIONS,
                    null,
                    values,
                    SQLiteDatabase.CONFLICT_IGNORE
                )
            }
            db.setTransactionSuccessful()
        } finally {
            db.endTransaction()
        }
    }

    fun insertCallLogsBatch(calls: List<Map<String, Any>>, dateStr: String) {
        if (calls.isEmpty()) return
        val db = writableDatabase
        db.beginTransaction()
        try {
            for (c in calls) {
                val number = c["number"] as? String ?: "Unknown"
                val contactName = c["contactName"] as? String ?: number
                val callType = c["callType"] as? String ?: "Incoming"
                val callSource = c["callSource"] as? String ?: "Phone"
                val timestamp = (c["timestamp"] as? Number)?.toLong() ?: continue
                val durSec = (c["durationSeconds"] as? Number)?.toLong() ?: 0L
                val dedupeKey = "$callSource|$number|$callType|${timestamp / 2000L}|$durSec"
                val values = ContentValues().apply {
                    put("number", number)
                    put("contact_name", contactName)
                    put("call_type", callType)
                    put("call_source", callSource)
                    put("timestamp", timestamp)
                    put("duration_seconds", durSec)
                    put("date_str", dateStr)
                    put("dedupe_key", dedupeKey)
                }
                db.insertWithOnConflict(
                    TABLE_CALL_LOGS,
                    null,
                    values,
                    SQLiteDatabase.CONFLICT_IGNORE
                )
            }
            db.setTransactionSuccessful()
        } finally {
            db.endTransaction()
        }
    }

    fun insertAppSession(
        packageName: String,
        appName: String,
        startTime: Long,
        endTime: Long,
        durationSeconds: Long,
        dateStr: String
    ) {
        val dedupeKey = "$packageName|${startTime / 2000L}|${endTime / 2000L}"
        val values = ContentValues().apply {
            put("package_name", packageName)
            put("app_name", appName)
            put("start_time", startTime)
            put("end_time", endTime)
            put("duration_seconds", durationSeconds)
            put("date_str", dateStr)
            put("dedupe_key", dedupeKey)
        }
        writableDatabase.insertWithOnConflict(
            TABLE_APP_SESSIONS,
            null,
            values,
            SQLiteDatabase.CONFLICT_IGNORE
        )
    }

    fun insertCallLog(
        number: String,
        contactName: String,
        callType: String,
        timestamp: Long,
        durationSeconds: Long,
        dateStr: String,
        callSource: String = "Phone"
    ) {
        val dedupeKey = "$callSource|$number|$callType|${timestamp / 2000L}|$durationSeconds"
        val values = ContentValues().apply {
            put("number", number)
            put("contact_name", contactName)
            put("call_type", callType)
            put("call_source", callSource)
            put("timestamp", timestamp)
            put("duration_seconds", durationSeconds)
            put("date_str", dateStr)
            put("dedupe_key", dedupeKey)
        }
        writableDatabase.insertWithOnConflict(
            TABLE_CALL_LOGS,
            null,
            values,
            SQLiteDatabase.CONFLICT_IGNORE
        )
    }

    fun insertActivityEvent(
        packageName: String,
        appName: String,
        eventType: String,
        title: String,
        details: String,
        timestamp: Long,
        dateStr: String
    ) {
        val bucket = timestamp / 3000L
        val dedupeKey = "$packageName|$eventType|$title|$details|$bucket"
        val values = ContentValues().apply {
            put("package_name", packageName)
            put("app_name", appName)
            put("event_type", eventType)
            put("title", title)
            put("details", details)
            put("timestamp", timestamp)
            put("date_str", dateStr)
            put("dedupe_key", dedupeKey)
        }
        writableDatabase.insertWithOnConflict(
            TABLE_ACTIVITY_EVENTS,
            null,
            values,
            SQLiteDatabase.CONFLICT_IGNORE
        )
    }

    fun insertDeletedItem(
        packageName: String,
        appName: String,
        itemType: String,
        senderOrChat: String,
        content: String,
        timestamp: Long,
        dateStr: String,
        mediaPath: String? = null
    ) {
        val bucket = timestamp / 5000L
        val dedupeKey = "$packageName|$itemType|$senderOrChat|$content|$bucket"
        val values = ContentValues().apply {
            put("package_name", packageName)
            put("app_name", appName)
            put("item_type", itemType)
            put("sender_or_chat", senderOrChat)
            put("content", content)
            put("media_path", mediaPath)
            put("timestamp", timestamp)
            put("date_str", dateStr)
            put("dedupe_key", dedupeKey)
        }
        writableDatabase.insertWithOnConflict(
            TABLE_DELETED_ITEMS,
            null,
            values,
            SQLiteDatabase.CONFLICT_IGNORE
        )
    }

    fun getMessagesForDate(dateStr: String): List<Map<String, Any?>> {
        val result = mutableListOf<Map<String, Any?>>()
        val cursor = readableDatabase.query(
            TABLE_MESSAGES,
            arrayOf(
                "id",
                "package_name",
                "app_name",
                "sender",
                "message",
                "conversation_title",
                "source",
                "timestamp",
                "date_str"
            ),
            "date_str = ?",
            arrayOf(dateStr),
            null,
            null,
            "timestamp DESC",
            "800"
        )
        cursor.use {
            while (it.moveToNext()) {
                result.add(
                    mapOf(
                        "id" to it.getLong(0),
                        "packageName" to it.getString(1),
                        "appName" to it.getString(2),
                        "sender" to it.getString(3),
                        "message" to it.getString(4),
                        "conversationTitle" to it.getString(5),
                        "source" to (it.getString(6) ?: "Notification"),
                        "timestamp" to it.getLong(7),
                        "dateStr" to it.getString(8)
                    )
                )
            }
        }
        return result
    }

    fun getStoredAppSessionsForDate(dateStr: String): List<Map<String, Any>> {
        val result = mutableListOf<Map<String, Any>>()
        val cursor = readableDatabase.query(
            TABLE_APP_SESSIONS,
            arrayOf("package_name", "app_name", "start_time", "end_time", "duration_seconds"),
            "date_str = ?",
            arrayOf(dateStr),
            null,
            null,
            "start_time DESC",
            "400"
        )
        cursor.use {
            while (it.moveToNext()) {
                result.add(
                    mapOf(
                        "packageName" to it.getString(0),
                        "appName" to it.getString(1),
                        "startTime" to it.getLong(2),
                        "endTime" to it.getLong(3),
                        "durationSeconds" to it.getLong(4)
                    )
                )
            }
        }
        return result
    }

    fun getStoredCallLogsForDate(dateStr: String): List<Map<String, Any>> {
        val result = mutableListOf<Map<String, Any>>()
        val cursor = readableDatabase.query(
            TABLE_CALL_LOGS,
            arrayOf("id", "number", "contact_name", "call_type", "call_source", "timestamp", "duration_seconds"),
            "date_str = ?",
            arrayOf(dateStr),
            null,
            null,
            "timestamp DESC"
        )
        cursor.use {
            while (it.moveToNext()) {
                result.add(
                    mapOf(
                        "id" to it.getLong(0),
                        "number" to it.getString(1),
                        "contactName" to it.getString(2),
                        "callType" to it.getString(3),
                        "callSource" to (it.getString(4) ?: "Phone"),
                        "timestamp" to it.getLong(5),
                        "durationSeconds" to it.getLong(6)
                    )
                )
            }
        }
        return result
    }

    fun getActivityEventsForDate(dateStr: String): List<Map<String, Any>> {
        val result = mutableListOf<Map<String, Any>>()
        val cursor = readableDatabase.query(
            TABLE_ACTIVITY_EVENTS,
            arrayOf("id", "package_name", "app_name", "event_type", "title", "details", "timestamp"),
            "date_str = ?",
            arrayOf(dateStr),
            null,
            null,
            "timestamp DESC",
            "300"
        )
        cursor.use {
            while (it.moveToNext()) {
                result.add(
                    mapOf(
                        "id" to it.getLong(0),
                        "packageName" to it.getString(1),
                        "appName" to it.getString(2),
                        "eventType" to it.getString(3),
                        "title" to it.getString(4),
                        "details" to it.getString(5),
                        "timestamp" to it.getLong(6)
                    )
                )
            }
        }
        return result
    }

    fun getDeletedItemsForDate(dateStr: String): List<Map<String, Any?>> {
        val result = mutableListOf<Map<String, Any?>>()
        val cursor = readableDatabase.query(
            TABLE_DELETED_ITEMS,
            arrayOf("id", "package_name", "app_name", "item_type", "sender_or_chat", "content", "media_path", "timestamp"),
            "date_str = ?",
            arrayOf(dateStr),
            null,
            null,
            "timestamp DESC"
        )
        cursor.use {
            while (it.moveToNext()) {
                result.add(
                    mapOf(
                        "id" to it.getLong(0),
                        "packageName" to it.getString(1),
                        "appName" to it.getString(2),
                        "itemType" to it.getString(3),
                        "senderOrChat" to it.getString(4),
                        "content" to it.getString(5),
                        "mediaPath" to it.getString(6),
                        "timestamp" to it.getLong(7)
                    )
                )
            }
        }
        return result
    }

    fun clearAllMessages() {
        writableDatabase.delete(TABLE_MESSAGES, null, null)
    }
}
