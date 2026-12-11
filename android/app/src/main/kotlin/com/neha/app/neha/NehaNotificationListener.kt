package com.neha.app.neha

import android.app.Notification
import android.content.ComponentName
import android.content.Context
import android.content.pm.PackageManager
import android.database.ContentObserver
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.os.Parcelable
import android.provider.CallLog
import android.provider.Settings
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.Executors

class NehaNotificationListener : NotificationListenerService() {

    private val dateFormatter = SimpleDateFormat("yyyy-MM-dd", Locale.US)

    private data class ActiveVoipCall(
        val caller: String,
        val callType: String,
        val callSource: String,
        val startTime: Long
    )

    private val activeVoipCalls = ConcurrentHashMap<String, ActiveVoipCall>()
    private val bgExecutor = Executors.newSingleThreadExecutor()
    private var callLogObserver: ContentObserver? = null

    override fun onCreate() {
        super.onCreate()
        registerCallLogObserver()
        MediaVaultWatcher.startWatching(applicationContext)
    }

    override fun onListenerConnected() {
        super.onListenerConnected()
        MediaVaultWatcher.startWatching(applicationContext)
        bgExecutor.execute { CallLogHelper.syncRecentCallsNow(applicationContext) }
    }

    override fun onDestroy() {
        callLogObserver?.let {
            try {
                contentResolver.unregisterContentObserver(it)
            } catch (_: Exception) {}
        }
        MediaVaultWatcher.stopWatching()
        bgExecutor.shutdown()
        super.onDestroy()
    }

    private fun registerCallLogObserver() {
        if (callLogObserver != null) return
        val observer = object : ContentObserver(Handler(Looper.getMainLooper())) {
            override fun onChange(selfChange: Boolean) {
                super.onChange(selfChange)
                bgExecutor.execute {
                    CallLogHelper.syncRecentCallsNow(applicationContext)
                }
            }
        }
        try {
            contentResolver.registerContentObserver(
                CallLog.Calls.CONTENT_URI,
                true,
                observer
            )
            callLogObserver = observer
        } catch (_: Exception) {}
    }

    private val voipPackages = mapOf(
        "com.whatsapp" to "WhatsApp",
        "com.whatsapp.w4b" to "WhatsApp Business",
        "com.facebook.orca" to "Messenger",
        "com.instagram.android" to "Instagram",
        "org.telegram.messenger" to "Telegram"
    )

    companion object {
        fun isNotificationAccessEnabled(context: Context): Boolean {
            val cn = ComponentName(context, NehaNotificationListener::class.java)
            val flat = Settings.Secure.getString(
                context.contentResolver,
                "enabled_notification_listeners"
            ) ?: return false
            return flat.contains(cn.flattenToString())
        }
    }

    override fun onNotificationPosted(sbn: StatusBarNotification?) {
        if (sbn == null) return

        val pkg = sbn.packageName ?: return
        if (pkg == applicationContext.packageName || pkg == "android" || pkg == "com.android.systemui") {
            return
        }

        val notification = sbn.notification ?: return
        val flags = notification.flags
        val extras = notification.extras ?: return
        val appName = resolveAppName(pkg)
        val postTime = if (sbn.postTime > 0) sbn.postTime else System.currentTimeMillis()
        val db = NehaDatabaseHelper.getInstance(applicationContext)

        val title = extras.getCharSequence(Notification.EXTRA_TITLE)?.toString()?.trim()
        val conversationTitle = extras.getCharSequence(Notification.EXTRA_CONVERSATION_TITLE)?.toString()?.trim()
        val bigText = extras.getCharSequence(Notification.EXTRA_BIG_TEXT)?.toString()?.trim()
        val text = extras.getCharSequence(Notification.EXTRA_TEXT)?.toString()?.trim()
        val combinedBody = (if (!bigText.isNullOrEmpty()) bigText else text).orEmpty()

        // Handle VoIP Calls (WhatsApp, Messenger, etc.) even when FLAG_ONGOING_EVENT is set
        if (voipPackages.containsKey(pkg) && isCallNotification(combinedBody, notification.category)) {
            handleVoipCallNotification(pkg, voipPackages[pkg] ?: appName, title, combinedBody, postTime, db)
            return
        }

        if ((flags and Notification.FLAG_ONGOING_EVENT) != 0 ||
            (flags and Notification.FLAG_GROUP_SUMMARY) != 0
        ) {
            return
        }

        var loggedAnyMessagingStyle = false

        @Suppress("DEPRECATION")
        val msgParcelables: Array<Parcelable>? = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
            extras.getParcelableArray(Notification.EXTRA_MESSAGES, Parcelable::class.java)
        } else {
            extras.getParcelableArray(Notification.EXTRA_MESSAGES)
        }

