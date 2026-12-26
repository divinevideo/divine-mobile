import 'dart:convert';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:keycast_flutter/keycast_flutter.dart';
import 'package:nostr_sdk/nip19/pubkey_for_logs.dart';
import 'package:nostr_sdk/nostr_sdk.dart' show NostrRemoteSignerInfo;
import 'package:openvine/models/authentication_source.dart';
import 'package:openvine/services/auth/account_storage_exception.dart';
import 'package:unified_logger/unified_logger.dart';

part 'signer_account_removal.dart';

const _kBunkerInfoKey = 'bunker_info';
const _kAmberPubkeyKey = 'amber_pubkey';
const _kAmberPackageKey = 'amber_package';
const _kKeycastRefreshTokenKey = 'keycast_refresh_token';
const _kKeycastAuthHandleKey = 'keycast_auth_handle';

/// The shared Keycast entries, in the order to clear them. The session goes
/// last: it is the evidence that names the owner.
const List<String> _kKeycastSlots = [
  _kKeycastRefreshTokenKey,
  _kKeycastAuthHandleKey,
  'keycast_session',
];
String _keycastSessionKey(String pubkeyHex) => 'keycast_session_$pubkeyHex';
final _canonicalPubkey = RegExp(r'^[0-9a-f]{64}$');

/// The account a stored bunker login verifiably belongs to, or null.
///
/// Versions up to 1.0.20 could save the owner in capitals. Null also for a
/// login with an unencrypted relay, which versions up to 1.0.10 accepted.
String? bunkerLoginOwner(String raw) {
  try {
    if (!NostrRemoteSignerInfo.isBunkerUrl(raw)) return null;
    final uri = Uri.parse(raw);
    final owners = uri.queryParametersAll['userPubkey'];
    if (owners == null ||
        owners.length != 1 ||
        !_canonicalPubkey.hasMatch(owners.single.toLowerCase()) ||
        !_canonicalPubkey.hasMatch(uri.host)) {
      return null;
    }
    // Parsing validates the relay contract. Its temporary signing key is
    // never persisted or used to invent the explicit userPubkey owner.
    final info = NostrRemoteSignerInfo.parseBunkerUrl(raw);
    return info.userPubkey == owners.single
        ? owners.single.toLowerCase()
        : null;
  } on Object {
    return null;
  }
}

/// The account an Amber [login] verifiably belongs to, or null.
String? _amberLoginOwner(Map<String, String?> login) {
  final owner = login[_kAmberPubkeyKey];
  if (owner == null || login[_kAmberPackageKey] == '') return null;
  return _canonicalPubkey.hasMatch(owner) ? owner : null;
}

enum _ArchivedLoginKind {
  bunker([_kBunkerInfoKey]),
  amber([_kAmberPubkeyKey, _kAmberPackageKey]);

  const _ArchivedLoginKind(this.slots);

  final List<String> slots;

  String? ownerOf(Map<String, String?> login) => switch (this) {
    bunker => bunkerLoginOwner(login[_kBunkerInfoKey] ?? ''),
    amber => _amberLoginOwner(login),
  };
}

/// Decodes a stored Keycast session.
KeycastSession _decodeSession(String raw) {
  try {
    return KeycastSession.fromJson(jsonDecode(raw) as Map<String, dynamic>);
  } on FormatException {
    // The original quotes its source, which holds the session's tokens.
    throw const FormatException('Invalid stored Keycast session');
  }
}

/// Owns secure-storage persistence for external-signer credentials — NIP-46
/// bunker, NIP-55 Amber, and Divine/Keycast OAuth sessions — plus the
/// per-account archive used to swap signer keys when switching accounts.
///
/// Extracted from `AuthService` (#4741) as the first client-tier collaborator.
/// `AuthService` delegates to it and keeps the auth-source SharedPreferences
/// write; this store touches only [FlutterSecureStorage].
class SignerSecureStore {
  SignerSecureStore(this._storage);

  final FlutterSecureStorage? _storage;

  /// Account activation acquires its own storage lease before this one.
  /// OAuth never enters the activation queue while holding this transaction.
  Future<T> runCredentialTransaction<T>(Future<T> Function() operation) =>
      SecureKeycastStorage.withCredentialTransaction(operation);

  // === NIP-46 bunker ===

  Future<void> saveBunker(
    NostrRemoteSignerInfo info, {
    void Function()? ensureCurrent,
  }) => runCredentialTransaction(() async {
    ensureCurrent?.call();
    if (_storage == null) return;
    try {
      await _fileForeignBunkerLogin(_storage, info.userPubkey, ensureCurrent);
      // Serialize bunker info as bunker URL (includes all needed data)
      final bunkerUrl = info.toString();
      await _storage.write(key: _kBunkerInfoKey, value: bunkerUrl);
      ensureCurrent?.call();
      if (ensureCurrent != null) {
        final stored = await _storage.read(key: _kBunkerInfoKey);
        ensureCurrent();
        if (stored != bunkerUrl) {
          throw const AccountStorageException(
            'Bunker credentials readback did not match',
          );
        }
      }
      Log.info(
        'Saved bunker info to secure storage',
        name: 'SignerSecureStore',
        category: LogCategory.auth,
      );
    } catch (e) {
      Log.error(
        'Failed to save bunker info: $e',
        name: 'SignerSecureStore',
        category: LogCategory.auth,
      );
      if (ensureCurrent != null) {
        rethrow;
      }
    }
  });

