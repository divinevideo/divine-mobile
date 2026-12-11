// ABOUTME: Unit tests for InstagramStoryShareCubit: the stages it reports,
// ABOUTME: what it hands to Instagram, and what dismissing the sheet cancels.

import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart' show VideoEvent;
import 'package:openvine/blocs/instagram_story_share/instagram_story_share_cubit.dart';
import 'package:openvine/services/instagram_story_share_service.dart';
import 'package:openvine/services/watermark_download_service.dart';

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
        cubit.state,
        equals(
          const InstagramStoryShareState(),
        ),
      );
      expect(cubit.state.isInProgress, isTrue);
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
          expect(cubit.state.isInProgress, isFalse);
          verify(
            () => watermarkDownloadService.renderWatermarkedCopy(
              video: any(named: 'video'),
              watermarkText: '@user',
              onProgress: any(named: 'onProgress'),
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
          isA<InstagramStoryShareException>().having(
            (e) => e.failure,
            'failure',
            InstagramStoryShareFailure.launchFailed,
          ),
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
          ),
        ).called(1);
        verifyNever(() => instagramStoryShareService.shareVideo(any()));
      });
    });
  });
}
