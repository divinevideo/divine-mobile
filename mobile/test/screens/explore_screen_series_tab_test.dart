// ABOUTME: Explore shows its Series tab only while the series player flag
// ABOUTME: is on, since the tab is internal until it is ready.

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/features/feature_flags/models/feature_flag.dart';
import 'package:openvine/features/feature_flags/providers/feature_flag_providers.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/app_foreground_provider.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/classic_vines_provider.dart';
import 'package:openvine/providers/for_you_provider.dart';
import 'package:openvine/providers/route_feed_providers.dart';
import 'package:openvine/router/router.dart';
import 'package:openvine/screens/explore/explore_screen.dart';
import 'package:openvine/services/curated_list_service.dart';
import 'package:openvine/services/video_event_service.dart';

import '../helpers/test_provider_overrides.dart';

class _MockVideoEventService extends Mock implements VideoEventService {}

class _FakeAppForeground extends AppForeground {
  @override
  bool build() => true;
}

class _FakeCuratedListsState extends CuratedListsState {
  @override
  CuratedListService? get service => null;

  @override
  Future<List<CuratedList>> build() async => const [];
}

void main() {
  setUpAll(() {
    registerFallbackValue(SubscriptionType.discovery);
    registerFallbackValue(() {});
  });

  late _MockVideoEventService videoEventService;

  setUp(() {
    videoEventService = _MockVideoEventService();

    when(
      () => videoEventService.addVideoUpdateListener(any()),
    ).thenReturn(() {});
    when(() => videoEventService.filterVideoList(any())).thenAnswer(
      (invocation) => invocation.positionalArguments.first as List<VideoEvent>,
    );
    when(() => videoEventService.discoveryVideos).thenReturn([]);
    when(() => videoEventService.popularNowVideos).thenReturn([]);
    when(() => videoEventService.isSubscribed(any())).thenReturn(false);
    // This mock exposes ChangeNotifier listener state to isolate rendering.
    // ignore: invalid_use_of_protected_member
    when(() => videoEventService.hasListeners).thenReturn(false);
  });

  final l10n = lookupAppLocalizations(const Locale('en'));

  Widget buildExplore({required bool seriesPlayer}) => testProviderScope(
    additionalOverrides: [
      appForegroundProvider.overrideWith(_FakeAppForeground.new),
      videoEventServiceProvider.overrideWithValue(videoEventService),
      routerLocationStreamProvider.overrideWith(
        (ref) => Stream.value(ExploreScreen.path),
      ),
      exploreTabVideosProvider.overrideWith((ref) => null),
      classicVinesAvailableProvider.overrideWith((ref) async => false),
      forYouAvailableProvider.overrideWithValue(false),
      curatedListsStateProvider.overrideWith(_FakeCuratedListsState.new),
      isFeatureEnabledProvider(
        FeatureFlag.seriesPlayer,
      ).overrideWithValue(seriesPlayer),
    ],
    child: const MaterialApp(
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: ExploreScreen()),
    ),
  );

  group('renders', () {
    testWidgets('ExploreScreen shows the Series tab when the series player '
        'flag is on', (tester) async {
      await tester.pumpWidget(buildExplore(seriesPlayer: true));
      await tester.pumpAndSettle();

      expect(find.text(l10n.exploreTabSeries), findsOneWidget);
    });

    testWidgets('ExploreScreen hides the Series tab when the series player '
        'flag is off', (tester) async {
      await tester.pumpWidget(buildExplore(seriesPlayer: false));
      await tester.pumpAndSettle();

      expect(find.text(l10n.exploreTabSeries), findsNothing);
    });
  });
}
