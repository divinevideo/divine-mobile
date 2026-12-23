// ABOUTME: Explicit account preference registry and local projection adapter.
// ABOUTME: Captures writes durably in account state before notifying services.

import 'dart:async';
import 'dart:convert';

import 'package:account_state_repository/account_state_repository.dart';
import 'package:openvine/config/official_accounts.dart';
import 'package:openvine/models/content_filter_preference.dart';
import 'package:openvine/models/content_label.dart';
import 'package:openvine/models/legacy_content_filter_preferences.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unified_logger/unified_logger.dart';

/// The complete allowlist of account choices. Credentials, local consent,
/// hardware, permissions, caches and developer switches never enter this map.
abstract final class AccountPreferenceRegistry {
  /// The account's own 18+ confirmation.
  static const adultContentVerified = 'adult_content_verified';

  static const strings = {
    'content_language',
    'subtitle_target_language',
    'app_locale',
    'account_content_label',
  };
  static const booleans = <String>{
    adultContentVerified,
    'audio_sharing_enabled',
    'following_moderation_enabled',
    'show_divine_hosted_only',
    'show_verified_only',
    'stats_show_total_loops',
    'stats_show_video_loops',
    'stats_show_published_date',
  };
  static const notificationFields = {
    'likesEnabled',
    'commentsEnabled',
    'followsEnabled',
    'mentionsEnabled',
    'repostsEnabled',
    'newPostsEnabled',
    'campaignsEnabled',
    'directMessagesEnabled',
    'summarizedDeliveryEnabled',
  };
  static Set<String> get keys => {
    ...strings,
    ...booleans,
    'subtitle_keep_original_languages',
    'feed_aspect_ratio_preference',
    'appearance_mode_preference',
    for (final label in ContentLabel.values) 'content_filter/${label.value}',
    for (final field in notificationFields) 'notifications/$field',
  };

  static bool accepts(String key, Object? value) {
    if (RegExp(r'^trusted_labeler/[0-9a-f]{64}$').hasMatch(key)) {
      return value == null || value is bool;
    }
    if (!keys.contains(key)) return false;
    if (value == null) return true;
    if (strings.contains(key)) return value is String;
    if (booleans.contains(key) || key.startsWith('notifications/')) {
      return value is bool;
    }
    if (key == 'subtitle_keep_original_languages') {
      return value is List && value.every((element) => element is String);
    }
    if (key == 'feed_aspect_ratio_preference') {
      return value == 'squareOnly' || value == 'squareAndPortrait';
    }
    if (key == 'appearance_mode_preference') {
      return value == 'system' || value == 'light' || value == 'dark';
    }
    return value == 'show' || value == 'warn' || value == 'hide';
  }
}

/// Account-scoped port shared by the existing preference services.
///
/// The provider creates this without auth dependencies, then the app's sync
/// binding attaches a fixed-account repository. This keeps cleanup/auth service
/// construction independent of the Nostr provider graph.
class AccountPreferenceStore {
  AccountPreferenceStore(this._preferences)
    : _projectionQueue = _deviceQueues[_preferences] ??= _ProjectionQueue();

  // Account containers share one native preference store. Serialize its local
  // projection across those containers so an already-issued outgoing write
  // settles before the incoming account projects. Expando does not retain a
  // disposed device store; independent device/test stores have independent queues.
  static final _deviceQueues = Expando<_ProjectionQueue>();
  final _ProjectionQueue _projectionQueue;

  static const projectionOwnerStorageKey =
      'account_preferences_projection_owner';

  /// Choices each account makes for itself. The import of older device settings
  /// leaves them out.
  static const _neverImported = <String>{
    AccountPreferenceRegistry.adultContentVerified,
  };

  /// Device-wide provenance, retained on switch to prevent cross-account seed.
  static const List<String> deviceScopedPrefsKeys = [projectionOwnerStorageKey];

