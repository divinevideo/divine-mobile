package co.openvine.app.proofmode

import android.util.Log
import java.io.File
import java.io.IOException
import java.security.KeyStoreException
import java.security.cert.Certificate
import java.util.Base64

/**
 * Attests a file with a one-time key in the device's Android Keystore.
 *
 * The key's certificate chain is stored beside the file's ProofMode proof as
 * `<hash>.attest`: PEM certificates, the attested key's first and the root
 * last. That text is published with the video;
 * `mobile/docs/NOSTR_VIDEO_EVENTS.md` is the contract its verifiers rely on.
 *
 * It is not a ProofMode notarization provider, although it could be one:
 * ProofMode asks those only while the phone is online, and never again for a
 * file that already has a proof. The keystore needs neither.
 */
class HardwareAttestation(
    private val keyStore: AttestationKeyStore = AndroidAttestationKeyStore()
) {
    /**
     * Stores the attestation of [fileHash] in [proofDir], unless one is there.
     *
     * Throws when the keystore cannot attest or the file cannot be written; no
     * key and no partial file is left behind.
     */
    fun attestIfMissing(proofDir: File, fileHash: String) {
        synchronized(lock) {
            val stored = File(proofDir, "$fileHash.attest")
            if (stored.length() > 0) return

            val pending = File(proofDir, "$fileHash.attest.tmp")
            try {
                pending.writeText(attest(fileHash).toPem(), Charsets.US_ASCII)
                if (!pending.renameTo(stored)) throw IOException("Could not store $stored")
            } finally {
                pending.delete()
            }
        }
    }

    /**
     * The certificate chain of a new key whose attestation challenge is
     * [fileHash]. The key signs nothing and never outlives this call.
     */
    private fun attest(fileHash: String): Array<Certificate> {
        val alias = "attested_key_$fileHash"
        try {
            keyStore.generateAttestedKey(alias, challenge = fileHash.toByteArray())
            return keyStore.certificateChain(alias)
                ?: throw KeyStoreException("The attested key has no certificate chain")
        } finally {
            try {
                keyStore.deleteKey(alias)
            } catch (e: Exception) {
                // Thrown on, it would hide why attesting failed, or discard a
                // chain that was already read.
                Log.w(TAG, "Could not delete the attested key", e)
            }
        }
    }

    private companion object {
        const val TAG = "HardwareAttestation"
        const val PEM_LINE_LENGTH = 64

        /** One at a time: two for the same file would share the key's alias. */
        val lock = Any()

        fun Array<Certificate>.toPem(): String {
            val encoder = Base64.getMimeEncoder(PEM_LINE_LENGTH, "\n".toByteArray())
            return joinToString(separator = "") { certificate ->
                "-----BEGIN CERTIFICATE-----\n" +
                    encoder.encodeToString(certificate.encoded) +
                    "\n-----END CERTIFICATE-----\n"
            }
        }
    }
}
