import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:comments_repository/comments_repository.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart' show UserProfile;
import 'package:openvine/blocs/profile_comments/profile_comments_bloc.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/dm_sticker.dart';
import 'package:openvine/providers/user_profile_providers.dart';
import 'package:openvine/screens/inbox/conversation/widgets/dm_sticker_image.dart';
import 'package:openvine/utils/nostr_key_utils.dart';
import 'package:openvine/widgets/branded_loading_indicator.dart';
import 'package:openvine/widgets/linkified_text/linkified_text_widgets.dart';
import 'package:openvine/widgets/profile/profile_comments_grid.dart';
import 'package:openvine/widgets/profile/profile_tab_thumbnail.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../helpers/go_router.dart';
import '../../helpers/test_provider_overrides.dart';

class _MockProfileCommentsBloc
    extends MockBloc<ProfileCommentsEvent, ProfileCommentsState>
    implements ProfileCommentsBloc {}

const _testAuthorPubkey =
    'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
const _testRootEventId =
    'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb';
const _testRootAuthorPubkey =
    'cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc';

Comment _createTextComment({
  required String id,
  String? content,
  int createdAtSeconds = 1700000000,
}) => Comment(
  id: id,
  content: content ?? 'Text comment $id',
  authorPubkey: _testAuthorPubkey,
  createdAt: DateTime.fromMillisecondsSinceEpoch(createdAtSeconds * 1000),
  rootEventId: _testRootEventId,
  rootAuthorPubkey: _testRootAuthorPubkey,
);

Comment _createVideoComment({
  required String id,
  int createdAtSeconds = 1700000000,
}) => Comment(
  id: id,
  content: 'Video reply $id',
  authorPubkey: _testAuthorPubkey,
  createdAt: DateTime.fromMillisecondsSinceEpoch(createdAtSeconds * 1000),
  rootEventId: _testRootEventId,
  rootAuthorPubkey: _testRootAuthorPubkey,
  videoUrl: 'https://example.com/$id.mp4',
  thumbnailUrl: 'https://example.com/$id-thumb.jpg',
);