  Future<NostrRemoteSignerInfo?> loadBunker() =>
      runCredentialTransaction(() async {
        if (_storage == null) return null;
        try {
          final bunkerUrl = await _storage.read(key: _kBunkerInfoKey);
          if (bunkerUrl == null || bunkerUrl.isEmpty) return null;

          final info = NostrRemoteSignerInfo.parseBunkerUrl(bunkerUrl);
          Log.info(
            'Loaded bunker info from secure storage',
            name: 'SignerSecureStore',
            category: LogCategory.auth,
          );
          return info;
        } catch (e) {
          Log.error(
            'Failed to load bunker info: $e',
            name: 'SignerSecureStore',
            category: LogCategory.auth,
          );
          return null;
        }
      });

  Future<void> clearBunker() => runCredentialTransaction(() async {
    if (_storage == null) return;
    try {
      await _storage.delete(key: _kBunkerInfoKey);
      Log.info(
        'Cleared bunker info from secure storage',
        name: 'SignerSecureStore',
        category: LogCategory.auth,
      );
    } catch (e) {
      Log.error(
        'Failed to clear bunker info: $e',
        name: 'SignerSecureStore',
        category: LogCategory.auth,
      );
    }
  });

  // === NIP-55 Amber ===

  Future<void> saveAmber(
    String pubkey,
    String? package, {
    void Function()? ensureCurrent,
  }) => runCredentialTransaction(() async {
    ensureCurrent?.call();
    if (_storage == null) return;
    try {
      await _fileForeignAmberLogin(_storage, pubkey, ensureCurrent);
      if (package == null) {
        await _clearSlots(_storage, [_kAmberPackageKey], ensureCurrent);
      }
      await _storage.write(key: _kAmberPubkeyKey, value: pubkey);
      ensureCurrent?.call();
      if (package != null) {
        await _storage.write(key: _kAmberPackageKey, value: package);
      }
      ensureCurrent?.call();
      if (ensureCurrent != null) {
        final storedPubkey = await _storage.read(key: _kAmberPubkeyKey);
        ensureCurrent();
        final storedPackage = await _storage.read(key: _kAmberPackageKey);
        ensureCurrent();
        if (storedPubkey != pubkey || storedPackage != package) {
          throw const AccountStorageException(
            'Amber credentials readback did not match',
          );
        }
      }
      Log.info(
        'Saved Amber info to secure storage',
        name: 'SignerSecureStore',
        category: LogCategory.auth,
      );
    } catch (e) {
      Log.error(
        'Failed to save Amber info: $e',
        name: 'SignerSecureStore',
        category: LogCategory.auth,
      );
      if (ensureCurrent != null) {
        rethrow;
      }
    }
  });

  Future<({String pubkey, String? package})?> loadAmber() =>
      runCredentialTransaction(() async {
        if (_storage == null) return null;
        try {
          final pubkey = await _storage.read(key: _kAmberPubkeyKey);
          if (pubkey == null || pubkey.isEmpty) return null;

          final package = await _storage.read(key: _kAmberPackageKey);
          Log.info(
            'Loaded Amber info from secure storage',
            name: 'SignerSecureStore',
            category: LogCategory.auth,
          );
          return (pubkey: pubkey, package: package);
        } catch (e) {
          Log.error(
            'Failed to load Amber info: $e',
            name: 'SignerSecureStore',
            category: LogCategory.auth,
          );
          return null;
        }
      });

  Future<void> clearAmber() => runCredentialTransaction(() async {
    if (_storage == null) return;
    try {
      // The pubkey goes last: it names the package's owner.
      await _clearSlots(_storage, const [
        _kAmberPackageKey,
        _kAmberPubkeyKey,
      ], null);
      Log.info(
        'Cleared Amber info from secure storage',
        name: 'SignerSecureStore',
        category: LogCategory.auth,
      );
    } catch (e) {
      Log.error(
        'Failed to clear Amber info: $e',
        name: 'SignerSecureStore',
        category: LogCategory.auth,
      );
    }
  });

  // === Divine/Keycast OAuth session ===

  /// Commits one exact bound OAuth input and its standalone credentials.
  /// The caller owns the device lease; failed writes leave raw evidence intact.
  /// A session that verifiably belongs to another account is archived first.
  ///
  /// Writes nothing when a later refresh for the same account is already stored.
  /// Keycast accepts each refresh token once, so putting [session] back over
  /// that one would leave only a spent token, and the next refresh would sign
  /// the account out.
  Future<void> saveKeycastSession(
    KeycastSession session, {
    required void Function() ensureCurrent,
  }) => runCredentialTransaction(() async {
    ensureCurrent();
    final storage = _storage ?? const FlutterSecureStorage();
    final shared = await _readSharedSession(storage, ensureCurrent);
    if (shared != null && _isLaterRefresh(shared.session, than: session)) {
      Log.info(
        'Kept the stored Keycast session: it was refreshed after the one '
        'being saved',
        name: 'SignerSecureStore',
        category: LogCategory.auth,
      );
      // That refresh may have failed after saving its session, leaving the
      // spent token in the slot the next refresh reads.
      await _commitStandaloneCredentials(
        storage,
        shared.session,
        ensureCurrent,
      );
      return;
    }
    await _fileForeignOAuthSession(storage, session.userPubkey, ensureCurrent);
    await session.save(storage);
    ensureCurrent();
    final stored = await KeycastSession.load(storage);
    ensureCurrent();
    if (jsonEncode(stored?.toJson()) != jsonEncode(session.toJson())) {
      throw const AccountStorageException(
        'OAuth credentials readback did not match',
      );
    }

    await _commitStandaloneCredentials(storage, session, ensureCurrent);
  });

