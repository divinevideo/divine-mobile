// ABOUTME: Bounds and cancels best-effort legacy sound-credit lookup.

import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:models/models.dart';
import 'package:nostr_sdk/nostr_sdk.dart' show Event;
import 'package:openvine/features/year_in_review/year_in_review_sound_credits_repository.dart';

import '../../helpers/test_pubkeys.dart';

const _id = 'eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee';
const _other =
    'dddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddd';
const _line =
    '♫ “Known Sound – Known Creator” — “CC BY 4.0 '
    'https://creativecommons.org/licenses/by/4.0/” (edited)';

AudioEvent _sound(String id) => AudioEvent.fromNostrEvent(
  Event.fromJson({
    'id': id,
    'pubkey': testPubkeyFromSeed(1),
    'created_at': 1,
    'kind': audioEventKind,
    'content': '',
    'tags': [
      ['title', 'Known Sound'],
      ['creator', 'Known Creator'],
      ['license', 'CC BY 4.0'],
      ['license_url', 'https://creativecommons.org/licenses/by/4.0/'],
    ],
    'sig': '0' * 128,
  }),
);

void main() {
  group(YearInReviewSoundCreditsRepository, () {
    for (final invisible in [
      '\u200B',
      '\u200D',
      '\u2060',
      '\uFE0F',
      '\u2800',
    ]) {
      for (final field in ['title', 'creator', 'licence']) {
        test(
          'invisible-only $field U+${invisible.codeUnitAt(0).toRadixString(16)} keeps pointer fallback',
          () async {
            final repository = YearInReviewSoundCreditsRepository(
              loadSound: (id) async => AudioEvent(
                id: id,
                pubkey: testPubkeyFromSeed(1),
                createdAt: 1,
                title: field == 'title' ? invisible : null,
                creatorName: field == 'creator' ? invisible : null,
                licenseName: field == 'licence' ? invisible : null,
              ),
            );
            expect(await repository.resolve([_id]), isEmpty);
          },
        );
      }
    }
    test('visible emoji joining sequence retains its joiner', () async {
      const title = 'Family 👨‍👩‍👧';
      final repository = YearInReviewSoundCreditsRepository(
        loadSound: (id) async => AudioEvent(
          id: id,
          pubkey: testPubkeyFromSeed(1),
          createdAt: 1,
          title: title,
        ),
      );
      expect((await repository.resolve([_id]))[_id], contains(title));
    });

    test('keeps visible script joiners and ignores invisible-only companion fields', () async {
      const title = 'می\u200Cروم';
      final repository = YearInReviewSoundCreditsRepository(
        loadSound: (id) async => AudioEvent(
          id: id,
          pubkey: testPubkeyFromSeed(1),
          createdAt: 1,
          title: title,
          creatorName: '\u200B\u200D\u2060',
          licenseName: 'CC0',
        ),
      );
      expect(
        (await repository.resolve([_id]))[_id],
        '♫ “$title” — “CC0” (edited)',
      );
    });

    for (final field in ['title', 'creator', 'licence']) {
      test(
        'preserves the whole fitting $field rather than a shortened label',
        () async {
          final label = 'complete wording ' * 9;
          final repository = YearInReviewSoundCreditsRepository(
            loadSound: (id) async => AudioEvent(
              id: id,
              pubkey: testPubkeyFromSeed(1),
              createdAt: 1,
              title: field == 'title' ? label : null,
              creatorName: field == 'creator' ? label : null,
              licenseName: field == 'licence' ? label : null,
            ),
          );
          final line = (await repository.resolve([_id]))[_id]!;
          expect(line, contains(label.trim()));
          expect(line, isNot(contains('…')));
          expect(
            line.length,
            lessThanOrEqualTo(YearInReviewSoundCreditsRepository.maxLineLength),
          );
        },
      );

      test(
        'oversized $field falls back instead of signing partial metadata',
        () async {
          final label = 'complete wording ' * 30;
          final repository = YearInReviewSoundCreditsRepository(
            loadSound: (id) async => AudioEvent(
              id: id,
              pubkey: testPubkeyFromSeed(1),
              createdAt: 1,
              title: field == 'title' ? label : null,
              creatorName: field == 'creator' ? label : null,
              licenseName: field == 'licence' ? label : null,
            ),
          );
          expect(await repository.resolve([_id]), isEmpty);
        },
      );
    }

    test('deduplicates normalized references and keeps parsed creator/licence metadata', () async {
      final calls = <String>[];
      final repository = YearInReviewSoundCreditsRepository(
        loadSound: (id) async {
          calls.add(id);
          return _sound(id);
        },
      );

      final credits = await repository.resolve([_id, _id.toUpperCase(), _id]);

      expect(calls, [_id]);
      expect(credits.keys, [_id]);
      expect(credits[_id], _line);
      expect(
        () => credits[_other] = credits[_id]!,
        throwsUnsupportedError,
      );
    });

    test('keeps the title for audio reused from an archived video', () async {
      final sound = AudioEvent.fromVideoOriginalSound(
        VideoEvent(
          id: _id,
          pubkey: testPubkeyFromSeed(1),
          createdAt: 1,
          content: 'Archived clip',
          timestamp: DateTime.utc(2026),
          title: 'Original Vine title',
          isVerifiedArchive: true,
        ),
      );
      final repository = YearInReviewSoundCreditsRepository(
        loadSound: (_) async => sound,
      );

      expect(
        await repository.resolve([_id, _other]),
        {_id: '♫ “Original Vine title” (edited)'},
      );
    });

    test(
      'keeps creator-only metadata without fabricating licence terms',
      () async {
        final repository = YearInReviewSoundCreditsRepository(
          loadSound: (id) async => AudioEvent(
            id: id,
            pubkey: testPubkeyFromSeed(1),
            createdAt: 1,
            creatorName: 'Known Creator',
          ),
        );

        final credits = await repository.resolve([_id]);
        expect(credits.keys, [_id]);
        expect(credits[_id], '♫ “Known Creator” (edited)');
      },
    );

    test(
      'missing, empty and mismatched metadata contributes no invented credit',
      () async {
        for (final answer in <AudioEvent?>[
          null,
          AudioEvent(id: _id, pubkey: testPubkeyFromSeed(1), createdAt: 1),
          _sound(_other),
        ]) {
          final repository = YearInReviewSoundCreditsRepository(
            loadSound: (_) async => answer,
          );
          expect(await repository.resolve([_id]), isEmpty);
        }
      },
    );

    test(
      'strips line-reordering characters and keeps whole fitting labels',
      () async {
        final repository = YearInReviewSoundCreditsRepository(
          loadSound: (id) async => AudioEvent(
            id: id,
            pubkey: testPubkeyFromSeed(1),
            createdAt: 1,
            title: 'Night\u202EtfihS\u2069 Song\u0007',
            creatorName: 'x' * 150,
            licenseName: 'CC BY 4.0',
          ),
        );

        final line = (await repository.resolve([_id]))[_id]!;

        expect(line, contains('Night tfihS Song – '));
        expect(line, isNot(matches(RegExp('[\u202E\u2069\u0007]'))));
        expect(line, contains('x' * 150));
        expect(line, isNot(contains('…')));
        expect(
          line.length,
          lessThanOrEqualTo(YearInReviewSoundCreditsRepository.maxLineLength),
        );
      },
    );

    test(
      'keeps the event reference when the credit is still too long',
      () async {
        final repository = YearInReviewSoundCreditsRepository(
          loadSound: (id) async => AudioEvent(
            id: id,
            pubkey: testPubkeyFromSeed(1),
            createdAt: 1,
            title: 't' * 100,
            creatorName: 'c' * 100,
            licenseName: 'l' * 100,
          ),
        );

        expect(await repository.resolve([_id]), isEmpty);
      },
    );

    test('a failing lookup leaves other available credits intact', () async {
      final repository = YearInReviewSoundCreditsRepository(
        loadSound: (id) async {
          if (id == _other) throw StateError('offline');
          return _sound(id);
        },
      );

      final credits = await repository.resolve([_id, _other]);
      expect(credits.keys, [_id]);
      expect(credits[_id], _line);
    });

    test('timeouts bound a lookup and ignore a late answer', () {
      fakeAsync((async) {
        final pending = Completer<AudioEvent?>();
        final repository = YearInReviewSoundCreditsRepository(
          loadSound: (_) => pending.future,
        );
        Map<String, String>? credits;
        unawaited(repository.resolve([_id]).then((value) => credits = value));
        async.elapse(const Duration(seconds: 4));
        expect(credits, isEmpty);

        pending.complete(_sound(_id));
        async.flushMicrotasks();
        expect(credits, isEmpty);
      });
    });

    test(
      'cancellation releases a pending lookup and ignores late failures',
      () {
        fakeAsync((async) {
          final pending = Completer<AudioEvent?>();
          final cancelled = Completer<void>();
          final repository = YearInReviewSoundCreditsRepository(
            loadSound: (_) => pending.future,
          );
          Map<String, String>? credits;
          unawaited(
            repository
                .resolve([_id], cancelled: cancelled.future)
                .then((value) => credits = value),
          );
          cancelled.complete();
          async.flushMicrotasks();
          expect(credits, isEmpty);
          expect(pending.isCompleted, isFalse);

          pending.completeError(StateError('late failure'));
          async.flushMicrotasks();
          expect(credits, isEmpty);
        });
      },
    );

    test(
      'ignores malformed IDs and resolves at most ten distinct references',
      () async {
        final calls = <String>[];
        final repository = YearInReviewSoundCreditsRepository(
          loadSound: (id) async {
            calls.add(id);
            return _sound(id);
          },
        );
        final ids = [
          for (var n = 1; n <= 12; n++) n.toRadixString(16).padLeft(64, '0'),
        ];
        final credits = await repository.resolve(['bad-id', '', ...ids, _id]);
        expect(calls, ids.take(10));
        expect(credits.keys, ids.take(10));
      },
    );
  });
}
