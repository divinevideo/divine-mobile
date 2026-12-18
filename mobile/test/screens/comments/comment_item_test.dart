// ABOUTME: Widget tests for CommentItem with the split CommentComposerBloc +
// ABOUTME: CommentReactionsBloc provider tree.

import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:comments_repository/comments_repository.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/gestures.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:openvine/blocs/comments/comment_composer/comment_composer_bloc.dart';
import 'package:openvine/blocs/comments/comment_reactions/comment_reactions_bloc.dart';
import 'package:openvine/blocs/comments/comments_list/comments_list_bloc.dart';
import 'package:openvine/blocs/comments/comments_list/comments_list_helpers.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/dm_sticker.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/user_profile_providers.dart';
import 'package:openvine/screens/comments/widgets/comment_item.dart';
import 'package:openvine/screens/comments/widgets/video_comment_player.dart';
import 'package:openvine/screens/inbox/conversation/widgets/dm_sticker_image.dart';
import 'package:openvine/screens/other_profile_screen.dart';
import 'package:openvine/screens/video_detail_screen.dart';
import 'package:openvine/services/content_reporting_service.dart';
import 'package:openvine/utils/nostr_key_utils.dart';
import 'package:openvine/widgets/linkified_text/linkified_text_widgets.dart';
import 'package:openvine/widgets/report_content_dialog.dart';
import 'package:openvine/widgets/user_avatar.dart';
import 'package:visibility_detector/visibility_detector.dart';

import '../../builders/comment_builder.dart';
import '../../helpers/test_provider_overrides.dart';
import '../../helpers/test_pubkeys.dart';

class _FakeNostrClient implements NostrClient {
  const _FakeNostrClient();

