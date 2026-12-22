package co.openvine.app.proofmode

import android.util.Log
import io.mockk.every
import io.mockk.mockkStatic
import io.mockk.unmockkAll
import org.bouncycastle.asn1.ASN1ObjectIdentifier
import org.bouncycastle.asn1.DEROctetString
import org.bouncycastle.asn1.x500.X500Name
import org.bouncycastle.cert.jcajce.JcaX509CertificateConverter
import org.bouncycastle.cert.jcajce.JcaX509v3CertificateBuilder
import org.bouncycastle.operator.jcajce.JcaContentSignerBuilder
import org.junit.After
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertThrows
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Rule
import org.junit.Test
import org.junit.rules.TemporaryFolder
import java.io.File
import java.math.BigInteger
import java.security.KeyPair
import java.security.KeyPairGenerator
import java.security.KeyStoreException
import java.security.ProviderException
import java.security.cert.Certificate
import java.security.cert.CertificateFactory
import java.security.cert.X509Certificate
import java.util.Date

class HardwareAttestationTest {

    @get:Rule
    val proofDir = TemporaryFolder()

    private val keyStore = FakeAttestationKeyStore()
    private val attestation = HardwareAttestation(keyStore)
    private val stored by lazy { File(proofDir.root, "$FILE_HASH.attest") }

    @Before
    fun setUp() {
        mockkStatic(Log::class)
        every { Log.w(any<String>(), any<String>(), any()) } returns 0
    }

    @After
    fun tearDown() {
        unmockkAll()
    }

    @Test
    fun `the stored text parses back into the same chain, leaf first`() {
        attest()

        val parsed = CertificateFactory.getInstance("X.509")
            .generateCertificates(stored.inputStream())
            .toList()
        assertEquals(CHAIN.toList(), parsed)
        assertArrayEquals(
            ATTESTATION_EXTENSION,
            DEROctetString.getInstance(
                (parsed.first() as X509Certificate).getExtensionValue(ATTESTATION_OID)
            ).octets
        )
        parsed.zipWithNext { certificate, issuer -> certificate.verify(issuer.publicKey) }
    }

    @Test
    fun `the stored text is nothing but PEM certificates`() {
        attest()

        val block = "-----BEGIN CERTIFICATE-----\n([A-Za-z0-9+/=]{1,64}\n)+" +
            "-----END CERTIFICATE-----\n"
        val text = stored.readText(Charsets.US_ASCII)
        assertTrue(text, Regex("($block){${CHAIN.size}}").matches(text))
    }

    @Test
    fun `the challenge is the file hash as text`() {
        attest()

        assertEquals(FILE_HASH, keyStore.challenge?.toString(Charsets.UTF_8))
    }

    @Test
    fun `only the attestation is left behind`() {
        attest()

        assertEquals(1, keyStore.generated)
        assertEquals(emptySet<String>(), keyStore.aliases)
        assertEquals(listOf(stored.name), proofDir.root.list()?.toList())
    }

    @Test
    fun `an attestation that is there is kept`() {
        stored.writeText("chain")

        attest()

        assertEquals("chain", stored.readText())
        assertEquals(0, keyStore.generated)
    }

    @Test
    fun `a failed attestation is made up for by the next call`() {
        keyStore.readChain = { throw KeyStoreException("unreadable") }
        assertThrows(KeyStoreException::class.java) { attest() }

        keyStore.readChain = { CHAIN }
        attest()

        assertTrue(stored.length() > 0)
    }

    @Test
    fun `a chain that cannot be read leaves nothing behind`() {
        keyStore.readChain = { throw KeyStoreException("unreadable") }

        assertFailsWithNothingLeft("unreadable")
    }

    @Test
    fun `a missing chain leaves nothing behind`() {
        keyStore.readChain = { null }

        assertFailsWithNothingLeft("The attested key has no certificate chain")
    }

    @Test
    fun `a key generation that fails halfway leaves nothing behind`() {
        keyStore.afterKeyStored = { throw ProviderException("attestation failed") }

        assertFailsWithNothingLeft("attestation failed")
    }

    @Test
    fun `a key that cannot be deleted does not cost the attestation`() {
        keyStore.beforeDelete = { throw KeyStoreException("still in use") }

        attest()

        assertTrue(stored.length() > 0)
    }

    private fun attest() = attestation.attestIfMissing(proofDir.root, FILE_HASH)

    private fun assertFailsWithNothingLeft(message: String) {
        val error = assertThrows(Exception::class.java) { attest() }
        assertEquals(message, error.message)
        assertEquals(1, keyStore.generated)
        assertEquals(emptySet<String>(), keyStore.aliases)
        assertEquals(emptyList<String>(), proofDir.root.list()?.toList())
    }

    private class FakeAttestationKeyStore : AttestationKeyStore {
        val aliases = mutableSetOf<String>()
        var generated = 0
        var challenge: ByteArray? = null
        var afterKeyStored: () -> Unit = {}
        var beforeDelete: () -> Unit = {}
        var readChain: () -> Array<Certificate>? = { CHAIN }

        override fun generateAttestedKey(alias: String, challenge: ByteArray) {
            generated++
            aliases += alias
            this.challenge = challenge
            afterKeyStored()
        }

        override fun certificateChain(alias: String): Array<Certificate>? =
            if (alias in aliases) readChain() else null

        override fun deleteKey(alias: String) {
            beforeDelete()
            aliases -= alias
        }
    }

    private companion object {
        const val FILE_HASH =
            "9f86d081884c7d659a2feaa0c55ad015a3bf4f1b2b0b822cd15d6c15b0f00a08"
        const val ATTESTATION_OID = "1.3.6.1.4.1.11129.2.1.17"

        /** Every byte value, most of which a text rendering cannot carry. */
        val ATTESTATION_EXTENSION = ByteArray(256) { it.toByte() }

        val CHAIN: Array<Certificate> = createChain()

        fun createChain(): Array<Certificate> {
            val keys = KeyPairGenerator.getInstance("EC").apply { initialize(256) }
            val root = keys.generateKeyPair()
            val intermediate = keys.generateKeyPair()
            val leaf = keys.generateKeyPair()
            return arrayOf(
                certificate("Leaf", leaf, "Intermediate", intermediate, attested = true),
                certificate("Intermediate", intermediate, "Root", root),
                certificate("Root", root, "Root", root)
            )
        }

        fun certificate(
            subject: String,
            subjectKey: KeyPair,
            issuer: String,
            issuerKey: KeyPair,
            attested: Boolean = false
        ): X509Certificate {
            val builder = JcaX509v3CertificateBuilder(
                X500Name("CN=$issuer"),
                BigInteger.ONE,
                Date(0),
                Date(Int.MAX_VALUE * 1000L),
                X500Name("CN=$subject"),
                subjectKey.public
            )
            if (attested) {
                builder.addExtension(
                    ASN1ObjectIdentifier(ATTESTATION_OID),
                    false,
                    ATTESTATION_EXTENSION
                )
            }
            return JcaX509CertificateConverter().getCertificate(
                builder.build(JcaContentSignerBuilder("SHA256withECDSA").build(issuerKey.private))
            )
        }
    }
}
