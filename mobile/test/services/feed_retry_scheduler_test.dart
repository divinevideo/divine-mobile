import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/services/connection_status_service.dart';
import 'package:openvine/services/feed_retry_scheduler.dart';
import 'package:openvine/services/video_event_service.dart';

class _FakeConnectionStatusService extends ConnectionStatusService {
  bool online = true;

  @override
  bool get isOnline => online;

  @override
  bool get isConnected => online;
}

void main() {
  group(FeedRetryScheduler, () {
    late _FakeConnectionStatusService connectionService;
    late List<SubscriptionType> resubscribed;
    late List<Set<String>?> resubscribedIds;
    late List<SubscriptionType> relayNotReady;
    late Future<void> Function(SubscriptionType, Set<String>?) resubscribe;

    FeedRetryScheduler build() => FeedRetryScheduler(
      connectionService: connectionService,
      resubscribe: (type, requestIds) {
        resubscribed.add(type);
        resubscribedIds.add(requestIds);
        return resubscribe(type, requestIds);
      },
      onRelayNotReady: relayNotReady.add,
    );

    setUp(() {
      connectionService = _FakeConnectionStatusService();
      resubscribed = [];
      resubscribedIds = [];
      relayNotReady = [];
      resubscribe = (_, _) async {};
    });

    tearDown(() => connectionService.dispose());

    group('recordFeedLoadTimeout', () {
      bool timeOut(FeedRetryScheduler scheduler, String requestId) =>
          scheduler.recordFeedLoadTimeout(SubscriptionType.hashtag, requestId);

      test('allows a retry until the budget is spent', () {
        final scheduler = build();
        addTearDown(scheduler.dispose);

        expect(
          [
            for (var i = 0; i < 5; i++) timeOut(scheduler, 'discovery'),
          ],
          [true, true, true, false, false],
        );
      });

      test('counts each request on its own budget', () {
        final scheduler = build();
        addTearDown(scheduler.dispose);

        for (var i = 0; i < 4; i++) {
          timeOut(scheduler, 'cats');
        }
        expect(timeOut(scheduler, 'dogs'), isTrue);

        scheduler.clearTimeoutBudget('dogs');
        expect(
          timeOut(scheduler, 'cats'),
          isFalse,
          reason: 'an answer to one hashtag says nothing about another',
        );
      });

      test('a served feed starts over with a full budget', () {
        final scheduler = build();
        addTearDown(scheduler.dispose);

        for (var i = 0; i < 4; i++) {
          timeOut(scheduler, 'discovery');
        }
        expect(
          timeOut(scheduler, 'discovery'),
          isFalse,
        );

        scheduler.clearTimeoutBudget('discovery');

        expect(
          [
            for (var i = 0; i < 4; i++) timeOut(scheduler, 'discovery'),
          ],
          [true, true, true, false],
        );
      });

      test('a request asked for afresh starts over after giving up', () {
        final scheduler = build();
        addTearDown(scheduler.dispose);

        for (var i = 0; i < 4; i++) {
          timeOut(scheduler, 'discovery');
        }
        expect(timeOut(scheduler, 'discovery'), isFalse);

        scheduler.startOver('discovery');

        expect(
          timeOut(scheduler, 'discovery'),
          isTrue,
          reason:
              'an explicit subscribe must start over; otherwise navigate-back '
              'after give-up never re-arms auto-retry',
        );
      });
    });

    group('scheduleWhenOnline', () {
      test('re-issues the feed after the retry delay', () {
        fakeAsync((fake) {
          final scheduler = build();
          addTearDown(scheduler.dispose);

          scheduler.scheduleWhenOnline(SubscriptionType.profile);
          expect(resubscribed, isEmpty);

          fake
            ..elapse(const Duration(seconds: 10))
            ..flushMicrotasks();

          expect(resubscribed, [SubscriptionType.profile]);
        });
      });

      test('re-issues only the requests that need it', () {
        fakeAsync((fake) {
          final scheduler = build();
          addTearDown(scheduler.dispose);

          scheduler
            ..scheduleWhenOnline(SubscriptionType.hashtag, requestId: 'cats')
            ..scheduleWhenOnline(SubscriptionType.hashtag, requestId: 'dogs');
          fake
            ..elapse(const Duration(seconds: 10))
            ..flushMicrotasks();

          expect(resubscribedIds, [
            {'cats'},
            {'dogs'},
          ]);
        });
      });

      test('re-issues the whole feed when one failure asked for that', () {
        fakeAsync((fake) {
          final scheduler = build();
          addTearDown(scheduler.dispose);

          scheduler
            ..scheduleWhenOnline(SubscriptionType.hashtag)
            ..scheduleWhenOnline(SubscriptionType.hashtag, requestId: 'cats');
          fake
            ..elapse(const Duration(seconds: 10))
            ..flushMicrotasks();

          expect(resubscribedIds, [null]);
        });
      });

      test('still re-issues a request that failed while another one was on '
          'its way', () {
        fakeAsync((fake) {
          final reissued = Completer<void>();
          resubscribe = (_, _) => reissued.future;
          final scheduler = build();
          addTearDown(scheduler.dispose);

          scheduler.scheduleWhenOnline(
            SubscriptionType.hashtag,
            requestId: 'cats',
          );
          fake.elapse(const Duration(seconds: 10));
          scheduler.scheduleWhenOnline(
            SubscriptionType.hashtag,
            requestId: 'dogs',
          );
          reissued.complete();
          fake.elapse(const Duration(minutes: 5));

          expect(resubscribedIds, [
            {'cats'},
            {'dogs'},
          ]);
        });
      });

      test('does not send a request again while another one is still on its '
          'way', () {
        fakeAsync((fake) {
          final dogsSent = Completer<void>();
          resubscribe = (_, ids) =>
              ids!.contains('dogs') ? dogsSent.future : Future.value();
          final scheduler = build();
          addTearDown(scheduler.dispose);

          scheduler
            ..scheduleWhenOnline(SubscriptionType.hashtag, requestId: 'cats')
            ..scheduleWhenOnline(SubscriptionType.hashtag, requestId: 'dogs');
          fake.elapse(const Duration(minutes: 1));

          expect(resubscribedIds, [
            {'cats'},
            {'dogs'},
          ]);

          dogsSent.completeError(StateError('connection failed'));
          fake.elapse(const Duration(seconds: 10));
          expect(
            resubscribedIds.skip(2),
            [
              {'dogs'},
            ],
            reason: 'only the one that failed is still wanted',
          );
        });
      });

      test('sends the whole feed only once nothing of it is on its way', () {
        fakeAsync((fake) {
          final catsSent = Completer<void>();
          resubscribe = (_, ids) =>
              ids == null ? Future.value() : catsSent.future;
          final scheduler = build();
          addTearDown(scheduler.dispose);

          scheduler.scheduleWhenOnline(
            SubscriptionType.hashtag,
            requestId: 'cats',
          );
          fake.elapse(const Duration(seconds: 10));
          scheduler.scheduleWhenOnline(SubscriptionType.hashtag);
          fake.elapse(const Duration(minutes: 1));
          expect(resubscribedIds, [
            {'cats'},
          ]);

          catsSent.complete();
          fake.elapse(const Duration(minutes: 1));
          expect(resubscribedIds, [
            {'cats'},
            null,
          ]);
        });
      });

      test('gives each request attempts of its own', () {
        fakeAsync((fake) {
          resubscribe = (_, _) async => throw StateError('connection failed');
          final scheduler = build();
          addTearDown(scheduler.dispose);

          scheduler.scheduleWhenOnline(
            SubscriptionType.hashtag,
            requestId: 'cats',
          );
          fake.elapse(const Duration(seconds: 25));
          scheduler.scheduleWhenOnline(
            SubscriptionType.hashtag,
            requestId: 'dogs',
          );
          fake.elapse(const Duration(minutes: 5));

          int sent(String id) =>
              resubscribedIds.where((ids) => ids!.contains(id)).length;
          expect((sent('cats'), sent('dogs')), (3, 3));
        });
      });

      test('re-issues the whole feed when a later failure asked for that', () {
        fakeAsync((fake) {
          final scheduler = build();
          addTearDown(scheduler.dispose);

          scheduler
            ..scheduleWhenOnline(SubscriptionType.hashtag, requestId: 'cats')
            ..scheduleWhenOnline(SubscriptionType.hashtag);
          fake.elapse(const Duration(minutes: 5));

          expect(resubscribedIds, [null]);
        });
      });

      test('leaves out a request that was asked for afresh meanwhile', () {
        fakeAsync((fake) {
          final scheduler = build();
          addTearDown(scheduler.dispose);

          scheduler
            ..scheduleWhenOnline(SubscriptionType.hashtag, requestId: 'cats')
            ..scheduleWhenOnline(SubscriptionType.hashtag, requestId: 'dogs')
            ..startOver('cats');
          fake.elapse(const Duration(minutes: 5));

          expect(resubscribedIds, [
            {'dogs'},
          ]);
        });
      });

      test('keeps re-issuing the whole feed when one request starts over', () {
        fakeAsync((fake) {
          final scheduler = build();
          addTearDown(scheduler.dispose);

          scheduler
            ..scheduleWhenOnline(SubscriptionType.hashtag)
            ..startOver('cats');
          fake.elapse(const Duration(minutes: 5));

          expect(resubscribedIds, [null]);
        });
      });

      test('hands an offline pool to the relay-ready retry at once', () {
        fakeAsync((fake) {
          final scheduler = build();
          addTearDown(scheduler.dispose);

          connectionService.online = false;
          scheduler.scheduleWhenOnline(SubscriptionType.profile);

          // Offline means no relay is reachable (#8331), and only the
          // relay-ready retry dials the pool; polling here would never see
          // it come back.
          expect(relayNotReady, [SubscriptionType.profile]);
          expect(resubscribed, isEmpty);

          connectionService.online = true;
          fake
            ..elapse(const Duration(minutes: 5))
            ..flushMicrotasks();
          expect(
            resubscribed,
            isEmpty,
            reason: 'the type was handed over, so no cycle is left running',
          );
        });
      });

      test('hands the cycle over when the pool goes offline mid-cycle', () {
        fakeAsync((fake) {
          resubscribe = (_, _) async => throw StateError('no relay');
          final scheduler = build();
          addTearDown(scheduler.dispose);

          scheduler.scheduleWhenOnline(SubscriptionType.profile);
          fake
            ..elapse(const Duration(seconds: 10))
            ..flushMicrotasks();
          expect(resubscribed, hasLength(1));

          connectionService.online = false;
          fake
            ..elapse(const Duration(minutes: 5))
            ..flushMicrotasks();

          expect(relayNotReady, [SubscriptionType.profile]);
          expect(
            resubscribed,
            hasLength(1),
            reason: 'no further attempts once the pool read offline',
          );
        });
      });

      test('stops after maxAttempts when every re-issue fails', () {
        fakeAsync((fake) {
          resubscribe = (_, _) async => throw StateError('no relay');
          final scheduler = build();
          addTearDown(scheduler.dispose);

          scheduler.scheduleWhenOnline(SubscriptionType.profile);
          fake
            ..elapse(const Duration(minutes: 5))
            ..flushMicrotasks();

          expect(resubscribed, hasLength(3));
        });
      });

      test('hands a relay-not-ready failure to the relay-ready retry', () {
        fakeAsync((fake) {
          resubscribe = (_, _) async =>
              throw const RelayNotReadyException('no relay');
          final scheduler = build();
          addTearDown(scheduler.dispose);

          scheduler.scheduleWhenOnline(SubscriptionType.profile);
          fake
            ..elapse(const Duration(minutes: 5))
            ..flushMicrotasks();

          expect(relayNotReady, [SubscriptionType.profile]);
          expect(
            resubscribed,
            hasLength(1),
            reason: 'the online cycle hands the type over instead of retrying',
          );
        });
      });

      test('dispose stops a cycle already in flight', () {
        fakeAsync((fake) {
          build()
            ..scheduleWhenOnline(SubscriptionType.profile)
            ..dispose();

          fake
            ..elapse(const Duration(minutes: 5))
            ..flushMicrotasks();

          expect(resubscribed, isEmpty);
        });
      });
    });

    group('retryAfterReconnect', () {
      test('replaces the retries that were waiting', () {
        fakeAsync((fake) {
          final scheduler = build();
          addTearDown(scheduler.dispose);

          scheduler
            ..scheduleWhenOnline(SubscriptionType.hashtag, requestId: 'cats')
            ..scheduleWhenOnline(SubscriptionType.profile, requestId: 'alice')
            ..retryAfterReconnect(SubscriptionType.hashtag);
          fake.elapse(const Duration(minutes: 5));

          expect(resubscribed, [
            SubscriptionType.hashtag,
            SubscriptionType.profile,
          ]);
          expect(resubscribedIds, [
            null,
            {'alice'},
          ]);
        });
      });

      test('keeps counting the timeouts of a relay that stays silent', () {
        fakeAsync((fake) {
          final scheduler = build();
          addTearDown(scheduler.dispose);

          bool timeOut() => scheduler.recordFeedLoadTimeout(
            SubscriptionType.hashtag,
            'cats',
          );
          expect([for (var i = 0; i < 3; i++) timeOut()], everyElement(isTrue));

          scheduler.retryAfterReconnect(SubscriptionType.hashtag);
          fake.flushMicrotasks();

          expect(timeOut(), isFalse);
        });
      });

      test('still retries a request that fails while another one is on its '
          'way', () {
        fakeAsync((fake) {
          final dogsSent = Completer<void>();
          resubscribe = (_, ids) =>
              ids == null ? dogsSent.future : Future.value();
          final scheduler = build();
          addTearDown(scheduler.dispose);

          scheduler.retryAfterReconnect(SubscriptionType.hashtag);
          fake.elapse(const Duration(seconds: 30));
          scheduler.scheduleWhenOnline(
            SubscriptionType.hashtag,
            requestId: 'cats',
          );
          fake.elapse(const Duration(seconds: 5));
          dogsSent.complete();
          fake.elapse(const Duration(minutes: 5));

          expect(resubscribedIds, [
            null,
            {'cats'},
          ]);
        });
      });

      test('sends the whole feed again when it broke off meanwhile', () {
        fakeAsync((fake) {
          final sent = Completer<void>();
          resubscribe = (_, _) =>
              sent.isCompleted ? Future.value() : sent.future;
          final scheduler = build();
          addTearDown(scheduler.dispose);

          scheduler
            ..retryAfterReconnect(SubscriptionType.hashtag)
            ..scheduleWhenOnline(SubscriptionType.hashtag);
          fake.elapse(const Duration(seconds: 15));
          expect(resubscribedIds, [null]);

          sent.complete();
          fake.elapse(const Duration(minutes: 5));
          expect(resubscribedIds, [null, null]);
        });
      });

      test('ends the pause of a request that was refused before', () {
        fakeAsync((fake) {
          final scheduler = build();
          addTearDown(scheduler.dispose);
          resubscribe = (_, _) async => scheduler.recordSent('cats');
          var reopened = 0;
          void refuse() => scheduler.retryAfterRefusal(
            SubscriptionType.hashtag,
            'cats',
            reasonCategory: 'error',
            reopen: () async => reopened++,
          );

          refuse();
          fake.elapse(const Duration(seconds: 1));
          scheduler.retryAfterReconnect(SubscriptionType.hashtag);
          fake.elapse(const Duration(seconds: 10));
          expect(reopened, 0);

          refuse();
          fake.elapse(const Duration(seconds: 3));
          expect(reopened, 0, reason: 'the pause still doubles');
          fake.elapse(const Duration(seconds: 1));
          expect(reopened, 1);
        });
      });

      test('keeps the pause of a request that is refused again meanwhile', () {
        fakeAsync((fake) {
          final dogsSent = Completer<void>();
          resubscribe = (_, _) => dogsSent.future;
          final scheduler = build();
          addTearDown(scheduler.dispose);
          var reopened = 0;

          scheduler
            ..retryAfterReconnect(SubscriptionType.hashtag)
            ..retryAfterRefusal(
              SubscriptionType.hashtag,
              'cats',
              reasonCategory: 'error',
              reopen: () async => reopened++,
            );
          dogsSent.complete();
          fake.elapse(const Duration(seconds: 2));

          expect(reopened, 1);
        });
      });

      test('tries again when the request cannot be sent', () {
        fakeAsync((fake) {
          resubscribe = (_, _) async => throw StateError('connection failed');
          final scheduler = build();
          addTearDown(scheduler.dispose);

          scheduler.retryAfterReconnect(SubscriptionType.profile);
          fake.elapse(const Duration(minutes: 5));

          expect(resubscribed, hasLength(3));
        });
      });

      test('waits for a relay again when none is left', () {
        fakeAsync((fake) {
          resubscribe = (_, _) async =>
              throw const RelayNotReadyException('no relay');
          final scheduler = build();
          addTearDown(scheduler.dispose);

          scheduler.retryAfterReconnect(SubscriptionType.profile);
          fake.elapse(const Duration(minutes: 5));

          expect(relayNotReady, [SubscriptionType.profile]);
          expect(resubscribed, hasLength(1));
        });
      });
    });

    group('retryAfterRefusal', () {
      late List<String> reopened;

      setUp(() => reopened = []);

      void refuse(
        FeedRetryScheduler scheduler,
        String subscriptionId, {
        SubscriptionType type = SubscriptionType.hashtag,
        Future<void> Function()? reopen,
      }) => scheduler.retryAfterRefusal(
        type,
        subscriptionId,
        reasonCategory: 'error',
        reopen: () {
          reopened.add(subscriptionId);
          if (reopen != null) return reopen();
          scheduler.recordSent(subscriptionId);
          return Future.value();
        },
      );

      test('starts over once a retry stayed open for a minute', () {
        fakeAsync((fake) {
          final scheduler = build();
          addTearDown(scheduler.dispose);

          refuse(scheduler, 'cats');
          fake.elapse(const Duration(seconds: 2));
          expect(reopened, hasLength(1));

          fake.elapse(const Duration(seconds: 59));
          refuse(scheduler, 'cats');
          fake.elapse(const Duration(seconds: 2));
          expect(reopened, hasLength(1), reason: 'the pause doubled');
          fake.elapse(const Duration(seconds: 2));
          expect(reopened, hasLength(2));

          fake.elapse(const Duration(seconds: 60));
          refuse(scheduler, 'cats');
          fake.elapse(const Duration(seconds: 2));
          expect(reopened, hasLength(3), reason: 'the pause started over');
        });
      });

      test('does not start over after a while without a relay', () {
        fakeAsync((fake) {
          final scheduler = build();
          addTearDown(scheduler.dispose);

          refuse(
            scheduler,
            'cats',
            reopen: () async => throw const RelayNotReadyException('no relay'),
          );
          fake.elapse(const Duration(minutes: 5));
          expect(relayNotReady, [SubscriptionType.hashtag]);

          scheduler.recordSent('cats');
          refuse(scheduler, 'cats');
          fake.elapse(const Duration(seconds: 3));
          expect(reopened, hasLength(1), reason: 'the pause doubled');
          fake.elapse(const Duration(seconds: 1));
          expect(reopened, hasLength(2));
        });
      });

      test('counts the pauses of each request separately', () {
        fakeAsync((fake) {
          final scheduler = build();
          addTearDown(scheduler.dispose);

          refuse(scheduler, 'cats');
          fake.elapse(const Duration(seconds: 2));
          refuse(scheduler, 'cats');
          refuse(scheduler, 'dogs');
          fake.elapse(const Duration(seconds: 2));

          expect(reopened, ['cats', 'dogs']);
        });
      });

      test('uses the online retry when the request cannot be sent', () {
        fakeAsync((fake) {
          final scheduler = build();
          addTearDown(scheduler.dispose);

          refuse(
            scheduler,
            'alice',
            type: SubscriptionType.profile,
            reopen: () async => throw StateError('connection failed'),
          );
          fake.elapse(const Duration(seconds: 2));
          expect(reopened, hasLength(1));
          expect(resubscribed, isEmpty);

          fake.elapse(const Duration(minutes: 5));
          expect(reopened, hasLength(1));
          expect(resubscribed, [SubscriptionType.profile]);
        });
      });
    });
  });
}
