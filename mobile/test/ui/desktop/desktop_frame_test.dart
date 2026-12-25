// ABOUTME: Tests that the desktop frame draws the rail and turns the desktop
// ABOUTME: layout on only where its flag, platform, window and session allow

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/dm/unread_count/dm_unread_count_cubit.dart';
import 'package:openvine/blocs/notifications/badge/notification_badge_cubit.dart';
import 'package:openvine/features/feature_flags/models/feature_flag.dart';
import 'package:openvine/features/feature_flags/providers/feature_flag_providers.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/user_profile_providers.dart';
import 'package:openvine/router/router.dart';
import 'package:openvine/screens/feed/home_feed_retap_cubit.dart';
import 'package:openvine/ui/desktop/desktop_frame.dart';
import 'package:openvine/ui/desktop/desktop_layout.dart';
import 'package:openvine/ui/desktop/desktop_rail.dart';

import '../../helpers/go_router.dart';
import '../../helpers/test_provider_overrides.dart';
import '../../helpers/test_pubkeys.dart';

class _MockDmUnreadCountCubit extends MockCubit<int>
    implements DmUnreadCountCubit {}

class _MockNotificationBadgeCubit extends MockCubit<int>
    implements NotificationBadgeCubit {}

/// What the app under the frame sees.
class _Probe extends StatelessWidget {
  const _Probe();

  @override
  Widget build(BuildContext context) => Text(
    'active=${DesktopLayoutScope.isActiveOf(context)} '
    'width=${MediaQuery.sizeOf(context).width.round()}',
  );
}

void main() {
  const wide = Size(1440, 900);
  final viewer = testPubkeyFromSeed(7);

  group(DesktopFrame, () {
    late _MockDmUnreadCountCubit dmUnread;
    late _MockNotificationBadgeCubit activityUnread;

    setUp(() {
      dmUnread = _MockDmUnreadCountCubit();
      activityUnread = _MockNotificationBadgeCubit();
      whenListen(dmUnread, const Stream<int>.empty(), initialState: 0);
      whenListen(activityUnread, const Stream<int>.empty(), initialState: 0);
    });

    Future<void> pumpFrame(
      WidgetTester tester, {
      bool flag = true,
      Size window = wide,
      bool signedIn = true,
      RouteType route = RouteType.home,
      Widget app = const _Probe(),
    }) async {
      tester.view.physicalSize = window;
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      await tester.pumpWidget(
        MultiBlocProvider(
          providers: [
            BlocProvider<DmUnreadCountCubit>.value(value: dmUnread),
            BlocProvider<NotificationBadgeCubit>.value(value: activityUnread),
          ],
          child: testProviderScope(
            nostrSession: signedIn
                ? NostrSessionReadiness.identityKnown(pubkey: viewer)
                : const NostrSessionReadiness.signedOut(),
            additionalOverrides: [
              isFeatureEnabledProvider(
                FeatureFlag.desktopLayout,
              ).overrideWithValue(flag),
              pageContextProvider.overrideWithValue(
                AsyncValue.data(RouteContext(type: route)),
              ),
              userProfileReactiveProvider(
                viewer,
              ).overrideWith((ref) => Stream.value(null)),
              goRouterProvider.overrideWithValue(MockGoRouter()),
            ],
            child: MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              // As in the app: the frame wraps the navigator.
              builder: (context, child) => DesktopFrame(child: child!),
              home: Scaffold(body: app),
            ),
          ),
        ),
      );
      await tester.pump();
    }

    group('on a desktop', () {
      const desktops = TargetPlatformVariant({
        TargetPlatform.macOS,
        TargetPlatform.windows,
        TargetPlatform.linux,
      });

      testWidgets(
        'draws the rail and gives the app the width that is left',
        (tester) async {
          await pumpFrame(tester);

          expect(find.byType(DesktopRail), findsOneWidget);
          expect(
            find.text(
              'active=true '
              'width=${(wide.width - DesktopLayoutMetrics.railWidth).round()}',
            ),
            findsOneWidget,
          );
          expect(
            tester.getTopLeft(find.byType(_Probe)).dx,
            equals(DesktopLayoutMetrics.railWidth),
          );
        },
        variant: desktops,
      );

      testWidgets(
        'keeps the layouts the app has while its flag is off',
        (tester) async {
          await pumpFrame(tester, flag: false);

          expect(find.byType(DesktopRail), findsNothing);
          expect(
            find.text('active=false width=${wide.width.round()}'),
            findsOneWidget,
          );
        },
        variant: desktops,
      );

      testWidgets(
        'keeps them in a window too narrow for the layout',
        (tester) async {
          const narrow = Size(DesktopLayoutMetrics.minWindowWidth - 1, 900);
          await pumpFrame(tester, window: narrow);

          expect(find.byType(DesktopRail), findsNothing);
          expect(
            find.text('active=false width=${narrow.width.round()}'),
            findsOneWidget,
          );
        },
        variant: desktops,
      );

      testWidgets(
        'draws no rail before sign-in, with the layout still on',
        (tester) async {
          await pumpFrame(tester, signedIn: false, route: RouteType.welcome);

          expect(find.byType(DesktopRail), findsNothing);
          expect(
            find.text('active=true width=${wide.width.round()}'),
            findsOneWidget,
          );
        },
        variant: desktops,
      );

      testWidgets(
        'draws no rail beside the recorder, which takes the whole window',
        (tester) async {
          await pumpFrame(tester, route: RouteType.videoRecorder);

          expect(find.byType(DesktopRail), findsNothing);
          expect(
            find.text('active=true width=${wide.width.round()}'),
            findsOneWidget,
          );
        },
        variant: desktops,
      );

      testWidgets(
        "keeps the app's state when the rail comes and goes",
        (tester) async {
          const counter = _Counter();
          await pumpFrame(tester, app: counter);
          await tester.tap(find.text('count 0'));
          await tester.pump();
          expect(find.text('count 1'), findsOneWidget);

          // The window narrows past the threshold: the rail goes.
          tester.view.physicalSize = const Size(900, 900);
          await tester.pump();

          expect(find.byType(DesktopRail), findsNothing);
          expect(find.text('count 1'), findsOneWidget);
        },
        variant: desktops,
      );

      testWidgets(
        'gives the rail and the tabs one home-refresh cubit to share',
        (tester) async {
          late HomeFeedRetapCubit fromApp;
          await pumpFrame(
            tester,
            app: Builder(
              builder: (context) {
                fromApp = context.read<HomeFeedRetapCubit>();
                return const SizedBox();
              },
            ),
          );
          final fromRail = tester
              .element(find.byType(DesktopRail))
              .read<HomeFeedRetapCubit>();

          expect(fromApp, same(fromRail));
        },
        variant: desktops,
      );
    });

    group('on a phone or tablet', () {
      testWidgets(
        'keeps the large-screen layouts even in a wide window',
        (tester) async {
          await pumpFrame(tester);

          expect(find.byType(DesktopRail), findsNothing);
          expect(
            find.text('active=false width=${wide.width.round()}'),
            findsOneWidget,
          );
        },
        variant: const TargetPlatformVariant({
          TargetPlatform.iOS,
          TargetPlatform.android,
        }),
      );
    });
  });
}

class _Counter extends StatefulWidget {
  const _Counter();

  @override
  State<_Counter> createState() => _CounterState();
}

class _CounterState extends State<_Counter> {
  int _count = 0;

  @override
  Widget build(BuildContext context) => TextButton(
    onPressed: () => setState(() => _count++),
    child: Text('count $_count'),
  );
}