  /// Whether [stored] came from a later refresh for the same account as [than].
  ///
  /// A new sign-in always replaces what is stored. One that has already expired
  /// is not new: startup saves the session it loaded when Keycast is slow to
  /// renew it. An earlier refresh, put back by a rolled-back account switch,
  /// expires sooner and is replaced as well.
  bool _isLaterRefresh(KeycastSession stored, {required KeycastSession than}) {
    final storedExpiry = stored.expiresAt;
    final savedExpiry = than.expiresAt;
    return stored.wasMintedByRefresh &&
        (than.wasMintedByRefresh || than.isExpired) &&
        stored.userPubkey != null &&
        stored.userPubkey == than.userPubkey &&
        stored.refreshToken != than.refreshToken &&
        storedExpiry != null &&
        savedExpiry != null &&
        storedExpiry.isAfter(savedExpiry);
  }

  /// Makes the standalone token slots match [session], which
  /// `KeycastOAuth.refreshSession()` reads instead of the session itself.
  ///
  /// A slot the session has no value for is cleared: a token another login left
  /// there would be spent as this account's.
  Future<void> _commitStandaloneCredentials(
    FlutterSecureStorage storage,
    KeycastSession session,
    void Function()? ensureCurrent,
  ) async {
    for (final (key, value) in [
      (_kKeycastRefreshTokenKey, session.refreshToken),
      (_kKeycastAuthHandleKey, session.authorizationHandle),
    ]) {
      ensureCurrent?.call();
      if (value == null) {
        await storage.delete(key: key);
      } else {
        await storage.write(key: key, value: value);
      }
      ensureCurrent?.call();
      final persisted = await storage.read(key: key);
      ensureCurrent?.call();
      if (persisted != value) {
        throw const AccountStorageException(
          'OAuth credential slot readback did not match',
        );
      }
    }
  }

  /// Clears the global Keycast session, refresh token, and auth handle.
  ///
  /// For sign-out, which has already found them to be the leaving account's.
  Future<void> clearKeycastSessionAndTokens() =>
      runCredentialTransaction(() async {
        Object? firstError;
        StackTrace? firstStack;

        final storage = _storage ?? const FlutterSecureStorage();
        for (final key in _kKeycastSlots.take(2)) {
          try {
            await _clearSlots(storage, [key], null);
          } on Object catch (error, stack) {
            firstError ??= error;
            firstStack ??= stack;
          }
        }

        if (firstError != null) {
          Error.throwWithStackTrace(firstError, firstStack!);
        }
        // Last, and only once both tokens are confirmed gone.
        await _clearSlots(storage, [_kKeycastSlots.last], null);
      });

  /// Clears the shared Keycast session, which the caller has found not to be
  /// [activeOwner]'s. One that verifiably belongs to another account is copied
  /// to its archive first.
  ///
  /// If that copy or a deletion fails, the session stays in place and still
  /// names its owner: sign-out files it later.
  Future<void> discardForeignKeycastSession(String activeOwner) =>
      runCredentialTransaction(() async {
        final storage = _storage;
        if (storage == null) return;
        try {
          await _fileForeignOAuthSession(storage, activeOwner, null);
          await _clearSlots(storage, _kKeycastSlots, null);
        } on Object catch (error) {
          Log.warning(
            'Could not file the stale Keycast session: $error',
            name: 'SignerSecureStore',
            category: LogCategory.auth,
          );
        }
      });

  // === Per-account archive (account switching) ===