  static String notificationMigrationStorageKey(String pubkey) =>
      'account_notification_preferences_migrated_$pubkey';

  static const publishedNotificationImportPrefix =
      'account_notification_preferences_imported_';

  /// Holds the notification choices this device added before it looked for the
  /// ones the account published earlier. An empty list means it has looked.
  static String publishedNotificationImportKey(String pubkey) =>
      '$publishedNotificationImportPrefix$pubkey';

  static String migrationStorageKey(String pubkey) =>
      'account_preferences_migrated_$pubkey';

  /// Owner-scoped source retained until legacy choices commit to the journal.
  /// This is local recovery data and never enters synchronized account fields.
  static const legacyImportStoragePrefix = 'account_preferences_legacy_import_';

  static String legacyImportStorageKey(String pubkey) =>
      '$legacyImportStoragePrefix$pubkey';

  final _changes = StreamController<void>.broadcast();

  /// Changes to the state served by [read] and [hasLoadedPreferences]. Bound
  /// journal commits are observable even if their device projection fails.
  Stream<void> get changes => _changes.stream;
  void _notifyChanges() {
    if (!_closed) _changes.add(null);
  }

  final SharedPreferences _preferences;
  AccountStateRepository? _repository;
  final _nativeWrites = <AccountStateRepository, Set<Future<void>>>{};
  StreamSubscription<Map<String, Object?>>? _subscription;
  bool _bound = false;
  bool _closed = false;
  bool _legacyOwnerMatches = false;
  bool _legacyImportPending = false;
  bool _legacySeedComplete = false;
  bool _legacySnapshotUnreadable = false;
  Set<String> _legacyUnknownCategories = {};
  Map<String, Object?> _legacyUncertainChoices = {};
  bool _projectionSuspended = false;
  int _generation = 0;

  bool get isBound => _bound;

  /// Whether the bound account's synced preferences were read from its relays
  /// since it was bound. Until then [read] serves what this device last knew.
  bool get hasReadAccount => _repository?.hasReadAccount ?? false;

  /// Readiness of the same account state that [read] serves. A readable
  /// device projection cannot certify missing or damaged bound-account state.
  bool get hasLoadedPreferences {
    if (_closed) return false;
    if (!_bound) return true;
    final repository = _repository;
    final keys = AccountPreferenceRegistry.keys;
    return repository != null &&
        !_legacyImportPending &&
        repository.hasReadableLocalState &&
        repository.values.entries.every(
          (entry) =>
              (!keys.contains(entry.key) &&
                  !entry.key.startsWith('trusted_labeler/')) ||
              AccountPreferenceRegistry.accepts(entry.key, entry.value),
        );
  }

  /// The account whose explicit choices can currently be read or written.
  String? get boundPubkey => _repository?.pubkey;

  /// Unset/reset fields resolve to the caller's device default, never another
  /// account's unscoped projection. Standalone services retain local behavior.
  Object? read(String key) {
    if (_bound) {
      if (key == 'subscribed_labeler_pubkeys') {
        return [
          for (final entry
              in _repository?.values.entries ??
                  const <MapEntry<String, Object?>>[])
            if (entry.key.startsWith('trusted_labeler/') &&
                entry.value == true &&
                AccountPreferenceRegistry.accepts(entry.key, entry.value))
              entry.key.substring('trusted_labeler/'.length),
        ];
      }
      final repository = _repository;
      if (_legacyImportPending &&
          _legacyUncertainChoices.containsKey(key) &&
          repository != null &&
          !repository.contains(key)) {
        return _legacyUncertainChoices[key];
      }
      final value = repository?.value(key);
      return AccountPreferenceRegistry.accepts(key, value) ? value : null;
    }
    return _preferences.get(key);
  }

  /// Capture before an operation's first await, including service initialization.
  /// A lease fails explicitly if an account switch interrupts that operation.
  AccountPreferenceWriteLease captureWrite() =>
      AccountPreferenceWriteLease._(this, _generation);

