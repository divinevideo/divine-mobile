// ABOUTME: Tests for SeriesEpisodePickerCubit: which videos are offered, the
// ABOUTME: order they are added in, moves between series and partial failures.

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/series_episode_picker/series_episode_picker_cubit.dart';
import 'package:openvine/services/curated_list_service.dart';
import 'package:openvine/services/video_publish/video_series_tag_publisher.dart';

import '../../helpers/test_pubkeys.dart';

class _MockCuratedListService extends Mock implements CuratedListService {}

class _MockTagPublisher extends Mock implements VideoSeriesTagPublisher {}

final String _owner = testPubkeyFromSeed(1);
final String _seriesId = '$_owner:road-trip';
final String _seriesCoordinate = '30005:$_owner:road-trip';

VideoEvent _video(
  String dTag, {
  String? pubkey,
  int kind = 34236,
}) => VideoEvent(
  id: 'id-$dTag',
  pubkey: pubkey ?? _owner,
  eventKind: kind,
  addressableDTag: dTag,
  content: '',
  createdAt: 1704067200,
  timestamp: DateTime.utc(2024),
);

String _address(String dTag) => '34236:$_owner:$dTag';

CuratedList _list(
  String id,
  List<String> dTags, {
  bool series = true,
}) => CuratedList(
  id: id,
  name: id,
  pubkey: _owner,
  videoEventIds: dTags.map(_address).toList(),
  createdAt: DateTime.utc(2024),
  updatedAt: DateTime.utc(2024),
  preservedTags: [
    if (series) ['series', 'true'],
  ],
);