  /// Archives the currently-active signer keys under per-account keys for
  /// [pubkeyHex], so they can be restored when switching back to this account.
  /// Logins another account left in the shared slots go to that account.
  ///
  /// [source] is how this account signs in: a bunker login of unknown owner is
  /// only its own when it signs in with a bunker.
  ///
  /// Failures are logged and swallowed by default. Pass [throwOnFailure] when
  /// the caller depends on the archive having landed — the in-place account
  /// switch does, because the incoming sign-in overwrites the shared slots it
  /// copies from.
  Future<void> archive(
    String pubkeyHex,
    AuthenticationSource source, {
    bool throwOnFailure = false,
    void Function()? ensureCurrent,
  }) => runCredentialTransaction(() async {
    ensureCurrent?.call();
    if (_storage == null) return;
    try {
      await returnForeignLogins(
        activeOwner: pubkeyHex,
        ensureCurrent: ensureCurrent,
      );
      // Archive Amber info — only this account's; another one's would block
      // this account's sign-out for good.
      final amberInfo = await loadAmber();
      ensureCurrent?.call();
      final archiveAmber = amberInfo != null && amberInfo.pubkey == pubkeyHex;
      if (archiveAmber) {
        final login = {
          _kAmberPubkeyKey: amberInfo.pubkey,
          _kAmberPackageKey: amberInfo.package,
        };
        await _prepareArchive(
          _storage,
          pubkeyHex,
          _ArchivedLoginKind.amber,
          login,
          ensureCurrent,
        );
        for (final MapEntry(:key, :value) in login.entries) {
          if (value != null) {
            await _writeArchive(
              _storage,
              '${key}_$pubkeyHex',
              value,
              ensureCurrent,
            );
          }
        }
      }

      // Archive Bunker info — only this account's; any other one would block
      // this account's sign-out for good.
      final bunkerUrl = await _storage.read(key: _kBunkerInfoKey);
      ensureCurrent?.call();
      final bunkerOwner = bunkerLoginOwner(bunkerUrl ?? '');
      final archiveBunker =
          bunkerUrl != null &&
          bunkerUrl.isNotEmpty &&
          (bunkerOwner == pubkeyHex ||
              (bunkerOwner == null && source == AuthenticationSource.bunker));
      if (archiveBunker) {
        await _prepareArchive(
          _storage,
          pubkeyHex,
          _ArchivedLoginKind.bunker,
          {_kBunkerInfoKey: bunkerUrl},
          ensureCurrent,
        );
        await _writeArchive(
          _storage,
          '${_kBunkerInfoKey}_$pubkeyHex',
          bunkerUrl,
          ensureCurrent,
        );
      }

      // Archive OAuth session — only if it has a bound userPubkey
      // matching this account. Null userPubkey means the session was
      // created before pubkey binding (legacy) and cannot be verified
      // as belonging to any specific account; archiving an unverifiable
      // session risks cross-contamination (Bug 2). A fresh OAuth
      // sign-in via signInWithDivineOAuth always binds userPubkey.
      final oauthSession = await KeycastSession.load(_storage);
      ensureCurrent?.call();
      final oauthOwnerMatches =
          oauthSession?.userPubkey != null &&
          oauthSession?.userPubkey == pubkeyHex;
      final archiveOauth = oauthSession != null && oauthOwnerMatches;
      if (archiveOauth) {
        await _writeArchive(
          _storage,
          _keycastSessionKey(pubkeyHex),
          jsonEncode(oauthSession.toJson()),
          ensureCurrent,
        );
      } else if (oauthSession != null) {
        Log.warning(
          'archive: skipping OAuth archive for ${pubkeyForLogs(pubkeyHex)} — '
          'global session pubkey='
          '${pubkeyForLogs(oauthSession.userPubkey, whenNull: "null (legacy)")} '
          '(cannot verify ownership, not archiving to avoid corruption)',
          name: 'SignerSecureStore',
          category: LogCategory.auth,
        );
      }

      Log.info(
        'archive: archived for ${pubkeyForLogs(pubkeyHex)} — '
        'amber=$archiveAmber, '
        'bunker=$archiveBunker, '
        'oauth=$archiveOauth',
        name: 'SignerSecureStore',
        category: LogCategory.auth,
      );
    } catch (e) {
      Log.warning(
        'archive: failed for ${pubkeyForLogs(pubkeyHex)}: $e',
        name: 'SignerSecureStore',
        category: LogCategory.auth,
      );
      if (throwOnFailure || ensureCurrent != null) rethrow;
    }
  });

