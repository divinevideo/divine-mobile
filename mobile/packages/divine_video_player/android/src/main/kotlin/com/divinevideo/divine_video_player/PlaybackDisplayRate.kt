package com.divinevideo.divine_video_player

import android.annotation.SuppressLint
import android.app.Activity
import android.os.Build
import android.os.Handler
import android.view.MotionEvent
import android.view.Surface
import android.view.SurfaceHolder
import android.view.View
import android.view.ViewGroup
import io.flutter.embedding.android.FlutterSurfaceView

/**
 * Lets a 120 Hz display drop to 60 Hz while a video plays and nobody touches
 * the screen (#11765).
 *
 * Media3 declares the video's frame rate on the surface it renders into, but
 * for texture output that is an ImageReader or a SurfaceTexture, neither of
 * them a display layer, so the hint never reaches the compositor. The only
 * layer on screen is Flutter's SurfaceView, and the engine declares no rate
 * for it, so an adaptive display keeps it at its peak rate for as long as a
 * frame changes.
 *
 * While a texture player plays, this declares [PASSIVE_PLAYBACK_FPS] on that
 * layer through [DisplayRateTarget]. A touch withdraws the declaration until
 * [TOUCH_RELEASE_HOLD_MS] after the last finger lifts, so a swipe and the page
 * snap or fling after it keep the full rate.
 */
internal class PlaybackDisplayRate(private val handler: Handler) {

    private val playingPlayers = mutableSetOf<Int>()
    private var target: DisplayRateTarget? = null
    private var touching = false
    private var holdingAfterTouch = false

    private val endTouchHold = Runnable {
        holdingAfterTouch = false
        update()
    }

    /** Whether the display is currently asked for [PASSIVE_PLAYBACK_FPS]. */
    var isDeclared = false
        private set

    fun setPlaying(playerId: Int, playing: Boolean) {
        val changed = if (playing) playingPlayers.add(playerId) else playingPlayers.remove(playerId)
        if (changed) update()
    }

    fun attach(target: DisplayRateTarget) {
        detach()
        this.target = target
        target.start(onTouch = ::onTouch, onSurfaceCreated = ::onSurfaceCreated)
        update()
    }

    fun detach() {
        val previous = target ?: return
        target = null
        handler.removeCallbacks(endTouchHold)
        touching = false
        holdingAfterTouch = false
        if (isDeclared) previous.declare(false)
        isDeclared = false
        previous.stop()
    }

    /**
     * Any event but the end of a gesture counts as touching: the listener may
     * be installed while a finger is already down, and then the first event it
     * sees is a move.
     */
    fun onTouch(action: Int) {
        if (action == MotionEvent.ACTION_UP || action == MotionEvent.ACTION_CANCEL) {
            if (!touching) return
            touching = false
            holdingAfterTouch = true
            handler.removeCallbacks(endTouchHold)
            handler.postDelayed(endTouchHold, TOUCH_RELEASE_HOLD_MS)
        } else {
            if (touching) return
            touching = true
            holdingAfterTouch = false
            handler.removeCallbacks(endTouchHold)
        }
        update()
    }

    /** A new surface carries no declaration, so the wanted one is made again. */
    private fun onSurfaceCreated() {
        isDeclared = false
        update()
    }

    private fun update() {
        val wanted = playingPlayers.isNotEmpty() && !touching && !holdingAfterTouch
        if (wanted == isDeclared) return
        val current = target ?: return
        // A declaration that reached no surface is made again with the next
        // change, or when the surface is created.
        isDeclared = current.declare(wanted) && wanted
    }

    companion object {
        /**
         * The rate asked for during passive playback: an exact multiple of the
         * 30 fps Divine records at, so every video frame stays on screen for
         * two refreshes.
         */
        const val PASSIVE_PLAYBACK_FPS = 60f

        /**
         * How long the full rate stays after the last finger lifts, which
         * covers the feed's page snap and most of a fling.
         */
        const val TOUCH_RELEASE_HOLD_MS = 1_000L
    }
}

