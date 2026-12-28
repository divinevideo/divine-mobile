// ABOUTME: Tests syncing hydrated VideoEvent counts into VideoInteractionsBloc.
// ABOUTME: Also verifies FullscreenFeedState detects hydrated interaction updates.

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/fullscreen_feed/fullscreen_feed_bloc.dart';
import 'package:openvine/blocs/video_interactions/video_interactions_bloc.dart';
import 'package:openvine/widgets/video_feed_item/video_interactions_server_counts_sync.dart';

class _MockVideoInteractionsBloc
    extends MockBloc<VideoInteractionsEvent, VideoInteractionsState>
    implements VideoInteractionsBloc {}

VideoEvent _syntheticVideo({
  int? nostrLikeCount,
  int? nostrCommentCount,
  int? nostrRepostCount,
  int? liveLoops,
  Map<String, String> rawTags = const {},
}) => VideoEvent(
  id: '3' * 64,
  pubkey: '4' * 64,
  createdAt: 1765250795,
  content: 'synthetic',
  timestamp: DateTime.utc(2026),
  nostrLikeCount: nostrLikeCount,
  nostrCommentCount: nostrCommentCount,
  nostrRepostCount: nostrRepostCount,
  liveLoops: liveLoops,
  rawTags: rawTags,
);

void main() {
  setUpAll(() {
    registerFallbackValue(const VideoInteractionsFetchRequested());
  });

  group(VideoInteractionsServerCountsSync, () {
    testWidgets(
      'dispatches VideoInteractionsServerCountsSynced when VideoEvent '
      'hydrates with updated counts for the same id',
      (tester) async {
        final bloc = _MockVideoInteractionsBloc();
        whenListen(
          bloc,
          const Stream<VideoInteractionsState>.empty(),
          initialState: const VideoInteractionsState(
            status: VideoInteractionsStatus.success,
            likeCount: 0,
            commentCount: 0,
            repostCount: 0,
          ),
        );

        final initial = _syntheticVideo(
          nostrLikeCount: 0,
          nostrCommentCount: 0,
          nostrRepostCount: 0,
        );
        final hydrated = initial.copyWith(
          nostrLikeCount: 12,
          nostrCommentCount: 4,
          nostrRepostCount: 2,
        );

        Widget buildTree(VideoEvent video) =>
            BlocProvider<VideoInteractionsBloc>.value(
              value: bloc,
              child: VideoInteractionsServerCountsSync(
                video: video,
                child: const SizedBox.shrink(),
              ),
            );

        await tester.pumpWidget(buildTree(initial));
        verifyNever(() => bloc.add(any()));

        await tester.pumpWidget(buildTree(hydrated));
        verify(
          () => bloc.add(
            const VideoInteractionsServerCountsSynced(
              likeCount: 12,
              commentCount: 4,
              repostCount: 2,
            ),
          ),
        ).called(1);
      },
    );

    testWidgets('sends only the counts that changed', (tester) async {
      final bloc = _MockVideoInteractionsBloc();
      whenListen(
        bloc,
        const Stream<VideoInteractionsState>.empty(),
        initialState: const VideoInteractionsState(),
      );
      final initial = _syntheticVideo(nostrLikeCount: 1, nostrCommentCount: 5);
      Widget buildTree(VideoEvent video) =>
          BlocProvider<VideoInteractionsBloc>.value(
            value: bloc,
            child: VideoInteractionsServerCountsSync(
              video: video,
              child: const SizedBox.shrink(),
            ),
          );

      await tester.pumpWidget(buildTree(initial));
      await tester.pumpWidget(buildTree(initial.copyWith(nostrLikeCount: 9)));

      expect(verify(() => bloc.add(captureAny())).captured, const [
        VideoInteractionsServerCountsSynced(likeCount: 9),
      ]);
    });
  });

  group('FullscreenFeedState.videoUpdateSignature', () {
    test('detects hydrated interaction count changes on the same video id', () {
      final initial = _syntheticVideo(
        nostrLikeCount: 0,
        nostrCommentCount: 0,
        nostrRepostCount: 0,
        rawTags: const {'views': '0'},
      );
      final hydrated = initial.copyWith(
        nostrLikeCount: 5,
        nostrCommentCount: 1,
        nostrRepostCount: 1,
      );

      final before = FullscreenFeedState(
        status: FullscreenFeedStatus.ready,
        videos: [initial],
      );
      final after = FullscreenFeedState(
        status: FullscreenFeedStatus.ready,
        videos: [hydrated],
      );

      expect(after, isNot(equals(before)));
    });
  });
}
