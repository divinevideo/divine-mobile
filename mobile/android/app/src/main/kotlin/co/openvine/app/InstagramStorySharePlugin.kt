// ABOUTME: Hands a video to Instagram's story composer with Instagram's own share intent.
// ABOUTME: Copies the video into a cache folder Instagram may read through a content URI.

package co.openvine.app

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Context
import android.content.Intent
import android.net.Uri
import android.os.Handler
import android.os.Looper
import android.util.Log
import androidx.core.content.FileProvider
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.IOException
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors
import java.util.concurrent.TimeUnit

/**
 * Serves the content URI Instagram reads a shared story video from.
 *
 * A subclass, so this provider's manifest entry never merges with another
 * plugin's `FileProvider`.
 */
class InstagramStoryShareFileProvider : FileProvider()

/**
 * The folder under the app's cache directory that
 * [InstagramStoryShareFileProvider] serves, as named in
 * `res/xml/instagram_story_share_paths.xml`.
 */
internal const val INSTAGRAM_STORY_SHARE_DIR = "instagram_story_share"

/** Follows the application id in the provider's authority in the manifest. */
internal const val INSTAGRAM_STORY_SHARE_AUTHORITY_SUFFIX = ".instagram_story_share"

private const val SHARE_FILE_PREFIX = "story-"
private val SHARE_FILE_MAX_AGE_MS = TimeUnit.MINUTES.toMillis(5)

/**
 * Names the watermarked copy `WatermarkDownloadService` renders straight into
 * the app's cache directory, `watermarked_<micros>.mp4`.
 */
internal const val WATERMARKED_RENDER_PREFIX = "watermarked_"
internal const val WATERMARKED_RENDER_EXTENSION = ".mp4"

/**
 * The parts of Instagram's `ADD_TO_STORY` intent that are plain values, kept
 * apart from the `Intent` so the contract is checked on the JVM.
 */
internal data class InstagramStoryIntentSpec(
    val action: String,
    val targetPackage: String,
    val mimeType: String,
    val extras: Map<String, String>,
    val flags: Int,
)

/**
 * What Instagram's story composer is asked to open. [appId] names the sharing
 * app to Instagram; the lookup for whether Instagram is installed has none.
 * Only an intent that [sharesVideo] grants Instagram read access to it.
 */
internal fun instagramStoryIntentSpec(
    appId: String?,
    sharesVideo: Boolean,
): InstagramStoryIntentSpec =
    InstagramStoryIntentSpec(
        action = "com.instagram.share.ADD_TO_STORY",
        targetPackage = "com.instagram.android",
        mimeType = "video/mp4",
        extras = if (appId == null) emptyMap() else mapOf("source_application" to appId),
        flags = if (sharesVideo) Intent.FLAG_GRANT_READ_URI_PERMISSION else 0,
    )

/**
 * Removes the share copies in [dir] that have expired, leaving any other file
 * there alone.
 */
internal fun deleteExpiredInstagramStoryShareCopies(dir: File) {
    val staleBefore = System.currentTimeMillis() - SHARE_FILE_MAX_AGE_MS
    dir.listFiles()?.forEach { file ->
        if (file.name.startsWith(SHARE_FILE_PREFIX) && file.extension == "mp4" &&
            file.lastModified() < staleBefore
        ) {
            file.delete()
        }
    }
}

/**
 * Copies [source] to the file Instagram reads a shared story from, under
 * [cacheDir]. Each handoff gets its own URI so a previous grant cannot read
 * the new video. Expired copies are removed first, as they are when the
 * engine attaches.
 *
 * @throws IOException when the folder cannot be created, or [source] is
 *   missing, unreadable or empty.
 */
@Throws(IOException::class)
internal fun copyToInstagramStoryShareDir(cacheDir: File, source: File): File {
    val dir = File(cacheDir, INSTAGRAM_STORY_SHARE_DIR)
    if (!dir.isDirectory && !dir.mkdirs()) {
        throw IOException("Could not create ${dir.path}")
    }
    deleteExpiredInstagramStoryShareCopies(dir)
    val target = File.createTempFile(SHARE_FILE_PREFIX, ".mp4", dir)
    try {
        source.inputStream().use { input ->
            target.outputStream().use { output -> input.copyTo(output) }
        }
        if (target.length() == 0L) throw IOException("The video file is empty")
    } catch (e: Exception) {
        target.delete()
        throw e
    }
    return target
}

/**
 * Whether [file] is a watermarked render directly in [cacheDir], the only file
 * the share hands to Instagram. Both are resolved first, so neither `..` nor a
 * symlink can pass off another file, such as a decrypted DM video in a folder
 * under the cache, as one.
 */
internal fun isWatermarkedRender(cacheDir: File, file: File): Boolean =
    try {
        val target = file.canonicalFile
        target.parentFile == cacheDir.canonicalFile &&
            target.name.startsWith(WATERMARKED_RENDER_PREFIX) &&
            target.name.endsWith(WATERMARKED_RENDER_EXTENSION)
    } catch (e: IOException) {
        false
    }

/**
 * What went wrong, as the message of the error Dart receives. Dart logs it,
 * and that log is what a bug report carries: logcat is not captured.
 */
internal fun instagramStoryShareErrorDetail(e: Throwable): String =
    "${e.javaClass.simpleName}: ${e.message}"

