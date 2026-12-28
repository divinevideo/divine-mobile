// ABOUTME: Covers opt-in badge rules, manual unblocks and account boundaries.
// ABOUTME: Uses only synthetic claimant sets and a fake blocklist.

import 'dart:async';

import 'package:badge_repository/badge_repository.dart';
import 'package:content_blocklist_repository/content_blocklist_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/config/official_accounts.dart';
import 'package:openvine/repositories/badge_claimant_rules.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unified_logger/unified_logger.dart';

import '../helpers/test_pubkeys.dart';

class _Blocks extends Mock implements ContentBlocklistRepository {}

class _MockPreferences extends Mock implements SharedPreferences {}

void main() {
  final owner = 'a' * 64;
  final old = testPubkeyFromSeed(1);
  final next = testPubkeyFromSeed(2);
  final other = testPubkeyFromSeed(3);
  final first = BadgeCoordinate(pubkey: 'd' * 64, identifier: 'same:badge');
  final second = BadgeCoordinate(pubkey: 'e' * 64, identifier: 'same:badge');

  group('BadgeClaimantRules', () {
    late SharedPreferences prefs;
    late _Blocks blocks;
    late bool current;
    late Map<BadgeCoordinate, Set<String>> claims;
    late List<Set<String>> batches;
    late Set<String> hidden;

    BadgeClaimantRules rules({
      String? account,
      Future<Set<String>> Function(BadgeCoordinate)? load,
    }) => BadgeClaimantRules(
      owner: account ?? owner,
      preferences: prefs,
      blocks: blocks,
      isCurrent: () => current,
      loadClaimants: load ?? (badge) async => claims[badge]!,
    );

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      blocks = _Blocks();
      current = true;
      claims = {
        first: {owner, old, next, kModerationPubkeyHex, ''},
        second: {next},
      };
      batches = [];
      hidden = {};
      when(
        () => blocks.dmHiddenPubkeysForAccount(owner),
      ).thenAnswer((_) => {...hidden});
      when(() => blocks.blockUsers(any())).thenAnswer((i) async {
        final peers = (i.positionalArguments.single as Iterable<String>)
            .toSet();
        batches.add(peers);
        hidden.addAll(peers);
        return false; // The local block stands while relay delivery is pending.
      });
    });

    test(
      'does no work until enabled and scopes the rule by owner and coordinate',
      () async {
        final store = rules();
        await store.refresh();
        expect(batches, isEmpty);
        await store.enable(first, alreadyHandled: {old});
        expect(rules(account: old).enabled, isEmpty);
        final reloaded = rules();
        expect(reloaded.enabled, {first});
        await reloaded.refresh();
        expect(batches, [
          {next},
        ]);
        hidden.clear();
        await rules().refresh();
        expect(batches, hasLength(1), reason: 'respect individual unblocks');
      },
    );

    test(
      'overlapping rules publish one batch and never target the viewer',
      () async {
        final store = rules();
        await store.enable(first, alreadyHandled: {});
        await store.enable(second, alreadyHandled: {});
        await Future.wait([store.refresh(), store.refresh()]);
        expect(batches, [
          {old, next},
        ]);
        await store.stop(first);
        expect(rules().enabled, {second});
        expect(hidden, {old, next});
        await store.stop(second);
        expect(
          prefs.containsKey(BadgeClaimantRules.storageKey(owner)),
          isFalse,
        );
      },
    );

    test(
      'forgets neither a hidden claimant nor a later explicit unblock',
      () async {
        hidden.add(next);
        final store = rules();
        await store.enable(first, alreadyHandled: {old});
        await store.refresh();
        expect(batches, isEmpty);
        hidden.clear();
        await rules().refresh();
        expect(batches, isEmpty);
      },
    );

    test('an unblock sticks whichever rule blocked the claimant', () async {
      claims[second] = {other};
      final store = rules();
      await store.enable(first, alreadyHandled: {});
      await store.enable(second, alreadyHandled: {});
      await store.refresh();
      expect(batches, [
        {old, next, other},
      ]);
      hidden.clear();
      await rules().refresh();
      expect(batches, hasLength(1));
    });

    test('blocking claimants again keeps earlier ones handled', () async {
      final store = rules();
      await store.enable(first, alreadyHandled: {old});
      await store.enable(first, alreadyHandled: {next});
      await store.refresh();
      expect(batches, isEmpty);
    });

    test('tries a failed block again on the next check', () async {
      when(
        () => blocks.blockUsers(any()),
      ).thenAnswer((_) async => throw Exception('not saved'));
      final store = rules();
      await store.enable(first, alreadyHandled: {old});
      await expectLater(store.refresh(), throwsException);
      await expectLater(store.refresh(), throwsException);
      verify(() => blocks.blockUsers({next})).called(2);
    });

    test('invalid persisted data never enables a rule', () async {
      final key = BadgeClaimantRules.storageKey(owner);
      for (final data in ['{', '{"invalid":[]}', '{"${first.value}":[0]}']) {
        await prefs.setString(key, data);
        expect(rules().enabled, isEmpty);
        await rules().refresh();
      }
      expect(batches, isEmpty);
    });

    test('a disabled rule ignores a pending claimant response', () async {
      final response = Completer<Set<String>>();
      final started = Completer<void>();
      final store = rules(
        load: (_) {
          started.complete();
          return response.future;
        },
      );
      await store.enable(first, alreadyHandled: {});
      final pending = store.refresh();
      await started.future;
      await store.stop(first);
      response.complete({next});
      await pending;
      expect(batches, isEmpty);
      expect(rules().enabled, isEmpty);
    });

    test('a rule stopped while its blocks are applied stays off', () async {
      final applied = Completer<bool>();
      final started = Completer<void>();
      when(() => blocks.blockUsers(any())).thenAnswer((_) {
        started.complete();
        return applied.future;
      });
      final store = rules();
      await store.enable(first, alreadyHandled: {});
      final pending = store.refresh();
      await started.future;
      await store.stop(first);
      applied.complete(true);
      await pending;
      expect(store.enabled, isEmpty);
      expect(rules().enabled, isEmpty);
    });

    test(
      'a refused save changes nothing and does not block later ones',
      () async {
        var accepts = false;
        final storage = _MockPreferences();
        when(() => storage.get(any())).thenReturn(null);
        when(
          () => storage.setString(any(), any()),
        ).thenAnswer((_) async => accepts);
        when(storage.reload).thenAnswer((_) async {});
        prefs = storage;
        final store = rules();
        await expectLater(
          store.enable(first, alreadyHandled: {}),
          throwsStateError,
        );
        expect(store.enabled, isEmpty);
        verify(storage.reload).called(1);
        accepts = true;
        await store.enable(second, alreadyHandled: {});
        expect(store.enabled, {second});
      },
    );

    test('account change during a read prevents a block', () async {
      final store = rules(
        load: (_) async {
          current = false;
          return {next};
        },
      );
      await store.enable(first, alreadyHandled: {});
      await store.refresh();
      expect(batches, isEmpty);
    });

    test('erasure during a read prevents a block and any later save', () async {
      final response = Completer<Set<String>>();
      final started = Completer<void>();
      final store = rules(
        load: (_) {
          started.complete();
          return response.future;
        },
      );
      await store.enable(first, alreadyHandled: {});
      final pending = store.refresh();
      await started.future;
      await store.close();
      response.complete({next});
      await pending;
      expect(batches, isEmpty);
      await expectLater(
        store.enable(second, alreadyHandled: {}),
        throwsA(isA<BadgeRuleAccountChangedException>()),
      );
    });

    test('erasure waits for a save that has started', () async {
      final saved = Completer<bool>();
      final storage = _MockPreferences();
      when(() => storage.get(any())).thenReturn(null);
      when(
        () => storage.setString(any(), any()),
      ).thenAnswer((_) => saved.future);
      prefs = storage;
      final store = rules();
      final saving = store.enable(first, alreadyHandled: {});
      await pumpEventQueue();
      var closed = false;
      final closing = store.close().whenComplete(() => closed = true);
      await pumpEventQueue();
      expect(closed, isFalse);
      saved.complete(true);
      await Future.wait([saving, closing]);
      expect(store.enabled, {first});
    });

    test(
      'waits for the owning blocklist and retries an unanswered badge',
      () async {
        var attempts = 0;
        final store = rules(
          load: (badge) async {
            if (badge == first && attempts++ == 0) throw Exception('offline');
            return badge == first ? {old} : {next};
          },
        );
        await store.enable(first, alreadyHandled: {});
        await store.enable(second, alreadyHandled: {});
        when(() => blocks.dmHiddenPubkeysForAccount(owner)).thenReturn(null);
        await store.refresh();
        expect(batches, isEmpty);
        when(
          () => blocks.dmHiddenPubkeysForAccount(owner),
        ).thenAnswer((_) => {...hidden});
        await store.refresh();
        expect(batches, [
          {next},
        ]);
        await store.refresh();
        expect(batches, [
          {next},
          {old},
        ]);
      },
    );

    test(
      'checks the other badges before passing on a programming error',
      () async {
        final store = rules(
          load: (badge) async => badge == first ? throw TypeError() : {next},
        );
        await store.enable(first, alreadyHandled: {});
        await store.enable(second, alreadyHandled: {});
        await expectLater(store.refresh(), throwsA(isA<TypeError>()));
        expect(batches, [
          {next},
        ]);
      },
    );

    group('logging', () {
      Iterable<String> logged() => LogCaptureService()
          .getRecentLogs()
          .where((entry) => entry.name == 'BadgeClaimantRules')
          .map((entry) => entry.message);

      setUp(LogCaptureService().clearAllLogs);
      tearDown(LogCaptureService().clearAllLogs);

      test('names the badge whose claimants could not be loaded', () async {
        final store = rules(load: (_) async => throw Exception('offline'));
        await store.enable(first, alreadyHandled: {});
        await store.refresh();
        expect(logged(), [contains(first.value)]);
      });

      test('says when a pending block holds back the check', () async {
        when(() => blocks.dmHiddenPubkeysForAccount(owner)).thenReturn(null);
        await rules().refresh();
        expect(logged(), isEmpty, reason: 'no rule is on');

        final store = rules();
        await store.enable(first, alreadyHandled: {});
        await store.refresh();
        expect(logged(), [contains('Skipped')]);
      });

      test('says when a block starts while claimants are loading', () async {
        final store = rules(
          load: (_) async {
            when(
              () => blocks.dmHiddenPubkeysForAccount(owner),
            ).thenReturn(null);
            return {next};
          },
        );
        await store.enable(first, alreadyHandled: {});
        await store.refresh();
        expect(batches, isEmpty);
        expect(logged(), [contains('Skipped')]);
      });

      test('blames nothing when the account changed before a check', () async {
        final store = rules();
        await store.enable(first, alreadyHandled: {});
        current = false;
        await store.refresh();
        expect(logged(), isEmpty);
      });

      test('keeps the save error when the reload after it fails', () async {
        final storage = _MockPreferences();
        when(() => storage.get(any())).thenReturn(null);
        when(
          () => storage.setString(any(), any()),
        ).thenAnswer((_) async => false);
        when(
          storage.reload,
        ).thenAnswer((_) async => throw Exception('no storage'));
        prefs = storage;
        await expectLater(
          rules().enable(first, alreadyHandled: {}),
          throwsStateError,
        );
        expect(logged(), [contains('reload')]);
      });

      for (final data in <Object>[
        '{',
        '[]',
        '{"invalid":[]}',
        '{"${first.value}":[0]}',
        7,
      ]) {
        test('says when saved rules cannot be read: $data', () async {
          SharedPreferences.setMockInitialValues({
            BadgeClaimantRules.storageKey(owner): data,
          });
          prefs = await SharedPreferences.getInstance();
          expect(rules().enabled, isEmpty);
          expect(logged(), hasLength(1));
        });
      }
    });
  });
}
