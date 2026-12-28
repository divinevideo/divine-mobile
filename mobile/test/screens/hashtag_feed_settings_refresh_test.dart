// ABOUTME: Pins which videos a hashtag page shows, from relays and the API, and
// ABOUTME: that an open page follows the viewer's video settings.

import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:material_ui/material_ui.dart' show MaterialPageRoute;
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/filter.dart';
import 'package:openvine/models/content_label.dart';
import 'package:openvine/observability/crash_reporter.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/curation_providers.dart';
import 'package:openvine/screens/hashtag_feed_screen.dart';
import 'package:openvine/services/connection_status_service.dart';
import 'package:openvine/services/content_filter_service.dart';
import 'package:openvine/services/video_event_service.dart';
import 'package:openvine/widgets/composable_video_grid.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_provider_overrides.dart';
import '../helpers/test_pubkeys.dart';

class _MockNostrClient extends Mock implements NostrClient {}

class _MockFunnelcakeApiClient extends Mock implements FunnelcakeApiClient {}

class _FakeFilter extends Fake implements Filter {}

class _OnlineConnectionStatusService extends ConnectionStatusService {
  @override
  bool get isOnline => true;
}

typedef _Setting = Future<void> Function(
  ProviderContainer container, {
  required bool hide,
});

const _hashtag = 'cats';

/// What each setting hides, and how the viewer changes it.
final _settings = <String, (Event Function(String dTag), _Setting)>{
  'Divine-hosted': (
    (dTag) => _video(dTag, host: 'example.com'),
    (container, {required hide}) => container
        .read(divineHostFilterServiceProvider)
        .setShowDivineHostedOnly(hide),
  ),
  'camera-verified': (
    (dTag) => _video(dTag, verified: false),
    (container, {required hide}) => container
        .read(videoProvenanceFilterServiceProvider)
        .setShowVerifiedOnly(hide),
  ),
  'content filter': (
    (dTag) => _video(dTag, warning: ContentLabel.flashingLights.value),
    (container, {required hide}) => container
        .read(contentFilterServiceProvider)
        .setPreference(
          ContentLabel.flashingLights,
          hide ? ContentFilterPreference.hide : ContentFilterPreference.show,
        ),
  ),
};

