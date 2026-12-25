// ABOUTME: Verifies the signed-in account's "share typing indicators" choice
// ABOUTME: is that account's alone, and what the DM typing policy asks of it.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart' show StateProvider;
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/config/official_accounts.dart';
import 'package:openvine/providers/auth_providers.dart';
import 'package:openvine/providers/preferences_providers.dart';
import 'package:openvine/providers/protected_minor_providers.dart';
import 'package:openvine/providers/repository_providers.dart';
import 'package:openvine/providers/saved_sounds_provider.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/dm_typing_preference_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_pubkeys.dart';

class _MockAuthService extends Mock implements AuthService {}

/// Stands in for the signed-in account, so a test can switch it.
final _signedIn = StateProvider<String?>((_) => null);

/// Stands in for the protected-minor DM restriction.
final _restricted = StateProvider<bool>((_) => false);

/// Every sign-in method, and whether it can use typing indicators: the ones
/// that can ask the person to approve each request cannot.
const List<({AuthenticationSource source, bool supported})> _typingBySource = [
  (source: AuthenticationSource.importedKeys, supported: true),
  (source: AuthenticationSource.automatic, supported: true),
  (source: AuthenticationSource.divineOAuth, supported: true),
  (source: AuthenticationSource.amber, supported: false),
  (source: AuthenticationSource.bunker, supported: false),
  (source: AuthenticationSource.nip07, supported: false),
];

