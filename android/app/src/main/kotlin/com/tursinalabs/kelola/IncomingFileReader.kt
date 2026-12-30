package com.tursinalabs.kelola

import android.content.ContentResolver
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.OpenableColumns
import android.system.ErrnoException
import android.system.Os
import java.io.ByteArrayOutputStream
import java.io.File
import java.io.InputStream

/**
 * M60.2: reads a `.kelola` handoff file handed to Kelola by VIEW ("Open
 * with") or SEND (share sheet). The bytes stay in memory and go to Dart on
 * `com.tursinalabs.kelola/incoming_file`; nothing is written or imported
 * here. Only `content:` and `file:` URIs are read, never one of Kelola's own
 * files, and reading stops past [MAX_BYTES]. No storage permission is used:
 * a URI the sender did not grant simply fails to open.
 */
object IncomingFileReader {
    /** Same as `kHandoffMaxFileBytes` in Dart (16 MiB). */
    const val MAX_BYTES = 16 * 1024 * 1024

    private const val EXTENSION = ".kelola"

    /** VIEW of a content/file URI, or SEND with a stream. */
    fun isFileIntent(intent: Intent?): Boolean {
        if (intent == null) return false
        if (intent.flags and Intent.FLAG_ACTIVITY_LAUNCHED_FROM_HISTORY != 0) {
            // Reopened from Recents: the file was already offered once.
            return false
        }
        return when (intent.action) {
            Intent.ACTION_VIEW -> intent.data?.scheme?.lowercase() in SCHEMES
            Intent.ACTION_SEND -> streamOf(intent) != null
            else -> false
        }
    }

    /** `{bytes: ByteArray}` or `{problem: tooLarge|unreadable|notKelola}`. */
    fun read(context: Context, intent: Intent): Map<String, Any> {
        val uri = when (intent.action) {
            Intent.ACTION_VIEW -> intent.data
            Intent.ACTION_SEND -> streamOf(intent)
            else -> null
        } ?: return problem("unreadable")
        return try {
            readUri(context, uri)
        } catch (e: Exception) {
            // SecurityException, FileNotFoundException, provider errors.
            problem("unreadable")
        }
    }

    private val SCHEMES = setOf(ContentResolver.SCHEME_CONTENT, ContentResolver.SCHEME_FILE)

    /** The shared file of a SEND intent; null when the extras can't be read. */
    fun streamOf(intent: Intent): Uri? =
        try {
            if (Build.VERSION.SDK_INT >= 33) {
                intent.getParcelableExtra(Intent.EXTRA_STREAM, Uri::class.java)
            } else {
                @Suppress("DEPRECATION")
                intent.getParcelableExtra(Intent.EXTRA_STREAM) as? Uri
            }
        } catch (e: RuntimeException) {
            // BadParcelableException: an extra of a class Kelola doesn't have.
            null
        }

    private fun problem(name: String): Map<String, Any> = mapOf("problem" to name)

    private fun readUri(context: Context, uri: Uri): Map<String, Any> {
        val name: String?
        val declaredSize: Long?
        // For file: URIs, the canonical file that passed the own-directory
        // check is the one opened, so a link cannot be swapped in between.
        var checkedFile: File? = null
        when (uri.scheme?.lowercase()) {
            ContentResolver.SCHEME_CONTENT -> {
                // `user@authority` names the same provider: Android drops the
                // user part before it looks the provider up.
                val authority = uri.authority?.substringAfterLast('@')
                    ?: return problem("unreadable")
                val own = context.packageName
                if (authority == own || authority.startsWith("$own.")) {
                    // One of Kelola's own providers: never read our files.
                    return problem("unreadable")
                }
                val meta = queryMeta(context, uri)
                name = meta.first ?: uri.lastPathSegment
                declaredSize = meta.second
            }
            ContentResolver.SCHEME_FILE -> {
                val path = uri.path ?: return problem("unreadable")
                val file = File(path).canonicalFile
                if (isOwnFile(context, file)) {
                    return problem("unreadable")
                }
                name = file.name
                declaredSize = file.length()
                checkedFile = file
            }
            else -> return problem("unreadable")
        }
        if (name == null || !name.lowercase().endsWith(EXTENSION)) {
            return problem("notKelola")
        }
        if (declaredSize != null && declaredSize > MAX_BYTES) {
            return problem("tooLarge")
        }
        val input = checkedFile?.inputStream()
            ?: context.contentResolver.openInputStream(uri)
            ?: return problem("unreadable")
        val bytes = input.use { readCapped(it) } ?: return problem("tooLarge")
        return mapOf("bytes" to bytes)
    }

    /**
     * True when [file] is one of [ownDirs] or inside one. Also compared by
     * device and inode: Android 11+ bind mounts /data/data on /data/user/0,
     * so one directory can have two canonical paths.
     */
    private fun isOwnFile(context: Context, file: File): Boolean {
        val own = ownDirs(context)
        val ownIds = own.mapNotNull { fileId(it) }
        return generateSequence(file) { it.parentFile }.any {
            it.path in own || fileId(it.path) in ownIds
        }
    }

    /** Device and inode; null when [path] can't be looked up. */
    private fun fileId(path: String): Pair<Long, Long>? =
        try {
            Os.stat(path).let { it.st_dev to it.st_ino }
        } catch (e: ErrnoException) {
            null
        }

    /** Kelola's private directories, canonical. */
    private fun ownDirs(context: Context): List<String> {
        val dirs = mutableListOf(File(context.applicationInfo.dataDir))
        context.createDeviceProtectedStorageContext().dataDir?.let { dirs.add(it) }
        context.getExternalFilesDir(null)?.parentFile?.let { dirs.add(it) }
        return dirs.map { it.canonicalPath }
    }

    private fun queryMeta(context: Context, uri: Uri): Pair<String?, Long?> {
        context.contentResolver.query(
            uri,
            arrayOf(OpenableColumns.DISPLAY_NAME, OpenableColumns.SIZE),
            null,
            null,
            null,
        )?.use { c ->
            if (c.moveToFirst()) {
                val ni = c.getColumnIndex(OpenableColumns.DISPLAY_NAME)
                val si = c.getColumnIndex(OpenableColumns.SIZE)
                val n = if (ni >= 0 && !c.isNull(ni)) c.getString(ni) else null
                val s = if (si >= 0 && !c.isNull(si)) c.getLong(si) else null
                return n to s
            }
        }
        return null to null
    }

    /**
     * Reads at most [MAX_BYTES]; returns null as soon as one byte more is
     * seen, without reading the rest.
     */
    fun readCapped(input: InputStream): ByteArray? {
        val out = ByteArrayOutputStream()
        val buf = ByteArray(64 * 1024)
        var total = 0
        while (true) {
            // Never ask for more than one byte past the cap.
            val want = minOf(buf.size, MAX_BYTES + 1 - total)
            val n = input.read(buf, 0, want)
            if (n < 0) break
            total += n
            if (total > MAX_BYTES) return null
            out.write(buf, 0, n)
        }
        return out.toByteArray()
    }
}