/** The display layer [PlaybackDisplayRate] declares a frame rate on. */
internal interface DisplayRateTarget {
    /** Starts reporting touch actions and newly created surfaces. */
    fun start(onTouch: (Int) -> Unit, onSurfaceCreated: () -> Unit)

    /** Stops what [start] began. */
    fun stop()

    /**
     * Declares [PlaybackDisplayRate.PASSIVE_PLAYBACK_FPS] on the layer, or
     * clears it. Returns false when no surface took the change.
     */
    fun declare(passivePlayback: Boolean): Boolean
}

/**
 * Declares the rate on the [FlutterSurfaceView] in [activity]'s window and
 * watches touches on the FlutterView that hosts it.
 *
 * The view is looked up when needed, not when attached: plugins attach to the
 * Activity before the FlutterFragment creates its view. A view that has left
 * the window is looked up again with the next declaration.
 */
internal class FlutterSurfaceDisplayRateTarget(private val activity: Activity) :
    DisplayRateTarget {

    private var onTouch: ((Int) -> Unit)? = null
    private var onSurfaceCreated: (() -> Unit)? = null
    private var surfaceView: FlutterSurfaceView? = null
    private var touchHost: View? = null

    private val surfaceCallback = object : SurfaceHolder.Callback {
        override fun surfaceCreated(holder: SurfaceHolder) {
            onSurfaceCreated?.invoke()
        }

        override fun surfaceChanged(holder: SurfaceHolder, format: Int, width: Int, height: Int) {
            // Intentional no-op: a resize keeps the surface and its declaration.
        }

        override fun surfaceDestroyed(holder: SurfaceHolder) {
            // Intentional no-op: the declaration goes with the surface.
        }
    }

    // Only observes: returning false leaves the event to FlutterView.
    @SuppressLint("ClickableViewAccessibility")
    private val touchListener = View.OnTouchListener { _, event ->
        onTouch?.invoke(event.actionMasked)
        false
    }

    override fun start(onTouch: (Int) -> Unit, onSurfaceCreated: () -> Unit) {
        this.onTouch = onTouch
        this.onSurfaceCreated = onSurfaceCreated
        resolveSurfaceView()
    }

    override fun stop() {
        unhook()
        onTouch = null
        onSurfaceCreated = null
    }

    override fun declare(passivePlayback: Boolean): Boolean {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.R) return false
        val surface = resolveSurfaceView()?.holder?.surface ?: return false
        if (!surface.isValid) return false
        return try {
            if (passivePlayback) {
                surface.setFrameRate(
                    PlaybackDisplayRate.PASSIVE_PLAYBACK_FPS,
                    Surface.FRAME_RATE_COMPATIBILITY_FIXED_SOURCE,
                )
            } else {
                surface.setFrameRate(0f, Surface.FRAME_RATE_COMPATIBILITY_DEFAULT)
            }
            true
        } catch (error: RuntimeException) {
            // The surface can be released between the validity check and the
            // call; the next surface gets the declaration instead.
            DivineVideoPlayerLog.warning(
                "Could not declare the display frame rate: ${error.javaClass.simpleName}",
                name = "DivineVideoPlayer.DisplayRate",
            )
            false
        }
    }

    private fun resolveSurfaceView(): FlutterSurfaceView? {
        surfaceView?.takeIf { it.isAttachedToWindow }?.let { return it }
        unhook()
        val found = findFlutterSurfaceView(activity.window?.decorView) ?: return null
        surfaceView = found
        found.holder.addCallback(surfaceCallback)
        // FlutterView handles the touches; the SurfaceView inside it never
        // receives more than the first event of a gesture.
        touchHost = (found.parent as? View)?.also { it.setOnTouchListener(touchListener) }
        return found
    }

    private fun unhook() {
        surfaceView?.holder?.removeCallback(surfaceCallback)
        surfaceView = null
        touchHost?.setOnTouchListener(null)
        touchHost = null
    }

    private fun findFlutterSurfaceView(view: View?): FlutterSurfaceView? {
        if (view is FlutterSurfaceView) return view
        if (view !is ViewGroup) return null
        for (index in 0 until view.childCount) {
            findFlutterSurfaceView(view.getChildAt(index))?.let { return it }
        }
        return null
    }
}
