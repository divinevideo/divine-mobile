package co.openvine.app

import android.util.Log
import com.aboutyou.dart_packages.sign_in_with_apple.SignInWithApplePlugin

/**
 * Keeps sign_in_with_apple from crashing the app by answering one sign-in
 * twice.
 *
 * The plugin remembers the pending sign-in before it opens the browser. When
 * no browser can open, Flutter answers Dart with that error, and Android then
 * reports the browser as closed, so the plugin answers again. Dart already has
 * its answer, so the second one is dropped.
 */
// TODO(aboutyou/dart_packages#498): Remove once a plugin release has that fix.
internal object AppleSignInResultGuard {
    private const val TAG = "AppleSignInResultGuard"

    /** `CUSTOM_TABS_REQUEST_CODE`, which the plugin keeps private. */
    private const val APPLE_REQUEST_CODE = 1001

    /** Runs [deliverResult], which hands an activity result to the plugins. */
    fun deliver(requestCode: Int, deliverResult: () -> Unit) {
        try {
            deliverResult()
        } catch (e: IllegalStateException) {
            if (requestCode != APPLE_REQUEST_CODE) throw e
            Log.w(TAG, "Dropped a second answer to one Apple sign-in", e)
            // The plugin throws before it forgets the sign-in, and a leftover
            // one makes every later attempt fail until the app restarts.
            SignInWithApplePlugin.lastAuthorizationRequestResult = null
            SignInWithApplePlugin.triggerMainActivityToHideChromeCustomTab = null
        }
    }
}
