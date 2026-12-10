package com.neha.app.neha

import android.app.Notification
import android.content.ComponentName
import android.content.Context
import android.content.pm.PackageManager
import android.os.Build
import android.os.Bundle
import android.os.Parcelable
import android.provider.Settings
import android.service.notification.NotificationListenerService
import android.service.notification.StatusBarNotification
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

class NehaNotificationListener : NotificationListenerService() {

    private val dateFormatter = SimpleDateFormat("yyyy-MM-dd", Locale.US)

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
        if ((flags and Notification.FLAG_ONGOING_EVENT) != 0 ||
            (flags and Notification.FLAG_GROUP_SUMMARY) != 0
        ) {
            return
        }

        val extras = notification.extras ?: return
        val appName = resolveAppName(pkg)
        val postTime = if (sbn.postTime > 0) sbn.postTime else System.currentTimeMillis()
        val db = NehaDatabaseHelper.getInstance(applicationContext)

        val title = extras.getCharSequence(Notification.EXTRA_TITLE)?.toString()?.trim()
        val conversationTitle = extras.getCharSequence(Notification.EXTRA_CONVERSATION_TITLE)?.toString()?.trim()
        val bigText = extras.getCharSequence(Notification.EXTRA_BIG_TEXT)?.toString()?.trim()
        val text = extras.getCharSequence(Notification.EXTRA_TEXT)?.toString()?.trim()

        var loggedAnyMessagingStyle = false

        // 1. Extract MessagingStyle array (captures individual messages + inline notification replies)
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

        // 2. Extract InboxStyle lines if present (multi-message summaries)
        val textLines = extras.getCharSequenceArray(Notification.EXTRA_TEXT_LINES)
        if (!loggedAnyMessagingStyle && textLines != null && textLines.isNotEmpty()) {
            val dateStr = synchronized(dateFormatter) { dateFormatter.format(Date(postTime)) }
            for (lineCs in textLines) {
                val line = lineCs?.toString()?.trim().orEmpty()
                if (line.isEmpty()) continue
                try {
                    db.insertMessage(
                        packageName = pkg,
                        appName = appName,
                        sender = title ?: conversationTitle ?: appName,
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

        // 3. Fallback to standard notification title + text
        if (!loggedAnyMessagingStyle) {
            val messageBody = (if (!bigText.isNullOrEmpty()) bigText else text).orEmpty()
            val sender = (if (!title.isNullOrEmpty()) title else conversationTitle).orEmpty()
            if (sender.isEmpty() && messageBody.isEmpty()) return

            val dateStr = synchronized(dateFormatter) { dateFormatter.format(Date(postTime)) }
            try {
                db.insertMessage(
                    packageName = pkg,
                    appName = appName,
                    sender = if (sender.isNotEmpty()) sender else appName,
                    message = messageBody,
                    conversationTitle = conversationTitle,
                    timestamp = postTime,
                    dateStr = dateStr,
                    source = "Notification"
                )
            } catch (_: Exception) {}
        }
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
