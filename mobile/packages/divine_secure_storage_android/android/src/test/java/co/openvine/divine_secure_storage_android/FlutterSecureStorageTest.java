package co.openvine.divine_secure_storage_android;

import static org.junit.Assert.assertEquals;
import static org.junit.Assert.assertFalse;
import static org.junit.Assert.assertNull;
import static org.junit.Assert.assertTrue;

import android.content.Context;
import android.content.SharedPreferences;

import org.junit.Test;
import org.junit.runner.RunWith;
import org.robolectric.RobolectricTestRunner;
import org.robolectric.RuntimeEnvironment;
import org.robolectric.annotation.Config;

import java.util.HashMap;
import java.util.Map;

@RunWith(RobolectricTestRunner.class)
@Config(sdk = 35)
public class FlutterSecureStorageTest {
    private final Context context = RuntimeEnvironment.getApplication();
    private final CountingStorage storage = new CountingStorage(context);

    @Test
    public void buildsTheEncryptedStoreOnceForRepeatedCalls() throws Exception {
        final String key = useEncrypted("store");

        storage.write(key, "value");
        assertEquals("value", storage.read(key));
        assertTrue(storage.containsKey(key));
        assertEquals("value", storage.readAll().get("k"));
        storage.delete(key);

        assertFalse(storage.containsKey(key));
        assertEquals(1, storage.builtStores);
    }

    @Test
    public void keepsOneEncryptedStorePerPreferencesName() throws Exception {
        final String key = useEncrypted("first");
        storage.write(key, "one");
        useEncrypted("second");
        storage.write(key, "two");

        useEncrypted("first");
        assertEquals("one", storage.read(key));
        useEncrypted("second");
        assertEquals("two", storage.read(key));
        assertEquals(2, storage.builtStores);
    }

    @Test
    public void servesUnencryptedCallsFromTheUnencryptedFile() throws Exception {
        context.getSharedPreferences("store", Context.MODE_PRIVATE)
                .edit()
                .putString("plain", "raw")
                .commit();

        useEncrypted("store");
        assertFalse(storage.containsKey("plain"));
        useUnencrypted("store");
        assertTrue(storage.containsKey("plain"));
        useEncrypted("store");
        assertFalse(storage.containsKey("plain"));

        assertEquals(1, storage.builtStores);
    }

    @Test
    public void rebuildsTheEncryptedStoreAfterAnUnencryptedDeleteAll() throws Exception {
        final String key = useEncrypted("store");
        assertNull(storage.read(key));

        useUnencrypted("store");
        storage.deleteAll();
        useEncrypted("store");
        assertNull(storage.read(key));

        assertEquals(2, storage.builtStores);
    }

    /** Selects encrypted mode as the plugin does per call and returns key "k". */
    private String useEncrypted(String name) {
        return use(name, "true");
    }

    private void useUnencrypted(String name) {
        use(name, "false");
    }

    private String use(String name, String encrypted) {
        final Map<String, Object> options = new HashMap<>();
        options.put("encryptedSharedPreferences", encrypted);
        options.put("sharedPreferencesName", name);
        storage.options = options;
        storage.ensureOptions();
        return storage.addPrefixToKey("k");
    }

    /**
     * Robolectric has no AndroidKeyStore, so the encrypted store is a plain
     * file next to the real one. The count is what these tests are about.
     */
    private static class CountingStorage extends FlutterSecureStorage {
        int builtStores = 0;

        CountingStorage(Context context) {
            super(context, new HashMap<>());
        }

        @Override
        SharedPreferences initializeEncryptedSharedPreferencesManager(Context context) {
            builtStores++;
            final String name = (String) options.get("sharedPreferencesName");
            return context.getSharedPreferences(name + "_encrypted", Context.MODE_PRIVATE);
        }
    }
}
