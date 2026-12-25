// ABOUTME: Regression tests for retired archive data on fresh and existing installs.

import 'dart:convert';

import 'package:db_client/db_client.dart';
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/services/classic_viner_seed_preload_service.dart';
import 'package:openvine/services/seed_data_preload_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/flutter_assets_channel.dart';

class _ClassicVinerService extends ClassicVinerSeedPreloadService {
  bool imported = false;

  @override
  Future<void> importProfilesIfNeeded({
    required UserProfilesDao userProfilesDao,
    required ProfileStatsDao profileStatsDao,
  }) async {
    imported = true;
  }
}

final String _author = 'a' * 64;
final String _profile = '1' * 64;
final String _video = '2' * 64;
final String _unrelated = '3' * 64;
final _stamp = DateTime.utc(2025, 12);

String _manifest() => jsonEncode({
  'meta': {'generated_at': '2026-04-18T00:00:00Z'},
  'events': [
    for (final id in [_profile, _video])
      {
        'id': id,
        'pubkey': _author,
        'created_at': 1234567890,
        'kind': id == _profile ? 0 : 34236,
        'tags': <List<String>>[],
        'content': '{}',
        'sig': 'b' * 128,
      },
  ],
  'profiles': [
    {
      'pubkey': _author,
      'event_id': _profile,
      'created_at': '2025-11-01T00:00:00Z',
      'last_fetched': _stamp.toIso8601String(),
    },
  ],
  'metrics': [
    {'event_id': _video, 'updated_at': _stamp.toIso8601String()},
  ],
});

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('SeedDataPreloadService', () {
    late AppDatabase db;
    late _ClassicVinerService classic;
    late String payload;
    late SharedPreferences preferences;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      preferences = await SharedPreferences.getInstance();
      db = AppDatabase.test(NativeDatabase.memory());
      classic = _ClassicVinerService();
      payload = _manifest();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMessageHandler('flutter/assets', (message) async {
            if (message == null ||
                utf8.decode(message.buffer.asUint8List()) !=
                    'assets/seed_data/seed_events.json') {
              return null;
            }
            return ByteData.sublistView(
              Uint8List.fromList(utf8.encode(payload)),
            );
          });
    });

    tearDown(() async {
      rootBundle.clear();
      restoreFlutterAssetsDefaultHandler();
      await db.close();
    });

    Future<void> run() => SeedDataPreloadService.loadSeedDataIfNeeded(
      db,
      preferences: preferences,
      classicVinerService: classic,
    );

    Future<void> populate() async {
      for (final id in [_video, _profile, _unrelated]) {
        await db
            .into(db.nostrEvents)
            .insert(
              NostrEventRow(
                id: id,
                pubkey: _author,
                createdAt: 1234567890,
                kind: id == _profile ? 0 : 34236,
                tags: '[]',
                content: '{}',
                sig: 'b' * 128,
                expireAt: neverExpiresAtUnix,
                signatureVerified: false,
              ),
            );
      }
      await db
          .into(db.userProfiles)
          .insert(
            UserProfileRow(
              pubkey: _author,
              eventId: _profile,
              createdAt: DateTime.utc(2025, 11),
              lastFetched: _stamp,
            ),
          );
      await db
          .into(db.videoMetrics)
          .insert(
            VideoMetricRow(eventId: _video, updatedAt: _stamp),
          );
    }

    test('fresh installs never import the retired snapshot', () async {
      await run();
      expect(await db.nostrEventsDao.getEventCount(), 0);
      expect(await db.select(db.userProfiles).get(), isEmpty);
      expect(await db.select(db.videoMetrics).get(), isEmpty);
      expect(classic.imported, isTrue);
    });

    test('upgrade removes only the bundled revisions and metrics', () async {
      await populate();
      expect(await db.nostrEventsDao.getEventCount(), 3);
      await run();
      expect((await db.select(db.nostrEvents).getSingle()).id, _unrelated);
      expect(await db.select(db.userProfiles).get(), isEmpty);
      expect(await db.select(db.videoMetrics).get(), isEmpty);
      expect(classic.imported, isTrue);
    });

    test('matches the import after a time zone change', () async {
      await populate();
      await db.customStatement(
        'UPDATE user_profiles SET last_fetched = last_fetched - 50400',
      );
      await db.customStatement(
        'UPDATE video_metrics SET updated_at = updated_at + 43200',
      );
      await run();
      expect(await db.select(db.userProfiles).get(), isEmpty);
      expect(await db.select(db.videoMetrics).get(), isEmpty);
      expect(await db.nostrEventsDao.getEventCount(), 1);
    });

    test(
      'a malformed asset preserves caches and leaves cleanup retryable',
      () async {
        await populate();
        payload = '{';
        await run();
        expect(classic.imported, isTrue);
        expect(await db.nostrEventsDao.getEventCount(), 3);
        payload = _manifest();
        await run();
        expect(await db.nostrEventsDao.getEventCount(), 1);
      },
    );

    test('removes a leftover projection even after event eviction', () async {
      await populate();
      await db.delete(db.nostrEvents).go();
      await run();
      expect(await db.select(db.userProfiles).get(), isEmpty);
      expect(await db.select(db.videoMetrics).get(), isEmpty);
    });

    test('keeps a newer revision from the same author', () async {
      await populate();
      final revision = '4' * 64;
      await db.customStatement(
        'UPDATE user_profiles SET event_id = ?, display_name = ?',
        [revision, 'Current'],
      );
      await run();
      final profile = await db.userProfilesDao.getProfile(_author);
      expect(profile?.eventId, revision);
      expect(profile?.displayName, 'Current');
      expect(await db.nostrEventsDao.getEventCount(), 1);
    });

    test(
      'keeps network events and their projections under the same IDs',
      () async {
        await populate();
        await db.customStatement(
          'UPDATE event SET signature_verified = 1 WHERE id = ?',
          [_profile],
        );
        await db.customStatement(
          'UPDATE event SET expire_at = ? WHERE id = ?',
          [2000000000, _video],
        );
        await run();
        expect(await db.nostrEventsDao.getEventCount(), 3);
        expect(
          (await db.select(db.userProfiles).getSingle()).eventId,
          _profile,
        );
        expect((await db.select(db.videoMetrics).getSingle()).eventId, _video);
      },
    );

    test(
      'preserves refreshed projections and avoids orphaning metrics',
      () async {
        await populate();
        await db.customStatement(
          'UPDATE user_profiles SET last_fetched = 1800000000',
        );
        await db.customStatement(
          'UPDATE video_metrics SET updated_at = 1800000000, likes = 42',
        );
        await run();
        expect(
          (await db.select(db.userProfiles).getSingle()).eventId,
          _profile,
        );
        expect((await db.select(db.videoMetrics).getSingle()).likes, 42);
        expect(await db.nostrEventsDao.getEventCount(), 3);
      },
    );

    test('rolls back, retries and leaves later writes alone', () async {
      await populate();
      await db.customStatement(
        'CREATE TRIGGER stop_cleanup BEFORE DELETE ON event '
        "BEGIN SELECT RAISE(ABORT, 'retry'); END",
      );
      await run();
      expect(classic.imported, isTrue);
      expect(await db.nostrEventsDao.getEventCount(), 3);
      expect(await db.select(db.userProfiles).get(), hasLength(1));
      expect(await db.select(db.videoMetrics).get(), hasLength(1));

      await db.customStatement('DROP TRIGGER stop_cleanup');
      await run();
      expect(await db.nostrEventsDao.getEventCount(), 1);
      await db.delete(db.nostrEvents).go();
      await populate();
      await run();
      expect(await db.nostrEventsDao.getEventCount(), 3);
    });
  });
}
