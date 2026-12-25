// ABOUTME: Retires the old first-launch archive snapshot and imports curated profiles.
// ABOUTME: The frozen snapshot is used only to identify its exact cache revisions.

import 'dart:convert';

import 'package:db_client/db_client.dart';
import 'package:drift/drift.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:openvine/services/classic_viner_seed_preload_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unified_logger/unified_logger.dart';

class SeedDataPreloadService {
  // TODO(#12505): Remove the cleanup and this asset once old builds have aged
  // out.
  static const _seedAsset = 'assets/seed_data/seed_events.json';
  static const _cleanupKey = 'retired_archive_seed_removed_v1';

  /// The imported rows sit in the device database, which every account shares.
  static const List<String> deviceScopedPrefsKeys = [_cleanupKey];

  /// Removes the retired archive snapshot once per device, then imports the
  /// curated classic profiles.
  ///
  /// A failed cleanup is logged and retried on the next launch. It never stops
  /// the curated import.
  static Future<void> loadSeedDataIfNeeded(
    AppDatabase db, {
    required SharedPreferences preferences,
    ClassicVinerSeedPreloadService? classicVinerService,
  }) async {
    try {
      if (preferences.getBool(_cleanupKey) != true) {
        await _removeRetiredSeed(db);
        await preferences.setBool(_cleanupKey, true);
      }
    } on Object catch (error, stackTrace) {
      Log.warning(
        '[SEED] Archive cleanup failed, will retry on next launch',
        name: 'SeedDataPreload',
        category: LogCategory.system,
        error: error,
        stackTrace: stackTrace,
      );
    }

    final vinerService =
        classicVinerService ?? ClassicVinerSeedPreloadService();
    await vinerService.importProfilesIfNeeded(
      userProfilesDao: db.userProfilesDao,
      profileStatsDao: db.profileStatsDao,
    );
  }

  static Future<void> _removeRetiredSeed(AppDatabase db) async {
    // Skip the asset when nothing is cached. Even when the event cache was
    // evicted, a profile or metrics row can still be present.
    final cache = await db
        .customSelect(
          'SELECT 1 WHERE EXISTS (SELECT 1 FROM event) '
          'OR EXISTS (SELECT 1 FROM user_profiles) '
          'OR EXISTS (SELECT 1 FROM video_metrics)',
        )
        .getSingleOrNull();
    if (cache == null) return;

    final raw = await rootBundle.loadString(_seedAsset, cache: false);
    final (:ids, :stamp) = await compute(_retiredSnapshot, raw);
    await db.transaction(() async {
      // A subsequent fetch can replace a seed under the same event ID.
      // Keep those events and their derived rows together.
      final events = db.nostrEvents;
      final refreshed =
          await (db.selectOnly(events)
                ..addColumns([events.id])
                ..where(
                  events.id.isIn(ids) &
                      (events.signatureVerified.equals(true) |
                          events.sources.isNotNull() |
                          events.expireAt.isNull() |
                          events.expireAt.equals(neverExpiresAtUnix).not()),
                ))
              .map((row) => row.read(events.id)!)
              .get();
      ids.removeAll(refreshed);

      // The frozen manifest's last_fetched and updated_at values all fall
      // in the same second. Older versions parsed these timezone-less stamps
      // as local time, which may have changed since the original import.
      const maxOffset = Duration(hours: 14);
      Expression<bool> isSeedStamp(Expression<DateTime> column) => column
          .isBetweenValues(stamp.subtract(maxOffset), stamp.add(maxOffset));

      final metrics = db.videoMetrics;
      final updated =
          await (db.selectOnly(metrics)
                ..addColumns([metrics.eventId])
                ..where(
                  metrics.eventId.isIn(ids) &
                      isSeedStamp(metrics.updatedAt).not(),
                ))
              .map((row) => row.read(metrics.eventId)!)
              .get();
      ids.removeAll(updated);

      final profiles = db.userProfiles;
      final fetched =
          await (db.selectOnly(profiles)
                ..addColumns([profiles.eventId])
                ..where(
                  profiles.eventId.isIn(ids) &
                      isSeedStamp(profiles.lastFetched).not(),
                ))
              .map((row) => row.read(profiles.eventId)!)
              .get();
      ids.removeAll(fetched);

      // Kept rows still carry the importer's 2100 expiry, which no sweep ever
      // reaches. Give them the normal cache lifetime.
      final expireAt = DateTime.now().add(defaultEventCacheExpiry);
      await (db.update(
        events,
      )..where((e) => e.expireAt.equals(neverExpiresAtUnix))).write(
        NostrEventsCompanion(
          expireAt: Value(expireAt.millisecondsSinceEpoch ~/ 1000),
        ),
      );

      if (ids.isEmpty) return;
      await (db.delete(profiles)..where((p) => p.eventId.isIn(ids))).go();
      await (db.delete(metrics)..where((m) => m.eventId.isIn(ids))).go();
      await (db.delete(events)..where((e) => e.id.isIn(ids))).go();
    });
  }

  static ({Set<String> ids, DateTime stamp}) _retiredSnapshot(String raw) {
    final manifest = jsonDecode(raw) as Map<String, dynamic>;
    final events = (manifest['events'] as List).cast<Map<String, dynamic>>();
    final profiles = (manifest['profiles'] as List)
        .cast<Map<String, dynamic>>();
    final stamp = DateTime.parse(profiles.first['last_fetched'] as String);
    return (
      ids: {for (final event in events) event['id'] as String},
      stamp: stamp.copyWith(isUtc: true),
    );
  }
}
