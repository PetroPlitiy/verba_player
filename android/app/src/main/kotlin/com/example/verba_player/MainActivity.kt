package com.example.verba_player

import android.app.Activity
import android.content.Intent
import android.media.MediaMetadataRetriever
import android.net.Uri
import android.provider.DocumentsContract
import android.provider.OpenableColumns
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.security.MessageDigest
import java.util.concurrent.Executors

/** Storage Access Framework: import a user-selected file or folder to private
 * durable storage, without broad storage permissions or raw SD-card paths. */
class MainActivity : FlutterActivity() {
    private val worker = Executors.newSingleThreadExecutor()
    private var pending: MethodChannel.Result? = null
    private val filesRequest = 4201
    private val folderRequest = 4202

    override fun configureFlutterEngine(engine: FlutterEngine) {
        super.configureFlutterEngine(engine)
        MethodChannel(engine.dartExecutor.binaryMessenger, "verba_player/import")
            .setMethodCallHandler { call, result ->
                if (call.method == "deleteCopy") {
                    try {
                        val path = call.argument<String>("path")
                        if (path != null) {
                            val file = File(path).canonicalFile
                            val root = File(filesDir, "music").canonicalFile
                            // Never delete user's source files or anything outside our import cache.
                            if (file.parentFile == root && file.isFile) file.delete()
                        }
                        result.success(null)
                    } catch (e: Exception) { result.error("DELETE", e.localizedMessage, null) }
                } else if (call.method != "files" && call.method != "folder") {
                    result.notImplemented()
                } else if (pending != null) {
                    result.error("BUSY", "Імпорт уже виконується", null)
                } else {
                    pending = result
                    try {
                        val folder = call.method == "folder"
                        val intent = if (folder) Intent(Intent.ACTION_OPEN_DOCUMENT_TREE) else
                            Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                                addCategory(Intent.CATEGORY_OPENABLE)
                                type = "audio/*"
                                putExtra(Intent.EXTRA_ALLOW_MULTIPLE, true)
                            }
                        intent.addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                        startActivityForResult(intent, if (folder) folderRequest else filesRequest)
                    } catch (e: Exception) {
                        pending = null
                        result.error("PICKER", e.localizedMessage, null)
                    }
                }
            }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode != filesRequest && requestCode != folderRequest) return
        val result = pending ?: return
        if (resultCode != Activity.RESULT_OK || data == null) {
            pending = null
            result.success(null)
            return
        }
        worker.execute {
            try {
                val candidates = linkedSetOf<Uri>()
                var skipped = 0
                if (requestCode == folderRequest) {
                    data.data?.let { tree ->
                        val root = DocumentsContract.getTreeDocumentId(tree)
                        collectAudio(tree, root, candidates, mutableSetOf())
                    }
                } else {
                    data.data?.let { candidates.add(it) }
                    data.clipData?.let { clips ->
                        for (i in 0 until clips.itemCount) candidates.add(clips.getItemAt(i).uri)
                    }
                }
                val tracks = mutableListOf<Map<String, Any?>>()
                val seen = mutableSetOf<String>()
                for (uri in candidates) {
                    try {
                        val track = importTrack(uri)
                        val id = track["id"] as String
                        if (seen.add(id)) tracks.add(track)
                    } catch (e: Exception) { skipped++ }
                }
                runOnUiThread {
                    pending = null
                    result.success(mapOf("tracks" to tracks, "skipped" to skipped))
                }
            } catch (e: Exception) {
                runOnUiThread {
                    pending = null
                    result.error("IMPORT", e.localizedMessage, null)
                }
            }
        }
    }

    private val audioExtensions = setOf("mp3", "wav", "flac", "aac", "ogg", "oga", "m4a", "opus", "amr", "aif", "aiff", "wma")

    private fun collectAudio(tree: Uri, parent: String, target: MutableSet<Uri>, visited: MutableSet<String>) {
        // Avoid cycles with unusual document providers. Android's system picker
        // controls which directory (including SD card) we may access.
        val parents = ArrayDeque<String>()
        parents.add(parent)
        while (parents.isNotEmpty()) {
            val id = parents.removeFirst()
            if (!visited.add(id)) continue
            val children = DocumentsContract.buildChildDocumentsUriUsingTree(tree, id)
            val cols = arrayOf(
                DocumentsContract.Document.COLUMN_DOCUMENT_ID,
                DocumentsContract.Document.COLUMN_MIME_TYPE,
                DocumentsContract.Document.COLUMN_DISPLAY_NAME
            )
            contentResolver.query(children, cols, null, null, null)?.use { cursor ->
                while (cursor.moveToNext()) {
                    val child = cursor.getString(0) ?: continue
                    val mime = cursor.getString(1) ?: ""
                    val name = cursor.getString(2) ?: ""
                    if (mime == DocumentsContract.Document.MIME_TYPE_DIR) {
                        parents.add(child)
                    } else if (mime.startsWith("audio/") || name.substringAfterLast('.', "").lowercase() in audioExtensions) {
                        target.add(DocumentsContract.buildDocumentUriUsingTree(tree, child))
                    }
                }
            } ?: throw IllegalStateException("Папка недоступна")
        }
    }

    private fun importTrack(uri: Uri): Map<String, Any?> {
        val displayName = contentResolver.query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)?.use {
            if (it.moveToFirst()) it.getString(0) else null
        } ?: "Аудіозапис"
        val extension = displayName.substringAfterLast('.', "").lowercase()
        val suffix = if (extension in audioExtensions) ".$extension" else ".audio"
        val dir = File(filesDir, "music")
        if (!dir.exists() && !dir.mkdirs()) throw IllegalStateException("Неможливо створити сховище")
        // Hash the content while copying; importing the same file through a
        // different picker path cannot create a duplicate copy.
        val temp = File.createTempFile("import-", ".tmp", dir)
        val digest = MessageDigest.getInstance("SHA-256")
        try {
            val input = contentResolver.openInputStream(uri) ?: throw IllegalStateException("Файл недоступний")
            input.use { src ->
                temp.outputStream().use { dst ->
                    val buffer = ByteArray(64 * 1024)
                    while (true) {
                        val n = src.read(buffer)
                        if (n < 0) break
                        dst.write(buffer, 0, n)
                        digest.update(buffer, 0, n)
                    }
                }
            }
            if (temp.length() == 0L) throw IllegalStateException("Порожній файл")
            val key = digest.digest().joinToString("") { "%02x".format(it.toInt() and 0xff) }
            val finalFile = File(dir, "$key$suffix")
            if (!finalFile.exists() && !temp.renameTo(finalFile)) throw IllegalStateException("Не вдалося зберегти файл")
            var title = displayName.substringBeforeLast('.', displayName)
            var artist: String? = null
            var album: String? = null
            var duration: Long? = null
            val reader = MediaMetadataRetriever()
            try {
                reader.setDataSource(finalFile.absolutePath)
                reader.extractMetadata(MediaMetadataRetriever.METADATA_KEY_TITLE)?.takeIf { it.isNotBlank() }?.let { title = it }
                artist = reader.extractMetadata(MediaMetadataRetriever.METADATA_KEY_ARTIST)
                album = reader.extractMetadata(MediaMetadataRetriever.METADATA_KEY_ALBUM)
                duration = reader.extractMetadata(MediaMetadataRetriever.METADATA_KEY_DURATION)?.toLongOrNull()
            } catch (_: Exception) {
                // The extension/name is sufficient even when metadata is absent.
            } finally { try { reader.release() } catch (_: Exception) {} }
            return mapOf("id" to key, "uri" to finalFile.absolutePath, "title" to title,
                "artist" to artist, "album" to album, "durationMs" to duration)
        } finally { temp.delete() }
    }
}
