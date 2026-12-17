package co.openvine.app

import android.app.Activity
import android.app.Application
import android.content.Intent
import android.os.Build
import androidx.core.app.AppComponentFactory
import dalvik.system.BaseDexClassLoader
import java.io.IOException
import java.util.zip.ZipFile

/** Choose a native screen before FlutterFragmentActivity can attach or restore a FlutterFragment. */
class DivineComponentFactory : AppComponentFactory() {
    private var application: Application? = null

    override fun instantiateApplicationCompat(cl: ClassLoader, className: String): Application =
        super.instantiateApplicationCompat(cl, className).also { application = it }

    override fun instantiateActivityCompat(cl: ClassLoader, className: String, intent: Intent?): Activity {
        if (className == MainActivity::class.java.name &&
            cl is BaseDexClassLoader && cl.findLibrary("flutter") == null
        ) {
            // ReLinker can still extract a compressed library from the base or a split.
            // Only inspect archives on a loader miss, never on a normal launch.
            val info = application?.applicationInfo
            if (info != null && missingFlutterEngine(info.sourceDir, info.splitSourceDirs, Build.SUPPORTED_ABIS)) {
                return IncompleteInstallActivity()
            }
        }
        return super.instantiateActivityCompat(cl, className, intent)
    }
}

internal fun missingFlutterEngine(base: String, splits: Array<String>?, abis: Array<String>): Boolean =
    (sequenceOf(base) + splits.orEmpty().asSequence()).none { path ->
        try {
            ZipFile(path).use { apk ->
                abis.any { apk.getEntry("lib/$it/libflutter.so") != null }
            }
        } catch (_: IOException) {
            // An unreadable APK cannot supply the engine. Keep checking the other splits.
            false
        }
    }
