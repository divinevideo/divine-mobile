// ABOUTME: Regression coverage for durable explicit list edits and replay.
// ABOUTME: Protects remote data, metadata and permission changes.

import 'dart:convert';

import 'package:curated_list_repository/curated_list_repository.dart';
import 'package:models/models.dart';
import 'package:test/test.dart';

void main() {
  final a = 'a' * 64;
  final b = 'b' * 64;
  final c = 'c' * 64;
  final base = CuratedList(
    id: 'offline-edits',
    name: 'Original',
    pubkey: 'd' * 64,
    videoEventIds: [a, b],
    createdAt: DateTime.utc(2026),
    updatedAt: DateTime.utc(2026),
  );

  CuratedListEditDraft stage(CuratedList desired) =>
      CuratedListDraftReconciler.stage(base, desired);
  CuratedList? replay(CuratedList desired, CuratedList remote) =>
      CuratedListDraftReconciler.reconcile(stage(desired), remote);

  group('explicit list draft reconciliation', () {
    test('only deliberate membership removals apply to the fresh list', () {
      final merged = replay(
        base.copyWith(videoEventIds: [b]),
        base.copyWith(videoEventIds: [a, b, c]),
      );
      expect(merged!.videoEventIds, [b, c]);
    });
    test('a membership edit waits for review if the list became a series', () {
      final series = base.copyWith(
        preservedTags: const [
          ['series', 'true'],
        ],
      );

      expect(replay(base.copyWith(videoEventIds: [a, b, c]), series), isNull);

      final renamed = replay(base.copyWith(name: 'Renamed'), series)!;
      expect(renamed.name, 'Renamed');
      expect(renamed.isSeries, isTrue);
      expect(renamed.videoEventIds, [a, b]);
    });
    test('a queued append waits for review if the list stopped being a '
        'public series', () {
      final first = '34236:${base.pubkey}:first';
      final second = '34236:${base.pubkey}:second';
      final ordinary = base.copyWith(videoEventIds: [first]);
      final series = ordinary.copyWith(
        preservedTags: const [
          ['series', 'true'],
        ],
      );
      CuratedList? replayOnSeries(CuratedList desired, CuratedList remote) =>
          CuratedListDraftReconciler.reconcile(
            CuratedListDraftReconciler.stage(series, desired),
            remote,
          );
      final appended = series.copyWith(videoEventIds: [first, second]);

      expect(replayOnSeries(appended, ordinary), isNull);
      expect(
        replayOnSeries(appended, series.copyWith(isPublic: false)),
        isNull,
      );

      final renamed = replayOnSeries(
        series.copyWith(name: 'Renamed'),
        ordinary,
      )!;
      expect(renamed.name, 'Renamed');
      expect(renamed.isSeries, isFalse);
      expect(renamed.videoEventIds, [first]);

      final private = series.copyWith(isPublic: false);
      final madePrivate = replayOnSeries(
        appended.copyWith(isPublic: false),
        private,
      )!;
      expect(madePrivate.isPublic, isFalse);
      expect(madePrivate.videoEventIds, [first, second]);
    });
    test(
      'existing episodes can be reordered after the series marker is removed',
      () {
        final first = '34236:${base.pubkey}:first';
        final second = '34236:${base.pubkey}:second';
        final ordinary = base.copyWith(videoEventIds: [first, second]);
        final series = ordinary.copyWith(
          preservedTags: const [
            ['series', 'true'],
          ],
        );
        final reordered = CuratedListDraftReconciler.stage(
          series,
          series.copyWith(videoEventIds: [second, first]),
        );

        final merged = CuratedListDraftReconciler.reconcile(
          reordered,
          ordinary,
        )!;

        expect(merged.isSeries, isFalse);
        expect(merged.videoEventIds, [second, first]);
      },
    );
    test(
      'a video that is not an episode can still be added after the series '
      'marker is removed',
      () {
        final first = '34236:${base.pubkey}:first';
        final ordinary = base.copyWith(videoEventIds: [first]);
        final series = ordinary.copyWith(
          preservedTags: const [
            ['series', 'true'],
          ],
        );
        final added = CuratedListDraftReconciler.stage(
          series,
          series.copyWith(videoEventIds: [first, c]),
        );

        final merged = CuratedListDraftReconciler.reconcile(added, ordinary)!;

        expect(merged.isSeries, isFalse);
        expect(merged.videoEventIds, [first, c]);
      },
    );
    test('a playback change replays onto a fresh series and keeps its '
        'unseen tags', () {
      final series = base.copyWith(
        preservedTags: const [
          ['series', 'true'],
        ],
      );
      final draft = CuratedListDraftReconciler.stage(
        series,
        series.withContinuousPlayback(continuous: true),
      );
      expect(draft.desired.playsContinuously, isTrue);

      final remote = series.copyWith(
        name: 'Renamed elsewhere',
        preservedTags: const [
          ['series', 'true'],
          ['L', 'genre'],
        ],
      );
      final merged = CuratedListDraftReconciler.reconcile(draft, remote)!;

      expect(merged.playsContinuously, isTrue);
      expect(merged.name, 'Renamed elsewhere');
      expect(merged.preservedTags, [
        ['series', 'true'],
        ['L', 'genre'],
        ['playback', 'continuous'],
      ]);
      expect(merged.localEditDraft!.desired.playsContinuously, isTrue);
    });
    test('an edit that leaves playback alone keeps the remote choice', () {
      final series = base.copyWith(
        preservedTags: const [
          ['series', 'true'],
        ],
      );
      final draft = CuratedListDraftReconciler.stage(
        series,
        series.copyWith(name: 'Renamed'),
      );
      final continuousRemote = series.withContinuousPlayback(continuous: true);

      final merged = CuratedListDraftReconciler.reconcile(
        draft,
        continuousRemote,
      )!;

      expect(merged.name, 'Renamed');
      expect(merged.playsContinuously, isTrue);
    });
    test('turning playback back off replays as off', () {
      final continuous = base
          .copyWith(
            preservedTags: const [
              ['series', 'true'],
            ],
          )
          .withContinuousPlayback(continuous: true);
      final draft = CuratedListDraftReconciler.stage(
        continuous,
        continuous.withContinuousPlayback(continuous: false),
      );

      final merged = CuratedListDraftReconciler.reconcile(draft, continuous)!;

      expect(merged.playsContinuously, isFalse);
      expect(merged.isSeries, isTrue);
    });
    test('an edit to a list that already was a series still replays', () {
      final series = base.copyWith(
        preservedTags: const [
          ['series', 'true'],
        ],
      );
      final merged = CuratedListDraftReconciler.reconcile(
        CuratedListDraftReconciler.stage(
          series,
          series.copyWith(videoEventIds: [b, a, c]),
        ),
        series,
      );

      expect(merged!.videoEventIds, [b, a, c]);
      expect(merged.isSeries, isTrue);
    });
    test('replaying an edit to a private list keeps its sealed tags', () {
      final person = 'e' * 64;
      final private = base.copyWith(isPublic: false);
      final merged = CuratedListDraftReconciler.reconcile(
        CuratedListDraftReconciler.stage(
          private,
          private.copyWith(name: 'Renamed'),
        ),
        private.copyWith(
          preservedPrivateTags: [
            ['p', person],
          ],
        ),
      );

      expect(merged!.name, 'Renamed');
      expect(merged.preservedPrivateTags, [
        ['p', person],
      ]);
    });
    test('an unchanged local member never resurrects a remote deletion', () {
      final merged = replay(
        base.copyWith(name: 'Renamed'),
        base.copyWith(videoEventIds: [a, c]),
      );
      expect(merged!.videoEventIds, [a, c]);
      expect(merged.name, 'Renamed');
    });
    test('manual reorder preserves an unseen remote member', () {
      final merged = replay(
        base.copyWith(videoEventIds: [b, a], playOrder: PlayOrder.manual),
        base.copyWith(videoEventIds: [a, c, b]),
      );
      expect(merged!.videoEventIds, [b, a, c]);
      expect(merged.playOrder, PlayOrder.manual);
    });
    test(
      'a newly added member can be reordered ahead of the original members',
      () {
        final added = base.copyWith(videoEventIds: [a, b, c]);
        final visible = added.copyWith(localEditDraft: stage(added));
        final reordered = CuratedListDraftReconciler.stage(
          visible,
          visible.copyWith(
            videoEventIds: [c, a, b],
            playOrder: PlayOrder.manual,
          ),
        );
        final fresh = base.copyWith(videoEventIds: [a, b, 'e' * 64]);
        expect(
          CuratedListDraftReconciler.reconcile(reordered, fresh)!.videoEventIds,
          [c, a, b, 'e' * 64],
        );
      },
    );
    test('competing metadata changes require an explicit owner choice', () {
      expect(
        replay(base.copyWith(name: 'Local'), base.copyWith(name: 'Remote')),
        isNull,
      );
    });
    test('competing manual orders remain a conflict', () {
      final baseline = base.copyWith(videoEventIds: [a, b, c]);
      final draft = CuratedListDraftReconciler.stage(
        baseline,
        baseline.copyWith(videoEventIds: [b, a, c]),
      );
      expect(
        CuratedListDraftReconciler.reconcile(
          draft,
          baseline.copyWith(videoEventIds: [a, c, b]),
        ),
        isNull,
      );
    });
    test(
      'collaborator deltas preserve a newly granted remote collaborator',
      () {
        final baseline = base.copyWith(
          isCollaborative: true,
          allowedCollaborators: [a],
        );
        final draft = CuratedListDraftReconciler.stage(
          baseline,
          baseline.copyWith(allowedCollaborators: [c]),
        );
        final merged = CuratedListDraftReconciler.reconcile(
          draft,
          baseline.copyWith(allowedCollaborators: [a, b]),
        );
        expect(merged!.allowedCollaborators, [b, c]);
        expect(merged.isCollaborative, isTrue);
      },
    );
    test(
      'a privacy proposal cannot revoke concurrently changed permissions',
      () {
        final baseline = base.copyWith(
          isCollaborative: true,
          allowedCollaborators: [a],
        );
        final draft = CuratedListDraftReconciler.stage(
          baseline,
          baseline.copyWith(
            isPublic: false,
            isCollaborative: false,
            allowedCollaborators: [],
          ),
        );
        expect(
          CuratedListDraftReconciler.reconcile(
            draft,
            baseline.copyWith(allowedCollaborators: [a, b]),
          ),
          isNull,
        );
      },
    );
    test('metadata edits follow newly private remote visibility', () {
      final merged = replay(
        base.copyWith(name: 'Renamed'),
        base.copyWith(isPublic: false),
      );
      expect(merged!.isPublic, isFalse);
      expect(merged.name, 'Renamed');
    });
    test(
      'extending a draft preserves its original baseline and permission intent',
      () {
        final desired = base.copyWith(isPublic: false);
        final draft = stage(desired);
        final visible = base.copyWith(localEditDraft: draft);
        final extended = CuratedListDraftReconciler.stage(
          visible,
          visible.copyWith(name: 'Renamed'),
        );
        expect(extended.baseline, base);
        expect(extended.desired.isPublic, isFalse);
        expect(extended.desired.name, 'Renamed');
        final row = visible.copyWith(localEditDraft: extended);
        final restored = CuratedList.fromJson(
          jsonDecode(jsonEncode(row.toJson())) as Map<String, dynamic>,
        );
        expect(restored.localEditDraft, extended);
        expect(restored.needsSync, isTrue);
      },
    );
    test('tag edits preserve unseen remote tags', () {
      final baseline = base.copyWith(tags: ['old']);
      final draft = CuratedListDraftReconciler.stage(
        baseline,
        baseline.copyWith(tags: ['new']),
      );
      expect(
        CuratedListDraftReconciler.reconcile(
          draft,
          baseline.copyWith(tags: ['old', 'remote']),
        )!.tags,
        ['remote', 'new'],
      );
    });
    test('an invalid private collaborative target is never produced', () {
      expect(
        replay(
          base.copyWith(name: 'Edited'),
          base.copyWith(isPublic: false, isCollaborative: true),
        ),
        isNull,
      );
    });
    test('local collaborator intent cannot reopen a remotely private list', () {
      expect(
        replay(
          base.copyWith(isCollaborative: true, allowedCollaborators: [a]),
          base.copyWith(isPublic: false),
        ),
        isNull,
      );
    });
    test('private draft intent stays held when relay visibility expands', () {
      final baseline = base.copyWith(isPublic: false);
      final draft = CuratedListDraftReconciler.stage(
        baseline,
        baseline.copyWith(videoEventIds: [a, b, c]),
      );
      expect(
        CuratedListDraftReconciler.reconcile(
          draft,
          baseline.copyWith(isPublic: true, videoEventIds: [a, b, 'e' * 64]),
        ),
        isNull,
      );
    });
    group('pre-draft pending row', () {
      const text = 'Curated video list: Owner text';
      final original = base.copyWith(
        nostrEventId: a,
        description: 'Previous text',
      );
      final pending = CuratedList.fromJson(
        original
            .copyWith(
              pendingRepublish: true,
              name: 'Queued rename',
              videoEventIds: [b, c],
            )
            .toJson()
          ..['description'] = text,
      );

      CuratedListEditDraft restartWith(CuratedList desired) {
        final queued = desired.copyWith(
          localEditDraft: CuratedListDraftReconciler.stage(pending, desired),
        );
        return CuratedList.fromJson(
          jsonDecode(jsonEncode(queued.toJson())) as Map<String, dynamic>,
        ).localEditDraft!;
      }

      for (final replacement in [null, '', 'Newer text']) {
        test('recovers earlier edits before applying $replacement', () {
          final draft = restartWith(
            pending.copyWith(
              description: replacement,
              clearDescription: replacement == '',
              tags: const ['edited'],
            ),
          );
          expect(draft.baseline.pendingRepublish, isTrue);
          expect(draft.baseline.unresolvedDescription, text);
          final replayed = CuratedListDraftReconciler.reconcile(
            draft,
            original,
          );
          expect(replayed, isNotNull);
          expect(replayed!.name, 'Queued rename');
          expect(
            replayed.description,
            replacement == '' ? null : replacement ?? text,
          );
          expect(replayed.videoEventIds, [b, c]);
          expect(replayed.tags, ['edited']);
          expect(replayed.unresolvedDescription, isNull);
          expect(replayed.localEditDraft!.baseline, original);
        });
      }

      for (final tagged in [true, false]) {
        test(
          'recovers inherited text only from the signed tag (tagged: $tagged)',
          () {
            final draft = restartWith(pending.copyWith(name: 'Another rename'));
            final signed = original.copyWith(
              description: text,
              clearDescription: !tagged,
            );
            final replayed = CuratedListDraftReconciler.reconcile(
              draft,
              signed,
              legacyDescription: text,
            );
            expect(replayed, isNotNull);
            expect(replayed!.description, tagged ? text : null);
            expect(replayed.unresolvedDescription, isNull);
            // Once resolved against the original event, normal three-way
            // replay can inherit a subsequent edit from another device.
            final resolved = CuratedList.fromJson(replayed.toJson());
            final next = CuratedListDraftReconciler.reconcile(
              resolved.localEditDraft!,
              signed.copyWith(nostrEventId: b, description: 'Other device'),
            );
            expect(next?.name, 'Another rename');
            expect(next?.description, 'Other device');
          },
        );
      }

      test(
        'requires a matching revision, permissions and description evidence',
        () {
          final draft = restartWith(pending.copyWith(name: 'Another rename'));
          for (final remote in [
            original.copyWith(nostrEventId: b),
            original.copyWith(isPublic: false),
            original.copyWith(clearDescription: true),
          ]) {
            expect(CuratedListDraftReconciler.reconcile(draft, remote), isNull);
          }
        },
      );
    });

    test(
      'offline edits from an old cache use the matching signed baseline',
      () {
        final signed = base.copyWith(
          nostrEventId: a,
          description: 'Curated video list: short films',
        );
        final cached = CuratedList.fromJson(
          signed.toJson()..remove('explicitDescription'),
        );
        expect(cached.description, isNull);
        final draft = CuratedListDraftReconciler.stage(
          cached,
          cached.copyWith(description: 'Updated'),
        );
        expect(
          CuratedListDraftReconciler.reconcile(draft, signed)?.description,
          'Updated',
        );
        expect(
          CuratedListDraftReconciler.reconcile(
            draft,
            signed.copyWith(nostrEventId: b),
          ),
          isNull,
        );
      },
    );

    test('an explicit clear survives an ambiguous cache and restart', () {
      final signed = base.copyWith(
        nostrEventId: a,
        description: 'Curated video list: short films',
      );
      final cached = CuratedList.fromJson(
        signed.toJson()..remove('explicitDescription'),
      );
      expect(cached.description, isNull);
      final clear = CuratedListDraftReconciler.stage(
        cached,
        cached.copyWith(clearDescription: true),
      );
      final restarted = CuratedListEditDraft.fromJson(clear.toJson());
      final merged = CuratedListDraftReconciler.reconcile(restarted, signed);
      expect(merged, isNotNull);
      expect(merged!.description, isNull);
      expect(
        CuratedListDraftReconciler.reconcile(
          restarted,
          signed.copyWith(nostrEventId: b, description: 'New remote text'),
        ),
        isNull,
      );
    });

    for (final makePrivate in [true, false]) {
      test(
        'unchanged drafts inherit remote text (private: $makePrivate)',
        () {
          const text = 'Curated video list: Original';
          final before = base.copyWith(description: text, nostrEventId: a);
          final draft = CuratedListEditDraft.fromJson({
            'version': 1,
            'baseline': before.toJson()..remove('explicitDescription'),
            'desired': before.toJson()
              ..remove('explicitDescription')
              ..['name'] = 'New name'
              ..['isPublic'] = !makePrivate,
          });
          for (final remote in [
            before,
            before.copyWith(clearDescription: true),
            before.copyWith(clearDescription: true, nostrEventId: b),
            before.copyWith(description: 'Remote edit', nostrEventId: c),
          ]) {
            final result = CuratedListDraftReconciler.reconcile(draft, remote);
            expect(result?.name, 'New name');
            expect(result?.description, remote.description);
            expect(result?.isPublic, !makePrivate);
          }
          expect(draft.baseline.description, text);
          expect(draft.desired.description, text);
          final queued = draft.desired.copyWith(localEditDraft: draft);
          final clear = CuratedListDraftReconciler.stage(
            queued,
            queued.copyWith(clearDescription: true),
          );
          final restarted = CuratedListEditDraft.fromJson(clear.toJson());
          final result = CuratedListDraftReconciler.reconcile(
            restarted,
            before,
          );
          expect(result, isNotNull);
          expect(result!.description, isNull);
        },
      );
    }

    for (final replacement in [null, 'New text']) {
      for (final tagged in [true, false]) {
        test('upgrades a legacy edit to $replacement (tagged: $tagged)', () {
          final before = base.copyWith(
            description: 'Curated video list: short films',
            nostrEventId: 'a' * 64,
          );
          final draft = CuratedListEditDraft.fromJson({
            'version': 1,
            'baseline': before.toJson()..remove('explicitDescription'),
            'desired': before.toJson()
              ..remove('explicitDescription')
              ..['description'] = replacement,
          });
          final remote = before.copyWith(clearDescription: !tagged);
          final replayed = CuratedListDraftReconciler.reconcile(draft, remote);
          expect(replayed, isNotNull);
          expect(replayed!.description, replacement);
          expect(
            CuratedListDraftReconciler.reconcile(
              draft,
              remote.copyWith(description: 'Remote edit', nostrEventId: b),
            ),
            isNull,
          );
        });
      }
    }

    for (final wasPublic in [true, false]) {
      test('upgrades a queued description edit (public: $wasPublic)', () {
        const own = 'Curated video list: short films';
        final before = base.copyWith(
          description: 'Original',
          nostrEventId: 'a' * 64,
          isPublic: wasPublic,
        );
        final desired = before.copyWith(isPublic: true, description: own);
        final saved = desired.toJson()
          ..remove('explicitDescription')
          ..['localEditDraft'] = {
            'version': 1,
            'baseline': before.toJson(),
            'desired': desired.toJson()..remove('explicitDescription'),
          };
        final restored = CuratedList.fromJson(saved);
        expect(restored.description, own);
        final draft = restored.localEditDraft!;
        expect(draft.desired.description, own);
        expect(
          CuratedListDraftReconciler.reconcile(draft, before)?.description,
          own,
        );
      });
    }

    test('an explicit public description survives offline replay', () {
      const own = 'Curated video list: short films';
      final draft = stage(base.copyWith(description: own));
      expect(draft.desired.description, own);
      final restored = CuratedListEditDraft.fromJson(
        jsonDecode(jsonEncode(draft.toJson())) as Map<String, dynamic>,
      );
      final result = CuratedListDraftReconciler.reconcile(
        restored,
        base.copyWith(name: 'Renamed'),
      );
      expect(result?.description, own);
      expect(result?.name, 'Renamed');
    });

    test('making a list public preserves its explicit description', () {
      const own = 'Curated video list: my cut';
      final private = base.copyWith(isPublic: false, description: own);
      final draft = CuratedListDraftReconciler.stage(
        private,
        private.copyWith(isPublic: true),
      );
      expect(draft.desired.description, own);
      final result = CuratedListDraftReconciler.reconcile(draft, private);
      expect(result?.isPublic, isTrue);
      expect(result?.description, own);
    });

    test(
      'an offline description edit replays over a revision carrying the filler',
      () {
        final draft = CuratedListDraftReconciler.stage(
          base,
          base.copyWith(description: 'Owner description'),
        );
        final remote = CuratedList.fromJson(
          base.copyWith(nostrEventId: 'a' * 64).toJson()
            ..['description'] = 'Curated video list: Original',
        );
        expect(
          CuratedListDraftReconciler.reconcile(draft, remote)!.description,
          'Owner description',
        );
      },
    );
    test(
      'legacy copies without an original delta require explicit recovery',
      () {
        final draft = CuratedListEditDraft(
          baseline: base,
          desired: base.copyWith(name: 'Legacy copy'),
          canReplay: false,
        );
        expect(CuratedListDraftReconciler.reconcile(draft, base), isNull);
        final visible = base.copyWith(localEditDraft: draft);
        expect(
          CuratedListDraftReconciler.stage(
            visible,
            visible.copyWith(description: 'More intent'),
          ).canReplay,
          isFalse,
        );
        final restored = CuratedList.fromJson(visible.toJson());
        expect(restored.localEditDraft!.canReplay, isFalse);
      },
    );
    test('a draft never moves to a different owner coordinate', () {
      expect(
        replay(base.copyWith(name: 'Renamed'), base.copyWith(pubkey: 'e' * 64)),
        isNull,
      );
    });
  });
  group('a chosen series cover', () {
    final first = '34236:${base.pubkey}:first';
    final second = '34236:${base.pubkey}:second';
    final series = base.copyWith(
      videoEventIds: [first, second],
      preservedTags: const [
        ['series', 'true'],
      ],
    );
    CuratedList? replayOnSeries(CuratedList desired, CuratedList remote) =>
        CuratedListDraftReconciler.reconcile(
          CuratedListDraftReconciler.stage(series, desired),
          remote,
        );

    test('a picked cover is dropped when another copy removed its '
        'episode', () {
      final merged = replayOnSeries(
        series.copyWith(thumbnailEventId: second),
        series.copyWith(videoEventIds: [first]),
      )!;

      expect(merged.videoEventIds, [first]);
      expect(merged.thumbnailEventId, isNull);
      expect(merged.localEditDraft!.desired.thumbnailEventId, isNull);
    });

    test('a picked cover is dropped when another copy made the series '
        'private', () {
      final merged = replayOnSeries(
        series.copyWith(thumbnailEventId: second),
        series.copyWith(isPublic: false),
      )!;

      expect(merged.isPublic, isFalse);
      expect(merged.thumbnailEventId, isNull);
      expect(merged.localEditDraft!.desired.thumbnailEventId, isNull);
    });

    test("another copy's cover is dropped when the draft removed its "
        'episode', () {
      final merged = replayOnSeries(
        series.copyWith(videoEventIds: [first]),
        series.copyWith(thumbnailEventId: second),
      )!;

      expect(merged.videoEventIds, [first]);
      expect(merged.thumbnailEventId, isNull);
      expect(merged.localEditDraft!.desired.thumbnailEventId, isNull);
    });

    test('a picked cover whose episode stays is kept', () {
      final merged = replayOnSeries(
        series.copyWith(thumbnailEventId: second),
        series.copyWith(name: 'Renamed'),
      )!;

      expect(merged.name, 'Renamed');
      expect(merged.thumbnailEventId, second);
      expect(merged.localEditDraft!.desired.thumbnailEventId, second);
    });
  });
}