  /// Restores per-account archived signer keys to the active-session keys.
  ///
  /// Shared logins that verifiably belong to another account move to its archive
  /// first, because this overwrites or clears those slots.
  ///
  /// The raw switch is kept here without a try/catch or auth-source write;
  /// `AuthService` wraps this call and persists the auth source, preserving
  /// the original error-handling scope.
  Future<void> restoreActiveKeys(
    String pubkeyHex,
    AuthenticationSource source, {
    void Function()? ensureCurrent,
  }) => runCredentialTransaction(() async {
    ensureCurrent?.call();
    final storage = _storage;
    if (storage == null) return;
    await _returnSharedLogins(storage, pubkeyHex, ensureCurrent);
    switch (source) {
      case AuthenticationSource.amber:
        final pubkey = await storage.read(
          key: '${_kAmberPubkeyKey}_$pubkeyHex',
        );
        ensureCurrent?.call();
        Log.debug(
          'restoreActiveKeys: amber archive lookup — found=${pubkey != null}',
          name: 'SignerSecureStore',
          category: LogCategory.auth,
        );
        if (pubkey != null &&
            !_isMisfiled(
              _amberLoginOwner({_kAmberPubkeyKey: pubkey}),
              pubkeyHex,
            )) {
          await storage.write(key: _kAmberPubkeyKey, value: pubkey);
          ensureCurrent?.call();
          final package = await storage.read(
            key: '${_kAmberPackageKey}_$pubkeyHex',
          );
          ensureCurrent?.call();
          if (package != null) {
            await storage.write(key: _kAmberPackageKey, value: package);
            ensureCurrent?.call();
          }
        }

      case AuthenticationSource.bunker:
        final bunkerUrl = await storage.read(
          key: '${_kBunkerInfoKey}_$pubkeyHex',
        );
        ensureCurrent?.call();
        Log.debug(
          'restoreActiveKeys: bunker archive lookup — '
          'found=${bunkerUrl != null && bunkerUrl.isNotEmpty}',
          name: 'SignerSecureStore',
          category: LogCategory.auth,
        );
        final slots = await _readSlots(storage, const [
          _kBunkerInfoKey,
        ], ensureCurrent);
        final shared = slots?[_kBunkerInfoKey];
        // An offline start signs out but leaves the login here. New logins are
        // stored here first, so it is never older than the archive.
        final keepsShared =
            shared != null && bunkerLoginOwner(shared) == pubkeyHex;
        if (bunkerUrl != null &&
            !keepsShared &&
            !_isMisfiled(bunkerLoginOwner(bunkerUrl), pubkeyHex)) {
          await storage.write(key: _kBunkerInfoKey, value: bunkerUrl);
          ensureCurrent?.call();
        }

      case AuthenticationSource.divineOAuth:
        final shared = await _readSharedSession(storage, ensureCurrent);
        if (shared != null && shared.session.userPubkey == pubkeyHex) {
          // As for a bunker login: what is still here is never the older one.
          await _commitStandaloneCredentials(
            storage,
            shared.session,
            ensureCurrent,
          );
          break;
        }
        final sessionJson = await storage.read(
          key: _keycastSessionKey(pubkeyHex),
        );
        ensureCurrent?.call();
        Log.debug(
          'restoreActiveKeys: OAuth session archive lookup — '
          'found=${sessionJson != null}',
          name: 'SignerSecureStore',
          category: LogCategory.auth,
        );
        if (sessionJson != null) {
          final session = _decodeSession(sessionJson);

          // Validate archive ownership. If the archive's userPubkey
          // is set and does NOT match the requested account, the
          // archive is corrupt (e.g., from pre-fix cross-contamination).
          // Delete it so Bug 1's recovery cascade can handle the
          // fallback via SessionExpiredException → login options.
          // Corrupt if userPubkey is null (legacy, unverifiable) or
          // mismatches the requested account (cross-contamination).
          final archivePubkey = session.userPubkey;
          final corrupt = archivePubkey == null || archivePubkey != pubkeyHex;
          if (corrupt) {
            Log.warning(
              'restoreActiveKeys: corrupt OAuth archive for '
              '${pubkeyForLogs(pubkeyHex)} — archive pubkey='
              '${pubkeyForLogs(archivePubkey, whenNull: "null (legacy)")}. '
              'Deleting corrupt archive.',
              name: 'SignerSecureStore',
              category: LogCategory.auth,
            );
            await storage.delete(key: _keycastSessionKey(pubkeyHex));
            ensureCurrent?.call();
          } else {
            await session.save(storage);
            ensureCurrent?.call();
            // _oauthClient.logout() clears the standalone tokens. Without
            // them, expired restored sessions can never be refreshed.
            await _commitStandaloneCredentials(storage, session, ensureCurrent);
          }
        }

      case AuthenticationSource.automatic:
      case AuthenticationSource.importedKeys:
      case AuthenticationSource.none:
      case AuthenticationSource.nip07:
        // Clear any stale global signer keys so they don't hijack signing
        // operations for the non-bunker/non-keycast account.
        await clearBunker();
        ensureCurrent?.call();
        await clearAmber();
        ensureCurrent?.call();
        await _clearSlots(storage, _kKeycastSlots, ensureCurrent);
        Log.debug(
          'restoreActiveKeys: local key-based auth — cleared stale signer keys',
          name: 'SignerSecureStore',
          category: LogCategory.auth,
        );
    }
  });

  /// Moves the logins another account left in the shared slots into that
  /// account's archive, then clears the slots they came from.
  ///
  /// The iOS Keychain outlives the app, so after a reinstall the slots can hold
  /// the login of someone this install has never seen. Left there, the login
  /// would block every sign-out, and a sign-in or a switch would destroy it.
  ///
  /// A login only moves when it verifiably belongs to one other account. One
  /// that names no owner, cannot be read completely or comes with another
  /// session's tokens stays where it is, and sign-out keeps refusing it.
  ///
  /// A bunker or Amber login of another account also leaves [activeOwner]'s own
  /// archive, where it would block sign-out just the same. Pass [knownAccounts]
  /// when [activeOwner] is being removed: see [_returnMisfiledLogins].
  ///
  /// Native refreshes and signer mutations share this transaction, so a captured
  /// login cannot be replaced between its archive write and the slot deletion.
  ///
  /// Throws [AccountStorageException] when a write or delete cannot be
  /// verified by reading it back.
  Future<void> returnForeignLogins({
    required String activeOwner,
    Iterable<String> knownAccounts = const [],
    void Function()? ensureCurrent,
  }) => runCredentialTransaction(() async {
    final storage = _storage;
    if (storage == null) return;
    await _returnSharedLogins(storage, activeOwner, ensureCurrent);
    await _returnMisfiledLogins(
      storage,
      activeOwner,
      knownAccounts,
      ensureCurrent,
    );
  });

