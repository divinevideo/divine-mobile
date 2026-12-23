package co.openvine.app

import android.app.Activity
import android.util.Log
import com.aboutyou.dart_packages.sign_in_with_apple.SignInWithApplePlugin
import io.flutter.plugin.common.MethodChannel
import io.mockk.every
import io.mockk.mockkStatic
import io.mockk.unmockkStatic
import org.junit.After
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertThrows
import org.junit.Before
import org.junit.Test

/** Runs the real sign_in_with_apple plugin behind [AppleSignInResultGuard]. */
class AppleSignInResultGuardTest {

    /** Takes one answer and throws on the next, as Flutter's own reply does. */
    private class SingleReplyResult : MethodChannel.Result {
        val replies = mutableListOf<String>()

        override fun success(result: Any?) = reply("success")

        override fun error(code: String, message: String?, details: Any?) = reply(code)

        override fun notImplemented() = reply("notImplemented")

        private fun reply(value: String) {
            check(replies.isEmpty()) { "Reply already submitted" }
            replies += value
        }
    }

    private val plugin = SignInWithApplePlugin()

    @Before
    fun setUp() {
        mockkStatic(Log::class)
        every { Log.w(any<String>(), any<String>(), any<Throwable>()) } returns 0
    }

    @After
    fun tearDown() {
        unmockkStatic(Log::class)
        SignInWithApplePlugin.lastAuthorizationRequestResult = null
        SignInWithApplePlugin.triggerMainActivityToHideChromeCustomTab = null
    }

    private fun closeBrowser(requestCode: Int = APPLE_REQUEST_CODE) {
        AppleSignInResultGuard.deliver(requestCode) {
            plugin.onActivityResult(requestCode, Activity.RESULT_CANCELED, null)
        }
    }

    @Test
    fun `drops the second answer when the browser could not open`() {
        val result = SingleReplyResult()
        SignInWithApplePlugin.lastAuthorizationRequestResult = result
        SignInWithApplePlugin.triggerMainActivityToHideChromeCustomTab = {}
        // What Flutter does when the plugin throws while opening the browser.
        result.error("error", "No Activity found to handle Intent", null)

        closeBrowser()

        assertEquals(listOf("error"), result.replies)
        assertNull(SignInWithApplePlugin.lastAuthorizationRequestResult)
        assertNull(SignInWithApplePlugin.triggerMainActivityToHideChromeCustomTab)
    }

    @Test
    fun `still reports a closed browser as canceled`() {
        val result = SingleReplyResult()
        SignInWithApplePlugin.lastAuthorizationRequestResult = result

        closeBrowser()

        assertEquals(listOf("authorization-error/canceled"), result.replies)
        assertNull(SignInWithApplePlugin.lastAuthorizationRequestResult)
    }

    @Test
    fun `lets the same error through for any other request`() {
        assertThrows(IllegalStateException::class.java) {
            AppleSignInResultGuard.deliver(APPLE_REQUEST_CODE + 1) {
                error("Reply already submitted")
            }
        }
    }

    private companion object {
        /** The plugin keeps its request code private. */
        const val APPLE_REQUEST_CODE = 1001
    }
}
