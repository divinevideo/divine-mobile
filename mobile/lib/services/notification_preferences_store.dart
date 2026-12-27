// ABOUTME: Keeps push notification preferences on the device.
// ABOUTME: Holds the unsent choices and publish markers of each account.

import 'dart:convert';

import 'package:hive_ce/hive.dart';
import 'package:openvine/constants/hive_box_names.dart';
import 'package:openvine/models/notification_preferences.dart';
import 'package:openvine/services/hive_box_opener.dart';
import 'package:unified_logger/unified_logger.dart';

typedef NotificationPreferencesDirtyRead = ({
  NotificationPreferences? preferences,
  bool succeeded,
});

abstract interface class NotificationPreferencesStore {
  Future<NotificationPreferences> loadPreferences();
  Future<void> savePreferences(NotificationPreferences preferences);

  /// Drops the cached preferences shared by every account on this device.
  ///
  /// Unlike the `_dirty_<pubkey>` and `_schema_<pubkey>` entries beside it,
  /// this one carries no pubkey, so it is the departing account's choices
  /// until something clears it (#8314).
  Future<void> clearPreferences();

  /// Reports whether the dirty snapshot was persisted, without throwing for I/O.
  Future<bool> markDirty(
    String pubkey,
    NotificationPreferences preferences,
  );
  Future<NotificationPreferences?> loadDirty(String pubkey);

  /// Distinguishes a readable empty outbox from a failed read.
  Future<NotificationPreferencesDirtyRead> readDirty(String pubkey);
  Future<void> clearDirty(String pubkey);
  Future<void> clearDirtyIfMatches(
    String pubkey,
    NotificationPreferences preferences,
  );

  /// Schema version of the kinds list last published for [pubkey], or `null`
  /// when nothing has been published since the marker was introduced. Negative
  /// when it went out with a protected minor's forced summarized delivery, so
  /// compare two versions for equality, never by order.
  Future<int?> loadPublishedSchemaVersion(String pubkey);

  Future<void> savePublishedSchemaVersion(String pubkey, int version);
}

class HiveNotificationPreferencesStore implements NotificationPreferencesStore {
  const HiveNotificationPreferencesStore({
    required Future<Box<dynamic>> Function() openBox,
    Future<Box<dynamic>> Function()? openDirtyBox,
  }) : _openBox = openBox,
       _openDirtyBox =
           openDirtyBox ?? HiveNotificationPreferencesStore.openDirtyBox;

  final Future<Box<dynamic>> Function() _openBox;
  final Future<Box<dynamic>> Function() _openDirtyBox;

  static const String _boxName = HiveBoxNames.notifications;
  static const String _dirtyBoxName =
      HiveBoxNames.pushNotificationPreferencesDirty;
  static const _prefsKey = 'push_preferences';
  static const _dirtyPrefix = 'push_preferences_dirty_';
  static const _schemaVersionPrefix = 'push_preferences_schema_';
  static const _createdAtPrefix = 'push_preferences_created_at_';

  Future<NotificationPreferences?> loadExplicitPreferences() async {
    final box = await _openBox();
    final stored = box.get(_prefsKey);
    if (stored is! String) return null;
    final decoded = jsonDecode(stored);
    if (decoded is! Map<String, dynamic>) return null;
    return NotificationPreferences.fromJson(decoded);
  }

  @override
  Future<NotificationPreferences> loadPreferences() async {
    try {
      final box = await _openBox();
      final stored = box.get(_prefsKey) as String?;
      if (stored == null) {
        return const NotificationPreferences();
      }

      final json = jsonDecode(stored) as Map<String, dynamic>;
      return NotificationPreferences.fromJson(json);
    } on FormatException catch (error) {
      Log.warning(
        'Failed to decode push notification preferences: $error',
        name: 'NotificationPreferencesService',
        category: LogCategory.system,
      );
      return const NotificationPreferences();
    } on Object catch (error) {
      Log.warning(
        'Failed to load push notification preferences from Hive: $error',
        name: 'NotificationPreferencesService',
        category: LogCategory.system,
      );
      return const NotificationPreferences();
    }
  }

  @override
  Future<void> savePreferences(NotificationPreferences preferences) async {
    try {
      final box = await _openBox();
      await box.put(_prefsKey, jsonEncode(preferences.toJson()));
    } on Object catch (error) {
      Log.warning(
        'Failed to persist push notification preferences: $error',
        name: 'NotificationPreferencesService',
        category: LogCategory.system,
      );
    }
  }

  @override
  Future<void> clearPreferences() async {
    try {
      final box = await _openBox();
      await box.delete(_prefsKey);
    } on Object catch (error) {
      Log.warning(
        'Failed to clear push notification preferences: $error',
        name: 'NotificationPreferencesService',
        category: LogCategory.system,
      );
      rethrow;
    }
  }