void main() {
  final first = testPubkeyFromSeed(1);
  final second = testPubkeyFromSeed(2);

  Future<ProviderContainer> buildContainer({
    String? account,
    AuthenticationSource source = AuthenticationSource.importedKeys,
  }) async {
    final prefs = await SharedPreferences.getInstance();
    final auth = _MockAuthService();
    when(() => auth.authenticationSource).thenReturn(source);
    final container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(prefs),
        authServiceProvider.overrideWithValue(auth),
        currentAuthStateProvider.overrideWithValue(AuthState.authenticated),
        currentAccountIdProvider.overrideWith((ref) => ref.watch(_signedIn)),
        isDmRestrictedProvider.overrideWith((ref) => ref.watch(_restricted)),
      ],
    );
    addTearDown(container.dispose);
    container.read(_signedIn.notifier).state = account;
    return container;
  }

  group('dmTypingPreferenceServiceProvider', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({
        DmTypingPreferenceService.storageKey(first): true,
      });
    });

    test('is null when no account is signed in', () async {
      final container = await buildContainer();

      expect(container.read(dmTypingPreferenceServiceProvider), isNull);
    });

    test(
      "follows the signed-in account's own choice across a switch",
      () async {
        final container = await buildContainer(account: first);
        final subscription = container.listen(
          dmTypingPreferenceServiceProvider,
          (_, _) {},
          fireImmediately: true,
        );
        addTearDown(subscription.close);
        expect(
          container.read(dmTypingPreferenceServiceProvider)!.sharesTyping,
          isTrue,
        );

        container.read(_signedIn.notifier).state = second;
        expect(
          container.read(dmTypingPreferenceServiceProvider)!.sharesTyping,
          isFalse,
        );

        container.read(_signedIn.notifier).state = first;
        expect(
          container.read(dmTypingPreferenceServiceProvider)!.sharesTyping,
          isTrue,
        );
      },
    );
  });

  group('dmTypingAvailableProvider', () {
    setUp(() => SharedPreferences.setMockInitialValues({}));

    for (final (:source, :supported) in _typingBySource) {
      test('is ${supported ? 'on' : 'off'} for an account signed in with '
          '${source.name}', () async {
        final container = await buildContainer(account: first, source: source);

        expect(container.read(dmTypingAvailableProvider), supported);
      });
    }

    test('is off when no account is signed in', () async {
      final container = await buildContainer();

      expect(container.read(dmTypingAvailableProvider), isFalse);
    });

    test('is off while the account is DM-restricted', () async {
      final container = await buildContainer(account: first);
      final subscription = container.listen<bool>(
        dmTypingAvailableProvider,
        (_, _) {},
        fireImmediately: true,
      );
      addTearDown(subscription.close);
      expect(container.read(dmTypingAvailableProvider), isTrue);

      container.read(_restricted.notifier).state = true;

      expect(container.read(dmTypingAvailableProvider), isFalse);
    });
  });

  group('dmShareTypingProvider', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({
        DmTypingPreferenceService.storageKey(second): true,
      });
    });

    test('is off when no account is signed in', () async {
      final container = await buildContainer();

      expect(container.read(dmShareTypingProvider), isFalse);
    });

    test("follows the signed-in account's choice as it changes", () async {
      final container = await buildContainer(account: first);
      final subscription = container.listen<bool>(
        dmShareTypingProvider,
        (_, _) {},
        fireImmediately: true,
      );
      addTearDown(subscription.close);
      expect(container.read(dmShareTypingProvider), isFalse);

      await container
          .read(dmTypingPreferenceServiceProvider)!
          .setSharesTyping(true);

      expect(container.read(dmShareTypingProvider), isTrue);
    });

    test('rebuilds with the other account on an account switch', () async {
      final container = await buildContainer(account: first);
      final subscription = container.listen<bool>(
        dmShareTypingProvider,
        (_, _) {},
        fireImmediately: true,
      );
      addTearDown(subscription.close);
      expect(container.read(dmShareTypingProvider), isFalse);

      container.read(_signedIn.notifier).state = second;
      expect(container.read(dmShareTypingProvider), isTrue);

      container.read(_signedIn.notifier).state = null;
      expect(container.read(dmShareTypingProvider), isFalse);
    });
  });

  group('dmTypingPolicyProvider', () {
    setUp(() {
      SharedPreferences.setMockInitialValues({
        DmTypingPreferenceService.storageKey(first): true,
      });
    });

    group('sharesTyping', () {
      test(
        'follows the stored choice of the owner it is asked about',
        () async {
          final policy = (await buildContainer(
            account: first,
          )).read(dmTypingPolicyProvider);

          expect(policy.sharesTyping(first), isTrue);
          expect(policy.sharesTyping(second), isFalse);
        },
      );

      test('reads the owner in lower case, as the repository asks', () async {
        final policy = (await buildContainer(
          account: first,
        )).read(dmTypingPolicyProvider);

        expect(policy.sharesTyping(first.toLowerCase()), isTrue);
        expect(policy.sharesTyping(first.toUpperCase()), isTrue);
      });

      for (final (:source, :supported) in _typingBySource) {
        test('is ${supported ? 'on' : 'off'} for a stored opt-in signed in '
            'with ${source.name}', () async {
          final container = await buildContainer(
            account: first,
            source: source,
          );

          expect(
            container.read(dmTypingPolicyProvider).sharesTyping(first),
            supported,
          );
        });
      }

      test('is off for a stored opt-in while nobody is signed in', () async {
        final policy = (await buildContainer()).read(dmTypingPolicyProvider);

        expect(policy.sharesTyping(first), isFalse);
      });

      test('sees a choice made after the policy was built', () async {
        final container = await buildContainer(account: second);
        final policy = container.read(dmTypingPolicyProvider);
        expect(policy.sharesTyping(second), isFalse);

        await container
            .read(dmTypingPreferenceServiceProvider)!
            .setSharesTyping(true);

        expect(policy.sharesTyping(second), isTrue);
      });
    });

    group('isOfficialAccount', () {
      test('is true for the moderation and HQ accounts, in any case', () async {
        final policy = (await buildContainer()).read(dmTypingPolicyProvider);

        expect(policy.isOfficialAccount(kModerationPubkeyHex), isTrue);
        expect(
          policy.isOfficialAccount(kModerationPubkeyHex.toUpperCase()),
          isTrue,
        );
        expect(policy.isOfficialAccount(kHqPubkeyHex), isTrue);
        expect(policy.isOfficialAccount(kHqPubkeyHex.toUpperCase()), isTrue);
        for (final key in kLegacyModerationPubkeys) {
          expect(policy.isOfficialAccount(key), isTrue);
        }
      });

      test('is false for an ordinary account', () async {
        final policy = (await buildContainer()).read(dmTypingPolicyProvider);

        expect(policy.isOfficialAccount(second), isFalse);
      });
    });

    group('isRestricted', () {
      test('follows the protected-minor DM restriction', () async {
        final container = await buildContainer();
        final policy = container.read(dmTypingPolicyProvider);
        expect(policy.isRestricted(), isFalse);

        container.read(_restricted.notifier).state = true;

        expect(policy.isRestricted(), isTrue);
      });
    });
  });
}