  Future<void> write(String key, Object? value) => writeValues({key: value});

  Future<void> writeValues(Map<String, Object?> values) async {
    if (_closed) throw StateError('Account preferences are closed');
    for (final entry in values.entries) {
      if (!AccountPreferenceRegistry.accepts(entry.key, entry.value)) {
        throw ArgumentError.value(
          entry.value,
          entry.key,
          'Unsupported account preference',
        );
      }
    }
    final repository = _repository;
    final generation = _generation;
    if (_bound && repository == null) {
      throw StateError('Account preferences are changing accounts');
    }
    if (repository != null) {
      await Future.wait([
        _rememberAddedNotifications(repository, values.keys),
        repository.setValues(values),
      ]);
      if (_closed || generation != _generation) {
        throw StateError('Account changed during preference write');
      }
      await _project(generation);
    } else {
      for (final entry in values.entries) {
        await _writeProjection(entry.key, entry.value);
      }
      if (!_closed && generation == _generation) _notifyChanges();
    }
  }

  /// Called once per identity/client binding, before relay reconciliation.
  Future<void> bind(AccountStateRepository repository) async {
    if (_closed) return;
    final generation = ++_generation;
    // Establish import readiness before exposing the account. An absent journal
    // is known empty only after its eligible legacy choices have been seeded.
    final marker = migrationStorageKey(repository.pubkey);
    _legacyOwnerMatches =
        _preferences.getString('current_user_pubkey_hex') ==
            repository.pubkey &&
        (_preferences.getString(projectionOwnerStorageKey) == null ||
            _preferences.getString(projectionOwnerStorageKey) ==
                repository.pubkey);
    final hasLegacySnapshot = _preferences.containsKey(
      legacyImportStorageKey(repository.pubkey),
    );
    _legacyImportPending =
        hasLegacySnapshot ||
        (_legacyOwnerMatches && _preferences.getBool(marker) != true);
    _legacySeedComplete = !_legacyImportPending;
    _legacySnapshotUnreadable = false;
    _legacyUnknownCategories = {};
    _legacyUncertainChoices = {};
    _bound = true;
    _repository = repository;
    // Reads serve this account from here on, so notify now: listeners that
    // compare values then see the projection's notification below as no
    // change. A legacy seed can still change them, and notifies again.
    _notifyChanges();
    await _subscription?.cancel();
    if (_closed || generation != _generation) return;
    _subscription = repository.changes.listen((_) {
      if (_closed ||
          generation != _generation ||
          !identical(_repository, repository)) {
        return;
      }
      // The repository publishes after its durable journal commit. Reads
      // already serve that state; secondary device writes must not delay or
      // suppress its policy/readiness notification, including while suspended.
      _refreshLegacyImportReadiness(repository);
      _notifyChanges();
      unawaited(
        _project(generation).catchError((Object error, StackTrace stack) {
          Log.warning(
            'Unable to refresh account preference projection',
            name: 'AccountPreferenceStore',
            category: LogCategory.system,
          );
        }),
      );
    });

    // Only a proven local owner may contribute pre-sync explicit choices.
    // Older category JSON materialized defaults, so import deviations only.
    if (!_legacyOwnerMatches) {
      await _writeOwnedProjection(
        repository,
        notificationMigrationStorageKey(repository.pubkey),
        true,
      );
      if (_closed || generation != _generation) return;
    }
    if (_legacyImportPending) {
      final legacy = <String, Object?>{};
      Object? categorySource;
      int? olderAdultIndex;
      if (hasLegacySnapshot) {
        final snapshot = _readLegacySnapshot(
          _preferences.get(legacyImportStorageKey(repository.pubkey)),
        );
        if (snapshot == null) {
          _legacySnapshotUnreadable = true;
          await _project(generation);
          return;
        }
        legacy.addAll(snapshot.values);
        categorySource = snapshot.categorySource;
        olderAdultIndex = snapshot.adultPreference;
      } else {
        for (final key in AccountPreferenceRegistry.keys) {
          if (key.contains('/')) continue;
          final value = _preferences.get(key);
          if (value != null && AccountPreferenceRegistry.accepts(key, value)) {
            legacy[key] = value;
          }
        }
        for (final pubkey
            in _preferences.getStringList('subscribed_labeler_pubkeys') ??
                <String>[]) {
          final key = 'trusted_labeler/$pubkey';
          if (!isModerationAccount(pubkey) &&
              AccountPreferenceRegistry.accepts(key, true)) {
            legacy[key] = true;
          }
        }
        categorySource = _preferences.get(
          LegacyContentFilterPreferences.storageKey,
        );
        if (_preferences.get(
              LegacyContentFilterPreferences.migrationStorageKey,
            ) !=
            true) {
          final older = _preferences.get(
            LegacyContentFilterPreferences.adultPreferenceStorageKey,
          );
          if (LegacyContentFilterPreferences.adultPreference(older) != null) {
            olderAdultIndex = older! as int;
          }
        }
      }
      _neverImported.forEach(legacy.remove);
      final categories = _readLegacyCategories(
        categorySource,
        older: LegacyContentFilterPreferences.adultPreference(olderAdultIndex),
      );
      _legacyUnknownCategories = categories.unknown;
      _legacyUncertainChoices = categories.uncertain;
      final hasLegacyChoices =
          legacy.isNotEmpty ||
          categories.values.isNotEmpty ||
          categories.unknown.isNotEmpty;
      if (hasLegacyChoices && !hasLegacySnapshot) {
        // Preserve before seeding or projecting: another account may replace
        // the shared device keys before this owner returns. Include the other
        // proven legacy choices so an interrupted seed can resume safely.
        await _writeOwnedProjection(
          repository,
          legacyImportStorageKey(repository.pubkey),
          jsonEncode({
            'version': 1,
            'values': legacy,
            'categorySource': categorySource,
            'adultPreference': olderAdultIndex,
          }),
        );
        if (_closed || generation != _generation) return;
      }
      legacy.addAll(categories.values);
      await repository.seed(legacy);
      if (_closed || generation != _generation) return;
      _legacySeedComplete = true;
      _refreshLegacyImportReadiness(repository);
      _notifyChanges();
      if (!_legacyImportPending) {
        await _writeOwnedProjection(repository, marker, true);
      }
    }
    await _project(generation);
  }

