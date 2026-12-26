// ABOUTME: Pins how long the relay request of an open profile stays open.
// ABOUTME: Real scope, cubit and service over a fake relay and repositories.

import 'dart:async';

import 'package:content_blocklist_repository/content_blocklist_repository.dart';
import 'package:content_policy/content_policy.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show MaterialPageRoute, Scaffold;
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart' show VideoEvent;
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/filter.dart';
import 'package:openvine/blocs/profile_feed/profile_feed_cubit.dart';
import 'package:openvine/blocs/profile_feed/profile_feed_scope.dart';
import 'package:openvine/observability/crash_reporter.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/repositories/profile_pins_repository.dart';
import 'package:openvine/services/connection_status_service.dart';
import 'package:openvine/services/divine_host_filter_service.dart';
import 'package:openvine/services/video_event_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:videos_repository/videos_repository.dart';

import '../../helpers/stub_video_visibility.dart';
import '../../helpers/test_provider_overrides.dart';
import '../../helpers/test_pubkeys.dart';
import '../../helpers/test_video_visibility_policy.dart';

class _MockNostrClient extends Mock implements NostrClient {}

class _MockVideosRepository extends Mock implements VideosRepository {}

class _MockContentBlocklistRepository extends Mock
    implements ContentBlocklistRepository {}

class _MockProfilePinsRepository extends Mock
    implements ProfilePinsRepository {}

class _OnlineConnectionStatusService extends ConnectionStatusService {
  @override
  bool get isOnline => true;
}

/// A relay that knows which profiles are requested from it.
class _Relay {
  /// What it sends every request for the author of these videos.
  final stored = <Event>[];

  /// Every request it got, open or not, by author.
  final requests = <String>[];

  /// The requests still open, by author.
  final open = <String, StreamController<Event>>{};

  /// The authors whose requests it accepts but never answers.
  final silent = <String>{};

  Stream<Event> request(List<Filter> filters, void Function() onEose) {
    final author = filters.first.authors!.single;
    requests.add(author);
    late final StreamController<Event> controller;
    // Single-subscription with an async onCancel: fake time cannot drive any
    // other cancel() future.
    controller = StreamController<Event>(
      onListen: () {
        if (silent.contains(author)) return;
        stored.where((video) => video.pubkey == author).forEach(controller.add);
        onEose();
      },
      onCancel: () async {
        if (identical(open[author], controller)) open.remove(author);
      },
    );
    open[author] = controller;
    return controller.stream;
  }

  /// Ends the request for [author] the way `NostrClient` does once every
  /// relay refused it.
  void refuse(String author) {
    final controller = open[author]!
      ..addError(
        const RelaySubscriptionRefusedException(
          'error: too many subscriptions (max 100)',
        ),
      );
    unawaited(controller.close());
  }
}

/// A profile page, or the fullscreen feed opened from it: each has a
/// [ProfileFeedScope] of its own.
class _ProfileView extends StatelessWidget {
  const _ProfileView(this.author);

  final String author;

  @override
  Widget build(BuildContext context) => Scaffold(
    body: ProfileFeedScope(
      userIdHex: author,
      child: BlocBuilder<ProfileFeedCubit, ProfileFeedState>(
        builder: (_, state) => Column(
          children: [for (final video in state.videos) Text('${video.title}')],
        ),
      ),
    ),
  );
}

Event _video(
  String author,
  String title, {
  String host = 'media.divine.video',
}) => Event(
  author,
  NIP71VideoKinds.addressableShortVideo,
  [
    ['d', title],
    ['title', title],
    ['url', 'https://$host/$title.mp4'],
    ['m', 'video/mp4'],
  ],
  '',
  createdAt: 1787236269,
);

