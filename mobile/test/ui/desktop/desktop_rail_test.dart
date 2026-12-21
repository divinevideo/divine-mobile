// ABOUTME: Tests for the desktop rail: which item owns which screen, what
// ABOUTME: it shows, where its items lead, and how it behaves under a dialog

import 'package:bloc_test/bloc_test.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/blocs/dm/unread_count/dm_unread_count_cubit.dart';
import 'package:openvine/blocs/notifications/badge/notification_badge_cubit.dart';
import 'package:openvine/blocs/profile_feed/profile_tab_retap_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/notifications/view/notifications_page.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/user_profile_providers.dart';
import 'package:openvine/router/route_paths.dart';
import 'package:openvine/router/router.dart';
import 'package:openvine/screens/explore/explore_screen.dart';
import 'package:openvine/screens/feed/home_feed_retap_cubit.dart';
import 'package:openvine/screens/feed/video_feed_page.dart';
import 'package:openvine/screens/inbox/inbox_page.dart';
import 'package:openvine/screens/profile_screen_router.dart';
import 'package:openvine/ui/desktop/desktop_layout.dart';
import 'package:openvine/ui/desktop/desktop_rail.dart';
import 'package:openvine/ui/desktop/root_popup_route_observer.dart';
import 'package:openvine/utils/nostr_key_utils.dart';
import 'package:openvine/widgets/user_avatar.dart';

import '../../helpers/go_router.dart';
import '../../helpers/test_provider_overrides.dart';
import '../../helpers/test_pubkeys.dart';

class _MockDmUnreadCountCubit extends MockCubit<int>
    implements DmUnreadCountCubit {}

class _MockNotificationBadgeCubit extends MockCubit<int>
    implements NotificationBadgeCubit {}