  void _refreshLegacyImportReadiness(AccountStateRepository repository) {
    if (!_legacyImportPending ||
        !_legacySeedComplete ||
        _legacySnapshotUnreadable) {
      return;
    }
    // Presence includes explicit null resets. Unrelated fields and defaults
    // cannot replace unknown choices; only valid committed category intent can.
    if (_legacyUnknownCategories.every(
      (key) =>
          repository.contains(key) &&
          AccountPreferenceRegistry.accepts(key, repository.value(key)),
    )) {
      _legacyImportPending = false;
    }
  }

  static ({
    Map<String, Object?> values,
    Object? categorySource,
    int? adultPreference,
  })?
  _readLegacySnapshot(Object? raw) {
    if (raw is! String) return null;
    try {
      final snapshot = jsonDecode(raw);
      if (snapshot is! Map<String, dynamic> ||
          snapshot['version'] != 1 ||
          !snapshot.containsKey('categorySource')) {
        return null;
      }
      final values = snapshot['values'];
      if (values is! Map<String, dynamic> ||
          !values.entries.every(
            (entry) =>
                !entry.key.startsWith('content_filter/') &&
                AccountPreferenceRegistry.accepts(entry.key, entry.value),
          )) {
        return null;
      }
      final categorySource = snapshot['categorySource'];
      final adult = snapshot['adultPreference'];
      if (adult != null &&
          (adult is! int ||
              LegacyContentFilterPreferences.adultPreference(adult) == null)) {
        return null;
      }
      final categories = _readLegacyCategories(
        categorySource,
        older: LegacyContentFilterPreferences.adultPreference(adult),
      );
      if (values.isEmpty &&
          categories.values.isEmpty &&
          categories.unknown.isEmpty) {
        return null;
      }
      return (
        values: values,
        categorySource: categorySource,
        adultPreference: adult as int?,
      );
    } on FormatException {
      return null;
    }
  }

