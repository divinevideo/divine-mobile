// ABOUTME: Tests for VideoSaveCubit: the status it reads from the bookmarks
// ABOUTME: repository, updates from other surfaces, and the toggle outcomes.

import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:bookmarks_repository/bookmarks_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/video_save/video_save_cubit.dart';
import 'package:openvine/observability/reportable_error.dart';

import '../../helpers/test_pubkeys.dart';

class _MockBookmarksRepository extends Mock implements BookmarksRepository {}

void main() {
  group(VideoSaveCubit, () {
    late _MockBookmarksRepository repository;
    late StreamController<List<BookmarkItem>> bookmarksChanges;
    late VideoEvent video;

    setUp(() {
      repository = _MockBookmarksRepository();
      bookmarksChanges = StreamController<List<BookmarkItem>>.broadcast();
      video = VideoEvent(
        id: 'a' * 64,
        pubkey: testPubkeyFromSeed(1),
        createdAt: 1757385263,
        content: 'Test video',
        timestamp: DateTime.fromMillisecondsSinceEpoch(1757385263 * 1000),
      );
      when(
        () => repository.watchGlobalBookmarks(),
      ).thenAnswer((_) => bookmarksChanges.stream);
      when(() => repository.hasUnreadablePrivateItems).thenReturn(false);
      when(
        () => repository.isVideoBookmarkedGlobally(
          any(),
          addressableId: any(named: 'addressableId'),
        ),
      ).thenReturn(false);
    });

    tearDown(() => bookmarksChanges.close());

    void stubBookmarked(bool bookmarked) {
      when(
        () => repository.isVideoBookmarkedGlobally(
          any(),
          addressableId: any(named: 'addressableId'),
        ),
      ).thenReturn(bookmarked);
    }

    VideoSaveCubit buildCubit({BookmarksRepository? bookmarksRepository}) =>
        VideoSaveCubit(
          video: video,
          bookmarksRepository: bookmarksRepository ?? repository,
        );

    group('initial status', () {
      test('is saved when the repository holds the video', () {
        stubBookmarked(true);
        final cubit = buildCubit();
        addTearDown(cubit.close);

        expect(cubit.state.status, equals(VideoSaveStatus.saved));
      });

      test('is notSaved when the repository does not hold the video', () {
        final cubit = buildCubit();
        addTearDown(cubit.close);

        expect(cubit.state.status, equals(VideoSaveStatus.notSaved));
      });

      test('is unknown while private items are unreadable', () {
        stubBookmarked(true);
        when(() => repository.hasUnreadablePrivateItems).thenReturn(true);
        final cubit = buildCubit();
        addTearDown(cubit.close);

        expect(cubit.state.status, equals(VideoSaveStatus.unknown));
      });

      test('is unknown without a repository', () {
        final cubit = VideoSaveCubit(video: video);
        addTearDown(cubit.close);

        expect(cubit.state.status, equals(VideoSaveStatus.unknown));
      });
    });

    group('bookmark changes', () {
      blocTest<VideoSaveCubit, VideoSaveState>(
        'follows a save made on another surface',
        build: buildCubit,
        act: (_) async {
          stubBookmarked(true);
          bookmarksChanges.add(const []);
          await pumpEventQueue();
        },
        expect: () => const [VideoSaveState(status: VideoSaveStatus.saved)],
      );
    });

    group('setSaved', () {
      blocTest<VideoSaveCubit, VideoSaveState>(
        'saves the video and reports the addition',
        setUp: () {
          when(
            () => repository.setVideoBookmarkedGlobally(
              any(),
              bookmarked: any(named: 'bookmarked'),
              addressableId: any(named: 'addressableId'),
            ),
          ).thenAnswer((_) async {
            stubBookmarked(true);
            return const BookmarkToggleResult(
              succeeded: true,
              wasBookmarked: false,
              isBookmarked: true,
            );
          });
        },
        build: buildCubit,
        act: (cubit) => cubit.setSaved(true),
        expect: () => [
          const VideoSaveState(
            status: VideoSaveStatus.notSaved,
            isSaving: true,
          ),
          isA<VideoSaveState>()
              .having((s) => s.status, 'status', VideoSaveStatus.saved)
              .having((s) => s.isSaving, 'isSaving', isFalse)
              .having((s) => s.result?.succeeded, 'succeeded', isTrue)
              .having((s) => s.result?.removed, 'removed', isFalse),
        ],
        verify: (_) {
          verify(
            () => repository.setVideoBookmarkedGlobally(
              video.id,
              bookmarked: true,
              addressableId: video.addressableId,
            ),
          ).called(1);
        },
      );

      blocTest<VideoSaveCubit, VideoSaveState>(
        'removes a saved video and reports the removal',
        setUp: () {
          stubBookmarked(true);
          when(
            () => repository.setVideoBookmarkedGlobally(
              any(),
              bookmarked: any(named: 'bookmarked'),
              addressableId: any(named: 'addressableId'),
            ),
          ).thenAnswer((_) async {
            stubBookmarked(false);
            return const BookmarkToggleResult(
              succeeded: true,
              wasBookmarked: true,
              isBookmarked: false,
            );
          });
        },
        build: buildCubit,
        act: (cubit) => cubit.setSaved(false),
        skip: 1,
        expect: () => [
          isA<VideoSaveState>()
              .having((s) => s.status, 'status', VideoSaveStatus.notSaved)
              .having((s) => s.result?.removed, 'removed', isTrue),
        ],
      );

      blocTest<VideoSaveCubit, VideoSaveState>(
        'keeps the cached status when reconciliation times out',
        setUp: () {
          when(
            () => repository.setVideoBookmarkedGlobally(
              any(),
              bookmarked: any(named: 'bookmarked'),
              addressableId: any(named: 'addressableId'),
            ),
          ).thenAnswer(
            (_) async => const BookmarkToggleResult(
              succeeded: false,
              wasBookmarked: false,
              isBookmarked: false,
              failure: BookmarkToggleFailure.timedOut,
            ),
          );
        },
        build: buildCubit,
        act: (cubit) => cubit.setSaved(true),
        skip: 1,
        expect: () => [
          isA<VideoSaveState>()
              .having((s) => s.status, 'status', VideoSaveStatus.notSaved)
              .having((s) => s.result?.succeeded, 'succeeded', isFalse)
              .having(
                (s) => s.result?.failure,
                'failure',
                BookmarkToggleFailure.timedOut,
              ),
        ],
      );

      blocTest<VideoSaveCubit, VideoSaveState>(
        'reflects a locked private list discovered during reconciliation',
        setUp: () {
          stubBookmarked(true);
          when(
            () => repository.setVideoBookmarkedGlobally(
              any(),
              bookmarked: any(named: 'bookmarked'),
              addressableId: any(named: 'addressableId'),
            ),
          ).thenAnswer((_) async {
            when(() => repository.hasUnreadablePrivateItems).thenReturn(true);
            bookmarksChanges.add([BookmarkItem(type: 'e', id: video.id)]);
            await pumpEventQueue();
            return const BookmarkToggleResult(
              succeeded: false,
              wasBookmarked: true,
              isBookmarked: true,
              failure: BookmarkToggleFailure.privateItemsUnreadable,
            );
          });
        },
        build: buildCubit,
        act: (cubit) => cubit.setSaved(false),
        expect: () => [
          const VideoSaveState(
            status: VideoSaveStatus.saved,
            isSaving: true,
          ),
          isA<VideoSaveState>()
              .having((s) => s.status, 'status', VideoSaveStatus.unknown)
              .having((s) => s.isSaving, 'isSaving', isFalse)
              .having((s) => s.result?.succeeded, 'succeeded', isFalse)
              .having(
                (s) => s.result?.failure,
                'failure',
                BookmarkToggleFailure.privateItemsUnreadable,
              ),
        ],
      );

      blocTest<VideoSaveCubit, VideoSaveState>(
        'reports a failure when the bookmark operation throws',
        setUp: () {
          stubBookmarked(true);
          when(
            () => repository.setVideoBookmarkedGlobally(
              any(),
              bookmarked: any(named: 'bookmarked'),
              addressableId: any(named: 'addressableId'),
            ),
          ).thenThrow(StateError('boom'));
        },
        build: buildCubit,
        act: (cubit) => cubit.setSaved(false),
        skip: 1,
        expect: () => [
          isA<VideoSaveState>()
              .having((s) => s.status, 'status', VideoSaveStatus.saved)
              .having((s) => s.isSaving, 'isSaving', isFalse)
              .having((s) => s.result?.succeeded, 'succeeded', isFalse)
              .having(
                (s) => s.result?.wasBookmarkedBeforeToggle,
                'wasBookmarkedBeforeToggle',
                isTrue,
              ),
        ],
        errors: () => [
          isA<Reportable<Object>>().having(
            (r) => r.unwrap(),
            'unwrap',
            isA<StateError>(),
          ),
        ],
      );

      blocTest<VideoSaveCubit, VideoSaveState>(
        'reports a failure without a repository',
        build: () => VideoSaveCubit(video: video),
        act: (cubit) => cubit.setSaved(true),
        expect: () => [
          isA<VideoSaveState>()
              .having((s) => s.isSaving, 'isSaving', isFalse)
              .having((s) => s.result?.succeeded, 'succeeded', isFalse),
        ],
      );

      blocTest<VideoSaveCubit, VideoSaveState>(
        'ignores a second tap while a bookmark update runs',
        setUp: () {
          final pending = Completer<BookmarkToggleResult>();
          when(
            () => repository.setVideoBookmarkedGlobally(
              any(),
              bookmarked: any(named: 'bookmarked'),
              addressableId: any(named: 'addressableId'),
            ),
          ).thenAnswer((_) => pending.future);
        },
        build: buildCubit,
        act: (cubit) async {
          unawaited(cubit.setSaved(true));
          await cubit.setSaved(true);
        },
        expect: () => const [
          VideoSaveState(status: VideoSaveStatus.notSaved, isSaving: true),
        ],
        verify: (_) {
          verify(
            () => repository.setVideoBookmarkedGlobally(
              any(),
              bookmarked: any(named: 'bookmarked'),
              addressableId: any(named: 'addressableId'),
            ),
          ).called(1);
        },
      );
    });
  });
}