void main() {
  // Everything between the network and the grid is real.
  group('$HashtagFeedScreen videos', () {
    late _MockNostrClient nostrClient;
    late _MockFunnelcakeApiClient api;
    late VideoEventService service;

    setUpAll(() {
      registerFallbackValue(_FakeFilter());
      registerFallbackValue(<Filter>[]);
    });

    setUp(() {
      nostrClient = _MockNostrClient();
      api = _MockFunnelcakeApiClient();
      when(() => api.isAvailable).thenReturn(true);
      when(() => nostrClient.isInitialized).thenReturn(true);
      when(() => nostrClient.publicKey).thenReturn('');
      when(() => nostrClient.connectedRelayCount).thenReturn(1);
      when(
        () => nostrClient.relayStatusStream,
      ).thenAnswer((_) => const Stream.empty());
    });

    /// Opens the hashtag page over a plain video and the [affected] ones: one
    /// on the server and one only a relay has. [change] hides them first.
    Future<ProviderContainer> openPage(
      WidgetTester tester,
      Event Function(String dTag) affected, [
      _Setting? change,
    ]) async {
      final onRelays = affected('relay');
      when(
        () => nostrClient.subscribe(any(), onEose: any(named: 'onEose')),
      ).thenAnswer((call) {
        late final StreamController<Event> controller;
        controller = StreamController<Event>.broadcast(
          onListen: () {
            controller.add(onRelays);
            (call.namedArguments[#onEose] as void Function())();
          },
        );
        return controller.stream;
      });
      final onServer = [
        for (final event in [_video('plain'), affected('server')]) _row(event),
      ];
      when(() => api.getVideosByHashtagPage(hashtag: _hashtag)).thenAnswer(
        (_) async => (videos: onServer, nextCursor: null),
      );

      SharedPreferences.setMockInitialValues({});
      addTearDown(() => SharedPreferences.setMockInitialValues({}));
      await tester.pumpWidget(
        testMaterialApp(
          mockSharedPreferences: await SharedPreferences.getInstance(),
          additionalOverrides: [
            videoEventServiceProvider.overrideWith(
              (ref) => service = VideoEventService(
                nostrClient,
                crashReporter: const SilentCrashReporter(),
                visibilityPolicy: ref.watch(videoVisibilityPolicyProvider),
                connectionService: _OnlineConnectionStatusService(),
              ),
            ),
            funnelcakeApiClientProvider.overrideWithValue(api),
            subscribedListVideoCacheProvider.overrideWithValue(null),
          ],
          home: const SizedBox(),
        ),
      );
      final container = ProviderScope.containerOf(
        tester.element(find.byType(SizedBox).first),
      );
      await container
          .read(divineHostFilterServiceProvider)
          .setShowDivineHostedOnly(false);
      await change?.call(container, hide: true);
      _navigator(tester).push(
        MaterialPageRoute<void>(
          builder: (_) => const HashtagFeedScreen(hashtag: _hashtag),
        ),
      );
      await tester.pumpAndSettle();
      return container;
    }

    /// Ends the service, so its timers don't outlive the test.
    Future<void> closeApp(WidgetTester tester) async {
      await tester.pumpWidget(const SizedBox());
      service.dispose();
    }

    for (final MapEntry(key: name, value: (affected, change))
        in _settings.entries) {
      testWidgets('follows the $name setting in both directions', (
        tester,
      ) async {
        final container = await openPage(tester, affected, change);
        expect(_shown(tester), {'plain'});

        await change(container, hide: false);
        await tester.pumpAndSettle();
        expect(_shown(tester), {'plain', 'server', 'relay'});

        await change(container, hide: true);
        await tester.pumpAndSettle();
        expect(_shown(tester), {'plain'});

        await closeApp(tester);
      });
    }

    testWidgets('leaves out a reply its creator kept in its thread', (
      tester,
    ) async {
      await openPage(tester, (dTag) => _video(dTag, repliesTo: 'e' * 64));

      expect(_shown(tester), {'plain'});

      await closeApp(tester);
    });

    testWidgets('hides a video at once while the server still answers', (
      tester,
    ) async {
      final (affected, change) = _settings['camera-verified']!;
      final container = await openPage(tester, affected, change);
      final answer =
          Completer<({List<VideoStats> videos, String? nextCursor})>();
      when(
        () => api.getVideosByHashtagPage(hashtag: _hashtag),
      ).thenAnswer((_) => answer.future);
      await change(container, hide: false);
      await tester.pump();
      await tester.pump();
      expect(_shown(tester), {'plain', 'relay'});

      await change(container, hide: true);
      await tester.pump();
      expect(_shown(tester), {'plain'});

      answer.completeError(const FunnelcakeException('unreachable'));
      await tester.pumpAndSettle();
      await closeApp(tester);
    });

    testWidgets('follows a setting changed on a page opened over it', (
      tester,
    ) async {
      final (affected, change) = _settings['camera-verified']!;
      final container = await openPage(tester, affected, change);
      Future<void> changeOnPageAbove({required bool hide}) async {
        _navigator(tester).push(
          MaterialPageRoute<void>(builder: (_) => const SizedBox()),
        );
        await tester.pumpAndSettle();
        await change(container, hide: hide);
        await tester.pumpAndSettle();
        _navigator(tester).pop();
        await tester.pumpAndSettle();
      }

      await changeOnPageAbove(hide: false);
      expect(_shown(tester), {'plain', 'server', 'relay'});

      await changeOnPageAbove(hide: true);
      expect(_shown(tester), {'plain'});

      await closeApp(tester);
    });
  });
}

NavigatorState _navigator(WidgetTester tester) =>
    tester.state<NavigatorState>(find.byType(Navigator));

/// The d-tags of the videos in the grid.
Set<String?> _shown(WidgetTester tester) => {
  for (final video
      in tester
          .widget<ComposableVideoGrid>(find.byType(ComposableVideoGrid))
          .videos)
    video.vineId,
};

Event _video(
  String dTag, {
  String host = 'media.divine.video',
  bool verified = true,
  String? warning,
  String? repliesTo,
}) => Event(
  syntheticTestPubkey,
  NIP71VideoKinds.addressableShortVideo,
  [
    ['d', dTag],
    ['url', 'https://$host/$dTag.mp4'],
    ['m', 'video/mp4'],
    ['t', _hashtag],
    if (verified) ['verification', 'verified_mobile'],
    if (warning != null) ['content-warning', warning],
    if (repliesTo != null) ...[
      ['E', repliesTo],
      ['e', repliesTo],
    ],
  ],
  '',
  createdAt: 1787236269,
);

/// How the API returns [event], with the backend's verdict on a proof its
/// tags claim: the tag alone does not count.
VideoStats _row(Event event) => VideoStats.fromJson({
  'event': event.toJson(),
  if (event.tags.any((tag) => tag.first == 'verification'))
    'proof': const {'status': 'verified', 'version': 1},
  'stats': const {
    'reactions': 0,
    'comments': 0,
    'reposts': 0,
    'engagement_score': 0,
  },
});