  static ({
    Map<String, Object?> values,
    Set<String> unknown,
    Map<String, Object?> uncertain,
  })
  _readLegacyCategories(Object? source, {ContentFilterPreference? older}) {
    final policy = LegacyContentFilterPreferences.decode(source)
        .withAdultPreference(older);
    return (
      values: {
        for (final entry in policy.choices.entries)
          if (!policy.unknown.contains(entry.key) &&
              entry.value !=
                  (contentFilterDefaults[entry.key] ??
                      ContentFilterPreference.show))
            'content_filter/${entry.key.value}': entry.value.name,
      },
      unknown: {
        for (final label in policy.unknown) 'content_filter/${label.value}',
      },
      uncertain: {
        for (final entry in policy.choices.entries)
          if (policy.unknown.contains(entry.key))
            'content_filter/${entry.key.value}': entry.value.name,
      },
    );
  }

  /// Migrates an explicitly present Hive push record only with the same
  /// ownership evidence used for the SharedPreferences migration.
  Future<void> seedLegacyNotificationPreferences(
    Map<String, Object?> values,
  ) async {
    final repository = _repository;
    if (repository == null || !_legacyOwnerMatches || _closed) return;
    final generation = _generation;
    final marker = notificationMigrationStorageKey(repository.pubkey);
    if (_preferences.getBool(marker) == true) return;
    final choices = {
      for (final entry in values.entries)
        if (AccountPreferenceRegistry.accepts(entry.key, entry.value))
          entry.key: entry.value,
    };
    await Future.wait([
      _rememberAddedNotifications(repository, choices.keys),
      repository.seed(choices),
    ]);
    if (_closed || generation != _generation) return;
    await _writeOwnedProjection(repository, marker, true);
    await _project(generation);
  }

  /// Whether the push settings the account published before it synced them
  /// still have to be imported: its events held no notification choice but
  /// those this device added, and this device never looked for older ones.
  bool get needsPublishedNotificationImport {
    final repository = _repository;
    if (repository == null || !repository.hasReadAccount) return false;
    final added = _preferences.getStringList(
      publishedNotificationImportKey(repository.pubkey),
    );
    if (added != null && added.isEmpty) return false;
    return !repository.keysAtFirstRead.any(
      (key) =>
          key.startsWith('notifications/') && !(added?.contains(key) ?? false),
    );
  }

  /// Keeps apart the notification choices among [keys] that only this device
  /// added: once sent, the account returns them like any other. Start it
  /// together with their write, after which they no longer look added.
  Future<void> _rememberAddedNotifications(
    AccountStateRepository repository,
    Iterable<String> keys,
  ) {
    final marker = publishedNotificationImportKey(repository.pubkey);
    final known = _preferences.getStringList(marker);
    final added = {
      ...?known,
      for (final key in keys)
        if (key.startsWith('notifications/') && !repository.contains(key)) key,
    };
    return (known != null && known.isEmpty) ||
            added.length == (known?.length ?? 0)
        ? Future<void>.value()
        : _writeOwnedProjection(repository, marker, added.toList());
  }

