package co.openvine.app.proofmode

import android.security.keystore.KeyGenParameterSpec
import android.security.keystore.KeyProperties
import java.security.KeyPairGenerator
import java.security.KeyStore
import java.security.cert.Certificate

/** The keystore operations [HardwareAttestationNotarizationProvider] needs. */
interface AttestationKeyStore {
    /** Creates a signing key under [alias] whose certificate attests [challenge]. */
    fun generateAttestedKey(alias: String, challenge: ByteArray)

    /** The certificates of the key under [alias], its own first and the root last. */
    fun certificateChain(alias: String): Array<Certificate>?

    /** Deletes the key under [alias], if there is one. */
    fun deleteKey(alias: String)
}

/** [AttestationKeyStore] backed by the device's Android Keystore. */
class AndroidAttestationKeyStore : AttestationKeyStore {

    override fun generateAttestedKey(alias: String, challenge: ByteArray) {
        val spec = KeyGenParameterSpec.Builder(
            alias,
            KeyProperties.PURPOSE_SIGN or KeyProperties.PURPOSE_VERIFY
        )
            .setDigests(KeyProperties.DIGEST_SHA256)
            .setAttestationChallenge(challenge)
            .build()

        KeyPairGenerator.getInstance(KeyProperties.KEY_ALGORITHM_EC, ANDROID_KEY_STORE)
            .apply { initialize(spec) }
            .generateKeyPair()
    }

    override fun certificateChain(alias: String): Array<Certificate>? =
        loadKeyStore().getCertificateChain(alias)

    override fun deleteKey(alias: String) = loadKeyStore().deleteEntry(alias)

    private fun loadKeyStore(): KeyStore =
        KeyStore.getInstance(ANDROID_KEY_STORE).apply { load(null) }

    private companion object {
        const val ANDROID_KEY_STORE = "AndroidKeyStore"
    }
}
