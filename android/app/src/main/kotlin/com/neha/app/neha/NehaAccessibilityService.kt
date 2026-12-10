package com.neha.app.neha

import android.accessibilityservice.AccessibilityService
import android.content.ComponentName
import android.content.Context
import android.content.pm.PackageManager
import android.provider.Settings
import android.view.accessibility.AccessibilityEvent
import android.view.accessibility.AccessibilityNodeInfo
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale

class NehaAccessibilityService : AccessibilityService() {

    private val dateFormatter = SimpleDateFormat("yyyy-MM-dd", Locale.US)
    private var currentPkg: String? = null
    private var currentStartTime: Long = 0L
    private var lastContentScanTime: Long = 0L
    private var lastTypedText: String = ""
    private var lastTypedPkg: String = ""
    private var lastTypedTime: Long = 0L

    private val messagingPackages = setOf(
        "com.whatsapp",
        "com.whatsapp.w4b",
        "com.facebook.orca",
        "com.instagram.android",
        "org.telegram.messenger",
        "com.google.android.apps.messaging",
        "com.snapchat.android"
    )

    companion object {
        fun isAccessibilityEnabled(context: Context): Boolean {
            val expected = ComponentName(context, NehaAccessibilityService::class.java)
                .flattenToString()
            val enabledServices = Settings.Secure.getString(
                context.contentResolver,
                Settings.Secure.ENABLED_ACCESSIBILITY_SERVICES
            ) ?: return false
            return enabledServices.split(':').any { it.equals(expected, ignoreCase = true) }
        }
    }

    override fun onAccessibilityEvent(event: AccessibilityEvent?) {
        if (event == null) return
        val pkg = event.packageName?.toString() ?: return
        if (pkg == applicationContext.packageName ||
            pkg == "com.android.systemui" ||
            pkg == "android"
        ) {
            return
        }

        val now = System.currentTimeMillis()
        val appName = resolveAppName(pkg)

        when (event.eventType) {
            AccessibilityEvent.TYPE_WINDOW_STATE_CHANGED -> {
                handleAppSwitch(pkg, appName, now)
                val screenName = event.className?.toString()?.substringAfterLast('.') ?: ""
                if (screenName.isNotEmpty() && !screenName.startsWith("FrameLayout")) {
                    logActivityEvent(
                        pkg = pkg,
                        appName = appName,
                        eventType = "Screen",
                        title = "Opened $appName ($screenName)",
                        details = extractChatTitle(rootInActiveWindow) ?: "Screen active",
                        timestamp = now
                    )
                }
                if (messagingPackages.contains(pkg)) {
                    scanMessagingWindow(pkg, appName, now)
                }
            }

            AccessibilityEvent.TYPE_VIEW_TEXT_CHANGED -> {
                if (event.isPassword) return
                val text = event.text?.joinToString(" ")?.trim().orEmpty()
                val isPlaceholder = isInputPlaceholder(text)

                if (messagingPackages.contains(pkg)) {
                    // If user had typed a message and the input just cleared -> message was sent!
                    if ((text.isEmpty() || isPlaceholder) &&
                        lastTypedPkg == pkg &&
                        lastTypedText.isNotEmpty() &&
                        (now - lastTypedTime) < 15000L
                    ) {
                        recordSentReply(pkg, appName, lastTypedText, now)
                        lastTypedText = ""
                    } else if (text.isNotEmpty() && !isPlaceholder) {
                        lastTypedText = text
                        lastTypedPkg = pkg
                        lastTypedTime = now
                    }
                } else if (text.length >= 3 && !isPlaceholder) {
                    // Capture searches / URLs / text inputs in other apps (e.g. Chrome, YouTube)
                    logActivityEvent(
                        pkg = pkg,
                        appName = appName,
                        eventType = "Typed",
                        title = "Input in $appName",
                        details = text.take(180),
                        timestamp = now
                    )
                }
            }

            AccessibilityEvent.TYPE_VIEW_CLICKED -> {
                val desc = event.contentDescription?.toString()?.trim().orEmpty()
                val txt = event.text?.joinToString(" ")?.trim().orEmpty()
                val resId = event.source?.viewIdResourceName?.lowercase(Locale.US).orEmpty()

                val lowerCombined = "${desc.lowercase(Locale.US)} ${txt.lowercase(Locale.US)} $resId"

                if (messagingPackages.contains(pkg) &&
                    lastTypedText.isNotEmpty() &&
                    (lowerCombined.contains("send") || lowerCombined.contains("reply"))
                ) {
                    recordSentReply(pkg, appName, lastTypedText, now)
                    lastTypedText = ""
                } else {
                    val label = if (txt.isNotEmpty()) txt else desc
                    if (label.length in 2..80 && !isUiNoise(label)) {
                        logActivityEvent(
                            pkg = pkg,
                            appName = appName,
                            eventType = "Action",
                            title = "Tapped in $appName",
                            details = label,
                            timestamp = now
                        )
                    }
                }
            }

            AccessibilityEvent.TYPE_WINDOW_CONTENT_CHANGED -> {
                if (messagingPackages.contains(pkg) && (now - lastContentScanTime) > 1500L) {
                    lastContentScanTime = now
                    scanMessagingWindow(pkg, appName, now)
                }
            }
        }
    }