  /// Adds the choices found in those settings, [values], to the account unless
  /// it holds newer ones, and stops asking for them.
  Future<void> importPublishedNotifications(
    Map<String, Object?> values,
  ) async {
    final repository = _repository;
    if (repository == null || _closed) return;
    final generation = _generation;
    await repository.seed({
      for (final entry in values.entries)
        if (AccountPreferenceRegistry.accepts(entry.key, entry.value))
          entry.key: entry.value,
    });
    if (_closed || generation != _generation) return;
    await _writeOwnedProjection(
      repository,
      publishedNotificationImportKey(repository.pubkey),
      const <String>[],
    );
    _notifyChanges();
    if (values.isEmpty) return;
    // The repository keeps them pending until a synchronization succeeds.
    unawaited(
      repository.synchronize().catchError((Object error) {
        Log.warning(
          'Imported push settings are not synced yet: ${error.runtimeType}',
          name: 'AccountPreferenceStore',
          category: LogCategory.system,
        );
      }),
    );
  }

  /// Stop exposing outgoing-account data immediately during teardown.
  void detach() {
    ++_generation;
    _bound = true;
    _repository = null;
    _legacyOwnerMatches = false;
    unawaited(_subscription?.cancel());
    _subscription = null;
    final generation = _generation;
    scheduleMicrotask(() {
      if (!_closed && generation == _generation) _notifyChanges();
    });
  }

  /// Invalidates only this repository's binding and drains native writes that
  /// were already issued for it. Queued projections are generation-fenced;
  /// another account's active write is never part of this owner's drain.
  Future<void> stopProjection(AccountStateRepository repository) {
    if (identical(_repository, repository)) detach();
    return Future.wait<void>(
      _nativeWrites[repository]?.toList() ?? const [],
    );
  }

  /// Stops projecting into the device-wide preference keys while this store's
  /// account is switched away from, and waits for the writes it already
  /// issued. Reads keep serving the account's values, so its screens do not
  /// change while the switch runs.
  ///
  /// The outgoing container outlives the switch until its push cleanup
  /// settles, and its repository keeps syncing until then; a change it
  /// receives must not land in keys the incoming account now owns (#8313).
  Future<void> suspendProjection() {
    _projectionSuspended = true;
    // Only their settling matters here: the projection that issued a write
    // reports its failure.
    return Future.wait<void>([
      for (final writes in _nativeWrites.values.toList())
        for (final write in writes.toList())
          write.then<void>((_) {}, onError: (Object _, StackTrace _) {}),
    ]);
  }

  /// Projects again after a switch that rolled back, restoring the keys the
  /// incoming account's cleanup may already have cleared.
  void resumeProjection() {
    if (!_projectionSuspended) return;
    _projectionSuspended = false;
    unawaited(
      _project(_generation).catchError((Object error, StackTrace stack) {
        Log.warning(
          'Unable to restore account preference projection',
          name: 'AccountPreferenceStore',
          category: LogCategory.system,
        );
      }),
    );
  }

  Future<void> _writeOwnedProjection(
    AccountStateRepository repository,
    String key,
    Object? value,
  ) {
    final pending = _nativeWrites.putIfAbsent(repository, () => {});
    final write = _writeProjection(key, value);
    pending.add(write);
    void finished() {
      pending.remove(write);
      if (pending.isEmpty) _nativeWrites.remove(repository);
    }

    // Observe completion without replacing the operation's error for its
    // caller or a concurrently awaiting cleanup barrier.
    unawaited(
      write.then<void>(
        (_) => finished(),
        onError: (Object _, StackTrace _) => finished(),
      ),
    );
    return write;
  }

  /// Whether a projection started for [generation] may still write.
  bool _projects(int generation) =>
      !_closed && !_projectionSuspended && generation == _generation;