void main() {
  setUpAll(() => registerFallbackValue(_video('fallback')));

  group(SeriesEpisodePickerCubit, () {
    late _MockCuratedListService service;
    late _MockTagPublisher publisher;
    late List<CuratedList> lists;
    late SeriesEpisodePickerCubit cubit;

    setUp(() {
      service = _MockCuratedListService();
      publisher = _MockTagPublisher();
      lists = [
        _list('road-trip', ['one', 'two']),
      ];
      when(() => service.lists).thenAnswer((_) => lists);
      when(() => service.getListById(_seriesId)).thenAnswer(
        (_) => lists.where((list) => list.id == 'road-trip').firstOrNull,
      );
      when(
        () =>
            publisher.publish(any(), any(), allowMove: any(named: 'allowMove')),
      ).thenAnswer((_) async => true);
      when(
        () => service.appendAllToSeries(any(), any()),
      ).thenAnswer((_) async => SeriesEpisodeAppended(lists.first));
      when(
        () => service.refreshSeriesForEpisodes(_seriesId),
      ).thenAnswer((_) async => true);
      cubit = SeriesEpisodePickerCubit(
        service: service,
        tagPublisher: publisher,
        seriesId: _seriesId,
      );
      addTearDown(cubit.close);
    });

    group('candidatesAmong', () {
      test("offers the creator's videos the series does not hold", () {
        final offered = cubit.candidatesAmong([
          _video('three'),
          _video('one'),
          _video('four'),
          _video('theirs', pubkey: testPubkeyFromSeed(2)),
          _video('landscape', kind: 34235),
          // The feed can hold two revisions of one video.
          _video('three').copyWith(id: 'older-three'),
        ]);

        expect(
          offered.map((video) => video.id),
          equals(['id-three', 'id-four']),
        );
      });

      test('offers no video reply', () {
        final reply = _video('reply').copyWith(
          nostrEventTags: [
            ['E', 'a' * 64, '', _owner],
            ['K', '34236'],
            ['e', 'a' * 64, '', _owner],
            ['k', '34236'],
          ],
        );
        expect(reply.isVideoReply, isTrue);

        expect(cubit.candidatesAmong([reply]), isEmpty);
      });

      test('offers nothing once the series is gone', () {
        lists = [];

        expect(cubit.candidatesAmong([_video('three')]), isEmpty);
      });
    });

    group('toggle', () {
      test('numbers the picked videos after the last episode, in order', () {
        cubit
          ..toggle(_video('four'))
          ..toggle(_video('three'));

        expect(cubit.episodeNumberOf(_video('four')), equals(3));
        expect(cubit.episodeNumberOf(_video('three')), equals(4));
        expect(cubit.episodeNumberOf(_video('five')), isNull);
      });

      test('dropping a video moves the later ones up', () {
        cubit
          ..toggle(_video('four'))
          ..toggle(_video('three'))
          ..toggle(_video('four'));

        expect(cubit.state.selectedCoordinates, equals({_address('three')}));
        expect(cubit.episodeNumberOf(_video('three')), equals(3));
      });

      test('keeps a selection when a newer revision replaces the tile', () {
        final original = _video('three');
        final replacement = original.copyWith(id: 'newer-three');
        cubit.toggle(original);

        expect(cubit.episodeNumberOf(replacement), equals(3));

        cubit.toggle(replacement);

        expect(cubit.state.selected, isEmpty);
      });

      test('is ignored while videos are being added', () async {
        final gate = Completer<bool>();
        when(
          () => publisher.publish(
            any(),
            any(),
            allowMove: any(named: 'allowMove'),
          ),
        ).thenAnswer((_) => gate.future);
        cubit.toggle(_video('three'));
        final adding = cubit.addSelected();

        cubit.toggle(_video('four'));

        expect(cubit.state.status, equals(SeriesEpisodePickerStatus.adding));
        expect(cubit.state.selectedCoordinates, equals({_address('three')}));
        gate.complete(true);
        await adding;
      });
    });

    group('refreshSelectedRevisions', () {
      VideoEvent revision(String id, int createdAt) =>
          _video('three').copyWith(id: id, eventCreatedAt: createdAt);

      test('keeps the newest revision of a picked video', () {
        cubit
          ..toggle(revision('older', 100))
          ..refreshSelectedRevisions([revision('newer', 200)]);

        expect(cubit.state.selected.single.id, equals('newer'));
      });

      test('drops a picked video that became a reply', () {
        cubit
          ..toggle(_video('four'))
          ..toggle(revision('older', 100))
          ..refreshSelectedRevisions([
            revision('newer', 200).copyWith(
              nostrEventTags: [
                ['E', 'a' * 64, '', _owner],
                ['K', '34236'],
                ['e', 'a' * 64, '', _owner],
                ['k', '34236'],
              ],
            ),
          ]);

        expect(cubit.state.selectedCoordinates, equals({_address('four')}));
      });
    });

    group('addSelected', () {
      test('changes no video when the series cannot take episodes', () async {
        when(
          () => service.refreshSeriesForEpisodes(_seriesId),
        ).thenAnswer((_) async => false);
        cubit.toggle(_video('three'));

        await cubit.addSelected();

        verifyNever(
          () => publisher.publish(
            any(),
            any(),
            allowMove: any(named: 'allowMove'),
          ),
        );
        verifyNever(() => service.appendAllToSeries(any(), any()));
        expect(cubit.state.status, equals(SeriesEpisodePickerStatus.failure));
        expect(cubit.state.selectedCoordinates, equals({_address('three')}));
      });

      test('names the series in each video, then adds them in the order '
          'picked', () async {
        cubit
          ..toggle(_video('four'))
          ..toggle(_video('three'));

        await cubit.addSelected();

        final order = verifyInOrder([
          () => publisher.publish(
            captureAny(),
            _seriesCoordinate,
            allowMove: any(named: 'allowMove'),
          ),
          () => publisher.publish(
            captureAny(),
            _seriesCoordinate,
            allowMove: any(named: 'allowMove'),
          ),
          () => service.appendAllToSeries(_seriesId, [
            _address('four'),
            _address('three'),
          ]),
        ]);
        expect(
          order.captured
              .expand((call) => call)
              .map((v) => (v as VideoEvent).id),
          equals(['id-four', 'id-three']),
        );
        expect(cubit.state.status, equals(SeriesEpisodePickerStatus.success));
        expect(cubit.state.addedCount, equals(2));
        expect(cubit.state.selected, isEmpty);
        expect(cubit.state.seriesHoldsEpisodes, isTrue);
      });

      test('keeps the order over several batches', () async {
        final dTags = [
          for (
            var i = 0;
            i < SeriesEpisodePickerCubit.republishBatchSize + 2;
            i++
          )
            'video-$i',
        ];
        for (final dTag in dTags) {
          cubit.toggle(_video(dTag));
        }

        await cubit.addSelected();

        verify(
          () => service.appendAllToSeries(
            _seriesId,
            dTags.map(_address).toList(),
          ),
        ).called(1);
      });

      test('adds the rest when one cannot be republished, and keeps it '
          'picked', () async {
        when(
          () => publisher.publish(
            any(),
            any(),
            allowMove: any(named: 'allowMove'),
          ),
        ).thenAnswer(
          (call) async =>
              (call.positionalArguments.first as VideoEvent).id != 'id-four',
        );
        cubit
          ..toggle(_video('four'))
          ..toggle(_video('three'));

        await cubit.addSelected();

        verify(
          () => service.appendAllToSeries(_seriesId, [_address('three')]),
        ).called(1);
        expect(cubit.state.status, equals(SeriesEpisodePickerStatus.failure));
        expect(cubit.state.selectedCoordinates, equals({_address('four')}));
        expect(cubit.state.addedCount, equals(1));

        // A retry counts on top of what the first attempt added.
        when(
          () => publisher.publish(
            any(),
            any(),
            allowMove: any(named: 'allowMove'),
          ),
        ).thenAnswer((_) async => true);
        await cubit.addSelected();

        expect(cubit.state.status, equals(SeriesEpisodePickerStatus.success));
        expect(cubit.state.addedCount, equals(2));
      });

      test(
        'leaves the series alone when no video can be republished',
        () async {
          when(
            () => publisher.publish(
              any(),
              any(),
              allowMove: any(named: 'allowMove'),
            ),
          ).thenThrow(Exception('signer unavailable'));
          cubit.toggle(_video('three'));

          await cubit.addSelected();

          verifyNever(() => service.appendAllToSeries(any(), any()));
          expect(cubit.state.status, equals(SeriesEpisodePickerStatus.failure));
          expect(cubit.state.selectedCoordinates, equals({_address('three')}));
        },
      );

      test('counts videos saved on this device as added', () async {
        when(
          () => service.appendAllToSeries(any(), any()),
        ).thenAnswer((_) async => SeriesEpisodeAppendedLocally(lists.first));
        cubit.toggle(_video('three'));

        await cubit.addSelected();

        expect(cubit.state.status, equals(SeriesEpisodePickerStatus.success));
      });

      for (final (name, append)
          in <(String, Future<SeriesAppendResult> Function())>[
            ('refuses them', () async => const SeriesAppendFailed()),
            ('throws', () => Future.error(Exception('cache unavailable'))),
          ]) {
        test('keeps every video picked when the series $name', () async {
          when(
            () => service.appendAllToSeries(any(), any()),
          ).thenAnswer((_) => append());
          cubit.toggle(_video('three'));

          await cubit.addSelected();

          expect(
            cubit.state.status,
            equals(SeriesEpisodePickerStatus.failure),
          );
          expect(cubit.state.selectedCoordinates, equals({_address('three')}));
          expect(cubit.state.addedCount, isZero);
          expect(cubit.state.seriesHoldsEpisodes, isFalse);
        });
      }

      test('ends quietly when the screen closed meanwhile', () async {
        final gate = Completer<bool>();
        when(
          () => publisher.publish(
            any(),
            any(),
            allowMove: any(named: 'allowMove'),
          ),
        ).thenAnswer((_) => gate.future);
        cubit.toggle(_video('three'));
        final adding = cubit.addSelected();
        await cubit.close();

        gate.completeError(Exception('signer gone'));

        await expectLater(adding, completes);
      });
    });

    group('a video of another series', () {
      setUp(() {
        lists = [
          ...lists,
          _list('old-show', ['three']),
          // An ordinary list keeps its videos: only a series claims them.
          _list('favorites', ['three', 'four'], series: false),
        ];
        when(
          () => service.removeEpisodeFromSeries(any(), any()),
        ).thenAnswer((_) async => true);
      });

      test('counts as moving', () {
        cubit
          ..toggle(_video('three'))
          ..toggle(_video('four'));

        expect(
          cubit.movesToConfirm,
          equals({
            _address('three'): {'$_owner:old-show'},
          }),
        );
      });

      group('whose tag names a series this device has not synced', () {
        final source = '$_owner:unsynced';
        late VideoEvent video;

        setUp(() {
          video = _video('four').copyWith(seriesCoordinate: '30005:$source');
          when(
            () => publisher.publish(
              any(),
              any(),
              allowMove: any(named: 'allowMove'),
            ),
          ).thenAnswer((call) {
            final allowMove =
                call.namedArguments[#allowMove]
                    as Future<bool> Function(Set<String>);
            return allowMove({source});
          });
          cubit.toggle(video);
        });

        test('asks once the read finds the video there', () async {
          when(() => service.refreshSeriesMoveSource(source)).thenAnswer((
            _,
          ) async {
            lists = [
              ...lists,
              _list('unsynced', ['four']),
            ];
            return true;
          });

          await cubit.addSelected(confirmedMoves: cubit.movesToConfirm);

          verifyNever(() => service.appendAllToSeries(any(), any()));
          expect(cubit.state.status, equals(SeriesEpisodePickerStatus.failure));
          final moves = cubit.movesToConfirm;
          expect(
            moves,
            equals({
              _address('four'): {source},
            }),
          );

          await cubit.addSelected(confirmedMoves: moves);

          verify(() => service.refreshSeriesMoveSource(source)).called(1);
          verify(
            () => service.removeEpisodeFromSeries(
              source,
              _address('four'),
            ),
          ).called(1);
          expect(cubit.state.status, equals(SeriesEpisodePickerStatus.success));
        });

        test('adds it without asking when no series holds it', () async {
          when(
            () => service.refreshSeriesMoveSource(source),
          ).thenAnswer((_) async => true);
          expect(cubit.movesToConfirm, isEmpty);

          await cubit.addSelected();

          verifyNever(
            () => service.removeEpisodeFromSeries(any(), any()),
          );
          expect(cubit.state.status, equals(SeriesEpisodePickerStatus.success));
        });

        test('keeps it picked when that series cannot be read', () async {
          when(
            () => service.refreshSeriesMoveSource(source),
          ).thenAnswer((_) async => false);

          await cubit.addSelected();

          verifyNever(() => service.appendAllToSeries(any(), any()));
          expect(cubit.state.selected, equals([video]));
          expect(cubit.state.status, equals(SeriesEpisodePickerStatus.failure));
        });
      });

      test('does not count a video removed from the series it still names', () {
        // Removing an episode leaves its tag behind: the list decides.
        cubit.toggle(
          _video('four').copyWith(seriesCoordinate: '30005:$_owner:old-show'),
        );

        expect(cubit.movesToConfirm, isEmpty);
      });

      test('leaves the other series once it is added', () async {
        cubit.toggle(_video('three'));

        await cubit.addSelected(confirmedMoves: cubit.movesToConfirm);

        verify(
          () => service.removeEpisodeFromSeries(
            '$_owner:old-show',
            _address('three'),
          ),
        ).called(1);
        verifyNever(
          () => service.removeEpisodeFromSeries(
            '$_owner:favorites',
            any(),
          ),
        );
      });

      test('stays in the other series when it could not be added', () async {
        when(
          () => service.appendAllToSeries(any(), any()),
        ).thenAnswer((_) async => const SeriesAppendFailed());
        cubit.toggle(_video('three'));

        await cubit.addSelected(confirmedMoves: cubit.movesToConfirm);

        verifyNever(
          () => service.removeEpisodeFromSeries(any(), any()),
        );
      });

      test('keeps a move picked until the destination is published', () async {
        final video = _video('three');
        final localSeries = _list('road-trip', ['one', 'two', 'three']);
        when(() => service.appendAllToSeries(any(), any()))
            .thenAnswer((_) async {
              lists = [localSeries, ...lists.skip(1)];
              return SeriesEpisodeAppendedLocally(localSeries);
            });
        cubit.toggle(video);

        await cubit.addSelected(confirmedMoves: cubit.movesToConfirm);

        verifyNever(
          () => service.removeEpisodeFromSeries(any(), any()),
        );
        expect(cubit.state.status, equals(SeriesEpisodePickerStatus.failure));
        expect(cubit.state.selected, equals([video]));
        expect(cubit.state.addedCount, isZero);
        expect(cubit.episodeNumberOf(video), equals(3));

        when(() => service.retryListSync(_seriesId))
            .thenAnswer((_) async => true);
        await cubit.addSelected(confirmedMoves: cubit.movesToConfirm);

        verify(() => service.retryListSync(_seriesId)).called(1);
        verify(
          () => service.removeEpisodeFromSeries(
            '$_owner:old-show',
            _address('three'),
          ),
        ).called(1);
        expect(cubit.state.status, equals(SeriesEpisodePickerStatus.success));
      });

      test('offers an unfinished move when the picker is reopened', () {
        lists = [
          _list('road-trip', ['one', 'two', 'three']),
          ...lists.skip(1),
        ];
        final video = _video('three').copyWith(
          seriesCoordinate: _seriesCoordinate,
        );

        expect(cubit.candidatesAmong([video]), equals([video]));
      });

      test(
        'keeps a move picked if a source appears without confirmation',
        () async {
          final video = _video('four');
          when(
            () => publisher.publish(
              any(),
              any(),
              allowMove: any(named: 'allowMove'),
            ),
          ).thenAnswer((_) async {
            lists = [
              ...lists,
              _list('other-device', ['four']),
            ];
            return true;
          });
          cubit.toggle(video);

          await cubit.addSelected(confirmedMoves: cubit.movesToConfirm);

          verifyNever(
            () => service.removeEpisodeFromSeries(any(), any()),
          );
          expect(cubit.state.selected, equals([video]));
          expect(cubit.state.status, equals(SeriesEpisodePickerStatus.failure));
        },
      );

      test('keeps a move picked when removal cannot be confirmed', () async {
        when(
          () => service.removeEpisodeFromSeries(any(), any()),
        ).thenAnswer((_) async => false);
        cubit.toggle(_video('three'));

        await cubit.addSelected(confirmedMoves: cubit.movesToConfirm);

        expect(cubit.state.status, equals(SeriesEpisodePickerStatus.failure));
        expect(cubit.state.selectedCoordinates, equals({_address('three')}));
        // The video reached this series; only its old series kept it too.
        expect(cubit.state.addedCount, isZero);
        expect(cubit.state.seriesHoldsEpisodes, isTrue);
      });
    });
  });
}
