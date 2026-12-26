// ABOUTME: Attributes raw signer copies before deleting one inactive account.
// ABOUTME: Preserves foreign and uncertain bytes and verifies real absence.

part of 'signer_secure_store.dart';

extension _SignerAccountRemoval on SignerSecureStore {
  Future<void> _clearVerifiedAccount(
    String owner,
    Iterable<String> knownAccounts, {
    void Function()? ensureCurrent,
  }) async {
    if (!_canonicalPubkey.hasMatch(owner)) {
      throw ArgumentError.value(owner, 'owner');
    }
    final storage = _storage ?? const FlutterSecureStorage();
    final values = <String, String?>{};
    final unreadable = <String>{};
    var incomplete = false;
    try {
      await _returnMisfiledLogins(
        storage,
        owner,
        knownAccounts,
        ensureCurrent,
      );
    } on Object {
      // A login is still in the archive of the wrong account.
      ensureCurrent?.call();
      incomplete = true;
    }
    final keys = [
      _kAmberPubkeyKey,
      _kAmberPackageKey,
      _kBunkerInfoKey,
      'keycast_session',
      _kKeycastRefreshTokenKey,
      _kKeycastAuthHandleKey,
      '${_kAmberPubkeyKey}_$owner',
      '${_kAmberPackageKey}_$owner',
      '${_kBunkerInfoKey}_$owner',
      _keycastSessionKey(owner),
    ];
    for (final key in keys) {
      ensureCurrent?.call();
      try {
        values[key] = await storage.read(key: key);
        ensureCurrent?.call();
      } on Object {
        ensureCurrent?.call();
        unreadable.add(key);
        incomplete = true;
      }
    }
    final groups = <List<String>>[];

    void inspectAmber(
      String pubkeyKey,
      String packageKey, {
      bool archive = false,
    }) {
      if (unreadable.contains(pubkeyKey) || unreadable.contains(packageKey)) {
        return;
      }
      final pubkey = values[pubkeyKey];
      final package = values[packageKey];
      if (pubkey == null && package == null) return;
      if (pubkey == null ||
          !_canonicalPubkey.hasMatch(pubkey) ||
          (package != null && package.isEmpty)) {
        incomplete = true;
        return;
      }
      if (pubkey != owner) {
        // A global foreign owner is legitimate. A foreign record stored under
        // Alice's archive coordinate is contradictory evidence, not Alice's.
        incomplete = incomplete || archive;
        return;
      }
      // Keep the owner marker while a paired package deletion is unverified.
      groups.add([if (package != null) packageKey, pubkeyKey]);
    }

    void inspectBunker(String key, {bool archive = false}) {
      if (unreadable.contains(key)) return;
      final raw = values[key];
      if (raw == null) return;
      final actualOwner = bunkerLoginOwner(raw);
      if (actualOwner == null || (archive && actualOwner != owner)) {
        incomplete = true;
      } else if (actualOwner == owner) {
        groups.add([key]);
      }
    }

    KeycastSession? oauthSession(String raw) {
      try {
        final json = jsonDecode(raw);
        if (json is! Map<String, dynamic>) return null;
        final session = KeycastSession.fromJson(json);
        if (!_canonicalPubkey.hasMatch(session.userPubkey ?? '') ||
            session.bunkerUrl.isEmpty) {
          return null;
        }
        return session;
      } on Object {
        return null;
      }
    }

    if (!_kKeycastSlots.any(unreadable.contains) &&
        _kKeycastSlots.any((key) => values[key] != null)) {
      final sessionRaw = values['keycast_session'];
      final session = sessionRaw == null ? null : oauthSession(sessionRaw);
      final refresh = values[_kKeycastRefreshTokenKey];
      final handle = values[_kKeycastAuthHandleKey];
      if (session == null ||
          (refresh != null && refresh != session.refreshToken) ||
          (handle != null && handle != session.authorizationHandle)) {
        incomplete = true;
      } else if (session.userPubkey == owner) {
        // Removing the session last preserves token attribution after failure.
        groups.add(_kKeycastSlots.where((key) => values[key] != null).toList());
      }
    }
    final archiveKey = _keycastSessionKey(owner);
    if (!unreadable.contains(archiveKey) && values[archiveKey] != null) {
      final session = oauthSession(values[archiveKey]!);
      if (session?.userPubkey != owner) {
        incomplete = true;
      } else {
        groups.add([archiveKey]);
      }
    }
    inspectAmber(_kAmberPubkeyKey, _kAmberPackageKey);
    inspectAmber(
      '${_kAmberPubkeyKey}_$owner',
      '${_kAmberPackageKey}_$owner',
      archive: true,
    );
    inspectBunker(_kBunkerInfoKey);
    inspectBunker('${_kBunkerInfoKey}_$owner', archive: true);

    Future<void> verifyUnchanged() async {
      for (final entry in values.entries) {
        ensureCurrent?.call();
        final current = await storage.read(key: entry.key);
        ensureCurrent?.call();
        if (current != entry.value) {
          throw const AccountStorageException(
            'Signer evidence changed during account removal',
          );
        }
      }
    }

    for (final group in groups) {
      try {
        for (final key in group) {
          await verifyUnchanged();
          ensureCurrent?.call();
          await storage.delete(key: key);
          ensureCurrent?.call();
          final remaining = await storage.read(key: key);
          ensureCurrent?.call();
          if (remaining != null) {
            throw const AccountStorageException(
              'Account signer removal did not persist',
            );
          }
          values[key] = null;
        }
      } on Object {
        ensureCurrent?.call();
        incomplete = true;
      }
    }
    // Known foreign/unknown raw records must remain byte-for-byte unchanged;
    // owned selected records must remain absent on actual native readback.
    await verifyUnchanged();
    if (incomplete) {
      throw const AccountStorageException(
        'Account signer removal is incomplete',
      );
    }
  }
}
