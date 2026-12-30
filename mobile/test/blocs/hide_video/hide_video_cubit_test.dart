import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/hide_video/hide_video_cubit.dart';
import 'package:openvine/repositories/private_videos_repository.dart';
import 'package:openvine/services/video_event_service.dart';

import '../../helpers/test_pubkeys.dart';

class _MockRepository extends Mock implements PrivateVideosRepository {}

class _MockVideoEventService extends Mock implements VideoEventService {}

void main() {
  group(HideVideoCubit, () {
    final video = VideoEvent(
      id: 'ab' * 32,
      pubkey: testPubkeyFromSeed(1),
      createdAt: 1798000000,
      content: '',
      timestamp: DateTime(2026, 12, 29),
    );
    late _MockRepository repository;
    late _MockVideoEventService videoEventService;

    HideVideoCubit build() => HideVideoCubit(
      repository: repository,
      videoEventService: () => videoEventService,
    );

    setUp(() {
      repository = _MockRepository();
      videoEventService = _MockVideoEventService();
    });

    blocTest<HideVideoCubit, HideVideoState>(
      'takes the video out of the feeds once it is hidden',
      setUp: () => when(
        () => repository.hide(video),
      ).thenAnswer((_) async => HiddenFilesAccess.ownerOnly),
      build: build,
      act: (cubit) => cubit.hide(video),
      expect: () => const [
        HideVideoState(status: HideVideoStatus.hiding),
        HideVideoState(
          status: HideVideoStatus.hidden,
          filesAccess: HiddenFilesAccess.ownerOnly,
        ),
      ],
      verify: (_) =>
          verify(() => videoEventService.removeVideoEventCompletely(video)),
    );

    blocTest<HideVideoCubit, HideVideoState>(
      'keeps the video in the feeds when it stays public',
      setUp: () => when(() => repository.hide(video)).thenThrow(
        const PrivateVideoException(PrivateVideoFailure.limitReached),
      ),
      build: build,
      act: (cubit) => cubit.hide(video),
      expect: () => const [
        HideVideoState(status: HideVideoStatus.hiding),
        HideVideoState(
          status: HideVideoStatus.failure,
          failure: PrivateVideoFailure.limitReached,
        ),
      ],
      errors: () => [isA<PrivateVideoException>()],
      verify: (_) => verifyNever(
        () => videoEventService.removeVideoEventCompletely(video),
      ),
    );

    blocTest<HideVideoCubit, HideVideoState>(
      'retryHideFiles locks files without re-hiding the post',
      setUp: () => when(
        () => repository.hideFiles(video),
      ).thenAnswer((_) async => HiddenFilesAccess.ownerOnly),
      build: build,
      act: (cubit) => cubit.retryHideFiles(video),
      expect: () => const [
        HideVideoState(status: HideVideoStatus.hiding),
        HideVideoState(
          status: HideVideoStatus.hidden,
          filesAccess: HiddenFilesAccess.ownerOnly,
        ),
      ],
      verify: (_) {
        verify(() => repository.hideFiles(video)).called(1);
        verifyNever(() => repository.hide(video));
        verifyNever(
          () => videoEventService.removeVideoEventCompletely(video),
        );
      },
    );
  });
}