  Future<void> _returnSharedLogins(
    FlutterSecureStorage storage,
    String activeOwner,
    void Function()? ensureCurrent,
  ) async {
    if (await _fileForeignOAuthSession(storage, activeOwner, ensureCurrent)) {
      await _clearSlots(storage, _kKeycastSlots, ensureCurrent);
    }
    if (await _fileForeignBunkerLogin(storage, activeOwner, ensureCurrent)) {
      await _clearSlots(storage, const [_kBunkerInfoKey], ensureCurrent);
    }
    if (await _fileForeignAmberLogin(storage, activeOwner, ensureCurrent)) {
      await _clearSlots(storage, const [
        _kAmberPackageKey,
        _kAmberPubkeyKey,
      ], ensureCurrent);
    }
  }

  /// Moves the bunker and Amber logins of other accounts out of [account]'s
  /// archive, to which earlier versions copied whatever the shared slots held.
  ///
  /// For an [account] that is being removed, its own logins also leave the
  /// archives of [knownAccounts]. Left there, they would come back as soon as
  /// one of those accounts signs out.
  Future<void> _returnMisfiledLogins(
    FlutterSecureStorage storage,
    String account,
    Iterable<String> knownAccounts,
    void Function()? ensureCurrent,
  ) async {
    await _emptyArchiveOf(storage, account, ensureCurrent);
    var complete = true;
    for (final holder in knownAccounts) {
      if (holder == account) continue;
      final inspected = await _emptyArchiveOf(
        storage,
        holder,
        ensureCurrent,
        only: account,
      );
      complete = complete && inspected;
    }
    if (!complete) {
      throw const AccountStorageException(
        'Could not verify removal from all known signer archives',
      );
    }
  }

  /// Whether the login in [holder]'s archive verifiably belongs to another
  /// account, its [owner]. In the shared slots it would pass for the newest
  /// login of that account.
  bool _isMisfiled(String? owner, String holder) {
    if (owner == null || owner == holder) return false;
    Log.warning(
      'Not restoring the login of ${pubkeyForLogs(owner)} from the archive of '
      '${pubkeyForLogs(holder)}',
      name: 'SignerSecureStore',
      category: LogCategory.auth,
    );
    return true;
  }

  /// Moves the bunker or Amber login of another account, or of [only] that one,
  /// out of [holder]'s archive.
  ///
  /// An account that already has a login of that kind keeps its own. Nothing
  /// moves while one of the entries cannot be read, or while the archive it
  /// belongs in holds a login that does not name its owner. A login of [only],
  /// the account being removed, is deleted in that last case.
  ///
  /// Returns false if a required archive could not be read or moved.
  Future<bool> _emptyArchiveOf(
    FlutterSecureStorage storage,
    String holder,
    void Function()? ensureCurrent, {
    String? only,
    _ArchivedLoginKind? kind,
  }) async {
    var complete = true;
    for (final loginKind in kind == null ? _ArchivedLoginKind.values : [kind]) {
      final slots = loginKind.slots;
      final login = await _readSlots(
        storage,
        slots,
        ensureCurrent,
        archiveOf: holder,
      );
      if (login == null) {
        complete = false;
        continue;
      }
      final owner = loginKind.ownerOf(login);
      if (owner == null || owner == holder) {
        if (only != null && login[_kAmberPubkeyKey] == only) {
          complete = false;
        }
        continue;
      }
      if (only != null && owner != only) continue;
      final own = await _readSlots(
        storage,
        slots,
        ensureCurrent,
        archiveOf: owner,
      );
      if (own == null) {
        complete = false;
        continue;
      }
      final hasOwn = loginKind.ownerOf(own) == owner;
      final occupied = !hasOwn && own[slots.first] != null;
      if (occupied && only == null) {
        complete = false;
        continue;
      }
      await _clearOrphanedPackage(storage, owner, own, ensureCurrent);
      for (final slot in slots) {
        final value = login[slot];
        if (occupied || (hasOwn && own[slot] != null)) continue;
        if (value != null) {
          await _writeArchive(storage, '${slot}_$owner', value, ensureCurrent);
        }
      }
      // What names the owner goes last.
      await _clearSlots(storage, [
        for (final slot in slots.reversed) '${slot}_$holder',
      ], ensureCurrent);
      Log.info(
        'Took a login of ${pubkeyForLogs(owner)} out of the archive of '
        '${pubkeyForLogs(holder)}',
        name: 'SignerSecureStore',
        category: LogCategory.auth,
      );
    }
    return complete;
  }

  /// Makes room for a login only if the existing archive is safe to replace.
  /// A relocation that could not complete must leave both logins intact.
  Future<void> _prepareArchive(
    FlutterSecureStorage storage,
    String owner,
    _ArchivedLoginKind kind,
    Map<String, String?> incoming,
    void Function()? ensureCurrent,
  ) async {
    await _emptyArchiveOf(storage, owner, ensureCurrent, kind: kind);
    final destination = await _readSlots(
      storage,
      kind.slots,
      ensureCurrent,
      archiveOf: owner,
    );
    if (destination == null ||
        (kind.ownerOf(destination) != owner &&
            destination[kind.slots.first] != null &&
            kind.slots.any((slot) => destination[slot] != incoming[slot]))) {
      throw const AccountStorageException(
        'Cannot replace an unverified signer archive',
      );
    }
    await _clearOrphanedPackage(storage, owner, destination, ensureCurrent);
  }