        if (msgParcelables != null && msgParcelables.isNotEmpty()) {
            for (p in msgParcelables) {
                val bundle = p as? Bundle ?: continue
                val msgText = bundle.getCharSequence("text")?.toString()?.trim().orEmpty()
                if (msgText.isEmpty()) continue

                val msgSender = bundle.getCharSequence("sender")?.toString()?.trim()
                    ?: title
                    ?: conversationTitle
                    ?: appName
                val msgTime = bundle.getLong("time", postTime).let { if (it > 0) it else postTime }
                val msgDate = synchronized(dateFormatter) { dateFormatter.format(Date(msgTime)) }

                if (isDeletedNotice(msgText)) {
                    recordDeletedFromNotice(db, pkg, appName, msgSender, msgTime, msgDate)
                    loggedAnyMessagingStyle = true
                    continue
                }

                val isSelfReply = msgSender.equals("You", ignoreCase = true) ||
                    msgSender.equals("Me", ignoreCase = true)
                val displaySender = if (isSelfReply && !conversationTitle.isNullOrEmpty()) {
                    "You -> $conversationTitle"
                } else if (isSelfReply && !title.isNullOrEmpty()) {
                    "You -> $title"
                } else {
                    msgSender
                }
                val sourceTag = if (isSelfReply) "Reply" else "Notification"

                try {
                    db.insertMessage(
                        packageName = pkg,
                        appName = appName,
                        sender = displaySender,
                        message = msgText,
                        conversationTitle = conversationTitle ?: title,
                        timestamp = msgTime,
                        dateStr = msgDate,
                        source = sourceTag
                    )
                    loggedAnyMessagingStyle = true
                } catch (_: Exception) {}
            }
        }

        val textLines = extras.getCharSequenceArray(Notification.EXTRA_TEXT_LINES)
        if (!loggedAnyMessagingStyle && textLines != null && textLines.isNotEmpty()) {
            val dateStr = synchronized(dateFormatter) { dateFormatter.format(Date(postTime)) }
            for (lineCs in textLines) {
                val line = lineCs?.toString()?.trim().orEmpty()
                if (line.isEmpty()) continue
                val sender = title ?: conversationTitle ?: appName
                if (isDeletedNotice(line)) {
                    recordDeletedFromNotice(db, pkg, appName, sender, postTime, dateStr)
                    continue
                }
                try {
                    db.insertMessage(
                        packageName = pkg,
                        appName = appName,
                        sender = sender,
                        message = line,
                        conversationTitle = conversationTitle,
                        timestamp = postTime,
                        dateStr = dateStr,
                        source = "Notification"
                    )
                } catch (_: Exception) {}
            }
            loggedAnyMessagingStyle = true
        }

