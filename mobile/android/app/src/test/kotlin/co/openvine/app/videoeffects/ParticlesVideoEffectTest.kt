package co.openvine.app.videoeffects

import org.junit.Assert.assertEquals
import org.junit.Test

class ParticlesVideoEffectTest {

    @Test
    fun givesEveryStyleAnIdAndAShaderValueOfItsOwn() {
        val styles = ParticlesVideoEffect.Style.values()

        // Each style registers under its own id, and the shader tells them apart
        // by numbers that run from 0 without a gap, as the editor's picker
        // tiles count them.
        assertEquals(styles.size, styles.map { it.id }.toSet().size)
        assertEquals(
            List(styles.size) { it.toFloat() },
            styles.map { it.shaderValue }.sorted(),
        )
    }

    @Test
    fun drawsTheFlamesAndTheShootingStarsAsTheEditorNamesThem() {
        assertEquals("divine.flames", ParticlesVideoEffect.Style.FLAMES.id)
        assertEquals(18f, ParticlesVideoEffect.Style.FLAMES.shaderValue)
        assertEquals("divine.shootingStars", ParticlesVideoEffect.Style.SHOOTING_STARS.id)
        assertEquals(19f, ParticlesVideoEffect.Style.SHOOTING_STARS.shaderValue)
    }

    @Test
    fun drawsThePaperPlanesAsTheEditorNamesThem() {
        assertEquals("divine.paperPlanes", ParticlesVideoEffect.Style.PAPER_PLANES.id)
        assertEquals(20f, ParticlesVideoEffect.Style.PAPER_PLANES.shaderValue)
    }

    @Test
    fun drawsTheStreamersTheDandelionsAndTheBatsAsTheEditorNamesThem() {
        assertEquals("divine.streamers", ParticlesVideoEffect.Style.STREAMERS.id)
        assertEquals(21f, ParticlesVideoEffect.Style.STREAMERS.shaderValue)
        assertEquals("divine.dandelions", ParticlesVideoEffect.Style.DANDELIONS.id)
        assertEquals(22f, ParticlesVideoEffect.Style.DANDELIONS.shaderValue)
        assertEquals("divine.bats", ParticlesVideoEffect.Style.BATS.id)
        assertEquals(23f, ParticlesVideoEffect.Style.BATS.shaderValue)
    }

    @Test
    fun drawsTheStarFlightAndTheColorPowderAsTheEditorNamesThem() {
        assertEquals("divine.starFlight", ParticlesVideoEffect.Style.STAR_FLIGHT.id)
        assertEquals(24f, ParticlesVideoEffect.Style.STAR_FLIGHT.shaderValue)
        assertEquals("divine.colorPowder", ParticlesVideoEffect.Style.COLOR_POWDER.id)
        assertEquals(25f, ParticlesVideoEffect.Style.COLOR_POWDER.shaderValue)
    }
}
