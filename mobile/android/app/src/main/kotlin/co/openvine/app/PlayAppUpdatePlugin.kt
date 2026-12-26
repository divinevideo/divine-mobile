// ABOUTME: Google Play in-app updates for installs from Play: whether Play has a
// ABOUTME: newer version for this device, and Play's full-screen update flow.

package co.openvine.app

import android.app.Activity
import android.content.Context
import android.util.Log
import com.google.android.gms.tasks.Task
import com.google.android.play.core.appupdate.AppUpdateInfo
import com.google.android.play.core.appupdate.AppUpdateManager
import com.google.android.play.core.appupdate.AppUpdateManagerFactory
import com.google.android.play.core.appupdate.AppUpdateOptions
import com.google.android.play.core.install.model.AppUpdateType
import com.google.android.play.core.install.model.UpdateAvailability
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel

/**
 * The Android side of `PlayInAppUpdateService`.
 *
 * Play answers only for an install it made, so Dart calls this for Play
 * installs alone. On a device without the Play Store the check fails and Dart
 * lets the GitHub release decide; the update reports "unavailable" and Dart
 * opens the store link.
 */
class PlayAppUpdatePlugin(
    private val createAppUpdateManager: (Context) -> AppUpdateManager =
        AppUpdateManagerFactory::create,
) : FlutterPlugin,
    ActivityAware,
    MethodChannel.MethodCallHandler {

    companion object {
        private const val CHANNEL = "divine/play_app_update"
        private const val TAG = "PlayAppUpdate"

        private val immediateOptions = AppUpdateOptions.defaultOptions(AppUpdateType.IMMEDIATE)
    }

    private var channel: MethodChannel? = null
    private var appUpdateManager: AppUpdateManager? = null
    private var activity: Activity? = null

    // True while Play's update screen is open, so a resume that arrives
    // before it closes does not open a second one.
    private var updateFlowShowing = false

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        appUpdateManager = createAppUpdateManager(binding.applicationContext)
        channel = MethodChannel(binding.binaryMessenger, CHANNEL).also {
            it.setMethodCallHandler(this)
        }
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel?.setMethodCallHandler(null)
        channel = null
        appUpdateManager = null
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
            "isUpdateAvailable" -> isUpdateAvailable(result)
            "availableVersionCode" -> availableVersionCode(result)
            "startImmediateUpdate" -> startImmediateUpdate(result)
            else -> result.notImplemented()
        }
    }

    private fun isUpdateAvailable(result: MethodChannel.Result) {
        checkForUpdate(result) { update -> result.success(update != null) }
    }

    /** Reports the version code Play would install, or null when it has no newer one. */
    private fun availableVersionCode(result: MethodChannel.Result) {
        checkForUpdate(result) { update -> result.success(update?.availableVersionCode()) }
    }

    /**
     * Asks Play for an update and hands it to [onAnswer], or null when Play has
     * none. Reports to [result] itself when Play cannot tell.
     */
    private fun checkForUpdate(result: MethodChannel.Result, onAnswer: (AppUpdateInfo?) -> Unit) {
        val manager = appUpdateManager
            ?: return result.error("unavailable", "Play update manager is not attached", null)
        manager.appUpdateInfo
            .addOnSuccessListener { info ->
                when (info.updateAvailability()) {
                    UpdateAvailability.UPDATE_AVAILABLE,
                    UpdateAvailability.DEVELOPER_TRIGGERED_UPDATE_IN_PROGRESS,
                    -> onAnswer(info)
                    UpdateAvailability.UPDATE_NOT_AVAILABLE -> onAnswer(null)
                    else -> result.error("unknown", "Play could not tell whether an update is available", null)
                }
            }
            .addOnFailureListener { e ->
                Log.w(TAG, "Play update check failed", e)
                result.error("unavailable", e.message, null)
            }
    }

    private fun startImmediateUpdate(result: MethodChannel.Result) {
        val manager = appUpdateManager ?: return result.success("unavailable")
        manager.appUpdateInfo
            .addOnSuccessListener { info ->
                val activity = activity
                if (activity == null || !canUpdateImmediately(info)) {
                    result.success("unavailable")
                    return@addOnSuccessListener
                }
                launchUpdateFlow(manager, info, activity)
                    .addOnSuccessListener { code ->
                        val outcome = when (code) {
                            Activity.RESULT_OK -> "accepted"
                            Activity.RESULT_CANCELED -> "canceled"
                            // ActivityResult.RESULT_IN_APP_UPDATE_FAILED.
                            else -> "failed"
                        }
                        result.success(outcome)
                    }
                    .addOnFailureListener { e ->
                        Log.w(TAG, "Play update flow failed to start", e)
                        result.success("failed")
                    }
            }
            .addOnFailureListener { e ->
                Log.w(TAG, "Play update check failed before the update", e)
                result.success("unavailable")
            }
    }

    private fun canUpdateImmediately(info: AppUpdateInfo): Boolean {
        val availability = info.updateAvailability()
        // An update already running only needs its screen brought back.
        if (availability == UpdateAvailability.DEVELOPER_TRIGGERED_UPDATE_IN_PROGRESS) return true
        return availability == UpdateAvailability.UPDATE_AVAILABLE &&
            info.isUpdateTypeAllowed(immediateOptions)
    }

    private fun launchUpdateFlow(
        manager: AppUpdateManager,
        info: AppUpdateInfo,
        activity: Activity,
    ): Task<Int> {
        updateFlowShowing = true
        return manager.startUpdateFlow(info, activity, immediateOptions)
            .addOnCompleteListener { updateFlowShowing = false }
    }

    /**
     * Brings back Play's update screen when the user left the app while an
     * update it started was still downloading, as Play asks apps to do.
     *
     * Play keeps that state across process death, so this asks Play on every
     * resume rather than remembering the update in memory: a reclaimed process
     * starts a fresh plugin that knows nothing about it.
     */
    fun resumeInterruptedUpdate() {
        if (updateFlowShowing) return
        val manager = appUpdateManager ?: return
        manager.appUpdateInfo.addOnSuccessListener { info ->
            val activity = activity ?: return@addOnSuccessListener
            if (updateFlowShowing ||
                info.updateAvailability() != UpdateAvailability.DEVELOPER_TRIGGERED_UPDATE_IN_PROGRESS
            ) {
                return@addOnSuccessListener
            }
            launchUpdateFlow(manager, info, activity)
                .addOnFailureListener { e -> Log.w(TAG, "Play update flow failed to resume", e) }
        }
    }
}
