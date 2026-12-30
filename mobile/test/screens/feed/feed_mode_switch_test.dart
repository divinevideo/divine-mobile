// ABOUTME: Widget tests for FeedModeSwitch
// ABOUTME: Tests feed source labels, tap interactions, and bottom sheet selection

import 'package:bloc_test/bloc_test.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hashtag_subscription_repository/hashtag_subscription_repository.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/video_feed/video_feed_bloc.dart';
import 'package:openvine/blocs/video_volume/video_volume_cubit.dart';
import 'package:openvine/features/social_return/following_catch_up.dart';
import 'package:openvine/features/social_return/social_return.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/overlay_visibility_provider.dart';
import 'package:openvine/screens/feed/feed_immersive_cubit.dart';
import 'package:openvine/screens/feed/feed_mode_switch.dart';
import 'package:openvine/screens/feed/feed_settings_menu.dart';
import 'package:openvine/ui/desktop/desktop_layout.dart';
import 'package:openvine/widgets/video_feed_item/feed_immersive_chrome.dart';
import 'package:people_lists_repository/people_lists_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/test_provider_overrides.dart';

class _MockVideoFeedBloc extends MockBloc<VideoFeedEvent, VideoFeedBlocState>
    implements VideoFeedBloc {}

class _MockVideoVolumeCubit extends MockCubit<VideoVolumeState>
    implements VideoVolumeCubit {}

