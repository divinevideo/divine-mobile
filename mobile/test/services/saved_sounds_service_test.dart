// ABOUTME: Tests for the persisted reusable sounds library service.
// ABOUTME: Covers saving, dedupe, ordering, and corrupt storage fallback.

import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/models/saved_sound.dart';
import 'package:openvine/services/saved_sounds_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unified_logger/unified_logger.dart';

import '../helpers/test_pubkeys.dart';

class _MockSharedPreferences extends Mock implements SharedPreferences {}

AudioEvent _sound({
  required String id,
  String? title,
  int createdAt = 1700000000,
  String? anchorClipId,
}) {
  return AudioEvent(
    id: id,
    pubkey: 'test_pubkey_0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef',
    createdAt: createdAt,
    title: title ?? 'Test Sound $id',
    duration: 6,
    url: 'https://example.com/audio/$id.m4a',
    mimeType: 'audio/mp4',
    source: 'Original Sound',
    sourceVideoReference:
        '34236:test_pubkey_0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef:$id',
    anchorClipId: anchorClipId,
  );
}

AudioEvent _importedSound({required String id, required String filePath}) =>
    AudioEvent.fromLocalImport(
      id: id,
      filePath: filePath,
      createdAt: 1700000000,
      title: 'Imported sound',
      mimeType: 'audio/mp4',
    );

