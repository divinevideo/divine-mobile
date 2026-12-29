import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/private_video/private_video_cubit.dart';
import 'package:openvine/repositories/private_videos_repository.dart';
import 'package:openvine/services/video_event_service.dart';

import '../../helpers/test_pubkeys.dart';

class _MockRepository extends Mock implements PrivateVideosRepository {}

class _MockVideoEventService extends Mock implements VideoEventService {}

void main() {
  group(PrivateVideoCubit, () {
    final entry = PrivateVideo(
      video: VideoEvent(
        id: 'ab' * 32,
        pubkey: testPubkeyFromSeed(1),
        createdAt: 1798000000,
        content: '',
        timestamp: DateTime(2026, 12, 29),
      ),
      hiddenAt: DateTime(2026, 12, 29),
    );
    const unavailable = PrivateVideoException(PrivateVideoFailure.unavailable);
    late _MockRepository repository;
    late _MockVideoEventService videoEventService;

    PrivateVideoCubit build({PrivateVideo? prefetched}) => PrivateVideoCubit(
      repository: repository,
      videoEventService: () => videoEventService,
      dTag: 'clip',
      prefetched: prefetched,
    );

    setUp(() {
      repository = _MockRepository();
      videoEventService = _MockVideoEventService();
    });

    group('load', () {
      blocTest<PrivateVideoCubit, PrivateVideoState>(
        'finds a video opened by its link',
        setUp: () =>
            when(() => repository.find('clip')).thenAnswer((_) async => entry),
        build: build,
        act: (cubit) => cubit.load(),
        skip: 1,
        expect: () => [
          PrivateVideoState(status: PrivateVideoStatus.ready, entry: entry),
        ],
      );

      blocTest<PrivateVideoCubit, PrivateVideoState>(
        'says when the account hides no such video',
        setUp: () =>
            when(() => repository.find('clip')).thenAnswer((_) async => null),
        build: build,
        act: (cubit) => cubit.load(),
        skip: 1,
        expect: () => const [
          PrivateVideoState(status: PrivateVideoStatus.notFound),
        ],
      );

      blocTest<PrivateVideoCubit, PrivateVideoState>(
        'reports a failed lookup',
        setUp: () => when(() => repository.find('clip')).thenThrow(unavailable),
        build: build,
        act: (cubit) => cubit.load(),
        skip: 1,
        expect: () => const [
          PrivateVideoState(status: PrivateVideoStatus.loadFailure),
        ],
        errors: () => [unavailable],
      );

      blocTest<PrivateVideoCubit, PrivateVideoState>(
        'does not look up a video the list handed over',
        build: () => build(prefetched: entry),
        act: (cubit) => cubit.load(),
        expect: () => const <PrivateVideoState>[],
        verify: (_) => verifyNever(() => repository.find(any())),
      );
    });

    group('makePublic', () {
      blocTest<PrivateVideoCubit, PrivateVideoState>(
        'brings the video back into the feeds',
        setUp: () => when(
          () => repository.show(entry.video),
        ).thenAnswer((_) async {}),
        build: () => build(prefetched: entry),
        act: (cubit) => cubit.makePublic(),
        expect: () => [
          PrivateVideoState(
            status: PrivateVideoStatus.publishing,
            entry: entry,
          ),
          PrivateVideoState(status: PrivateVideoStatus.public, entry: entry),
        ],
        verify: (_) =>
            verify(() => videoEventService.restoreRemovedVideo(entry.video)),
      );

      blocTest<PrivateVideoCubit, PrivateVideoState>(
        'keeps the video out of the feeds when it stays hidden',
        setUp: () =>
            when(() => repository.show(entry.video)).thenThrow(unavailable),
        build: () => build(prefetched: entry),
        act: (cubit) => cubit.makePublic(),
        skip: 1,
        expect: () => [
          PrivateVideoState(
            status: PrivateVideoStatus.publishFailure,
            entry: entry,
          ),
        ],
        errors: () => [unavailable],
        verify: (_) => verifyNever(
          () => videoEventService.restoreRemovedVideo(entry.video),
        ),
      );

      blocTest<PrivateVideoCubit, PrivateVideoState>(
        'reports filesLeftOpen when rollback could not close the files',
        setUp: () => when(() => repository.show(entry.video)).thenThrow(
          const PrivateVideoException(PrivateVideoFailure.filesLeftOpen),
        ),
        build: () => build(prefetched: entry),
        act: (cubit) => cubit.makePublic(),
        skip: 1,
        expect: () => [
          PrivateVideoState(
            status: PrivateVideoStatus.filesLeftOpen,
            entry: entry,
          ),
        ],
        errors: () => [isA<PrivateVideoException>()],
      );
    });

    group('lockFiles', () {
      blocTest<PrivateVideoCubit, PrivateVideoState>(
        're-hides post and locks files, returning to ready on success',
        setUp: () => when(
          () => repository.hide(entry.video),
        ).thenAnswer((_) async => HiddenFilesAccess.ownerOnly),
        build: () => build(prefetched: entry),
        act: (cubit) => cubit.lockFiles(),
        expect: () => [
          PrivateVideoState(
            status: PrivateVideoStatus.lockingFiles,
            entry: entry,
          ),
          PrivateVideoState(status: PrivateVideoStatus.ready, entry: entry),
        ],
      );

      blocTest<PrivateVideoCubit, PrivateVideoState>(
        'stays in filesLeftOpen when locking fails again',
        setUp: () => when(
          () => repository.hide(entry.video),
        ).thenAnswer((_) async => HiddenFilesAccess.notSwitched),
        build: () => build(prefetched: entry),
        act: (cubit) => cubit.lockFiles(),
        expect: () => [
          PrivateVideoState(
            status: PrivateVideoStatus.lockingFiles,
            entry: entry,
          ),
          PrivateVideoState(
            status: PrivateVideoStatus.filesLeftOpen,
            entry: entry,
          ),
        ],
      );

      blocTest<PrivateVideoCubit, PrivateVideoState>(
        'stays in filesLeftOpen when re-hiding the post fails',
        setUp: () =>
            when(() => repository.hide(entry.video)).thenThrow(unavailable),
        build: () => build(prefetched: entry),
        act: (cubit) => cubit.lockFiles(),
        expect: () => [
          PrivateVideoState(
            status: PrivateVideoStatus.lockingFiles,
            entry: entry,
          ),
          PrivateVideoState(
            status: PrivateVideoStatus.filesLeftOpen,
            entry: entry,
          ),
        ],
        errors: () => [unavailable],
      );
    });
  });
}
