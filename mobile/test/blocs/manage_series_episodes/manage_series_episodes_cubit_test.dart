// ABOUTME: Tests for ManageSeriesEpisodesCubit: moving, removing, taking in
// ABOUTME: outside changes, and saving the arrangement.

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/manage_series_episodes/manage_series_episodes_cubit.dart';
import 'package:openvine/services/curated_list_service.dart';

import '../../helpers/test_pubkeys.dart';

class _MockCuratedListService extends Mock implements CuratedListService {}

final String _owner = testPubkeyFromSeed(1);
final String _seriesId = '$_owner:road-trip';

String _episode(String dTag) => '34236:$_owner:$dTag';

List<String> _episodes(List<String> dTags) => dTags.map(_episode).toList();

void main() {
  group(ManageSeriesEpisodesCubit, () {
    late _MockCuratedListService service;
    late List<String> items;

    void answerSave(Future<bool> Function() answer) => when(
      () => service.arrangeSeries(
        any(),
        before: any(named: 'before'),
        after: any(named: 'after'),
        resolveRemovedAliases: any(named: 'resolveRemovedAliases'),
      ),
    ).thenAnswer((_) => answer());

    ManageSeriesEpisodesCubit buildCubit({
      Future<Map<String, String>> Function(List<String>)? resolve,
    }) {
      final cubit = ManageSeriesEpisodesCubit(
        service: service,
        seriesId: _seriesId,
        resolveVideoAddresses: resolve,
      );
      addTearDown(() async {
        if (!cubit.isClosed) await cubit.close();
      });
      return cubit;
    }

    setUp(() {
      service = _MockCuratedListService();
      items = _episodes(['one', 'two', 'three']);
      when(() => service.getListById(_seriesId)).thenAnswer(
        (_) => CuratedList(
          id: 'road-trip',
          name: 'Road trip',
          pubkey: _owner,
          videoEventIds: items,
          createdAt: DateTime.utc(2026),
          updatedAt: DateTime.utc(2026),
          preservedTags: const [
            ['series', 'true'],
          ],
        ),
      );
    });

    test('opens on the series, each episode once and nothing to save', () {
      items = [
        ..._episodes(['one', 'two', 'one']),
        'b' * 64,
      ];

      final cubit = buildCubit();

      expect(cubit.state.episodes, _episodes(['one', 'two']));
      expect(cubit.state.hasChanges, isFalse);
    });

    group('move', () {
      test('takes an episode down or up to its new place', () {
        final cubit = buildCubit()..move(0, 2);
        expect(cubit.state.episodes, _episodes(['two', 'three', 'one']));
        expect(cubit.state.hasChanges, isTrue);

        cubit.move(2, 0);
        expect(cubit.state.episodes, _episodes(['one', 'two', 'three']));
        expect(cubit.state.hasChanges, isFalse);
      });
    });

    group('refresh', () {
      test('keeps the arrangement, puts new episodes last and drops the ones '
          'taken out elsewhere', () {
        final cubit = buildCubit()..move(2, 0);
        items = _episodes(['one', 'three', 'four']);

        cubit.refresh();

        expect(cubit.state.episodes, _episodes(['three', 'one', 'four']));
        expect(cubit.state.saved, items);
        expect(cubit.state.hasChanges, isTrue);
      });

      test('returning from the picker keeps a remote reorder on removal', () {
        final cubit = buildCubit()..remove(_episode('two'));
        items = _episodes(['three', 'two', 'one', 'four']);

        cubit.refresh();

        expect(cubit.state.episodes, _episodes(['three', 'one', 'four']));
        expect(cubit.state.saved, items);
      });

      test('a remote reorder alone creates no unsaved changes', () {
        final cubit = buildCubit();
        items = _episodes(['three', 'two', 'one']);

        cubit.refresh();

        expect(cubit.state.episodes, items);
        expect(cubit.state.hasChanges, isFalse);
      });

      test('does not bring back an episode taken out here', () {
        final cubit = buildCubit()..remove(_episode('two'));
        items = _episodes(['one', 'two', 'three', 'four']);

        cubit.refresh();

        expect(cubit.state.episodes, _episodes(['one', 'three', 'four']));
      });

      test('keeps a failed save to try again, though the series in memory '
          'already has it', () async {
        answerSave(() async => false);
        final cubit = buildCubit()..move(2, 0);
        await cubit.save(const []);
        items = _episodes(['three', 'one', 'two']);

        cubit.refresh();

        expect(cubit.state.hasChanges, isTrue);
        expect(cubit.state.saved, _episodes(['one', 'two', 'three']));
      });
    });

    group('save', () {
      group('with items held by event id', () {
        final olderId = 'c' * 64;
        final currentId = 'd' * 64;
        final otherId = 'e' * 64;
        final legacyId = 'f' * 64;

        setUp(() {
          items = [
            ..._episodes(['one', 'two', 'three']),
            olderId,
            currentId,
            otherId,
            legacyId,
          ];
          answerSave(() async => true);
        });

        Future<Set<String>> aliasesAfterRemovingTwo(
          Future<Map<String, String>> Function(List<String>) resolve, {
          int loadedKind = 34236,
        }) async {
          final cubit = buildCubit(resolve: resolve)..remove(_episode('two'));
          await cubit.save([
            VideoEvent(
              id: currentId,
              pubkey: _owner,
              eventKind: loadedKind,
              addressableDTag: 'two',
              content: '',
              createdAt: 1704067200,
              timestamp: DateTime.utc(2024),
            ),
          ]);
          expect(cubit.state.status, ManageSeriesEpisodesStatus.success);
          final lookup =
              verify(
                    () => service.arrangeSeries(
                      any(),
                      before: any(named: 'before'),
                      after: any(named: 'after'),
                      resolveRemovedAliases: captureAny(
                        named: 'resolveRemovedAliases',
                      ),
                    ),
                  ).captured.single
                  as ResolveRemovedAliases;
          return lookup(service.getListById(_seriesId)!);
        }

        test(
          'takes a removed episode out under its older versions too',
          () async {
            final aliases = await aliasesAfterRemovingTwo(
              (ids) async => {
                olderId: _episode('two'),
                otherId: _episode('one'),
                // The kind some longer videos were published under.
                legacyId: '34235:$_owner:two',
              },
            );

            // A genuine short episode and a longer video can share a d-tag.
            expect(aliases, {olderId, currentId});
          },
        );

        test(
          'removes older versions of the displayed legacy fallback',
          () async {
            final aliases = await aliasesAfterRemovingTwo(
              (_) async => {
                olderId: _episode('two'),
                legacyId: '34235:$_owner:two',
              },
              loadedKind: 34235,
            );

            expect(aliases, {legacyId, currentId});
          },
        );

        test('saves with the names it knows when the lookup fails', () async {
          final aliases = await aliasesAfterRemovingTwo(
            (_) async => throw Exception('relay'),
          );

          expect(aliases, {currentId});
        });

        test('looks nothing up when nothing was taken out', () async {
          var lookups = 0;
          final cubit = buildCubit(
            resolve: (_) async {
              lookups++;
              return const {};
            },
          )..move(0, 1);

          await cubit.save(const []);

          expect(cubit.state.status, ManageSeriesEpisodesStatus.success);
          expect(lookups, 0);
          verify(
            () => service.arrangeSeries(
              _seriesId,
              before: _episodes(['one', 'two', 'three']),
              after: _episodes(['two', 'one', 'three']),
            ),
          ).called(1);
        });
      });

      test('sends the order, the removals and their older names', () async {
        final eventId = 'c' * 64;
        items = [
          ..._episodes(['one', 'two', 'three']),
          eventId,
        ];
        answerSave(() async => true);
        final cubit = buildCubit()
          ..move(2, 0)
          ..remove(_episode('two'));

        await cubit.save([
          VideoEvent(
            id: eventId,
            pubkey: _owner,
            eventKind: 34236,
            addressableDTag: 'two',
            content: '',
            createdAt: 1704067200,
            timestamp: DateTime.utc(2024),
          ),
        ]);

        expect(cubit.state.status, ManageSeriesEpisodesStatus.success);
        final lookup =
            verify(
                  () => service.arrangeSeries(
                    _seriesId,
                    before: _episodes(['one', 'two', 'three']),
                    after: _episodes(['three', 'one']),
                    resolveRemovedAliases: captureAny(
                      named: 'resolveRemovedAliases',
                    ),
                  ),
                ).captured.single
                as ResolveRemovedAliases;
        final aliases = await lookup(service.getListById(_seriesId)!);
        expect(aliases, contains(eventId));
      });

      test('does nothing without changes', () async {
        final cubit = buildCubit();

        await cubit.save(const []);

        expect(cubit.state.status, ManageSeriesEpisodesStatus.editing);
        verifyNever(
          () => service.arrangeSeries(
            any(),
            before: any(named: 'before'),
            after: any(named: 'after'),
            resolveRemovedAliases: any(named: 'resolveRemovedAliases'),
          ),
        );
      });

      for (final (name, answer) in <(String, Future<bool> Function())>[
        ('refused', () async => false),
        ('failing', () async => throw Exception('signer')),
      ]) {
        test('keeps the arrangement after a $name save', () async {
          answerSave(answer);
          final cubit = buildCubit()..move(0, 1);

          await cubit.save(const []);

          expect(cubit.state.status, ManageSeriesEpisodesStatus.failure);
          expect(cubit.state.episodes, _episodes(['two', 'one', 'three']));
          expect(cubit.state.hasChanges, isTrue);
        });
      }

      test(
        'takes no edits while it runs, and may outlive the screen',
        () async {
          final answer = Completer<bool>();
          answerSave(() => answer.future);
          final cubit = buildCubit()..move(0, 1);

          final saving = cubit.save(const []);
          cubit
            ..move(0, 2)
            ..remove(_episode('two'));
          expect(cubit.state.episodes, _episodes(['two', 'one', 'three']));

          await cubit.close();
          answer.complete(true);
          await expectLater(saving, completes);
        },
      );
    });
  });
}