/**
 * The Android side of `InstagramStoryShareService`.
 *
 * Instagram's `ADD_TO_STORY` intent takes the story background as a content
 * URI, so the video is first copied into a cache folder that
 * [InstagramStoryShareFileProvider] serves. Instagram then shows it in its
 * story composer; nothing is published until the user posts the story there.
 */
class InstagramStorySharePlugin :
    FlutterPlugin,
    ActivityAware,
    MethodChannel.MethodCallHandler {

    companion object {
        private const val CHANNEL = "divine/instagram_story_share"
        private const val TAG = "InstagramStoryShare"

        /** The intent that opens Instagram's story composer on [video]. */
        internal fun storyIntent(video: Uri?, appId: String?): Intent {
            val spec = instagramStoryIntentSpec(appId, sharesVideo = video != null)
            return Intent(spec.action).apply {
                setPackage(spec.targetPackage)
                if (video == null) {
                    type = spec.mimeType
                } else {
                    setDataAndType(video, spec.mimeType)
                }
                addFlags(spec.flags)
                spec.extras.forEach { (name, value) -> putExtra(name, value) }
            }
        }
    }

    private var channel: MethodChannel? = null
    private var context: Context? = null
    private var activity: Activity? = null
    private var copyExecutor: ExecutorService? = null
    private val mainHandler = Handler(Looper.getMainLooper())

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        val context = binding.applicationContext
        this.context = context
        copyExecutor = Executors.newSingleThreadExecutor().also { executor ->
            // The last share's copy otherwise stays until a later share.
            executor.execute {
                try {
                    deleteExpiredInstagramStoryShareCopies(
                        File(context.cacheDir, INSTAGRAM_STORY_SHARE_DIR),
                    )
                } catch (e: RuntimeException) {
                    Log.w(TAG, "Could not remove expired story share copies", e)
                }
            }
        }
        channel = MethodChannel(binding.binaryMessenger, CHANNEL).also {
            it.setMethodCallHandler(this)
        }
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel?.setMethodCallHandler(null)
        channel = null
        copyExecutor?.shutdown()
        copyExecutor = null
        context = null
    }

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        activity = binding.activity
    }

    override fun onDetachedFromActivityForConfigChanges() {
        activity = null
    }

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) {
        activity = binding.activity
    }

    override fun onDetachedFromActivity() {
        activity = null
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "isAvailable" -> result.success(isAvailable())
            "shareVideo" -> shareVideo(
                path = call.argument<String>("path"),
                appId = call.argument<String>("appId"),
                result = result,
            )
            else -> result.notImplemented()
        }
    }

    // True only when Instagram is installed: the manifest's <queries> entry
    // makes its package visible to this lookup.
    private fun isAvailable(): Boolean {
        val packageManager = context?.packageManager ?: return false
        return storyIntent(video = null, appId = null).resolveActivity(packageManager) != null
    }

    private fun shareVideo(path: String?, appId: String?, result: MethodChannel.Result) {
        val context = context
        val executor = copyExecutor
        if (path.isNullOrEmpty() || appId.isNullOrEmpty() || context == null || executor == null) {
            result.error("INVALID_ARGUMENT", "A video path and an app id are required", null)
            return
        }
        if (!isWatermarkedRender(context.cacheDir, File(path))) {
            result.error("INVALID_ARGUMENT", "The video is not the app's watermarked render", null)
            return
        }
        if (!isAvailable()) {
            result.error("UNAVAILABLE", "Instagram is not installed", null)
            return
        }
        executor.execute {
            try {
                val shared = copyToInstagramStoryShareDir(context.cacheDir, File(path))
                postReply { launch(context, shared, appId, result) }
            } catch (e: Throwable) {
                // IOException for a failed copy. An Error is caught too, so
                // Dart always gets a reply instead of waiting forever.
                Log.w(TAG, "Could not copy the video for Instagram", e)
                postReply {
                    result.error("FILE_UNREADABLE", instagramStoryShareErrorDetail(e), null)
                }
            }
        }
    }

    /** Replies on the main thread, unless the engine detached during the copy. */
    private fun postReply(reply: () -> Unit) {
        mainHandler.post {
            if (channel != null) reply()
        }
    }

    private fun launch(
        context: Context,
        video: File,
        appId: String,
        result: MethodChannel.Result,
    ) {
        val activity = activity
        if (activity == null) {
            video.delete()
            result.error("LAUNCH_FAILED", "No activity is available to open Instagram", null)
            return
        }
        try {
            val uri = FileProvider.getUriForFile(
                context,
                "${context.packageName}$INSTAGRAM_STORY_SHARE_AUTHORITY_SUFFIX",
                video,
            )
            // The intent grants access to its background URI for the receiving activity.
            activity.startActivity(storyIntent(uri, appId))
            result.success(null)
        } catch (e: ActivityNotFoundException) {
            video.delete()
            result.error("UNAVAILABLE", instagramStoryShareErrorDetail(e), null)
        } catch (e: RuntimeException) {
            video.delete()
            // IllegalArgumentException when the provider does not serve the
            // path, SecurityException when Instagram refuses the intent.
            // Anything else is answered too, not left to crash the app.
            Log.w(TAG, "Could not hand the video to Instagram", e)
            result.error("LAUNCH_FAILED", instagramStoryShareErrorDetail(e), null)
        }
    }
}
