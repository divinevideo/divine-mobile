package co.openvine.app.videoeffects

import java.util.Base64
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertNull
import org.junit.Test

class EmojiRainVideoEffectTest {

    @Test
    fun readsThePictureTheEditorDrewOfTheEmoji() {
        val png = byteArrayOf(0x89.toByte(), 0x50, 0x4e, 0x47, 1, 2, 3)
        val params = mapOf(
            "emoji" to mapOf("text" to "🍕", "image" to Base64.getEncoder().encodeToString(png)),
        )

        assertArrayEquals(png, EmojiRainVideoEffect.pictureBytesOf(params))
    }

    @Test
    fun drawsNothingWithoutAPicture() {
        assertNull(EmojiRainVideoEffect.pictureBytesOf(emptyMap()))
        assertNull(EmojiRainVideoEffect.pictureBytesOf(mapOf("emoji" to mapOf("text" to "🍕"))))
        assertNull(EmojiRainVideoEffect.pictureBytesOf(mapOf("emoji" to "🍕")))
        assertNull(
            EmojiRainVideoEffect.pictureBytesOf(
                mapOf("emoji" to mapOf("text" to "🍕", "image" to "not base64!")),
            ),
        )
    }
}
