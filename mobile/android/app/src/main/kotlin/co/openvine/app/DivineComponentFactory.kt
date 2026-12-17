package co.openvine.app

import android.app.Activity
import android.app.Application
import android.content.Intent
import android.os.Build
import android.os.Process
import androidx.core.app.AppComponentFactory
import dalvik.system.BaseDexClassLoader
import java.io.IOException
import java.util.zip.ZipFile

/**
 * Swaps MainActivity for [IncompleteInstallActivity] when libflutter.so is missing,
 * before FlutterFragmentActivity can attach or restore a FlutterFragment.
 */
class DivineComponentFactory : AppComponentFactory() {
    override fun instantiateApplicationCompat(cl: ClassLoader, className: String): Application =
        super.instantiateApplicationCompat(cl, className).also { application = it }

    override fun instantiateActivityCompat(cl: ClassLoader, className: String, intent: Intent?): Activity {
        if (className == MainActivity::class.java.name &&
            cl is BaseDexClassLoader && cl.findLibrary("flutter") == null
        ) {
            // ReLinker can still extract a compressed library from the base or a split.
            // Only inspect archives on a loader miss, never on a normal launch.
            val info = application?.applicationInfo
            if (info != null && missingFlutterEngine(info.sourceDir, info.splitSourceDirs)) {
                return IncompleteInstallActivity()
            }
        }
        return super.instantiateActivityCompat(cl, className, intent)
    }

    private companion object {
        // Android builds a new factory when the app's info changes but keeps the Application.
        @Volatile var application: Application? = null
    }
}

internal fun missingFlutterEngine(
    base: String,
    splits: Array<String>?,
    is64Bit: Boolean = Process.is64Bit(),
    supported64: Array<String> = Build.SUPPORTED_64_BIT_ABIS,
    supported32: Array<String> = Build.SUPPORTED_32_BIT_ABIS,
): Boolean {
    // A dual-ABI phone can run either process width, but a process cannot mix them.
    val abis = if (is64Bit) supported64 else supported32
    return (sequenceOf(base) + splits.orEmpty().asSequence()).none { path ->
        try {
            ZipFile(path).use { apk ->
                abis.any { apk.getEntry("lib/$it/libflutter.so") != null }
            }
        } catch (_: IOException) {
            // An unreadable APK cannot supply the engine. Keep checking the other splits.
            false
        }
    }
}
