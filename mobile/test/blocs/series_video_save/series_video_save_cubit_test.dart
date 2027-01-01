// ABOUTME: Tests for SeriesVideoSaveCubit: the stages it reports, what a retry
// ABOUTME: repeats, and what cancelling stops.

import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart' show VideoEvent;
import 'package:openvine/blocs/series_video_save/series_video_save_cubit.dart';
import 'package:openvine/services/gallery_save_service.dart';
import 'package:openvine/services/series_episode_files.dart';
import 'package:openvine/services/series_video_save_service.dart';

class _MockSeriesVideoSaveService extends Mock
    implements SeriesVideoSaveService {}

class _FakeVideoEvent extends Fake implements VideoEvent {}

void main() {
  group(SeriesVideoSaveCubit, () {
    const path = '/tmp/series_video_1.mp4';

    late _MockSeriesVideoSaveService service;

    setUp(() {
      service = _MockSeriesVideoSaveService();
      when(() => service.cancel(any())).thenAnswer((_) async {});
    });

    SeriesVideoSaveCubit buildCubit({ReadWatermarkText? readWatermarkText}) =>
        SeriesVideoSaveCubit(
          service: service,
          episodes: [_FakeVideoEvent(), _FakeVideoEvent()],
          readWatermarkText: readWatermarkText,
        );

    When<Future<String>> whenJoining() => when(
      () => service.join(
        episodes: any(named: 'episodes'),
        taskId: any(named: 'taskId'),
        watermarkText: any(named: 'watermarkText'),
        onDownloaded: any(named: 'onDownloaded'),
        onJoined: any(named: 'onJoined'),
        isCancelled: any(named: 'isCancelled'),
      ),
    );

    VerificationResult verifyJoined({String? watermarkText}) => verify(
      () => service.join(
        episodes: any(named: 'episodes'),
        taskId: any(named: 'taskId'),
        watermarkText: watermarkText,
        onDownloaded: any(named: 'onDownloaded'),
        onJoined: any(named: 'onJoined'),
        isCancelled: any(named: 'isCancelled'),
      ),
    );

    void stubGallery(List<GallerySaveResult> results) {
      final remaining = [...results];
      when(
        () => service.saveToGallery(any()),
      ).thenAnswer((_) async => remaining.removeAt(0));
    }

    group('start', () {
      blocTest<SeriesVideoSaveCubit, SeriesVideoSaveState>(
        'downloads, joins and saves the episodes',
        build: buildCubit,
        setUp: () {
          whenJoining().thenAnswer((invocation) async {
            final onDownloaded =
                invocation.namedArguments[#onDownloaded] as void Function(int);
            final onJoined =
                invocation.namedArguments[#onJoined] as void Function(double);
            onDownloaded(1);
            onDownloaded(2);
            onJoined(0.5);
            return path;
          });
          stubGallery(const [GallerySaveSuccess()]);
        },
        act: (cubit) => cubit.start(),
        expect: () => const [
          SeriesVideoSaveState(),
          SeriesVideoSaveState(downloadedCount: 1),
          SeriesVideoSaveState(
            status: SeriesVideoSaveStatus.joining,
            downloadedCount: 2,
          ),
          SeriesVideoSaveState(
            status: SeriesVideoSaveStatus.joining,
            downloadedCount: 2,
            joinProgress: 0.5,
          ),
          SeriesVideoSaveState(
            status: SeriesVideoSaveStatus.saving,
            downloadedCount: 2,
            joinProgress: 0.5,
            filePath: path,
          ),
          SeriesVideoSaveState(
            status: SeriesVideoSaveStatus.saved,
            downloadedCount: 2,
            joinProgress: 0.5,
            filePath: path,
          ),
        ],
        verify: (_) {
          verifyJoined().called(1);
          verify(() => service.saveToGallery(path)).called(1);
        },
      );

      blocTest<SeriesVideoSaveCubit, SeriesVideoSaveState>(
        'joins with the watermark it reads',
        build: () => buildCubit(readWatermarkText: () async => '@creator'),
        setUp: () {
          whenJoining().thenAnswer((_) async => path);
          stubGallery(const [GallerySaveSuccess()]);
        },
        act: (cubit) => cubit.start(),
        verify: (_) => verifyJoined(watermarkText: '@creator').called(1),
      );

      blocTest<SeriesVideoSaveCubit, SeriesVideoSaveState>(
        'says so when an episode cannot be downloaded',
        build: buildCubit,
        setUp: () => whenJoining().thenThrow(
          const SeriesEpisodeUnavailableException('episode-id'),
        ),
        act: (cubit) => cubit.start(),
        expect: () => const [
          SeriesVideoSaveState(),
          SeriesVideoSaveState(status: SeriesVideoSaveStatus.downloadFailed),
        ],
        errors: () => [isA<SeriesEpisodeUnavailableException>()],
      );

      blocTest<SeriesVideoSaveCubit, SeriesVideoSaveState>(
        'fails when the episodes cannot be joined',
        build: buildCubit,
        setUp: () => whenJoining().thenThrow(Exception('encoder unavailable')),
        act: (cubit) => cubit.start(),
        expect: () => const [
          SeriesVideoSaveState(),
          SeriesVideoSaveState(status: SeriesVideoSaveStatus.failed),
        ],
        errors: () => [isA<Exception>()],
      );

      for (final (refusal, status) in const [
        (GallerySavePermissionDenied(), SeriesVideoSaveStatus.permissionDenied),
        (GallerySaveFailure('disk full'), SeriesVideoSaveStatus.failed),
      ]) {
        test('ends as ${status.name} when the gallery does not take the '
            'video, and only saves it again on a retry', () async {
          whenJoining().thenAnswer((_) async => path);
          stubGallery([refusal, const GallerySaveSuccess()]);
          final cubit = buildCubit();
          addTearDown(cubit.close);

          await cubit.start();
          expect(cubit.state.status, status);

          await cubit.start();
          expect(cubit.state.status, SeriesVideoSaveStatus.saved);
          verifyJoined().called(1);
          verify(() => service.saveToGallery(path)).called(2);
        });
      }
    });

    group('cancel', () {
      test('stops the render and does not save the video', () async {
        final join = Completer<String>();
        whenJoining().thenAnswer((_) => join.future);
        final cubit = buildCubit();
        addTearDown(cubit.close);
        final started = cubit.start();
        await pumpEventQueue();

        cubit.cancel();
        // Finished before the cancellation reached the renderer.
        join.complete(path);
        await started;

        expect(cubit.state.status, SeriesVideoSaveStatus.cancelled);
        verify(() => service.cancel(any())).called(1);
        verifyNever(() => service.saveToGallery(any()));
      });

      test('leaves a video alone that is on its way to the gallery', () async {
        final save = Completer<GallerySaveResult>();
        whenJoining().thenAnswer((_) async => path);
        when(() => service.saveToGallery(path)).thenAnswer((_) => save.future);
        final cubit = buildCubit();
        addTearDown(cubit.close);
        final started = cubit.start();
        await pumpEventQueue();

        cubit.cancel();
        save.complete(const GallerySaveSuccess());
        await started;

        expect(cubit.state.status, SeriesVideoSaveStatus.saved);
        verifyNever(() => service.cancel(any()));
      });
    });

    test('close stops a render that is still running', () async {
      final join = Completer<String>();
      whenJoining().thenAnswer((_) => join.future);
      final cubit = buildCubit();
      final started = cubit.start();
      await pumpEventQueue();

      await cubit.close();
      join.completeError(const SeriesVideoCancelledException());
      await started;

      verify(() => service.cancel(any())).called(1);
      verifyNever(() => service.saveToGallery(any()));
    });
  });
}
