// ABOUTME: Tests what the notifications providers wire up: whose restriction a
// ABOUTME: DM push ticket carries, and holding the push prompt in the background.

import 'dart:async';

import 'package:dm_repository/dm_repository.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:infinite_video_feed/infinite_video_feed.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/providers/app_foreground_provider.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/protected_minor_providers.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/services/auth/nostr_identity.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/notification_preferences_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockAuthService extends Mock implements AuthService {}

class _RegistrationTickets extends Fake implements DmPushTickets {
  @override
  Future<DmTicketRegistrationSnapshot?> registrationSnapshot(
    String ownerPubkey,
  ) async => (
    active: {'local'},
    revoked: <String>{},
    withheld: <String>{},
    isCurrent: () => true,
  );
}

void main() {
  group('dmTicketRegistrationProvider', () {
    final minorA = 'a' * 64;
    final minorB = 'd' * 64;
    final adult = 'e' * 64;

    late _MockAuthService auth;
    late String signedIn;
    late Map<String, bool> minors;
    late SharedPreferences prefs;
    final signedInProvider = StateProvider<String>((_) => '');

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      prefs = await SharedPreferences.getInstance();
      auth = _MockAuthService();
      when(
        () => auth.currentIdentity,
      ).thenAnswer((_) => PubkeyOnlyNostrIdentity(pubkey: signedIn));
    });

    /// Signs [first] in, then emits the ticket state of [first], switches to
    /// [second] and emits [second]'s, returning the restriction each state
    /// was published with.
    Future<List<bool>> restrictionsAcross(String first, String second) async {
      signedIn = first;
      final container = ProviderContainer(
        overrides: [
          authServiceProvider.overrideWithValue(auth),
          sharedPreferencesProvider.overrideWithValue(prefs),
          signedInProvider.overrideWith((_) => first),
          // Recomputed for each account, like the real provider, and only
          // notifies when the value changes: a switch between two protected
          // minors leaves it true without telling anyone.
          isDmRestrictedProvider.overrideWith(
            (ref) => minors[ref.watch(signedInProvider)] ?? false,
          ),
        ],
      );
      addTearDown(container.dispose);
      container.listen(isDmRestrictedProvider, (_, _) {});
      final registration = container.read(dmTicketRegistrationProvider)!;
      final emitted = <DmTicketHashes>[];
      final subscription = registration.registeredHashes.listen(emitted.add);
      addTearDown(subscription.cancel);
      final feed = container.read(dmTicketHashFeedProvider);

      feed.add((
        owner: first,
        active: {'h1'},
        revoked: <String>{},
        withheld: <String>{},
      ));
      await pumpEventQueue();

      signedIn = second;
      container.read(signedInProvider.notifier).state = second;
      container.read(isDmRestrictedProvider);
      await pumpEventQueue();
      feed.add((
        owner: second,
        active: {'h2'},
        revoked: <String>{},
        withheld: <String>{},
      ));
      await pumpEventQueue();

      // After the switch the first account's state is emitted once more,
      // failing closed; the publisher ignores it, since that account is no
      // longer signed in. What counts is what it carried while it was.
      return [
        emitted.firstWhere((state) => state.owner == first).restricted,
        emitted.lastWhere((state) => state.owner == second).restricted,
      ];
    }

    test('a switch between two protected minors keeps the second one '
        'restricted', () async {
      minors = {minorA: true, minorB: true};

      expect(await restrictionsAcross(minorA, minorB), equals([true, true]));
    });

    test('a switch from an adult to a protected minor restricts the '
        'minor', () async {
      minors = {adult: false, minorB: true};

      expect(await restrictionsAcross(adult, minorB), equals([false, true]));
    });

    test('a switch from a protected minor to an adult does not restrict the '
        'adult', () async {
      minors = {minorA: true, adult: false};

      expect(await restrictionsAcross(minorA, adult), equals([true, false]));
    });

    test(
      'a snapshot belongs to the original account and ticket provider',
      () async {
        signedIn = adult;
        final container = ProviderContainer(
          overrides: [
            authServiceProvider.overrideWithValue(auth),
            sharedPreferencesProvider.overrideWithValue(prefs),
            isDmRestrictedProvider.overrideWithValue(false),
            dmPushTicketsProvider.overrideWith((_) => _RegistrationTickets()),
          ],
        );
        addTearDown(container.dispose);
        final registration = container.read(dmTicketRegistrationProvider)!;
        final first = (await registration.localState(adult))!;
        expect(first.isCurrent(), isTrue);
        container.invalidate(dmPushTicketsProvider);
        expect(first.isCurrent(), isFalse);
        final next = (await registration.localState(adult))!;
        expect(next.isCurrent(), isTrue);
        signedIn = minorA;
        expect(next.isCurrent(), isFalse);
        expect(await registration.localState(adult), isNull);
        final incoming = (await registration.localState(minorA))!;
        container.invalidate(dmTicketRegistrationProvider);
        container.read(dmTicketRegistrationProvider);
        expect(incoming.isCurrent(), isFalse);
      },
    );

    test(
      'registration can be listened to after a preferences rebuild',
      () async {
        signedIn = adult;
        final container = ProviderContainer(
          overrides: [
            authServiceProvider.overrideWithValue(auth),
            sharedPreferencesProvider.overrideWithValue(prefs),
            isDmRestrictedProvider.overrideWithValue(false),
          ],
        );
        addTearDown(container.dispose);
        final registration = container.read(dmTicketRegistrationProvider)!;
        final feed = container.read(dmTicketHashFeedProvider);
        final firstValues = <DmTicketHashes>[];
        final first = registration.registeredHashes.listen(firstValues.add);
        feed.add((
          owner: adult,
          active: {'first'},
          revoked: <String>{},
          withheld: <String>{},
        ));
        await pumpEventQueue();
        expect(firstValues.last.active, {'first'});
        // Disposing just the preferences service cancels this subscription,
        // but leaves its registration provider cached for the replacement.
        await first.cancel();
        final nextValues = <DmTicketHashes>[];
        final next = registration.registeredHashes.listen(nextValues.add);
        addTearDown(next.cancel);
        feed.add((
          owner: adult,
          active: {'next'},
          revoked: <String>{},
          withheld: <String>{},
        ));
        await pumpEventQueue();
        expect(nextValues.last.owner, adult);
        expect(nextValues.last.active, {'next'});
        expect(firstValues.last.active, {'first'});
      },
    );

    test('emits a restriction before the DM history feed emits', () async {
      signedIn = minorA;
      final container = ProviderContainer(
        overrides: [
          authServiceProvider.overrideWithValue(auth),
          sharedPreferencesProvider.overrideWithValue(prefs),
          isDmRestrictedProvider.overrideWithValue(true),
        ],
      );
      addTearDown(container.dispose);
      final emitted = <DmTicketHashes>[];
      final registration = container.read(dmTicketRegistrationProvider)!;
      final subscription = registration.registeredHashes.listen(emitted.add);
      addTearDown(subscription.cancel);

      await pumpEventQueue();

      expect(emitted.single.owner, minorA);
      expect(emitted.single.restricted, isTrue);
    });
  });

  group('pushPermissionPromptWaiterProvider', () {
    test('holds a prompt that falls due in the background until the app '
        'resumes', () async {
      final container = ProviderContainer();
      addTearDown(container.dispose);
      final foreground = container.read(appForegroundProvider.notifier)
        ..setForeground(true);
      var released = false;
      unawaited(
        container
            .read(pushPermissionPromptWaiterProvider)
            .call(cancel: Completer<void>().future)
            .then((_) => released = true),
      );
      final playback = FeedFirstFrameMetrics.start(videoId: 'watched', index: 0)
        ..complete(loadedFromCache: false);

      foreground.setForeground(false);
      playback.end(FeedPlaybackSessionEnd.hidden, loadedFromCache: false);
      await pumpEventQueue();
      expect(released, isFalse);

      foreground.setForeground(true);
      await pumpEventQueue();
      expect(released, isTrue);
    });
  });
}