  /// Deletes the package in [owner]'s [archive] when its pubkey is gone.
  ///
  /// Earlier versions deleted the pubkey first, so a clean-up that stopped
  /// half-way left the package. It is no login by itself, and the next one
  /// filed there must not take it over.
  Future<void> _clearOrphanedPackage(
    FlutterSecureStorage storage,
    String owner,
    Map<String, String?> archive,
    void Function()? ensureCurrent,
  ) async {
    if (archive[_kAmberPubkeyKey] != null ||
        archive[_kAmberPackageKey] == null) {
      return;
    }
    await _clearSlots(storage, ['${_kAmberPackageKey}_$owner'], ensureCurrent);
  }

  /// Copies the shared Keycast session into its owner's archive when it
  /// verifiably belongs to another account than [activeOwner].
  ///
  /// A session holds its own tokens, so one is also copied while a separate
  /// token slot cannot be read. Returns whether the shared slots, which keep
  /// their copy, can be cleared: not while one of them cannot be read.
  Future<bool> _fileForeignOAuthSession(
    FlutterSecureStorage storage,
    String? activeOwner,
    void Function()? ensureCurrent,
  ) async {
    final shared = await _readSharedSession(storage, ensureCurrent);
    if (shared == null) return false;
    final (:raw, :session) = shared;
    final owner = session.userPubkey;
    if (owner == null ||
        owner == activeOwner ||
        !_canonicalPubkey.hasMatch(owner)) {
      return false;
    }
    // Read one by one: a token that cannot be read must not hide a mismatch in
    // the other.
    final refreshSlot = await _readSlots(storage, const [
      _kKeycastRefreshTokenKey,
    ], ensureCurrent);
    final handleSlot = await _readSlots(storage, const [
      _kKeycastAuthHandleKey,
    ], ensureCurrent);
    final refreshToken = refreshSlot?[_kKeycastRefreshTokenKey];
    final handle = handleSlot?[_kKeycastAuthHandleKey];
    if ((refreshToken != null && refreshToken != session.refreshToken) ||
        (handle != null && handle != session.authorizationHandle)) {
      return false;
    }
    await _writeArchive(
      storage,
      _keycastSessionKey(owner),
      raw,
      ensureCurrent,
    );
    Log.info(
      'Filed the shared Keycast session of ${pubkeyForLogs(owner)} under its '
      'owner while ${pubkeyForLogs(activeOwner)} uses the shared slots',
      name: 'SignerSecureStore',
      category: LogCategory.auth,
    );
    return refreshSlot != null && handleSlot != null;
  }

  /// The bunker counterpart of [_fileForeignOAuthSession].
  Future<bool> _fileForeignBunkerLogin(
    FlutterSecureStorage storage,
    String? activeOwner,
    void Function()? ensureCurrent,
  ) async {
    final slots = await _readSlots(storage, const [
      _kBunkerInfoKey,
    ], ensureCurrent);
    final raw = slots?[_kBunkerInfoKey];
    if (raw == null) return false;
    final owner = bunkerLoginOwner(raw);
    if (owner == null || owner == activeOwner) return false;
    await _prepareArchive(
      storage,
      owner,
      _ArchivedLoginKind.bunker,
      slots!,
      ensureCurrent,
    );
    await _writeArchive(
      storage,
      '${_kBunkerInfoKey}_$owner',
      raw,
      ensureCurrent,
    );
    Log.info(
      'Filed the shared bunker login of ${pubkeyForLogs(owner)} under its '
      'owner while ${pubkeyForLogs(activeOwner)} uses the shared slots',
      name: 'SignerSecureStore',
      category: LogCategory.auth,
    );
    return true;
  }

  /// The Amber counterpart of [_fileForeignOAuthSession].
  Future<bool> _fileForeignAmberLogin(
    FlutterSecureStorage storage,
    String? activeOwner,
    void Function()? ensureCurrent,
  ) async {
    final login =
        await _readSlots(storage, const [
          _kAmberPubkeyKey,
          _kAmberPackageKey,
        ], ensureCurrent) ??
        const {};
    final owner = _amberLoginOwner(login);
    if (owner == null || owner == activeOwner) return false;
    final package = login[_kAmberPackageKey];
    await _prepareArchive(
      storage,
      owner,
      _ArchivedLoginKind.amber,
      login,
      ensureCurrent,
    );
    await _writeArchive(
      storage,
      '${_kAmberPubkeyKey}_$owner',
      owner,
      ensureCurrent,
    );
    // A clean-up that stopped half-way leaves a login without its package, so
    // the one filed with it stays.
    if (package != null) {
      await _writeArchive(
        storage,
        '${_kAmberPackageKey}_$owner',
        package,
        ensureCurrent,
      );
    }
    Log.info(
      'Filed the shared Amber login of ${pubkeyForLogs(owner)} under its '
      'owner while ${pubkeyForLogs(activeOwner)} uses the shared slots',
      name: 'SignerSecureStore',
      category: LogCategory.auth,
    );
    return true;
  }

  /// The shared Keycast session, or null when there is none that can be read.
  Future<({String raw, KeycastSession session})?> _readSharedSession(
    FlutterSecureStorage storage,
    void Function()? ensureCurrent,
  ) async {
    final slots = await _readSlots(storage, const [
      'keycast_session',
    ], ensureCurrent);
    final raw = slots?['keycast_session'];
    if (raw == null) return null;
    try {
      return (raw: raw, session: _decodeSession(raw));
    } on Object {
      // A damaged session names no owner; sign-out keeps refusing it.
      return null;
    }
  }

