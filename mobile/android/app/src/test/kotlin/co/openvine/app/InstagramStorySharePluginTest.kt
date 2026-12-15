package co.openvine.app

import android.content.Intent
import java.io.File
import java.io.IOException
import java.nio.file.Files
import java.util.concurrent.TimeUnit
import javax.xml.parsers.DocumentBuilderFactory
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertFalse
import org.junit.Assert.assertNotEquals
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import org.w3c.dom.Element

/**
 * JVM coverage for the parts of the Instagram story share that touch no
 * Android type: the values of Instagram's intent contract, which file may be
 * shared, the copy into the folder the provider serves and the sweep of
 * expired copies, the error detail Dart logs, and whether the plugin's
 * constants agree with the manifest and the provider's paths file.
 *
 * A mismatch in any of these fails only on a device, as an action that never
 * shows or a share that cannot build its content URI. Building the `Intent`,
 * resolving the URI and launching Instagram need a device and are not covered.
 */
class InstagramStorySharePluginTest {
    @get:Rule
    val temp = TemporaryFolder()

    private val androidNamespace = "http://schemas.android.com/apk/res/android"

    private fun elements(file: String, tag: String): List<Element> {
        val source = File(file)
        assertTrue("$file is read from the app module's folder", source.isFile)
        val nodes = DocumentBuilderFactory.newInstance()
            .apply { isNamespaceAware = true }
            .newDocumentBuilder()
            .parse(source)
            .getElementsByTagName(tag)
        return (0 until nodes.length).map { nodes.item(it) as Element }
    }

    private fun video(name: String, bytes: ByteArray): File =
        temp.newFile(name).apply { writeBytes(bytes) }

    @Test
    fun `the story intent names Instagram's composer, a video, and the sharing app`() {
        assertEquals(
            InstagramStoryIntentSpec(
                action = "com.instagram.share.ADD_TO_STORY",
                targetPackage = "com.instagram.android",
                mimeType = "video/mp4",
                extras = mapOf("source_application" to "1234567890"),
                // Without it Instagram cannot read the content URI.
                flags = Intent.FLAG_GRANT_READ_URI_PERMISSION,
            ),
            instagramStoryIntentSpec("1234567890", sharesVideo = true),
        )
    }

    @Test
    fun `the lookup for whether Instagram is installed carries no app id or grant`() {
        val lookup = instagramStoryIntentSpec(null, sharesVideo = false)

        assertEquals(emptyMap<String, String>(), lookup.extras)
        assertEquals(0, lookup.flags)
    }

    @Test
    fun `copies the video into the served folder under the cache directory`() {
        val cacheDir = temp.newFolder("cache")
        val bytes = byteArrayOf(1, 2, 3, 4)

        val shared = copyToInstagramStoryShareDir(cacheDir, video("watermarked.mp4", bytes))

        assertEquals(File(cacheDir, "instagram_story_share"), shared.parentFile)
        assertEquals("mp4", shared.extension)
        assertArrayEquals(bytes, shared.readBytes())
    }

    @Test
    fun `a new handoff has a different file and leaves the previous video intact`() {
        val cacheDir = temp.newFolder("cache")
        val firstBytes = byteArrayOf(1, 1, 1, 1, 1)
        val first = copyToInstagramStoryShareDir(cacheDir, video("first.mp4", firstBytes))

        val shared = copyToInstagramStoryShareDir(cacheDir, video("second.mp4", byteArrayOf(2, 2)))

        assertNotEquals(first, shared)
        assertArrayEquals(firstBytes, first.readBytes())
        assertArrayEquals(byteArrayOf(2, 2), shared.readBytes())
    }

    @Test
    fun `a new handoff removes expired share copies`() {
        val cacheDir = temp.newFolder("cache")
        val first = copyToInstagramStoryShareDir(cacheDir, video("first.mp4", byteArrayOf(1)))
        assertTrue(first.setLastModified(System.currentTimeMillis() - TimeUnit.MINUTES.toMillis(10)))

        val shared = copyToInstagramStoryShareDir(cacheDir, video("second.mp4", byteArrayOf(2)))

        assertEquals(listOf(shared), shared.parentFile!!.listFiles()!!.toList())
    }

