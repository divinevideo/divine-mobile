// ABOUTME: Runs badgeClaimantRulesProvider with the real blocklist and storage.
// ABOUTME: Covers the check the blocklist sync bridge starts for new claimants.

import 'dart:async';

import 'package:badge_repository/badge_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/filter.dart';
import 'package:openvine/providers/account_preferences_provider.dart';
import 'package:openvine/providers/app_foreground_provider.dart';
import 'package:openvine/providers/auth_providers.dart';
import 'package:openvine/providers/moderation_providers.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/relay_providers.dart';
import 'package:openvine/providers/repository_providers.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/services/auth/nostr_identity.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/connection_status_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unified_logger/unified_logger.dart';

import '../helpers/stub_blocklist_mute_subscription.dart';
import '../helpers/test_pubkeys.dart';

class _MockNostrClient extends Mock implements NostrClient {}

class _MockAuthService extends Mock implements AuthService {}

class _MockBadgeRepository extends Mock implements BadgeRepository {}

class _TestNostrSession extends NostrSession {
  _TestNostrSession(this._readiness);

  final NostrSessionReadiness _readiness;

  @override
  NostrSessionReadiness build() => _readiness;
}

void main() {
  group('badgeClaimantRulesProvider', () {
    final owner = testPubkeyFromSeed(1);
    final alice = testPubkeyFromSeed(2);
    final badge = BadgeCoordinate(
      pubkey: testPubkeyFromSeed(3),
      identifier: 'night-owl',
    );
    late _MockBadgeRepository badges;
    late ProviderContainer container;

    setUpAll(() {
      registerFallbackValue(<Filter>[]);
      registerFallbackValue(badge);
    });

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      final prefs = await SharedPreferences.getInstance();
      final client = _MockNostrClient();
      when(() => client.hasKeys).thenReturn(true);
      when(() => client.publicKey).thenReturn(owner);
      stubBlocklistMuteSubscription(client);
      when(
        () => client.subscribe(any()),
      ).thenAnswer((_) => const Stream<Event>.empty());
      when(
        () => client.readCurrentVersion(kind: 10000, pubkey: owner),
      ).thenAnswer((_) async => const CurrentVersionAbsent());
      final auth = _MockAuthService();
      when(() => auth.isAuthenticated).thenReturn(false);
      when(() => auth.currentPublicKeyHex).thenReturn(owner);
      when(
        () => auth.currentIdentity,
      ).thenReturn(PubkeyOnlyNostrIdentity(pubkey: owner));
      badges = _MockBadgeRepository();
      final connectionStatus = ConnectionStatusService(
        offlineGrace: Duration.zero,
      );
      addTearDown(connectionStatus.dispose);
      container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(prefs),
          authServiceProvider.overrideWithValue(auth),
          badgeRepositoryProvider.overrideWithValue(badges),
          connectionStatusServiceProvider.overrideWithValue(connectionStatus),
          nostrSessionProvider.overrideWith(
            () => _TestNostrSession(
              NostrSessionReadiness.nostrReady(pubkey: owner, client: client),
            ),
          ),
        ],
      );
      addTearDown(container.dispose);
      container.read(blocklistSyncBridgeProvider);
      await pumpEventQueue();
    });

    Future<void> returnToApp() async {
      container.read(appForegroundProvider.notifier).setForeground(false);
      container.read(appForegroundProvider.notifier).setForeground(true);
      await pumpEventQueue();
    }

    test('blocks a new claimant when the app returns, once', () async {
      when(
        () => badges.loadClaimantPubkeys(any()),
      ).thenAnswer((_) async => {alice, owner});
      final rules = container.read(badgeClaimantRulesProvider)!;
      final blocks = container.read(contentBlocklistRepositoryProvider);
      await rules.enable(badge, alreadyHandled: const {});

      await returnToApp();
      verify(() => badges.loadClaimantPubkeys(badge)).called(1);
      expect(blocks.isBlocked(alice), isTrue);
      expect(blocks.isBlocked(owner), isFalse);

      await blocks.unblockUser(alice);
      await returnToApp();
      expect(blocks.isBlocked(alice), isFalse);
    });

    test('erasing the account stops a check that is still loading', () async {
      final response = Completer<Set<String>>();
      when(
        () => badges.loadClaimantPubkeys(any()),
      ).thenAnswer((_) => response.future);
      final rules = container.read(badgeClaimantRulesProvider)!;
      await rules.enable(badge, alreadyHandled: const {});
      await returnToApp();
      verify(() => badges.loadClaimantPubkeys(badge)).called(1);

      await container.read(accountStateWriteBarrierProvider).stop(owner);
      response.complete({alice});
      await pumpEventQueue();

      final blocks = container.read(contentBlocklistRepositoryProvider);
      expect(blocks.isBlocked(alice), isFalse);
    });

    test('reports a failed check under its own name', () async {
      when(() => badges.loadClaimantPubkeys(any())).thenThrow(TypeError());
      final rules = container.read(badgeClaimantRulesProvider)!;
      await rules.enable(badge, alreadyHandled: const {});
      await LogCaptureService().clearAllLogs();
      addTearDown(LogCaptureService().clearAllLogs);

      await returnToApp();

      final failures = LogCaptureService()
          .getRecentLogs(minLevel: LogLevel.error)
          .map((entry) => entry.message);
      expect(
        failures,
        [startsWith('Failed to check badges for new claimants')],
      );
    });
  });
}
