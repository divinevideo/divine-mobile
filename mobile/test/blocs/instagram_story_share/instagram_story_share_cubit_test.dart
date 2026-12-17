// ABOUTME: Unit tests for InstagramStoryShareCubit: the stages it reports,
// ABOUTME: what it hands to Instagram, and what cancelling stops.

import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart' show VideoEvent;
import 'package:openvine/blocs/instagram_story_share/instagram_story_share_cubit.dart';
import 'package:openvine/services/instagram_story_share_service.dart';
import 'package:openvine/services/watermark_download_service.dart';
import 'package:unified_logger/unified_logger.dart';

class _MockWatermarkDownloadService extends Mock
    implements WatermarkDownloadService {}

class _MockInstagramStoryShareService extends Mock
    implements InstagramStoryShareService {}

class _FakeVideoEvent extends Fake implements VideoEvent {}

void main() {
  group(InstagramStoryShareCubit, () {
    late _MockWatermarkDownloadService watermarkDownloadService;
    late _MockInstagramStoryShareService instagramStoryShareService;

    setUpAll(() {
      registerFallbackValue(_FakeVideoEvent());
    });

    setUp(() {
      watermarkDownloadService = _MockWatermarkDownloadService();
      instagramStoryShareService = _MockInstagramStoryShareService();
      when(
        () => watermarkDownloadService.cancelWatermarkedCopy(any()),
      ).thenAnswer((_) async {});
    });

    InstagramStoryShareCubit buildCubit() => InstagramStoryShareCubit(
      watermarkDownloadService: watermarkDownloadService,
      instagramStoryShareService: instagramStoryShareService,
      video: _FakeVideoEvent(),
      watermarkText: '@user',
    );

    void stubRender(
      Future<WatermarkDownloadResult> Function() result, {
      bool reportWatermarking = true,
    }) {
      when(
        () => watermarkDownloadService.renderWatermarkedCopy(
          video: any(named: 'video'),
          watermarkText: any(named: 'watermarkText'),
          onProgress: any(named: 'onProgress'),
          isCancelled: any(named: 'isCancelled'),
        ),
      ).thenAnswer((invocation) {
        final onProgress =
            invocation.namedArguments[#onProgress]
                as ValueChanged<WatermarkDownloadStage>;
        onProgress(WatermarkDownloadStage.downloading);
        if (reportWatermarking) {
          onProgress(WatermarkDownloadStage.watermarking);
        }
        return result();
      });
    }

    test('starts at downloading', () {
      final cubit = buildCubit();
      addTearDown(cubit.close);

      expect(
        cubit.state.status,
        equals(InstagramStoryShareStatus.downloading),
      );
    });

    group('start', () {
      blocTest<InstagramStoryShareCubit, InstagramStoryShareState>(
        'hands the watermarked copy to Instagram and reports each stage',
        build: buildCubit,
        setUp: () {
          stubRender(
            () async => const WatermarkDownloadSuccess('/tmp/watermarked.mp4'),
          );
          when(
            () => instagramStoryShareService.shareVideo(any()),
          ).thenAnswer((_) async {});
        },
        act: (cubit) => cubit.start(),
        expect: () => const [
          InstagramStoryShareState(
            status: InstagramStoryShareStatus.watermarking,
          ),
          InstagramStoryShareState(status: InstagramStoryShareStatus.opening),
          InstagramStoryShareState(status: InstagramStoryShareStatus.opened),
        ],
        verify: (cubit) {
          verify(
            () => watermarkDownloadService.renderWatermarkedCopy(
              video: any(named: 'video'),
              watermarkText: '@user',
              onProgress: any(named: 'onProgress'),
              isCancelled: any(named: 'isCancelled'),
            ),
          ).called(1);
          verify(
            () => instagramStoryShareService.shareVideo('/tmp/watermarked.mp4'),
          ).called(1);
        },
      );

      blocTest<InstagramStoryShareCubit, InstagramStoryShareState>(
        'emits failure and leaves Instagram shut when the copy cannot be '
        'rendered',
        build: buildCubit,
        setUp: () => stubRender(
          () async => const WatermarkDownloadFailure('render failed'),
          reportWatermarking: false,
        ),
        act: (cubit) => cubit.start(),
        expect: () => const [
          InstagramStoryShareState(status: InstagramStoryShareStatus.failure),
        ],
        verify: (_) {
          verifyNever(() => instagramStoryShareService.shareVideo(any()));
        },
      );

      test('logs why the copy could not be prepared', () async {
        await LogCaptureService().clearAllLogs();
        addTearDown(LogCaptureService().clearAllLogs);
        stubRender(
          () async => const WatermarkDownloadFailure('render failed'),
          reportWatermarking: false,
        );
        final cubit = buildCubit();
        addTearDown(cubit.close);

        await cubit.start();

        expect(cubit.state.status, equals(InstagramStoryShareStatus.failure));
        expect(
          LogCaptureService().getRecentLogs().map((entry) => entry.message),
          contains(contains('render failed')),
        );
      });

      blocTest<InstagramStoryShareCubit, InstagramStoryShareState>(
        'emits failure and reports the error when Instagram does not open',
        build: buildCubit,
        setUp: () {
          stubRender(
            () async => const WatermarkDownloadSuccess('/tmp/watermarked.mp4'),
          );
          when(() => instagramStoryShareService.shareVideo(any())).thenThrow(
            const InstagramStoryShareException(
              InstagramStoryShareFailure.launchFailed,
              code: 'LAUNCH_FAILED',
              message: 'Instagram did not open',
            ),
          );
        },
        act: (cubit) => cubit.start(),
        expect: () => const [
          InstagramStoryShareState(
            status: InstagramStoryShareStatus.watermarking,
          ),
          InstagramStoryShareState(status: InstagramStoryShareStatus.opening),
          InstagramStoryShareState(status: InstagramStoryShareStatus.failure),
        ],
        errors: () => [
          isA<InstagramStoryShareException>()
              .having(
                (e) => e.failure,
                'failure',
                InstagramStoryShareFailure.launchFailed,
              )
              .having((e) => e.code, 'code', 'LAUNCH_FAILED')
              .having((e) => e.message, 'message', 'Instagram did not open'),
        ],
      );

      test('does not open Instagram when closed while the copy is '
          'rendering', () async {
        final render = Completer<WatermarkDownloadResult>();
        stubRender(() => render.future);
        when(
          () => instagramStoryShareService.shareVideo(any()),
        ).thenAnswer((_) async {});
        final cubit = buildCubit();

        final started = cubit.start();
        await cubit.close();
        render.complete(const WatermarkDownloadSuccess('/tmp/watermarked.mp4'));
        await started;

        // The render itself ran, so the silence below is the cubit's doing.
        verify(
          () => watermarkDownloadService.renderWatermarkedCopy(
            video: any(named: 'video'),
            watermarkText: any(named: 'watermarkText'),
            onProgress: any(named: 'onProgress'),
            isCancelled: any(named: 'isCancelled'),
          ),
        ).called(1);
        verifyNever(() => instagramStoryShareService.shareVideo(any()));
      });

      test(
        'stops the render when closed while the copy is rendering',
        () async {
          final render = Completer<WatermarkDownloadResult>();
          stubRender(() => render.future);
          final cubit = buildCubit();

          final started = cubit.start();
          await cubit.close();

          verify(
            () => watermarkDownloadService.cancelWatermarkedCopy(any()),
          ).called(1);
          render.complete(const WatermarkDownloadFailure('render cancelled'));
          await started;
        },
      );

      test('keeps a render that has not started from starting once '
          'closed', () async {
        final render = Completer<WatermarkDownloadResult>();
        late bool Function() isCancelled;
        when(
          () => watermarkDownloadService.renderWatermarkedCopy(
            video: any(named: 'video'),
            watermarkText: any(named: 'watermarkText'),
            onProgress: any(named: 'onProgress'),
            isCancelled: any(named: 'isCancelled'),
          ),
        ).thenAnswer((invocation) {
          isCancelled =
              invocation.namedArguments[#isCancelled] as bool Function();
          return render.future;
        });
        final cubit = buildCubit();

        final started = cubit.start();
        expect(isCancelled(), isFalse);
        // Closing leaves the status as it was, so only `isClosed` answers.
        await cubit.close();

        expect(isCancelled(), isTrue);
        render.complete(
          const WatermarkDownloadFailure('Cancelled before rendering'),
        );
        await started;
      });
    });

    group('cancel', () {
      const watermarked = WatermarkDownloadSuccess('/tmp/watermarked.mp4');

      void verifyRenderRan() {
        verify(
          () => watermarkDownloadService.renderWatermarkedCopy(
            video: any(named: 'video'),
            watermarkText: any(named: 'watermarkText'),
            onProgress: any(named: 'onProgress'),
            isCancelled: any(named: 'isCancelled'),
          ),
        ).called(1);
      }

      test('leaves Instagram shut when the copy is ready only after the '
          'share was cancelled', () async {
        final render = Completer<WatermarkDownloadResult>();
        stubRender(() => render.future);
        when(
          () => instagramStoryShareService.shareVideo(any()),
        ).thenAnswer((_) async {});
        final cubit = buildCubit();
        addTearDown(cubit.close);

        final started = cubit.start();
        cubit.cancel();
        render.complete(watermarked);
        await started;

        // The render itself ran, so the silence below is the cancel's doing.
        verifyRenderRan();
        verifyNever(() => instagramStoryShareService.shareVideo(any()));
        expect(
          cubit.state.status,
          equals(InstagramStoryShareStatus.cancelled),
        );
      });

      test('stops the render, before it starts and while it runs', () async {
        final render = Completer<WatermarkDownloadResult>();
        late bool Function() isCancelled;
        when(
          () => watermarkDownloadService.renderWatermarkedCopy(
            video: any(named: 'video'),
            watermarkText: any(named: 'watermarkText'),
            onProgress: any(named: 'onProgress'),
            isCancelled: any(named: 'isCancelled'),
          ),
        ).thenAnswer((invocation) {
          isCancelled =
              invocation.namedArguments[#isCancelled] as bool Function();
          return render.future;
        });
        final cubit = buildCubit();
        addTearDown(cubit.close);

        final started = cubit.start();
        expect(isCancelled(), isFalse);
        cubit.cancel();

        expect(isCancelled(), isTrue);
        verify(
          () => watermarkDownloadService.cancelWatermarkedCopy(any()),
        ).called(1);
        render.complete(const WatermarkDownloadFailure('render cancelled'));
        await started;
      });

      test('stays cancelled when the render then fails', () async {
        final render = Completer<WatermarkDownloadResult>();
        stubRender(() => render.future);
        final cubit = buildCubit();
        addTearDown(cubit.close);

        final started = cubit.start();
        cubit.cancel();
        render.complete(const WatermarkDownloadFailure('render failed'));
        await started;

        verifyRenderRan();
        expect(
          cubit.state.status,
          equals(InstagramStoryShareStatus.cancelled),
        );
      });

      test('stays cancelled when the render reports its watermark stage '
          'afterwards', () async {
        final render = Completer<WatermarkDownloadResult>();
        late ValueChanged<WatermarkDownloadStage> reportStage;
        when(
          () => watermarkDownloadService.renderWatermarkedCopy(
            video: any(named: 'video'),
            watermarkText: any(named: 'watermarkText'),
            onProgress: any(named: 'onProgress'),
            isCancelled: any(named: 'isCancelled'),
          ),
        ).thenAnswer((invocation) {
          reportStage =
              invocation.namedArguments[#onProgress]
                  as ValueChanged<WatermarkDownloadStage>;
          return render.future;
        });
        final cubit = buildCubit();
        addTearDown(cubit.close);

        final started = cubit.start();
        cubit.cancel();
        reportStage(WatermarkDownloadStage.watermarking);

        expect(
          cubit.state.status,
          equals(InstagramStoryShareStatus.cancelled),
        );
        render.complete(watermarked);
        await started;
      });

      test('does nothing once the video is on its way to Instagram', () async {
        final handoff = Completer<void>();
        stubRender(() async => watermarked);
        when(
          () => instagramStoryShareService.shareVideo(any()),
        ).thenAnswer((_) => handoff.future);
        final cubit = buildCubit();
        addTearDown(cubit.close);

        final started = cubit.start();
        await pumpEventQueue();
        expect(cubit.state.status, equals(InstagramStoryShareStatus.opening));
        cubit.cancel();

        expect(cubit.state.status, equals(InstagramStoryShareStatus.opening));
        handoff.complete();
        await started;
        expect(cubit.state.status, equals(InstagramStoryShareStatus.opened));
      });

      test('leaves the render alone once the video is on its way to '
          'Instagram', () async {
        stubRender(() async => watermarked);
        when(
          () => instagramStoryShareService.shareVideo(any()),
        ).thenAnswer((_) async {});
        final cubit = buildCubit();

        await cubit.start();
        expect(cubit.state.status, equals(InstagramStoryShareStatus.opened));
        cubit.cancel();
        await cubit.close();

        verifyNever(
          () => watermarkDownloadService.cancelWatermarkedCopy(any()),
        );
      });

      blocTest<InstagramStoryShareCubit, InstagramStoryShareState>(
        'does nothing after the share has failed',
        build: buildCubit,
        setUp: () => stubRender(
          () async => const WatermarkDownloadFailure('render failed'),
          reportWatermarking: false,
        ),
        act: (cubit) async {
          await cubit.start();
          cubit.cancel();
        },
        expect: () => const [
          InstagramStoryShareState(status: InstagramStoryShareStatus.failure),
        ],
      );
    });
  });
}