void main() {
  group(SavedSoundsService, () {
    late SharedPreferences sharedPreferences;

    setUp(() async {
      // The migration claim is a process-wide static; reset it so the shared
      // test isolate can't leak a prior test's claim into this one.
      SavedSoundsService.resetLegacyMigrationClaimForTesting();
      SharedPreferences.setMockInitialValues({});
      sharedPreferences = await SharedPreferences.getInstance();
    });

    test('saves and reloads a reusable sound', () async {
      final service = SavedSoundsService(sharedPreferences);
      final sound = _sound(id: 'sound1', title: 'Original sound - rabble');

      final result = await service.saveSound(sound);

      expect(result, SavedSoundSaveResult.saved);
      expect(service.loadSounds(), [sound]);
    });

    test('keeps archive compatibility provisional after a reload', () async {
      final service = SavedSoundsService(sharedPreferences);
      final sound = _sound(id: 'archive').copyWith(
        allowsReuse: true,
        hasExplicitReuseConsent: false,
        requiresCurrentReuseVerification: true,
      );

      await service.saveSound(sound);
      final reloaded = SavedSoundsService(
        sharedPreferences,
      ).loadSounds().single;

      expect(reloaded.allowsReuse, isTrue);
      expect(reloaded.hasExplicitReuseConsent, isFalse);
      expect(reloaded.requiresCurrentReuseVerification, isTrue);
    });

    test('clears local editor anchors before persisting sounds', () async {
      final service = SavedSoundsService(sharedPreferences);
      final sound = _sound(id: 'sound1', anchorClipId: 'clip-1');

      final result = await service.saveSound(sound);

      expect(result, SavedSoundSaveResult.saved);
      final savedSound = service.loadSounds().single;
      expect(savedSound.id, sound.id);
      expect(savedSound.anchorClipId, isNull);
    });

    test(
      'returns alreadySaved and does not duplicate existing sound',
      () async {
        final service = SavedSoundsService(sharedPreferences);
        final sound = _sound(id: 'sound1');

        await service.saveSound(sound);
        final result = await service.saveSound(sound);

        expect(result, SavedSoundSaveResult.alreadySaved);
        expect(service.loadSounds(), [sound]);
      },
    );

    test('keeps newest saved sound first', () async {
      final service = SavedSoundsService(sharedPreferences);
      final olderSound = _sound(id: 'sound1', title: 'Older Sound');
      final newerSound = _sound(id: 'sound2', title: 'Newer Sound');

      await service.saveSound(olderSound);
      await service.saveSound(newerSound);

      expect(service.loadSounds().map((sound) => sound.id), [
        'sound2',
        'sound1',
      ]);
    });

    test('dedupes by full sound id without truncation', () async {
      final service = SavedSoundsService(sharedPreferences);
      final firstSound = _sound(
        id: '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef',
      );
      final secondSound = _sound(
        id: '0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdee',
      );

      await service.saveSound(firstSound);
      await service.saveSound(secondSound);

      expect(service.loadSounds().map((sound) => sound.id), [
        secondSound.id,
        firstSound.id,
      ]);
    });

    test('returns empty list when persisted JSON is corrupt', () async {
      final service = SavedSoundsService(sharedPreferences);
      await sharedPreferences.setString(service.storageKey, 'not json');

      expect(service.loadSounds(), isEmpty);
    });

    test(
      'skips invalid persisted entries without dropping valid sounds',
      () async {
        final service = SavedSoundsService(sharedPreferences);
        final validSound = _sound(id: 'sound1', title: 'Valid Sound');
        await sharedPreferences.setString(
          service.storageKey,
          jsonEncode([
            validSound.toJson(),
            {'id': 123},
          ]),
        );

        expect(service.loadSounds(), [validSound]);
      },
    );

    group('versioned metadata records', () {
      test('reads a legacy bare list without rewriting it', () async {
        final service = SavedSoundsService(sharedPreferences);
        final legacy = jsonEncode([_sound(id: 'legacy').toJson()]);
        await sharedPreferences.setString(service.storageKey, legacy);

        final records = service.loadSavedSounds();

        expect(records.single.id, 'legacy');
        expect(records.single.savedAt, isNull);
        expect(records.single.personalHashtags, isEmpty);
        expect(sharedPreferences.getString(service.storageKey), legacy);
      });

      test('writes a versioned payload with complete metadata', () async {
        final service = SavedSoundsService(sharedPreferences);
        final record = SavedSound(
          audio: _sound(id: 'sound1'),
          savedAt: DateTime.utc(2026, 7, 31),
          personalLabel: 'Warm-up',
          personalHashtags: const ['practice'],
          catalogTags: const ['guitar'],
          waveformSamples: const [0.1, 0.4],
        );

        await service.saveSavedSound(record);

        final raw = jsonDecode(
          sharedPreferences.getString(service.storageKey)!,
        ) as Map<String, dynamic>;
        expect(
          raw['schemaVersion'],
          SavedSoundLibraryPayload.currentSchemaVersion,
        );
        expect(service.loadSavedSounds(), [record]);
      });

      test('replaces metadata by full sound ID without duplication', () async {
        final service = SavedSoundsService(sharedPreferences);
        final original = SavedSound.fromLegacy(_sound(id: 'sound1'));
        await service.saveSavedSound(original);

        await service.replaceSavedSound(
          original.copyWith(
            personalLabel: 'Use this',
            personalHashtags: const ['intro'],
          ),
        );

        expect(service.loadSavedSounds(), [
          original.copyWith(
            personalLabel: 'Use this',
            personalHashtags: const ['intro'],
          ),
        ]);
      });

      test(
        'skips a corrupt versioned entry without dropping valid ones',
        () async {
          final service = SavedSoundsService(sharedPreferences);
          final valid = SavedSound.fromLegacy(_sound(id: 'valid'));
          await sharedPreferences.setString(
            service.storageKey,
            jsonEncode({
              'schemaVersion': 1,
              'sounds': [
                valid.toJson(),
                {'audio': 'not a map'},
              ],
            }),
          );

          expect(service.loadSavedSounds(), [valid]);
        },
      );

      test('reads a payload written by an older schema version', () async {
        final service = SavedSoundsService(sharedPreferences);
        final saved = SavedSound.fromLegacy(_sound(id: 'sound1'));
        await sharedPreferences.setString(
          service.storageKey,
          jsonEncode({
            'schemaVersion': SavedSoundLibraryPayload.currentSchemaVersion - 1,
            'sounds': [saved.toJson()],
          }),
        );

        expect(service.loadSavedSounds(), [saved]);
      });

      test('refuses to overwrite a payload from a newer build', () async {
        final service = SavedSoundsService(sharedPreferences);
        final newerPayload = jsonEncode({
          'schemaVersion': SavedSoundLibraryPayload.currentSchemaVersion + 1,
          'sounds': [SavedSound.fromLegacy(_sound(id: 'future')).toJson()],
        });
        await sharedPreferences.setString(service.storageKey, newerPayload);

        await expectLater(
          service.saveSavedSound(SavedSound.fromLegacy(_sound(id: 'sound1'))),
          throwsA(isA<StateError>()),
        );
        expect(
          sharedPreferences.getString(service.storageKey),
          newerPayload,
          reason: 'the unreadable library must survive untouched',
        );
      });

      test('throws when SharedPreferences rejects a write', () async {
        final preferences = _MockSharedPreferences();
        final service = SavedSoundsService(preferences);
        when(() => preferences.containsKey(any())).thenReturn(false);
        when(() => preferences.getString(any())).thenReturn(null);
        when(
          () => preferences.setString(service.storageKey, any()),
        ).thenAnswer((_) async => false);

        await expectLater(
          service.saveSavedSound(SavedSound.fromLegacy(_sound(id: 'sound1'))),
          throwsA(isA<StateError>()),
        );
      });
    });

    group('per-account isolation', () {
      const pubkeyA =
          'a123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef';
      const pubkeyB =
          'b123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef';

      test('a sound saved under one account is invisible to another', () async {
        await SavedSoundsService(
          sharedPreferences,
          pubkeyHex: pubkeyA,
        ).saveSound(_sound(id: 'sound1'));

        final accountB = SavedSoundsService(
          sharedPreferences,
          pubkeyHex: pubkeyB,
        );
        expect(accountB.loadSounds(), isEmpty);

        final accountA = SavedSoundsService(
          sharedPreferences,
          pubkeyHex: pubkeyA,
        );
        expect(accountA.loadSounds().map((sound) => sound.id), ['sound1']);
      });

      test('the signed-out bucket is separate from any account', () async {
        await SavedSoundsService(
          sharedPreferences,
        ).saveSound(_sound(id: 'sound1'));

        final account = SavedSoundsService(
          sharedPreferences,
          pubkeyHex: pubkeyA,
        );
        expect(account.loadSounds(), isEmpty);
      });

      test(
        'migrates the legacy device-wide list into the first account',
        () async {
          await sharedPreferences.setString(
            'saved_reusable_sounds',
            jsonEncode([_sound(id: 'legacy').toJson()]),
          );

          final accountA = SavedSoundsService(
            sharedPreferences,
            pubkeyHex: pubkeyA,
          );
          expect(accountA.loadSounds().map((sound) => sound.id), ['legacy']);

          // The legacy key is retired only after the account bucket is durably
          // written, so let the ordered migration finish first.
          await pumpEventQueue();
          expect(sharedPreferences.getString('saved_reusable_sounds'), isNull);
          expect(sharedPreferences.getString(accountA.storageKey), isNotNull);
        },
      );

      test('drops legacy video_* original sounds during migration', () async {
        // A pre-fix save of another creator's original sound (reuse consent
        // unknown) must not become reusable after the upgrade.
        await sharedPreferences.setString(
          'saved_reusable_sounds',
          jsonEncode([
            _sound(id: 'shared').toJson(),
            _sound(id: 'video_original').toJson(),
          ]),
        );

        final accountA = SavedSoundsService(
          sharedPreferences,
          pubkeyHex: pubkeyA,
        );
        expect(accountA.loadSounds().map((sound) => sound.id), ['shared']);
      });

      test(
        'a second account does not inherit the migrated legacy list',
        () async {
          await sharedPreferences.setString(
            'saved_reusable_sounds',
            jsonEncode([_sound(id: 'legacy').toJson()]),
          );

          SavedSoundsService(
            sharedPreferences,
            pubkeyHex: pubkeyA,
          ).loadSounds();
          // Let the first account's migration retire the legacy key.
          await pumpEventQueue();

          final accountB = SavedSoundsService(
            sharedPreferences,
            pubkeyHex: pubkeyB,
          );
          expect(accountB.loadSounds(), isEmpty);
        },
      );

      test('keeps the legacy key when the migration write fails', () async {
        final mockPrefs = _MockSharedPreferences();
        const legacyKey = 'saved_reusable_sounds';
        final service = SavedSoundsService(mockPrefs, pubkeyHex: pubkeyA);
        final accountKey = service.storageKey;

        when(() => mockPrefs.containsKey(accountKey)).thenReturn(false);
        when(
          () => mockPrefs.getString(legacyKey),
        ).thenReturn(jsonEncode([_sound(id: 'legacy').toJson()]));
        when(() => mockPrefs.getString(accountKey)).thenReturn(null);
        // The durable write fails.
        when(
          () => mockPrefs.setString(accountKey, any()),
        ).thenAnswer((_) async => false);
        when(() => mockPrefs.remove(any())).thenAnswer((_) async => true);

        service.loadSounds();
        await pumpEventQueue();

        // Legacy key must survive so the migration retries — never removed
        // after a failed write.
        verifyNever(() => mockPrefs.remove(legacyKey));
      });

      test(
        'a second account cannot re-adopt the legacy list mid-migration',
        () async {
          final mockPrefs = _MockSharedPreferences();
          const legacyKey = 'saved_reusable_sounds';
          final legacyJson = jsonEncode([_sound(id: 'shared').toJson()]);

          final serviceA = SavedSoundsService(mockPrefs, pubkeyHex: pubkeyA);
          final serviceB = SavedSoundsService(mockPrefs, pubkeyHex: pubkeyB);
          final keyA = serviceA.storageKey;
          final keyB = serviceB.storageKey;

          when(() => mockPrefs.containsKey(keyA)).thenReturn(false);
          when(() => mockPrefs.containsKey(keyB)).thenReturn(false);
          when(() => mockPrefs.getString(legacyKey)).thenReturn(legacyJson);
          when(() => mockPrefs.getString(keyA)).thenReturn(null);
          when(() => mockPrefs.getString(keyB)).thenReturn(null);
          // Hold A's migration write open so B loads inside the migration
          // window while the legacy key is still present.
          final blockedWrite = Completer<bool>();
          when(
            () => mockPrefs.setString(keyA, any()),
          ).thenAnswer((_) => blockedWrite.future);
          when(
            () => mockPrefs.setString(keyB, any()),
          ).thenAnswer((_) async => true);
          when(() => mockPrefs.remove(any())).thenAnswer((_) async => true);

          // A claims the migration synchronously; its write stays pending.
          serviceA.loadSounds();
          // B loads while A's write is unresolved and the legacy key survives.
          serviceB.loadSounds();

          // Only A ever tried to adopt the legacy list; B was blocked by the
          // claim and never wrote its own bucket.
          verify(() => mockPrefs.setString(keyA, any())).called(1);
          verifyNever(() => mockPrefs.setString(keyB, any()));

          // Let A finish so no pending future outlives the test.
          blockedWrite.complete(true);
          await pumpEventQueue();
        },
      );

      test(
        'does not migrate the legacy list into the signed-out bucket',
        () async {
          await sharedPreferences.setString(
            'saved_reusable_sounds',
            jsonEncode([_sound(id: 'legacy').toJson()]),
          );

          final anon = SavedSoundsService(sharedPreferences);
          expect(anon.loadSounds(), isEmpty);
          // Legacy stays untouched for a real account to adopt later.
          expect(
            sharedPreferences.getString('saved_reusable_sounds'),
            isNotNull,
          );
        },
      );

      test(
        'does not migrate when the account already has saved sounds',
        () async {
          final accountA = SavedSoundsService(
            sharedPreferences,
            pubkeyHex: pubkeyA,
          );
          await accountA.saveSound(_sound(id: 'own'));
          await sharedPreferences.setString(
            'saved_reusable_sounds',
            jsonEncode([_sound(id: 'legacy').toJson()]),
          );

          expect(accountA.loadSounds().map((sound) => sound.id), ['own']);
          expect(
            sharedPreferences.getString('saved_reusable_sounds'),
            isNotNull,
          );
        },
      );
    });

    group('draft-local audio paths', () {
      // The container UUID iOS rewrites on every app update.
      const oldContainer = '/var/mobile/Containers/Data/Application/OLD';
      const newContainer = '/var/mobile/Containers/Data/Application/NEW';
      const relativePath = 'library_audio_imports/imported.m4a';

      test(
        'persists an imported sound relative to the documents directory',
        () async {
          final service = SavedSoundsService(
            sharedPreferences,
            documentsPath: oldContainer,
          );

          await service.saveSound(
            _importedSound(
              id: 'local_import_1',
              filePath: '$oldContainer/$relativePath',
            ),
          );

          expect(
            sharedPreferences.getString('saved_reusable_sounds_anon'),
            contains(relativePath),
            reason: 'the stored path must survive a container rewrite',
          );
          expect(
            sharedPreferences.getString('saved_reusable_sounds_anon'),
            isNot(contains(oldContainer)),
          );
        },
      );

      test(
        'plays back from the current container after an app update',
        () async {
          await SavedSoundsService(
            sharedPreferences,
            documentsPath: oldContainer,
          ).saveSound(
            _importedSound(
              id: 'local_import_1',
              filePath: '$oldContainer/$relativePath',
            ),
          );

          // The next launch resolves a different documents directory.
          final afterUpdate = SavedSoundsService(
            sharedPreferences,
            documentsPath: newContainer,
          );

          expect(
            afterUpdate.loadSounds().single.url,
            '$newContainer/$relativePath',
          );
        },
      );

      test('heals a sound saved before paths were stored portably', () async {
        // Written by a build that persisted the absolute path verbatim.
        await sharedPreferences.setString(
          'saved_reusable_sounds_anon',
          jsonEncode([
            _importedSound(
              id: 'local_import_1',
              filePath: '$oldContainer/$relativePath',
            ).toJson(),
          ]),
        );

        final service = SavedSoundsService(
          sharedPreferences,
          documentsPath: newContainer,
        );

        expect(service.loadSounds().single.url, '$newContainer/$relativePath');
      });

      test(
        'rebases a path stored under the retired draft-import root',
        () async {
          // Written before imports moved out of draft-owned storage; the file
          // was relocated by `migrateDraftOwnedAudioImports` (#8024).
          await sharedPreferences.setString(
            'saved_reusable_sounds_anon',
            jsonEncode([
              _importedSound(
                id: 'local_import_1',
                filePath:
                    '$oldContainer/draft_audio_imports/draft_autosave/old.m4a',
              ).toJson(),
            ]),
          );

          final service = SavedSoundsService(
            sharedPreferences,
            documentsPath: newContainer,
          );

          expect(
            service.loadSounds().single.url,
            '$newContainer/library_audio_imports/draft_autosave/old.m4a',
          );
        },
      );

      test('leaves a published sound url alone', () async {
        // A remote url that happens to carry an audio-root segment: without
        // the draft-local gate it would be truncated on save and rebased
        // under the documents directory on load, turning a playable url into
        // a dangling path.
        const remoteUrl =
            'https://cdn.example.com/voice_over_recordings/take.m4a';
        final published = _sound(id: 'published').copyWith(url: remoteUrl);

        final service = SavedSoundsService(
          sharedPreferences,
          documentsPath: newContainer,
        );
        await service.saveSound(published);

        expect(service.loadSounds().single.url, remoteUrl);
        expect(
          sharedPreferences.getString('saved_reusable_sounds_anon'),
          contains(remoteUrl),
        );
      });

      test(
        'hands the stored path to callers that opt out of resolving',
        () async {
          final service = SavedSoundsService(
            sharedPreferences,
            documentsPath: oldContainer,
          );
          await service.saveSound(
            _importedSound(
              id: 'local_import_1',
              filePath: '$oldContainer/$relativePath',
            ),
          );

          expect(
            service.loadSavedSounds(resolveLocalPaths: false).single.audio.url,
            relativePath,
          );
        },
      );

      test('keeps the stored path stable across a container rewrite', () async {
        await SavedSoundsService(
          sharedPreferences,
          documentsPath: oldContainer,
        ).saveSound(
          _importedSound(
            id: 'local_import_1',
            filePath: '$oldContainer/$relativePath',
          ),
        );
        final before = sharedPreferences.getString(
          'saved_reusable_sounds_anon',
        );

        // Loading and rewriting on a later launch must not bake the new
        // container into storage — cross-device sync hashes this body, and a
        // path that moves every app update republishes itself forever.
        final afterUpdate = SavedSoundsService(
          sharedPreferences,
          documentsPath: newContainer,
        );
        await afterUpdate.saveSound(_sound(id: 'other'));

        expect(
          sharedPreferences.getString('saved_reusable_sounds_anon'),
          contains(relativePath),
        );
        expect(
          sharedPreferences.getString('saved_reusable_sounds_anon'),
          isNot(contains(newContainer)),
        );
        expect(before, isNot(contains(newContainer)));
      });
    });

    group('referencedLocalAudioFilenames', () {
      final pubkey = 'f' * 64;

      test(
        'collects local audio basenames from every account bucket',
        () async {
          await SavedSoundsService(
            sharedPreferences,
            documentsPath: '/documents',
          ).saveSound(
            _importedSound(
              id: 'local_import_anon',
              filePath: '/documents/draft_audio_imports/d1/anon.m4a',
            ),
          );
          await SavedSoundsService(
            sharedPreferences,
            pubkeyHex: pubkey,
            documentsPath: '/documents',
          ).saveSound(
            _importedSound(
              id: 'local_import_account',
              filePath: '/documents/draft_audio_imports/d2/account.m4a',
            ),
          );

          expect(
            SavedSoundsService.referencedLocalAudioFilenames(sharedPreferences),
            {'anon.m4a', 'account.m4a'},
          );
        },
      );

      test('reads the pre-namespacing legacy bucket too', () async {
        await sharedPreferences.setString(
          'saved_reusable_sounds',
          jsonEncode([
            _importedSound(
              id: 'local_import_legacy',
              filePath: 'draft_audio_imports/d3/legacy.m4a',
            ).toJson(),
          ]),
        );

        expect(
          SavedSoundsService.referencedLocalAudioFilenames(sharedPreferences),
          {'legacy.m4a'},
        );
      });

      test('ignores published sounds and unrelated keys', () async {
        await SavedSoundsService(
          sharedPreferences,
        ).saveSound(_sound(id: 'published'));
        await sharedPreferences.setString('vine_drafts', 'not a sound bucket');

        expect(
          SavedSoundsService.referencedLocalAudioFilenames(sharedPreferences),
          isEmpty,
        );
      });

      test('skips a bucket this build cannot decode', () async {
        await sharedPreferences.setString(
          'saved_reusable_sounds_anon',
          'not json',
        );

        expect(
          SavedSoundsService.referencedLocalAudioFilenames(sharedPreferences),
          isEmpty,
        );
      });
    });

    group('localAudioReferences', () {
      test('reports a readable library as complete', () async {
        await SavedSoundsService(
          sharedPreferences,
          documentsPath: '/documents',
        ).saveSound(
          _importedSound(
            id: 'local_import_readable',
            filePath: '/documents/draft_audio_imports/d1/readable.m4a',
          ),
        );

        final references = SavedSoundsService.localAudioReferences(
          sharedPreferences,
        );

        expect(references.filenames, {'readable.m4a'});
        expect(references.isComplete, isTrue);
      });

      test('reports a bucket that will not decode as incomplete', () async {
        await sharedPreferences.setString(
          'saved_reusable_sounds_anon',
          'not json',
        );

        final references = SavedSoundsService.localAudioReferences(
          sharedPreferences,
        );

        expect(references.filenames, isEmpty);
        expect(
          references.isComplete,
          isFalse,
          reason: 'the bucket may name a file, so the set is a lower bound',
        );
      });

      test('reports a payload from a newer build as incomplete', () async {
        await sharedPreferences.setString(
          'saved_reusable_sounds_anon',
          jsonEncode({'schemaVersion': 99, 'entries': <dynamic>[]}),
        );

        final references = SavedSoundsService.localAudioReferences(
          sharedPreferences,
        );

        expect(references.isComplete, isFalse);
      });

      test('reports an entry that will not parse as incomplete', () async {
        await SavedSoundsService(
          sharedPreferences,
          documentsPath: '/documents',
        ).saveSound(
          _importedSound(
            id: 'local_import_good',
            filePath: '/documents/draft_audio_imports/d1/good.m4a',
          ),
        );
        final stored = jsonDecode(
          sharedPreferences.getString('saved_reusable_sounds_anon')!,
        ) as Map<String, dynamic>;
        (stored['sounds'] as List<dynamic>).add({'audio': 'not a map'});
        await sharedPreferences.setString(
          'saved_reusable_sounds_anon',
          jsonEncode(stored),
        );

        final references = SavedSoundsService.localAudioReferences(
          sharedPreferences,
        );

        expect(
          references.filenames,
          {'good.m4a'},
          reason: 'one bad entry must not cost the readable ones',
        );
        expect(references.isComplete, isFalse);
      });

      test("leaves out the given account's sounds and no others", () async {
        final deleted = testPubkeyFromSeed(1);
        for (final (pubkeyHex, name) in [
          (deleted, 'deleted'),
          (testPubkeyFromSeed(2), 'other'),
          (null, 'signed_out'),
        ]) {
          await SavedSoundsService(
            sharedPreferences,
            pubkeyHex: pubkeyHex,
            documentsPath: '/documents',
          ).saveSound(
            _importedSound(
              id: 'local_import_$name',
              filePath: '/documents/library_audio_imports/$name.m4a',
            ),
          );
        }

        final references = SavedSoundsService.localAudioReferences(
          sharedPreferences,
          exceptOwnerPubkey: deleted,
        );

        expect(references.filenames, {'other.m4a', 'signed_out.m4a'});
        expect(references.isComplete, isTrue);
      });

      test("stays complete when only the given account's bucket will not "
          'decode', () async {
        final deleted = testPubkeyFromSeed(1);
        await sharedPreferences.setString(
          SavedSoundsService.accountStorageKey(deleted),
          'not json',
        );

        expect(
          SavedSoundsService.localAudioReferences(sharedPreferences).isComplete,
          isFalse,
        );
        expect(
          SavedSoundsService.localAudioReferences(
            sharedPreferences,
            exceptOwnerPubkey: deleted,
          ).isComplete,
          isTrue,
        );
      });
    });

    group('localAudioPathsOf', () {
      final owner = testPubkeyFromSeed(1);

      Set<String> localAudioPathsOfOwner() =>
          SavedSoundsService.localAudioPathsOf(
            sharedPreferences,
            ownerPubkey: owner,
            documentsPath: '/documents',
          );

      test("names the account's files in the current container", () async {
        for (final (pubkeyHex, name) in [
          (owner, 'own'),
          (testPubkeyFromSeed(2), 'other'),
        ]) {
          await SavedSoundsService(
            sharedPreferences,
            pubkeyHex: pubkeyHex,
            documentsPath: '/old_container',
          ).saveSound(
            _importedSound(
              id: 'local_import_$name',
              filePath: '/old_container/library_audio_imports/$name.m4a',
            ),
          );
        }

        expect(localAudioPathsOfOwner(), {
          '/documents/library_audio_imports/own.m4a',
        });
      });

      test('skips published sounds and entries that will not parse', () async {
        final service = SavedSoundsService(
          sharedPreferences,
          pubkeyHex: owner,
          documentsPath: '/documents',
        );
        await service.saveSound(_sound(id: 'published'));
        await service.saveSound(
          _importedSound(
            id: 'local_import_good',
            filePath: '/documents/library_audio_imports/good.m4a',
          ),
        );
        final stored = jsonDecode(
          sharedPreferences.getString(service.storageKey)!,
        ) as Map<String, dynamic>;
        (stored['sounds'] as List<dynamic>).insert(0, {'audio': 'not a map'});
        await sharedPreferences.setString(
          service.storageKey,
          jsonEncode(stored),
        );

        expect(localAudioPathsOfOwner(), {
          '/documents/library_audio_imports/good.m4a',
        });
      });

      test('logs whose list it could not read in full', () async {
        await sharedPreferences.setString(
          SavedSoundsService.accountStorageKey(owner),
          'damaged',
        );
        await LogCaptureService().clearAllLogs();

        expect(localAudioPathsOfOwner(), isEmpty);
        expect(
          [
            for (final entry in LogCaptureService().getRecentLogs(
              minLevel: LogLevel.warning,
            ))
              if (entry.name == 'SavedSoundsService') entry.message,
          ],
          [contains(owner)],
        );
      });

      test('leaves the unlabeled legacy list to whoever adopts it', () async {
        final legacy = jsonEncode([
          _importedSound(
            id: 'local_import_legacy',
            filePath: 'library_audio_imports/legacy.m4a',
          ).toJson(),
        ]);
        await sharedPreferences.setString('saved_reusable_sounds', legacy);

        expect(localAudioPathsOfOwner(), isEmpty);
        expect(sharedPreferences.getKeys(), {'saved_reusable_sounds'});
      });
    });

    group('removeSound', () {
      const filePath = '/documents/library_audio_imports/imported.m4a';

      SavedSoundsService createService({LocalAudioReclaimer? audioReclaimer}) =>
          SavedSoundsService(
            sharedPreferences,
            documentsPath: '/documents',
            audioReclaimer: audioReclaimer,
          );

      test("hands the removed entry's audio file to the reclaimer", () async {
        final reclaimed = <String>[];
        final service = createService(
          audioReclaimer: (path) async => reclaimed.add(path),
        );
        await service.saveSound(
          _importedSound(id: 'local_import_1', filePath: filePath),
        );

        await service.removeSound('local_import_1');

        expect(reclaimed, [filePath]);
      });

      test('reclaims only after the shrunken library is persisted', () async {
        late List<AudioEvent> soundsDuringReclaim;
        final service = createService(
          audioReclaimer: (_) async {
            soundsDuringReclaim = SavedSoundsService(
              sharedPreferences,
              documentsPath: '/documents',
            ).loadSounds();
          },
        );
        await service.saveSound(
          _importedSound(id: 'local_import_1', filePath: filePath),
        );

        await service.removeSound('local_import_1');

        expect(
          soundsDuringReclaim,
          isEmpty,
          reason: 'the entry must not count as a reference to its own file',
        );
      });

      test('does not reclaim a published sound', () async {
        final reclaimed = <String>[];
        final service = createService(
          audioReclaimer: (path) async => reclaimed.add(path),
        );
        await service.saveSound(_sound(id: 'published'));

        await service.removeSound('published');

        expect(
          reclaimed,
          isEmpty,
          reason: 'a remote url is not a file this device may delete',
        );
      });

      test('does not reclaim when the id matches nothing', () async {
        final reclaimed = <String>[];
        final service = createService(
          audioReclaimer: (path) async => reclaimed.add(path),
        );
        await service.saveSound(
          _importedSound(id: 'local_import_1', filePath: filePath),
        );

        await service.removeSound('local_import_absent');

        expect(reclaimed, isEmpty);
      });

      test('keeps the file when the library write fails', () async {
        final reclaimed = <String>[];
        final failing = _MockSharedPreferences();
        when(failing.getKeys).thenReturn({'saved_reusable_sounds_anon'});
        when(() => failing.containsKey(any())).thenReturn(true);
        when(() => failing.getString('saved_reusable_sounds_anon')).thenReturn(
          jsonEncode({
            'schemaVersion': 1,
            'sounds': [
              {
                'audio': _importedSound(
                  id: 'local_import_1',
                  filePath: filePath,
                ).toJson(),
              },
            ],
          }),
        );
        when(
          () => failing.setString(any(), any()),
        ).thenAnswer((_) async => false);
        final service = SavedSoundsService(
          failing,
          documentsPath: '/documents',
          audioReclaimer: (path) async => reclaimed.add(path),
        );

        await expectLater(
          service.removeSound('local_import_1'),
          throwsA(isA<StateError>()),
        );

        expect(
          reclaimed,
          isEmpty,
          reason: 'the entry still points at the file, so it must survive',
        );
      });

      test('still removes the entry when the reclaimer throws', () async {
        final service = createService(
          audioReclaimer: (_) async => throw const FileSystemException('boom'),
        );
        await service.saveSound(
          _importedSound(id: 'local_import_1', filePath: filePath),
        );

        await service.removeSound('local_import_1');

        expect(
          SavedSoundsService(
            sharedPreferences,
            documentsPath: '/documents',
          ).loadSounds(),
          isEmpty,
          reason: 'a throw here would be read as "the delete did not happen"',
        );
      });

      test('removes the entry when no reclaimer is wired', () async {
        final service = createService();
        await service.saveSound(
          _importedSound(id: 'local_import_1', filePath: filePath),
        );

        await service.removeSound('local_import_1');

        expect(service.loadSounds(), isEmpty);
      });
    });
  });
}
