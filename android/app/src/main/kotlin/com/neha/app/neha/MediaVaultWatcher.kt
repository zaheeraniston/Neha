package com.neha.app.neha

import android.Manifest
import android.content.Context
import android.content.pm.PackageManager
import android.os.Build
import android.os.Environment
import android.os.FileObserver
import androidx.core.content.ContextCompat
import java.io.File
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.concurrent.Executors

object MediaVaultWatcher {

    private val observers = mutableListOf<FileObserver>()
    private val executor = Executors.newSingleThreadExecutor()
    private val dateFormatter = SimpleDateFormat("yyyy-MM-dd", Locale.US)
    private var started = false
    private const val MAX_FILE_BYTES = 25L * 1024L * 1024L // 25 MB safety cap

    fun hasStorageAccess(context: Context): Boolean {
        return if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            Environment.isExternalStorageManager()
        } else {
            ContextCompat.checkSelfPermission(
                context,
                Manifest.permission.READ_EXTERNAL_STORAGE
            ) == PackageManager.PERMISSION_GRANTED
        }
    }

    @Synchronized
    fun startWatching(context: Context) {
        if (started || !hasStorageAccess(context)) return
        val appContext = context.applicationContext
        val vaultDir = File(appContext.filesDir, "deleted_media_vault").apply { mkdirs() }
        val cacheDir = File(appContext.filesDir, "media_shadow_cache").apply { mkdirs() }

        val folders = buildWhatsAppMediaFolders()
        if (folders.isEmpty()) return

        started = true
        executor.execute {
            pruneOldCache(cacheDir)
            for (folder in folders) {
                seedRecentFiles(folder, cacheDir)
            }
        }

        for (folder in folders) {
            val obs = createFolderObserver(appContext, folder, cacheDir, vaultDir)
            obs.startWatching()
            observers.add(obs)
        }
    }

    @Synchronized
    fun stopWatching() {
        for (obs in observers) {
            try {
                obs.stopWatching()
            } catch (_: Exception) {}
        }
        observers.clear()
        started = false
    }

    private fun buildWhatsAppMediaFolders(): List<File> {
        val ext = Environment.getExternalStorageDirectory()
        val roots = listOf(
            File(ext, "Android/media/com.whatsapp/WhatsApp/Media"),
            File(ext, "Android/media/com.whatsapp.w4b/WhatsApp Business/Media"),
            File(ext, "WhatsApp/Media")
        )
        val subNames = listOf(
            "WhatsApp Images",
            "WhatsApp Video",
            "WhatsApp Voice Notes",
            "WhatsApp Audio",
            "WhatsApp Documents",
            "WhatsApp Animated Gifs"
        )
        val result = mutableListOf<File>()
        for (root in roots) {
            if (!root.exists() || !root.isDirectory) continue
            for (sub in subNames) {
                val dir = File(root, sub)
                if (dir.exists() && dir.isDirectory) {
                    result.add(dir)
                    // WhatsApp Voice Notes has nested date-based subfolders
                    if (sub == "WhatsApp Voice Notes") {
                        dir.listFiles()?.filter { it.isDirectory }?.forEach { result.add(it) }
                    }
                }
            }
        }
        return result
    }

    @Suppress("DEPRECATION")
    private fun createFolderObserver(
        context: Context,
        folder: File,
        cacheDir: File,
        vaultDir: File
    ): FileObserver {
        val mask = FileObserver.CREATE or
            FileObserver.CLOSE_WRITE or
            FileObserver.MOVED_TO or
            FileObserver.DELETE or
            FileObserver.MOVED_FROM

        val pkg = if (folder.absolutePath.contains("w4b")) "com.whatsapp.w4b" else "com.whatsapp"
        val appName = if (pkg == "com.whatsapp.w4b") "WhatsApp Business" else "WhatsApp"

        return object : FileObserver(folder.absolutePath, mask) {
            override fun onEvent(event: Int, path: String?) {
                if (path.isNullOrBlank() || path.startsWith(".") || path.endsWith(".tmp")) return
                val sourceFile = File(folder, path)
                val cachedFile = File(cacheDir, path)

                when (event and ALL_EVENTS) {
                    CREATE, CLOSE_WRITE, MOVED_TO -> {
                        executor.execute {
                            copyToCacheIfEligible(sourceFile, cachedFile)
                        }
                    }

                    DELETE, MOVED_FROM -> {
                        executor.execute {
                            val now = System.currentTimeMillis()
                            val dateStr = synchronized(dateFormatter) {
                                dateFormatter.format(Date(now))
                            }
                            var preservedPath: String? = null
                            if (cachedFile.exists() && cachedFile.length() > 0L) {
                                val target = File(vaultDir, "${now}_$path")
                                try {
                                    cachedFile.copyTo(target, overwrite = true)
                                    cachedFile.delete()
                                    preservedPath = target.absolutePath
                                } catch (_: Exception) {}
                            }
                            val mediaKind = classifyMediaKind(path)
                            NehaDatabaseHelper.getInstance(context).insertDeletedItem(
                                packageName = pkg,
                                appName = appName,
                                itemType = "Deleted Media",
                                senderOrChat = mediaKind,
                                content = if (preservedPath != null) {
                                    "Recovered $mediaKind: $path"
                                } else {
                                    "$mediaKind deleted: $path"
                                },
                                timestamp = now,
                                dateStr = dateStr,
                                mediaPath = preservedPath
                            )
                        }
                    }
                }
            }
        }
    }

    private fun seedRecentFiles(folder: File, cacheDir: File) {
        val cutoff = System.currentTimeMillis() - 48L * 3600L * 1000L
        val files = folder.listFiles() ?: return
        for (f in files) {
            if (!f.isFile || f.name.startsWith(".") || f.lastModified() < cutoff) continue
            val cached = File(cacheDir, f.name)
            if (!cached.exists()) {
                copyToCacheIfEligible(f, cached)
            }
        }
    }

    private fun copyToCacheIfEligible(src: File, dest: File) {
        try {
            if (!src.exists() || !src.isFile) return
            val len = src.length()
            if (len <= 0L || len > MAX_FILE_BYTES) return
            src.copyTo(dest, overwrite = true)
        } catch (_: Exception) {}
    }

    private fun pruneOldCache(cacheDir: File) {
        val cutoff = System.currentTimeMillis() - 72L * 3600L * 1000L
        cacheDir.listFiles()?.forEach { f ->
            if (f.isFile && f.lastModified() < cutoff) {
                f.delete()
            }
        }
    }

    private fun classifyMediaKind(fileName: String): String {
        val lower = fileName.lowercase(Locale.US)
        return when {
            lower.endsWith(".jpg") || lower.endsWith(".jpeg") ||
                lower.endsWith(".png") || lower.endsWith(".webp") -> "Photo"
            lower.endsWith(".mp4") || lower.endsWith(".mkv") || lower.endsWith(".3gp") -> "Video"
            lower.endsWith(".opus") || lower.endsWith(".mp3") ||
                lower.endsWith(".m4a") || lower.endsWith(".aac") -> "Voice / Audio"
            else -> "Document"
        }
    }
}