  /// Reads [slots], the shared ones or those in the archive of [archiveOf], or
  /// null when one cannot be read.
  ///
  /// On Android, a value that can no longer be decrypted fails every read until
  /// it is replaced. Passing that on would block the sign-in that replaces it.
  /// A read can also fail just once, so a second one decides.
  Future<Map<String, String?>?> _readSlots(
    FlutterSecureStorage storage,
    List<String> slots,
    void Function()? ensureCurrent, {
    String? archiveOf,
  }) async {
    final values = <String, String?>{};
    var readable = true;
    for (final slot in slots) {
      ensureCurrent?.call();
      final key = archiveOf == null ? slot : '${slot}_$archiveOf';
      try {
        values[slot] = await storage
            .read(key: key)
            .onError((_, _) => storage.read(key: key));
      } on Object catch (error) {
        readable = false;
        Log.warning(
          'Could not read the ${archiveOf == null ? 'shared' : 'archived'} '
          '$slot slot: $error',
          name: 'SignerSecureStore',
          category: LogCategory.auth,
        );
      }
    }
    ensureCurrent?.call();
    return readable ? values : null;
  }

  /// Writes [raw] to [key] and reads it back.
  Future<void> _writeArchive(
    FlutterSecureStorage storage,
    String key,
    String raw,
    void Function()? ensureCurrent,
  ) async {
    await storage.write(key: key, value: raw);
    ensureCurrent?.call();
    if (await storage.read(key: key) != raw) {
      throw const AccountStorageException(
        'Filed login archive readback did not match',
      );
    }
    ensureCurrent?.call();
  }

  /// Deletes [keys] in order and verifies each deletion.
  Future<void> _clearSlots(
    FlutterSecureStorage storage,
    List<String> keys,
    void Function()? ensureCurrent,
  ) async {
    for (final key in keys) {
      await storage.delete(key: key);
      ensureCurrent?.call();
      if (await storage.read(key: key) != null) {
        throw const AccountStorageException(
          'Signer storage kept a deleted login',
        );
      }
      ensureCurrent?.call();
    }
  }

  /// Deletes all per-account archived signer keys for a given pubkey.
  Future<void> clearArchive(String pubkeyHex) =>
      runCredentialTransaction(() async {
        if (_storage == null) return;
        Log.info(
          'clearArchive: removing all archives for ${pubkeyForLogs(pubkeyHex)}',
          name: 'SignerSecureStore',
          category: LogCategory.auth,
        );
        try {
          await _clearSlots(_storage, [
            '${_kAmberPackageKey}_$pubkeyHex',
            '${_kAmberPubkeyKey}_$pubkeyHex',
            '${_kBunkerInfoKey}_$pubkeyHex',
            _keycastSessionKey(pubkeyHex),
          ], null);
        } catch (e) {
          Log.warning(
            'clearArchive: failed for ${pubkeyForLogs(pubkeyHex)}: $e',
            name: 'SignerSecureStore',
            category: LogCategory.auth,
          );
        }
      });

  /// Removes only raw signer records with verified ownership and readback,
  /// including the account's bunker and Amber logins in the archives of
  /// [knownAccounts].
  /// Another account's bunker or Amber login in this archive goes to its owner.
  /// Any other mismatched or unknown archive remains intact and makes removal
  /// incomplete.
  Future<void> clearAccount(
    String pubkeyHex, {
    Iterable<String> knownAccounts = const [],
    void Function()? ensureCurrent,
  }) => runCredentialTransaction(
    () => _clearVerifiedAccount(
      pubkeyHex,
      knownAccounts,
      ensureCurrent: ensureCurrent,
    ),
  );

  /// Whether a restorable per-account signer archive exists for [pubkeyHex]
  /// under [source]. For divineOAuth, also validates the archived session's
  /// bound pubkey matches.
  Future<bool> hasArchive(String pubkeyHex, AuthenticationSource source) =>
      runCredentialTransaction(() async {
        final storage = _storage;
        if (storage == null) return false;
        try {
          switch (source) {
            case AuthenticationSource.amber:
              final pubkey = await storage.read(
                key: '${_kAmberPubkeyKey}_$pubkeyHex',
              );
              return pubkey != null && pubkey.isNotEmpty;
            case AuthenticationSource.bunker:
              final bunkerUrl = await storage.read(
                key: '${_kBunkerInfoKey}_$pubkeyHex',
              );
              return bunkerUrl != null && bunkerUrl.isNotEmpty;
            case AuthenticationSource.divineOAuth:
              final sessionJson = await storage.read(
                key: _keycastSessionKey(pubkeyHex),
              );
              if (sessionJson == null || sessionJson.isEmpty) return false;
              return _decodeSession(sessionJson).userPubkey == pubkeyHex;
            case AuthenticationSource.automatic:
            case AuthenticationSource.importedKeys:
            case AuthenticationSource.none:
            case AuthenticationSource.nip07:
              return false;
          }
        } catch (e) {
          Log.warning(
            'hasArchive: failed for ${pubkeyForLogs(pubkeyHex)}: $e',
            name: 'SignerSecureStore',
            category: LogCategory.auth,
          );
          return false;
        }
      });
}