        if (!loggedAnyMessagingStyle) {
            val sender = (if (!title.isNullOrEmpty()) title else conversationTitle).orEmpty()
            if (sender.isEmpty() && combinedBody.isEmpty()) return

            val dateStr = synchronized(dateFormatter) { dateFormatter.format(Date(postTime)) }
            val resolvedSender = if (sender.isNotEmpty()) sender else appName
            if (isDeletedNotice(combinedBody)) {
                recordDeletedFromNotice(db, pkg, appName, resolvedSender, postTime, dateStr)
                return
            }

            try {
                db.insertMessage(
                    packageName = pkg,
                    appName = appName,
                    sender = resolvedSender,
                    message = combinedBody,
                    conversationTitle = conversationTitle,
                    timestamp = postTime,
                    dateStr = dateStr,
                    source = "Notification"
                )
            } catch (_: Exception) {}
        }
    }

    override fun onNotificationRemoved(sbn: StatusBarNotification?) {
        if (sbn == null) return
        val pkg = sbn.packageName ?: return
        val activeCall = activeVoipCalls.remove(pkg) ?: return
        val now = System.currentTimeMillis()
        val durSec = maxOf(0L, (now - activeCall.startTime) / 1000L)
        if (durSec >= 2L) {
            val dateStr = synchronized(dateFormatter) { dateFormatter.format(Date(activeCall.startTime)) }
            try {
                NehaDatabaseHelper.getInstance(applicationContext).insertCallLog(
                    number = activeCall.callSource,
                    contactName = activeCall.caller,
                    callType = activeCall.callType,
                    timestamp = activeCall.startTime,
                    durationSeconds = durSec,
                    dateStr = dateStr,
                    callSource = activeCall.callSource
                )
            } catch (_: Exception) {}
        }
    }

    private fun isCallNotification(body: String, category: String?): Boolean {
        if (category == Notification.CATEGORY_CALL) return true
        val lower = body.lowercase(Locale.US)
        return lower.contains("voice call") ||
            lower.contains("video call") ||
            lower.contains("incoming call") ||
            lower.contains("ongoing call") ||
            lower.contains("missed call") ||
            lower.contains("calling")
    }

    private fun handleVoipCallNotification(
        pkg: String,
        sourceName: String,
        title: String?,
        body: String,
        postTime: Long,
        db: NehaDatabaseHelper
    ) {
        val lower = body.lowercase(Locale.US)
        val caller = if (!title.isNullOrBlank()) title else sourceName
        val isVideo = lower.contains("video")
        val dateStr = synchronized(dateFormatter) { dateFormatter.format(Date(postTime)) }

        if (lower.contains("missed")) {
            activeVoipCalls.remove(pkg)
            db.insertCallLog(
                number = sourceName,
                contactName = caller,
                callType = if (isVideo) "Missed Video" else "Missed Voice",
                timestamp = postTime,
                durationSeconds = 0L,
                dateStr = dateStr,
                callSource = sourceName
            )
        } else if (lower.contains("ongoing") || lower.contains("in call")) {
            if (!activeVoipCalls.containsKey(pkg)) {
                activeVoipCalls[pkg] = ActiveVoipCall(
                    caller = caller,
                    callType = if (isVideo) "Video Call" else "Voice Call",
                    callSource = sourceName,
                    startTime = postTime
                )
            }
        } else if (lower.contains("incoming")) {
            activeVoipCalls[pkg] = ActiveVoipCall(
                caller = caller,
                callType = if (isVideo) "Incoming Video" else "Incoming Voice",
                callSource = sourceName,
                startTime = postTime
            )
        } else {
            activeVoipCalls.putIfAbsent(
                pkg,
                ActiveVoipCall(
                    caller = caller,
                    callType = if (isVideo) "Outgoing Video" else "Outgoing Voice",
                    callSource = sourceName,
                    startTime = postTime
                )
            )
        }
    }

    private fun isDeletedNotice(text: String): Boolean {
        val lower = text.lowercase(Locale.US)
        return lower.contains("this message was deleted") ||
            lower.contains("you deleted this message") ||
            lower.contains("message was deleted")
    }

    private fun recordDeletedFromNotice(
        db: NehaDatabaseHelper,
        pkg: String,
        appName: String,
        sender: String,
        timestamp: Long,
        dateStr: String
    ) {
        val original = db.findLatestMessageForSender(pkg, sender)
        val isMedia = original != null && isMediaText(original)
        val itemType = if (isMedia) "Deleted Media" else "Deleted Message"
        val content = if (!original.isNullOrBlank()) {
            "Recovered: $original"
        } else {
            "Message was deleted by sender"
        }
        try {
            db.insertDeletedItem(
                packageName = pkg,
                appName = appName,
                itemType = itemType,
                senderOrChat = sender,
                content = content,
                timestamp = timestamp,
                dateStr = dateStr
            )
        } catch (_: Exception) {}
    }

    private fun isMediaText(text: String): Boolean {
        val lower = text.lowercase(Locale.US)
        return lower.contains("photo") ||
            lower.contains("video") ||
            lower.contains("voice message") ||
            lower.contains("audio") ||
            lower.contains("sticker") ||
            lower.contains("gif") ||
            lower.contains("document")
    }

    private fun resolveAppName(packageName: String): String {
        return try {
            val pm = applicationContext.packageManager
            val info = pm.getApplicationInfo(packageName, PackageManager.GET_META_DATA)
            pm.getApplicationLabel(info).toString()
        } catch (_: Exception) {
            packageName
        }
    }
}
