// ABOUTME: Tests that the gate holds relay videos until their proof verdict
// ABOUTME: arrives, remembers each answer, and hands back what it holds.

import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:models/models.dart';
import 'package:openvine/services/proof_verdict_gate.dart';

import '../helpers/test_pubkeys.dart';

const _verified = ProofVerificationSummary(
  status: 'verified',
  level: 'verified_mobile',
  version: 1,
);

VideoEvent _video(int n) => VideoEvent(
  id: n.toRadixString(16).padLeft(64, '0'),
  pubkey: testPubkeyFromSeed(1),
  createdAt: 1704067200,
  content: '',
  timestamp: DateTime.utc(2024),
);

void main() {
  group(ProofVerdictGate, () {
    late List<List<String>> requests;
    late Map<String, ProofVerificationSummary> answers;
    late bool verifiedOnly;
    late ProofVerdictGate gate;

    setUp(() {
      requests = [];
      answers = {};
      verifiedOnly = true;
      gate = ProofVerdictGate(
        verifiedOnly: () => verifiedOnly,
        lookUpVerdicts: (ids) async {
          requests.add(ids);
          return {
            for (final id in ids) id: ?answers[id],
          };
        },
      );
    });

    tearDown(() => gate.dispose());

    group('awaitsVerdict', () {
      test('is true for a relay video without a verdict', () {
        expect(gate.awaitsVerdict(_video(1)), isTrue);
      });

      test('is false while "verified only" is off', () {
        verifiedOnly = false;

        expect(gate.awaitsVerdict(_video(1)), isFalse);
      });

      test('is false for a video that has a verdict', () {
        expect(
          gate.awaitsVerdict(_video(1).copyWith(proofSummary: _verified)),
          isFalse,
        );
      });

      test('is false for an archive Vine, which the preference exempts', () {
        expect(
          gate.awaitsVerdict(_video(1).copyWith(isVerifiedArchive: true)),
          isFalse,
        );
      });

      test('is false after the gate is disposed', () {
        gate.dispose();

        expect(gate.awaitsVerdict(_video(1)), isFalse);
      });
    });

    group('withKnownVerdict', () {
      test('gives a later copy the verdict an earlier one got', () {
        fakeAsync((async) {
          final video = _video(1);
          answers[video.id] = _verified;

          gate.hold(video, (_) {});
          async.elapse(gate.batchWindow);

          expect(gate.withKnownVerdict(video).proofSummary, equals(_verified));
          expect(gate.awaitsVerdict(video), isFalse);
        });
      });

      test('leaves a video the backend has not answered about unchanged', () {
        fakeAsync((async) {
          final video = _video(1);

          expect(gate.withKnownVerdict(video), same(video));
          async.elapse(gate.batchWindow);

          expect(requests, isEmpty);
        });
      });

      test('keeps the verdict a video already carries', () {
        fakeAsync((async) {
          final video = _video(1);
          answers[video.id] = _verified;
          gate.hold(video, (_) {});
          async.elapse(gate.batchWindow);
          const rejected = ProofVerificationSummary(
            status: 'invalid',
            version: 1,
          );

          expect(
            gate
                .withKnownVerdict(video.copyWith(proofSummary: rejected))
                .proofSummary,
            equals(rejected),
          );
        });
      });
    });

    group('withCarriedVerdict', () {
      VideoEvent revision(int n, {required int createdAt, String? file}) =>
          _video(n).copyWith(
            createdAt: createdAt,
            videoUrl: 'https://media.divine.video/${file ?? 'clip'}.mp4',
          );
      const rejected = ProofVerificationSummary(status: 'invalid', version: 1);

      test('carries the verdict of an older revision of the same file', () {
        final older = revision(1, createdAt: 100).copyWith(
          proofSummary: _verified,
        );

        expect(
          gate.withCarriedVerdict(revision(2, createdAt: 200), [
            older,
          ]).proofSummary,
          equals(_verified),
        );
      });

      test('does not carry the verdict of an older revision of another '
          'file', () {
        final older = revision(1, createdAt: 100).copyWith(
          proofSummary: _verified,
        );

        expect(
          gate.withCarriedVerdict(revision(2, createdAt: 200, file: 'other'), [
            older,
          ]).proofSummary,
          isNull,
        );
      });

      test('does not carry the verdict of a newer revision back', () {
        final newer = revision(2, createdAt: 200).copyWith(
          proofSummary: rejected,
        );

        expect(
          gate.withCarriedVerdict(revision(1, createdAt: 100), [
            newer,
          ]).proofSummary,
          isNull,
        );
      });

      test("keeps the backend's decided verdict on the revision itself", () {
        fakeAsync((async) {
          final edit = revision(2, createdAt: 200);
          answers[edit.id] = rejected;
          gate.hold(edit, (_) {});
          async.elapse(gate.batchWindow);
          final older = revision(1, createdAt: 100).copyWith(
            proofSummary: _verified,
          );

          expect(
            gate.withCarriedVerdict(edit, [older]).proofSummary,
            equals(rejected),
          );
        });
      });

      test('prefers a carried verdict to an undecided one of its own', () {
        fakeAsync((async) {
          final edit = revision(2, createdAt: 200);
          answers[edit.id] = const ProofVerificationSummary(
            status: 'present',
            version: 1,
          );
          gate.hold(edit, (_) {});
          async.elapse(gate.batchWindow);
          final older = revision(1, createdAt: 100).copyWith(
            proofSummary: _verified,
          );

          expect(
            gate.withCarriedVerdict(edit, [older]).proofSummary,
            equals(_verified),
          );
        });
      });
    });

    group('heldRevisionsOf', () {
      VideoEvent revision(int n, {String dTag = 'clip', int author = 1}) =>
          _video(n).copyWith(
            pubkey: testPubkeyFromSeed(author),
            vineId: dTag,
          );

      test('names the held revisions of one video until they are answered', () {
        fakeAsync((async) {
          final answer = Completer<Map<String, ProofVerificationSummary>>();
          gate = ProofVerdictGate(
            verifiedOnly: () => true,
            lookUpVerdicts: (_) => answer.future,
          );
          List<String> heldIds() => [
            for (final held in gate.heldRevisionsOf(revision(1))) held.id,
          ];
          for (final video in [
            revision(2),
            revision(3, dTag: 'other'),
            revision(4, author: 2),
          ]) {
            gate.hold(video, (_) {});
          }

          expect(heldIds(), [revision(2).id]);

          // The request is out, and a later edit waits for the next one.
          async.elapse(gate.batchWindow);
          gate.hold(revision(5), (_) {});
          expect(heldIds(), unorderedEquals([revision(2).id, revision(5).id]));

          answer.complete(const {});
          async.flushMicrotasks();
          expect(heldIds(), [revision(5).id]);
        });
      });
    });

    group('hold', () {
      test('hands a video back with the verdict the backend sent', () {
        fakeAsync((async) {
          final video = _video(1);
          answers[video.id] = _verified;
          final released = <VideoEvent>[];

          expect(gate.hold(video, released.add), isTrue);
          expect(released, isEmpty);
          async.elapse(gate.batchWindow);

          expect(released.single.proofSummary, equals(_verified));
        });
      });

      test('hands an unanswered video back as it was, and only once', () {
        fakeAsync((async) {
          final video = _video(1);
          final released = <VideoEvent>[];

          gate.hold(video, released.add);
          async.elapse(gate.batchWindow);

          expect(released.single.proofSummary, isNull);
          expect(gate.hold(video, released.add), isFalse);
        });
      });

      test('asks again after undecidedTtl for an unanswered video', () {
        fakeAsync((async) {
          var currentTime = DateTime.utc(2026);
          gate = ProofVerdictGate(
            verifiedOnly: () => true,
            now: () => currentTime,
            lookUpVerdicts: (ids) async {
              requests.add(ids);
              return {for (final id in ids) id: ?answers[id]};
            },
          );
          final video = _video(1);
          final released = <VideoEvent>[];

          gate.hold(video, released.add);
          async.elapse(gate.batchWindow);
          expect(released.single.proofSummary, isNull);
          expect(gate.awaitsVerdict(video), isFalse);

          currentTime = currentTime.add(gate.undecidedTtl);
          expect(gate.awaitsVerdict(video), isTrue);

          answers[video.id] = _verified;
          expect(gate.hold(video, released.add), isTrue);
          async.elapse(gate.batchWindow);

          expect(released.last.proofSummary, equals(_verified));
          currentTime = currentTime.add(const Duration(hours: 1));
          expect(gate.awaitsVerdict(video), isFalse);
          expect(gate.withKnownVerdict(video).proofSummary, equals(_verified));
        });
      });

      test('asks again after undecidedTtl for a present verdict', () {
        fakeAsync((async) {
          var currentTime = DateTime.utc(2026);
          gate = ProofVerdictGate(
            verifiedOnly: () => true,
            now: () => currentTime,
            lookUpVerdicts: (ids) async {
              requests.add(ids);
              return {for (final id in ids) id: ?answers[id]};
            },
          );
          final video = _video(1);
          const present = ProofVerificationSummary(
            status: 'present',
            version: 1,
          );
          answers[video.id] = present;
          final released = <VideoEvent>[];

          gate.hold(video, released.add);
          async.elapse(gate.batchWindow);
          expect(released.single.proofSummary, equals(present));
          expect(gate.awaitsVerdict(video), isFalse);

          currentTime = currentTime.add(gate.undecidedTtl);
          expect(gate.awaitsVerdict(video), isTrue);
          expect(gate.withKnownVerdict(video).proofSummary, isNull);

          answers[video.id] = _verified;
          expect(gate.hold(video, released.add), isTrue);
          async.elapse(gate.batchWindow);
          expect(released.last.proofSummary, equals(_verified));
        });
      });

      test('keeps rejected verdicts past undecidedTtl', () {
        fakeAsync((async) {
          var currentTime = DateTime.utc(2026);
          gate = ProofVerdictGate(
            verifiedOnly: () => true,
            now: () => currentTime,
            lookUpVerdicts: (ids) async {
              requests.add(ids);
              return {for (final id in ids) id: ?answers[id]};
            },
          );
          final video = _video(1);
          const rejected = ProofVerificationSummary(
            status: 'invalid',
            version: 1,
          );
          answers[video.id] = rejected;

          gate.hold(video, (_) {});
          async.elapse(gate.batchWindow);

          currentTime = currentTime.add(const Duration(hours: 1));
          expect(gate.awaitsVerdict(video), isFalse);
          expect(gate.withKnownVerdict(video).proofSummary, equals(rejected));
        });
      });

      test('hands the other videos back when one holder fails', () {
        fakeAsync((async) {
          final released = <VideoEvent>[];

          gate
            ..hold(_video(1), (_) => throw StateError('holder failed'))
            ..hold(_video(2), released.add);
          async.elapse(gate.batchWindow);

          expect(released.single.id, equals(_video(2).id));
        });
      });

      test('does not hold a video that does not await a verdict', () {
        fakeAsync((async) {
          verifiedOnly = false;
          final released = <VideoEvent>[];

          expect(gate.hold(_video(1), released.add), isFalse);
          async.elapse(gate.batchWindow);

          expect(released, isEmpty);
        });
      });

      test('asks about videos arriving together in one request', () {
        fakeAsync((async) {
          final first = _video(1);
          final second = _video(2);
          final released = <VideoEvent>[];

          gate
            ..hold(first, released.add)
            ..hold(second, released.add)
            ..hold(first, released.add);
          async.elapse(gate.batchWindow);

          expect(
            requests,
            equals([
              [first.id, second.id],
            ]),
          );
          expect(released.map((video) => video.id), [
            first.id,
            first.id,
            second.id,
          ]);
        });
      });

      test('splits a large batch into requests of at most the cap', () {
        fakeAsync((async) {
          const count = ProofVerdictGate.maxIdsPerRequest + 1;
          for (var n = 0; n < count; n++) {
            gate.hold(_video(n), (_) {});
          }
          async.elapse(gate.batchWindow * 2);

          expect(requests.map((ids) => ids.length), [
            ProofVerdictGate.maxIdsPerRequest,
            1,
          ]);
        });
      });

      test('asks one request at a time', () {
        fakeAsync((async) {
          final pending = Completer<Map<String, ProofVerificationSummary>>();
          var lookups = 0;
          gate = ProofVerdictGate(
            verifiedOnly: () => true,
            lookUpVerdicts: (_) {
              lookups++;
              return lookups == 1 ? pending.future : Future.value(const {});
            },
          );

          gate.hold(_video(1), (_) {});
          async.elapse(gate.batchWindow);
          gate.hold(_video(2), (_) {});
          async.elapse(gate.batchWindow * 3);

          expect(lookups, equals(1));
          pending.complete(const {});
          async.elapse(gate.batchWindow);

          expect(lookups, equals(2));
        });
      });

      test('asks again after a failed request, waiting longer each time', () {
        fakeAsync((async) {
          var lookups = 0;
          gate = ProofVerdictGate(
            verifiedOnly: () => true,
            lookUpVerdicts: (ids) async {
              lookups++;
              if (lookups < 3) throw const ProofVerdictsUnavailable();
              return {for (final id in ids) id: _verified};
            },
          );
          final video = _video(1);
          final released = <VideoEvent>[];

          gate.hold(video, released.add);
          async.elapse(gate.batchWindow);
          expect(lookups, equals(1));
          expect(gate.awaitsVerdict(video), isTrue);

          async.elapse(gate.retryDelay);
          expect(lookups, equals(2));
          async.elapse(gate.retryDelay);
          expect(lookups, equals(2));
          async.elapse(gate.retryDelay);

          expect(lookups, equals(3));
          expect(released.single.proofSummary, equals(_verified));
        });
      });

      test('hands what it holds back unchanged once "verified only" is off, '
          'asking no more', () {
        fakeAsync((async) {
          var lookups = 0;
          gate = ProofVerdictGate(
            verifiedOnly: () => verifiedOnly,
            lookUpVerdicts: (_) async {
              lookups++;
              throw const ProofVerdictsUnavailable();
            },
          );
          final video = _video(1);
          final released = <VideoEvent>[];
          gate.hold(video, released.add);
          async.elapse(gate.batchWindow);
          expect(lookups, equals(1));

          verifiedOnly = false;
          gate.handBackIfNotWaiting();
          async.elapse(ProofVerdictGate.maxRetryDelay);

          expect(released.map((video) => video.id), equals([video.id]));
          expect(released.single.proofSummary, isNull);
          expect(lookups, equals(1));
        });
      });

      test('keeps holding when told while "verified only" is still on', () {
        fakeAsync((async) {
          final released = <VideoEvent>[];
          gate
            ..hold(_video(1), released.add)
            ..handBackIfNotWaiting();

          expect(released, isEmpty);
          expect(gate.awaitsVerdict(_video(2)), isTrue);
        });
      });

      test('hands back a batch whose lookup fails after "verified only" '
          'went off', () {
        fakeAsync((async) {
          final lookup = Completer<Map<String, ProofVerificationSummary>>();
          gate = ProofVerdictGate(
            verifiedOnly: () => verifiedOnly,
            lookUpVerdicts: (_) => lookup.future,
          );
          final released = <VideoEvent>[];
          gate.hold(_video(1), released.add);
          async.elapse(gate.batchWindow);

          verifiedOnly = false;
          gate.handBackIfNotWaiting();
          expect(released, isEmpty);
          lookup.completeError(const ProofVerdictsUnavailable());
          async.flushMicrotasks();

          expect(released.map((video) => video.id), equals([_video(1).id]));
        });
      });

      test('waits no longer than the longest retry delay', () {
        fakeAsync((async) {
          var lookups = 0;
          gate = ProofVerdictGate(
            verifiedOnly: () => true,
            lookUpVerdicts: (_) async {
              lookups++;
              throw const ProofVerdictsUnavailable();
            },
          );

          gate.hold(_video(1), (_) {});
          async.elapse(const Duration(hours: 1));
          final before = lookups;
          async.elapse(ProofVerdictGate.maxRetryDelay);

          expect(lookups, equals(before + 1));
        });
      });

      test('drops the oldest waiting video past the cap', () {
        fakeAsync((async) {
          for (var n = 0; n <= ProofVerdictGate.maxWaitingIds; n++) {
            gate.hold(_video(n), (_) {});
          }
          async.elapse(gate.batchWindow);

          expect(requests.first.first, equals(_video(1).id));
        });
      });

      test('can be disposed twice', () {
        gate.dispose();

        expect(gate.dispose, returnsNormally);
      });

      test('drops held videos when disposed', () {
        fakeAsync((async) {
          final released = <VideoEvent>[];
          gate
            ..hold(_video(1), released.add)
            ..dispose();
          async.elapse(gate.batchWindow);

          expect(requests, isEmpty);
          // The gate catches what a holder throws, so a fail() here could
          // not fail the test.
          expect(released, isEmpty);
        });
      });

      test('does not hand back a batch answered after dispose', () {
        fakeAsync((async) {
          gate = ProofVerdictGate(
            verifiedOnly: () => true,
            lookUpVerdicts: (ids) async {
              gate.dispose();
              return const {};
            },
          );

          final released = <VideoEvent>[];
          gate.hold(_video(1), released.add);
          async.elapse(gate.batchWindow);

          expect(released, isEmpty);
          expect(gate.awaitsVerdict(_video(2)), isFalse);
        });
      });

      test('forgets the oldest answered video past the cap', () {
        fakeAsync((async) {
          const rounds =
              ProofVerdictGate.maxRememberedIds ~/
              ProofVerdictGate.maxIdsPerRequest;
          for (var n = 0; n < ProofVerdictGate.maxRememberedIds; n++) {
            gate.hold(_video(n), (_) {});
          }
          async.elapse(gate.batchWindow * (rounds + 1));
          expect(gate.awaitsVerdict(_video(0)), isFalse);

          gate.hold(_video(ProofVerdictGate.maxRememberedIds), (_) {});
          async.elapse(gate.batchWindow);

          expect(gate.awaitsVerdict(_video(0)), isTrue);
          expect(gate.awaitsVerdict(_video(1)), isFalse);
        });
      });
    });
  });
}