class _MockGoRouterDelegate extends Mock implements GoRouterDelegate {}

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));
  final viewer = testPubkeyFromSeed(7);

  group('desktopRailDestinationFor', () {
    test('no item owns a screen that is not known yet', () {
      expect(desktopRailDestinationFor(null), isNull);
    });

    for (final (type, destination) in [
      (RouteType.home, DesktopRailDestination.home),
      (RouteType.explore, DesktopRailDestination.explore),
      (RouteType.hashtag, DesktopRailDestination.explore),
      (RouteType.inbox, DesktopRailDestination.inbox),
      (RouteType.conversation, DesktopRailDestination.inbox),
      (RouteType.notifications, DesktopRailDestination.activity),
      (RouteType.clips, DesktopRailDestination.library),
      (RouteType.drafts, DesktopRailDestination.library),
      (RouteType.settings, DesktopRailDestination.settings),
      (RouteType.appearanceSettings, DesktopRailDestination.settings),
      (RouteType.profile, DesktopRailDestination.profile),
    ]) {
      test('${destination.name} owns ${type.name}', () {
        expect(
          desktopRailDestinationFor(RouteContext(type: type)),
          equals(destination),
        );
      });
    }

    test('no item owns a screen opened from anywhere', () {
      expect(
        desktopRailDestinationFor(
          const RouteContext(type: RouteType.videoDetail),
        ),
        isNull,
      );
    });
  });

  group('desktopRailShowsFor', () {
    test('hides while the screen is not known yet', () {
      expect(desktopRailShowsFor(null), isFalse);
    });

    for (final type in [
      RouteType.welcome,
      RouteType.loginOptions,
      RouteType.importKey,
      RouteType.videoRecorder,
      RouteType.videoEditor,
      RouteType.videoMetadata,
    ]) {
      test('hides beside ${type.name}, which takes the whole window', () {
        expect(desktopRailShowsFor(RouteContext(type: type)), isFalse);
      });
    }

    for (final type in [
      RouteType.home,
      RouteType.explore,
      RouteType.settings,
      RouteType.videoDetail,
    ]) {
      test('shows beside ${type.name}', () {
        expect(desktopRailShowsFor(RouteContext(type: type)), isTrue);
      });
    }
  });

  group(DesktopRail, () {
    late _MockDmUnreadCountCubit dmUnread;
    late _MockNotificationBadgeCubit activityUnread;
    late MockGoRouter router;
    late RootPopupRouteObserver popups;
    late HomeFeedRetapCubit homeRetap;
    late ProfileTabRetapCubit profileRetap;

    setUp(() {
      dmUnread = _MockDmUnreadCountCubit();
      activityUnread = _MockNotificationBadgeCubit();
      whenListen(dmUnread, const Stream<int>.empty(), initialState: 0);
      whenListen(activityUnread, const Stream<int>.empty(), initialState: 0);
      router = MockGoRouter();
      // Nothing is open over the tabs unless a test opens it.
      final delegate = _MockGoRouterDelegate();
      when(
        () => delegate.currentConfiguration,
      ).thenReturn(RouteMatchList.empty);
      when(() => router.routerDelegate).thenReturn(delegate);
      popups = RootPopupRouteObserver();
      homeRetap = HomeFeedRetapCubit();
      profileRetap = ProfileTabRetapCubit();
    });

    tearDown(() async {
      popups.dispose();
      await homeRetap.close();
      await profileRetap.close();
    });

    Future<void> pumpRail(
      WidgetTester tester, {
      RouteType route = RouteType.home,
      ThemeData? theme,
      Size window = const Size(1440, 900),
    }) async {
      tester.view.physicalSize = window;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<DmUnreadCountCubit>.value(value: dmUnread),
            BlocProvider<NotificationBadgeCubit>.value(value: activityUnread),
            BlocProvider<HomeFeedRetapCubit>.value(value: homeRetap),
            BlocProvider<ProfileTabRetapCubit>.value(value: profileRetap),
          ],
          child: testMaterialApp(
            theme: theme,
            nostrSession: NostrSessionReadiness.identityKnown(pubkey: viewer),
            additionalOverrides: [
              pageContextProvider.overrideWithValue(
                AsyncValue.data(RouteContext(type: route)),
              ),
              userProfileReactiveProvider(
                viewer,
              ).overrideWith((ref) => Stream.value(null)),
              goRouterProvider.overrideWithValue(router),
              rootPopupRouteObserverProvider.overrideWithValue(popups),
            ],
            home: const Row(
              children: [
                DesktopRail(),
                Expanded(child: SizedBox.expand()),
              ],
            ),
          ),
        ),
      );
      await tester.pump();
    }

    bool isSelected(WidgetTester tester, String identifier) => tester
        .getSemantics(find.bySemanticsIdentifier(identifier))
        .flagsCollection
        .isSelected
        .toBoolOrNull()!;

    group('renders', () {
      testWidgets("at the design's width, on the app surface", (
        tester,
      ) async {
        await pumpRail(tester);

        expect(
          tester.getSize(find.byType(DesktopRail)).width,
          equals(DesktopLayoutMetrics.railWidth),
        );
        final surface = tester.widget<Material>(
          find
              .descendant(
                of: find.byType(DesktopRail),
                matching: find.byType(Material),
              )
              .first,
        );
        expect(surface.color, equals(VineTheme.darkColors.surface));
      });

      testWidgets('on the light surface in the light appearance', (
        tester,
      ) async {
        await pumpRail(tester, theme: VineTheme.lightTheme);

        final surface = tester.widget<Material>(
          find
              .descendant(
                of: find.byType(DesktopRail),
                matching: find.byType(Material),
              )
              .first,
        );
        expect(surface.color, equals(VineTheme.lightColors.surface));
      });

      testWidgets("its destinations in the design's order", (tester) async {
        await pumpRail(tester);

        final labels = [
          l10n.navHome,
          l10n.navExplore,
          l10n.navInbox,
          l10n.desktopRailActivity,
          l10n.desktopRailLibrary,
          l10n.settingsTitle,
        ];
        final tops = [
          for (final label in labels) tester.getTopLeft(find.text(label)).dy,
        ];
        expect(tops, orderedEquals([...tops]..sort()));
        expect(tops.toSet(), hasLength(labels.length));
      });

      testWidgets('marks the item that owns the current screen', (
        tester,
      ) async {
        await pumpRail(tester, route: RouteType.notifications);

        expect(isSelected(tester, 'desktop_rail_activity'), isTrue);
        expect(isSelected(tester, 'desktop_rail_home'), isFalse);
        expect(isSelected(tester, 'desktop_rail_inbox'), isFalse);
      });

      testWidgets('marks no item on a screen opened from anywhere', (
        tester,
      ) async {
        await pumpRail(tester, route: RouteType.videoDetail);

        for (final identifier in [
          'desktop_rail_home',
          'desktop_rail_explore',
          'desktop_rail_inbox',
          'desktop_rail_activity',
          'desktop_rail_library',
          'desktop_rail_settings',
          'desktop_rail_profile',
        ]) {
          expect(isSelected(tester, identifier), isFalse, reason: identifier);
        }
      });

      testWidgets('shows unread counts on Inbox and Activity separately', (
        tester,
      ) async {
        whenListen(dmUnread, const Stream<int>.empty(), initialState: 3);
        whenListen(activityUnread, const Stream<int>.empty(), initialState: 0);
        await pumpRail(tester);

        expect(
          tester
              .getSemantics(find.bySemanticsIdentifier('desktop_rail_inbox'))
              .value,
          equals(l10n.notificationsBadgeUnread(3)),
        );
        expect(
          tester
              .getSemantics(find.bySemanticsIdentifier('desktop_rail_activity'))
              .value,
          isEmpty,
        );
      });

      testWidgets(
        'Create where this build records',
        (tester) async {
          await pumpRail(tester);

          expect(find.text(l10n.desktopRailCreate), findsOneWidget);
          final create = tester.widget<DivineIconButton>(
            find.byType(DivineIconButton),
          );
          expect(create.icon, equals(DivineIconName.videoCreation));
          expect(create.foregroundColor, equals(VineTheme.whiteText));
          expect(
            tester.getSize(find.byType(DivineIconButton)),
            equals(const Size.square(40)),
          );
        },
        variant: TargetPlatformVariant.only(TargetPlatform.macOS),
      );

      testWidgets(
        'no Create where this build cannot record',
        (tester) async {
          await pumpRail(tester);

          expect(find.text(l10n.desktopRailCreate), findsNothing);
          expect(find.byType(DivineIconButton), findsNothing);
          expect(find.text(l10n.settingsTitle), findsOneWidget);
        },
        variant: const TargetPlatformVariant({
          TargetPlatform.windows,
          TargetPlatform.linux,
        }),
      );

      testWidgets('scrolls instead of overflowing in a short window', (
        tester,
      ) async {
        await pumpRail(tester, window: const Size(1440, 320));

        expect(tester.takeException(), isNull);
        expect(find.text(l10n.navHome), findsOneWidget);
      });
    });

    group('navigation', () {
      testWidgets('Explore, Inbox and Activity open their tabs', (
        tester,
      ) async {
        await pumpRail(tester);

        await tester.tap(find.text(l10n.navExplore));
        await tester.tap(find.text(l10n.navInbox));
        await tester.tap(find.text(l10n.desktopRailActivity));

        verifyInOrder([
          () => router.go(ExploreScreen.path),
          () => router.go(InboxPage.path),
          () => router.go(NotificationsPage.pathForIndex(0)),
        ]);
      });

      testWidgets('Home opens the home feed from another screen', (
        tester,
      ) async {
        await pumpRail(tester, route: RouteType.explore);

        await tester.tap(find.text(l10n.navHome));

        verify(() => router.go(VideoFeedPage.pathForIndex(0))).called(1);
      });

      testWidgets('Home on the home feed asks it to refresh instead', (
        tester,
      ) async {
        await pumpRail(tester);
        expect(homeRetap.state.isRefreshing, isFalse);

        await tester.tap(find.text(l10n.navHome));
        await tester.pump();

        expect(homeRetap.state.isRefreshing, isTrue);
        verifyNever(() => router.go(any()));
      });

      testWidgets('the mascot leads Home', (tester) async {
        await pumpRail(tester, route: RouteType.settings);

        await tester.tap(find.bySemanticsIdentifier('desktop_rail_mascot'));

        verify(() => router.go(VideoFeedPage.pathForIndex(0))).called(1);
      });

      testWidgets("the avatar opens the viewer's own profile", (
        tester,
      ) async {
        await pumpRail(tester);

        await tester.tap(find.bySemanticsIdentifier('desktop_rail_profile'));

        verify(
          () => router.go(
            ProfileScreenRouter.pathForNpub(
              NostrKeyUtils.encodePubKey(viewer),
            ),
          ),
        ).called(1);
      });

      testWidgets('a destination and the avatar answer the keyboard', (
        tester,
      ) async {
        await pumpRail(tester);

        Focus.of(tester.element(find.text(l10n.navExplore))).requestFocus();
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pump();
        Focus.of(tester.element(find.byType(UserAvatar))).requestFocus();
        await tester.pump();
        await tester.sendKeyEvent(LogicalKeyboardKey.enter);
        await tester.pump();

        verifyInOrder([
          () => router.go(ExploreScreen.path),
          () => router.go(
            ProfileScreenRouter.pathForNpub(
              NostrKeyUtils.encodePubKey(viewer),
            ),
          ),
        ]);
      });

      testWidgets('Library and Settings open over the tabs', (tester) async {
        when(() => router.state).thenReturn(_StubRouterState('/home/0'));
        when(
          () => router.push<void>(any()),
        ).thenAnswer((_) async {});
        await pumpRail(tester);

        await tester.tap(find.text(l10n.desktopRailLibrary));
        await tester.tap(find.text(l10n.settingsTitle));

        verifyInOrder([
          () => router.push<void>(RoutePaths.libraryClips),
          () => router.push<void>(RoutePaths.settings),
        ]);
        verifyNever(() => router.pushReplacement<void>(any()));
      });

      testWidgets(
        'going from Library to Settings replaces it instead of stacking',
        (tester) async {
          when(
            () => router.state,
          ).thenReturn(_StubRouterState(RoutePaths.libraryClips));
          when(
            () => router.pushReplacement<void>(any()),
          ).thenAnswer((_) async {});
          await pumpRail(tester, route: RouteType.clips);

          await tester.tap(find.text(l10n.settingsTitle));

          verify(
            () => router.pushReplacement<void>(RoutePaths.settings),
          ).called(1);
          verifyNever(() => router.push<void>(any()));
          verifyNever(() => router.pop<Object?>(any()));
        },
      );

      testWidgets('going to Library from a page of Settings leaves only the '
          'tabs beneath it', (tester) async {
        const tabs = '/tabs';
        const settingsPage = '/a-page-of-settings';
        final real = GoRouter(
          initialLocation: tabs,
          routes: [
            for (final path in [
              tabs,
              RoutePaths.settings,
              settingsPage,
              RoutePaths.libraryClips,
            ])
              GoRoute(path: path, builder: (_, _) => Text('at $path')),
          ],
        );
        addTearDown(real.dispose);
        List<String> open() => [
          for (final match in real.routerDelegate.currentConfiguration.matches)
            match.matchedLocation,
        ];
        tester.view.physicalSize = const Size(1440, 900);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          MultiBlocProvider(
            providers: [
              BlocProvider<DmUnreadCountCubit>.value(value: dmUnread),
              BlocProvider<NotificationBadgeCubit>.value(
                value: activityUnread,
              ),
            ],
            child: testProviderScope(
              nostrSession: NostrSessionReadiness.identityKnown(
                pubkey: viewer,
              ),
              additionalOverrides: [
                pageContextProvider.overrideWithValue(
                  const AsyncValue.data(
                    RouteContext(type: RouteType.settings),
                  ),
                ),
                userProfileReactiveProvider(
                  viewer,
                ).overrideWith((ref) => Stream.value(null)),
                goRouterProvider.overrideWithValue(real),
                rootPopupRouteObserverProvider.overrideWithValue(popups),
              ],
              child: MaterialApp.router(
                routerConfig: real,
                localizationsDelegates: appLocalizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                // As in the app: the rail beside the navigator, not in it.
                builder: (context, child) => Row(
                  children: [
                    const DesktopRail(),
                    Expanded(child: child!),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        real.push<void>(RoutePaths.settings).ignore();
        await tester.pumpAndSettle();
        real.push<void>(settingsPage).ignore();
        await tester.pumpAndSettle();
        expect(open(), equals([tabs, RoutePaths.settings, settingsPage]));

        await tester.tap(find.text(l10n.desktopRailLibrary));
        await tester.pumpAndSettle();

        expect(open(), equals([tabs, RoutePaths.libraryClips]));
        expect(find.text('at ${RoutePaths.libraryClips}'), findsOneWidget);
      });

      testWidgets('clicking the screen already open opens nothing', (
        tester,
      ) async {
        when(
          () => router.state,
        ).thenReturn(_StubRouterState(RoutePaths.settings));
        await pumpRail(tester, route: RouteType.settings);

        await tester.tap(find.text(l10n.settingsTitle));

        verifyNever(() => router.push<void>(any()));
        verifyNever(() => router.pushReplacement<void>(any()));
      });
    });

    group('against the real route table', () {
      late RouteConfiguration routes;

      setUp(() {
        final container = ProviderContainer(
          overrides: getStandardTestOverrides(),
        );
        addTearDown(container.dispose);
        routes = container.read(goRouterProvider).configuration;
      });

      // A location the table lacks shows the unknown-path screen for a frame
      // and then builds the tabs a second time, over the ones going away.
      testWidgets('every item opens a location the app has a route for', (
        tester,
      ) async {
        when(() => router.state).thenReturn(_StubRouterState('/explore'));
        when(() => router.push<void>(any())).thenAnswer((_) async {});
        await pumpRail(tester, route: RouteType.explore);

        for (final destination in DesktopRailDestination.values) {
          await tester.tap(
            find.bySemanticsIdentifier('desktop_rail_${destination.name}'),
          );
        }

        final opened = [
          ...verify(() => router.go(captureAny())).captured,
          ...verify(() => router.push<void>(captureAny())).captured,
        ].cast<String>();
        expect(opened, hasLength(DesktopRailDestination.values.length));
        expect(
          opened.where((path) => routes.findMatch(Uri.parse(path)).isError),
          isEmpty,
        );
      });
    });

    group('under a dialog or sheet', () {
      testWidgets('takes no clicks while one is open', (tester) async {
        final navigatorKey = GlobalKey<NavigatorState>();
        tester.view.physicalSize = const Size(1440, 900);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.reset);
        await tester.pumpWidget(
          MultiBlocProvider(
            providers: [
              BlocProvider<DmUnreadCountCubit>.value(value: dmUnread),
              BlocProvider<NotificationBadgeCubit>.value(
                value: activityUnread,
              ),
            ],
            child: testProviderScope(
              nostrSession: NostrSessionReadiness.identityKnown(
                pubkey: viewer,
              ),
              additionalOverrides: [
                pageContextProvider.overrideWithValue(
                  const AsyncValue.data(RouteContext(type: RouteType.home)),
                ),
                userProfileReactiveProvider(
                  viewer,
                ).overrideWith((ref) => Stream.value(null)),
                goRouterProvider.overrideWithValue(router),
                rootPopupRouteObserverProvider.overrideWithValue(popups),
              ],
              child: MaterialApp(
                navigatorKey: navigatorKey,
                navigatorObservers: [popups],
                localizationsDelegates: appLocalizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                // As in the app: the rail beside the navigator, not in it.
                builder: (context, child) => Row(
                  children: [
                    const DesktopRail(),
                    Expanded(child: child!),
                  ],
                ),
                home: const Scaffold(body: SizedBox.expand()),
              ),
            ),
          ),
        );
        await tester.pump();

        navigatorKey.currentState!
            .push(
              DialogRoute<void>(
                context: navigatorKey.currentContext!,
                builder: (_) => const Text('dialog'),
              ),
            )
            .ignore();
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.navExplore), warnIfMissed: false);
        verifyNever(() => router.go(any()));

        navigatorKey.currentState!.pop();
        await tester.pumpAndSettle();
        await tester.tap(find.text(l10n.navExplore));
        verify(() => router.go(ExploreScreen.path)).called(1);
      });
    });
  });
}

/// The one thing the rail reads from the router's state.
class _StubRouterState extends Fake implements GoRouterState {
  _StubRouterState(this.matchedLocation);

  @override
  final String matchedLocation;
}
