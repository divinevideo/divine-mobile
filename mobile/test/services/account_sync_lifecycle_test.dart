import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/services/account_sync_lifecycle.dart';

void main() {
  group('account sync lifecycle', () {
    test(
      'startup flushes independent protocols together and retains a trailing reconnect retry',
      () async {
        final connectivity = StreamController<Set<String>>.broadcast(
          sync: true,
        );
        final blocked = Completer<void>();
        var writes = 0;
        var reads = 0;
        final lifecycle = AccountSyncLifecycle(
          flushers: [
            () async {
              ++writes;
              if (writes == 1) {
                await blocked.future;
                throw StateError('offline');
              }
            },
            () async {
              ++reads;
            },
          ],
          flushDmReadState: () async {},
          connectedRelays: connectivity.stream,
        );
        expect(writes, 1);
        expect(
          reads,
          1,
          reason: 'a stalled settings relay must not block read retries',
        );
        connectivity.add({'relay'});
        final foreground = lifecycle.flush();
        expect(writes, 1);
        blocked.complete();
        await foreground;
        expect(writes, 2);
        expect(reads, 2);
        await lifecycle.flush();
        expect(writes, 3);
        connectivity.add({});
        connectivity.add({'relay'});
        await pumpEventQueue();
        expect(writes, 4);
        lifecycle.close();
        connectivity.add({});
        connectivity.add({'relay'});
        await lifecycle.flush();
        expect(writes, 4);
        await connectivity.close();
      },
    );

    test('flushes when a relay connects while another stays online', () async {
      final connectivity = StreamController<Set<String>>.broadcast(sync: true);
      addTearDown(connectivity.close);
      var flushes = 0;
      final lifecycle = AccountSyncLifecycle(
        flushers: const [],
        flushDmReadState: () async => flushes++,
        connectedRelays: connectivity.stream,
      );
      addTearDown(lifecycle.close);

      connectivity.add({'first'});
      await pumpEventQueue();
      final beforeReconnect = flushes;

      connectivity.add({'first', 'second'});
      await pumpEventQueue();
      expect(flushes, beforeReconnect + 1);

      connectivity.add({'first', 'second'});
      connectivity.add({'first'});
      await pumpEventQueue();
      expect(flushes, beforeReconnect + 1);
    });

    test('delivers a relay connection during the trailing account flush '
        'to DM read state', () async {
      final connectedRelays = StreamController<Set<String>>.broadcast(
        sync: true,
      );
      addTearDown(connectedRelays.close);
      final startup = Completer<void>();
      final trailing = Completer<void>();
      var accountFlushes = 0;
      var dmFlushes = 0;
      final lifecycle = AccountSyncLifecycle(
        flushers: [
          () => ++accountFlushes == 1 ? startup.future : trailing.future,
        ],
        flushDmReadState: () async => dmFlushes++,
        connectedRelays: connectedRelays.stream,
      );
      addTearDown(lifecycle.close);

      connectedRelays.add({'first'});
      startup.complete();
      await pumpEventQueue();
      expect(accountFlushes, 2);
      final beforeReconnect = dmFlushes;

      connectedRelays.add({'first', 'second'});
      await pumpEventQueue();
      expect(dmFlushes, beforeReconnect + 1);
      expect(accountFlushes, 2);

      trailing.complete();
    });

    test('disposal suppresses queued retry and future triggers', () async {
      final connectivity = StreamController<Set<String>>.broadcast();
      final blocked = Completer<void>();
      var calls = 0;
      final lifecycle = AccountSyncLifecycle(
        flushers: [
          () async {
            ++calls;
            await blocked.future;
          },
        ],
        flushDmReadState: () async {},
        connectedRelays: connectivity.stream,
      );
      final operation = lifecycle.flush();
      lifecycle.close();
      blocked.complete();
      await operation;
      await lifecycle.flush();
      expect(calls, 1);
      await connectivity.close();
    });
  });
}
