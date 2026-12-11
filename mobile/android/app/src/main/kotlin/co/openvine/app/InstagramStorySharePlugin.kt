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

/**
 * Serves the content URI Instagram reads a shared story video from.
 *
 * A subclass, so this provider's manifest entry never merges with another
 * plugin's `FileProvider`.
 */
class InstagramStoryShareFileProvider : FileProvider()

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

        private const val INSTAGRAM_PACKAGE = "com.instagram.android"
        private const val ACTION_ADD_TO_STORY = "com.instagram.share.ADD_TO_STORY"
        private const val EXTRA_SOURCE_APPLICATION = "source_application"
        private const val VIDEO_MIME_TYPE = "video/mp4"

        // Matches the provider's authority suffix and path in the manifest
        // and in res/xml/instagram_story_share_paths.xml.
        private const val AUTHORITY_SUFFIX = ".instagram_story_share"
        private const val SHARE_DIR = "instagram_story_share"

        // One file, replaced on each share: Instagram has read the previous
        // video by the time another is shared.
        private const val SHARE_FILE = "story.mp4"

        /** The intent that opens Instagram's story composer on [video]. */
        fun storyIntent(video: Uri?, appId: String?): Intent =
            Intent(ACTION_ADD_TO_STORY).apply {
                setPackage(INSTAGRAM_PACKAGE)
                if (video == null) {
                    type = VIDEO_MIME_TYPE
                } else {
                    setDataAndType(video, VIDEO_MIME_TYPE)
                    addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
                }
                if (appId != null) putExtra(EXTRA_SOURCE_APPLICATION, appId)
            }
    }

    private var channel: MethodChannel? = null
    private var context: Context? = null
    private var activity: Activity? = null
    private var copyExecutor: ExecutorService? = null
    private val mainHandler = Handler(Looper.getMainLooper())

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        context = binding.applicationContext
        copyExecutor = Executors.newSingleThreadExecutor()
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
        if (!isAvailable()) {
            result.error("UNAVAILABLE", "Instagram is not installed", null)
            return
        }
        executor.execute {
            val shared = try {
                copyToShareDir(context, File(path))
            } catch (e: IOException) {
                Log.w(TAG, "Could not copy the video for Instagram", e)
                null
            }
            mainHandler.post {
                if (shared == null) {
                    result.error("FILE_UNREADABLE", "The video file could not be read", null)
                } else {
                    launch(context, shared, appId, result)
                }
            }
        }
    }

    private fun copyToShareDir(context: Context, source: File): File {
        val dir = File(context.cacheDir, SHARE_DIR)
        if (!dir.isDirectory && !dir.mkdirs()) {
            throw IOException("Could not create ${dir.path}")
        }
        val target = File(dir, SHARE_FILE)
        source.copyTo(target, overwrite = true)
        if (target.length() == 0L) throw IOException("The video file is empty")
        return target
    }

    private fun launch(
        context: Context,
        video: File,
        appId: String,
        result: MethodChannel.Result,
    ) {
        val activity = activity
        if (activity == null) {
            result.error("LAUNCH_FAILED", "No activity is available to open Instagram", null)
            return
        }
        try {
            val uri = FileProvider.getUriForFile(
                context,
                context.packageName + AUTHORITY_SUFFIX,
                video,
            )
            activity.grantUriPermission(
                INSTAGRAM_PACKAGE,
                uri,
                Intent.FLAG_GRANT_READ_URI_PERMISSION,
            )
            activity.startActivity(storyIntent(uri, appId))
            result.success(null)
        } catch (e: ActivityNotFoundException) {
            result.error("UNAVAILABLE", "Instagram is not installed", null)
        } catch (e: IllegalArgumentException) {
            // The provider does not serve this path.
            Log.w(TAG, "No content URI for the shared video", e)
            result.error("LAUNCH_FAILED", "The video could not be handed to Instagram", null)
        } catch (e: SecurityException) {
            Log.w(TAG, "Instagram refused the share intent", e)
            result.error("LAUNCH_FAILED", "Instagram did not open", null)
        }
    }
}