  @override
  Future<bool> markDirty(
    String pubkey,
    NotificationPreferences preferences,
  ) async {
    try {
      final box = await _openDirtyBox();
      await box.put(_dirtyKey(pubkey), jsonEncode(preferences.toJson()));
      return true;
    } on Object catch (error) {
      Log.warning(
        'Failed to mark push notification preferences dirty: $error',
        name: 'NotificationPreferencesService',
        category: LogCategory.system,
      );
      return false;
    }
  }

  @override
  Future<NotificationPreferences?> loadDirty(String pubkey) async =>
      (await readDirty(pubkey)).preferences;

  @override
  Future<NotificationPreferencesDirtyRead> readDirty(String pubkey) async {
    try {
      final box = await _openDirtyBox();
      final stored = box.get(_dirtyKey(pubkey)) as String?;
      if (stored == null) return (preferences: null, succeeded: true);

      final json = jsonDecode(stored) as Map<String, dynamic>;
      return (
        preferences: NotificationPreferences.fromJson(json),
        succeeded: true,
      );
    } on Object catch (error) {
      Log.warning(
        'Failed to load dirty push notification preferences: $error',
        name: 'NotificationPreferencesService',
        category: LogCategory.system,
      );
      return (preferences: null, succeeded: false);
    }
  }

  @override
  Future<void> clearDirty(String pubkey) async {
    try {
      final box = await _openDirtyBox();
      await box.delete(_dirtyKey(pubkey));
    } on Object catch (error) {
      Log.warning(
        'Failed to clear dirty push notification preferences: $error',
        name: 'NotificationPreferencesService',
        category: LogCategory.system,
      );
    }
  }

  @override
  Future<void> clearDirtyIfMatches(
    String pubkey,
    NotificationPreferences preferences,
  ) async {
    try {
      final box = await _openDirtyBox();
      final stored = box.get(_dirtyKey(pubkey)) as String?;
      if (stored == null) return;

      final json = jsonDecode(stored) as Map<String, dynamic>;
      final currentPreferences = NotificationPreferences.fromJson(json);
      if (currentPreferences == preferences) {
        await box.delete(_dirtyKey(pubkey));
      }
    } on Object catch (error) {
      Log.warning(
        'Failed to conditionally clear dirty push notification preferences: $error',
        name: 'NotificationPreferencesService',
        category: LogCategory.system,
      );
    }
  }

  @override
  Future<int?> loadPublishedSchemaVersion(String pubkey) async {
    try {
      final box = await _openDirtyBox();
      return box.get(_schemaVersionKey(pubkey)) as int?;
    } on Object catch (error) {
      Log.warning(
        'Failed to load published preferences schema version: $error',
        name: 'NotificationPreferencesService',
        category: LogCategory.system,
      );
      return null;
    }
  }

  @override
  Future<void> savePublishedSchemaVersion(String pubkey, int version) async {
    try {
      final box = await _openDirtyBox();
      await box.put(_schemaVersionKey(pubkey), version);
    } on Object catch (error) {
      Log.warning(
        'Failed to persist published preferences schema version: $error',
        name: 'NotificationPreferencesService',
        category: LogCategory.system,
      );
    }
  }

  /// Highest kind-3083 `created_at` previously signed and handed to a relay
  /// for [pubkey], or `null` when none has been recorded yet.
  Future<int?> loadLastPublishedCreatedAt(String pubkey) async {
    try {
      final box = await _openDirtyBox();
      return box.get(_createdAtKey(pubkey)) as int?;
    } on Object catch (error) {
      Log.warning(
        'Failed to load published preferences timestamp: $error',
        name: 'NotificationPreferencesService',
        category: LogCategory.system,
      );
      return null;
    }
  }

  Future<void> saveLastPublishedCreatedAt(String pubkey, int createdAt) async {
    try {
      final box = await _openDirtyBox();
      await box.put(_createdAtKey(pubkey), createdAt);
    } on Object catch (error) {
      Log.warning(
        'Failed to persist published preferences timestamp: $error',
        name: 'NotificationPreferencesService',
        category: LogCategory.system,
      );
    }
  }

  static Future<Box<dynamic>> openBox() =>
      HiveBoxOpener.open<dynamic>(_boxName);
  static Future<Box<dynamic>> openDirtyBox() =>
      HiveBoxOpener.open<dynamic>(_dirtyBoxName);

  static String _dirtyKey(String pubkey) => '$_dirtyPrefix$pubkey';

  static String _schemaVersionKey(String pubkey) =>
      '$_schemaVersionPrefix$pubkey';

  static String _createdAtKey(String pubkey) => '$_createdAtPrefix$pubkey';
}