    @Test
    fun `the expiry sweep removes only expired share copies`() {
        val dir = temp.newFolder("instagram_story_share")
        val longAgo = System.currentTimeMillis() - TimeUnit.MINUTES.toMillis(10)
        fun file(name: String, modified: Long = System.currentTimeMillis()) =
            File(dir, name).apply {
                writeBytes(byteArrayOf(1))
                assertTrue(setLastModified(modified))
            }
        val expired = file("story-1.mp4", longAgo)
        val fresh = file("story-2.mp4")
        val otherName = file("notes.mp4", longAgo)
        val otherKind = file("story-3.mov", longAgo)

        deleteExpiredInstagramStoryShareCopies(dir)

        assertFalse(expired.exists())
        assertTrue(fresh.exists())
        assertTrue(otherName.exists())
        assertTrue(otherKind.exists())
    }

    @Test
    fun `fails when the video does not exist`() {
        val cacheDir = temp.newFolder("cache")

        assertThrows(IOException::class.java) {
            copyToInstagramStoryShareDir(cacheDir, File(temp.root, "missing.mp4"))
        }
    }

    @Test
    fun `fails when the video is empty`() {
        val cacheDir = temp.newFolder("cache")

        val error = assertThrows(IOException::class.java) {
            copyToInstagramStoryShareDir(cacheDir, video("empty.mp4", ByteArray(0)))
        }

        assertEquals("The video file is empty", error.message)
        assertEquals(emptyList<File>(), File(cacheDir, "instagram_story_share").listFiles()!!.toList())
    }

    @Test
    fun `fails when the share folder cannot be created`() {
        // A file where the cache directory should be: nothing can be made in it.
        val notADirectory = temp.newFile("cache")

        assertThrows(IOException::class.java) {
            copyToInstagramStoryShareDir(notADirectory, video("v.mp4", byteArrayOf(1)))
        }
    }

    @Test
    fun `only a watermarked render directly in the cache directory is handed to Instagram`() {
        val cacheDir = temp.newFolder("cache")
        val other = temp.newFolder("cache2")

        assertTrue(isWatermarkedRender(cacheDir, File(cacheDir, "watermarked_1.mp4")))
        assertFalse(
            isWatermarkedRender(cacheDir, File(cacheDir, "dm_videos/owner/watermarked_1.mp4")),
        )
        assertFalse(isWatermarkedRender(cacheDir, File(cacheDir, "video.mp4")))
        assertFalse(isWatermarkedRender(cacheDir, File(cacheDir, "watermarked_1.mov")))
        assertFalse(isWatermarkedRender(cacheDir, File(other, "watermarked_1.mp4")))
        assertFalse(isWatermarkedRender(cacheDir, File(cacheDir, "../cache2/watermarked_1.mp4")))
        assertFalse(isWatermarkedRender(cacheDir, cacheDir))
    }

    @Test
    fun `a link named like a render does not pass off the file it points to`() {
        val cacheDir = temp.newFolder("cache")
        val dmVideo = File(File(cacheDir, "dm_videos").apply { mkdirs() }, "x.mp4")
            .apply { writeBytes(byteArrayOf(1)) }
        val link = File(cacheDir, "watermarked_1.mp4")
        Files.createSymbolicLink(link.toPath(), dmVideo.toPath())

        assertFalse(isWatermarkedRender(cacheDir, link))
    }

    @Test
    fun `the error detail names the exception and what it said`() {
        assertEquals(
            "IOException: The video file is empty",
            instagramStoryShareErrorDetail(IOException("The video file is empty")),
        )
    }

    @Test
    fun `the provider serves the cache folder the video is copied into`() {
        val served = elements("src/main/res/xml/instagram_story_share_paths.xml", "cache-path")
            .map { it.getAttribute("path") }

        assertEquals(listOf("$INSTAGRAM_STORY_SHARE_DIR/"), served)
    }

    @Test
    fun `the manifest declares the provider under the authority the plugin asks for`() {
        val authorities = elements("src/main/AndroidManifest.xml", "provider")
            .filter {
                it.getAttributeNS(androidNamespace, "name") == ".InstagramStoryShareFileProvider"
            }
            .map { it.getAttributeNS(androidNamespace, "authorities") }

        assertEquals(
            listOf("\${applicationId}$INSTAGRAM_STORY_SHARE_AUTHORITY_SUFFIX"),
            authorities,
        )
    }

    @Test
    fun `the manifest lets the app see whether Instagram is installed`() {
        // Without this <queries> entry Android 11 and later hide Instagram from
        // the lookup, and the action is never offered.
        val visiblePackages = elements("src/main/AndroidManifest.xml", "queries")
            .flatMap { queries ->
                val packages = queries.getElementsByTagName("package")
                (0 until packages.length).map {
                    (packages.item(it) as Element).getAttributeNS(androidNamespace, "name")
                }
            }

        assertTrue(
            "queries: $visiblePackages",
            instagramStoryIntentSpec(null, sharesVideo = false).targetPackage in visiblePackages,
        )
    }
}