void main() {
  setUpAll(() {
    registerFallbackValue(<Filter>[]);
    registerFallbackValue(<VideoEvent>[]);
  });

  group('the relay request of an open profile', () {
    final alice = testPubkeyFromSeed(1);
    final bob = testPubkeyFromSeed(2);

    late _Relay relay;
    late _MockNostrClient nostrClient;
    late int connectedRelays;
    late StreamController<Map<String, RelayConnectionStatus>> relayStatuses;

    /// Holds back the cache a view reads before it asks the relay.
    Completer<void>? cacheRead;

    setUp(() {
      relay = _Relay();
      cacheRead = null;
      connectedRelays = 1;
      relayStatuses = StreamController.broadcast();
      nostrClient = _MockNostrClient();
      when(() => nostrClient.isInitialized).thenReturn(true);
      when(() => nostrClient.publicKey).thenReturn('');
      when(
        () => nostrClient.connectedRelayCount,
      ).thenAnswer((_) => connectedRelays);
      when(
        () => nostrClient.relayStatusStream,
      ).thenAnswer((_) => relayStatuses.stream);
      when(nostrClient.retryDisconnectedRelays).thenAnswer((_) async {});
      when(
        () => nostrClient.subscribe(any(), onEose: any(named: 'onEose')),
      ).thenAnswer(
        (call) => relay.request(
          call.positionalArguments.first as List<Filter>,
          call.namedArguments[#onEose] as void Function(),
        ),
      );
    });

    tearDown(() => relayStatuses.close());

    /// A repository whose server knows no video, so all of them come from the
    /// relay.
    VideosRepository createVideosRepository(VideoVisibilityPolicy policy) {
      final repository = _MockVideosRepository();
      stubVideoVisibility(repository, visibilityPolicy: policy);
      when(
        () => repository.getAuthorFeed(
          authorPubkey: any(named: 'authorPubkey'),
          before: any(named: 'before'),
          relaySeed: any(named: 'relaySeed'),
          skipCache: any(named: 'skipCache'),
        ),
      ).thenAnswer(
        (call) async => AuthorFeedResult(
          authorPubkey: call.namedArguments[#authorPubkey] as String,
          videos: call.namedArguments[#relaySeed] as List<VideoEvent>,
          hasMore: false,
        ),
      );
      when(
        () => repository.getPinnedVideos(any()),
      ).thenAnswer((_) async => null);
      return repository;
    }

    /// Runs [body] over an app that shows no profile yet, then ends the
    /// service so its timers don't outlive the test.
    Future<void> runApp(
      WidgetTester tester,
      Future<void> Function(
        VideoEventService service,
        ProviderContainer container,
      )
      body,
    ) async {
      SharedPreferences.setMockInitialValues({});
      addTearDown(() => SharedPreferences.setMockInitialValues({}));
      final preferences = await SharedPreferences.getInstance();
      final hostFilter = DivineHostFilterService(preferences);
      final policy = testVideoVisibilityPolicy(
        divineHostFilterService: hostFilter,
      );
      final service = VideoEventService(
        nostrClient,
        crashReporter: const SilentCrashReporter(),
        visibilityPolicy: policy,
        connectionService: _OnlineConnectionStatusService(),
      );
      final blocklist = _MockContentBlocklistRepository();
      when(() => blocklist.shouldFilterFromFeeds(any())).thenReturn(false);
      when(() => blocklist.currentState).thenReturn(ContentPolicyState.empty());
      final pins = _MockProfilePinsRepository();
      when(() => pins.readCached(any())).thenAnswer((_) async {
        await cacheRead?.future;
        return null;
      });
      when(() => pins.fetch(any())).thenAnswer((_) async => const []);
      await tester.pumpWidget(
        testMaterialApp(
          mockSharedPreferences: preferences,
          additionalOverrides: [
            videoEventServiceProvider.overrideWithValue(service),
            divineHostFilterServiceProvider.overrideWithValue(hostFilter),
            // Replaced on every settings change, like the real one.
            videosRepositoryProvider.overrideWith((ref) {
              ref.watch(divineHostFilterVersionProvider);
              return createVideosRepository(policy);
            }),
            contentBlocklistRepositoryProvider.overrideWithValue(blocklist),
            profilePinsRepositoryProvider.overrideWithValue(pins),
          ],
          home: const SizedBox(),
        ),
      );
      final container = ProviderScope.containerOf(
        tester.element(find.byType(SizedBox).first),
      );
      await body(service, container);
      await tester.pumpWidget(const SizedBox());
      service.dispose();
    }

    NavigatorState navigator(WidgetTester tester) =>
        tester.state<NavigatorState>(find.byType(Navigator));

    /// Waits until the open views show what the relay sent.
    Future<void> settle(WidgetTester tester) async {
      await tester.pumpAndSettle();
      await tester.pump(ProfileFeedCubit.relaySnapshotAudit);
      await tester.pumpAndSettle();
    }

    Future<void> open(WidgetTester tester, String author) async {
      navigator(tester).push(
        MaterialPageRoute<void>(builder: (_) => _ProfileView(author)),
      );
      await settle(tester);
    }

    Future<void> goBack(WidgetTester tester) async {
      navigator(tester).pop();
      await settle(tester);
    }

    testWidgets('ends when its only view closes', (tester) async {
      await runApp(tester, (_, _) async {
        await open(tester, alice);
        expect(relay.open.keys, [alice]);

        await goBack(tester);

        expect(relay.open.keys, isEmpty);
      });
    });

    testWidgets('brings videos to the view left open by the other one', (
      tester,
    ) async {
      await runApp(tester, (_, _) async {
        await open(tester, alice);
        await open(tester, alice);
        expect(relay.requests, [alice]);

        await goBack(tester);
        expect(relay.open.keys, [alice]);
        relay.open[alice]!.add(_video(alice, 'new'));
        await settle(tester);

        expect(find.text('new'), findsOneWidget);
        await goBack(tester);
        expect(relay.requests, [alice]);
        expect(relay.open.keys, isEmpty);
      });
    });

    testWidgets('stays open when another view closes before it asked', (
      tester,
    ) async {
      await runApp(tester, (_, _) async {
        await open(tester, alice);
        final slowRead = cacheRead = Completer<void>();
        await open(tester, alice);

        await goBack(tester);
        slowRead.complete();
        await settle(tester);

        expect(relay.requests, [alice]);
        expect(relay.open.keys, [alice]);
      });
    });

    testWidgets('is still retried after one of its two views closed', (
      tester,
    ) async {
      await runApp(tester, (_, _) async {
        await open(tester, alice);
        await open(tester, alice);
        relay.refuse(alice);
        navigator(tester).pop();
        await tester.pumpAndSettle();
        expect(relay.requests, [alice]);

        await tester.pump(const Duration(seconds: 2));

        expect(relay.requests, [alice, alice]);
        expect(relay.open.keys, [alice]);
      });
    });

    testWidgets('is not retried after its last view closed', (tester) async {
      await runApp(tester, (_, _) async {
        await open(tester, alice);
        await open(tester, alice);
        relay.refuse(alice);
        navigator(tester).pop();
        await tester.pumpAndSettle();
        navigator(tester).pop();
        await tester.pumpAndSettle();
        expect(relay.requests, [alice]);

        await tester.pump(const Duration(minutes: 5));

        expect(relay.requests, [alice]);
      });
    });

    testWidgets('ends with the view that was refreshed', (tester) async {
      await runApp(tester, (_, _) async {
        await open(tester, alice);
        tester
            .element(
              find.byType(BlocBuilder<ProfileFeedCubit, ProfileFeedState>),
            )
            .read<ProfileFeedCubit>()
            .add(const ProfileFeedRefreshRequested());
        await settle(tester);
        expect(relay.open.keys, [alice]);

        await goBack(tester);

        expect(relay.open.keys, isEmpty);
      });
    });

    testWidgets('stays open under the profile of someone else', (tester) async {
      await runApp(tester, (_, _) async {
        await open(tester, alice);
        await open(tester, bob);
        expect(relay.open.keys, unorderedEquals([alice, bob]));

        await goBack(tester);
        expect(relay.open.keys, [alice]);
        relay.open[alice]!.add(_video(alice, 'new'));
        await settle(tester);

        expect(find.text('new'), findsOneWidget);
        await goBack(tester);
        expect(relay.requests, [alice, bob]);
        expect(relay.open.keys, isEmpty);
      });
    });

    testWidgets('is still retried under the profile of someone else', (
      tester,
    ) async {
      await runApp(tester, (_, _) async {
        await open(tester, alice);
        relay.refuse(alice);
        navigator(tester).push(
          MaterialPageRoute<void>(builder: (_) => _ProfileView(bob)),
        );
        await tester.pumpAndSettle();
        expect(relay.requests, [alice, bob]);

        await tester.pump(const Duration(seconds: 2));

        expect(relay.requests, [alice, bob, alice]);
        expect(relay.open.keys, unorderedEquals([alice, bob]));
      });
    });

    testWidgets('is left alone when only another profile got no answer', (
      tester,
    ) async {
      relay.silent.add(bob);
      await runApp(tester, (_, _) async {
        await open(tester, alice);
        await open(tester, bob);
        await open(tester, alice);

        await tester.pump(const Duration(seconds: 30));
        await tester.pump(const Duration(seconds: 10));

        expect(relay.requests, [alice, bob, bob]);
      });
    });

    testWidgets('is not cut off when the one of another profile times out', (
      tester,
    ) async {
      relay.silent.addAll([alice, bob]);
      await runApp(tester, (_, _) async {
        await open(tester, alice);
        await tester.pump(const Duration(seconds: 20));
        await open(tester, bob);
        final bobsRequest = relay.open[bob];

        // The first one times out 30 s after it was sent and is sent again
        // 10 s later, when the second one still has time to be answered.
        await tester.pump(const Duration(seconds: 10));
        await tester.pump(const Duration(seconds: 10));

        expect(relay.requests, [alice, bob, alice]);
        expect(relay.open[bob], same(bobsRequest));
      });
    });

    testWidgets('is made again for every open profile when relays change', (
      tester,
    ) async {
      await runApp(tester, (service, _) async {
        await open(tester, alice);
        await open(tester, bob);

        unawaited(service.resetAndResubscribeAll());
        await settle(tester);

        expect(relay.requests, [alice, bob, alice, bob]);
        expect(relay.open.keys, unorderedEquals([alice, bob]));
      });
    });

    testWidgets('is retried when the changed relays give no answer', (
      tester,
    ) async {
      await runApp(tester, (service, _) async {
        await open(tester, alice);
        relay.silent.add(alice);
        unawaited(service.resetAndResubscribeAll());
        await settle(tester);
        expect(relay.requests, [alice, alice]);

        await tester.pump(const Duration(seconds: 30));
        await tester.pump(const Duration(seconds: 10));

        expect(relay.requests, [alice, alice, alice]);
      });
    });

    testWidgets('is made again for every open profile once one of the changed '
        'relays connects', (tester) async {
      await runApp(tester, (service, _) async {
        await open(tester, alice);
        await open(tester, bob);
        connectedRelays = 0;
        service.resetAndResubscribeAll().ignore();
        await settle(tester);
        expect(relay.requests, [alice, bob]);

        connectedRelays = 1;
        relayStatuses.add({
          'wss://relay.divine.video': RelayConnectionStatus.connected(
            'wss://relay.divine.video',
          ),
        });
        await settle(tester);

        expect(relay.requests, [alice, bob, alice, bob]);
      });
    });

    testWidgets('is made once more when a setting changes over its views', (
      tester,
    ) async {
      relay.stored.addAll([
        _video(alice, 'hosted'),
        _video(alice, 'elsewhere', host: 'example.com'),
      ]);
      await runApp(tester, (_, container) async {
        final setting = container.read(divineHostFilterServiceProvider);
        await setting.setShowDivineHostedOnly(true);
        await open(tester, alice);
        await open(tester, alice);
        expect(find.text('hosted'), findsOneWidget);
        expect(find.text('elsewhere'), findsNothing);

        navigator(tester).push(
          MaterialPageRoute<void>(builder: (_) => const SizedBox()),
        );
        await tester.pumpAndSettle();
        await setting.setShowDivineHostedOnly(false);
        await goBack(tester);

        expect(find.text('elsewhere'), findsOneWidget);
        await goBack(tester);
        expect(find.text('elsewhere'), findsOneWidget);
        expect(relay.requests, [alice, alice]);
        expect(relay.open.keys, [alice]);
      });
    });
  });
}
