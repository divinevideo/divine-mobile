package co.openvine.app

import android.app.Activity
import android.content.ActivityNotFoundException
import android.content.Intent
import android.content.res.Configuration
import android.net.Uri
import android.os.Bundle
import android.widget.Button
import androidx.core.view.WindowCompat

/**
 * Stands in for MainActivity when the Flutter engine is missing, so it must work without Dart.
 * [DivineComponentFactory] creates it under MainActivity's manifest entry; it has none of its own.
 */
class IncompleteInstallActivity : Activity() {
    override fun onCreate(savedInstanceState: Bundle?) {
        setTheme(R.style.NormalTheme)
        // savedInstanceState is MainActivity's, not this screen's.
        super.onCreate(null)
        setContentView(R.layout.incomplete_install)
        val nightMode = resources.configuration.uiMode and Configuration.UI_MODE_NIGHT_MASK
        WindowCompat.getInsetsController(window, window.decorView).isAppearanceLightStatusBars =
            nightMode != Configuration.UI_MODE_NIGHT_YES
        findViewById<Button>(R.id.download).setOnClickListener { button ->
            val uri = Uri.parse("https://" + getString(R.string.download_address))
            try {
                startActivity(Intent(Intent.ACTION_VIEW, uri))
            } catch (_: ActivityNotFoundException) {
                // Keep the address visible on devices without a browser.
                button.isEnabled = false
            }
        }
    }

    // MainActivity's configChanges stop dark mode and language changes from recreating this screen.
    override fun onConfigurationChanged(newConfig: Configuration) {
        super.onConfigurationChanged(newConfig)
        recreate()
    }
}
