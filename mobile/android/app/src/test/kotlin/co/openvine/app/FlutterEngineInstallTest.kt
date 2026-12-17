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

    private fun missingOnDualAbiPhone(
        base: String,
        splits: Array<String>?,
        is64Bit: Boolean = true,
    ) = missingFlutterEngine(
        base,
        splits,
        is64Bit,
        supported64 = arrayOf("arm64-v8a"),
        supported32 = arrayOf("armeabi-v7a", "armeabi"),
    )

    @Test
    fun `missing ABI split leaves only unrelated libraries and resources`() {
        val base = apk("classes.dex", "lib/arm64-v8a/libapp.so")
        val density = apk("res/drawable/icon.png")
        assertTrue(missingOnDualAbiPhone(base, arrayOf(density)))
    }

    @Test
    fun `standalone APK with a recoverable engine still reaches Flutter`() {
        assertFalse(missingOnDualAbiPhone(apk("lib/arm64-v8a/libflutter.so"), null))
    }

    @Test
    fun `a 32-bit process can recover a matching engine from a later compressed split`() {
        val splits = arrayOf(apk("resources.arsc"), apk("lib/armeabi-v7a/libflutter.so"))
        assertFalse(missingOnDualAbiPhone(apk("classes.dex"), splits, is64Bit = false))
    }

    @Test
    fun `a 64-bit process cannot use a 32-bit engine on a dual-ABI phone`() {
        val base = apk("lib/arm64-v8a/libapp.so")
        assertTrue(missingOnDualAbiPhone(base, arrayOf(apk("lib/armeabi-v7a/libflutter.so"))))
    }

    @Test
    fun `a 32-bit process cannot use a 64-bit engine on a dual-ABI phone`() {
        val base = apk("lib/armeabi-v7a/libapp.so")
        val splits = arrayOf(apk("lib/arm64-v8a/libflutter.so"))
        assertTrue(missingOnDualAbiPhone(base, splits, is64Bit = false))
    }

    @Test
    fun `an engine for a different architecture cannot run`() {
        assertTrue(missingOnDualAbiPhone(apk("lib/x86_64/libflutter.so"), null))
    }

    @Test
    fun `unreadable split does not hide a usable one`() {
        val splits = arrayOf(temp.newFile().path, apk("lib/arm64-v8a/libflutter.so"))
        assertFalse(missingOnDualAbiPhone(apk("classes.dex"), splits))
    }

    @Test
    fun `an unreadable split cannot supply the engine`() {
        assertTrue(missingOnDualAbiPhone(apk("classes.dex"), arrayOf(temp.newFile().path)))
    }
}
