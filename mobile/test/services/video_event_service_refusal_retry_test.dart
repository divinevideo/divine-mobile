// ABOUTME: Tests for feeds whose request every relay refused (#12441)
// ABOUTME: The feed asks again by itself, with growing pauses, until it is left

import 'dart:async';

import 'package:db_client/db_client.dart' hide Filter;
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/filter.dart';
import 'package:openvine/observability/crash_reporter.dart';
import 'package:openvine/services/connection_status_service.dart';
import 'package:openvine/services/event_router.dart';
import 'package:openvine/services/performance_monitoring_service.dart';
import 'package:openvine/services/video_event_service.dart';
import 'package:unified_logger/unified_logger.dart';
import 'package:videos_repository/videos_repository.dart'
    show VideoVisibilityPolicy;

import '../helpers/test_pubkeys.dart';

class _MockNostrClient extends Mock implements NostrClient {}

class _MockAppDatabase extends Mock implements AppDatabase {}

class _MockNostrEventsDao extends Mock implements NostrEventsDao {}

class _FakeFilter extends Fake implements Filter {}

class _FakeConnectionStatusService extends ConnectionStatusService {
  @override
  bool get isOnline => true;

  @override
  bool get isConnected => true;
}

/// One request the service sent to the relays.
class _Request {
  _Request(this.filters, this.sentAt, this.answer);

  final List<Map<String, dynamic>> filters;
  final Duration sentAt;

  /// Tells the service that the relays sent everything they have stored.
  final void Function() answer;

  // Single-subscription with an async onCancel: fakeAsync cannot drive any
  // other cancel() future, so a request sent after one would never show up.
  late final StreamController<Event> _controller = StreamController<Event>(
    onCancel: () async {
      isCancelled = true;
      await cancelled?.future;
    },
  );

  bool isCancelled = false;

  /// Holds the cancel of this request open until completed.
  Completer<void>? cancelled;

  Stream<Event> get stream => _controller.stream;

  /// Ends the request the way `NostrClient` does once every relay sent CLOSED.
  void refuse([String reason = 'error: too many subscriptions (max 100)']) {
    _controller.addError(RelaySubscriptionRefusedException(reason));
    unawaited(_controller.close());
  }

  /// Breaks the request off the way a lost connection does.
  void fail() => _controller.addError(Exception('connection lost'));

  /// Ends the request the way `NostrClient` does when it shuts down.
  void end() => unawaited(_controller.close());
}

