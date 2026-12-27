import 'dart:convert';

import 'package:content_blocklist_repository/content_blocklist_repository.dart';
import 'package:content_policy/content_policy.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:shared_preferences/shared_preferences.dart';

// Invariant: ContentBlocklistRepository.currentState must already reflect
// persisted data immediately after construction — no async init step.
// Tests here pin that guarantee so a future refactor cannot accidentally
// break synchronous hydration.
void main() {
  group('ContentBlocklistRepository synchronous hydration invariant', () {
    final engine = ContentPolicyEngine.defaultRules();
    final account = 'a' * 64;
    final blocked = 'b' * 64;
    final muted = 'c' * 64;

    test(
      'currentState reflects persisted blocks synchronously at construction',
      () async {
        SharedPreferences.setMockInitialValues({
          'blocked_users_list': jsonEncode([blocked]),
        });
        final prefs = await SharedPreferences.getInstance();
        final repo = ContentBlocklistRepository(prefs: prefs);
        addTearDown(repo.dispose);

        // No await, no pump — currentState must be ready immediately.
        final state = repo.currentState;
        expect(
          state.blockedPubkeys,
          contains(blocked),
          reason:
              'persisted block must appear in currentState without any async '
              'step after construction',
        );
      },
    );

    for (final (action, author) in [('block', blocked), ('mute', muted)]) {
      test('first evaluation honors a saved $action', () async {
        SharedPreferences.setMockInitialValues({
          'blocklist_active_pubkey': account,
          'blocked_users_list.$account': jsonEncode([blocked]),
          'muted_users_list.$account': jsonEncode([muted]),
        });
        final prefs = await SharedPreferences.getInstance();
        final repo = ContentBlocklistRepository(prefs: prefs);
        addTearDown(repo.dispose);

        expect(
          engine.evaluate(PolicyInput(pubkey: author), repo.currentState),
          isA<Block>(),
        );
      });
    }

    test('empty prefs yield empty state at construction', () async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final repo = ContentBlocklistRepository(prefs: prefs);
      addTearDown(repo.dispose);

      final state = repo.currentState;
      expect(
        state.blockedPubkeys,
        isEmpty,
        reason: 'no persisted blocks should produce an empty blocked set',
      );
      expect(engine.evaluate(PolicyInput(pubkey: muted), state), isA<Allow>());
      expect(state.mutedPubkeys, isEmpty);
      expect(state.pubkeysBlockingUs, isEmpty);
      expect(state.pubkeysMutingUs, isEmpty);
    });
  });
}
