// ABOUTME: Verifies the continuity evidence needed to bridge a capped replay.
import 'package:flutter_test/flutter_test.dart';
import 'package:nostr_sdk/subscription.dart';
import 'package:openvine/services/moderation_label_tail_history_proof.dart';

const _url = 'wss://relay.example';

SubscriptionCoverage _coverage({
  SubscriptionRelayCoverageState state =
      SubscriptionRelayCoverageState.possiblyCapped,
  int generation = 1,
  int revision = 0,
  int delivered = 0,
  bool storedEventsComplete = true,
}) => SubscriptionCoverage(
  deliveredEventCount: delivered,
  relays: {
    _url: SubscriptionRelayCoverage(
      connectionGeneration: generation,
      requestRevision: revision,
      state: state,
      storedEventsComplete: storedEventsComplete,
    ),
  },
);

void main() {
  final first = '11' * 32;
  final second = '22' * 32;
  group('ModerationLabelTailHistoryProof', () {
    test(
      'one epoch deadline preserves cohort progress until requests change',
      () {
        final proof = ModerationLabelTailHistoryProof();
        proof.observe(_coverage(), requiredRelays: {_url}, connected: true);
        expect(proof.needsReplayDeadline, isTrue);
        expect(proof.beginRecovery(), isTrue);
        final started = proof.beginHistory();
        expect(proof.confirmHistory(first, started, {_url}), isTrue);
        proof.observe(
          _coverage(delivered: 10),
          requiredRelays: {_url},
          connected: true,
        );
        expect(proof.needsReplayDeadline, isFalse);
        expect(proof.beginRecovery(), isFalse);
        expect(proof.covers({first}), isTrue);
        // A later author's healthy read retains its original epoch token.
        expect(proof.confirmHistory(second, started, {_url}), isTrue);
        expect(proof.covers({first, second}), isTrue);
        proof.forget(second);
        expect(proof.needsReplayDeadline, isFalse);
        expect(proof.covers({first, second}), isFalse);
      },
    );
    test('an empty or finished live-only answer still needs every history', () {
      final proof = ModerationLabelTailHistoryProof();
      proof.observe(
        _coverage(state: SubscriptionRelayCoverageState.complete),
        requiredRelays: {_url},
        connected: true,
      );
      expect(proof.covers({first, second}), isFalse);
      expect(proof.confirmHistory(first, proof.beginHistory(), {_url}), isTrue);
      expect(proof.covers({first, second}), isFalse);
      expect(
        proof.confirmHistory(second, proof.beginHistory(), {_url}),
        isTrue,
      );
      expect(proof.covers({first, second}), isTrue);
      expect(
        proof.needsHistory(first),
        isFalse,
        reason: 'every author has a current post-EOSE history proof',
      );
    });

    test('generic complete without exhaustion still requires every author', () {
      final proof = ModerationLabelTailHistoryProof();
      proof.observe(
        _coverage(
          state: SubscriptionRelayCoverageState.complete,
          storedEventsComplete: false,
        ),
        requiredRelays: {_url},
        connected: true,
      );
      expect(proof.covers({first, second}), isFalse);
      final started = proof.beginHistory();
      expect(proof.confirmHistory(first, started, {_url}), isTrue);
      expect(proof.covers({first, second}), isFalse);
      expect(proof.confirmHistory(second, started, {_url}), isTrue);
      expect(proof.covers({first, second}), isTrue);
    });

    test('a capped request requires a later full walk for every author', () {
      final proof = ModerationLabelTailHistoryProof();
      proof.observe(_coverage(), requiredRelays: {_url}, connected: true);
      final started = proof.beginHistory();
      expect(started, isNotNull);
      expect(proof.covers({first}), isFalse);
      expect(proof.confirmHistory(first, started, {}), isFalse);
      expect(proof.confirmHistory(first, started, {_url}), isTrue);
      expect(proof.covers({first, second}), isFalse);
      expect(proof.confirmHistory(second, started, {_url}), isTrue);
      expect(proof.covers({first, second}), isTrue);
      proof.observe(
        _coverage(delivered: 10),
        requiredRelays: {_url},
        connected: true,
      );
      expect(proof.covers({first, second}), isTrue);
      proof.forget(first);
      expect(proof.covers({first, second}), isFalse);
    });

    for (final state in SubscriptionRelayCoverageState.values.where(
      (state) =>
          state != SubscriptionRelayCoverageState.complete &&
          state != SubscriptionRelayCoverageState.possiblyCapped,
    )) {
      test('$state cannot capture a post-EOSE history read', () {
        final proof = ModerationLabelTailHistoryProof();
        proof.observe(
          _coverage(state: state),
          requiredRelays: {_url},
          connected: true,
        );
        final beforeEose = proof.beginHistory();
        expect(beforeEose, isNull);
        proof.observe(_coverage(), requiredRelays: {_url}, connected: true);
        expect(proof.confirmHistory(first, beforeEose, {_url}), isFalse);
        expect(proof.covers({first}), isFalse);
      });
    }

    for (final boundary in [
      'socket',
      'request',
      'pending',
      'closed',
      'auth',
      'disconnected',
      'status',
      'new relay',
      'removed relay',
      'reset',
    ]) {
      test('$boundary invalidates completed and in-flight history proof', () {
        final proof = ModerationLabelTailHistoryProof();
        proof.observe(_coverage(), requiredRelays: {_url}, connected: true);
        final started = proof.beginHistory();
        expect(proof.confirmHistory(first, started, {_url}), isTrue);
        expect(proof.covers({first}), isTrue);
        expect(proof.beginRecovery(), isTrue);
        expect(proof.needsReplayDeadline, isFalse);
        if (boundary == 'reset') {
          proof.reset();
        } else {
          final state = switch (boundary) {
            'pending' => SubscriptionRelayCoverageState.pending,
            'closed' => SubscriptionRelayCoverageState.closed,
            'auth' => SubscriptionRelayCoverageState.authBlocked,
            'disconnected' => SubscriptionRelayCoverageState.disconnected,
            _ => SubscriptionRelayCoverageState.possiblyCapped,
          };
          proof.observe(
            _coverage(
              state: state,
              generation: boundary == 'socket' ? 2 : 1,
              revision: boundary == 'request' ? 1 : 0,
            ),
            requiredRelays: {
              if (boundary != 'removed relay') _url,
              if (boundary == 'new relay') 'wss://other.example',
            },
            connected: boundary != 'status',
          );
        }
        expect(proof.covers({first}), isFalse);
        expect(proof.needsReplayDeadline, isTrue);
        expect(proof.confirmHistory(second, started, {_url}), isFalse);
        // Returning to the old identity does not resurrect its retired proof.
        proof.observe(_coverage(), requiredRelays: {_url}, connected: true);
        expect(proof.confirmHistory(second, started, {_url}), isFalse);
        expect(proof.covers({first}), isFalse);
      });
    }
  });
}
