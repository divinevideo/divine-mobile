// ABOUTME: Tests for the server-side gift-wrap batch slot and the alert
// ABOUTME: target a caller may attach to one recipient of the batch.

import 'package:flutter_test/flutter_test.dart';
import 'package:nostr_sdk/nip59/gift_wrap_batch_wrap.dart';

void main() {
  group(GiftWrapSlot, () {
    final wrap = {'id': '1' * 64, 'kind': 1059};
    final proof = {'id': '2' * 64, 'kind': 27235};

    test('a success slot carries the backend-signed alert proof', () {
      final slot = GiftWrapSlot.success(wrap, notifyProof: proof);

      expect(slot.isSuccess, isTrue);
      expect(slot.giftWrap, same(wrap));
      expect(slot.notifyProof, same(proof));
    });

    test('a success slot from an older backend carries no proof', () {
      final slot = GiftWrapSlot.success(wrap);

      expect(slot.isSuccess, isTrue);
      expect(slot.notifyProof, isNull);
    });

    test('a failure slot carries no wrap and no proof', () {
      const slot = GiftWrapSlot.failure('invalid_recipient');

      expect(slot.isSuccess, isFalse);
      expect(slot.error, equals('invalid_recipient'));
      expect(slot.giftWrap, isNull);
      expect(slot.notifyProof, isNull);
    });
  });

  group(GiftWrapNotifyTarget, () {
    const ticket =
        'fedcba9876543210fedcba9876543210fedcba9876543210fedcba9876543210';
    const url = 'https://relay.divine.video/api/dm/notify';

    test('keeps the url and ticket it was given', () {
      const target = GiftWrapNotifyTarget(url: url, ticket: ticket);

      expect(target.url, equals(url));
      expect(target.ticket, equals(ticket));
    });

    test('never prints the ticket', () {
      const target = GiftWrapNotifyTarget(url: url, ticket: ticket);

      expect(target.toString(), isNot(contains(ticket)));
      expect(target.toString(), equals('GiftWrapNotifyTarget(<redacted>)'));
    });
  });
}
