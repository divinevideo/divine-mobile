package co.openvine.divine_secure_storage_android.ciphers;

import java.security.Key;

public interface KeyCipher {
    byte[] wrap(Key key) throws Exception;

    Key unwrap(byte[] wrappedKey, String algorithm) throws Exception;
}