    private fun recordSentReply(pkg: String, appName: String, messageText: String, now: Long) {
        val chatTitle = extractChatTitle(rootInActiveWindow) ?: "Chat"
        val senderLabel = "You -> $chatTitle"
        saveInAppMessage(
            pkg = pkg,
            appName = appName,
            sender = senderLabel,
            message = messageText,
            timestamp = now,
            source = "Reply"
        )
        logActivityEvent(
            pkg = pkg,
            appName = appName,
            eventType = "Reply",
            title = "Replied in $appName to $chatTitle",
            details = messageText,
            timestamp = now
        )
    }

    private fun handleAppSwitch(newPkg: String, newAppName: String, now: Long) {
        val prevPkg = currentPkg
        if (prevPkg != null && prevPkg != newPkg && currentStartTime > 0L) {
            val durSec = (now - currentStartTime) / 1000L
            if (durSec >= 1L) {
                val dateStr = synchronized(dateFormatter) { dateFormatter.format(Date(currentStartTime)) }
                try {
                    NehaDatabaseHelper.getInstance(applicationContext).insertAppSession(
                        packageName = prevPkg,
                        appName = resolveAppName(prevPkg),
                        startTime = currentStartTime,
                        endTime = now,
                        durationSeconds = durSec,
                        dateStr = dateStr
                    )
                } catch (_: Exception) {}
            }
        }
        if (prevPkg != newPkg) {
            currentPkg = newPkg
            currentStartTime = now
            logActivityEvent(
                pkg = newPkg,
                appName = newAppName,
                eventType = "App",
                title = "Switched to $newAppName",
                details = newPkg,
                timestamp = now
            )
        }
    }

    private fun scanMessagingWindow(pkg: String, appName: String, now: Long) {
        val root = rootInActiveWindow ?: return
        val chatTitle = extractChatTitle(root) ?: return
        val messages = mutableListOf<String>()
        collectVisibleTexts(root, messages, depth = 0)

        val recentLines = messages
            .filter { it.length >= 2 && it != chatTitle && !isUiNoise(it) }
            .takeLast(8)

        for (line in recentLines) {
            saveInAppMessage(
                pkg = pkg,
                appName = appName,
                sender = chatTitle,
                message = line,
                timestamp = now,
                source = "In-App"
            )
        }
    }

    private fun extractChatTitle(root: AccessibilityNodeInfo?): String? {
        if (root == null) return null
        val candidates = mutableListOf<String>()
        findTopTexts(root, candidates, depth = 0)
        return candidates.firstOrNull { it.length in 2..45 && !isUiNoise(it) }
    }

    private fun findTopTexts(
        node: AccessibilityNodeInfo,
        out: MutableList<String>,
        depth: Int
    ) {
        if (depth > 5 || out.size >= 5) return
        if (!node.isPassword) {
            val txt = node.text?.toString()?.trim()
            if (!txt.isNullOrEmpty() && node.className?.toString()?.contains("TextView") == true) {
                out.add(txt)
            }
        }
        for (i in 0 until node.childCount) {
            val child = node.getChild(i) ?: continue
            findTopTexts(child, out, depth + 1)
        }
    }

    private fun collectVisibleTexts(
        node: AccessibilityNodeInfo,
        out: MutableList<String>,
        depth: Int
    ) {
        if (depth > 14 || out.size >= 40) return
        if (node.isPassword) return

        val className = node.className?.toString().orEmpty()
        if (className.contains("TextView") && !className.contains("EditText")) {
            val txt = node.text?.toString()?.trim()
            if (!txt.isNullOrEmpty() && txt.length <= 500) {
                out.add(txt)
            }
        }
        for (i in 0 until node.childCount) {
            val child = node.getChild(i) ?: continue
            collectVisibleTexts(child, out, depth + 1)
        }
    }

    private fun isInputPlaceholder(text: String): Boolean {
        val lower = text.lowercase(Locale.US)
        return lower == "message" ||
            lower == "type a message" ||
            lower == "aa" ||
            lower == "write a message..."
    }

    private fun isUiNoise(text: String): Boolean {
        val lower = text.lowercase(Locale.US)
        if (lower == "type a message" || lower == "message" || lower == "online" ||
            lower == "typing..." || lower == "today" || lower == "yesterday" ||
            lower == "send" || lower == "search" || lower == "back" ||
            lower == "more options" || lower == "attach" || lower == "camera"
        ) {
            return true
        }
        if (Regex("^\\d{1,2}:\\d{2}(\\s?(am|pm))?$").matches(lower)) {
            return true
        }
        return false
    }

    private fun saveInAppMessage(
        pkg: String,
        appName: String,
        sender: String,
        message: String,
        timestamp: Long,
        source: String
    ) {
        val dateStr = synchronized(dateFormatter) { dateFormatter.format(Date(timestamp)) }
        try {
            NehaDatabaseHelper.getInstance(applicationContext).insertMessage(
                packageName = pkg,
                appName = appName,
                sender = sender,
                message = message,
                conversationTitle = sender,
                timestamp = timestamp,
                dateStr = dateStr,
                source = source
            )
        } catch (_: Exception) {}
    }

    private fun logActivityEvent(
        pkg: String,
        appName: String,
        eventType: String,
        title: String,
        details: String,
        timestamp: Long
    ) {
        val dateStr = synchronized(dateFormatter) { dateFormatter.format(Date(timestamp)) }
        try {
            NehaDatabaseHelper.getInstance(applicationContext).insertActivityEvent(
                packageName = pkg,
                appName = appName,
                eventType = eventType,
                title = title,
                details = details,
                timestamp = timestamp,
                dateStr = dateStr
            )
        } catch (_: Exception) {}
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

    override fun onInterrupt() {}
}
