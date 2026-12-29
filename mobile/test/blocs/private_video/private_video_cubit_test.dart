import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_sdk/event.dart';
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
      when(
        () => repository.hasOpenFiles(entry.video),
      ).thenAnswer((_) async => false);
    });

    group('a video that was never posted', () {
      final unposted = PrivateVideo(
        video: entry.video,
        hiddenAt: entry.hiddenAt,
        unpostedEvent: Event(testPubkeyFromSeed(1), 34236, const [], ''),
      );

      blocTest<PrivateVideoCubit, PrivateVideoState>(
        'is posted without bringing back the event it was kept with',
        setUp: () =>
            when(() => repository.show(unposted)).thenAnswer((_) async {}),
        build: () => build(prefetched: unposted),
        act: (cubit) => cubit.makePublic(),
        expect: () => [
          PrivateVideoState(
            status: PrivateVideoStatus.publishing,
            entry: unposted,
          ),
          PrivateVideoState(status: PrivateVideoStatus.public, entry: unposted),
        ],
        verify: (_) => verifyNever(
          () => videoEventService.restoreRemovedVideo(unposted.video),
        ),
      );

      blocTest<PrivateVideoCubit, PrivateVideoState>(
        'is deleted on the server that keeps it',
        setUp: () => when(
          () => repository.deleteUnposted(unposted),
        ).thenAnswer((_) async => null),
        build: () => build(prefetched: unposted),
        act: (cubit) => cubit.deleteUnposted(),
        expect: () => [
          PrivateVideoState(
            status: PrivateVideoStatus.deleting,
            entry: unposted,
          ),
          PrivateVideoState(
            status: PrivateVideoStatus.deleted,
            entry: unposted,
          ),
        ],
      );

      blocTest<PrivateVideoCubit, PrivateVideoState>(
        'stays when deleting it fails',
        setUp: () => when(() => repository.deleteUnposted(unposted)).thenThrow(
          unavailable,
        ),
        build: () => build(prefetched: unposted),
        act: (cubit) => cubit.deleteUnposted(),
        skip: 1,
        expect: () => [
          PrivateVideoState(
            status: PrivateVideoStatus.deleteFailure,
            entry: unposted,
          ),
        ],
        errors: () => [unavailable],
      );

      blocTest<PrivateVideoCubit, PrivateVideoState>(
        'needs a deletion request when it went out after all',
        setUp: () => when(
          () => repository.deleteUnposted(unposted),
        ).thenAnswer((_) async => entry),
        build: () => build(prefetched: unposted),
        act: (cubit) => cubit.deleteUnposted(),
        skip: 1,
        expect: () => [
          PrivateVideoState(
            status: PrivateVideoStatus.deleteAsPosted,
            entry: entry,
          ),
        ],
      );

      blocTest<PrivateVideoCubit, PrivateVideoState>(
        'says that others may see it when it may have gone out',
        setUp: () {
          when(
            () => repository.hasOpenFiles(entry.video),
          ).thenAnswer((_) async => true);
          when(() => repository.find('clip')).thenAnswer((_) async => unposted);
          when(
            () => repository.mayBePosted(unposted),
          ).thenAnswer((_) async => true);
        },
        build: () => build(prefetched: unposted),
        act: (cubit) => cubit.load(),
        expect: () => [
          PrivateVideoState(
            status: PrivateVideoStatus.notFullyHidden,
            entry: unposted,
          ),
        ],
        verify: (_) => verifyNever(() => repository.hideFiles(entry.video)),
      );

      blocTest<PrivateVideoCubit, PrivateVideoState>(
        'is a hidden post once that post could be hidden',
        setUp: () {
          when(
            () => repository.hideAgain(unposted),
          ).thenAnswer((_) async => HiddenFilesAccess.ownerOnly);
          when(() => repository.find('clip')).thenAnswer((_) async => entry);
        },
        build: () => build(prefetched: unposted),
        act: (cubit) => cubit.lockFiles(),
        skip: 1,
        expect: () => [
          PrivateVideoState(status: PrivateVideoStatus.ready, entry: entry),
        ],
      );

      blocTest<PrivateVideoCubit, PrivateVideoState>(
        'leaves deleting a posted video to its deletion request',
        build: () => build(prefetched: entry),
        act: (cubit) => cubit.deleteUnposted(),
        expect: () => const <PrivateVideoState>[],
      );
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

      void leaveFilesOpen(HiddenFilesAccess afterHiding) {
        when(
          () => repository.hasOpenFiles(entry.video),
        ).thenAnswer((_) async => true);
        when(() => repository.find('clip')).thenAnswer((_) async => entry);
        when(
          () => repository.mayBePosted(entry),
        ).thenAnswer((_) async => false);
        when(
          () => repository.hideFiles(entry.video),
        ).thenAnswer((_) async => afterHiding);
      }

      for (final (access, status) in [
        (HiddenFilesAccess.ownerOnly, PrivateVideoStatus.ready),
        (HiddenFilesAccess.linkStillWorks, PrivateVideoStatus.ready),
        (HiddenFilesAccess.notSwitched, PrivateVideoStatus.notFullyHidden),
      ]) {
        blocTest<PrivateVideoCubit, PrivateVideoState>(
          'closes files an interrupted change left open, then ${status.name} '
          'after ${access.name}',
          setUp: () => leaveFilesOpen(access),
          build: () => build(prefetched: entry),
          act: (cubit) => cubit.load(),
          expect: () => [
            PrivateVideoState(
              status: PrivateVideoStatus.lockingFiles,
              entry: entry,
            ),
            PrivateVideoState(status: status, entry: entry),
          ],
        );
      }

      blocTest<PrivateVideoCubit, PrivateVideoState>(
        'leaves the files of a video that was made public elsewhere',
        setUp: () {
          leaveFilesOpen(HiddenFilesAccess.ownerOnly);
          when(() => repository.find('clip')).thenAnswer((_) async => null);
        },
        build: () => build(prefetched: entry),
        act: (cubit) => cubit.load(),
        expect: () => const [
          PrivateVideoState(status: PrivateVideoStatus.notFound),
        ],
        verify: (_) => verifyNever(() => repository.hideFiles(entry.video)),
      );

      blocTest<PrivateVideoCubit, PrivateVideoState>(
        'closes no file while the video is being made public',
        setUp: () {
          leaveFilesOpen(HiddenFilesAccess.ownerOnly);
          when(() => repository.show(entry)).thenAnswer((_) async {});
        },
        build: () => build(prefetched: entry),
        act: (cubit) => Future.wait([cubit.load(), cubit.makePublic()]),
        verify: (_) => verifyNever(() => repository.hideFiles(entry.video)),
      );
    });

    group('makePublic', () {
      blocTest<PrivateVideoCubit, PrivateVideoState>(
        'brings the video back into the feeds',
        setUp: () => when(
          () => repository.show(entry),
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
        setUp: () => when(() => repository.show(entry)).thenThrow(unavailable),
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
        'reports notFullyHidden when rollback could not close the files',
        setUp: () => when(() => repository.show(entry)).thenThrow(
          const PrivateVideoException(PrivateVideoFailure.notFullyHidden),
        ),
        build: () => build(prefetched: entry),
        act: (cubit) => cubit.makePublic(),
        skip: 1,
        expect: () => [
          PrivateVideoState(
            status: PrivateVideoStatus.notFullyHidden,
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
          () => repository.hideAgain(entry),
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
        'stays in notFullyHidden when locking fails again',
        setUp: () => when(
          () => repository.hideAgain(entry),
        ).thenAnswer((_) async => HiddenFilesAccess.notSwitched),
        build: () => build(prefetched: entry),
        act: (cubit) => cubit.lockFiles(),
        expect: () => [
          PrivateVideoState(
            status: PrivateVideoStatus.lockingFiles,
            entry: entry,
          ),
          PrivateVideoState(
            status: PrivateVideoStatus.notFullyHidden,
            entry: entry,
          ),
        ],
      );

      blocTest<PrivateVideoCubit, PrivateVideoState>(
        'stays in notFullyHidden when re-hiding the post fails',
        setUp: () =>
            when(() => repository.hideAgain(entry)).thenThrow(unavailable),
        build: () => build(prefetched: entry),
        act: (cubit) => cubit.lockFiles(),
        expect: () => [
          PrivateVideoState(
            status: PrivateVideoStatus.lockingFiles,
            entry: entry,
          ),
          PrivateVideoState(
            status: PrivateVideoStatus.notFullyHidden,
            entry: entry,
          ),
        ],
        errors: () => [unavailable],
      );
    });
  });
}
