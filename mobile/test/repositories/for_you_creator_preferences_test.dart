// ABOUTME: Tests the stored choice of creators to show less in For You.
// ABOUTME: Covers refused and failed writes, and the videos kept on a page.

import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:models/models.dart';
import 'package:openvine/repositories/for_you_creator_preferences.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';

import '../helpers/test_pubkeys.dart';

/// Changes its memory first and then answers for the disk, as Android does: a
/// value the disk did not take is still what the next read returns.
class _AndroidLikeStore extends InMemorySharedPreferencesStore {
  _AndroidLikeStore() : super.empty();

  bool Function() writeToDisk = () => true;
  Completer<void>? slowRead;

  @override
  Future<bool> setValue(String valueType, String key, Object value) async {
    await super.setValue(valueType, key, value);
    return writeToDisk();
  }

  @override
  Future<bool> remove(String key) async {
    await super.remove(key);
    return writeToDisk();
  }

  @override
  Future<Map<String, Object>> getAll() async {
    final values = await super.getAll();
    await slowRead?.future;
    return values;
  }
}

void main() {
  group(ForYouCreatorPreferences, () {
    final viewer = testPubkeyFromSeed(1);
    final creator = testPubkeyFromSeed(2);
    final otherCreator = testPubkeyFromSeed(3);

    late SharedPreferencesStorePlatform originalStore;
    late _AndroidLikeStore store;
    late SharedPreferences prefs;
    late ForYouCreatorPreferences preferences;

    setUp(() async {
      originalStore = SharedPreferencesStorePlatform.instance;
      store = _AndroidLikeStore();
      SharedPreferences.resetStatic();
      SharedPreferencesStorePlatform.instance = store;
      prefs = await SharedPreferences.getInstance();
      preferences = ForYouCreatorPreferences(prefs, viewer);
    });

    tearDown(() {
      SharedPreferences.resetStatic();
      SharedPreferencesStorePlatform.instance = originalStore;
    });

    group('setReduced', () {
      test('changes only the choice about this creator', () async {
        await preferences.setReduced(creator, reduced: true);
        await preferences.setReduced(otherCreator, reduced: true);

        expect(preferences.contains(creator), isTrue);
        expect(preferences.contains(otherCreator), isTrue);

        await preferences.setReduced(creator, reduced: false);

        expect(preferences.contains(creator), isFalse);
        expect(preferences.contains(otherCreator), isTrue);
      });

      test('keeps the previous choices when the write is refused', () async {
        await preferences.setReduced(creator, reduced: true);
        store.writeToDisk = () => false;

        await expectLater(
          preferences.setReduced(otherCreator, reduced: true),
          throwsA(isA<ForYouCreatorSaveException>()),
        );
        await expectLater(
          preferences.setReduced(creator, reduced: false),
          throwsA(isA<ForYouCreatorSaveException>()),
        );

        expect(preferences.contains(otherCreator), isFalse);
        expect(preferences.contains(creator), isTrue);
        await prefs.reload();
        expect(preferences.contains(otherCreator), isFalse);
        expect(preferences.contains(creator), isTrue);
      });

      test('keeps the previous choices when the write throws', () async {
        await preferences.setReduced(creator, reduced: true);
        store.writeToDisk = () => throw PlatformException(code: 'disk-full');

        await expectLater(
          preferences.setReduced(otherCreator, reduced: true),
          throwsA(isA<PlatformException>()),
        );
        await expectLater(
          preferences.setReduced(creator, reduced: false),
          throwsA(isA<PlatformException>()),
        );

        expect(preferences.contains(otherCreator), isFalse);
        expect(preferences.contains(creator), isTrue);
        await prefs.reload();
        expect(preferences.contains(otherCreator), isFalse);
        expect(preferences.contains(creator), isTrue);
      });

      test('keeps another setting saved right after a refused write', () async {
        store
          ..writeToDisk = (() => false)
          ..slowRead = Completer<void>();
        final refused = expectLater(
          preferences.setReduced(creator, reduced: true),
          throwsA(isA<ForYouCreatorSaveException>()),
        );
        await pumpEventQueue();

        store.writeToDisk = () => true;
        await prefs.setBool('another_setting', true);
        store.slowRead!.complete();
        await refused;

        expect(prefs.getBool('another_setting'), isTrue);
      });

      test("rejects the viewer's own videos", () async {
        await expectLater(
          preferences.setReduced(viewer, reduced: true),
          throwsArgumentError,
        );

        expect(preferences.contains(viewer), isFalse);
      });
    });

    group('applyToPage', () {
      VideoEvent video(String id, {required String by}) => VideoEvent(
        id: id,
        pubkey: by,
        createdAt: 1,
        content: '',
        timestamp: DateTime.fromMillisecondsSinceEpoch(1000),
      );

      test('counts the videos of each chosen creator separately', () async {
        await preferences.setReduced(creator, reduced: true);
        await preferences.setReduced(otherCreator, reduced: true);
        final page = [
          for (var i = 1; i <= 4; i++) ...[
            video('a$i', by: creator),
            video('b$i', by: otherCreator),
          ],
        ];

        final kept = ForYouCreatorPreferences.applyToPage(page, prefs, viewer);

        expect(kept.map((video) => video.id), ['a1', 'b1', 'a4', 'b4']);
      });
    });
  });
}
