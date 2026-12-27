import 'dart:async';

import 'package:nostr_client/src/priority_query_pool.dart';
import 'package:test/test.dart';

void main() {
  group(PriorityQueryPool, () {
    test(
      'reserves foreground slots so low-priority queries cannot starve '
      'normal or high queries',
      () async {
        final pool = PriorityQueryPool(6);
        expect(pool.reservedForForeground, equals(2));
        expect(pool.lowPriorityLimit, equals(4));

        // 4 low-priority requests acquire immediately; 5th queues.
        final lowResources = <PriorityPoolResource>[];
        for (var i = 0; i < 4; i++) {
          lowResources.add(
            await pool.request(priority: QueryPriority.low).future,
          );
        }
        var fifthLowGranted = false;
        final fifthLow = pool.request(priority: QueryPriority.low);
        unawaited(
          fifthLow.future.then((resource) {
            fifthLowGranted = true;
            resource.release();
          }),
        );
        await Future<void>.delayed(Duration.zero);
        expect(fifthLowGranted, isFalse);

        // Foreground normal and high queries still acquire immediately on the
        // 2 reserved slots even while low-priority work is queued.
        final normal = await pool.request().future;
        final high = await pool.request(priority: QueryPriority.high).future;
        expect(fifthLowGranted, isFalse);

        normal.release();
        high.release();
        // Low-priority still stays capped at 4 until one of the 4 releases.
        await Future<void>.delayed(Duration.zero);
        expect(fifthLowGranted, isFalse);

        lowResources.first.release();
        await Future<void>.delayed(Duration.zero);
        expect(fifthLowGranted, isTrue);

        for (final resource in lowResources.skip(1)) {
          resource.release();
        }
        await pool.close();
      },
    );

    test(
      'admits high ahead of normal and normal ahead of low when saturated',
      () async {
        final pool = PriorityQueryPool(1);
        final holder = await pool.request(priority: QueryPriority.high).future;

        final order = <String>[];
        final low = pool.request(priority: QueryPriority.low);
        final normal = pool.request();
        final high = pool.request(priority: QueryPriority.high);

        unawaited(
          low.future.then((r) {
            order.add('low');
            r.release();
          }),
        );
        unawaited(
          normal.future.then((r) {
            order.add('normal');
            r.release();
          }),
        );
        unawaited(
          high.future.then((r) {
            order.add('high');
            r.release();
          }),
        );

        holder.release();
        await Future<void>.delayed(Duration.zero);
        expect(order, equals(['high', 'normal', 'low']));
        await pool.close();
      },
    );

    test('cancel removes queued waiters without consuming a slot', () async {
      final pool = PriorityQueryPool(1);
      final holder = await pool.request().future;

      var cancelledGranted = false;
      final cancelled = pool.request();
      unawaited(
        cancelled.future.then((r) {
          cancelledGranted = true;
          r.release();
        }),
      );

      final second = pool.request();
      cancelled.cancel();

      holder.release();
      final secondResource = await second.future;
      expect(cancelledGranted, isFalse);
      secondResource.release();
      await pool.close();
    });

    test('close wakes queued waiters and waits for active releases', () async {
      final pool = PriorityQueryPool(1);
      final holder = await pool.request().future;
      final queued = pool.request(priority: QueryPriority.low);

      var closedDone = false;
      final closing = pool.close().then((_) => closedDone = true);
      expect(pool.isClosed, isTrue);

      final woken = await queued.future;
      woken.release();
      await Future<void>.delayed(Duration.zero);
      expect(closedDone, isFalse);

      holder.release();
      await closing;
      expect(closedDone, isTrue);
    });
  });

  group('runWithNostrQueryPriority', () {
    test('defaults to QueryPriority.normal outside any zone scope', () {
      expect(currentNostrQueryPriority(), QueryPriority.normal);
    });

    test(
      'propagates zone priority across async awaits and nests cleanly',
      () async {
        final observed = <QueryPriority>[];
        await runWithNostrQueryPriority(QueryPriority.low, () async {
          observed.add(currentNostrQueryPriority());
          await Future<void>.delayed(Duration.zero);
          observed.add(currentNostrQueryPriority());
          await runWithNostrQueryPriority(QueryPriority.high, () async {
            observed.add(currentNostrQueryPriority());
          });
          observed.add(currentNostrQueryPriority());
        });

        expect(observed, [
          QueryPriority.low,
          QueryPriority.low,
          QueryPriority.high,
          QueryPriority.low,
        ]);
        expect(currentNostrQueryPriority(), QueryPriority.normal);
      },
    );
  });
}
