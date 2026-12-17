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
        val address = getString(R.string.download_address)
        val download = findViewById<Button>(R.id.download)
        // The label is a bare address, so tell TalkBack what the button does.
        download.contentDescription = getString(R.string.open_download_address, address)
        download.setOnClickListener {
            val uri = Uri.parse("https://" + address)
            try {
                startActivity(Intent(Intent.ACTION_VIEW, uri))
            } catch (_: ActivityNotFoundException) {
                // Without a browser the label is still the address to open on another device.
            }
        }
    }

    // MainActivity's configChanges stop dark mode and language changes from recreating this screen.
    override fun onConfigurationChanged(newConfig: Configuration) {
        super.onConfigurationChanged(newConfig)
        recreate()
    }
}
