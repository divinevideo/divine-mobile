// ABOUTME: Streams the direction of gravity to Dart for the viewfinder level
// ABOUTME: Gravity sensor (or a smoothed accelerometer), mapped onto the display

package co.openvine.divine_camera

import android.content.Context
import android.hardware.Sensor
import android.hardware.SensorEvent
import android.hardware.SensorEventListener
import android.hardware.SensorManager
import android.os.Handler
import android.os.Looper
import android.view.Surface
import io.flutter.plugin.common.EventChannel
import kotlin.math.sqrt

/**
 * Sends gravity as `[x, y, z]` in screen coordinates (x right, y up, z out of
 * the screen, pointing toward the ground) over the `divine_camera/gravity`
 * event channel — the same convention as iOS's Core Motion.
 *
 * The sensor runs only while Dart listens and the activity is started: a
 * sensor listener keeps running in the background otherwise, and the level
 * is not on screen there.
 */
internal class GravityStreamHandler(
    context: Context,
    private val displayRotation: () -> Int,
) : EventChannel.StreamHandler, SensorEventListener {

    private val sensorManager =
        context.getSystemService(Context.SENSOR_SERVICE) as? SensorManager

    // Fused gravity where the phone has a gyroscope, the raw accelerometer
    // (smoothed below) where it has none.
    private val sensor: Sensor? =
        sensorManager?.getDefaultSensor(Sensor.TYPE_GRAVITY)
            ?: sensorManager?.getDefaultSensor(Sensor.TYPE_ACCELEROMETER)

    private val mainHandler = Handler(Looper.getMainLooper())
    private var eventSink: EventChannel.EventSink? = null
    private var isForeground = true
    private var isRegistered = false
    private val smoothed = FloatArray(3)
    private var hasSmoothed = false

    override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
        if (sensor == null) {
            events.error("unavailable", "No gravity or accelerometer sensor", null)
            return
        }
        eventSink = events
        updateRegistration()
    }

    override fun onCancel(arguments: Any?) {
        eventSink = null
        updateRegistration()
    }

    /** Called from the activity lifecycle: started or stopped. */
    fun setForeground(foreground: Boolean) {
        isForeground = foreground
        updateRegistration()
    }

    private fun updateRegistration() {
        val manager = sensorManager ?: return
        val shouldRun = eventSink != null && isForeground && sensor != null
        if (shouldRun && !isRegistered) {
            hasSmoothed = false
            isRegistered = manager.registerListener(
                this,
                sensor,
                SAMPLING_PERIOD_US,
                mainHandler,
            )
        } else if (!shouldRun && isRegistered) {
            manager.unregisterListener(this)
            isRegistered = false
        }
    }

    override fun onSensorChanged(event: SensorEvent) {
        val sink = eventSink ?: return
        val values = if (event.sensor.type == Sensor.TYPE_ACCELEROMETER) {
            smooth(event.values)
        } else {
            event.values
        }
        val reading = screenGravity(
            values[0],
            values[1],
            values[2],
            displayRotation(),
        ) ?: return
        sink.success(reading)
    }

    override fun onAccuracyChanged(sensor: Sensor?, accuracy: Int) {
        // Intentional no-op: the level reads the vector, not its accuracy.
    }

    /** A low-pass filter that keeps gravity and drops hand shake. */
    private fun smooth(values: FloatArray): FloatArray {
        if (!hasSmoothed) {
            values.copyInto(smoothed, endIndex = 3)
            hasSmoothed = true
        } else {
            for (i in 0..2) {
                smoothed[i] += ACCELEROMETER_SMOOTHING * (values[i] - smoothed[i])
            }
        }
        return smoothed
    }

    private companion object {
        /** About 30 readings a second, the camera's frame rate. */
        const val SAMPLING_PERIOD_US = 33_333

        /** Share of each new accelerometer reading the smoothed value takes. */
        const val ACCELEROMETER_SMOOTHING = 0.2f
    }
}

/**
 * Turns a gravity or accelerometer reading against the device's natural
 * orientation into a unit vector pointing toward the ground, in the axes of
 * the screen as drawn at [rotation] (a `Surface.ROTATION_*` value).
 *
 * Android reports the reaction to gravity — upright reads `+y` — so the
 * vector is flipped to match Core Motion. Returns null for a reading with no
 * length, such as an accelerometer in free fall.
 */
internal fun screenGravity(x: Float, y: Float, z: Float, rotation: Int): List<Double>? {
    val length = sqrt(x * x + y * y + z * z)
    if (length < 1e-3f) return null
    val gx = (-x / length).toDouble()
    val gy = (-y / length).toDouble()
    val gz = (-z / length).toDouble()
    // `rotation` turns the drawing opposite to the device: ROTATION_90 means
    // the device turned counterclockwise, its top pointing left.
    return when (rotation) {
        Surface.ROTATION_90 -> listOf(-gy, gx, gz)
        Surface.ROTATION_180 -> listOf(-gx, -gy, gz)
        Surface.ROTATION_270 -> listOf(gy, -gx, gz)
        else -> listOf(gx, gy, gz)
    }
}