void main() {
  group(ProfileCommentsGrid, () {
    late _MockProfileCommentsBloc mockBloc;
    late MockGoRouter mockGoRouter;

    setUp(() {
      mockBloc = _MockProfileCommentsBloc();
      mockGoRouter = MockGoRouter();
      when(
        () => mockGoRouter.push<void>(any()),
      ).thenAnswer((_) async {});
    });

    Widget buildSubject({
      bool isOwnProfile = true,
      MockGoRouter? goRouter,
      List<Override> overrides = const [],
    }) {
      final app = testProviderScope(
        additionalOverrides: overrides,
        child: MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: VineTheme.theme,
          home: Scaffold(
            body: BlocProvider<ProfileCommentsBloc>.value(
              value: mockBloc,
              child: ProfileCommentsGrid(isOwnProfile: isOwnProfile),
            ),
          ),
        ),
      );
      if (goRouter != null) {
        return MockGoRouterProvider(goRouter: goRouter, child: app);
      }
      return app;
    }

    Widget buildNestedScrollSubject({
      double headerHeight = 200,
    }) => testProviderScope(
      child: MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: VineTheme.theme,
        home: Scaffold(
          body: NestedScrollView(
            headerSliverBuilder: (context, innerBoxIsScrolled) => [
              SliverToBoxAdapter(child: SizedBox(height: headerHeight)),
            ],
            body: BlocProvider<ProfileCommentsBloc>.value(
              value: mockBloc,
              child: const ProfileCommentsGrid(isOwnProfile: true),
            ),
          ),
        ),
      ),
    );

    group('renders', () {
      testWidgets('loading indicator when status is initial', (tester) async {
        when(() => mockBloc.state).thenReturn(const ProfileCommentsState());

        await tester.pumpWidget(buildSubject());

        expect(find.byType(BrandedLoadingIndicator), findsOneWidget);
      });

      testWidgets('loading indicator when status is loading', (tester) async {
        when(() => mockBloc.state).thenReturn(
          const ProfileCommentsState(status: ProfileCommentsStatus.loading),
        );

        await tester.pumpWidget(buildSubject());

        expect(find.byType(BrandedLoadingIndicator), findsOneWidget);
      });

      testWidgets('loading indicator when nothing is shown yet and a page is '
          'loading', (tester) async {
        when(() => mockBloc.state).thenReturn(
          const ProfileCommentsState(
            status: ProfileCommentsStatus.success,
            isLoadingMore: true,
          ),
        );

        await tester.pumpWidget(buildSubject());

        final l10n = lookupAppLocalizations(const Locale('en'));
        expect(find.byType(BrandedLoadingIndicator), findsOneWidget);
        expect(find.text(l10n.profileNoCommentsOwnTitle), findsNothing);
      });

      testWidgets('error message when status is failure', (tester) async {
        when(() => mockBloc.state).thenReturn(
          const ProfileCommentsState(status: ProfileCommentsStatus.failure),
        );

        await tester.pumpWidget(buildSubject());

        expect(find.text('Error loading comments'), findsOneWidget);
      });

      testWidgets('own profile empty state when no comments', (tester) async {
        when(() => mockBloc.state).thenReturn(
          const ProfileCommentsState(status: ProfileCommentsStatus.success),
        );

        await tester.pumpWidget(buildSubject());

        expect(find.text('No comments yet'), findsOneWidget);
        expect(
          find.text('Your comments and replies will appear here.'),
          findsOneWidget,
        );
      });

      testWidgets('other profile empty state when no comments', (tester) async {
        when(() => mockBloc.state).thenReturn(
          const ProfileCommentsState(status: ProfileCommentsStatus.success),
        );

        await tester.pumpWidget(buildSubject(isOwnProfile: false));

        expect(find.text('No comments yet'), findsOneWidget);
        expect(
          find.text('Their comments and replies will appear here.'),
          findsOneWidget,
        );
      });

      testWidgets('video replies section when video comments exist', (
        tester,
      ) async {
        when(() => mockBloc.state).thenReturn(
          ProfileCommentsState(
            status: ProfileCommentsStatus.success,
            videoReplies: [
              _createVideoComment(id: 'v1'),
              _createVideoComment(id: 'v2'),
            ],
          ),
        );

        await tester.pumpWidget(buildSubject());

        expect(find.text('Video Replies'), findsOneWidget);
      });

      testWidgets('shows a reply thumbnail regardless of its hashtags', (
        tester,
      ) async {
        when(() => mockBloc.state).thenReturn(
          ProfileCommentsState(
            status: ProfileCommentsStatus.success,
            videoReplies: [
              _createVideoComment(id: 'v1').copyWith(
                contentWarningTags: const [
                  ['t', 'nsfw'],
                ],
              ),
            ],
          ),
        );
        await tester.pumpWidget(buildSubject());
        expect(find.text('Video Replies'), findsOneWidget);
        expect(find.byType(ProfileTabThumbnail), findsOneWidget);
      });

      testWidgets('shows the thumbnail for a reply with a creator warning', (
        tester,
      ) async {
        when(() => mockBloc.state).thenReturn(
          ProfileCommentsState(
            status: ProfileCommentsStatus.success,
            videoReplies: [
              _createVideoComment(id: 'v1').copyWith(
                contentWarningTags: const [
                  ['content-warning'],
                ],
              ),
            ],
          ),
        );
        await tester.pumpWidget(buildSubject());
        expect(find.text('Video Replies'), findsOneWidget);
        expect(find.byType(ProfileTabThumbnail), findsOneWidget);
      });

      testWidgets('sizes each video reply tile from its dimensions', (
        tester,
      ) async {
        when(() => mockBloc.state).thenReturn(
          ProfileCommentsState(
            status: ProfileCommentsStatus.success,
            videoReplies: [
              _createVideoComment(
                id: 'v1',
              ).copyWith(videoDimensions: '480x480'),
              _createVideoComment(
                id: 'v2',
              ).copyWith(videoDimensions: '1080x1920'),
            ],
          ),
        );

        await tester.pumpWidget(buildSubject());

        final tiles = find.byType(ProfileTabThumbnail);
        final square = tester.getSize(tiles.at(0));
        final vertical = tester.getSize(tiles.at(1));
        expect(square.height, moreOrLessEquals(square.width));
        expect(vertical.height, moreOrLessEquals(vertical.width * 3 / 2));
      });

      testWidgets('text comments section when text comments exist', (
        tester,
      ) async {
        when(() => mockBloc.state).thenReturn(
          ProfileCommentsState(
            status: ProfileCommentsStatus.success,
            textComments: [
              _createTextComment(id: 't1'),
              _createTextComment(id: 't2'),
            ],
          ),
        );

        await tester.pumpWidget(buildSubject());

        expect(find.text('Comments'), findsOneWidget);
        expect(find.text('Text comment t1'), findsOneWidget);
        expect(find.text('Text comment t2'), findsOneWidget);
      });

      testWidgets('a sticker comment as its sticker', (tester) async {
        when(() => mockBloc.state).thenReturn(
          ProfileCommentsState(
            status: ProfileCommentsStatus.success,
            textComments: [
              _createTextComment(
                id: 't1',
                content: ':balloon_dog:',
              ).copyWith(
                emojiTags: [
                  DmSticker.emojiTagFor(DivineStickerName.balloonDog),
                ],
              ),
            ],
          ),
        );

        await tester.pumpWidget(buildSubject());

        expect(find.byType(DmStickerImage), findsOneWidget);
        expect(find.text(':balloon_dog:'), findsNothing);
      });

      testWidgets('linkifies Nostr profile references in text comments', (
        tester,
      ) async {
        const mentionedPubkey =
            'dddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddd';
        final mentionedNpub = NostrKeyUtils.encodePubKey(mentionedPubkey);
        when(() => mockBloc.state).thenReturn(
          ProfileCommentsState(
            status: ProfileCommentsStatus.success,
            textComments: [
              _createTextComment(
                id: 't1',
                content: 'hi nostr:$mentionedNpub',
              ),
            ],
          ),
        );

        await tester.pumpWidget(
          buildSubject(
            overrides: [
              userProfileReactiveProvider(mentionedPubkey).overrideWith(
                (ref) => Stream.value(
                  UserProfile(
                    pubkey: mentionedPubkey,
                    displayName: 'Alice',
                    rawData: const {},
                    createdAt: DateTime(2026),
                    eventId: 'eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee',
                  ),
                ),
              ),
            ],
          ),
        );
        await tester.pump();

        expect(find.byType(LinkifiedText), findsOneWidget);
        expect(find.text('hi @Alice', findRichText: true), findsOneWidget);
        expect(find.textContaining('nostr:$mentionedNpub'), findsNothing);
        final text = tester.widget<Text>(
          find.descendant(
            of: find.byType(LinkifiedText),
            matching: find.byType(Text),
          ),
        );
        final mention = (text.textSpan! as TextSpan).children!
            .cast<TextSpan>()
            .firstWhere((span) => span.text == '@Alice');
        expect(mention.style?.decoration, TextDecoration.underline);
        expect(mention.style?.decorationColor, VineTheme.darkColors.link);
      });

      testWidgets('both sections when both types exist', (tester) async {
        when(() => mockBloc.state).thenReturn(
          ProfileCommentsState(
            status: ProfileCommentsStatus.success,
            videoReplies: [_createVideoComment(id: 'v1')],
            textComments: [_createTextComment(id: 't1')],
          ),
        );

        await tester.pumpWidget(buildSubject());

        expect(find.text('Video Replies'), findsOneWidget);
        expect(find.text('Comments'), findsOneWidget);
      });

      testWidgets('ends with the bottom safe area', (tester) async {
        when(() => mockBloc.state).thenReturn(
          ProfileCommentsState(
            status: ProfileCommentsStatus.success,
            videoReplies: [_createVideoComment(id: 'v1')],
            textComments: [
              for (var i = 0; i < 30; i++)
                _createTextComment(id: 't$i', createdAtSeconds: 1700000000 - i),
            ],
          ),
        );

        await tester.pumpWidget(buildSubject());
        final scrollable = find.descendant(
          of: find.byType(CustomScrollView),
          matching: find.byType(Scrollable),
        );
        final withoutInset = tester
            .state<ScrollableState>(scrollable)
            .position
            .maxScrollExtent;
        expect(withoutInset, greaterThan(0));

        const bottomInset = 34.0;
        tester.view.viewPadding = FakeViewPadding(
          bottom: bottomInset * tester.view.devicePixelRatio,
        );
        addTearDown(tester.view.resetViewPadding);
        await tester.pumpAndSettle();

        // The last row can be scrolled clear of the home indicator.
        expect(
          tester.state<ScrollableState>(scrollable).position.maxScrollExtent,
          moreOrLessEquals(withoutInset + bottomInset, epsilon: 1),
        );
      });

      testWidgets('bottom loading indicator when loading more', (tester) async {
        when(() => mockBloc.state).thenReturn(
          ProfileCommentsState(
            status: ProfileCommentsStatus.success,
            textComments: [_createTextComment(id: 't1')],
            isLoadingMore: true,
          ),
        );

        await tester.pumpWidget(buildSubject());

        // One for the bottom loading indicator
        expect(find.byType(BrandedLoadingIndicator), findsOneWidget);
      });
    });

    group('interactions', () {
      group('at the end of the list', () {
        late StreamController<ProfileCommentsState> states;

        setUp(() {
          states = StreamController<ProfileCommentsState>();
          addTearDown(states.close);
          whenListen(
            mockBloc,
            states.stream,
            initialState: ProfileCommentsState(
              status: ProfileCommentsStatus.success,
              textComments: [_createTextComment(id: 't1')],
              isLoadingMore: true,
              paginationCursor: DateTime(2026, 2),
            ),
          );
        });

        testWidgets('asks for the next page once one arrived', (tester) async {
          await tester.pumpWidget(buildSubject());

          states.add(
            ProfileCommentsState(
              status: ProfileCommentsStatus.success,
              textComments: [
                _createTextComment(id: 't1'),
                _createTextComment(id: 't2'),
              ],
              paginationCursor: DateTime(2026),
            ),
          );
          await tester.pump();
          await tester.pump();

          verify(
            () => mockBloc.add(const ProfileCommentsLoadMoreRequested()),
          ).called(1);
        });

        testWidgets('asks for nothing while the viewer is above the end', (
          tester,
        ) async {
          await tester.pumpWidget(buildSubject());

          states.add(
            ProfileCommentsState(
              status: ProfileCommentsStatus.success,
              textComments: [
                for (var i = 0; i < 40; i++) _createTextComment(id: 't$i'),
              ],
              paginationCursor: DateTime(2026),
            ),
          );
          await tester.pump();
          await tester.pump();

          verifyNever(
            () => mockBloc.add(const ProfileCommentsLoadMoreRequested()),
          );
        });

        testWidgets('asks for the next page before it shows an empty list', (
          tester,
        ) async {
          await tester.pumpWidget(buildSubject());

          states.add(
            ProfileCommentsState(
              status: ProfileCommentsStatus.success,
              paginationCursor: DateTime(2026),
            ),
          );
          await tester.idle();

          verify(
            () => mockBloc.add(const ProfileCommentsLoadMoreRequested()),
          ).called(1);
        });

        testWidgets('resumes a filtered page after an unchanged refresh', (
          tester,
        ) async {
          await tester.pumpWidget(buildSubject());
          final page = ProfileCommentsState(
            status: ProfileCommentsStatus.success,
            paginationCursor: DateTime(2026, 2),
            activityCursor: 'next',
          );
          states.add(page.copyWith(isLoadingMore: true));
          await tester.pump();
          states.add(page.copyWith(status: ProfileCommentsStatus.loading));
          await tester.pump();
          verifyNever(
            () => mockBloc.add(const ProfileCommentsLoadMoreRequested()),
          );
          states.add(page);
          await tester.pump();
          await tester.pump();
          verify(
            () => mockBloc.add(const ProfileCommentsLoadMoreRequested()),
          ).called(1);
        });

        testWidgets('continues a filtered page within the same second', (
          tester,
        ) async {
          await tester.pumpWidget(buildSubject());
          states.add(
            ProfileCommentsState(
              status: ProfileCommentsStatus.success,
              textComments: [_createTextComment(id: 't1')],
              paginationCursor: DateTime(2026, 2),
              activityCursor: 'next',
            ),
          );
          await tester.pump();
          await tester.pump();
          verify(
            () => mockBloc.add(const ProfileCommentsLoadMoreRequested()),
          ).called(1);
        });

        testWidgets('asks once more for a page a relay left unanswered', (
          tester,
        ) async {
          await tester.pumpWidget(buildSubject());

          for (final unansweredPages in [1, 2]) {
            states.add(
              ProfileCommentsState(
                status: ProfileCommentsStatus.success,
                textComments: [_createTextComment(id: 't1')],
                paginationCursor: DateTime(2026, 2),
                unansweredPages: unansweredPages,
              ),
            );
            await tester.pump();
            await tester.pump();
          }

          verify(
            () => mockBloc.add(const ProfileCommentsLoadMoreRequested()),
          ).called(1);
        });

        testWidgets('refills a page cleared by late author deletions', (
          tester,
        ) async {
          await tester.pumpWidget(buildSubject());
          final page = ProfileCommentsState(
            status: ProfileCommentsStatus.success,
            textComments: List.generate(
              30,
              (i) => _createTextComment(id: 'reply-$i'),
            ),
            paginationCursor: DateTime(2026, 2),
          );
          states.add(page);
          await tester.pump();
          await tester.pump();
          verifyNever(
            () => mockBloc.add(const ProfileCommentsLoadMoreRequested()),
          );

          states.add(page.copyWith(textComments: const []));
          await tester.pump();
          await tester.pump();
          verify(
            () => mockBloc.add(const ProfileCommentsLoadMoreRequested()),
          ).called(1);
        });

        testWidgets(
          'asks for nothing after a failed page that found a deletion',
          (tester) async {
            await tester.pumpWidget(buildSubject());
            final shown = ProfileCommentsState(
              status: ProfileCommentsStatus.success,
              textComments: [
                _createTextComment(id: 't1'),
                _createTextComment(id: 't2'),
              ],
              isLoadingMore: true,
              paginationCursor: DateTime(2026, 2),
            );
            states.add(shown);
            await tester.pump();

            states.add(
              shown.copyWith(
                isLoadingMore: false,
                textComments: [_createTextComment(id: 't1')],
              ),
            );
            await tester.pump();
            await tester.pump();

            verifyNever(
              () => mockBloc.add(const ProfileCommentsLoadMoreRequested()),
            );
          },
        );

        testWidgets('asks for nothing after a page that failed', (
          tester,
        ) async {
          await tester.pumpWidget(buildSubject());

          states.add(
            ProfileCommentsState(
              status: ProfileCommentsStatus.success,
              textComments: [_createTextComment(id: 't1')],
              paginationCursor: DateTime(2026, 2),
            ),
          );
          await tester.pump();
          await tester.pump();

          expect(find.byType(BrandedLoadingIndicator), findsNothing);
          verifyNever(
            () => mockBloc.add(const ProfileCommentsLoadMoreRequested()),
          );
        });

        testWidgets(
          'asks for the next page when a refresh settles at the same cursor',
          (tester) async {
            await tester.pumpWidget(buildSubject());

            states.add(
              ProfileCommentsState(
                status: ProfileCommentsStatus.loading,
                textComments: [_createTextComment(id: 't1')],
                paginationCursor: DateTime(2026, 2),
              ),
            );
            await tester.pump();

            states.add(
              ProfileCommentsState(
                status: ProfileCommentsStatus.success,
                textComments: [_createTextComment(id: 't1')],
                paginationCursor: DateTime(2026, 2),
              ),
            );
            await tester.pump();
            await tester.pump();

            verify(
              () => mockBloc.add(const ProfileCommentsLoadMoreRequested()),
            ).called(1);
          },
        );
      });

      testWidgets('asks for the next page of a list it opens with', (
        tester,
      ) async {
        when(() => mockBloc.state).thenReturn(
          ProfileCommentsState(
            status: ProfileCommentsStatus.success,
            textComments: [_createTextComment(id: 't1')],
          ),
        );

        await tester.pumpWidget(buildSubject());

        verify(
          () => mockBloc.add(const ProfileCommentsLoadMoreRequested()),
        ).called(1);
      });

      testWidgets('dispatches load more when scrolled near bottom', (
        tester,
      ) async {
        final manyComments = List.generate(
          40,
          (i) =>
              _createTextComment(id: 't$i', createdAtSeconds: 1700000000 - i),
        );

        when(() => mockBloc.state).thenReturn(
          ProfileCommentsState(
            status: ProfileCommentsStatus.success,
            textComments: manyComments,
          ),
        );

        await tester.pumpWidget(buildNestedScrollSubject());

        await tester.drag(
          find.byType(CustomScrollView).last,
          const Offset(0, -5000),
        );
        await tester.pumpAndSettle();

        verify(
          () => mockBloc.add(const ProfileCommentsLoadMoreRequested()),
        ).called(greaterThanOrEqualTo(1));
      });

      testWidgets('navigates to video when text comment is tapped', (
        tester,
      ) async {
        when(() => mockBloc.state).thenReturn(
          ProfileCommentsState(
            status: ProfileCommentsStatus.success,
            textComments: [_createTextComment(id: 't1')],
          ),
        );

        await tester.pumpWidget(buildSubject(goRouter: mockGoRouter));

        await tester.tap(find.text('Text comment t1'));
        await tester.pumpAndSettle();

        verify(
          () => mockGoRouter.push<void>('/video/$_testRootEventId'),
        ).called(1);
      });

      testWidgets('navigates to video when video reply tile is tapped', (
        tester,
      ) async {
        when(() => mockBloc.state).thenReturn(
          ProfileCommentsState(
            status: ProfileCommentsStatus.success,
            videoReplies: [_createVideoComment(id: 'v1')],
          ),
        );

        await tester.pumpWidget(buildSubject(goRouter: mockGoRouter));

        await tester.tap(find.byType(GestureDetector).first);
        await tester.pumpAndSettle();

        verify(
          () => mockGoRouter.push<void>('/video/$_testRootEventId'),
        ).called(1);
      });
    });

    group('scroll coordination with NestedScrollView', () {
      testWidgets(
        'keeps its scroll position measured when replies replace the loading '
        'state',
        (tester) async {
          final states = StreamController<ProfileCommentsState>.broadcast();
          addTearDown(states.close);
          whenListen(
            mockBloc,
            states.stream,
            initialState: const ProfileCommentsState(
              status: ProfileCommentsStatus.loading,
            ),
          );
          await tester.pumpWidget(buildSubject());
          final controller = PrimaryScrollController.of(
            tester.element(find.byType(ProfileCommentsGrid)),
          );
          expect(controller.position.hasContentDimensions, isTrue);

          states.add(
            ProfileCommentsState(
              status: ProfileCommentsStatus.success,
              videoReplies: [_createVideoComment(id: 'v1')],
            ),
          );
          // A fling in the profile's NestedScrollView can read this position
          // before the tab is laid out again, so stop the frame after build.
          await tester.pump(Duration.zero, EnginePhase.build);

          expect(controller.positions, hasLength(1));
          expect(controller.position.hasContentDimensions, isTrue);
          await tester.pump();
          expect(
            find.text(
              lookupAppLocalizations(
                const Locale('en'),
              ).profileVideoRepliesSection,
            ),
            findsOneWidget,
          );
        },
      );

      testWidgets(
        'uses PrimaryScrollController from NestedScrollView ancestor',
        (tester) async {
          when(() => mockBloc.state).thenReturn(
            ProfileCommentsState(
              status: ProfileCommentsStatus.success,
              textComments: [
                _createTextComment(id: 't1'),
                _createTextComment(id: 't2'),
              ],
            ),
          );

          await tester.pumpWidget(
            MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              theme: VineTheme.theme,
              home: Scaffold(
                body: NestedScrollView(
                  headerSliverBuilder: (context, innerBoxIsScrolled) => [
                    const SliverToBoxAdapter(child: SizedBox(height: 200)),
                  ],
                  body: BlocProvider<ProfileCommentsBloc>.value(
                    value: mockBloc,
                    child: const ProfileCommentsGrid(isOwnProfile: true),
                  ),
                ),
              ),
            ),
          );

          expect(find.byType(ProfileCommentsGrid), findsOneWidget);

          final customScrollView = tester.widget<CustomScrollView>(
            find.byType(CustomScrollView).last,
          );
          expect(customScrollView.controller, isNull);
        },
      );

      testWidgets('header scrolls away when scrolling inside the grid', (
        tester,
      ) async {
        final manyComments = List.generate(
          30,
          (i) =>
              _createTextComment(id: 't$i', createdAtSeconds: 1700000000 - i),
        );

        when(() => mockBloc.state).thenReturn(
          ProfileCommentsState(
            status: ProfileCommentsStatus.success,
            textComments: manyComments,
          ),
        );

        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: VineTheme.theme,
            home: Scaffold(
              body: NestedScrollView(
                headerSliverBuilder: (context, innerBoxIsScrolled) => [
                  const SliverToBoxAdapter(
                    child: SizedBox(
                      height: 200,
                      child: ColoredBox(
                        color: Colors.red,
                        child: Center(child: Text('Header')),
                      ),
                    ),
                  ),
                ],
                body: BlocProvider<ProfileCommentsBloc>.value(
                  value: mockBloc,
                  child: const ProfileCommentsGrid(isOwnProfile: true),
                ),
              ),
            ),
          ),
        );

        expect(find.text('Header'), findsOneWidget);

        await tester.drag(
          find.byType(CustomScrollView).last,
          const Offset(0, -300),
        );
        await tester.pumpAndSettle();

        // Header should have scrolled off screen (clipped from tree)
        expect(find.text('Header'), findsNothing);
      });
    });

    group('accessibility', () {
      testWidgets('video reply tiles announce a name and act as buttons', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        when(() => mockBloc.state).thenReturn(
          ProfileCommentsState(
            status: ProfileCommentsStatus.success,
            videoReplies: [_createVideoComment(id: 'v1')],
          ),
        );

        await tester.pumpWidget(buildSubject());
        await tester.pump();

        final l10n = lookupAppLocalizations(const Locale('en'));
        final data = tester
            .getSemantics(
              find.bySemanticsLabel(l10n.profileVideoThumbnailLabel(1)),
            )
            .getSemanticsData();

        expect(data.flagsCollection.isButton, isTrue);
        expect(data.hasAction(SemanticsAction.tap), isTrue);

        handle.dispose();
      });

      testWidgets('comment cards are buttons and read their text once', (
        tester,
      ) async {
        final handle = tester.ensureSemantics();
        when(() => mockBloc.state).thenReturn(
          ProfileCommentsState(
            status: ProfileCommentsStatus.success,
            textComments: [_createTextComment(id: 't1')],
          ),
        );

        await tester.pumpWidget(buildSubject());
        await tester.pump();

        final data = tester
            .getSemantics(find.text('Text comment t1'))
            .getSemanticsData();

        // The card carries no explicit label on purpose: Semantics(label:) is
        // prepended to the child's label rather than replacing it, so one
        // would make a screen reader read the comment twice.
        expect(data.flagsCollection.isButton, isTrue);
        expect(
          'Text comment t1'.allMatches(data.label).length,
          1,
          reason: 'comment text must be announced once, not duplicated',
        );

        handle.dispose();
      });
    });
  });
}
