package co.openvine.app

import android.app.Activity
import com.google.android.gms.tasks.OnCompleteListener
import com.google.android.gms.tasks.OnFailureListener
import com.google.android.gms.tasks.OnSuccessListener
import com.google.android.gms.tasks.Task
import com.google.android.play.core.appupdate.AppUpdateInfo
import com.google.android.play.core.appupdate.AppUpdateManager
import com.google.android.play.core.install.model.UpdateAvailability
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.mockk.every
import io.mockk.mockk
import io.mockk.verify
import org.junit.Test

/**
 * JVM coverage for bringing Play's update screen back after the user left
 * Divine while an update it started was still downloading. Play's screen
 * itself needs a device and is not covered.
 */
class PlayAppUpdatePluginTest {
    private val manager = mockk<AppUpdateManager>()
    private val activity = mockk<Activity>()

    /** A plugin as `MainActivity` builds it in a fresh process. */
    private fun freshPlugin(): PlayAppUpdatePlugin {
        val plugin = PlayAppUpdatePlugin { manager }
        plugin.onAttachedToEngine(mockk<FlutterPlugin.FlutterPluginBinding>(relaxed = true))
        plugin.onAttachedToActivity(
            mockk<ActivityPluginBinding> { every { activity } returns this@PlayAppUpdatePluginTest.activity },
        )
        return plugin
    }

    private fun playReports(availability: Int): AppUpdateInfo {
        val info = mockk<AppUpdateInfo> { every { updateAvailability() } returns availability }
        val task = mockk<Task<AppUpdateInfo>>()
        every { task.addOnSuccessListener(any<OnSuccessListener<AppUpdateInfo>>()) } answers {
            firstArg<OnSuccessListener<AppUpdateInfo>>().onSuccess(info)
            task
        }
        every { task.addOnFailureListener(any<OnFailureListener>()) } returns task
        every { manager.appUpdateInfo } returns task
        return info
    }

    /** Play's update screen, open until [close] is called. */
    private inner class UpdateScreen {
        private val closeListeners = mutableListOf<OnCompleteListener<Int>>()
        val task = mockk<Task<Int>>()

        init {
            every { task.addOnCompleteListener(any<OnCompleteListener<Int>>()) } answers {
                closeListeners += firstArg<OnCompleteListener<Int>>()
                task
            }
            every { task.addOnSuccessListener(any<OnSuccessListener<Int>>()) } returns task
            every { task.addOnFailureListener(any<OnFailureListener>()) } returns task
            every { manager.startUpdateFlow(any(), any(), any()) } returns task
        }

        fun close() = closeListeners.forEach { it.onComplete(task) }
    }

    @Test
    fun `a fresh plugin brings back an update Play reports as still in progress`() {
        val info = playReports(UpdateAvailability.DEVELOPER_TRIGGERED_UPDATE_IN_PROGRESS)
        UpdateScreen()

        freshPlugin().resumeInterruptedUpdate()

        verify(exactly = 1) { manager.startUpdateFlow(info, activity, any()) }
    }

    @Test
    fun `does not open Play's screen when no update is in progress`() {
        playReports(UpdateAvailability.UPDATE_AVAILABLE)
        UpdateScreen()

        freshPlugin().resumeInterruptedUpdate()

        verify(exactly = 0) { manager.startUpdateFlow(any(), any(), any()) }
    }

    @Test
    fun `does not open a second screen while Play's screen is still open`() {
        playReports(UpdateAvailability.DEVELOPER_TRIGGERED_UPDATE_IN_PROGRESS)
        UpdateScreen()
        val plugin = freshPlugin()

        plugin.resumeInterruptedUpdate()
        plugin.resumeInterruptedUpdate()

        verify(exactly = 1) { manager.startUpdateFlow(any(), any(), any()) }
    }

    @Test
    fun `opens the screen again once the previous one closed`() {
        playReports(UpdateAvailability.DEVELOPER_TRIGGERED_UPDATE_IN_PROGRESS)
        val screen = UpdateScreen()
        val plugin = freshPlugin()

        plugin.resumeInterruptedUpdate()
        screen.close()
        plugin.resumeInterruptedUpdate()

        verify(exactly = 2) { manager.startUpdateFlow(any(), any(), any()) }
    }
}