  Future<void> _project(int generation) {
    final next = _projectionQueue.tail.then((_) async {
      if (!_projects(generation)) return;
      final repository = _repository;
      if (repository == null) return;
      // Keep source finalization and content writes consistent across awaits.
      final projectContent = !_legacyImportPending;
      // Unseeded device choices cannot be replaced by journal defaults.
      final projectDefaults = _legacySeedComplete;
      if (projectContent) {
        // The bound journal now owns known policy, including explicit resets.
        // Retire the older producer before projecting defaults that it could
        // otherwise reinterpret as missing choices on the next initialization.
        if (_preferences.get(
              LegacyContentFilterPreferences.migrationStorageKey,
            ) !=
            true) {
          await _writeOwnedProjection(
            repository,
            LegacyContentFilterPreferences.migrationStorageKey,
            true,
          );
          if (!_projects(generation)) return;
        }
        final legacyKey = legacyImportStorageKey(repository.pubkey);
        if (_preferences.containsKey(legacyKey)) {
          // Journal recovery already completed. Keep the source if finalization
          // fails, so a restart cannot mistake unknown policy for defaults.
          await _writeOwnedProjection(
            repository,
            migrationStorageKey(repository.pubkey),
            true,
          );
          if (!_projects(generation)) return;
          await _writeOwnedProjection(repository, legacyKey, null);
        }
      }
      await _writeOwnedProjection(
        repository,
        projectionOwnerStorageKey,
        repository.pubkey,
      );
      for (final key in AccountPreferenceRegistry.keys) {
        if (!_projects(generation)) return;
        if (key.contains('/')) continue;
        // Missing fields may still have unseeded choices on the device.
        if (!projectDefaults && !repository.contains(key)) continue;
        await _writeOwnedProjection(repository, key, read(key));
      }
      if (!_projects(generation)) return;
      if (projectDefaults) {
        await _writeOwnedProjection(
          repository,
          'subscribed_labeler_pubkeys',
          (read('subscribed_labeler_pubkeys')! as List).cast<String>(),
        );
      }
      if (!_projects(generation)) return;
      if (projectContent) {
        final categories = <String, String>{};
        for (final label in ContentLabel.values) {
          final value = read('content_filter/${label.value}');
          if (value is String) categories[label.value] = value;
        }
        await _writeOwnedProjection(
          repository,
          LegacyContentFilterPreferences.storageKey,
          jsonEncode(categories),
        );
      }
      if (!_closed && generation == _generation) _notifyChanges();
    });
    // Keep later projections usable even after a platform-storage error.
    _projectionQueue.tail = next.catchError((Object _, StackTrace _) {});
    return next;
  }

  Future<void> _writeProjection(String key, Object? value) async {
    final bool saved;
    if (value == null) {
      saved = await _preferences.remove(key);
    } else if (value is bool) {
      saved = await _preferences.setBool(key, value);
    } else if (value is String) {
      saved = await _preferences.setString(key, value);
    } else {
      saved = await _preferences.setStringList(
        key,
        (value as List).cast<String>(),
      );
    }
    if (!saved) throw StateError('Unable to persist account preference');
  }

  void dispose() {
    _closed = true;
    ++_generation;
    unawaited(_subscription?.cancel());
    unawaited(_changes.close());
  }
}

class _ProjectionQueue {
  Future<void> tail = Future<void>.value();
}

/// Binds an asynchronous service operation to its initiating account generation.
/// The store still owns durable writes; this lease guards awaits before the
/// first write and between writes, including completion of local projections.
class AccountPreferenceWriteLease {
  AccountPreferenceWriteLease._(this._store, this._generation);

  final AccountPreferenceStore _store;
  final int _generation;

  bool get isCurrent => !_store._closed && _generation == _store._generation;

  void ensureCurrent() {
    if (!isCurrent) {
      throw StateError('Account changed during preference operation');
    }
  }

  Future<void> write(String key, Object? value) => writeValues({key: value});

  Future<void> writeValues(Map<String, Object?> values) async {
    ensureCurrent();
    await _store.writeValues(values);
    ensureCurrent();
  }

  Future<void> seedLegacyNotificationPreferences(
    Map<String, Object?> values,
  ) async {
    ensureCurrent();
    await _store.seedLegacyNotificationPreferences(values);
    ensureCurrent();
  }
}
