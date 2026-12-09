import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:models/models.dart';
import 'package:openvine/features/year_in_review/year_in_review_sound_credits.dart';

import '../../helpers/test_pubkeys.dart';

// The merged runner shares rootBundle with widget tests, whose cached futures
// can belong to a fake-async zone that has already stopped.
class _ManifestBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) async =>
      ByteData.sublistView(await File(key).readAsBytes());
}

class _MissingBundle extends CachingAssetBundle {
  @override
  Future<ByteData> load(String key) =>
      throw StateError('Unable to load asset: $key');
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group('loadYearInReviewManifestSounds', () {
    test('reads the shipped manifest, including its CC BY sounds', () async {
      final sounds = await loadYearInReviewManifestSounds(_ManifestBundle());

      final yay = sounds['freesound_yay'];
      expect(yay, isNotNull);
      expect(soundCreditLine(AudioEvent.fromBundledSound(yay!)), isNotNull);
    });

    test('throws instead of returning no sounds when unreadable', () {
      expect(
        loadYearInReviewManifestSounds(_MissingBundle()),
        throwsA(isA<StateError>()),
      );
    });
  });

  group('yearInReviewBundledSoundId', () {
    VideoEvent video(String? audioEventId) => VideoEvent(
      id: 'a' * 64,
      pubkey: testPubkeyFromSeed(1),
      createdAt: 1,
      content: '',
      timestamp: DateTime.utc(2026),
      audioEventId: audioEventId,
    );

    test('normalizes only actual event IDs for legacy sound lookup', () {
      expect(yearInReviewSoundEventId(video('E' * 64)), 'e' * 64);
      expect(yearInReviewSoundEventId(video('bundled_freesound_yay')), isNull);
      expect(yearInReviewSoundEventId(video('invalid-reference')), isNull);
      expect(yearInReviewSoundEventId(video(null)), isNull);
    });

    test('returns the manifest id of a bundled reference only', () {
      expect(
        yearInReviewBundledSoundId(video('bundled_freesound_yay')),
        'freesound_yay',
      );
      expect(yearInReviewBundledSoundId(video('e' * 64)), isNull);
      expect(yearInReviewBundledSoundId(video(null)), isNull);
    });
  });
}
