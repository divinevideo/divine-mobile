// ABOUTME: Pins how long a hashtag screen keeps its relay request open.
// ABOUTME: Real screen and services; only the relay client and REST are faked.

import 'dart:async';

import 'package:db_client/db_client.dart' hide Filter;
import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show MaterialPageRoute;
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart' show VideoEvent;
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/filter.dart';
import 'package:openvine/observability/crash_reporter.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/screens/hashtag_feed_screen.dart';
import 'package:openvine/services/connection_status_service.dart';
import 'package:openvine/services/event_router.dart';
import 'package:openvine/services/video_event_service.dart';
import 'package:videos_repository/videos_repository.dart';

import '../helpers/stub_video_visibility.dart';
import '../helpers/test_provider_overrides.dart';
import '../helpers/test_pubkeys.dart';

class _MockNostrClient extends Mock implements NostrClient {}

class _MockVideosRepository extends Mock implements VideosRepository {}

class _MockAppDatabase extends Mock implements AppDatabase {}

class _MockNostrEventsDao extends Mock implements NostrEventsDao {}

class _FakeFilter extends Fake implements Filter {}

class _OnlineConnectionStatusService extends ConnectionStatusService {
  @override
  bool get isOnline => true;
}

/// A relay that answers only when told to, and knows which hashtags are
/// requested from it.
class _Relay {
  /// Every request it got, open or not, by hashtag.
  final requests = <String>[];

  /// The requests still open, by hashtag.
  final open = <String, StreamController<Event>>{};

  /// Ends the stored videos of the latest request, by hashtag.
  final answer = <String, void Function()>{};

  /// Ends the request for [hashtag] the way `NostrClient` does once every
  /// relay refused it.
  Future<void> refuse(String hashtag) {
    final controller = open[hashtag]!
      ..addError(
        const RelaySubscriptionRefusedException(
          'error: too many subscriptions (max 100)',
        ),
      );
    return controller.close();
  }

  Stream<Event> request(List<Filter> filters, void Function() onEose) {
    final hashtag = filters.first.t?.join(',') ?? 'every video';
    requests.add(hashtag);
    answer[hashtag] = onEose;
    late final StreamController<Event> controller;
    controller = StreamController<Event>.broadcast(
      onCancel: () {
        if (identical(open[hashtag], controller)) open.remove(hashtag);
      },
    );
    open[hashtag] = controller;
    return controller.stream;
  }
}

Event _videoTagged(String hashtag) => Event(
  syntheticTestPubkey,
  NIP71VideoKinds.addressableShortVideo,
  [
    ['d', 'vine-$hashtag'],
    ['url', 'https://media.divine.video/$hashtag.mp4'],
    ['m', 'video/mp4'],
    ['t', hashtag],
  ],
  '',
  createdAt: 1787236269,
);