void main() {
  group(FeedModeSwitch, () {
    late _MockVideoFeedBloc mockBloc;
    late _MockVideoVolumeCubit mockVolumeCubit;
    late AppLocalizations l10n;

    setUp(() {
      mockBloc = _MockVideoFeedBloc();
      mockVolumeCubit = _MockVideoVolumeCubit();
      when(() => mockVolumeCubit.state).thenReturn(const VideoVolumeState());
    });

    setUpAll(() {
      registerFallbackValue(
        const VideoFeedSourceChanged(VideoFeedSource.forYou()),
      );
      l10n = lookupAppLocalizations(const Locale('en'));
    });

    tearDown(() async {
      await mockBloc.close();
      await mockVolumeCubit.close();
    });

    Widget createTestWidget({
      // The harness accepts both Riverpod override generations used here.
      // ignore: strict_raw_type
      List overrides = const [],
      bool isPreviewMode = false,
      Widget? catchUp,
    }) {
      return ProviderScope(
        overrides: overrides.cast(),
        child: MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Stack(
              children: [
                MultiBlocProvider(
                  providers: [
                    BlocProvider<VideoFeedBloc>.value(value: mockBloc),
                    BlocProvider<VideoVolumeCubit>.value(
                      value: mockVolumeCubit,
                    ),
                  ],
                  child: FeedModeSwitch(
                    isPreviewMode: isPreviewMode,
                    catchUp: catchUp,
                  ),
                ),
              ],
            ),
          ),
        ),
      );
    }

    CuratedList curatedList({
      required String id,
      required String name,
      String? pubkey,
    }) {
      final now = DateTime(2026);
      return CuratedList(
        id: id,
        pubkey: pubkey,
        name: name,
        videoEventIds: const [],
        createdAt: now,
        updatedAt: now,
      );
    }

    // Full-length 64-char pubkeys — never truncate.
    final listOwner = 'a' * 64;
    final otherListOwner = 'b' * 64;

    testWidgets('catch-up rechecks visibility after selection and can reset', (
      tester,
    ) async {
      final seconds = DateTime.now().millisecondsSinceEpoch ~/ 1000;
      final video = VideoEvent(
        id: 'f' * 64,
        pubkey: otherListOwner,
        createdAt: seconds - 10,
        content: '',
        timestamp: DateTime.now(),
        videoUrl: 'https://example.test/video.mp4',
      );
      final key = FollowingVisits.key(listOwner);
      SharedPreferences.setMockInitialValues({key: seconds - 60});
      final prefs = await SharedPreferences.getInstance();
      when(() => mockBloc.state).thenReturn(
        VideoFeedBlocState(
          status: VideoFeedStatus.success,
          mode: FeedMode.following,
          videos: [video],
        ),
      );
      when(() => mockBloc.isClosed).thenReturn(false);
      var hidden = false;
      final opened = <int>[];
      await tester.pumpWidget(
        createTestWidget(
          catchUp: FollowingCatchUp(
            owner: listOwner,
            visits: FollowingVisits(prefs),
            hidden: (_) => hidden,
            open: opened.add,
          ),
        ),
      );
      await tester.pumpAndSettle();
      Future<void> tapClock() async {
        await tester.tap(find.byType(DivineIconButton).first);
        await tester.pumpAndSettle();
      }

      await tapClock();
      await tester.tap(find.text(l10n.feedFollowingCatchUpVideo('1')));
      await tester.pumpAndSettle();
      expect(opened, [0]);
      await tapClock();
      hidden = true;
      await tester.tap(find.text(l10n.feedFollowingCatchUpVideo('1')));
      await tester.pumpAndSettle();
      expect(opened, [0]);
      await tapClock();
      expect(find.text(l10n.feedFollowingCaughtUp), findsOneWidget);
      await tester.tap(find.text(l10n.feedFollowingReset));
      await tester.pumpAndSettle();
      expect(prefs.containsKey(key), isFalse);
    });

    PeopleListSearchResult peopleList({
      required String id,
      required String name,
      String? ownerPubkey,
    }) {
      final now = DateTime.utc(2026);
      return PeopleListSearchResult(
        ownerPubkey: ownerPubkey ?? listOwner,
        list: UserList(
          id: id,
          name: name,
          pubkeys: const [],
          createdAt: now,
          updatedAt: now,
          isEditable: false,
        ),
      );
    }

    VideoEvent video({required String id}) {
      return VideoEvent(
        id: id,
        pubkey: 'd4e5f6789012345678901234567890abcdef123456789012345678901234a1b2c3',
        createdAt: 1700000000,
        content: 'Test video',
        timestamp: DateTime.fromMillisecondsSinceEpoch(1700000000 * 1000),
        videoUrl: 'https://example.com/video.mp4',
      );
    }

    group('Tap Target', () {
      Future<void> pumpDefault(WidgetTester tester) async {
        when(
          () => mockBloc.state,
        ).thenReturn(const VideoFeedBlocState(status: VideoFeedStatus.success));
        await tester.pumpWidget(createTestWidget());
        await tester.pump();
      }

      Finder labelTarget() => find
          .ancestor(
            of: find.text(l10n.feedModeForYou),
            matching: find.byType(GestureDetector),
          )
          .first;

      testWidgets('meets the Android tap target guideline', (tester) async {
        final handle = tester.ensureSemantics();
        await pumpDefault(tester);

        await expectLater(tester, meetsGuideline(androidTapTargetGuideline));
        handle.dispose();
      });

      testWidgets('does not grow the live header beyond its settings target', (
        tester,
      ) async {
        await pumpDefault(tester);

        final headerRow = find
            .ancestor(
              of: find.byType(FeedSettingsMenu),
              matching: find.byType(Row),
            )
            .first;
        expect(tester.getSize(headerRow).height, kMinInteractiveDimension);
      });

      testWidgets('shows the label where the live feed has it in preview '
          'mode', (tester) async {
        await pumpDefault(tester);
        final live = tester.getRect(find.text(l10n.feedModeForYou));

        await tester.pumpWidget(createTestWidget(isPreviewMode: true));
        await tester.pump();

        expect(tester.getRect(find.text(l10n.feedModeForYou)), live);
      });

      testWidgets('does not reserve a tap target in preview mode', (
        tester,
      ) async {
        await tester.pumpWidget(createTestWidget(isPreviewMode: true));

        expect(
          tester.getSize(labelTarget()).height,
          lessThan(kMinInteractiveDimension),
        );
      });
    });

    group('in the desktop layout', () {
      Future<void> pumpDesktop(WidgetTester tester) async {
        when(
          () => mockBloc.state,
        ).thenReturn(const VideoFeedBlocState(status: VideoFeedStatus.success));
        await tester.pumpWidget(
          DesktopLayoutScope(isActive: true, child: createTestWidget()),
        );
        await tester.pump();
      }

      testWidgets('lists the sources in a menu under the label, not a sheet', (
        tester,
      ) async {
        await pumpDesktop(tester);
        expect(find.text(l10n.feedModeClassics), findsNothing);

        await tester.tap(find.text(l10n.feedModeForYou));
        await tester.pumpAndSettle();

        expect(find.byType(BottomSheet), findsNothing);
        expect(find.text(l10n.feedModeClassics), findsOneWidget);
        expect(find.text(l10n.manageHashtags), findsOneWidget);
        // Only the current source is ticked.
        expect(
          tester
              .widgetList<DivineIcon>(find.byType(DivineIcon))
              .where((icon) => icon.icon == DivineIconName.check),
          hasLength(1),
        );
      });

      testWidgets('choosing a source switches to it and closes the menu', (
        tester,
      ) async {
        await pumpDesktop(tester);
        await tester.tap(find.text(l10n.feedModeForYou));
        await tester.pumpAndSettle();

        await tester.tap(find.text(l10n.feedModeClassics));
        await tester.pumpAndSettle();

        verify(
          () => mockBloc.add(
            const VideoFeedSourceChanged(VideoFeedSource.classic()),
          ),
        ).called(1);
        expect(find.text(l10n.manageHashtags), findsNothing);
      });
    });

    group('Feed Source Labels', () {
      testWidgets('displays "For You" label for the default home source', (
        tester,
      ) async {
        when(
          () => mockBloc.state,
        ).thenReturn(const VideoFeedBlocState(status: VideoFeedStatus.success));
        await tester.pumpWidget(createTestWidget());

        expect(find.text(l10n.feedModeForYou), findsOneWidget);
      });

      testWidgets('displays "Classics" label for the classic source', (
        tester,
      ) async {
        when(() => mockBloc.state).thenReturn(
          const VideoFeedBlocState(
            status: VideoFeedStatus.success,
            source: VideoFeedSource.classic(),
          ),
        );
        await tester.pumpWidget(createTestWidget());

        expect(find.text(l10n.feedModeClassics), findsOneWidget);
      });

      testWidgets('displays selected subscribed-list name for list source', (
        tester,
      ) async {
        when(() => mockBloc.state).thenReturn(
          VideoFeedBlocState(
            status: VideoFeedStatus.success,
            source: const VideoFeedSource.subscribedList(
              listId: ':best',
              listName: 'Best Vines',
            ),
            subscribedLists: [curatedList(id: 'best', name: 'Best Vines')],
          ),
        );
        await tester.pumpWidget(createTestWidget());

        expect(find.text('Best Vines'), findsOneWidget);
      });

      testWidgets(
        "displays a followed people list's current name for its source",
        (tester) async {
          when(() => mockBloc.state).thenReturn(
            VideoFeedBlocState(
              status: VideoFeedStatus.success,
              source: VideoFeedSource.peopleList(
                listId: 'crew',
                listName: 'Crew',
                listOwnerPubkey: listOwner,
              ),
              // Renamed by its owner since it was selected.
              followedPeopleLists: [peopleList(id: 'crew', name: 'The Crew')],
            ),
          );
          await tester.pumpWidget(createTestWidget());

          expect(find.text('The Crew'), findsOneWidget);
          expect(find.text('Crew'), findsNothing);
        },
      );

      testWidgets(
        'keeps the selected name for a people list no longer in the follows',
        (tester) async {
          when(() => mockBloc.state).thenReturn(
            VideoFeedBlocState(
              status: VideoFeedStatus.success,
              source: VideoFeedSource.peopleList(
                listId: 'crew',
                listName: 'Crew',
                listOwnerPubkey: listOwner,
              ),
            ),
          );
          await tester.pumpWidget(createTestWidget());

          expect(find.text('Crew'), findsOneWidget);
        },
      );
    });

    group('Label Width', () {
      testWidgets('extends a long label up to 16pt before the settings menu', (
        tester,
      ) async {
        tester.view.physicalSize = const Size(402, 874);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        const longName =
            'A subscribed list with a name far too long to fit on one row';
        when(() => mockBloc.state).thenReturn(
          VideoFeedBlocState(
            status: VideoFeedStatus.success,
            source: const VideoFeedSource.subscribedList(
              listId: 'long',
              listName: longName,
            ),
            subscribedLists: [curatedList(id: 'long', name: longName)],
          ),
        );
        await tester.pumpWidget(createTestWidget());

        final caret = find.descendant(
          of: find
              .ancestor(
                of: find.text(longName),
                matching: find.byType(GestureDetector),
              )
              .first,
          matching: find.byType(ShadowedDivineIcon),
        );
        final menuLeft = tester.getRect(find.byType(FeedSettingsMenu)).left;

        expect(tester.getRect(caret).right, equals(menuLeft - 16));
      });
    });

    group('Feed Settings', () {
      testWidgets('does not show owner actions in the feed settings popover', (
        tester,
      ) async {
        final firstVideo = video(
          id: 'a1b2c3d4e5f6789012345678901234567890abcdef123456789012345678901234',
        );
        final activeVideo = video(
          id: 'b2c3d4e5f6789012345678901234567890abcdef123456789012345678901234a1',
        );
        when(() => mockBloc.state).thenReturn(
          VideoFeedBlocState(
            status: VideoFeedStatus.success,
            videos: [firstVideo, activeVideo],
            currentIndex: 1,
          ),
        );
        final mockAuth = createMockAuthService();
        when(() => mockAuth.currentPublicKeyHex).thenReturn(activeVideo.pubkey);

        await tester.pumpWidget(
          createTestWidget(
            overrides: getStandardTestOverrides(mockAuthService: mockAuth),
          ),
        );

        await tester.tap(find.bySemanticsLabel(l10n.videoSettingsMenuOpen));
        await tester.pump();

        expect(find.text(l10n.shareMenuEditVideo), findsNothing);
        expect(find.text(l10n.shareMenuDeleteVideo), findsNothing);
      });
    });

    group('Tap Interaction', () {
      testWidgets('opens VineBottomSheet on tap', (tester) async {
        when(() => mockBloc.state).thenReturn(
          const VideoFeedBlocState(
            status: VideoFeedStatus.success,
            source: VideoFeedSource.forYou(),
          ),
        );
        await tester.pumpWidget(createTestWidget());

        await tester.tap(find.text(l10n.feedModeForYou));
        await tester.pumpAndSettle();

        expect(find.byType(VineBottomSheet), findsOneWidget);
      });

      testWidgets(
        'dropdown shows For You, Following, New, Classics, and subscribed lists',
        (tester) async {
          when(() => mockBloc.state).thenReturn(
            VideoFeedBlocState(
              status: VideoFeedStatus.success,
              source: const VideoFeedSource.forYou(),
              subscribedLists: [curatedList(id: 'best', name: 'Best Vines')],
            ),
          );
          await tester.pumpWidget(createTestWidget());

          await tester.tap(find.text(l10n.feedModeForYou));
          await tester.pumpAndSettle();

          expect(find.text(l10n.feedModeForYou), findsWidgets);
          expect(find.text(l10n.feedModeFollowing), findsOneWidget);
          expect(find.text(l10n.feedModeNew), findsOneWidget);
          expect(find.text(l10n.feedModeClassics), findsOneWidget);
          expect(find.text('Best Vines'), findsOneWidget);
        },
      );

      testWidgets('dispatches VideoFeedSourceChanged when For You selected', (
        tester,
      ) async {
        when(() => mockBloc.state).thenReturn(
          const VideoFeedBlocState(
            status: VideoFeedStatus.success,
            source: VideoFeedSource.following(),
          ),
        );
        await tester.pumpWidget(createTestWidget());

        await tester.tap(find.text(l10n.feedModeFollowing));
        await tester.pumpAndSettle();

        await tester.tap(find.text(l10n.feedModeForYou));
        await tester.pumpAndSettle();

        verify(
          () => mockBloc.add(
            const VideoFeedSourceChanged(VideoFeedSource.forYou()),
          ),
        ).called(1);
      });

      testWidgets('dispatches VideoFeedSourceChanged when following selected', (
        tester,
      ) async {
        when(() => mockBloc.state).thenReturn(
          const VideoFeedBlocState(
            status: VideoFeedStatus.success,
            source: VideoFeedSource.forYou(),
          ),
        );
        await tester.pumpWidget(createTestWidget());

        await tester.tap(find.text(l10n.feedModeForYou));
        await tester.pumpAndSettle();

        await tester.tap(find.text(l10n.feedModeFollowing));
        await tester.pumpAndSettle();

        verify(
          () => mockBloc.add(
            const VideoFeedSourceChanged(VideoFeedSource.following()),
          ),
        ).called(1);
      });

      testWidgets('dispatches VideoFeedSourceChanged when New selected', (
        tester,
      ) async {
        when(() => mockBloc.state).thenReturn(
          const VideoFeedBlocState(
            status: VideoFeedStatus.success,
            source: VideoFeedSource.forYou(),
          ),
        );
        await tester.pumpWidget(createTestWidget());

        await tester.tap(find.text(l10n.feedModeForYou));
        await tester.pumpAndSettle();

        await tester.tap(find.text(l10n.feedModeNew));
        await tester.pumpAndSettle();

        verify(
          () => mockBloc.add(
            const VideoFeedSourceChanged(VideoFeedSource.newVideos()),
          ),
        ).called(1);
      });

      testWidgets('dispatches VideoFeedSourceChanged when Classics selected', (
        tester,
      ) async {
        when(() => mockBloc.state).thenReturn(
          const VideoFeedBlocState(
            status: VideoFeedStatus.success,
            source: VideoFeedSource.forYou(),
          ),
        );
        await tester.pumpWidget(createTestWidget());

        await tester.tap(find.text(l10n.feedModeForYou));
        await tester.pumpAndSettle();

        await tester.tap(find.text(l10n.feedModeClassics));
        await tester.pumpAndSettle();

        verify(
          () => mockBloc.add(
            const VideoFeedSourceChanged(VideoFeedSource.classic()),
          ),
        ).called(1);
      });

      testWidgets(
        'dispatches VideoFeedSourceChanged when subscribed list selected',
        (tester) async {
          when(() => mockBloc.state).thenReturn(
            VideoFeedBlocState(
              status: VideoFeedStatus.success,
              source: const VideoFeedSource.forYou(),
              subscribedLists: [curatedList(id: 'best', name: 'Best Vines')],
            ),
          );
          await tester.pumpWidget(createTestWidget());

          await tester.tap(find.text(l10n.feedModeForYou));
          await tester.pumpAndSettle();

          await tester.tap(find.text('Best Vines'));
          await tester.pumpAndSettle();

          verify(
            () => mockBloc.add(
              const VideoFeedSourceChanged(
                VideoFeedSource.subscribedList(
                  listId: ':best',
                  listName: 'Best Vines',
                ),
              ),
            ),
          ).called(1);
        },
      );

      testWidgets('selects a followed hashtag from Home', (tester) async {
        final tag = HashtagSubscription.fromTag('LNIC');
        final state = VideoFeedBlocState(
          status: VideoFeedStatus.success,
          followedHashtags: [tag],
        );
        when(() => mockBloc.state).thenReturn(state);
        await tester.pumpWidget(
          createTestWidget(overrides: getStandardTestOverrides()),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('For You'));
        await tester.pumpAndSettle();
        expect(find.text('#LNIC'), findsOneWidget);
        expect(find.text('Manage hashtags'), findsOneWidget);
        await tester.tap(find.text('#LNIC'));
        await tester.pumpAndSettle();
        verify(
          () => mockBloc.add(
            const VideoFeedSourceChanged(
              VideoFeedSource.subscribedHashtag(
                hashtag: 'lnic',
                displayTag: 'LNIC',
              ),
            ),
          ),
        ).called(1);
      });

      testWidgets('scrolls a long list of followed hashtags', (tester) async {
        final state = VideoFeedBlocState(
          status: VideoFeedStatus.success,
          followedHashtags: List.generate(
            50,
            (i) => HashtagSubscription.fromTag('tag$i'),
          ),
        );
        when(() => mockBloc.state).thenReturn(state);
        await tester.pumpWidget(
          createTestWidget(overrides: getStandardTestOverrides()),
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('For You'));
        await tester.pumpAndSettle();
        await tester.scrollUntilVisible(find.text('#tag49'), 300);
        await tester.pumpAndSettle();
        await tester.tap(find.text('#tag49'));
        await tester.pumpAndSettle();
        verify(
          () => mockBloc.add(
            const VideoFeedSourceChanged(
              VideoFeedSource.subscribedHashtag(
                hashtag: 'tag49',
                displayTag: 'tag49',
              ),
            ),
          ),
        ).called(1);
      });

      testWidgets('does not dispatch event when bottom sheet dismissed', (
        tester,
      ) async {
        when(() => mockBloc.state).thenReturn(
          const VideoFeedBlocState(
            status: VideoFeedStatus.success,
            source: VideoFeedSource.forYou(),
          ),
        );
        await tester.pumpWidget(createTestWidget());

        await tester.tap(find.text(l10n.feedModeForYou));
        await tester.pumpAndSettle();

        // Dismiss by tapping outside (on the barrier).
        await tester.tapAt(const Offset(10, 10));
        await tester.pumpAndSettle();

        verifyNever(() => mockBloc.add(any()));
      });

      testWidgets('same name and d-tag options select distinct full authors', (
        tester,
      ) async {
        final a = curatedList(
          id: 'my_vine_list',
          name: 'Alice',
          pubkey: listOwner,
        );
        final b = curatedList(
          id: 'my_vine_list',
          name: 'Alice',
          pubkey: otherListOwner,
        );
        when(() => mockBloc.state).thenReturn(
          VideoFeedBlocState(
            status: VideoFeedStatus.success,
            source: const VideoFeedSource.forYou(),
            subscribedLists: [a, b],
          ),
        );
        await tester.pumpWidget(createTestWidget());
        for (var index = 0; index < 2; index++) {
          await tester.tap(find.text(l10n.feedModeForYou));
          await tester.pumpAndSettle();
          expect(find.text('Alice'), findsNWidgets(2));
          await tester.tap(find.text('Alice').at(index));
          await tester.pumpAndSettle();
        }
        final chosen = verify(
          () => mockBloc.add(captureAny()),
        ).captured.cast<VideoFeedSourceChanged>();
        expect(chosen, hasLength(2));
        // The second identical label must choose B, rather than aliasing A's
        // first option. This catches a menu whose two values use the bare d-tag.
        expect(chosen.last.source.listId, b.authorScopedId);
        expect(chosen.first.source.listId, a.authorScopedId);
      });

      testWidgets('rename label resolves selected full author only', (
        tester,
      ) async {
        final a = curatedList(
          id: 'my_vine_list',
          name: 'Other Alice',
          pubkey: listOwner,
        );
        final b = curatedList(
          id: 'my_vine_list',
          name: 'Renamed Alice',
          pubkey: otherListOwner,
        );
        when(() => mockBloc.state).thenReturn(
          VideoFeedBlocState(
            status: VideoFeedStatus.success,
            source: VideoFeedSource.subscribedList(
              listId: b.authorScopedId,
              listName: 'Old Alice',
            ),
            subscribedLists: [a, b],
          ),
        );
        await tester.pumpWidget(createTestWidget());
        expect(find.text('Renamed Alice'), findsOneWidget);
        expect(find.text('Other Alice'), findsNothing);
        expect(find.text('Old Alice'), findsNothing);
      });

      testWidgets('dropdown lists followed people lists after video lists', (
        tester,
      ) async {
        when(() => mockBloc.state).thenReturn(
          VideoFeedBlocState(
            status: VideoFeedStatus.success,
            source: const VideoFeedSource.forYou(),
            subscribedLists: [curatedList(id: 'best', name: 'Best Vines')],
            followedPeopleLists: [peopleList(id: 'crew', name: 'Crew')],
          ),
        );
        await tester.pumpWidget(createTestWidget());

        await tester.tap(find.text(l10n.feedModeForYou));
        await tester.pumpAndSettle();

        expect(find.text('Crew'), findsOneWidget);
        expect(
          tester.getTopLeft(find.text('Crew')).dy,
          greaterThan(tester.getTopLeft(find.text('Best Vines')).dy),
        );
      });

      testWidgets(
        'dispatches the people-list source of the owner that was tapped',
        (tester) async {
          when(() => mockBloc.state).thenReturn(
            VideoFeedBlocState(
              status: VideoFeedStatus.success,
              source: const VideoFeedSource.forYou(),
              // Two owners sharing a d tag: the id alone cannot tell them
              // apart.
              followedPeopleLists: [
                peopleList(id: 'friends', name: 'Friends of A'),
                peopleList(
                  id: 'friends',
                  name: 'Friends of B',
                  ownerPubkey: otherListOwner,
                ),
              ],
            ),
          );
          await tester.pumpWidget(createTestWidget());

          await tester.tap(find.text(l10n.feedModeForYou));
          await tester.pumpAndSettle();
          await tester.tap(find.text('Friends of B'));
          await tester.pumpAndSettle();

          verify(
            () => mockBloc.add(
              VideoFeedSourceChanged(
                VideoFeedSource.peopleList(
                  listId: 'friends',
                  listName: 'Friends of B',
                  listOwnerPubkey: otherListOwner,
                ),
              ),
            ),
          ).called(1);
        },
      );

      testWidgets('does not dispatch event when bottom sheet dismissed', (
        tester,
      ) async {
        when(() => mockBloc.state).thenReturn(
          const VideoFeedBlocState(
            status: VideoFeedStatus.success,
            source: VideoFeedSource.forYou(),
          ),
        );
        await tester.pumpWidget(createTestWidget());

        await tester.tap(find.text(l10n.feedModeForYou));
        await tester.pumpAndSettle();

        // Dismiss by tapping outside (on the barrier).
        await tester.tapAt(const Offset(10, 10));
        await tester.pumpAndSettle();

        verifyNever(() => mockBloc.add(any()));
      });

      testWidgets('pauses video playback while the mode sheet is open', (
        tester,
      ) async {
        // Regression: the mode sheet used to bypass the overlay-visibility
        // integration, so the video behind it kept playing.
        when(() => mockBloc.state).thenReturn(
          const VideoFeedBlocState(
            status: VideoFeedStatus.success,
            source: VideoFeedSource.forYou(),
          ),
        );
        await tester.pumpWidget(createTestWidget());

        final container = ProviderScope.containerOf(
          tester.element(find.byType(FeedModeSwitch)),
          listen: false,
        );

        await tester.tap(find.text(l10n.feedModeForYou));
        await tester.pumpAndSettle();

        expect(
          container.read(overlayVisibilityProvider).isBottomSheetOpen,
          isTrue,
        );

        await tester.tap(find.text(l10n.feedModeFollowing));
        await tester.pumpAndSettle();

        expect(
          container.read(overlayVisibilityProvider).isBottomSheetOpen,
          isFalse,
        );
      });

      testWidgets(
        'clears the pause flag when the mode sheet is dismissed without a '
        'selection',
        (tester) async {
          // Regression guard: dismissing via the scrim (no option tapped)
          // must still resume playback. The clear lives in the extension's
          // whenComplete, so it fires on cancel too — this pins that path.
          when(() => mockBloc.state).thenReturn(
            const VideoFeedBlocState(
              status: VideoFeedStatus.success,
              source: VideoFeedSource.forYou(),
            ),
          );
          await tester.pumpWidget(createTestWidget());

          final container = ProviderScope.containerOf(
            tester.element(find.byType(FeedModeSwitch)),
            listen: false,
          );

          await tester.tap(find.text(l10n.feedModeForYou));
          await tester.pumpAndSettle();

          expect(
            container.read(overlayVisibilityProvider).isBottomSheetOpen,
            isTrue,
          );

          // Dismiss by tapping outside (on the barrier), no option selected.
          await tester.tapAt(const Offset(10, 10));
          await tester.pumpAndSettle();

          expect(
            container.read(overlayVisibilityProvider).isBottomSheetOpen,
            isFalse,
          );
        },
      );
    });

    group('Tap Area Coverage', () {
      // Regression: before HitTestBehavior.opaque was set on the
      // GestureDetector, taps on the caret icon and the spacing gap
      // between label and caret fell through -- only the text label itself
      // responded.

      testWidgets(
        'opens bottom sheet when caret icon is tapped (not the text label)',
        (tester) async {
          when(() => mockBloc.state).thenReturn(
            const VideoFeedBlocState(
              status: VideoFeedStatus.success,
              source: VideoFeedSource.forYou(),
            ),
          );
          await tester.pumpWidget(createTestWidget());

          // The caret and its shadow pair are one baked ShadowedDivineIcon.
          final caretIcon = find.descendant(
            of: find.byType(FeedModeSwitch),
            matching: find.byWidgetPredicate(
              (w) =>
                  w is ShadowedDivineIcon &&
                  w.icon == DivineIconName.caretDown &&
                  w.color == VineTheme.whiteText,
            ),
          );
          expect(caretIcon, findsOneWidget);

          await tester.tap(caretIcon);
          await tester.pumpAndSettle();

          expect(find.byType(VineBottomSheet), findsOneWidget);
        },
      );

      testWidgets(
        'opens bottom sheet when tapping the spacing gap between label and caret',
        (tester) async {
          // The 12 px Row spacing gap has no child widget drawn in it;
          // HitTestBehavior.opaque ensures it still registers taps.
          when(() => mockBloc.state).thenReturn(
            const VideoFeedBlocState(
              status: VideoFeedStatus.success,
              source: VideoFeedSource.forYou(),
            ),
          );
          await tester.pumpWidget(createTestWidget());

          final textRect = tester.getRect(find.text(l10n.feedModeForYou));
          final caretIcon = find.descendant(
            of: find.byType(FeedModeSwitch),
            matching: find.byWidgetPredicate(
              (w) =>
                  w is ShadowedDivineIcon &&
                  w.icon == DivineIconName.caretDown &&
                  w.color == VineTheme.whiteText,
            ),
          );
          final caretRect = tester.getRect(caretIcon);

          await tester.tapAt(
            Offset((textRect.right + caretRect.left) / 2, textRect.center.dy),
          );
          await tester.pumpAndSettle();

          expect(find.byType(VineBottomSheet), findsOneWidget);
        },
      );
    });

    group('Immersive mode', () {
      testWidgets('fades the header out while the viewer holds the video', (
        tester,
      ) async {
        when(() => mockBloc.state).thenReturn(
          const VideoFeedBlocState(
            status: VideoFeedStatus.success,
            source: VideoFeedSource.forYou(),
          ),
        );
        final immersiveCubit = FeedImmersiveCubit();
        addTearDown(immersiveCubit.close);

        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: Stack(
                  children: [
                    MultiBlocProvider(
                      providers: [
                        BlocProvider<VideoFeedBloc>.value(value: mockBloc),
                        BlocProvider<FeedImmersiveCubit>.value(
                          value: immersiveCubit,
                        ),
                      ],
                      child: const FeedModeSwitch(),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pump();

        double headerOpacity() => tester
            .widget<FadeTransition>(
              find
                  .descendant(
                    of: find.byType(FeedImmersiveChrome),
                    matching: find.byType(FadeTransition),
                  )
                  .first,
            )
            .opacity
            .value;

        expect(headerOpacity(), equals(1.0));

        immersiveCubit.enter();
        await tester.pumpAndSettle();

        expect(headerOpacity(), equals(0.0));
      });
    });

    group('Accessibility', () {
      // Helper: finds the Semantics widget that wraps the feed-mode
      // GestureDetector by walking up from the visible label text.
      Semantics findFeedModeSemanticsWidget(WidgetTester tester, String label) {
        final expectedLabel = l10n.feedModeSemanticLabel(label);
        return tester.widget<Semantics>(
          find
              .ancestor(
                of: find.text(label),
                matching: find.byWidgetPredicate(
                  (w) => w is Semantics && w.properties.label == expectedLabel,
                ),
              )
              .first,
        );
      }

      testWidgets(
        'Semantics widget carries button=true and the current source label',
        (tester) async {
          when(() => mockBloc.state).thenReturn(
            const VideoFeedBlocState(
              status: VideoFeedStatus.success,
              source: VideoFeedSource.forYou(),
            ),
          );
          await tester.pumpWidget(createTestWidget());

          final semanticsWidget = findFeedModeSemanticsWidget(
            tester,
            l10n.feedModeForYou,
          );
          expect(
            semanticsWidget.properties.label,
            equals(l10n.feedModeSemanticLabel(l10n.feedModeForYou)),
          );
          expect(semanticsWidget.properties.button, isTrue);
        },
      );

      testWidgets('semantics label updates when the feed source changes', (
        tester,
      ) async {
        whenListen(
          mockBloc,
          Stream.fromIterable([
            const VideoFeedBlocState(
              status: VideoFeedStatus.success,
              source: VideoFeedSource.following(),
            ),
          ]),
          initialState: const VideoFeedBlocState(
            status: VideoFeedStatus.success,
            source: VideoFeedSource.forYou(),
          ),
        );
        await tester.pumpWidget(createTestWidget());
        await tester.pump();

        final semanticsWidget = findFeedModeSemanticsWidget(
          tester,
          l10n.feedModeFollowing,
        );
        expect(
          semanticsWidget.properties.label,
          equals(l10n.feedModeSemanticLabel(l10n.feedModeFollowing)),
        );
      });

      testWidgets(
        'opens bottom sheet when the Semantics button area is tapped',
        (tester) async {
          when(() => mockBloc.state).thenReturn(
            const VideoFeedBlocState(
              status: VideoFeedStatus.success,
              source: VideoFeedSource.forYou(),
            ),
          );
          await tester.pumpWidget(createTestWidget());

          await tester.tap(
            find
                .ancestor(
                  of: find.text(l10n.feedModeForYou),
                  matching: find.byWidgetPredicate(
                    (w) =>
                        w is Semantics &&
                        w.properties.label ==
                            l10n.feedModeSemanticLabel(l10n.feedModeForYou),
                  ),
                )
                .first,
          );
          await tester.pumpAndSettle();

          expect(find.byType(VineBottomSheet), findsOneWidget);
        },
      );
    });

    testWidgets('label gets updated when source changes', (tester) async {
      whenListen(
        mockBloc,
        Stream.fromIterable([
          const VideoFeedBlocState(
            status: VideoFeedStatus.success,
            source: VideoFeedSource.forYou(),
          ),
        ]),
        initialState: const VideoFeedBlocState(
          status: VideoFeedStatus.success,
          source: VideoFeedSource.following(),
        ),
      );

      await tester.pumpWidget(createTestWidget());
      await tester.pump();

      expect(find.text(l10n.feedModeForYou), findsOneWidget);
    });
  });
}
