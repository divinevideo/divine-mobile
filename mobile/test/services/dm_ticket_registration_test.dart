import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/services/dm_ticket_registration.dart';

void main() {
  group(DmTicketRegistration, () {
    final owner = 'a' * 64;

    group('afterHistoryDrain', () {
      test('emits nothing until the history drain completes', () async {
        final drained = StreamController<bool>();
        final states = StreamController<DmTicketPublished>();
        final emitted = <DmTicketFeed>[];
        final subscription = DmTicketRegistration.afterHistoryDrain(
          owner: owner,
          historyDrained: drained.stream,
          states: states.stream,
        ).listen(emitted.add);
        addTearDown(subscription.cancel);

        drained.add(false);
        await pumpEventQueue();
        expect(emitted, isEmpty);

        drained.add(true);
        states.add((active: {'h1'}, revoked: {'t1'}));
        await pumpEventQueue();

        expect(emitted.single.owner, equals(owner));
        expect(emitted.single.active, equals({'h1'}));
        expect(emitted.single.revoked, equals({'t1'}));
      });
    });
  });
}