void main() {
  setUpAll(() {
    registerFallbackValue(<Filter>[]);
    registerFallbackValue(_FakeFilter());
  });

  group('a feed every relay refused', () {
    final alice = testPubkeyFromSeed(1);
    final bob = testPubkeyFromSeed(2);

    late _MockNostrClient nostrClient;
    late _FakeConnectionStatusService connectionService;
    late StreamController<Map<String, RelayConnectionStatus>> relayStatuses;
    late VideoEventService service;
    late List<_Request> requests;
    late int connectedRelayCount;
    late void Function(_Request request) onRequest;

    late EventRouter? eventRouter;

    VideoEventService createService() => VideoEventService(
      nostrClient,
      eventRouter: eventRouter,
      crashReporter: const SilentCrashReporter(),
      visibilityPolicy: const VideoVisibilityPolicy(),
      performanceMonitor: const NoOpPerformanceTraceMonitor(),
      connectionService: connectionService,
    );

    setUp(() {
      nostrClient = _MockNostrClient();
      connectionService = _FakeConnectionStatusService();
      relayStatuses = StreamController.broadcast();
      requests = [];
      connectedRelayCount = 1;
      onRequest = (_) {};
      eventRouter = null;

      when(() => nostrClient.isInitialized).thenReturn(true);
      when(() => nostrClient.publicKey).thenReturn('');
      when(
        () => nostrClient.connectedRelayCount,
      ).thenAnswer((_) => connectedRelayCount);
      when(
        () => nostrClient.relayStatusStream,
      ).thenAnswer((_) => relayStatuses.stream);
      when(nostrClient.retryDisconnectedRelays).thenAnswer((_) async {});

      service = createService();
    });

    tearDown(() {
      service.dispose();
      unawaited(relayStatuses.close());
      connectionService.dispose();
    });

    /// Records every request the service sends, with when it was sent.
    void recordRequests(Duration Function() now) {
      when(
        () => nostrClient.subscribe(any(), onEose: any(named: 'onEose')),
      ).thenAnswer((invocation) {
        final filters = invocation.positionalArguments.first as List<Filter>;
        final request = _Request(
          [
            for (final filter in filters) filter.toJson(),
          ],
          now(),
          invocation.namedArguments[#onEose] as void Function(),
        );
        requests.add(request);
        onRequest(request);
        return request.stream;
      });
    }

    /// Runs [body] in fake time, then checks that disposing the service leaves
    /// no retry behind.
    void inFakeTime(void Function(FakeAsync fake) body) {
      fakeAsync((fake) {
        recordRequests(() => fake.elapsed);
        body(fake);
        service.dispose();
        fake.flushMicrotasks();
        expect(fake.pendingTimers, isEmpty);
        // tearDown disposes the service too, and a second dispose throws.
        service = createService();
      });
    }

    void open(
      FakeAsync fake,
      SubscriptionType type, {
      List<String>? authors,
      List<String>? hashtags,
      bool includeReposts = false,
    }) {
      unawaited(
        service.subscribeToVideoFeed(
          subscriptionType: type,
          authors: authors,
          hashtags: hashtags,
          includeReposts: includeReposts,
          // These open side by side, one screen on top of another.
          replace: !const {
            SubscriptionType.hashtag,
            SubscriptionType.profile,
          }.contains(type),
          limit: 50,
        ),
      );
      fake.flushMicrotasks();
    }

    for (final (type, authors, hashtags, includeReposts) in [
      (SubscriptionType.homeFeed, [alice, bob], null, false),
      (SubscriptionType.discovery, null, null, false),
      (SubscriptionType.hashtag, null, ['cats'], false),
      (SubscriptionType.profile, [alice], null, true),
    ]) {
      test('asks again by itself with the same request (${type.name})', () {
        inFakeTime((fake) {
          open(
            fake,
            type,
            authors: authors,
            hashtags: hashtags,
            includeReposts: includeReposts,
          );
          expect(requests, hasLength(1));

          requests.single.refuse();
          fake.elapse(const Duration(seconds: 12));

          expect(requests, hasLength(2));
          expect(requests.last.filters, equals(requests.first.filters));
          expect(service.isSubscribed(type), isTrue);
        });
      });
    }

    test('waits longer after each refusal, up to a minute', () {
      inFakeTime((fake) {
        onRequest = (request) => scheduleMicrotask(request.refuse);
        open(fake, SubscriptionType.discovery);

        fake.elapse(const Duration(minutes: 5));

        expect(
          [for (final request in requests) request.sentAt.inSeconds],
          equals([0, 2, 6, 14, 30, 62, 122, 182, 242]),
        );
      });
    });

    test('is asked for at once when it is opened again', () {
      inFakeTime((fake) {
        open(fake, SubscriptionType.hashtag, hashtags: ['cats']);
        requests.single.refuse();
        fake.flushMicrotasks();

        open(fake, SubscriptionType.hashtag, hashtags: ['cats']);
        expect(requests, hasLength(2));

        fake.elapse(const Duration(seconds: 20));
        expect(
          requests,
          hasLength(2),
          reason: 'the retry that was waiting must not ask a second time',
        );
      });
    });

    test('starts over with the shortest pause when it is opened again', () {
      inFakeTime((fake) {
        onRequest = (request) => scheduleMicrotask(request.refuse);
        open(fake, SubscriptionType.discovery);
        fake.elapse(const Duration(seconds: 15));
        requests.clear();

        open(fake, SubscriptionType.discovery);
        fake.elapse(const Duration(seconds: 20));

        expect(
          [for (final request in requests) request.sentAt.inSeconds],
          equals([15, 17, 21, 29]),
        );
      });
    });

    test('is asked for again when it was opened twice at once', () {
      inFakeTime((fake) {
        // Neither call has reached the relays when the other one starts.
        unawaited(service.subscribeToUserVideos(alice));
        unawaited(service.subscribeToUserVideos(alice));
        fake.flushMicrotasks();
        expect(requests, hasLength(1), reason: 'the second one reuses it');

        requests.single.refuse();
        fake.elapse(const Duration(seconds: 3));

        expect(requests, hasLength(2));
      });
    });

    test('stops asking once its profile is closed', () {
      inFakeTime((fake) {
        open(fake, SubscriptionType.profile, authors: [alice]);
        requests.single.refuse();
        fake.flushMicrotasks();

        unawaited(service.unsubscribeFromUserVideos(alice));
        fake.flushMicrotasks();
        expect(fake.pendingTimers, isEmpty);
        fake.elapse(const Duration(minutes: 5));

        expect(requests, hasLength(1));
      });
    });

    test('stops asking once its hashtag is left', () {
      inFakeTime((fake) {
        open(fake, SubscriptionType.hashtag, hashtags: ['cats']);
        requests.single.refuse();
        fake.flushMicrotasks();

        service.unsubscribeFromHashtagVideos('cats');
        fake.elapse(const Duration(minutes: 5));

        expect(requests, hasLength(1));
      });
    });

    test('is not asked for while every feed is being closed', () {
      inFakeTime((fake) {
        open(fake, SubscriptionType.homeFeed, authors: [alice]);
        open(fake, SubscriptionType.discovery);
        requests.last.refuse();
        fake.flushMicrotasks();
        final homeCancel = requests.first.cancelled = Completer<void>();

        unawaited(service.unsubscribeFromVideoFeed());
        fake.elapse(const Duration(seconds: 3));
        homeCancel.complete();
        fake.flushMicrotasks();

        expect(requests.first.isCancelled, isTrue);
        expect(requests, hasLength(2));
      });
    });

    for (final (type, authors) in [
      (SubscriptionType.discovery, null),
      (SubscriptionType.profile, [alice]),
    ]) {
      test('is asked for at once when the relays change, and then starts over '
          'with the shortest pause (${type.name})', () {
        inFakeTime((fake) {
          open(fake, type, authors: authors);
          requests.single.refuse();
          fake.flushMicrotasks();

          unawaited(service.resetAndResubscribeAll());
          fake.flushMicrotasks();
          expect(requests, hasLength(2));

          fake.elapse(const Duration(seconds: 20));
          expect(requests, hasLength(2), reason: 'the old retry adds none');

          requests.last.refuse();
          fake.elapse(const Duration(seconds: 3));
          expect(requests, hasLength(3));
        });
      });
    }

    test('is asked for again when opened while the other feeds close', () {
      inFakeTime((fake) {
        open(fake, SubscriptionType.discovery);
        final cancel = requests.single.cancelled = Completer<void>();
        unawaited(service.unsubscribeFromVideoFeed());
        open(fake, SubscriptionType.profile, authors: [alice]);
        cancel.complete();
        fake.flushMicrotasks();
        expect(requests, hasLength(2));

        requests.last.refuse();
        fake.elapse(const Duration(seconds: 3));

        expect(requests, hasLength(3));
        expect(requests.last.filters, equals(requests[1].filters));
      });
    });

    test('can be closed when opened while the other feeds close', () {
      inFakeTime((fake) {
        open(fake, SubscriptionType.discovery);
        final cancel = requests.single.cancelled = Completer<void>();
        unawaited(service.unsubscribeFromVideoFeed());
        open(fake, SubscriptionType.profile, authors: [alice]);
        cancel.complete();
        fake.flushMicrotasks();
        expect(service.isSubscribed(SubscriptionType.profile), isTrue);

        unawaited(service.unsubscribeFromUserVideos(alice));
        fake.flushMicrotasks();

        expect(requests.last.isCancelled, isTrue);
      });
    });

    group('when the relays change', () {
      /// Changes the relays and runs [meanwhile] before the feeds reopen.
      void changeRelays(FakeAsync fake, {required void Function() meanwhile}) {
        open(fake, SubscriptionType.discovery);
        open(fake, SubscriptionType.profile, authors: [alice]);
        final cancel = requests.first.cancelled = Completer<void>();
        unawaited(service.resetAndResubscribeAll());
        meanwhile();
        requests.clear();
        cancel.complete();
        fake.flushMicrotasks();
      }

      Iterable<Object?> authorsAskedFor() =>
          requests.map((request) => request.filters.first['authors']);

      test('opens its profile again', () {
        inFakeTime((fake) {
          changeRelays(fake, meanwhile: () {});

          expect(authorsAskedFor(), [
            null,
            [alice],
          ]);
        });
      });

      test('does not open a profile that was closed meanwhile', () {
        inFakeTime((fake) {
          changeRelays(
            fake,
            meanwhile: () =>
                unawaited(service.unsubscribeFromUserVideos(alice)),
          );

          expect(authorsAskedFor(), [null]);
        });
      });

      test('keeps the profile that was opened meanwhile', () {
        inFakeTime((fake) {
          late _Request opened;
          changeRelays(
            fake,
            meanwhile: () {
              open(fake, SubscriptionType.profile, authors: [bob]);
              opened = requests.last;
            },
          );

          expect(opened.filters.first['authors'], [bob]);
          expect(opened.isCancelled, isFalse);
          expect(authorsAskedFor(), [
            null,
            [alice],
          ]);
        });
      });
    });

    test('is asked for again after a relay change if no relay answered its '
        'hashtag yet', () {
      inFakeTime((fake) {
        open(fake, SubscriptionType.hashtag, hashtags: ['cats']);

        unawaited(service.resetAndResubscribeAll());
        fake.flushMicrotasks();

        expect(requests, hasLength(2));
        expect(requests.last.filters, requests.first.filters);
      });
    });

    test('is asked for again once a relay is back when the relays changed '
        'while none was connected', () {
      inFakeTime((fake) {
        open(fake, SubscriptionType.profile, authors: [alice]);
        open(fake, SubscriptionType.hashtag, hashtags: ['cats']);
        connectedRelayCount = 0;
        unawaited(
          expectLater(
            service.resetAndResubscribeAll(),
            throwsA(isA<RelayNotReadyException>()),
          ),
        );
        fake.flushMicrotasks();
        requests.clear();

        connectedRelayCount = 1;
        relayStatuses.add({
          'wss://relay.example': RelayConnectionStatus.connected(
            'wss://relay.example',
          ),
        });
        fake.flushMicrotasks();

        expect(
          requests.expand(
            (request) => request.filters.first['#t'] as List<Object?>? ?? [],
          ),
          ['cats'],
        );
      });
    });

    test('is asked for once when its hashtag is opened while the other feeds '
        'reopen after a relay change', () {
      inFakeTime((fake) {
        open(fake, SubscriptionType.profile, authors: [alice]);
        final cancel = requests.single.cancelled = Completer<void>();
        unawaited(service.resetAndResubscribeAll());
        open(fake, SubscriptionType.hashtag, hashtags: ['cats']);
        final cats = requests.last;
        cancel.complete();
        fake.flushMicrotasks();

        expect(requests, hasLength(3));
        expect(cats.isCancelled, isFalse);
      });
    });

    test('is left alone after a relay change if its hashtag was answered '
        'before another was opened over it', () {
      inFakeTime((fake) {
        open(fake, SubscriptionType.hashtag, hashtags: ['cats']);
        requests.single.answer();
        open(fake, SubscriptionType.hashtag, hashtags: ['dogs']);
        requests.last.answer();
        open(fake, SubscriptionType.hashtag, hashtags: ['cats']);
        expect(requests, hasLength(2));

        unawaited(service.resetAndResubscribeAll());
        fake.elapse(const Duration(minutes: 5));

        expect(requests, hasLength(2));
      });
    });

    test('is left alone after a relay change if its hashtag was answered', () {
      inFakeTime((fake) {
        open(fake, SubscriptionType.hashtag, hashtags: ['cats']);
        requests.single.answer();

        unawaited(service.resetAndResubscribeAll());
        fake.elapse(const Duration(minutes: 5));

        expect(requests, hasLength(1));
      });
    });

    group('while the videos on the device are read slowly', () {
      /// How long the next reads take, by hashtag. Others are instant.
      late Map<String, Duration> readTimes;

      setUp(() {
        readTimes = {};
        final database = _MockAppDatabase();
        final events = _MockNostrEventsDao();
        when(() => database.nostrEventsDao).thenReturn(events);
        when(
          () => events.getEventsByFilter(any(), sortBy: any(named: 'sortBy')),
        ).thenAnswer((invocation) async {
          final filter = invocation.positionalArguments.first as Filter;
          final readTime = readTimes[filter.t?.single];
          if (readTime != null) {
            final read = Completer<void>();
            Timer(readTime, read.complete);
            await read.future;
          }
          return [];
        });
        eventRouter = EventRouter(database);
        service.dispose();
        service = createService();
      });

      test('still notices that no relay answers', () {
        inFakeTime((fake) {
          readTimes['cats'] = const Duration(seconds: 31);
          open(fake, SubscriptionType.hashtag, hashtags: ['cats']);
          fake.elapse(const Duration(seconds: 31));
          expect(requests, hasLength(1));
          readTimes.clear();

          // The 30 s deadline, then a 10 s pause.
          fake.elapse(const Duration(seconds: 41));

          expect(requests, hasLength(2));
        });
      });

      test('asks for a hashtag once when it goes out before another', () {
        inFakeTime((fake) {
          onRequest = (request) => scheduleMicrotask(request.refuse);
          open(fake, SubscriptionType.hashtag, hashtags: ['cats']);
          // Refused for the sixth time at 62 s, so its pause ends at 122 s.
          fake.elapse(const Duration(seconds: 77));
          expect(requests, hasLength(6));
          onRequest = (_) {};

          // Losing the connection of the other one asks for both at 87 s.
          open(fake, SubscriptionType.hashtag, hashtags: ['dogs']);
          requests.last.fail();
          requests.clear();
          readTimes = {
            'cats': const Duration(seconds: 1),
            'dogs': const Duration(seconds: 50),
          };
          fake.elapse(const Duration(seconds: 12));
          expect(requests.single.sentAt, const Duration(seconds: 88));

          // No relay answers it by 118 s, so its next turn is at 127 s.
          fake.elapse(const Duration(seconds: 40));
          expect(
            requests.map((request) => request.sentAt.inSeconds),
            [88, 128],
          );

          // The other one is read by 137 s and goes out then.
          fake.elapse(const Duration(seconds: 9));
          expect(requests, hasLength(3));
        });
      });
    });

    test('is asked for again after a relay change if it is a hashtag', () {
      inFakeTime((fake) {
        open(fake, SubscriptionType.hashtag, hashtags: ['cats']);
        requests.single.refuse();
        fake.flushMicrotasks();

        unawaited(service.resetAndResubscribeAll());
        fake.elapse(const Duration(seconds: 3));

        expect(requests, hasLength(2));
      });
    });

    group('while another hashtag is open', () {
      Iterable<Object?> hashtagsAskedFor() => requests.expand(
        (request) => request.filters.first['#t'] as List<Object?>,
      );

      void openHashtag(FakeAsync fake, String hashtag) =>
          open(fake, SubscriptionType.hashtag, hashtags: [hashtag]);

      test('is asked for again without touching the other one', () {
        inFakeTime((fake) {
          openHashtag(fake, 'cats');
          openHashtag(fake, 'dogs');
          final dogs = requests.last;

          requests.first.refuse();
          fake.elapse(const Duration(seconds: 3));

          expect(hashtagsAskedFor(), ['cats', 'dogs', 'cats']);
          expect(dogs.isCancelled, isFalse);
        });
      });

      test('is still asked for when the other one was opened since', () {
        inFakeTime((fake) {
          openHashtag(fake, 'cats');
          requests.single.refuse();
          fake.elapse(const Duration(seconds: 1));

          openHashtag(fake, 'dogs');
          requests.last.answer();
          fake.elapse(const Duration(seconds: 2));

          expect(hashtagsAskedFor(), ['cats', 'dogs', 'cats']);
        });
      });

      test('is asked for again when it was opened a second time', () {
        inFakeTime((fake) {
          openHashtag(fake, 'cats');
          openHashtag(fake, 'dogs');
          openHashtag(fake, 'cats');
          expect(hashtagsAskedFor(), ['cats', 'dogs']);

          requests.first.refuse();
          fake.elapse(const Duration(seconds: 3));

          expect(hashtagsAskedFor(), ['cats', 'dogs', 'cats']);
        });
      });

      test('has pauses of its own', () {
        inFakeTime((fake) {
          onRequest = (request) => scheduleMicrotask(request.refuse);
          openHashtag(fake, 'cats');
          fake.elapse(const Duration(seconds: 20));
          requests.clear();

          openHashtag(fake, 'dogs');
          fake.elapse(const Duration(seconds: 7));

          expect(hashtagsAskedFor(), ['dogs', 'dogs', 'dogs']);
          fake.elapse(const Duration(seconds: 5));
          expect(hashtagsAskedFor(), ['dogs', 'dogs', 'dogs', 'cats']);
        });
      });

      test('stops asking only for the one that is left', () {
        inFakeTime((fake) {
          openHashtag(fake, 'cats');
          openHashtag(fake, 'dogs');
          for (final request in [...requests]) {
            request.refuse();
          }
          fake.flushMicrotasks();

          service.unsubscribeFromHashtagVideos('dogs');
          fake.elapse(const Duration(seconds: 3));

          expect(hashtagsAskedFor(), ['cats', 'dogs', 'cats']);
        });
      });

      test('is asked for once when another retry already did', () {
        inFakeTime((fake) {
          onRequest = (request) => scheduleMicrotask(request.refuse);
          openHashtag(fake, 'cats');
          fake.elapse(const Duration(seconds: 16));
          expect(hashtagsAskedFor(), ['cats', 'cats', 'cats', 'cats']);
          onRequest = (_) {};

          // Losing the connection of the other one asks for both 10 s later,
          // before the 16 s pause of this one ends.
          openHashtag(fake, 'dogs');
          requests.last.fail();
          requests.clear();
          fake.elapse(const Duration(seconds: 11));
          expect(hashtagsAskedFor(), ['cats', 'dogs']);
          fake.elapse(const Duration(seconds: 10));
          expect(hashtagsAskedFor(), ['cats', 'dogs']);
          for (final request in requests) {
            request.answer();
          }

          fake.elapse(const Duration(minutes: 5));
          expect(hashtagsAskedFor(), ['cats', 'dogs']);
        });
      });

      test('does not keep a silent relay from being given up on', () {
        inFakeTime((fake) {
          onRequest = (request) {
            if (request.filters.first['#t'].toString() == '[cats]') {
              scheduleMicrotask(request.refuse);
            }
          };
          openHashtag(fake, 'cats');
          openHashtag(fake, 'dogs');

          fake.elapse(const Duration(minutes: 20));

          // The first try and the three that a silent relay is allowed.
          expect(
            hashtagsAskedFor().where((hashtag) => hashtag == 'dogs'),
            hasLength(4),
          );
        });
      });

      test('does not keep a silent relay from being given up on when it also '
          'answers', () {
        inFakeTime((fake) {
          onRequest = (request) {
            if (request.filters.first['#t'].toString() == '[cats]') {
              // A relay can send what it stored and then close the request.
              scheduleMicrotask(() {
                request
                  ..answer()
                  ..refuse();
              });
            }
          };
          openHashtag(fake, 'cats');
          openHashtag(fake, 'dogs');

          fake.elapse(const Duration(minutes: 20));

          expect(
            hashtagsAskedFor().where((hashtag) => hashtag == 'cats'),
            hasLength(greaterThan(4)),
            reason: 'the refused one is never given up on',
          );
          expect(
            hashtagsAskedFor().where((hashtag) => hashtag == 'dogs'),
            hasLength(4),
          );
        });
      });

      test('keeps its request when the other one times out', () {
        inFakeTime((fake) {
          openHashtag(fake, 'cats');
          fake.elapse(const Duration(seconds: 29));
          openHashtag(fake, 'dogs');
          final dogs = requests.last;

          // The first one times out at 30 s and is asked for again at 40 s,
          // when the second one has waited for 11 s.
          fake.elapse(const Duration(seconds: 12));

          expect(hashtagsAskedFor(), ['cats', 'dogs', 'cats']);
          expect(dogs.isCancelled, isFalse);
        });
      });

      test('is asked for once when a relay is back before its retry', () {
        inFakeTime((fake) {
          openHashtag(fake, 'cats');
          fake.elapse(const Duration(seconds: 32));
          connectedRelayCount = 0;
          unawaited(
            expectLater(
              service.subscribeToVideoFeed(
                subscriptionType: SubscriptionType.hashtag,
                hashtags: ['dogs'],
                replace: false,
                limit: 50,
              ),
              throwsA(isA<RelayNotReadyException>()),
            ),
          );
          fake.flushMicrotasks();
          expect(hashtagsAskedFor(), ['cats']);

          fake.elapse(const Duration(seconds: 3));
          connectedRelayCount = 1;
          relayStatuses.add({
            'wss://relay.example': RelayConnectionStatus.connected(
              'wss://relay.example',
            ),
          });
          fake.flushMicrotasks();
          expect(hashtagsAskedFor(), ['cats', 'cats', 'dogs']);

          // The first one timed out at 30 s, so its own retry was due at 40 s.
          final sentAfterReconnect = requests.skip(1).toList();
          fake.elapse(const Duration(seconds: 25));

          expect(hashtagsAskedFor(), ['cats', 'cats', 'dogs']);
          expect(
            sentAfterReconnect.map((request) => request.isCancelled),
            everyElement(isFalse),
          );
        });
      });

      test('does not keep a silent relay from being noticed', () {
        inFakeTime((fake) {
          openHashtag(fake, 'cats');
          openHashtag(fake, 'dogs');
          requests.first.refuse();
          fake.elapse(const Duration(seconds: 3));
          requests.last.answer();
          expect(hashtagsAskedFor(), ['cats', 'dogs', 'cats']);

          // Nobody answers the other one: 30 s deadline, then a 10 s pause.
          fake.elapse(const Duration(seconds: 30));
          expect(service.isSubscribed(SubscriptionType.hashtag), isTrue);
          fake.elapse(const Duration(seconds: 8));

          expect(hashtagsAskedFor(), ['cats', 'dogs', 'cats', 'dogs']);
        });
      });
    });

    test('asks once, whatever words the relay refuses with', () {
      inFakeTime((fake) {
        open(fake, SubscriptionType.discovery);

        // The words also match the check for a broken connection, which has
        // its own retry.
        requests.single.refuse('error: storage connection timeout');
        fake.elapse(const Duration(seconds: 20));

        expect(requests, hasLength(2));
      });
    });

    test('waits for a relay when none is connected, then asks', () {
      inFakeTime((fake) {
        open(fake, SubscriptionType.profile, authors: [alice]);
        requests.single.refuse();
        connectedRelayCount = 0;
        fake.elapse(const Duration(seconds: 3));
        expect(requests, hasLength(1));

        connectedRelayCount = 1;
        relayStatuses.add({
          'wss://relay.divine.video': RelayConnectionStatus.connected(
            'wss://relay.divine.video',
          ),
        });
        fake.flushMicrotasks();

        expect(requests, hasLength(2));
        expect(requests.last.filters, equals(requests.first.filters));
      });
    });

    test('keeps the words of the relay out of the log', () {
      inFakeTime((fake) {
        const relayText = 'rate-limited: slow down, 203.0.113.7';
        open(fake, SubscriptionType.discovery);
        unawaited(LogCaptureService().clearAllLogs());

        requests.single.refuse(relayText);
        fake.elapse(const Duration(seconds: 3));

        final lines = LogCaptureService()
            .getRecentLogs()
            .map((entry) => '${entry.message} ${entry.error ?? ''}')
            .toList();
        expect(lines, contains(contains('reason=rate-limited')));
        expect(lines, isNot(contains(contains('203.0.113.7'))));
      });
    });

    group('when the client shuts down instead', () {
      test('is no longer marked as open and does not ask again', () {
        inFakeTime((fake) {
          open(fake, SubscriptionType.discovery);
          requests.single.end();
          fake.elapse(const Duration(minutes: 5));

          expect(service.isSubscribed(SubscriptionType.discovery), isFalse);
          expect(requests, hasLength(1));
        });
      });

      test('during teardown, every feed is still closed', () async {
        // Real time: fakeAsync cannot drive the cancel() of an ended stream.
        recordRequests(() => Duration.zero);
        await service.subscribeToVideoFeed(
          subscriptionType: SubscriptionType.homeFeed,
          authors: [alice],
        );
        await service.subscribeToVideoFeed(
          subscriptionType: SubscriptionType.discovery,
        );
        await service.subscribeToVideoFeed(
          subscriptionType: SubscriptionType.profile,
          authors: [bob],
        );
        final firstCancel = requests.first.cancelled = Completer<void>();

        final teardown = service.unsubscribeFromVideoFeed();
        requests[1].end();
        await pumpEventQueue();
        firstCancel.complete();
        await teardown;

        expect(SubscriptionType.values.where(service.isSubscribed), isEmpty);
        expect(requests.last.isCancelled, isTrue);
      });
    });
  });
}
