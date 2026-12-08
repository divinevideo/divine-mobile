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
    '♪ Work: "Known Sound – Known Creator"; Licence: "CC BY 4.0 '
    'https://creativecommons.org/licenses/by/4.0/" (edited)';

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
      expect(credits, {_id: _line});
      expect(() => credits[_other] = _line, throwsUnsupportedError);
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

        expect(await repository.resolve([_id]), {
          _id: '♪ Work: "Known Creator" (edited)',
        });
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

    test('a failing lookup leaves other available credits intact', () async {
      final repository = YearInReviewSoundCreditsRepository(
        loadSound: (id) async {
          if (id == _other) throw StateError('offline');
          return _sound(id);
        },
      );

      expect(await repository.resolve([_id, _other]), {_id: _line});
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