void main() {
  setUpAll(() {
    registerFallbackValue(_FakeFilter());
    registerFallbackValue(<Filter>[]);
  });

  group('$HashtagFeedScreen relay request', () {
    late _MockNostrClient nostrClient;
    late _MockVideosRepository videosRepository;
    late StreamController<Map<String, RelayConnectionStatus>> relayStatuses;
    late _Relay relay;
    late int connectedRelays;

    setUp(() {
      relay = _Relay();
      connectedRelays = 1;
      relayStatuses = StreamController.broadcast();
      nostrClient = _MockNostrClient();
      videosRepository = _MockVideosRepository();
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
      when(
        () => videosRepository.getHashtagFeedVideos(
          hashtag: any(named: 'hashtag'),
        ),
      ).thenAnswer(
        (_) async => const HashtagFeedVideosResult.success(<VideoEvent>[]),
      );
      stubVideoVisibility(videosRepository);
    });

    tearDown(() => relayStatuses.close());

    /// Runs [body] over an app that shows no hashtag yet, then ends the
    /// service so its timers don't outlive the test.
    Future<void> runApp(
      WidgetTester tester,
      Future<void> Function(VideoEventService service) body, {
      Widget home = const SizedBox(),
      EventRouter? eventRouter,
    }) async {
      final service = VideoEventService(
        nostrClient,
        crashReporter: const SilentCrashReporter(),
        visibilityPolicy: const VideoVisibilityPolicy(),
        connectionService: _OnlineConnectionStatusService(),
        eventRouter: eventRouter,
      );
      await tester.pumpWidget(
        testMaterialApp(
          additionalOverrides: [
            videoEventServiceProvider.overrideWithValue(service),
            videosRepositoryProvider.overrideWithValue(videosRepository),
            subscribedListVideoCacheProvider.overrideWithValue(null),
          ],
          home: home,
        ),
      );
      await tester.pumpAndSettle();
      await body(service);
      await tester.pumpWidget(const SizedBox());
      service.dispose();
    }

    Future<void> open(WidgetTester tester, String hashtag) async {
      tester
          .state<NavigatorState>(find.byType(Navigator))
          .push(
            MaterialPageRoute<void>(
              builder: (_) => HashtagFeedScreen(hashtag: hashtag),
            ),
          );
      await tester.pumpAndSettle();
    }

    Future<void> leave(WidgetTester tester) async {
      tester.state<NavigatorState>(find.byType(Navigator)).pop();
      await tester.pumpAndSettle();
    }

    testWidgets('ends when the screen closes', (tester) async {
      await runApp(tester, (_) async {
        await open(tester, 'cats');
        expect(relay.open.keys, ['cats']);

        await leave(tester);

        expect(relay.open.keys, isEmpty);
      });
    });

    testWidgets('ends for each hashtag when its own screen closes', (
      tester,
    ) async {
      await runApp(tester, (service) async {
        await open(tester, 'cats');
        await open(tester, 'dogs');
        expect(relay.open.keys, ['cats', 'dogs']);

        await leave(tester);
        expect(relay.open.keys, ['cats']);
        expect(service.isSubscribed(SubscriptionType.hashtag), isTrue);

        await leave(tester);
        expect(relay.open.keys, isEmpty);
        expect(service.isSubscribed(SubscriptionType.hashtag), isFalse);
      });
    });

    testWidgets('stays open while the same hashtag is open underneath', (
      tester,
    ) async {
      await runApp(tester, (_) async {
        await open(tester, 'cats');
        await open(tester, 'cats');

        await leave(tester);
        expect(relay.open.keys, ['cats']);

        await leave(tester);
        expect(relay.open.keys, isEmpty);
      });
    });

    testWidgets('ends when the screen moves on to another hashtag', (
      tester,
    ) async {
      final hashtag = ValueNotifier('cats');
      addTearDown(hashtag.dispose);
      await runApp(
        tester,
        home: ValueListenableBuilder<String>(
          valueListenable: hashtag,
          builder: (_, value, _) => HashtagFeedScreen(hashtag: value),
        ),
        (_) async {
          expect(relay.open.keys, ['cats']);

          hashtag.value = 'dogs';
          await tester.pumpAndSettle();

          expect(relay.open.keys, ['dogs']);
        },
      );
    });

    testWidgets('does not outlive a screen closed while it was being set up', (
      tester,
    ) async {
      final cacheRead = Completer<List<Event>>();
      final database = _MockAppDatabase();
      final eventsDao = _MockNostrEventsDao();
      when(() => database.nostrEventsDao).thenReturn(eventsDao);
      when(
        () => eventsDao.getEventsByFilter(any(), sortBy: any(named: 'sortBy')),
      ).thenAnswer((_) => cacheRead.future);
      await runApp(tester, eventRouter: EventRouter(database), (_) async {
        await open(tester, 'cats');
        expect(relay.requests, isEmpty);

        await leave(tester);
        cacheRead.complete([]);
        await tester.pumpAndSettle();

        expect(relay.open.keys, isEmpty);
      });
    });

    testWidgets('is made once when reopened while it was being set up', (
      tester,
    ) async {
      final cacheReads = <Completer<List<Event>>>[];
      final database = _MockAppDatabase();
      final eventsDao = _MockNostrEventsDao();
      when(() => database.nostrEventsDao).thenReturn(eventsDao);
      when(
        () => eventsDao.getEventsByFilter(any(), sortBy: any(named: 'sortBy')),
      ).thenAnswer((_) {
        cacheReads.add(Completer());
        return cacheReads.last.future;
      });
      await runApp(tester, eventRouter: EventRouter(database), (_) async {
        await open(tester, 'cats');
        await leave(tester);
        await open(tester, 'cats');
        for (final cacheRead in cacheReads) {
          cacheRead.complete([]);
        }
        await tester.pumpAndSettle();

        expect(relay.requests, ['cats']);
        expect(relay.open.keys, ['cats']);
      });
    });

    testWidgets('is not made after leaving when a relay connects', (
      tester,
    ) async {
      connectedRelays = 0;
      await runApp(tester, (_) async {
        await open(tester, 'cats');
        await leave(tester);

        connectedRelays = 1;
        relayStatuses.add({
          'wss://relay.divine.video': RelayConnectionStatus.connected(
            'wss://relay.divine.video',
          ),
        });
        await tester.pumpAndSettle();

        expect(relay.requests, isEmpty);
      });
    });

    testWidgets('is not retried after leaving when it failed', (tester) async {
      await runApp(tester, (_) async {
        await open(tester, 'cats');
        relay.open['cats']!.addError(Exception('connection lost'));
        await tester.pump();

        await leave(tester);
        await tester.pump(const Duration(seconds: 10));

        expect(relay.requests, ['cats']);
      });
    });

    testWidgets('is not retried after leaving when no relay answered', (
      tester,
    ) async {
      await runApp(tester, (_) async {
        await open(tester, 'cats');
        await tester.pump(const Duration(seconds: 30));

        await leave(tester);
        await tester.pump(const Duration(seconds: 10));

        expect(relay.requests, ['cats']);
      });
    });

    testWidgets('is made again when every relay refused it', (tester) async {
      await runApp(tester, (_) async {
        await open(tester, 'cats');
        await relay.refuse('cats');
        await open(tester, 'dogs');

        await tester.pump(const Duration(seconds: 2));

        expect(relay.requests, ['cats', 'dogs', 'cats']);
        expect(relay.open.keys, unorderedEquals(['cats', 'dogs']));
      });
    });

    testWidgets('is not made again after leaving when every relay refused it', (
      tester,
    ) async {
      await runApp(tester, (_) async {
        await open(tester, 'cats');
        await relay.refuse('cats');
        await leave(tester);

        await tester.pump(const Duration(minutes: 5));

        expect(relay.requests, ['cats']);
      });
    });

    testWidgets('is made again when no relay answers it under another one', (
      tester,
    ) async {
      await runApp(tester, (_) async {
        await open(tester, 'cats');
        await open(tester, 'dogs');
        relay.answer['dogs']!();

        await tester.pump(const Duration(seconds: 30));
        await tester.pump(const Duration(seconds: 10));

        expect(relay.requests, ['cats', 'dogs', 'cats']);
      });
    });

    testWidgets('is not made again after leaving when the relays ended it', (
      tester,
    ) async {
      await runApp(tester, (_) async {
        await open(tester, 'cats');
        await relay.open['cats']!.close();
        await tester.pump();
        await leave(tester);

        // Another hashtag that waits for a relay must not bring this one back.
        connectedRelays = 0;
        await open(tester, 'dogs');
        connectedRelays = 1;
        await tester.pump(const Duration(seconds: 5));

        expect(relay.requests, ['cats']);
      });
    });

    testWidgets('is not made again after leaving while another one waits', (
      tester,
    ) async {
      await runApp(tester, (_) async {
        await open(tester, 'cats');
        // Nobody answers, so this one is dropped and waits 10 s for a retry.
        await tester.pump(const Duration(seconds: 30));
        await open(tester, 'dogs');
        await relay.open['dogs']!.close();
        await leave(tester);

        await tester.pump(const Duration(seconds: 5));

        expect(relay.requests, ['cats', 'dogs']);
      });
    });

    testWidgets('is made for every open hashtag when a relay connects', (
      tester,
    ) async {
      connectedRelays = 0;
      await runApp(tester, (_) async {
        await open(tester, 'cats');
        await open(tester, 'dogs');

        connectedRelays = 1;
        relayStatuses.add({
          'wss://relay.divine.video': RelayConnectionStatus.connected(
            'wss://relay.divine.video',
          ),
        });
        await tester.pumpAndSettle();

        expect(relay.requests, ['cats', 'dogs']);
      });
    });

    testWidgets('is retried for the hashtag underneath, not the one left', (
      tester,
    ) async {
      connectedRelays = 0;
      await runApp(tester, (_) async {
        await open(tester, 'cats');
        await open(tester, 'dogs');
        await leave(tester);

        connectedRelays = 1;
        relayStatuses.add({
          'wss://relay.divine.video': RelayConnectionStatus.connected(
            'wss://relay.divine.video',
          ),
        });
        await tester.pumpAndSettle();

        expect(relay.requests, ['cats']);
      });
    });

    testWidgets('is retried only for the hashtag no relay answered', (
      tester,
    ) async {
      await runApp(tester, (_) async {
        await open(tester, 'cats');
        relay.answer['cats']!();
        await open(tester, 'dogs');

        await tester.pump(const Duration(seconds: 30));
        await tester.pump(const Duration(seconds: 10));

        expect(relay.requests, ['cats', 'dogs', 'dogs']);
      });
    });

    testWidgets('is still retried when another hashtag was answered since', (
      tester,
    ) async {
      connectedRelays = 0;
      await runApp(tester, (_) async {
        await open(tester, 'cats');
        await open(tester, 'dogs');
        connectedRelays = 1;
        relayStatuses.add({
          'wss://relay.divine.video': RelayConnectionStatus.connected(
            'wss://relay.divine.video',
          ),
        });
        await tester.pumpAndSettle();
        expect(relay.requests, ['cats', 'dogs']);

        relay.answer['cats']!();
        await tester.pump(const Duration(seconds: 30));
        await tester.pump(const Duration(seconds: 10));

        expect(relay.requests, ['cats', 'dogs', 'dogs']);
      });
    });

    testWidgets('is retried when it fails after it was answered', (
      tester,
    ) async {
      await runApp(tester, (_) async {
        await open(tester, 'cats');
        relay.answer['cats']!();
        relay.open['cats']!.addError(Exception('connection lost'));
        await tester.pump();

        await tester.pump(const Duration(seconds: 10));

        expect(relay.requests, ['cats', 'cats']);
      });
    });

    testWidgets('stays open while the hashtag underneath is retried', (
      tester,
    ) async {
      await runApp(tester, (_) async {
        await open(tester, 'cats');
        await open(tester, 'dogs');
        final dogs = relay.open['dogs'];
        relay.answer['dogs']!();
        relay.open['cats']!.addError(Exception('connection lost'));
        await tester.pump();

        await tester.pump(const Duration(seconds: 10));

        expect(relay.requests, ['cats', 'dogs', 'cats']);
        expect(relay.open['dogs'], same(dogs));
        expect(dogs, isNotNull);
      });
    });

    testWidgets('is retried without waiting for another hashtag when the '
        'relays ended it after answering', (tester) async {
      await runApp(tester, (_) async {
        await open(tester, 'cats');
        relay.answer['cats']!();
        await relay.refuse('cats');
        await open(tester, 'dogs');

        await tester.pump(const Duration(seconds: 2));
        expect(relay.requests, ['cats', 'dogs', 'cats']);
        relay.answer['cats']!();

        await tester.pump(const Duration(seconds: 28));
        await tester.pump(const Duration(seconds: 10));
        expect(relay.requests, ['cats', 'dogs', 'cats', 'dogs']);
      });
    });

    testWidgets('starts over when relays change, except for a hashtag that is '
        'left meanwhile', (tester) async {
      await runApp(tester, (service) async {
        await open(tester, 'cats');
        await open(tester, 'dogs');
        await open(tester, 'birds');
        expect(relay.open.keys, ['cats', 'dogs', 'birds']);
        final before = relay.open.values.toList();

        await tester.runAsync(() async {
          final reset = service.resetAndResubscribeAll();
          service.unsubscribeFromHashtagVideos('birds');
          await reset;
        });
        await tester.pump();

        expect(relay.open.keys, ['cats', 'dogs']);
        for (final request in before) {
          expect(relay.open.values, isNot(contains(request)));
        }
      });
    });

    testWidgets('keeps bringing videos to a hashtag under another one', (
      tester,
    ) async {
      await runApp(tester, (service) async {
        await open(tester, 'cats');
        await open(tester, 'dogs');

        relay.open['cats']!.add(_videoTagged('cats'));
        await tester.pump();

        expect(service.getVideoEventsByHashtags(['cats']), hasLength(1));
      });
    });

    testWidgets('takes no videos of a hashtag that was left', (tester) async {
      await runApp(tester, (service) async {
        await open(tester, 'cats');
        await open(tester, 'dogs');
        await leave(tester);

        relay.open['cats']!
          ..add(_videoTagged('dogs'))
          ..add(_videoTagged('cats'));
        await tester.pumpAndSettle();

        expect(service.getVideoEventsByHashtags(['dogs']), isEmpty);
        expect(service.getVideoEventsByHashtags(['cats']), hasLength(1));
      });
    });

    testWidgets('is made again on return, with the received videos kept', (
      tester,
    ) async {
      await runApp(tester, (service) async {
        await open(tester, 'cats');
        relay.open['cats']!.add(_videoTagged('cats'));
        await tester.pump();
        await leave(tester);
        expect(service.getVideoEventsByHashtags(['cats']), hasLength(1));

        await open(tester, 'cats');

        expect(relay.requests, ['cats', 'cats']);
        expect(relay.open.keys, ['cats']);
      });
    });
  });
}
