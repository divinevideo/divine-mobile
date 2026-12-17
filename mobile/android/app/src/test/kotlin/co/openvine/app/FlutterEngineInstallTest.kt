package co.openvine.app

import java.util.zip.ZipEntry
import java.util.zip.ZipOutputStream
import org.junit.Assert.assertFalse
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder

class FlutterEngineInstallTest {
    @get:Rule val temp = TemporaryFolder()

    private fun apk(vararg entries: String): String {
        val file = temp.newFile()
        ZipOutputStream(file.outputStream()).use { zip ->
            for (entry in entries) {
                zip.putNextEntry(ZipEntry(entry))
                zip.write(1)
                zip.closeEntry()
            }
        }
        return file.path
    }

    private val abis = arrayOf("arm64-v8a", "armeabi-v7a")

    @Test
    fun `missing ABI split leaves only unrelated libraries and resources`() {
        val base = apk("classes.dex", "lib/arm64-v8a/libapp.so")
        val density = apk("res/drawable/icon.png")
        assertTrue(missingFlutterEngine(base, arrayOf(density), abis))
    }

    @Test
    fun `standalone APK with a recoverable engine still reaches Flutter`() {
        assertFalse(missingFlutterEngine(apk("lib/arm64-v8a/libflutter.so"), null, abis))
    }

    @Test
    fun `checks every split and supported ABI before giving up`() {
        val splits = arrayOf(apk("resources.arsc"), apk("lib/armeabi-v7a/libflutter.so"))
        assertFalse(missingFlutterEngine(apk("classes.dex"), splits, abis))
    }

    @Test
    fun `an engine for a different architecture cannot run`() {
        assertTrue(missingFlutterEngine(apk("lib/x86_64/libflutter.so"), null, abis))
    }

    @Test
    fun `unreadable split does not hide a usable one`() {
        val splits = arrayOf(temp.newFile().path, apk("lib/arm64-v8a/libflutter.so"))
        assertFalse(missingFlutterEngine(apk("classes.dex"), splits, abis))
    }
}
