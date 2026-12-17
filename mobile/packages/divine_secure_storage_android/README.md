# divine_secure_storage_android

The Android implementation of `flutter_secure_storage` 9.2.4, kept as a
first-party package so the app can fix its startup cost (#11990).

The app depends on this package directly and the package declares
`implements: flutter_secure_storage`, so Flutter builds and registers it in
place of the upstream Android plugin. Dart code keeps using
`FlutterSecureStorage`; iOS, macOS and web keep the upstream implementations.

## What differs from upstream

Upstream 9.2.4 builds `EncryptedSharedPreferences` again on every call: it
opens the Keystore master key and decrypts both Tink keysets, 20–60 ms each
time on a Galaxy S26, and a signed-in cold start makes about a dozen calls.
This copy keeps one encrypted store per preferences name for the life of the
plugin instance. Everything else is upstream's code:

- The Java package is `co.openvine.divine_secure_storage_android` instead of
  `com.it_nomads.fluttersecurestorage`. Keystore aliases come from the app's
  package name, so the rename does not touch any stored key.
- `FlutterSecureStorage.java` caches the encrypted store, drops it when an
  unencrypted `deleteAll` clears the file it lives in, and exposes the store
  builder to tests. Each change is marked `Divine:`.
- The method channel, preferences file, master key, encryption schemes and
  dependency versions are upstream's, so existing data reads as before and
  nothing is migrated.

To compare with upstream, undo the rename and diff:

```bash
UP=~/.pub-cache/hosted/pub.dev/flutter_secure_storage-9.2.4/android/src/main/java/com/it_nomads/fluttersecurestorage
OURS=android/src/main/java/co/openvine/divine_secure_storage_android
for f in $(cd "$UP" && find . -name '*.java'); do
  diff -u "$UP/$f" <(sed 's/co\.openvine\.divine_secure_storage_android/com.it_nomads.fluttersecurestorage/g' "$OURS/$f")
done
```

## Upgrading

`flutter_secure_storage` 10 migrates `EncryptedSharedPreferences` data to its
own ciphers and 11 drops it. That move needs its own migration plan and device
tests, and it replaces this package rather than updating it.

## Tests

```bash
cd mobile/android && ./gradlew :divine_secure_storage_android:testDebugUnitTest
```

Robolectric has no AndroidKeyStore, so the tests replace the encrypted store
with a plain file and check when it is built.

## License

The code is derived from `flutter_secure_storage` and stays under its BSD
3-Clause license; see `LICENSE`.
