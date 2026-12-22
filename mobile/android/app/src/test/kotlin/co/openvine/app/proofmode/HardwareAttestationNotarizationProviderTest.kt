package co.openvine.app.proofmode

import android.util.Log
import io.mockk.every
import io.mockk.mockk
import io.mockk.mockkStatic
import io.mockk.unmockkAll
import io.mockk.verify
import org.bouncycastle.asn1.ASN1ObjectIdentifier
import org.bouncycastle.asn1.DEROctetString
import org.bouncycastle.asn1.x500.X500Name
import org.bouncycastle.cert.jcajce.JcaX509CertificateConverter
import org.bouncycastle.cert.jcajce.JcaX509v3CertificateBuilder
import org.bouncycastle.operator.jcajce.JcaContentSignerBuilder
import org.junit.After
import org.junit.Assert.assertArrayEquals
import org.junit.Assert.assertEquals
import org.junit.Assert.assertNull
import org.junit.Assert.assertTrue
import org.junit.Before
import org.junit.Test
import org.witness.proofmode.ProofMode
import org.witness.proofmode.notarization.NotarizationListener
import java.math.BigInteger
import java.security.KeyPair
import java.security.KeyPairGenerator
import java.security.KeyStoreException
import java.security.ProviderException
import java.security.cert.Certificate
import java.security.cert.CertificateFactory
import java.security.cert.X509Certificate
import java.util.Base64
import java.util.Date

class HardwareAttestationNotarizationProviderTest {

    private val keyStore = FakeAttestationKeyStore()
    private val listener = RecordingListener()
    private val provider = HardwareAttestationNotarizationProvider(keyStore)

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
        provider.notarize(FILE_HASH, null, listener)

        val parsed = CertificateFactory.getInstance("X.509")
            .generateCertificates(listener.storedFile().inputStream())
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
        provider.notarize(FILE_HASH, null, listener)

        val block = "-----BEGIN CERTIFICATE-----\n([A-Za-z0-9+/=]{1,64}\n)+" +
            "-----END CERTIFICATE-----\n"
        val stored = listener.storedFile().toString(Charsets.US_ASCII)
        assertTrue(stored, Regex("($block){${CHAIN.size}}").matches(stored))
    }

    @Test
    fun `the challenge is the file hash as text`() {
        provider.notarize(FILE_HASH, null, listener)

        assertEquals(FILE_HASH, keyStore.challenge?.toString(Charsets.UTF_8))
    }

    @Test
    fun `the key is deleted after the chain was read`() {
        provider.notarize(FILE_HASH, null, listener)

        assertEquals(1, keyStore.generated)
        assertEquals(emptySet<String>(), keyStore.aliases)
    }

    @Test
    fun `a chain that cannot be read fails the attestation and deletes the key`() {
        keyStore.readChain = { throw KeyStoreException("unreadable") }

        provider.notarize(FILE_HASH, null, listener)

        assertFailedWithoutKey()
    }

    @Test
    fun `a missing chain fails the attestation and deletes the key`() {
        keyStore.readChain = { null }

        provider.notarize(FILE_HASH, null, listener)

        assertFailedWithoutKey()
    }

    @Test
    fun `a key generation that fails halfway leaves no key behind`() {
        keyStore.afterKeyStored = { throw ProviderException("attestation failed") }

        provider.notarize(FILE_HASH, null, listener)

        assertFailedWithoutKey()
    }

    @Test
    fun `register adds one provider however often the activity is created`() {
        mockkStatic(ProofMode::class)
        every { ProofMode.addNotarizationProvider(any(), any()) } returns Unit

        repeat(3) { HardwareAttestationNotarizationProvider.register(mockk()) }

        verify(exactly = 1) { ProofMode.addNotarizationProvider(any(), any()) }
    }

    @Test
    fun `getProof returns null when no cached proof is available`() {
        assertNull(provider.getProof("missing-proof-hash"))
    }

    @Test
    fun `getProof returns null for a null proof hash`() {
        assertNull(provider.getProof(null))
    }

    private fun assertFailedWithoutKey() {
        assertEquals(1, keyStore.generated)
        assertEquals(emptySet<String>(), keyStore.aliases)
        assertEquals(listOf(FILE_HASH), listener.failures)
        assertNull(listener.result)
    }

    private class FakeAttestationKeyStore : AttestationKeyStore {
        val aliases = mutableSetOf<String>()
        var generated = 0
        var challenge: ByteArray? = null
        var afterKeyStored: () -> Unit = {}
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
            aliases -= alias
        }
    }

    private class RecordingListener : NotarizationListener {
        var result: String? = null
        val failures = mutableListOf<String?>()

        override fun notarizationSuccessful(hash: String?, result: String?) {
            this.result = result
        }

        override fun notarizationFailed(errorCode: Int, message: String?) {
            failures += message
        }

        /** What ProofMode writes to the `.attest` file for [result]. */
        fun storedFile(): ByteArray = Base64.getDecoder().decode(result)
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
