// ABOUTME: Tests for SeriesVideoEditCubit: the stages it reports, the draft it
// ABOUTME: hands over, and what cancelling stops or takes back.

import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart' show VideoEvent;
import 'package:openvine/blocs/series_video_edit/series_video_edit_cubit.dart';
import 'package:openvine/services/series_episode_files.dart';
import 'package:openvine/services/series_video_edit_service.dart';

class _MockSeriesVideoEditService extends Mock
    implements SeriesVideoEditService {}

class _FakeVideoEvent extends Fake implements VideoEvent {}

void main() {
  group(SeriesVideoEditCubit, () {
    late _MockSeriesVideoEditService service;

    setUp(() {
      service = _MockSeriesVideoEditService();
      when(() => service.cancel(any())).thenAnswer((_) async {});
      when(() => service.discardIfUntouched(any())).thenAnswer((_) async {});
    });

    SeriesVideoEditCubit buildCubit() => SeriesVideoEditCubit(
      service: service,
      episodes: [_FakeVideoEvent(), _FakeVideoEvent()],
      title: 'Road trip',
      readWatermarkText: () async => 'creator',
    );

    When<Future<String>> whenCreating() => when(
      () => service.createDraft(
        episodes: any(named: 'episodes'),
        title: any(named: 'title'),
        watermarkText: any(named: 'watermarkText'),
        taskId: any(named: 'taskId'),
        onDownloaded: any(named: 'onDownloaded'),
        onPrepared: any(named: 'onPrepared'),
        isCancelled: any(named: 'isCancelled'),
      ),
    );

    group('start', () {
      blocTest<SeriesVideoEditCubit, SeriesVideoEditState>(
        'downloads and prepares the episodes, then hands over the draft',
        build: buildCubit,
        setUp: () => whenCreating().thenAnswer((invocation) async {
          final onDownloaded =
              invocation.namedArguments[#onDownloaded] as void Function(int);
          final onPrepared =
              invocation.namedArguments[#onPrepared] as void Function(int);
          onDownloaded(1);
          onDownloaded(2);
          onPrepared(1);
          return 'draft_1';
        }),
        act: (cubit) => cubit.start(),
        expect: () => const [
          SeriesVideoEditState(),
          SeriesVideoEditState(downloadedCount: 1),
          SeriesVideoEditState(
            status: SeriesVideoEditStatus.preparing,
            downloadedCount: 2,
          ),
          SeriesVideoEditState(
            status: SeriesVideoEditStatus.preparing,
            downloadedCount: 2,
            preparedCount: 1,
          ),
          SeriesVideoEditState(
            status: SeriesVideoEditStatus.ready,
            downloadedCount: 2,
            preparedCount: 1,
            draftId: 'draft_1',
          ),
        ],
        verify: (_) => verify(
          () => service.createDraft(
            episodes: any(named: 'episodes'),
            title: 'Road trip',
            watermarkText: 'creator',
            taskId: any(named: 'taskId'),
            onDownloaded: any(named: 'onDownloaded'),
            onPrepared: any(named: 'onPrepared'),
            isCancelled: any(named: 'isCancelled'),
          ),
        ).called(1),
      );

      for (final (error, status) in <(Object, SeriesVideoEditStatus)>[
        (
          const SeriesEpisodeUnavailableException('id'),
          SeriesVideoEditStatus.downloadFailed,
        ),
        (Exception('disk full'), SeriesVideoEditStatus.failed),
      ]) {
        blocTest<SeriesVideoEditCubit, SeriesVideoEditState>(
          'ends as ${status.name} after a ${error.runtimeType}, and a retry '
          'starts over',
          build: buildCubit,
          setUp: () {
            var tries = 0;
            whenCreating().thenAnswer(
              (_) async => tries++ == 0 ? throw error : 'draft_1',
            );
          },
          act: (cubit) async {
            await cubit.start();
            await cubit.start();
          },
          expect: () => [
            const SeriesVideoEditState(),
            SeriesVideoEditState(status: status),
            const SeriesVideoEditState(),
            const SeriesVideoEditState(
              status: SeriesVideoEditStatus.ready,
              draftId: 'draft_1',
            ),
          ],
          errors: () => [error],
        );
      }
    });

    group('cancel', () {
      test(
        'stops the work, and discards a draft that was saved anyway',
        () async {
          final created = Completer<String>();
          late bool Function() isCancelled;
          whenCreating().thenAnswer((invocation) {
            isCancelled =
                invocation.namedArguments[#isCancelled] as bool Function();
            return created.future;
          });
          final cubit = buildCubit();
          addTearDown(cubit.close);
          final running = cubit.start();
          await pumpEventQueue();
          expect(isCancelled(), isFalse);

          cubit.cancel();

          expect(isCancelled(), isTrue);
          verify(() => service.cancel(any())).called(1);
          created.complete('draft_1');
          await running;
          expect(cubit.state.status, SeriesVideoEditStatus.cancelled);
          verify(() => service.discardIfUntouched('draft_1')).called(1);
        },
      );

      test('leaves a finished draft alone', () async {
        whenCreating().thenAnswer((_) async => 'draft_1');
        final cubit = buildCubit();
        addTearDown(cubit.close);
        await cubit.start();

        cubit.cancel();

        expect(cubit.state.status, SeriesVideoEditStatus.ready);
        verifyNever(() => service.cancel(any()));
        verifyNever(() => service.discardIfUntouched(any()));
      });
    });

    group('close', () {
      test('stops the work of a sheet that went away', () async {
        final created = Completer<String>();
        whenCreating().thenAnswer((_) => created.future);
        final cubit = buildCubit();
        final running = cubit.start();
        await pumpEventQueue();

        await cubit.close();
        created.complete('draft_1');
        await running;

        verify(() => service.cancel(any())).called(1);
        verify(() => service.discardIfUntouched('draft_1')).called(1);
      });
    });
  });
}
