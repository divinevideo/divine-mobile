// ABOUTME: Checks queued credential mutations and awaited nested transactions.
import 'dart:async';
import 'dart:collection';
import 'package:flutter_test/flutter_test.dart';
import 'package:keycast_flutter/src/storage/credential_transaction.dart';

void main() {
  group('run', () {
    test(
      'nested synchronous reentry completes inside the same transaction',
      () async {
        final transaction = CredentialTransaction();
        final order = <int>[];
        await transaction.run(() async {
          order.add(1);
          await transaction.run(() async {
            order.add(2);
          });
          order.add(3);
        });
        expect(order, [1, 2, 3]);
      },
    );

    test('a failed operation releases the next caller', () async {
      final transaction = CredentialTransaction();
      final first = transaction.run<void>(() async {
        throw StateError('synthetic failure');
      });
      final second = transaction.run(() async => 'next');
      await expectLater(first, throwsStateError);
      expect(await second, 'next');
    });

    test(
      'an inherited expired lease cannot bypass a newer operation',
      () async {
        final transaction = CredentialTransaction();
        final startChild = Completer<void>();
        late Future<void> child;
        final order = <String>[];
        await transaction.run(() async {
          child = () async {
            await startChild.future;
            await transaction.run(() async {
              order.add('child');
            });
          }();
        });
        final entered = Completer<void>();
        final release = Completer<void>();
        final second = transaction.run(() async {
          order.add('second');
          entered.complete();
          await release.future;
          order.add('released');
        });
        await entered.future;
        startChild.complete();
        await Future<void>(() {});
        expect(order, ['second']);
        release.complete();
        await second;
        await child;
        expect(order, ['second', 'released', 'child']);
      },
    );
    test(
      'an idle transaction does not depend on a completed callers Zone',
      () async {
        final transaction = CredentialTransaction();
        final firstZoneTasks = Queue<void Function()>();
        var firstDone = false;
        runZoned<void>(
          () {
            unawaited(
              transaction.run(() async {}).then((_) => firstDone = true),
            );
          },
          zoneSpecification: ZoneSpecification(
            scheduleMicrotask: (_, _, _, task) => firstZoneTasks.add(task),
          ),
        );
        while (firstZoneTasks.isNotEmpty) {
          firstZoneTasks.removeFirst()();
        }
        expect(firstDone, isTrue);
        var secondDone = false;
        final second = transaction
            .run(() async {})
            .then((_) => secondDone = true);
        try {
          await Future<void>(() {});
          expect(secondDone, isTrue);
        } finally {
          while (firstZoneTasks.isNotEmpty) {
            firstZoneTasks.removeFirst()();
          }
          await second;
        }
      },
    );
  });
}