  @override
  String get publicKey => '';

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _TestNostrSession extends NostrSession {
  _TestNostrSession(this._initial);

  final NostrSessionReadiness _initial;

  @override
  NostrSessionReadiness build() => _initial;
}

// Nobody is signed in, so no comment renders as the viewer's own.
final Override _signedOutSession = nostrSessionProvider.overrideWith(
  () => _TestNostrSession(const NostrSessionReadiness.signedOut()),
);

class _MockComposerBloc
    extends MockBloc<CommentComposerEvent, CommentComposerState>
    implements CommentComposerBloc {}

class _MockReactionsBloc
    extends MockBloc<CommentReactionsEvent, CommentReactionsState>
    implements CommentReactionsBloc {}

class _MockContentReportingService extends Mock
    implements ContentReportingService {}

class _MockListBloc extends MockBloc<CommentsListEvent, CommentsListState>
    implements CommentsListBloc {}

const String _testHexPubkey = syntheticTestPubkey;
const _testRootEventId =
    'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
const _testRootAuthorPubkey =
    'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb';

void main() {
  setUpAll(() {
    VisibilityDetectorController.instance.updateInterval = Duration.zero;
    registerFallbackValue(const CommentReplyToggled(''));
    registerFallbackValue(const CommentReactionsErrorCleared());
    registerFallbackValue(const CommentsListErrorCleared());
  });

  ({_MockComposerBloc composer, _MockReactionsBloc reactions}) buildMocks() {
    final composer = _MockComposerBloc();
    final reactions = _MockReactionsBloc();
    when(() => composer.state).thenReturn(const CommentComposerState());
    when(() => reactions.state).thenReturn(const CommentReactionsState());
    return (composer: composer, reactions: reactions);
  }

  Widget buildTestWidget(
    String content, {
    required _MockComposerBloc composerBloc,
    required _MockReactionsBloc reactionsBloc,
    Comment? comment,
    int depth = 0,
    Locale? locale,
    List<Override>? overrides,
    bool isHiddenByOwner = false,
    bool repliesToHiddenComment = false,
    bool supportsModeration = true,
    _MockListBloc? listBloc,
  }) {
    comment ??= CommentBuilder()
        .withAuthorPubkey(_testHexPubkey)
        .withRootEventId(_testRootEventId)
        .withRootAuthorPubkey(_testRootAuthorPubkey)
        .withContent(content)
        .build();

    return ProviderScope(
      overrides: overrides ?? [_signedOutSession],
      child: MaterialApp(
        locale: locale,
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: MultiBlocProvider(
            providers: [
              BlocProvider<CommentComposerBloc>.value(value: composerBloc),
              BlocProvider<CommentReactionsBloc>.value(value: reactionsBloc),
              if (listBloc != null)
                BlocProvider<CommentsListBloc>.value(value: listBloc),
            ],
            child: SingleChildScrollView(
              child: CommentItem(
                comment: comment,
                depth: depth,
                isHiddenByOwner: isHiddenByOwner,
                viewerOwnsVideo: listBloc != null,
                supportsModeration: supportsModeration,
                repliesToHiddenComment: repliesToHiddenComment,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Text contentText(WidgetTester tester) {
    return tester.widget<Text>(
      find.descendant(
        of: find.byType(LinkifiedText),
        matching: find.byType(Text),
      ),
    );
  }

  group('hidden by the video owner', () {
    final l10n = lookupAppLocalizations(const Locale('en'));

    testWidgets('says the creator hid it', (tester) async {
      final mocks = buildMocks();
      await tester.pumpWidget(
        buildTestWidget(
          'unwanted',
          composerBloc: mocks.composer,
          reactionsBloc: mocks.reactions,
          isHiddenByOwner: true,
        ),
      );

      expect(find.text(l10n.commentHiddenByCreator), findsOneWidget);
      expect(find.text(l10n.commentHiddenByYou), findsNothing);
    });

    testWidgets('tells the owner they hid it', (tester) async {
      final mocks = buildMocks();
      await tester.pumpWidget(
        buildTestWidget(
          'unwanted',
          composerBloc: mocks.composer,
          reactionsBloc: mocks.reactions,
          isHiddenByOwner: true,
          listBloc: _MockListBloc(),
        ),
      );

      expect(find.text(l10n.commentHiddenByYou), findsOneWidget);
    });

    group('on a reply to a comment the owner hid', () {
      const hiddenAuthor =
          'b2c3d4e5f6789012345678901234567890abcdef1234567890123456789012a1';
      final reply = CommentBuilder()
          .withAuthorPubkey(_testHexPubkey)
          .withRootEventId(_testRootEventId)
          .withRootAuthorPubkey(_testRootAuthorPubkey)
          .withContent('a reply')
          .withReplyToEventId('f' * 64)
          .withReplyToAuthorPubkey(hiddenAuthor)
          .build();
      final overrides = <Override>[
        _signedOutSession,
        userProfileReactiveProvider(hiddenAuthor).overrideWith((ref) async* {
          yield UserProfile(
            pubkey: hiddenAuthor,
            rawData: const {},
            createdAt: DateTime.fromMillisecondsSinceEpoch(0),
            eventId: 'e' * 64,
            displayName: 'Hidden Author',
          );
        }),
      ];

      testWidgets('leaves its author out of the reply line', (tester) async {
        final mocks = buildMocks();
        await tester.pumpWidget(
          buildTestWidget(
            'a reply',
            comment: reply,
            composerBloc: mocks.composer,
            reactionsBloc: mocks.reactions,
            overrides: overrides,
            repliesToHiddenComment: true,
          ),
        );
        await tester.pump();

        expect(find.text('Hidden Author'), findsNothing);
      });

      testWidgets('names its author once it is shown', (tester) async {
        final mocks = buildMocks();
        await tester.pumpWidget(
          buildTestWidget(
            'a reply',
            comment: reply,
            composerBloc: mocks.composer,
            reactionsBloc: mocks.reactions,
            overrides: overrides,
          ),
        );
        await tester.pump();

        expect(find.text('Hidden Author'), findsOneWidget);
      });
    });

    testWidgets('labels nothing on a shown comment', (tester) async {
      final mocks = buildMocks();
      await tester.pumpWidget(
        buildTestWidget(
          'welcome',
          composerBloc: mocks.composer,
          reactionsBloc: mocks.reactions,
        ),
      );

      expect(find.text(l10n.commentHiddenByCreator), findsNothing);
      expect(find.text(l10n.commentHiddenByYou), findsNothing);
    });

    testWidgets(
      'omits unsupported creator moderation without removing report',
      (tester) async {
        final mocks = buildMocks();
        await tester.pumpWidget(
          buildTestWidget(
            'unwanted',
            composerBloc: mocks.composer,
            reactionsBloc: mocks.reactions,
            listBloc: _MockListBloc(),
            supportsModeration: false,
          ),
        );
        await tester.longPress(find.text('unwanted'));
        await tester.pumpAndSettle();
        expect(find.text(l10n.commentOptionsHideLabel), findsNothing);
        expect(find.text(l10n.commentOptionsShowLabel), findsNothing);
        expect(find.text(l10n.commentOptionsFlagContentLabel), findsOneWidget);
      },
    );

    testWidgets('lets the owner hide a comment from its menu', (tester) async {
      final mocks = buildMocks();
      final listBloc = _MockListBloc();
      final comment = CommentBuilder()
          .withAuthorPubkey(_testHexPubkey)
          .withRootEventId(_testRootEventId)
          .withRootAuthorPubkey(_testRootAuthorPubkey)
          .withContent('unwanted')
          .build();
      await tester.pumpWidget(
        buildTestWidget(
          'unwanted',
          composerBloc: mocks.composer,
          reactionsBloc: mocks.reactions,
          comment: comment,
          listBloc: listBloc,
        ),
      );

      await tester.longPress(find.text('unwanted'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.commentOptionsHideLabel));
      await tester.pumpAndSettle();

      final added =
          verify(() => listBloc.add(captureAny())).captured.single
              as CommentModerationRequested;
      expect(added.comment, comment);
      expect(added.hide, isTrue);
    });

    testWidgets('offers to report a comment right after hiding it', (
      tester,
    ) async {
      final mocks = buildMocks();
      final comment = CommentBuilder()
          .withAuthorPubkey(_testHexPubkey)
          .withRootEventId(_testRootEventId)
          .withRootAuthorPubkey(_testRootAuthorPubkey)
          .withContent('unwanted')
          .build();
      await tester.binding.setSurfaceSize(const Size(800, 1600));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await tester.pumpWidget(
        buildTestWidget(
          'unwanted',
          composerBloc: mocks.composer,
          reactionsBloc: mocks.reactions,
          comment: comment,
          listBloc: _MockListBloc(),
          overrides: [
            _signedOutSession,
            contentReportingServiceProvider.overrideWith(
              (ref) async => _MockContentReportingService(),
            ),
          ],
        ),
      );

      await tester.longPress(find.text('unwanted'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.commentOptionsHideLabel));
      await tester.pumpAndSettle();

      expect(find.text(l10n.commentHiddenReportPrompt), findsOneWidget);

      await tester.tap(find.text(l10n.commentHiddenReportAction));
      await tester.pumpAndSettle();

      expect(find.byType(ReportContentDialog), findsOneWidget);
      expect(find.text(l10n.commentHiddenReportPrompt), findsNothing);
    });

    testWidgets('offers no report when the owner shows a comment again', (
      tester,
    ) async {
      final mocks = buildMocks();
      await tester.pumpWidget(
        buildTestWidget(
          'unwanted',
          composerBloc: mocks.composer,
          reactionsBloc: mocks.reactions,
          isHiddenByOwner: true,
          listBloc: _MockListBloc(),
        ),
      );

      await tester.longPress(find.text('unwanted'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.commentOptionsShowLabel));
      await tester.pumpAndSettle();

      expect(find.text(l10n.commentHiddenReportPrompt), findsNothing);
    });
  });

  group('interactions', () {
    testWidgets('shows and updates the two vote counts independently', (
      tester,
    ) async {
      final mocks = buildMocks();
      final comment = CommentBuilder().withId('1' * 64).build();
      final initial = CommentReactionsState(
        commentUpvoteCounts: {comment.id: 3},
        commentDownvoteCounts: {comment.id: 3},
      );
      final updates = StreamController<CommentReactionsState>();
      addTearDown(updates.close);
      whenListen(mocks.reactions, updates.stream, initialState: initial);

      await tester.pumpWidget(
        buildTestWidget(
          comment.content,
          composerBloc: mocks.composer,
          reactionsBloc: mocks.reactions,
          comment: comment,
        ),
      );

      final upvote = find.bySemanticsIdentifier('upvote_button');
      final downvote = find.bySemanticsIdentifier('downvote_button');
      Finder countInside(Finder button, String count) =>
          find.descendant(of: button, matching: find.text(count));

      expect(countInside(upvote, '3'), findsOneWidget);
      expect(countInside(downvote, '3'), findsOneWidget);
      expect(tester.getSemantics(upvote).value, '3');
      expect(tester.getSemantics(downvote).value, '3');

      updates.add(initial.copyWith(commentDownvoteCounts: {comment.id: 0}));
      await tester.pump();

      expect(countInside(upvote, '3'), findsOneWidget);
      expect(countInside(downvote, '0'), findsOneWidget);
      expect(tester.getSemantics(downvote).value, '0');

      await tester.tap(countInside(downvote, '0'));
      final event = verify(
        () => mocks.reactions.add(captureAny()),
      ).captured.whereType<CommentVoteToggled>().single;
      expect(event.vote, Vote.down);
      expect(event.commentId, comment.id);
    });

    testWidgets('shows no count on either arrow before the totals load', (
      tester,
    ) async {
      final mocks = buildMocks();
      final comment = CommentBuilder().withId('1' * 64).build();
      whenListen(
        mocks.reactions,
        const Stream<CommentReactionsState>.empty(),
        initialState: const CommentReactionsState(),
      );

      await tester.pumpWidget(
        buildTestWidget(
          comment.content,
          composerBloc: mocks.composer,
          reactionsBloc: mocks.reactions,
          comment: comment,
        ),
      );

      // An unloaded total is unknown, not zero: a "0" here would be a guess.
      for (final id in ['upvote_button', 'downvote_button']) {
        final button = find.bySemanticsIdentifier(id);
        expect(
          find.descendant(of: button, matching: find.byType(Text)),
          findsNothing,
        );
        expect(tester.getSemantics(button).value, isEmpty);
      }
    });

    testWidgets('shows a large total compactly and announces it exactly', (
      tester,
    ) async {
      final mocks = buildMocks();
      final comment = CommentBuilder().withId('1' * 64).build();
      whenListen(
        mocks.reactions,
        const Stream<CommentReactionsState>.empty(),
        initialState: CommentReactionsState(
          commentUpvoteCounts: {comment.id: 1200},
          commentDownvoteCounts: {comment.id: 0},
        ),
      );

      await tester.pumpWidget(
        buildTestWidget(
          comment.content,
          composerBloc: mocks.composer,
          reactionsBloc: mocks.reactions,
          comment: comment,
        ),
      );

      final upvote = find.bySemanticsIdentifier('upvote_button');
      expect(
        find.descendant(of: upvote, matching: find.text('1.2K')),
        findsOneWidget,
      );
      expect(tester.getSemantics(upvote).value, '1200');
    });

    testWidgets('votes a video reply with its own coordinate and kind, not the '
        "parent video's (#6124)", (tester) async {
      // The reply's own coordinate is deliberate: funnelcake's
      // engagement_counts_by_coordinate_a_mv counts kind-7 `a` tags with no
      // content filter, so sending the parent video's coordinate would make
      // every comment vote inflate that video's public reaction_count.
      const ownCoordinate = '34236:$_testHexPubkey:reply-d-tag';
      final mocks = buildMocks();
      final reply = CommentBuilder()
          .withAuthorPubkey(_testHexPubkey)
          .withRootEventId(_testRootEventId)
          .withRootAuthorPubkey(_testRootAuthorPubkey)
          .withContent('a video reply')
          .asVideoReply(ownCoordinate: ownCoordinate)
          .build();

      await tester.pumpWidget(
        buildTestWidget(
          'a video reply',
          composerBloc: mocks.composer,
          reactionsBloc: mocks.reactions,
          comment: reply,
        ),
      );
      await tester.pump();

      await tester.tap(find.bySemanticsIdentifier('upvote_button'));
      await tester.pump();

      final dispatched = verify(
        () => mocks.reactions.add(captureAny()),
      ).captured.whereType<CommentVoteToggled>().single;

      expect(dispatched.addressableId, equals(ownCoordinate));
      expect(dispatched.targetKind, equals(34236));
      expect(dispatched.commentId, equals(reply.id));
      // The root event is the parent video; its id must not leak into the vote.
      expect(dispatched.addressableId, isNot(contains(_testRootEventId)));
    });
  });

  group('renders', () {
    testWidgets('renders bare npub mentions as interactive profile links', (
      tester,
    ) async {
      final mocks = buildMocks();
      final npub = NostrKeyUtils.encodePubKey(_testHexPubkey);

      await tester.pumpWidget(
        buildTestWidget(
          'My account is $npub',
          composerBloc: mocks.composer,
          reactionsBloc: mocks.reactions,
        ),
      );
      await tester.pump();

      expect(find.byType(LinkifiedText), findsOneWidget);
      final fallbackName = UserProfile.defaultDisplayNameFor(_testHexPubkey);
      expect(find.textContaining('@$fallbackName'), findsOneWidget);
    });

    testWidgets('renders comment urls with tappable spans', (tester) async {
      final mocks = buildMocks();

      await tester.pumpWidget(
        buildTestWidget(
          'checkout https://divine.video/leaderboard',
          composerBloc: mocks.composer,
          reactionsBloc: mocks.reactions,
        ),
      );
      await tester.pump();

      expect(find.byType(LinkifiedText), findsOneWidget);

      final text = contentText(tester);
      final textSpan = text.textSpan! as TextSpan;
      final spans = textSpan.children!.cast<TextSpan>();
      final linkSpan = spans.firstWhere(
        (span) => span.text == 'https://divine.video/leaderboard',
      );

      expect(linkSpan.recognizer, isA<TapGestureRecognizer>());
      expect(linkSpan.style?.decoration, TextDecoration.underline);
      expect(linkSpan.style?.decorationColor, VineTheme.darkColors.link);
    });
  });

  group('interactions', () {
    testWidgets(
      'tapping Reply still dispatches CommentReplyToggled (#5854 scroll intact)',
      (tester) async {
        final mocks = buildMocks();

        await tester.pumpWidget(
          buildTestWidget(
            'hello there',
            composerBloc: mocks.composer,
            reactionsBloc: mocks.reactions,
          ),
        );
        await tester.pump();

        final l10n = lookupAppLocalizations(const Locale('en'));
        await tester.tap(find.text(l10n.commentReply));
        await tester.pump();

        // The reply-tap now also scrolls the comment into view (#5854); the
        // reply-mode toggle must still fire.
        verify(
          () => mocks.composer.add(any(that: isA<CommentReplyToggled>())),
        ).called(1);
      },
    );
  });

  group('renders', () {
    testWidgets('pending placeholders do not expose live comment actions', (
      tester,
    ) async {
      final mocks = buildMocks();
      final pending = CommentBuilder()
          .withId('${commentPlaceholderIdPrefix}1')
          .withAuthorPubkey(_testHexPubkey)
          .withRootEventId(_testRootEventId)
          .withRootAuthorPubkey(_testRootAuthorPubkey)
          .withContent('Posting...')
          .build();

      await tester.pumpWidget(
        buildTestWidget(
          'Posting...',
          composerBloc: mocks.composer,
          reactionsBloc: mocks.reactions,
          comment: pending,
        ),
      );
      await tester.pump();

      expect(find.bySemanticsIdentifier('reply_button'), findsNothing);
      expect(find.bySemanticsIdentifier('upvote_button'), findsNothing);
      expect(find.bySemanticsIdentifier('downvote_button'), findsNothing);

      await tester.longPress(find.byType(CommentItem));
      await tester.pumpAndSettle();

      // The title is shared by both modal variants; a delete-option assertion
      // would pass even with the sheet open, since isCurrentUser is false here.
      final l10n = lookupAppLocalizations(const Locale('en'));
      expect(find.text(l10n.commentOptionsTitle), findsNothing);
      verifyNever(() => mocks.composer.add(any()));
      verifyNever(() => mocks.reactions.add(any()));
    });
  });

  group('interactions', () {
    testWidgets(
      'sends a block chosen after the comment left the list while the options '
      'sheet was open',
      (tester) async {
        // An author's deletion can now remove their comment from an open sheet
        // while the viewer is choosing to report or block them; that choice must
        // still reach the reactions bloc, which outlives the comment's row.
        final mocks = buildMocks();
        final shown = ValueNotifier<bool>(true);
        addTearDown(shown.dispose);
        final comment = CommentBuilder()
            .withAuthorPubkey(_testHexPubkey)
            .withRootEventId(_testRootEventId)
            .withRootAuthorPubkey(_testRootAuthorPubkey)
            .withContent('harassing reply')
            .build();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              _signedOutSession,
            ],
            child: MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: MultiBlocProvider(
                  providers: [
                    BlocProvider<CommentComposerBloc>.value(
                      value: mocks.composer,
                    ),
                    BlocProvider<CommentReactionsBloc>.value(
                      value: mocks.reactions,
                    ),
                  ],
                  child: ValueListenableBuilder<bool>(
                    valueListenable: shown,
                    builder: (context, isShown, _) => SingleChildScrollView(
                      child: isShown
                          ? CommentItem(
                              key: ValueKey('comment_${comment.id}'),
                              comment: comment,
                            )
                          : const SizedBox.shrink(),
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        await tester.longPress(find.byType(CommentItem));
        await tester.pumpAndSettle();
        final l10n = lookupAppLocalizations(const Locale('en'));
        expect(find.text(l10n.commentOptionsTitle), findsOneWidget);

        shown.value = false;
        await tester.pump();
        expect(find.byType(CommentItem), findsNothing);

        await tester.tap(find.text(l10n.contentWarningBlockUserTooltip));
        await tester.pumpAndSettle();

        verify(
          () => mocks.reactions.add(
            any(
              that: isA<CommentBlockUserRequested>().having(
                (event) => event.authorPubkey,
                'authorPubkey',
                _testHexPubkey,
              ),
            ),
          ),
        ).called(1);
      },
    );
  });

  group('navigation', () {
    testWidgets('opens video comments with hydrated route data', (
      tester,
    ) async {
      final mocks = buildMocks();

      final comment = CommentBuilder()
          .withId(
            '232cc79d5c91b01d538b2111df380b521f8a927fa52de3844b5feac7aff40c2f',
          )
          .withAuthorPubkey(_testHexPubkey)
          .withRootEventId(_testRootEventId)
          .withRootAuthorPubkey(_testRootAuthorPubkey)
          .withContent('Ferns')
          .build()
          .copyWith(
            videoUrl: 'https://media.divine.video/6ab6f26428369761ff7fda84166f5dc4981d93d43370c30171d74b036286b020',
            thumbnailUrl: 'https://media.divine.video/748855341e45388bc6a2aeacccc68161b8da4a817b11b1e7527423582ec6d42b',
            videoDimensions: '1080x1920',
            videoDuration: 6,
            videoBlurhash:
                'vjIOqbD%t7M{~q%MM{WA?bWBWBt7t8Rjt7ofV[j@ayt7RjoffQWBogWAofay',
          );

      VideoDetailRouteExtra? capturedExtra;
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => Scaffold(
              body: MultiBlocProvider(
                providers: [
                  BlocProvider<CommentComposerBloc>.value(
                    value: mocks.composer,
                  ),
                  BlocProvider<CommentReactionsBloc>.value(
                    value: mocks.reactions,
                  ),
                ],
                child: SingleChildScrollView(
                  child: CommentItem(comment: comment),
                ),
              ),
            ),
          ),
          GoRoute(
            path: VideoDetailScreen.path,
            builder: (context, state) {
              capturedExtra = state.extra as VideoDetailRouteExtra?;
              return const Scaffold(body: Text('video route'));
            },
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            _signedOutSession,
          ],
          child: MaterialApp.router(
            routerConfig: router,
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
          ),
        ),
      );
      await tester.pump();

      await tester.tap(find.bySemanticsLabel('Open video comment'));
      await tester.pumpAndSettle();

      expect(find.text('video route'), findsOneWidget);
      expect(capturedExtra?.initialVideo, isA<VideoEvent>());
      expect(capturedExtra?.initialVideo?.id, comment.id);
      expect(capturedExtra?.initialVideo?.videoUrl, comment.videoUrl);
      expect(capturedExtra?.initialVideo?.thumbnailUrl, comment.thumbnailUrl);
      expect(capturedExtra?.initialVideo?.title, comment.content);
      expect(capturedExtra?.initialVideo?.isVideoReply, isTrue);
      expect(capturedExtra?.initialVideo?.replyRootRouteId, _testRootEventId);
    });
  });

  group('renders', () {
    testWidgets('wraps the inline video player with rounded corners', (
      tester,
    ) async {
      final mocks = buildMocks();
      final comment = CommentBuilder()
          .withAuthorPubkey(_testHexPubkey)
          .withRootEventId(_testRootEventId)
          .withRootAuthorPubkey(_testRootAuthorPubkey)
          .withContent('Ferns')
          .build()
          .copyWith(
            videoUrl: 'https://media.divine.video/some-video.mp4',
            thumbnailUrl: 'https://media.divine.video/some-thumb.jpg',
            videoDimensions: '1080x1920',
            videoDuration: 6,
          );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            _signedOutSession,
          ],
          child: MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: MultiBlocProvider(
                providers: [
                  BlocProvider<CommentComposerBloc>.value(
                    value: mocks.composer,
                  ),
                  BlocProvider<CommentReactionsBloc>.value(
                    value: mocks.reactions,
                  ),
                ],
                child: SingleChildScrollView(
                  child: CommentItem(comment: comment),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pump();

      final player = tester.widget<VideoCommentPlayer>(
        find.byType(VideoCommentPlayer),
      );
      expect(player.borderRadius, BorderRadius.circular(12));

      // Fire the identity skeleton's 7s fallthrough so no pending timer leaks
      // into the next test.
      await tester.pump(const Duration(seconds: 8));
      await tester.pumpAndSettle();
    });
  });

  group('layout', () {
    // The inline player is capped at 248 dp wide and is 9:16.
    const playerSize = Size(248, 248 * 16 / 9);

    final videoReply = CommentBuilder()
        .withAuthorPubkey(_testHexPubkey)
        .withRootEventId(_testRootEventId)
        .withRootAuthorPubkey(_testRootAuthorPubkey)
        .withContent('Ferns')
        .build()
        .copyWith(
          videoUrl: 'https://media.divine.video/some-video.mp4',
          thumbnailUrl: 'https://media.divine.video/some-thumb.jpg',
          videoDimensions: '1080x1920',
          videoDuration: 6,
        );

    Future<void> pumpVideoReply(
      WidgetTester tester, {
      int depth = 0,
      Locale? locale,
    }) async {
      // A phone-sized screen, so the rows are as wide as on a phone.
      tester.view.physicalSize = const Size(1179, 2556);
      tester.view.devicePixelRatio = 3;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final mocks = buildMocks();
      await tester.pumpWidget(
        buildTestWidget(
          videoReply.content,
          composerBloc: mocks.composer,
          reactionsBloc: mocks.reactions,
          comment: videoReply,
          depth: depth,
          locale: locale,
        ),
      );
      await tester.pump();
    }

    // Fires the identity skeleton's 7s fallthrough so no pending timer leaks
    // into the next test.
    Future<void> drainTimers(WidgetTester tester) async {
      await tester.pump(const Duration(seconds: 8));
      await tester.pumpAndSettle();
    }

    Finder ofItem(Finder matching) =>
        find.descendant(of: find.byType(CommentItem), matching: matching);

    final threadLines = ofItem(
      find.byWidgetPredicate((widget) {
        if (widget is! DecoratedBox) return false;
        final decoration = widget.decoration;
        if (decoration is! BoxDecoration) return false;
        final border = decoration.border;
        return border is Border &&
            border.left != BorderSide.none &&
            border.right == BorderSide.none;
      }),
    );

    // Outermost first.
    List<Rect> lineRects(WidgetTester tester) => [
      for (final element in threadLines.evaluate())
        tester.getRect(find.byElementPredicate((e) => e == element)),
    ];

    List<double> lineWidths(WidgetTester tester) => [
      for (final line in tester.widgetList<DecoratedBox>(threadLines))
        ((line.decoration as BoxDecoration).border! as Border).left.width,
    ];

    testWidgets('ends a video reply right below its actions', (tester) async {
      await pumpVideoReply(tester);

      expect(tester.getSize(find.byType(VideoCommentPlayer)), playerSize);
      final item = tester.getRect(find.byType(CommentItem));
      final actions = tester.getRect(ofItem(find.byType(Wrap)));
      // Only the row's 20 dp bottom padding sits below the actions.
      expect(item.bottom - actions.bottom, closeTo(20, 0.01));

      await drainTimers(tester);
    });

    testWidgets('draws each thread line down the whole of a nested reply', (
      tester,
    ) async {
      // One 24 dp column per level up to four, the line next to the comment
      // the bold one.
      const expectedLines = {
        1: ([0.0], [2.0]),
        3: ([0.0, 24.0, 48.0], [1.0, 1.0, 2.0]),
        5: ([0.0, 24.0, 48.0, 72.0], [1.0, 1.0, 1.0, 2.0]),
      };
      for (final MapEntry(key: depth, value: (lefts, widths))
          in expectedLines.entries) {
        await pumpVideoReply(tester, depth: depth);

        final item = tester.getRect(find.byType(CommentItem));
        final rects = lineRects(tester);
        expect(rects.map((rect) => rect.left), lefts, reason: 'depth $depth');
        expect(lineWidths(tester), widths, reason: 'depth $depth');
        for (final rect in rects) {
          expect(rect.top, item.top);
          expect(rect.bottom, item.bottom);
        }
        expect(tester.getSize(find.byType(VideoCommentPlayer)), playerSize);
        final actions = tester.getRect(ofItem(find.byType(Wrap)));
        // Only a reply's 12 dp bottom padding sits below the actions.
        expect(item.bottom - actions.bottom, closeTo(12, 0.01));
      }

      await drainTimers(tester);
    });

    testWidgets('indents a nested reply from the right in Arabic', (
      tester,
    ) async {
      await pumpVideoReply(tester, depth: 3, locale: const Locale('ar'));

      final item = tester.getRect(find.byType(CommentItem));
      // The columns run from the right edge; each line keeps its column's
      // left edge, the side that faces the comment.
      expect(lineRects(tester).map((rect) => rect.left), [
        item.right - 24,
        item.right - 48,
        item.right - 72,
      ]);
      expect(lineWidths(tester), [1, 1, 2]);
      // Three columns plus the comment's 16 dp padding on that side.
      final avatar = tester.getRect(ofItem(find.byType(UserAvatar)).first);
      expect(avatar.right, item.right - 72 - 16);

      await drainTimers(tester);
    });

    testWidgets("keeps a video reply's player when its depth changes", (
      tester,
    ) async {
      // A reply's depth changes when its parent is hidden, shown, or loads on
      // a later page.
      await pumpVideoReply(tester, depth: 1);
      final player = tester.state(find.byType(VideoCommentPlayer));

      for (final depth in [0, 2, 1]) {
        await pumpVideoReply(tester, depth: depth);
        expect(
          tester.state(find.byType(VideoCommentPlayer)),
          same(player),
          reason: 'depth $depth',
        );
      }

      await drainTimers(tester);
    });
  });

  group('Identity skeleton (#4163 follow-up)', () {
    testWidgets(
      'wraps the author row in IdentitySkeletonizer with isLoading=true '
      'while the profile has not resolved',
      (tester) async {
        final mocks = buildMocks();

        await tester.pumpWidget(
          buildTestWidget(
            'hello',
            composerBloc: mocks.composer,
            reactionsBloc: mocks.reactions,
          ),
        );
        await tester.pump();

        final skeletonizer = tester.widget<IdentitySkeletonizer>(
          find.byType(IdentitySkeletonizer),
        );
        expect(
          skeletonizer.isLoading,
          isTrue,
          reason:
              'profile is null → IdentitySkeletonizer.isLoading should be true',
        );

        expect(
          find.text(UserProfile.generatedNameFor(_testHexPubkey)),
          findsOneWidget,
        );

        // Past the 7s fallthrough — let the timer fire and the switch
        // animation settle so no pending timers leak into the next test.
        await tester.pump(const Duration(seconds: 8));
        await tester.pumpAndSettle();
      },
    );
  });

  group('author navigation', () {
    testWidgets('tapping the author avatar opens the author profile', (
      tester,
    ) async {
      final mocks = buildMocks();

      final comment = CommentBuilder()
          .withAuthorPubkey(_testHexPubkey)
          .withRootEventId(_testRootEventId)
          .withRootAuthorPubkey(_testRootAuthorPubkey)
          .withContent('hello')
          .build();

      // Resolve the author profile so IdentitySkeletonizer is disabled —
      // Skeletonizer.ignorePointers defaults to true, so a still-loading
      // (null) profile would swallow the avatar tap.
      const cleanedName = 'Ada\u0300\u0301';
      final profile = UserProfile(
        pubkey: _testHexPubkey,
        displayName: '',
        name: '$cleanedName\u0302\u0303',
        rawData: const {},
        createdAt: DateTime.utc(2026, 6, 28),
        eventId:
            'fedcba9876543210fedcba9876543210fedcba9876543210fedcba9876543210',
      );

      final expectedNpub = NostrKeyUtils.encodePubKey(_testHexPubkey);
      const expectedProfileLabel = "View $cleanedName's profile";

      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (context, state) => Scaffold(
              body: MultiBlocProvider(
                providers: [
                  BlocProvider<CommentComposerBloc>.value(
                    value: mocks.composer,
                  ),
                  BlocProvider<CommentReactionsBloc>.value(
                    value: mocks.reactions,
                  ),
                ],
                child: SingleChildScrollView(
                  child: CommentItem(comment: comment),
                ),
              ),
            ),
          ),
          GoRoute(
            path: OtherProfileScreen.pathWithNpub,
            builder: (context, state) =>
                Scaffold(body: Text('profile:${state.pathParameters['npub']}')),
          ),
        ],
      );

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            _signedOutSession,
            // Opening a profile asks who is signed in (#11097).
            authServiceProvider.overrideWithValue(createMockAuthService()),
            userProfileReactiveProvider(
              _testHexPubkey,
            ).overrideWith((ref) => Stream.value(profile)),
          ],
          child: MaterialApp.router(
            routerConfig: router,
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is Semantics &&
              widget.properties.label == expectedProfileLabel &&
              widget.properties.button == true,
        ),
        findsNWidgets(2),
        reason:
            'The avatar and visible author name should both be announced as '
            'profile-opening buttons with the same sanitized display name.',
      );

      await tester.tap(find.byType(UserAvatar));
      await tester.pumpAndSettle();

      expect(find.text('profile:$expectedNpub'), findsOneWidget);
    });
  });

  group('a sticker comment', () {
    final l10n = lookupAppLocalizations(const Locale('en'));
    final stickerComment = CommentBuilder()
        .withAuthorPubkey(_testHexPubkey)
        .withRootEventId(_testRootEventId)
        .withRootAuthorPubkey(_testRootAuthorPubkey)
        .withContent(':balloon_dog:')
        .build()
        .copyWith(
          emojiTags: [
            DmSticker.emojiTagFor(DivineStickerName.balloonDog),
          ],
        );

    testWidgets('draws the sticker instead of its shortcode', (tester) async {
      final semantics = tester.ensureSemantics();
      final mocks = buildMocks();
      await tester.pumpWidget(
        buildTestWidget(
          ':balloon_dog:',
          comment: stickerComment,
          composerBloc: mocks.composer,
          reactionsBloc: mocks.reactions,
        ),
      );
      await tester.pump();

      expect(find.byType(DmStickerImage), findsOneWidget);
      expect(find.text(':balloon_dog:'), findsNothing);
      expect(
        find.bySemanticsLabel(RegExp(l10n.dmSticker)),
        findsOneWidget,
      );
      semantics.dispose();
    });

    testWidgets('draws a shortcode without its tag as text', (tester) async {
      final mocks = buildMocks();
      await tester.pumpWidget(
        buildTestWidget(
          ':balloon_dog:',
          composerBloc: mocks.composer,
          reactionsBloc: mocks.reactions,
        ),
      );
      await tester.pump();

      expect(find.byType(DmStickerImage), findsNothing);
      expect(find.text(':balloon_dog:'), findsOneWidget);
    });

    testWidgets('offers Delete but not Edit on your own', (tester) async {
      final mocks = buildMocks();
      await tester.pumpWidget(
        buildTestWidget(
          ':balloon_dog:',
          comment: stickerComment,
          composerBloc: mocks.composer,
          reactionsBloc: mocks.reactions,
          overrides: [
            nostrServiceProvider.overrideWithValue(const _FakeNostrClient()),
            nostrSessionProvider.overrideWith(
              () => _TestNostrSession(
                const NostrSessionReadiness.identityKnown(
                  pubkey: _testHexPubkey,
                ),
              ),
            ),
          ],
        ),
      );
      await tester.pump();

      await tester.longPress(find.byType(CommentItem));
      await tester.pumpAndSettle();

      expect(find.text(l10n.commentOptionsTitle), findsOneWidget);
      expect(find.text(l10n.commonDelete), findsOneWidget);
      expect(find.text(l10n.profileEditLabel), findsNothing);
    });
  });

  // A freshly built NostrClient reports an empty publicKey until something
  // refreshes it from the signer, and filling that cache rebuilds nothing.
  // Ownership must come from the session identity instead (#7049).
  group('ownership comes from the session, not the client key cache', () {
    const otherHexPubkey =
        'cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc';
    final l10n = lookupAppLocalizations(const Locale('en'));

    Widget buildSessionTestWidget({
      required _MockComposerBloc composerBloc,
      required _MockReactionsBloc reactionsBloc,
      required NostrSessionReadiness session,
    }) {
      final profile = UserProfile(
        pubkey: _testHexPubkey,
        displayName: 'Ada',
        rawData: const {},
        createdAt: DateTime.utc(2026, 6, 28),
        eventId:
            'fedcba9876543210fedcba9876543210fedcba9876543210fedcba9876543210',
      );

      return buildTestWidget(
        'my own comment',
        composerBloc: composerBloc,
        reactionsBloc: reactionsBloc,
        overrides: [
          // The client cache stays empty, as on a fresh client: a widget that
          // reads it instead of the session fails these tests (#7049).
          nostrServiceProvider.overrideWithValue(const _FakeNostrClient()),
          nostrSessionProvider.overrideWith(() => _TestNostrSession(session)),
          userProfileReactiveProvider(
            _testHexPubkey,
          ).overrideWith((ref) => Stream.value(profile)),
        ],
      );
    }

    Future<void> openOptions(WidgetTester tester) async {
      await tester.longPress(find.byType(CommentItem));
      await tester.pumpAndSettle();
      expect(find.text(l10n.commentOptionsTitle), findsOneWidget);
    }

    testWidgets('offers Edit and Delete on your own comment', (tester) async {
      final mocks = buildMocks();
      await tester.pumpWidget(
        buildSessionTestWidget(
          composerBloc: mocks.composer,
          reactionsBloc: mocks.reactions,
          session: const NostrSessionReadiness.identityKnown(
            pubkey: _testHexPubkey,
          ),
        ),
      );
      await tester.pump();

      await openOptions(tester);

      expect(find.text(l10n.profileEditLabel), findsOneWidget);
      expect(find.text(l10n.commonDelete), findsOneWidget);
      expect(find.text(l10n.commentOptionsFlagContentLabel), findsNothing);
      expect(find.text(l10n.contentWarningBlockUserTooltip), findsNothing);
    });

    testWidgets('marks your own comment with the You indicator', (
      tester,
    ) async {
      final mocks = buildMocks();
      await tester.pumpWidget(
        buildSessionTestWidget(
          composerBloc: mocks.composer,
          reactionsBloc: mocks.reactions,
          session: const NostrSessionReadiness.identityKnown(
            pubkey: _testHexPubkey,
          ),
        ),
      );
      // Settle the profile skeleton's switch animation, which briefly keeps
      // the outgoing header in the tree beside the incoming one.
      await tester.pumpAndSettle();

      expect(find.text(l10n.commentAuthorYouIndicator), findsOneWidget);
    });

    testWidgets("offers Flag and Block on someone else's comment", (
      tester,
    ) async {
      final mocks = buildMocks();
      await tester.pumpWidget(
        buildSessionTestWidget(
          composerBloc: mocks.composer,
          reactionsBloc: mocks.reactions,
          session: const NostrSessionReadiness.identityKnown(
            pubkey: otherHexPubkey,
          ),
        ),
      );
      await tester.pump();

      await openOptions(tester);

      expect(find.text(l10n.commentOptionsFlagContentLabel), findsOneWidget);
      expect(find.text(l10n.contentWarningBlockUserTooltip), findsOneWidget);
      expect(find.text(l10n.commonDelete), findsNothing);
      expect(find.text(l10n.commentAuthorYouIndicator), findsNothing);
    });

    testWidgets('offers Flag and Block when signed out', (tester) async {
      final mocks = buildMocks();
      await tester.pumpWidget(
        buildSessionTestWidget(
          composerBloc: mocks.composer,
          reactionsBloc: mocks.reactions,
          session: const NostrSessionReadiness.signedOut(),
        ),
      );
      await tester.pump();

      await openOptions(tester);

      expect(find.text(l10n.commentOptionsFlagContentLabel), findsOneWidget);
      expect(find.text(l10n.commonDelete), findsNothing);
    });

    testWidgets('offers Edit and Delete on your own comment once Nostr is '
        'ready', (tester) async {
      final mocks = buildMocks();
      await tester.pumpWidget(
        buildSessionTestWidget(
          composerBloc: mocks.composer,
          reactionsBloc: mocks.reactions,
          session: const NostrSessionReadiness.nostrReady(
            pubkey: _testHexPubkey,
            client: _FakeNostrClient(),
          ),
        ),
      );
      await tester.pump();

      await openOptions(tester);

      expect(find.text(l10n.commonDelete), findsOneWidget);
      expect(find.text(l10n.commentOptionsFlagContentLabel), findsNothing);
    });

    testWidgets('offers Flag and Block on your own comment while the session '
        'tears down', (tester) async {
      final mocks = buildMocks();
      await tester.pumpWidget(
        buildSessionTestWidget(
          composerBloc: mocks.composer,
          reactionsBloc: mocks.reactions,
          session: const NostrSessionReadiness.tearingDown(
            pubkey: _testHexPubkey,
          ),
        ),
      );
      await tester.pump();

      await openOptions(tester);

      expect(find.text(l10n.commentOptionsFlagContentLabel), findsOneWidget);
      expect(find.text(l10n.commonDelete), findsNothing);
      expect(find.text(l10n.commentAuthorYouIndicator), findsNothing);
    });

    testWidgets(
      'offers Edit and Delete once an account switch makes you the author',
      (tester) async {
        final mocks = buildMocks();
        await tester.pumpWidget(
          buildSessionTestWidget(
            composerBloc: mocks.composer,
            reactionsBloc: mocks.reactions,
            session: const NostrSessionReadiness.identityKnown(
              pubkey: otherHexPubkey,
            ),
          ),
        );
        await tester.pump();

        await openOptions(tester);
        expect(find.text(l10n.commentOptionsFlagContentLabel), findsOneWidget);
        Navigator.of(tester.element(find.text(l10n.commentOptionsTitle))).pop();
        await tester.pumpAndSettle();
        expect(find.text(l10n.commentOptionsTitle), findsNothing);

        ProviderScope.containerOf(tester.element(find.byType(CommentItem)))
            .read(nostrSessionProvider.notifier)
            .update(
              const NostrSessionReadiness.identityKnown(
                pubkey: _testHexPubkey,
              ),
            );
        await tester.pump();

        await openOptions(tester);
        expect(find.text(l10n.commonDelete), findsOneWidget);
        expect(find.text(l10n.commentOptionsFlagContentLabel), findsNothing);
      },
    );
  });

  group('REST author fallback identity', () {
    testWidgets(
      'displays REST authorName and authorAvatar without skeletonizing while '
      'the profile has not resolved',
      (tester) async {
        final mocks = buildMocks();
        final comment = CommentBuilder()
            .withAuthorPubkey(_testHexPubkey)
            .withRootEventId(_testRootEventId)
            .withRootAuthorPubkey(_testRootAuthorPubkey)
            .withContent('Hello world')
            .build()
            .copyWith(
              authorName: 'Rest Display Name',
              authorAvatar: 'https://example.com/rest-avatar.jpg',
            );

        await tester.pumpWidget(
          buildTestWidget(
            comment.content,
            composerBloc: mocks.composer,
            reactionsBloc: mocks.reactions,
            comment: comment,
            overrides: [
              _signedOutSession,
              userProfileReactiveProvider(
                _testHexPubkey,
              ).overrideWith((ref) => const Stream<UserProfile?>.empty()),
            ],
          ),
        );

        final skeletonizer = tester.widget<IdentitySkeletonizer>(
          find.byType(IdentitySkeletonizer),
        );
        expect(skeletonizer.isLoading, isFalse);
        expect(find.text('Rest Display Name'), findsOneWidget);

        final avatar = tester.widget<UserAvatar>(find.byType(UserAvatar));
        expect(avatar.imageUrl, equals('https://example.com/rest-avatar.jpg'));
      },
    );
    testWidgets('resolved profile without picture replaces REST avatar', (
      tester,
    ) async {
      final mocks = buildMocks();
      final comment = CommentBuilder()
          .withAuthorPubkey(_testHexPubkey)
          .withRootEventId(_testRootEventId)
          .withRootAuthorPubkey(_testRootAuthorPubkey)
          .withContent('Hello')
          .build()
          .copyWith(
            authorName: 'Old Name',
            authorAvatar: 'https://example.com/removed-avatar.jpg',
          );
      final profile = UserProfile(
        pubkey: _testHexPubkey,
        displayName: 'Current Name',
        rawData: const {},
        createdAt: DateTime.utc(2026, 12, 10),
        eventId: 'e' * 64,
      );
      await tester.pumpWidget(
        buildTestWidget(
          comment.content,
          composerBloc: mocks.composer,
          reactionsBloc: mocks.reactions,
          comment: comment,
          overrides: [
            _signedOutSession,
            userProfileReactiveProvider(_testHexPubkey)
                .overrideWith((ref) => Stream.value(profile)),
          ],
        ),
      );
      await tester.pump();
      expect(find.text('Current Name'), findsOneWidget);
      expect(
        tester.widget<UserAvatar>(find.byType(UserAvatar)).imageUrl,
        isNull,
        reason: 'A loaded newer profile with no picture means the author removed it',
      );
    });
    testWidgets('REST fallback names use existing display sanitization', (
      tester,
    ) async {
      final mocks = buildMocks();
      const rawName = 'A\u0301\u0302\u0303\u0304';
      final comment = CommentBuilder()
          .withAuthorPubkey(_testHexPubkey)
          .withRootEventId(_testRootEventId)
          .withRootAuthorPubkey(_testRootAuthorPubkey)
          .withContent('Hello')
          .build()
          .copyWith(authorName: rawName);
      await tester.pumpWidget(
        buildTestWidget(
          comment.content,
          composerBloc: mocks.composer,
          reactionsBloc: mocks.reactions,
          comment: comment,
          overrides: [
            _signedOutSession,
            userProfileReactiveProvider(_testHexPubkey)
                .overrideWith((ref) => const Stream<UserProfile?>.empty()),
          ],
        ),
      );
      final safeName = UserProfile.sanitizeDisplayName(rawName);
      expect(find.text(safeName), findsOneWidget);
      final label = lookupAppLocalizations(const Locale('en'))
          .commentAuthorAvatarSemanticLabel(safeName);
      expect(
        find.byWidgetPredicate(
          (widget) =>
              widget is Semantics &&
              widget.properties.label == label &&
              widget.properties.button == true,
        ),
        findsNWidgets(2),
      );
    });
  });
}
