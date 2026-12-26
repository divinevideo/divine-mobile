// ABOUTME: Picks where a library backup is saved or read from with the Storage Access
// ABOUTME: Framework, and streams its bytes in chunks so no copy is ever made.

package co.openvine.app

import android.app.Activity
import android.content.ContentResolver
import android.content.Intent
import android.net.Uri
import android.os.Handler
import android.os.Looper
import android.provider.DocumentsContract
import android.provider.OpenableColumns
import android.util.Log
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import io.flutter.plugin.common.PluginRegistry
import java.io.Closeable
import java.io.FileNotFoundException
import java.io.InputStream
import java.io.OutputStream
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors

/**
 * The Android side of `LibraryBackupFiles` (#11841).
 *
 * A backup can be gigabytes, and the user may keep it on a cloud provider,
 * so it is never copied into app storage: Dart writes and reads it through
 * this channel a chunk at a time, straight to and from the document the
 * user picked. Every stream lives on one executor thread, which keeps the
 * reads and writes of a document in order and off the main thread.
 */
class LibraryBackupFilesPlugin :
    FlutterPlugin,
    ActivityAware,
    MethodChannel.MethodCallHandler,
    PluginRegistry.ActivityResultListener {

    companion object {
        private const val CHANNEL = "divine/library_backup_files"
        private const val TAG = "LibraryBackupFiles"

        // FragmentActivity only accepts request codes in the lower 16 bits.
        private const val REQUEST_CODE_CREATE = 7462
        private const val REQUEST_CODE_OPEN = 7463
        private const val MIME_TYPE = "application/octet-stream"
        private const val MAX_READ_BYTES = 4 * 1024 * 1024
    }

    private class OpenStream(val uri: String, val stream: Closeable)

    private var channel: MethodChannel? = null
    private var resolver: ContentResolver? = null
    private var activityBinding: ActivityPluginBinding? = null
    private var pendingResult: MethodChannel.Result? = null
    private var pendingRequest = 0
    private var executor: ExecutorService? = null
    private val mainHandler = Handler(Looper.getMainLooper())

    // Touched only on the executor thread.
    private val streams = HashMap<Int, OpenStream>()
    private var nextHandle = 1

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        resolver = binding.applicationContext.contentResolver
        executor = Executors.newSingleThreadExecutor()
        channel = MethodChannel(binding.binaryMessenger, CHANNEL).also {
            it.setMethodCallHandler(this)
        }
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel?.setMethodCallHandler(null)
        channel = null
        executor?.execute { closeAll { true } }
        executor?.shutdown()
        executor = null
        resolver = null
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        activityBinding = binding
        binding.addActivityResultListener(this)
    }

    // A pick survives a configuration change: the result reaches the
    // recreated activity, which re-registers this listener.
    override fun onDetachedFromActivityForConfigChanges() = releaseActivity()

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) =
        onAttachedToActivity(binding)

    override fun onDetachedFromActivity() {
        releaseActivity()
        // No activity is left to deliver the result, so the pick ends
        // unchosen rather than blocking every later pick.
        pendingResult?.success(null)
        pendingResult = null
    }

    private fun releaseActivity() {
        activityBinding?.removeActivityResultListener(this)
        activityBinding = null
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "createExport" -> startPicker(
                Intent(Intent.ACTION_CREATE_DOCUMENT).apply {
                    addCategory(Intent.CATEGORY_OPENABLE)
                    type = MIME_TYPE
                    putExtra(Intent.EXTRA_TITLE, call.argument<String>("fileName"))
                },
                REQUEST_CODE_CREATE,
                result,
            )
            "pickImport" -> startPicker(
                Intent(Intent.ACTION_OPEN_DOCUMENT).apply {
                    addCategory(Intent.CATEGORY_OPENABLE)
                    // Providers label the file differently, so every file can be
                    // picked and Dart checks that it is a backup.
                    type = "*/*"
                },
                REQUEST_CODE_OPEN,
                result,
            )
            "openWrite" -> withUri(call, result) { uri ->
                open(uri) { openTruncated(Uri.parse(uri)) }
            }
            "openRead" -> withUri(call, result) { uri ->
                open(uri) { resolver().openInputStream(Uri.parse(uri)) }
            }
            "write" -> onExecutor(result) {
                val stream = streamOf(call) as? OutputStream
                    ?: throw IllegalStateException("not open for writing")
                stream.write(call.argument<ByteArray>("bytes")!!)
                null
            }
            "read" -> onExecutor(result) {
                val stream = streamOf(call) as? InputStream
                    ?: throw IllegalStateException("not open for reading")
                readUpTo(stream, call.argument<Int>("count") ?: MAX_READ_BYTES)
            }
            "closeWrite", "closeRead" -> onExecutor(result) {
                streams.remove(call.argument<Int>("handle"))?.stream?.close()
                null
            }
            "finishExport" -> withUri(call, result) { uri ->
                closeAll { it.uri == uri }
                true
            }
            "discardExport" -> withUri(call, result) { uri ->
                closeAll { it.uri == uri }
                try {
                    DocumentsContract.deleteDocument(resolver(), Uri.parse(uri))
                } catch (e: Exception) {
                    // The document stays with the provider; the user can delete it.
                    Log.w(TAG, "Deleting an unfinished backup failed", e)
                }
                null
            }
            "releaseImport" -> withUri(call, result) { uri ->
                closeAll { it.uri == uri }
                null
            }
            else -> result.notImplemented()
        }
    }

    private fun startPicker(intent: Intent, requestCode: Int, result: MethodChannel.Result) {
        val activity = activityBinding?.activity
        if (activity == null) {
            result.error("NO_ACTIVITY", "No activity is available to open the picker.", null)
            return
        }
        if (pendingResult != null) {
            result.error("ALREADY_ACTIVE", "A backup pick is already in progress.", null)
            return
        }
        pendingResult = result
        pendingRequest = requestCode
        try {
            @Suppress("DEPRECATION")
            activity.startActivityForResult(intent, requestCode)
        } catch (e: Exception) {
            // A failed launch must release the pick, or every later one fails.
            pendingResult = null
            result.error("NO_PICKER", e.message, null)
        }
    }

    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
        if (requestCode != REQUEST_CODE_CREATE && requestCode != REQUEST_CODE_OPEN) return false
        val result = pendingResult ?: return true
        if (requestCode != pendingRequest) return true
        pendingResult = null

        val uri = data?.data
        if (resultCode != Activity.RESULT_OK || uri == null) {
            result.success(null)
            return true
        }
        if (requestCode == REQUEST_CODE_CREATE) {
            result.success(mapOf("uri" to uri.toString()))
            return true
        }
        onExecutor(result) {
            mapOf("uri" to uri.toString(), "name" to displayNameOf(uri))
        }
        return true
    }

    private fun displayNameOf(uri: Uri): String =
        resolver().query(uri, arrayOf(OpenableColumns.DISPLAY_NAME), null, null, null)
            ?.use { cursor ->
                if (cursor.moveToFirst()) cursor.getString(0) else null
            }
            ?: uri.lastPathSegment
            ?: ""

    private fun open(uri: String, opener: () -> Closeable?): Int {
        val stream = opener() ?: throw IllegalStateException("the provider returned no stream")
        val handle = nextHandle++
        streams[handle] = OpenStream(uri, stream)
        return handle
    }

    /**
     * A stream that replaces what [uri] held. Mode "w" need not truncate, so
     * a backup saved over a larger one would keep that one's last bytes and
     * no longer open. A provider that does not offer "wt" gets "w".
     */
    private fun openTruncated(uri: Uri): OutputStream? =
        try {
            resolver().openOutputStream(uri, "wt")
        } catch (e: FileNotFoundException) {
            Log.w(TAG, "The provider does not truncate on open: ${e.javaClass.simpleName}")
            resolver().openOutputStream(uri, "w")
        } catch (e: IllegalArgumentException) {
            Log.w(TAG, "The provider does not truncate on open: ${e.javaClass.simpleName}")
            resolver().openOutputStream(uri, "w")
        }

    private fun streamOf(call: MethodCall): Closeable? =
        streams[call.argument<Int>("handle")]?.stream

    /** Up to [count] bytes, fewer only at the end of [stream]. */
    private fun readUpTo(stream: InputStream, count: Int): ByteArray {
        val buffer = ByteArray(count.coerceIn(1, MAX_READ_BYTES))
        var filled = 0
        while (filled < buffer.size) {
            val read = stream.read(buffer, filled, buffer.size - filled)
            if (read < 0) break
            filled += read
        }
        return if (filled == buffer.size) buffer else buffer.copyOf(filled)
    }

    private fun closeAll(matching: (OpenStream) -> Boolean) {
        val iterator = streams.entries.iterator()
        while (iterator.hasNext()) {
            val open = iterator.next().value
            if (!matching(open)) continue
            iterator.remove()
            try {
                open.stream.close()
            } catch (e: Exception) {
                Log.w(TAG, "Closing a backup stream failed", e)
            }
        }
    }

    private fun resolver(): ContentResolver =
        resolver ?: throw IllegalStateException("detached from the engine")

    private fun withUri(call: MethodCall, result: MethodChannel.Result, work: (String) -> Any?) {
        val uri = call.argument<String>("uri")
        if (uri == null) {
            result.error("NO_URI", "The call names no document.", null)
            return
        }
        onExecutor(result) { work(uri) }
    }

    private fun onExecutor(result: MethodChannel.Result, work: () -> Any?) {
        val executor = executor
        if (executor == null) {
            result.error("DETACHED", "The plugin is detached from the engine.", null)
            return
        }
        executor.execute {
            try {
                val value = work()
                postReply { result.success(value) }
            } catch (e: Throwable) {
                // IOException from the provider, SecurityException when access was
                // revoked. An Error is caught too, so Dart always gets a reply.
                Log.w(TAG, "A backup file operation failed", e)
                postReply { result.error("IO", e.javaClass.simpleName, null) }
            }
        }
    }

    /** Replies on the main thread, unless the engine detached meanwhile. */
    private fun postReply(reply: () -> Unit) {
        mainHandler.post {
            if (channel != null) reply()
        }
    }
}
