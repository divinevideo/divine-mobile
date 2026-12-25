// ABOUTME: Preview observation owns relay listeners and batch notifications.
import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:openvine/services/moderation_label_preview_observation.dart';

void main() {
  group('ModerationLabelPreviewObservation', () {
    test('relay snapshots exist only while at least one preview observes', () {
      fakeAsync((async) {
        const url = 'wss://relay.example';
        final statuses =
            StreamController<Map<String, RelayConnectionStatus>>.broadcast(
              sync: true,
            );
        late final ModerationLabelPreviewObservation observation;
        observation = ModerationLabelPreviewObservation(
          readStatuses: () => {url: RelayConnectionStatus.connected(url)},
          statusChanges: () => statuses.stream,
          onFirstListener: () => observation.watchRelays(),
          onLastListener: () => observation.stopWatching(),
          onRelayChange: () {},
        );
        observation.watchRelays();
        expect(observation.isWatching, isFalse);
        expect(observation.requiredRelays, isEmpty);
        final first = observation.changes.listen((_) {});
        final second = observation.changes.listen((_) {});
        final originalLease = observation.captureDemand();
        expect(originalLease(), isTrue);
        expect(observation.requiredRelays, {url});
        expect(observation.disconnected, isFalse);
        unawaited(first.cancel());
        async.flushMicrotasks();
        expect(observation.isWatching, isTrue);
        expect(originalLease(), isTrue);
        statuses.add({url: RelayConnectionStatus.disconnected(url)});
        expect(observation.disconnected, isTrue);
        unawaited(second.cancel());
        async.flushMicrotasks();
        expect(observation.isWatching, isFalse);
        expect(observation.requiredRelays, isEmpty);
        expect(originalLease(), isFalse);
        final replacement = observation.changes.listen((_) {});
        expect(originalLease(), isFalse);
        expect(observation.captureDemand()(), isTrue);
        unawaited(replacement.cancel());
        async.flushMicrotasks();
        observation.close();
        unawaited(statuses.close());
        async.flushMicrotasks();
      });
    });
    test(
      'one synchronous batch produces one refresh with the latest revision',
      () {
        fakeAsync((async) {
          final observation = ModerationLabelPreviewObservation(
            readStatuses: () => {},
            statusChanges: () => const Stream.empty(),
            onFirstListener: () {},
            onLastListener: () {},
            onRelayChange: () {},
          );
          final revisions = <int>[];
          observation.changes.listen(revisions.add);
          for (var i = 0; i < 20; i++) {
            observation.notify();
          }
          expect(revisions, isEmpty);
          async.flushMicrotasks();
          expect(revisions, [20]);
          observation.notify();
          async.flushMicrotasks();
          expect(revisions, [20, 21]);
          observation.close();
          async.flushMicrotasks();
        });
      },
    );
    test(
      'replacement inside a notification cannot revive the released lease',
      () {
        fakeAsync((async) {
          late final ModerationLabelPreviewObservation observation;
          observation = ModerationLabelPreviewObservation(
            readStatuses: () => {},
            statusChanges: () => const Stream.empty(),
            onFirstListener: () {},
            onLastListener: () => observation.stopWatching(),
            onRelayChange: () {},
          );
          late final StreamSubscription<int> original;
          StreamSubscription<int>? replacement;
          bool Function()? nextLease;
          original = observation.changes.listen((_) {
            unawaited(original.cancel());
            replacement = observation.changes.listen((_) {});
            nextLease = observation.captureDemand();
          });
          final lease = observation.captureDemand();
          observation.notify();
          async.flushMicrotasks();
          expect(lease(), isFalse);
          expect(nextLease!(), isTrue);
          unawaited(replacement!.cancel());
          observation.close();
          async.flushMicrotasks();
        });
      },
    );
    test('closing publishes retired owner state before stream completion', () {
      fakeAsync((async) {
        final observation = ModerationLabelPreviewObservation(
          readStatuses: () => {},
          statusChanges: () => const Stream.empty(),
          onFirstListener: () {},
          onLastListener: () {},
          onRelayChange: () {},
        );
        var ready = true;
        final observed = <Object>[];
        observation.changes.listen(
          (_) => observed.add(ready),
          onDone: () => observed.add('done'),
        );
        observation.notify();
        ready = false;
        observation.close();
        async.flushMicrotasks();
        observation.notify();
        observation.close();
        async.flushMicrotasks();
        expect(observed, [false, 'done']);
        expect(observation.isWatching, isFalse);
      });
    });
    test(
      'a notification listener may close its owner without reentrant add',
      () {
        fakeAsync((async) {
          final observation = ModerationLabelPreviewObservation(
            readStatuses: () => {},
            statusChanges: () => const Stream.empty(),
            onFirstListener: () {},
            onLastListener: () {},
            onRelayChange: () {},
          );
          final observed = <Object>[];
          observation.changes.listen((revision) {
            observed.add(revision);
            observation.close();
          }, onDone: () => observed.add('done'));
          observation.notify();
          async.flushMicrotasks();
          expect(observed, [1, 2, 'done']);
        });
      },
    );
  });
}
