// ABOUTME: Tests that the comments panel moves its open thread to a comment
// ABOUTME: a later request names, once per request, without rebuilding it

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/comments/comments_list/comments_list_bloc.dart';
import 'package:openvine/screens/comments/comments_panel_scope.dart';
import 'package:openvine/screens/comments/comments_screen.dart';

import '../../helpers/test_pubkeys.dart';

class _MockCommentsListBloc
    extends MockBloc<CommentsListEvent, CommentsListState>
    implements CommentsListBloc {}

void main() {
  group(CommentsFocusRelay, () {
    final video = VideoEvent(
      id: '1' * 64,
      pubkey: testPubkeyFromSeed(1),
      createdAt: 1757385263,
      content: '',
      timestamp: DateTime.fromMillisecondsSinceEpoch(1757385263 * 1000),
    );
    final commentId = 'c' * 64;

    late _MockCommentsListBloc list;

    setUpAll(() {
      registerFallbackValue(const CommentsLoadRequested());
    });

    setUp(() {
      list = _MockCommentsListBloc();
    });

    CommentsPanelRequest asking(String? id) =>
        CommentsPanelRequest(video: video, focusCommentId: id);

    Future<void> pumpRelay(
      WidgetTester tester,
      CommentsPanelRequest? request,
    ) => tester.pumpWidget(
      BlocProvider<CommentsListBloc>.value(
        value: list,
        child: CommentsFocusRelay(
          request: request,
          child: const SizedBox.shrink(),
        ),
      ),
    );

    List<String> askedFor() => [
      for (final event in verify(() => list.add(captureAny())).captured)
        (event as CommentsFocusRequested).commentId,
    ];

    testWidgets('asks the thread for the comment a new request names, once', (
      tester,
    ) async {
      await pumpRelay(tester, null);
      final request = asking(commentId);

      await pumpRelay(tester, request);
      await pumpRelay(tester, request);

      expect(askedFor(), equals([commentId]));
    });

    testWidgets('asks again when the same comment is requested again', (
      tester,
    ) async {
      await pumpRelay(tester, null);

      await pumpRelay(tester, asking(commentId));
      await pumpRelay(tester, asking(commentId));

      expect(askedFor(), equals([commentId, commentId]));
    });

    testWidgets('asks nothing for the request it is first built with', (
      tester,
    ) async {
      await pumpRelay(tester, asking(commentId));

      verifyNever(() => list.add(any()));
    });

    testWidgets('asks nothing for a request that names no comment', (
      tester,
    ) async {
      await pumpRelay(tester, null);

      await pumpRelay(tester, asking(null));

      verifyNever(() => list.add(any()));
    });
  });
}
