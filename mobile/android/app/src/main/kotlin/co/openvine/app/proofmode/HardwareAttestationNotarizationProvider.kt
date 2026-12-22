package co.openvine.app.proofmode

import android.content.Context
import android.util.Log
import org.witness.proofmode.ProofMode
import org.witness.proofmode.notarization.NotarizationListener
import org.witness.proofmode.notarization.NotarizationProvider
import java.io.InputStream
import java.security.cert.Certificate
import java.util.Base64
import java.util.concurrent.atomic.AtomicBoolean

/**
 * Attests a file with a one-time key in the device's Android Keystore.
 *
 * ProofMode stores the key's certificate chain as `<hash>.attest`: PEM
 * certificates, the attested key's first and the root last. That text is
 * published with the video; `mobile/docs/NOSTR_VIDEO_EVENTS.md` is the contract
 * its verifiers rely on.
 */
class HardwareAttestationNotarizationProvider(
    private val keyStore: AttestationKeyStore = AndroidAttestationKeyStore()
) : NotarizationProvider {

    override fun notarize(
        proofHash: String?,
        stream: InputStream?,
        listener: NotarizationListener?
    ) {
        if (proofHash == null) return

        val pem = try {
            attest(proofHash)?.toPem()
        } catch (e: Exception) {
            // Escaping, it would make ProofMode drop the file's whole proof.
            Log.w(TAG, "Device attestation failed", e)
            null
        }
        if (pem == null) {
            listener?.notarizationFailed(-1, proofHash)
            return
        }

        // ProofMode Base64-decodes the result before it stores it and skips
        // the characters PEM adds, so it can turn plain PEM into garbage.
        // Encoded once more, the PEM is what ends up in the file.
        val encoded = Base64.getEncoder()
            .encodeToString(pem.toByteArray(Charsets.US_ASCII))
        listener?.notarizationSuccessful(proofHash, encoded)
    }

    override fun getProof(p0: String?): String? {
        return null
    }

    override fun getNotarizationFileExtension(): String? {
        return ".attest"
    }

    /**
     * The certificate chain of a new key whose attestation challenge is
     * [fileHash]. The key signs nothing and never outlives this call.
     */
    private fun attest(fileHash: String): Array<Certificate>? {
        val alias = "attested_key_$fileHash"
        try {
            keyStore.generateAttestedKey(alias, challenge = fileHash.toByteArray())
            return keyStore.certificateChain(alias)
        } finally {
            keyStore.deleteKey(alias)
        }
    }

    companion object {
        private const val TAG = "HardwareAttestation"
        private const val PEM_LINE_LENGTH = 64

        private val registered = AtomicBoolean(false)

        /**
         * Adds this provider to ProofMode, once per process.
         *
         * ProofMode outlives the activity, asks every provider it was ever
         * given, and appends each result to the same file, so a second one
         * would leave two chains in it.
         */
        fun register(context: Context) {
            if (registered.compareAndSet(false, true)) {
                ProofMode.addNotarizationProvider(
                    context,
                    HardwareAttestationNotarizationProvider()
                )
            }
        }

        private fun Array<Certificate>.toPem(): String {
            val encoder = Base64.getMimeEncoder(PEM_LINE_LENGTH, "\n".toByteArray())
            return joinToString(separator = "") { certificate ->
                "-----BEGIN CERTIFICATE-----\n" +
                    encoder.encodeToString(certificate.encoded) +
                    "\n-----END CERTIFICATE-----\n"
            }
        }
    }
}
