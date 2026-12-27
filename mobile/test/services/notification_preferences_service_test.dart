// ABOUTME: Tests when push notification preferences are saved and published.
// ABOUTME: Covers retries, account switches and DM push ticket registration.

import 'dart:async';

import 'package:dm_repository/dm_repository.dart'
    show DmTicketRegistrationSnapshot;
import 'package:fake_async/fake_async.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:nostr_sdk/nip19/pubkey_for_logs.dart';
import 'package:openvine/models/notification_preferences.dart';
import 'package:openvine/observability/crash_reporter.dart';
import 'package:openvine/services/account_preference_store.dart';
import 'package:openvine/services/notification_preferences_service.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:unified_logger/unified_logger.dart';

import 'support/fake_account_state.dart';

/// A crash reporter that keeps every error it is asked to record.
class _RecordingCrashReporter implements CrashReporter {
  final recordedErrors = <Object>[];

  @override
  void log(String message) {}

  @override
  Future<void> setCustomKey(String key, Object value) async {}

  @override
  Future<void> recordError(
    Object error,
    StackTrace? stackTrace, {
    String? reason,
  }) async {
    recordedErrors.add(error);
  }
}

void main() {
  group('unbound account preference port', () {
    test('shared state and another account cannot grant DM consent', () async {
      SharedPreferences.setMockInitialValues({});
      final account = AccountPreferenceStore(
        await SharedPreferences.getInstance(),
      );
      final first = FakeAccountState('a' * 64);
      final second = FakeAccountState('b' * 64);
      final store = _MemoryNotificationPreferencesStore()
        ..preferences = const NotificationPreferences(
          directMessagesEnabled: true,
        );
      var owner = first.pubkey;
      final service = NotificationPreferencesService(
        store: store,
        currentPubkey: () => owner,
        accountPreferences: account,
        publishPreferences: (_, _) async => true,
      );
      addTearDown(service.dispose);
      addTearDown(account.dispose);
      addTearDown(first.close);
      addTearDown(second.close);
      expect((await service.loadPreferences()).directMessagesEnabled, isFalse);
      await service.updatePreference(
        NotificationPreference.directMessagesEnabled,
        true,
      );
      expect(store.dirty, isEmpty);
      await account.bind(first);
      expect((await service.loadPreferences()).directMessagesEnabled, isFalse);
      await service.updatePreference(
        NotificationPreference.directMessagesEnabled,
        true,
      );
      expect((await service.loadPreferences()).toKindsList(), contains(1059));
      expect(first.data['notifications/directMessagesEnabled'], isTrue);
      owner = second.pubkey;
      expect((await service.loadPreferences()).directMessagesEnabled, isFalse);
      await service.updatePreference(
        NotificationPreference.directMessagesEnabled,
        false,
      );
      expect(first.data['notifications/directMessagesEnabled'], isTrue);
      await account.bind(second);
      expect((await service.loadPreferences()).directMessagesEnabled, isFalse);
    });

    for (final mutation in ['snapshot', 'field', 'reset']) {
      test(
        'unbound $mutation mutation retains its account lease',
        () async {
          SharedPreferences.setMockInitialValues({});
          final account = AccountPreferenceStore(
            await SharedPreferences.getInstance(),
          );
          final entered = Completer<void>();
          final release = Completer<void>();
          var saves = 0;
          final store = _MemoryNotificationPreferencesStore()
            ..beforeSave = () async {
              ++saves;
              entered.complete();
              await release.future;
            };
          final firstOwner = 'a' * 64;
          var owner = firstOwner;
          final publishedOwners = <String>[];
          final service = NotificationPreferencesService(
            store: store,
            currentPubkey: () => owner,
            accountPreferences: account,
            publishPreferences: (pubkey, _) async {
              publishedOwners.add(pubkey);
              return false;
            },
          );
          final incoming = FakeAccountState('b' * 64);
          addTearDown(service.dispose);
          addTearDown(account.dispose);
          addTearDown(incoming.close);
          final operation = switch (mutation) {
            'reset' => service.resetToDefaults(),
            'field' => service.updatePreference(
              NotificationPreference.commentsEnabled,
              false,
            ),
            _ => service.updatePreferences(
              const NotificationPreferences(commentsEnabled: false),
            ),
          };
          final cancelled = expectLater(operation, throwsStateError);
          await entered.future;
          final queuedCancellation = mutation == 'field'
              ? expectLater(
                  service.updatePreference(
                    NotificationPreference.likesEnabled,
                    false,
                  ),
                  throwsStateError,
                )
              : null;
          owner = incoming.pubkey;
          await account.bind(incoming);
          release.complete();
          await cancelled;
          await queuedCancellation;
          expect(saves, 1);
          expect(incoming.values, isEmpty);
          expect(await store.loadDirty(firstOwner), isNull);
          expect(publishedOwners, isNot(contains(firstOwner)));
        },
      );
    }

    test(
      'unbound persistence failure is propagated before dirty publication',
      () async {
        SharedPreferences.setMockInitialValues({});
        final account = AccountPreferenceStore(
          await SharedPreferences.getInstance(),
        );
        final failure = StateError('preference storage refused');
        final store = _MemoryNotificationPreferencesStore()
          ..beforeSave = () async {
            throw failure;
          };
        final owner = 'a' * 64;
        var published = false;
        final service = NotificationPreferencesService(
          store: store,
          currentPubkey: () => owner,
          accountPreferences: account,
          publishPreferences: (_, _) async {
            published = true;
            return true;
          },
        );
        addTearDown(service.dispose);
        addTearDown(account.dispose);
        await expectLater(
          service.updatePreferences(
            const NotificationPreferences(commentsEnabled: false),
          ),
          throwsA(same(failure)),
        );
        expect(await store.loadDirty(owner), isNull);
        expect(published, isFalse);
      },
    );

    test('merges concurrent legacy field choices after a held save', () async {
      final entered = Completer<void>();
      final release = Completer<void>();
      var saves = 0;
      final store = _MemoryNotificationPreferencesStore()
        ..beforeSave = () async {
          if (saves++ == 0) {
            entered.complete();
            await release.future;
          }
        };
      final service = NotificationPreferencesService(
        store: store,
        currentPubkey: () => null,
        publishPreferences: (_, _) async => false,
      );
      addTearDown(service.dispose);
      final first = service.updatePreference(
        NotificationPreference.likesEnabled,
        false,
      );
      await entered.future;
      final second = service.updatePreference(
        NotificationPreference.commentsEnabled,
        false,
      );
      await pumpEventQueue();
      release.complete();
      await Future.wait([first, second]);

      expect(
        await service.loadPreferences(),
        const NotificationPreferences(
          likesEnabled: false,
          commentsEnabled: false,
        ),
      );
    });

    test(
      'a rejected legacy field save does not block the next choice',
      () async {
        var saves = 0;
        final store = _MemoryNotificationPreferencesStore()
          ..beforeSave = () async {
            if (saves++ == 0) throw StateError('preference storage refused');
          };
        final owner = 'a' * 64;
        final published = <NotificationPreferences>[];
        final service = NotificationPreferencesService(
          store: store,
          currentPubkey: () => owner,
          publishPreferences: (_, preferences) async {
            published.add(preferences);
            return false;
          },
        );
        addTearDown(service.dispose);
        await expectLater(
          service.updatePreference(NotificationPreference.likesEnabled, false),
          throwsStateError,
        );
        expect(await store.loadDirty(owner), isNull);
        expect(published, isEmpty);
        await service.updatePreference(
          NotificationPreference.commentsEnabled,
          false,
        );

        const effective = NotificationPreferences(commentsEnabled: false);
        expect(await service.loadPreferences(), effective);
        expect(await store.loadDirty(owner), effective);
        expect(published, [effective]);
      },
    );

    test('saves a legacy choice at once and publishes the same snapshot after '
        'the wait for the account', () async {
      SharedPreferences.setMockInitialValues({});
      final account = AccountPreferenceStore(
        await SharedPreferences.getInstance(),
      );
      addTearDown(account.dispose);
      final store = _MemoryNotificationPreferencesStore();
      final published = <NotificationPreferences>[];
      final owner = 'a' * 64;
      const choices = NotificationPreferences(commentsEnabled: false);
      const defaults = NotificationPreferences();
      fakeAsync((clock) {
        final service = NotificationPreferencesService(
          store: store,
          currentPubkey: () => owner,
          accountPreferences: account,
          publishPreferences: (_, preferences) async {
            published.add(preferences);
            return false;
          },
        );
        unawaited(service.updatePreferences(choices));
        clock.flushMicrotasks();
        expect(store.preferences, choices);
        expect(published, isEmpty);

        clock.elapse(NotificationPreferencesService.accountReadGrace);
        expect(store.dirty, {owner: choices});
        expect(published, [choices]);

        unawaited(service.resetToDefaults());
        clock.flushMicrotasks();
        expect(store.preferences, defaults);
        expect(store.dirty, {owner: defaults});
        expect(published, [choices, defaults]);
        service.dispose();
      });
    });
  });

  group('preferenceChanges', () {
    test('fires for a write to the legacy store, which changes does not '
        'report', () async {
      final store = _MemoryNotificationPreferencesStore();
      final service = NotificationPreferencesService(
        store: store,
        currentPubkey: () => 'a' * 64,
        publishPreferences: (_, _) async => true,
      );
      addTearDown(service.dispose);
      expect(service.changes, isNull);
      var fired = 0;
      final subscription = service.preferenceChanges.listen((_) => fired++);
      addTearDown(subscription.cancel);
      final preference = NotificationPreference.values.firstWhere(
        (preference) =>
            preference != NotificationPreference.directMessagesEnabled,
      );

      await service.updatePreference(preference, false);
      await pumpEventQueue();

      expect(fired, equals(1));
    });
  });

  group('syncDirtyPreferencesForPubkey', () {
    test(
      'syncs and clears matching dirty preferences after publish succeeds',
      () async {
        const pubkey =
            '1111111111111111111111111111111111111111111111111111111111111111';
        const prefs = NotificationPreferences(commentsEnabled: false);
        final store = _MemoryNotificationPreferencesStore();
        final published = <NotificationPreferences>[];
        final service = NotificationPreferencesService(
          store: store,
          currentPubkey: () => pubkey,
          publishPreferences: (publishPubkey, preferences) async {
            expect(publishPubkey, pubkey);
            published.add(preferences);
            return true;
          },
        );

        await store.markDirty(pubkey, prefs);
        final outcome = await service.syncDirtyPreferencesForPubkey(pubkey);

        expect(outcome, NotificationPreferencesSyncOutcome.publishedAndCleared);
        expect(published, [prefs]);
        expect(await store.loadDirty(pubkey), isNull);
      },
    );

    test('keeps dirty preferences after publish failure', () async {
      const pubkey =
          '1111111111111111111111111111111111111111111111111111111111111111';
      const prefs = NotificationPreferences(commentsEnabled: false);
      final store = _MemoryNotificationPreferencesStore();
      final service = NotificationPreferencesService(
        store: store,
        currentPubkey: () => pubkey,
        publishPreferences: (_, _) async => false,
      );

      await store.markDirty(pubkey, prefs);
      final outcome = await service.syncDirtyPreferencesForPubkey(pubkey);

      expect(outcome, NotificationPreferencesSyncOutcome.stillDirty);
      expect(await store.loadDirty(pubkey), prefs);
    });

    test('reports nothing to drain when no dirty preferences exist', () async {
      const pubkey =
          '1111111111111111111111111111111111111111111111111111111111111111';
      final store = _MemoryNotificationPreferencesStore();
      final service = NotificationPreferencesService(
        store: store,
        currentPubkey: () => pubkey,
        publishPreferences: (_, _) async => true,
      );

      final outcome = await service.syncDirtyPreferencesForPubkey(pubkey);

      expect(outcome, NotificationPreferencesSyncOutcome.nothingToDrain);
    });
  });

  group('published kind-list schema', () {
    const pubkey =
        '3333333333333333333333333333333333333333333333333333333333333333';

    test('republishes for a user who upgraded across a kinds change', () async {
      // The pre-upgrade state: preferences stored, nothing dirty, and no
      // schema marker because the marker did not exist when they last
      // published. The push service is still filtering on the old kind list.
      final store = _MemoryNotificationPreferencesStore()
        ..preferences = const NotificationPreferences();
      final published = <NotificationPreferences>[];
      final service = NotificationPreferencesService(
        store: store,
        currentPubkey: () => pubkey,
        publishPreferences: (_, prefs) async {
          published.add(prefs);
          return true;
        },
      );

      expect(await service.markDirtyIfSchemaOutdated(pubkey), isTrue);
      final outcome = await service.syncDirtyPreferencesForPubkey(pubkey);

      expect(outcome, NotificationPreferencesSyncOutcome.publishedAndCleared);
      expect(published.single.toKindsList(), contains(34236));
      expect(
        store.publishedSchemaVersions[pubkey],
        NotificationPreferencesService.publishedKindsSchemaVersion,
      );
    });

    test(
      'upgrading schema one republishes without opting into DM alerts',
      () async {
        final store = _MemoryNotificationPreferencesStore()
          ..publishedSchemaVersions[pubkey] = 1;
        final published = <List<int>>[];
        final service = NotificationPreferencesService(
          store: store,
          currentPubkey: () => pubkey,
          publishPreferences: (_, prefs) async {
            published.add(prefs.toKindsList());
            return published.length > 1;
          },
        );
        expect(await service.markDirtyIfSchemaOutdated(pubkey), isTrue);
        expect(
          await service.syncDirtyPreferencesForPubkey(pubkey),
          NotificationPreferencesSyncOutcome.stillDirty,
        );
        expect(store.publishedSchemaVersions[pubkey], 1);
        expect(
          await service.syncDirtyPreferencesForPubkey(pubkey),
          NotificationPreferencesSyncOutcome.publishedAndCleared,
        );
        expect(published, hasLength(2));
        expect(published.expand((kinds) => kinds), isNot(contains(1059)));
        expect(store.publishedSchemaVersions[pubkey], 2);
      },
    );

    test('does not republish once the marker is current', () async {
      final store = _MemoryNotificationPreferencesStore()
        ..publishedSchemaVersions[pubkey] =
            NotificationPreferencesService.publishedKindsSchemaVersion;
      final service = NotificationPreferencesService(
        store: store,
        currentPubkey: () => pubkey,
        publishPreferences: (_, _) async => true,
      );

      expect(await service.markDirtyIfSchemaOutdated(pubkey), isFalse);
      expect(
        await service.syncDirtyPreferencesForPubkey(pubkey),
        NotificationPreferencesSyncOutcome.nothingToDrain,
      );
    });

    test('leaves the marker behind when the publish fails, so the next '
        'readiness pass retries', () async {
      final store = _MemoryNotificationPreferencesStore()
        ..preferences = const NotificationPreferences();
      final service = NotificationPreferencesService(
        store: store,
        currentPubkey: () => pubkey,
        publishPreferences: (_, _) async => false,
      );

      await service.markDirtyIfSchemaOutdated(pubkey);
      final outcome = await service.syncDirtyPreferencesForPubkey(pubkey);

      expect(outcome, NotificationPreferencesSyncOutcome.stillDirty);
      expect(store.publishedSchemaVersions[pubkey], isNull);
      // The retry rides the surviving dirty entry rather than a second
      // schema-triggered mark, so the pending payload is never clobbered.
      expect(store.dirty[pubkey], isNotNull);
      expect(await service.markDirtyIfSchemaOutdated(pubkey), isFalse);
    });
  });

  group('protected minor delivery', () {
    const pubkey =
        '3333333333333333333333333333333333333333333333333333333333333333';
    const currentVersion =
        NotificationPreferencesService.publishedKindsSchemaVersion;
    late _MemoryNotificationPreferencesStore store;
    late List<NotificationPreferences> published;
    late bool isProtectedMinor;

    setUp(() {
      store = _MemoryNotificationPreferencesStore();
      published = [];
      isProtectedMinor = false;
    });

    NotificationPreferencesService build({
      Future<bool> Function()? onPublish,
      String? Function()? currentPubkey,
      void Function(String pubkey)? onStillDirty,
    }) {
      final service = NotificationPreferencesService(
        store: store,
        currentPubkey: currentPubkey ?? () => pubkey,
        isProtectedMinor: () => isProtectedMinor,
        onStillDirty: onStillDirty,
        publishPreferences: (_, prefs) async {
          published.add(prefs);
          return await onPublish?.call() ?? true;
        },
      );
      addTearDown(service.dispose);
      return service;
    }

    Iterable<String> publishedModes() =>
        published.map((prefs) => prefs.deliveryMode);

    test('publishes summarized and keeps the stored instant choice', () async {
      isProtectedMinor = true;

      await build().updatePreference(
        NotificationPreference.summarizedDeliveryEnabled,
        false,
      );

      expect(publishedModes(), ['summarized']);
      expect(store.preferences?.summarizedDeliveryEnabled, isFalse);
    });

    test('changes nothing but the delivery mode', () async {
      isProtectedMinor = true;
      const choice = NotificationPreferences(
        likesEnabled: false,
        campaignsEnabled: true,
      );

      await build().updatePreferences(choice);

      expect(published, [choice.copyWith(summarizedDeliveryEnabled: true)]);
    });

    test('an account that already published sends summarized once', () async {
      store.publishedSchemaVersions[pubkey] = currentVersion;
      isProtectedMinor = true;
      final service = build();

      for (var start = 0; start < 2; start++) {
        await service.markDirtyIfSchemaOutdated(pubkey);
        await service.syncDirtyPreferencesForPubkey(pubkey);
      }

      expect(publishedModes(), ['summarized']);
    });

    for (final summarized in [false, true]) {
      final mode = summarized ? 'summarized' : 'instant';

      test('removing the mark sends the stored $mode choice again', () async {
        store.preferences = NotificationPreferences(
          summarizedDeliveryEnabled: summarized,
        );
        isProtectedMinor = true;
        final service = build();
        await service.protectedMinorStatusChanged();

        isProtectedMinor = false;
        await service.protectedMinorStatusChanged();

        expect(publishedModes(), ['summarized', mode]);
      });
    }

    test('a status that matches the last publish sends nothing', () async {
      store.publishedSchemaVersions[pubkey] = currentVersion;

      await build().protectedMinorStatusChanged();

      expect(published, isEmpty);
    });

    test('a mark that arrives while instant is being sent wins', () async {
      final sending = Completer<void>();
      final accepted = Completer<bool>();
      final service = build(
        onPublish: () {
          if (published.length > 1) return Future.value(true);
          sending.complete();
          return accepted.future;
        },
      );
      final edit = service.updatePreferences(const NotificationPreferences());
      await sending.future;

      isProtectedMinor = true;
      final change = service.protectedMinorStatusChanged();
      accepted.complete(true);
      await Future.wait([edit, change]);

      expect(publishedModes(), ['instant', 'summarized']);
      expect(store.dirty, isEmpty);
    });

    test('a mark that arrives with an equal choice queued behind the running '
        'publish still sends summarized', () async {
      final sending = Completer<void>();
      final accepted = Completer<bool>();
      final service = build(
        onPublish: () {
          if (published.length > 1) return Future.value(true);
          sending.complete();
          return accepted.future;
        },
      );
      final first = service.updatePreferences(const NotificationPreferences());
      await sending.future;
      final toggled = [
        service.updatePreference(NotificationPreference.likesEnabled, false),
        service.updatePreference(NotificationPreference.likesEnabled, true),
      ];
      await pumpEventQueue();

      isProtectedMinor = true;
      final change = service.protectedMinorStatusChanged();
      accepted.complete(true);
      await Future.wait([first, ...toggled, change]);

      expect(publishedModes().last, 'summarized');
    });

    test('a failed send stays queued and is read again when retried', () async {
      var accepts = false;
      final retries = <String>[];
      final service = build(
        onPublish: () async => accepts,
        onStillDirty: retries.add,
      );
      isProtectedMinor = true;
      await service.protectedMinorStatusChanged();
      expect(retries, [pubkey]);

      // The mark comes off before the retry, so the retry must not repeat it.
      accepts = true;
      isProtectedMinor = false;
      await service.syncDirtyPreferencesForPubkey(pubkey);

      expect(publishedModes(), ['summarized', 'instant']);
    });

    test('a mark that arrives after a send whose cleanup failed immediately '
        'sends summarized on status change', () async {
      final service = build();
      store.keepsDirty = true;
      await service.updatePreferences(const NotificationPreferences());
      store.keepsDirty = false;

      isProtectedMinor = true;
      await service.protectedMinorStatusChanged();

      expect(publishedModes(), ['instant', 'summarized']);
      expect(store.dirty, isEmpty);
      expect(store.publishedSchemaVersions[pubkey], -2);
    });

    test('a mark that arrives after a send whose cleanup failed immediately '
        'sends summarized in one readiness drain pass', () async {
      final service = build();
      store.keepsDirty = true;
      await service.updatePreferences(const NotificationPreferences());
      store.keepsDirty = false;

      isProtectedMinor = true;
      await service.markDirtyIfSchemaOutdated(pubkey);
      final outcome = await service.syncDirtyPreferencesForPubkey(pubkey);

      expect(outcome, NotificationPreferencesSyncOutcome.publishedAndCleared);
      expect(publishedModes(), ['instant', 'summarized']);
      expect(store.dirty, isEmpty);
      expect(store.publishedSchemaVersions[pubkey], -2);
    });

    test('removing a mark after a send whose cleanup failed immediately '
        'sends instant on status change', () async {
      final service = build();
      isProtectedMinor = true;
      store.keepsDirty = true;
      await service.updatePreferences(const NotificationPreferences());
      store.keepsDirty = false;

      isProtectedMinor = false;
      await service.protectedMinorStatusChanged();

      expect(publishedModes(), ['summarized', 'instant']);
      expect(store.dirty, isEmpty);
      expect(store.publishedSchemaVersions[pubkey], 2);
    });

    test('an account switch while a publish runs sends nothing for either '
        'account', () async {
      const other =
          '4444444444444444444444444444444444444444444444444444444444444444';
      var current = pubkey;
      final sending = Completer<void>();
      final accepted = Completer<bool>();
      final service = build(
        currentPubkey: () => current,
        onPublish: () {
          sending.complete();
          return accepted.future;
        },
      );
      final edit = service.updatePreferences(const NotificationPreferences());
      await sending.future;

      isProtectedMinor = true;
      final change = service.protectedMinorStatusChanged();
      // With nothing left to send, only a mix-up with the other account's
      // choices and status could queue something for this one.
      store.dirty.clear();
      current = other;
      accepted.complete(true);
      await Future.wait([edit, change]);

      expect(publishedModes(), ['instant']);
      expect(store.dirty, isEmpty);
      expect(store.publishedSchemaVersions, isEmpty);
    });
  });

  group('DM push ticket registration', () {
    final owner = 'a' * 64;
    late AccountPreferenceStore account;
    late FakeAccountState state;
    late StreamController<DmTicketHashes> feed;
    late _TicketRelay relay;
    late List<NotificationPreferences> consentPublishes;
    late _MemoryNotificationPreferencesStore store;
    late bool registrationEnabled;
    late DateTime clock;

    setUp(() async {
      registrationEnabled = true;
      clock = DateTime(2026, 12, 7, 9);
      SharedPreferences.setMockInitialValues({});
      account = AccountPreferenceStore(await SharedPreferences.getInstance());
      state = FakeAccountState(owner, {
        'notifications/directMessagesEnabled': true,
      });
      await account.bind(state);
      feed = StreamController<DmTicketHashes>.broadcast(sync: true);
      relay = _TicketRelay();
      consentPublishes = [];
      store = _MemoryNotificationPreferencesStore();
    });

    tearDown(() async {
      await feed.close();
      await state.close();
      account.dispose();
    });

    NotificationPreferencesService service(
      _TicketDevice device, {
      Duration debounce = const Duration(seconds: 5),
      StreamController<DmTicketHashes>? hashes,
      bool Function(String)? restrictionOf,
      bool hasUnboundPublication = false,
      Future<void>? beforePublishing,
      Future<void>? beforeAcknowledgement,
    }) {
      final service = NotificationPreferencesService(
        store: store,
        currentPubkey: () => owner,
        accountPreferences: account,
        publishPreferences: (_, prefs) async {
          consentPublishes.add(prefs);
          relay.consent();
          return true;
        },
        dmTickets: DmTicketRegistration(
          registeredHashes: (hashes ?? feed).stream,
          localState: (_) async {
            final snapshot = device.knownState;
            if (device.beforeReturningLocalState case final gate?) await gate;
            return snapshot;
          },
          absorbRevoked: (_, revoked) async => device.absorb(revoked),
          readPublished: device.read,
          everPublished: (_) => device.everPublished,
          hasUnboundPublication: (_) => hasUnboundPublication,
          lastPublished: (_) => device.lastPublished,
          markPublished: (_, delivery) async {
            device
              ..everPublished = true
              ..lastPublished = delivery;
          },
          enabled: () => registrationEnabled,
          restrictionOf: restrictionOf,
          now: () => clock,
          publish: (_, _, tickets, current) async {
            if (beforePublishing != null) await beforePublishing;
            if (!current() || !relay.confirms) return false;
            relay.publish(tickets);
            if (beforeAcknowledgement != null) await beforeAcknowledgement;
            return true;
          },
          debounce: debounce,
        ),
      );
      addTearDown(service.dispose);
      return service;
    }

    _TicketDevice device({
      Set<String> active = const {},
      Set<String> revoked = const {},
    }) => _TicketDevice(relay, active: {...active}, revoked: {...revoked});

    void emit(_TicketDevice device, {bool restricted = false}) => feed.add((
      owner: owner,
      active: {...device.active},
      revoked: {...device.revoked},
      withheld: {...device.withheld},
      restricted: restricted,
    ));

    for (final deliverFeedUpdate in [false, true]) {
      test(
        'invalidated signing snapshot with feed delivered=$deliverFeedUpdate',
        () {
          fakeAsync((async) {
            final local = device(active: {'old'});
            final release = Completer<void>();
            service(local, beforePublishing: release.future);
            emit(local);
            async.elapse(const Duration(seconds: 6));
            expect(local.reads, 1);
            local.active.clear();
            local.revoked.add('old');
            if (deliverFeedUpdate) emit(local);
            release.complete();
            async.flushMicrotasks();
            expect(relay.events, isEmpty);
            expect(local.lastPublished, isNull);
            async.elapse(const Duration(seconds: 6));
            expect(relay.latest.active, isEmpty);
            expect(relay.latest.revoked, ['old']);
          });
        },
      );
    }

    test(
      'pending local hashes also stay out of the remote union until eligible',
      () {
        fakeAsync((async) {
          relay.publish((active: {'pending', 'remote'}, revoked: {}));
          final local = device()..withheld.add('pending');
          service(local);
          emit(local);
          async.elapse(const Duration(seconds: 6));
          expect(relay.latest.active, ['remote']);
          expect(relay.latest.revoked, isEmpty);
          local.withheld.clear();
          local.active.add('pending');
          emit(local);
          async.elapse(const Duration(seconds: 6));
          expect(relay.latest.active, ['pending', 'remote']);
          expect(relay.latest.revoked, isEmpty);
        });
      },
    );

    test('DM consent leases expire on writes and owner rebinds', () async {
      final subject = service(device());
      expect(subject.dmTicketConsentCurrent(owner), isTrue);
      expect(subject.dmTicketConsentCurrent('b' * 64), isFalse);
      final initial = subject.dmTicketConsentRevision;
      await subject.updatePreference(
        NotificationPreference.likesEnabled,
        false,
      );
      expect(subject.dmTicketConsentRevision, initial);
      expect(subject.dmTicketConsentCurrent(owner), isTrue);

      final firstGate = state.pendingWrite = Completer<void>();
      final reset = subject.resetToDefaults();
      expect(subject.dmTicketConsentCurrent(owner), isFalse);
      expect(subject.dmTicketConsentRevision, greaterThan(initial));
      await pumpEventQueue();
      final secondGate = state.pendingWrite = Completer<void>();
      final optIn = subject.updatePreference(
        NotificationPreference.directMessagesEnabled,
        true,
      );
      final optOut = subject.updatePreference(
        NotificationPreference.directMessagesEnabled,
        false,
      );
      firstGate.complete();
      await pumpEventQueue();
      expect(subject.dmTicketConsentCurrent(owner), isFalse);
      secondGate.complete();
      await Future.wait([reset, optIn, optOut]);
      expect(subject.dmTicketConsentCurrent(owner), isFalse);
      await subject.updatePreference(
        NotificationPreference.directMessagesEnabled,
        true,
      );
      expect(subject.dmTicketConsentCurrent(owner), isTrue);
      final granted = subject.dmTicketConsentRevision;
      final rebind = account.bind(state);
      expect(subject.dmTicketConsentRevision, greaterThan(granted));
      await rebind;
      expect(subject.dmTicketConsentCurrent(owner), isTrue);
      account.dispose();
      expect(subject.dmTicketConsentCurrent(owner), isFalse);
    });

    test(
      'stale feed cannot use a recent fingerprint to skip a pending hash',
      () {
        fakeAsync((async) {
          final local = device(active: {'pending'});
          final previous = service(local);
          emit(local);
          async.elapse(const Duration(minutes: 1));
          expect(relay.latest.active, ['pending']);
          previous.dispose();
          service(local);
          emit(local);
          local.active.clear();
          local.withheld.add('pending');
          async.elapse(const Duration(seconds: 6));
          expect(relay.latest.active, isEmpty);
          expect(relay.latest.revoked, isEmpty);
          expect(relay.events, hasLength(2));
        });
      },
    );

    test(
      'a pending opt-out stops a held registration before handoff',
      () async {
        final local = device(active: {'old'});
        final release = Completer<void>();
        final subject = service(
          local,
          beforePublishing: release.future,
          debounce: Duration.zero,
        );
        emit(local);
        await pumpEventQueue();
        expect(local.reads, 1);
        final write = state.pendingWrite = Completer<void>();
        final optOut = subject.updatePreference(
          NotificationPreference.directMessagesEnabled,
          false,
        );
        release.complete();
        await pumpEventQueue();
        expect(relay.events, isEmpty);
        expect(local.lastPublished, isNull);
        write.complete();
        await optOut;
        await pumpEventQueue();
        expect(consentPublishes.last.directMessagesEnabled, isFalse);
        await subject.updatePreference(
          NotificationPreference.directMessagesEnabled,
          true,
        );
        await pumpEventQueue();
        expect(relay.latest.active, ['old']);
      },
    );

    test(
      'an expired matching snapshot cannot advance the delivery fingerprint',
      () {
        fakeAsync((async) {
          final local = device(active: {'first'});
          service(local);
          emit(local);
          async.elapse(const Duration(minutes: 1));
          final original = local.lastPublished!;
          relay.publish((active: {'first', 'later'}, revoked: {}));
          local.active.add('later');
          final release = Completer<void>();
          local.beforeReturningLocalState = release.future;
          emit(local);
          async.elapse(const Duration(seconds: 6));
          local.active.remove('later');
          local.withheld.add('later');
          release.complete();
          async.flushMicrotasks();
          expect(local.lastPublished, original);
          expect(relay.events, hasLength(2));
          async.elapse(const Duration(seconds: 6));
          expect(relay.latest.active, ['first']);
          expect(relay.latest.revoked, isEmpty);
          expect(relay.events, hasLength(3));
          // The corrective publish restored precisely the first wire fields.
          expect(local.lastPublished!.state, original.state);
        });
      },
    );

    test('a late first acknowledgement records publication without claiming coverage', () {
      fakeAsync((async) {
        final local = device(active: {'old'});
        final release = Completer<void>();
        service(local, beforeAcknowledgement: release.future);
        emit(local);
        async.elapse(const Duration(seconds: 6));
        expect(relay.latest.active, ['old']);
        expect(local.lastPublished, isNull);
        local.active.clear();
        local.withheld.add('old');
        release.complete();
        async.flushMicrotasks();
        expect(local.everPublished, isTrue);
        expect(local.lastPublished!.state, 'uncovered');
        async.elapse(const Duration(seconds: 6));
        expect(relay.latest.active, isEmpty);
        expect(relay.latest.revoked, isEmpty);
      });
    });

    test('publishes the ticket state once, 5 s after it changes', () {
      fakeAsync((async) {
        final local = device(active: {'h1', 'h2'});
        service(local);
        emit(local);
        async.elapse(const Duration(seconds: 4));
        expect(relay.events, isEmpty);

        async.elapse(const Duration(seconds: 2));

        expect(relay.events, hasLength(1));
        expect(relay.events.single.active, equals(['h1', 'h2']));
        expect(relay.events.single.revoked, isEmpty);
      });
    });

    test('a device with partial history publishes the union and loses no '
        'remote hash', () {
      fakeAsync((async) {
        relay.publish((active: {'r1', 'r2'}, revoked: {'t1'}));
        final local = device(active: {'h3'});
        service(local);
        emit(local);
        async.elapse(const Duration(seconds: 6));

        expect(relay.latest.active, equals(['h3', 'r1', 'r2']));
        expect(relay.latest.revoked, equals(['t1']));
      });
    });

    test('a device revokes a ticket another device registered', () {
      fakeAsync((async) {
        // hA was registered by another device; this device revoked it, for
        // instance after a block.
        relay.publish((active: {'hA', 'hX'}, revoked: {}));
        final local = device(active: {'hX'}, revoked: {'hA'});
        service(local);
        emit(local);
        async.elapse(const Duration(seconds: 6));

        expect(relay.latest.active, equals(['hX']));
        expect(relay.latest.revoked, equals(['hA']));
      });
    });

    test('a stale device cannot restore a revoked ticket, and learns the '
        'revocation', () {
      fakeAsync((async) {
        relay.publish((active: {'hY'}, revoked: {'hA'}));
        // This device still holds hA as active: it has not seen the
        // revocation yet.
        final local = device(active: {'hA', 'hY', 'hZ'});
        service(local);
        emit(local);
        async.elapse(const Duration(seconds: 6));

        expect(relay.latest.active, equals(['hY', 'hZ']));
        expect(relay.latest.revoked, equals(['hA']));
        expect(local.revoked, contains('hA'));
        expect(local.active, isNot(contains('hA')));
      });
    });

    test('simultaneous publishes converge without reviving a revoked '
        'ticket', () {
      fakeAsync((async) {
        relay.publish((active: {'h', 'x'}, revoked: {}));
        // Device A revoked h. Device B has not heard and minted y.
        final deviceA = device(active: {'x'}, revoked: {'h'});
        final deviceB = device(active: {'h', 'x', 'y'});
        final feedB = StreamController<DmTicketHashes>.broadcast(sync: true);
        addTearDown(feedB.close);
        // B reads the relay before A publishes, and publishes after it.
        final gate = Completer<void>();
        deviceB
          ..staleRead = relay.read()
          ..beforeReturningRead = gate.future;
        service(deviceA);
        service(deviceB, hashes: feedB);
        emit(deviceA);
        feedB.add((
          owner: owner,
          active: {...deviceB.active},
          revoked: {...deviceB.revoked},
          withheld: {...deviceB.withheld},
          restricted: false,
        ));
        async.elapse(const Duration(seconds: 6));
        expect(relay.latest.revoked, equals(['h']));

        deviceB
          ..staleRead = null
          ..beforeReturningRead = null;
        gate.complete();
        async.flushMicrotasks();
        expect(
          relay.latest.active,
          contains('h'),
          reason: "B's stale publish revived h for a moment",
        );

        async.elapse(const Duration(minutes: 1));

        expect(relay.latest.active, equals(['x', 'y']));
        expect(relay.latest.revoked, equals(['h']));
        expect(deviceB.active, isNot(contains('h')));
      });
    });

    test('an ordinary preference change publishes on the consent path even '
        'while the published ticket state cannot be read', () async {
      final local = device(active: {'h1'})..readable = false;
      final subject = service(local, debounce: Duration.zero);
      emit(local);
      await pumpEventQueue();
      expect(relay.events, isEmpty, reason: 'the ticket publish is held');

      await subject.updatePreference(
        NotificationPreference.likesEnabled,
        false,
      );
      await pumpEventQueue();

      expect(consentPublishes, hasLength(1));
      expect(consentPublishes.single.likesEnabled, isFalse);
      expect(relay.events, isEmpty);
    });

    test('opting out publishes on the consent path, without ticket '
        'fields', () async {
      final local = device(active: {'h1'});
      final subject = service(local, debounce: Duration.zero);
      emit(local);
      await pumpEventQueue();
      final ticketPublishes = relay.events.length;
      local.readable = false;

      await subject.updatePreference(
        NotificationPreference.directMessagesEnabled,
        false,
      );
      await pumpEventQueue();

      expect(consentPublishes.last.directMessagesEnabled, isFalse);
      expect(relay.events, hasLength(ticketPublishes));
    });

    test('turning DM alerts back on keeps the registered tickets and '
        'publishes them', () async {
      final local = device(active: {'hA'});
      relay.publish((active: {'hA', 'hB'}, revoked: {}));
      final subject = service(local, debounce: Duration.zero);
      state.data['notifications/directMessagesEnabled'] = false;
      emit(local);
      await pumpEventQueue();
      expect(relay.events, hasLength(1), reason: 'alerts off: nothing new');

      local.active.add('hC');
      await subject.updatePreference(
        NotificationPreference.directMessagesEnabled,
        true,
      );
      await pumpEventQueue();

      expect(consentPublishes.last.directMessagesEnabled, isTrue);
      expect(relay.latest.active, equals(['hA', 'hB', 'hC']));
    });

    test('with DM alerts off a revocation publishes without new tickets', () {
      fakeAsync((async) {
        state.data['notifications/directMessagesEnabled'] = false;
        relay.publish((active: {'hA', 'hB'}, revoked: {}));
        final local = device(active: {'hA', 'hB', 'hPending'});
        service(local);
        emit(local);
        async.elapse(const Duration(minutes: 1));
        expect(relay.events, hasLength(1));

        local
          ..active.remove('hA')
          ..revoked.add('hA');
        emit(local);
        async.elapse(const Duration(minutes: 1));

        expect(relay.latest.active, equals(['hB']));
        expect(relay.latest.revoked, equals(['hA']));
      });
    });

    test('a protected minor publishes an empty active list and keeps the '
        'revocations', () {
      fakeAsync((async) {
        relay.publish((active: {'r1'}, revoked: {'t1'}));
        final local = device(active: {'h1'}, revoked: {'t2'});
        service(local);
        emit(local, restricted: true);
        async.elapse(const Duration(seconds: 6));

        expect(relay.latest.active, isEmpty);
        expect(relay.lastPublished!.revoked, isNotNull);
        expect(relay.latest.revoked, equals(['t1', 't2']));
      });
    });

    test('a protected minor clears registrations before local state loads', () {
      fakeAsync((async) {
        relay.publish((active: {'h1'}, revoked: {'t1'}));
        final local = device()..known = false;
        service(local);
        emit(local, restricted: true);
        async.elapse(const Duration(minutes: 1));

        expect(relay.events, hasLength(2));
        expect(relay.latest.active, isEmpty);
        expect(relay.latest.revoked, equals(['t1']));
      });
    });

    test('a restriction cleared before history loads publishes neither a '
        'clear nor the local tickets', () {
      fakeAsync((async) {
        relay.publish((active: {'h1'}, revoked: {'t1'}));
        final gate = Completer<void>();
        // Known locally, but not yet confirmed by this run's history.
        final local = device(active: {'h2'})..beforeReturningRead = gate.future;
        var restricted = true;
        service(local, restrictionOf: (_) => restricted);
        // The restriction-only state the feed emits before history loads.
        feed.add((
          owner: owner,
          active: const <String>{},
          revoked: const <String>{},
          withheld: const <String>{},
          restricted: true,
        ));
        async.elapse(const Duration(seconds: 6));

        restricted = false;
        gate.complete();
        async.elapse(const Duration(minutes: 1));

        expect(relay.events, hasLength(1));
        expect(relay.latest.active, equals(['h1']));
      });
    });

    test('two saturated devices confirm the same wire coverage for different omitted hashes', () {
      fakeAsync((async) {
        final wire = {for (var n = 0; n < 2400; n++) 'revoked-$n'};
        final first = device(
          active: {'first'},
          revoked: {...wire, 'omitted-first'},
        );
        service(first);
        emit(first);
        async.elapse(const Duration(minutes: 1));
        expect(relay.lastPublished!.revoked, wire);
        final coverage = first.lastPublished!.state;
        expect(coverage, startsWith('wire2:'));
        final second = device(active: {'second'}, revoked: {'omitted-second'});
        final secondFeed = StreamController<DmTicketHashes>.broadcast(
          sync: true,
        );
        addTearDown(secondFeed.close);
        service(second, hashes: secondFeed);
        void emitSecond() => secondFeed.add((
          owner: owner,
          active: {...second.active},
          revoked: {...second.revoked},
          withheld: <String>{},
          restricted: false,
        ));
        emitSecond();
        async.elapse(const Duration(minutes: 1));
        expect(second.lastPublished!.state, coverage);
        expect(relay.events, hasLength(2));
        expect(relay.lastPublished!.revoked, wire);
        expect(relay.lastPublished!.active, isEmpty);
        emitSecond();
        emit(first);
        async.elapse(const Duration(minutes: 1));
        expect(relay.events, hasLength(2));
      });
    });

    for (final count in [401, 2399, 2400, 2401]) {
      test('delivers tombstones first and settles at $count revocations', () {
        fakeAsync((async) {
          final active = [for (var n = 0; n < 2000; n++) 'active-$n'];
          final revoked = [for (var n = 0; n < count; n++) 'revoked-$n'];
          final local = device(active: {...active}, revoked: {...revoked});
          service(local);
          emit(local);
          async.elapse(const Duration(minutes: 1));
          final sent = relay.lastPublished!;
          expect(sent.revoked, revoked.take(2400).toSet());
          expect(sent.active, active.take(2400 - sent.revoked!.length).toSet());
          expect(relay.events, hasLength(1));
          final covered = local.lastPublished!.state;
          emit(local);
          async.elapse(const Duration(minutes: 1));
          expect(relay.events, hasLength(1));
          expect(local.lastPublished!.state, covered);
        });
      });
    }

    test('a protected minor clears its tickets even while the published '
        'state cannot be read', () {
      fakeAsync((async) {
        relay.publish((active: {'h1'}, revoked: {'t0', 't1'}));
        final local = device(active: {'h1'}, revoked: {'t1'})..readable = false;
        service(local);
        emit(local, restricted: true);
        async.elapse(const Duration(seconds: 6));

        expect(relay.events, hasLength(2));
        expect(relay.latest.active, isEmpty);
        // Left out, so the longer published list stays.
        expect(relay.lastPublished!.revoked, isNull);
        expect(relay.latest.revoked, equals(['t0', 't1']));
      });
    });

    test('a protected minor clears its tickets even when the relay holds no '
        'ticket fields this device once published', () {
      fakeAsync((async) {
        final local = device(active: {'h1'})..everPublished = true;
        service(local);
        emit(local, restricted: true);
        async.elapse(const Duration(seconds: 6));

        expect(relay.events, hasLength(1));
        expect(relay.latest.active, isEmpty);
        expect(relay.lastPublished!.revoked, isNull);
      });
    });

    for (final localKnown in [false, true]) {
      test('remembers an existing empty active list with local state '
          'known=$localKnown', () {
        fakeAsync((async) {
          relay.publish((active: <String>{}, revoked: null));
          final local = device(active: {'h1'}, revoked: {'t1'})
            ..known = localKnown
            ..staleRead = (
              active: <String>{},
              latestRevoked: <String>{},
              revoked: <String>{},
              revokedAt: <String, int>{},
              found: true,
              activeFound: true,
              revokedFound: !localKnown,
            );
          service(local);
          emit(local, restricted: true);
          async.elapse(const Duration(seconds: 6));
          expect(local.reads, equals(1));

          emit(local, restricted: true);
          async.elapse(const Duration(seconds: 6));
          expect(local.reads, equals(1));

          local.readable = false;
          emit(local, restricted: true);
          async.elapse(const Duration(minutes: 1));
          expect(local.reads, equals(1));
          expect(relay.events, hasLength(1));
        });
      });
    }

    for (final existingClear in [false, true]) {
      test(
        'does not count omitted revocations as delivered after '
        '${existingClear ? 'reading' : 'publishing'} an empty active list',
        () {
          fakeAsync((async) {
            state.data['notifications/directMessagesEnabled'] = false;
            registrationEnabled = false;
            relay.publish((active: {'h1'}, revoked: {'t1'}));
            final local = device(revoked: {'t2'});
            if (existingClear) {
              relay.publish((active: <String>{}, revoked: null));
              local.staleRead = (
                active: <String>{},
                latestRevoked: <String>{},
                revoked: <String>{},
                revokedAt: <String, int>{},
                found: true,
                activeFound: true,
                revokedFound: false,
              );
            } else {
              local.readable = false;
            }
            service(local);
            emit(local, restricted: true);
            async.elapse(const Duration(seconds: 6));
            expect(relay.latest.active, isEmpty);
            expect(relay.lastPublished!.revoked, isNull);
            expect(relay.latest.revoked, ['t1']);

            local
              ..readable = true
              ..staleRead = null;
            emit(local);
            async.elapse(const Duration(minutes: 1));

            expect(relay.latest.active, isEmpty);
            expect(relay.lastPublished!.revoked, {'t1', 't2'});
            expect(relay.latest.revoked, ['t1', 't2']);
            expect(consentPublishes, isEmpty);
          });
        },
      );
    }

    test('does not publish while the published state cannot be read, and '
        'retries', () {
      fakeAsync((async) {
        relay.publish((active: {'r1'}, revoked: {}));
        final local = device(active: {'h1'})..readable = false;
        service(local);
        emit(local);
        async.elapse(const Duration(seconds: 6));
        expect(relay.events, hasLength(1));

        local.readable = true;
        async.elapse(const Duration(seconds: 6));

        expect(relay.latest.active, equals(['h1', 'r1']));
      });
    });

    test('a readiness-driven drain retries a ticket publish that ran out of '
        'retries', () async {
      final local = device(active: {'h1'})..readable = false;
      final subject = service(local, debounce: Duration.zero);
      emit(local);
      for (var i = 0; i < 10; i++) {
        await pumpEventQueue();
      }
      expect(relay.events, isEmpty);

      local.readable = true;
      await subject.syncDirtyPreferencesForPubkey(owner);
      await pumpEventQueue();

      expect(relay.latest.active, equals(['h1']));
    });

    test('does not publish while the local state is unknown', () {
      fakeAsync((async) {
        final local = device(active: {'h1'})..known = false;
        service(local);
        emit(local);
        async.elapse(const Duration(minutes: 1));

        expect(relay.events, isEmpty);
      });
    });

    test('republishes an unchanged state on the first app start, reading '
        'the published state once and not back again', () {
      fakeAsync((async) {
        relay.publish((active: {'h1'}, revoked: {}));
        final local = device(active: {'h1'});
        service(local);
        emit(local);
        async.elapse(const Duration(minutes: 1));

        // The forced publish repeated what the relay held: no second read.
        expect(relay.events, hasLength(2));
        expect(relay.latest.active, equals(['h1']));
        expect(local.reads, equals(1));

        emit(local);
        async.elapse(const Duration(minutes: 1));
        expect(relay.events, hasLength(2));
        expect(local.reads, equals(1));
      });
    });

    test('a publish that changed the registration is read back once', () {
      fakeAsync((async) {
        relay.publish((active: {'h1', 'h2'}, revoked: {}));
        final local = device(active: {'h3'});
        service(local);
        emit(local);
        async.elapse(const Duration(minutes: 1));

        expect(relay.events, hasLength(2));
        expect(relay.latest.active, equals(['h1', 'h2', 'h3']));
        expect(local.reads, equals(2));
      });
    });

    test('an app start within a day of the last publish, with nothing '
        'changed, reads and publishes nothing', () {
      fakeAsync((async) {
        final local = device(active: {'h1'});
        service(local);
        emit(local);
        async.elapse(const Duration(minutes: 1));
        expect(relay.events, hasLength(1));
        final readsAfterFirstStart = local.reads;
        expect(readsAfterFirstStart, greaterThan(0));

        // The next app start, 23 hours on: a new publisher, same account.
        clock = clock.add(const Duration(hours: 23));
        service(local);
        emit(local);
        async.elapse(const Duration(minutes: 1));

        expect(relay.events, hasLength(1));
        expect(local.reads, equals(readsAfterFirstStart));
      });
    });

    test('an app start a day after the last publish republishes once, with '
        'one read', () {
      fakeAsync((async) {
        final local = device(active: {'h1'});
        service(local);
        emit(local);
        async.elapse(const Duration(minutes: 1));
        final readsAfterFirstStart = local.reads;

        clock = clock.add(const Duration(hours: 24));
        service(local);
        emit(local);
        async.elapse(const Duration(minutes: 1));

        expect(relay.events, hasLength(2));
        expect(local.reads, equals(readsAfterFirstStart + 1));
      });
    });

    test('an app start within a day publishes a state that changed while '
        'the app was closed, without forcing', () {
      fakeAsync((async) {
        final local = device(active: {'h1'});
        service(local);
        emit(local);
        async.elapse(const Duration(minutes: 1));
        expect(relay.events, hasLength(1));

        clock = clock.add(const Duration(hours: 1));
        local.active.add('h2');
        service(local);
        emit(local);
        async.elapse(const Duration(minutes: 1));

        expect(relay.events, hasLength(2));
        expect(relay.latest.active, equals(['h1', 'h2']));
      });
    });

    test('a tombstone a late, stale publish from another device dropped is '
        'republished at the next app start, within the day too', () {
      fakeAsync((async) {
        // This device revoked t1 and published it, and read it back.
        final local = device(active: {'h1'}, revoked: {'t1'});
        service(local);
        emit(local);
        async.elapse(const Duration(minutes: 1));
        expect(relay.latest.revoked, equals(['t1']));

        // Another device publishes from a read made before that: t1 is
        // registered again, and the newest event no longer lists it revoked.
        relay.publish((active: {'h1', 't1'}, revoked: {}));

        // An hour on, well inside the day, this device starts again.
        clock = clock.add(const Duration(hours: 1));
        service(local);
        emit(local);
        async.elapse(const Duration(minutes: 1));

        expect(relay.latest.active, equals(['h1']));
        expect(relay.latest.revoked, equals(['t1']));
      });
    });

    test('an app start within a day by a device holding tombstones the '
        'relay still lists reads once and publishes nothing', () {
      fakeAsync((async) {
        final local = device(active: {'h1'}, revoked: {'t1'});
        service(local);
        emit(local);
        async.elapse(const Duration(minutes: 1));
        final published = relay.events.length;
        final reads = local.reads;

        clock = clock.add(const Duration(hours: 1));
        service(local);
        emit(local);
        async.elapse(const Duration(minutes: 1));

        expect(relay.events, hasLength(published));
        expect(local.reads, equals(reads + 1));
      });
    });

    group('with the issuance switch off', () {
      test('an account that published before still publishes a new '
          'tombstone, and registers nothing new', () {
        fakeAsync((async) {
          final local = device(active: {'h1', 'h2'});
          service(local);
          emit(local);
          async.elapse(const Duration(minutes: 1));
          expect(relay.latest.active, equals(['h1', 'h2']));

          registrationEnabled = false;
          // A block revokes h1, and a new contact got h3 meanwhile.
          local.active
            ..remove('h1')
            ..add('h3');
          local.revoked.add('h1');
          emit(local);
          async.elapse(const Duration(minutes: 1));

          expect(relay.latest.revoked, equals(['h1']));
          expect(relay.latest.active, equals(['h2']));
        });
      });

      test('an account that published before still clears its tickets when '
          'it becomes a protected minor', () {
        fakeAsync((async) {
          final local = device(active: {'h1'});
          service(local);
          emit(local);
          async.elapse(const Duration(minutes: 1));
          expect(relay.latest.active, equals(['h1']));

          registrationEnabled = false;
          emit(local, restricted: true);
          async.elapse(const Duration(minutes: 1));

          expect(relay.latest.active, isEmpty);
        });
      });

      test(
        'an account with no registered tickets publishes no revocations',
        () {
          fakeAsync((async) {
            registrationEnabled = false;
            final local = device(active: {'h1'}, revoked: {'t1'});
            service(local);
            emit(local);
            async.elapse(const Duration(minutes: 1));
            local.revoked.add('t2');
            emit(local);
            async.elapse(const Duration(minutes: 1));

            expect(relay.events, isEmpty);
            expect(local.reads, greaterThan(0));
          });
        },
      );

      test('a device that never published revokes another device’s ticket '
          'with issuance off, without registering its own tickets', () {
        fakeAsync((async) {
          relay.publish((active: {'h1', 'h2'}, revoked: <String>{}));
          registrationEnabled = false;
          final local = device(active: {'h3'}, revoked: {'h1'});
          service(local);
          emit(local);
          async.elapse(const Duration(minutes: 1));

          expect(relay.latest.active, equals(['h2']));
          expect(relay.latest.revoked, equals(['h1']));
        });
      });

      test('a device that never published clears another device’s tickets '
          'when restricted with issuance off', () {
        fakeAsync((async) {
          relay.publish((active: {'h1'}, revoked: <String>{}));
          registrationEnabled = false;
          final local = device();
          service(local);
          emit(local, restricted: true);
          async.elapse(const Duration(minutes: 1));

          expect(relay.latest.active, isEmpty);
        });
      });

      test('a restricted device clears another device’s tickets even when '
          'issuance is off and its registration read fails', () {
        fakeAsync((async) {
          relay.publish((active: {'h1'}, revoked: {'t1'}));
          registrationEnabled = false;
          final local = device()..readable = false;
          service(local);
          emit(local, restricted: true);
          async.elapse(const Duration(minutes: 1));

          expect(local.reads, greaterThan(0));
          expect(relay.latest.active, isEmpty);
          expect(relay.latest.revoked, ['t1']);
          expect(relay.lastPublished!.revoked, isNull);
        });
      });

      test('a restricted device clears tickets even when relay history '
          'no longer shows their registration', () {
        fakeAsync((async) {
          final emptyHistory = relay.read();
          relay.publish((active: {'h1'}, revoked: {'t1'}));
          registrationEnabled = false;
          final local = device()..staleRead = emptyHistory;
          service(local);
          emit(local, restricted: true);
          async.elapse(const Duration(minutes: 1));

          expect(local.reads, greaterThan(0));
          expect(relay.events, hasLength(2));
          expect(relay.latest.active, isEmpty);
          expect(relay.latest.revoked, ['t1']);
          expect(relay.lastPublished!.revoked, isNull);
        });
      });

      test('a restricted device leaves revocations intact when relay '
          'history still has active tickets but has lost revocations', () {
        fakeAsync((async) {
          relay.publish((active: {'h1'}, revoked: {'t1'}));
          registrationEnabled = false;
          final local = device()
            ..staleRead = (
              active: {'h1'},
              latestRevoked: <String>{},
              revoked: <String>{},
              revokedAt: <String, int>{},
              found: true,
              activeFound: true,
              revokedFound: false,
            );
          service(local);
          emit(local, restricted: true);
          async.elapse(const Duration(seconds: 5));

          expect(relay.latest.active, isEmpty);
          expect(relay.latest.revoked, ['t1']);
          expect(relay.lastPublished!.revoked, isNull);
        });
      });

      test('turning the switch on registers at once, with no readiness '
          'drain', () {
        fakeAsync((async) {
          registrationEnabled = false;
          final local = device(active: {'h1'});
          final subject = service(local);
          emit(local);
          async.elapse(const Duration(minutes: 1));
          expect(relay.events, isEmpty);

          registrationEnabled = true;
          subject.ticketRegistrationSwitchChanged();
          async.elapse(const Duration(minutes: 1));

          expect(relay.events, isNotEmpty);
          expect(relay.latest.active, equals(['h1']));

          // A change of some other flag is not a change of this switch.
          final reads = local.reads;
          subject.ticketRegistrationSwitchChanged();
          async.elapse(const Duration(minutes: 1));
          expect(local.reads, equals(reads));
        });
      });

      test('after only revocations went out, turning the switch on '
          'registers the tickets held back, on the next start too', () {
        fakeAsync((async) {
          final local = device(active: {'h1'});
          service(local);
          emit(local);
          async.elapse(const Duration(minutes: 1));

          registrationEnabled = false;
          local.active.add('h2');
          local.revoked.add('t1');
          emit(local);
          async.elapse(const Duration(minutes: 1));
          expect(relay.latest.active, equals(['h1']));
          expect(relay.latest.revoked, equals(['t1']));

          // The next app start, with the switch back on.
          registrationEnabled = true;
          clock = clock.add(const Duration(hours: 1));
          service(local);
          emit(local);
          async.elapse(const Duration(minutes: 1));

          expect(relay.latest.active, equals(['h1', 'h2']));
        });
      });
    });

    test('a clock set back before the last publish does not suppress the '
        'app-start publish', () {
      fakeAsync((async) {
        final local = device(active: {'h1'});
        service(local);
        emit(local);
        async.elapse(const Duration(minutes: 1));

        clock = clock.subtract(const Duration(hours: 1));
        service(local);
        emit(local);
        async.elapse(const Duration(minutes: 1));

        expect(relay.events, hasLength(2));
      });
    });

    test('with registration switched off revocations are checked but not published '
        'after a consent publish, and switching it on registers', () async {
      registrationEnabled = false;
      final local = device(active: {'h1'}, revoked: {'t1'});
      final subject = service(local, debounce: Duration.zero);
      emit(local);
      await pumpEventQueue();
      await subject.updatePreference(
        NotificationPreference.likesEnabled,
        false,
      );
      await pumpEventQueue();

      expect(consentPublishes, hasLength(1));
      expect(relay.events, isEmpty);
      expect(local.reads, greaterThan(0));

      // The next readiness-driven drain finds the switch on.
      registrationEnabled = true;
      await subject.syncDirtyPreferencesForPubkey(owner);
      await pumpEventQueue();

      expect(relay.events, isNotEmpty);
      expect(relay.latest.active, equals(['h1']));
      expect(relay.latest.revoked, equals(['t1']));
    });

    test('after more than a page of consent-only publishes, a block still '
        'publishes its tombstone', () async {
      final local = device(active: {'hA', 'hB'});
      final subject = service(local, debounce: Duration.zero);
      emit(local);
      await pumpEventQueue();
      expect(relay.latest.active, equals(['hA', 'hB']));

      for (var i = 0; i < 12; i++) {
        await subject.updatePreference(
          NotificationPreference.likesEnabled,
          i.isOdd,
        );
        await pumpEventQueue();
      }
      expect(consentPublishes, hasLength(12));
      expect(
        relay.read(),
        isNotNull,
        reason: 'a ticket publish stays within the newest page',
      );

      local
        ..active.remove('hA')
        ..revoked.add('hA');
      emit(local);
      await pumpEventQueue();

      expect(relay.latest.active, equals(['hB']));
      expect(relay.latest.revoked, equals(['hA']));
    });

    test('does not publish from an empty relay once this device has '
        'published ticket fields', () {
      fakeAsync((async) {
        final local = device(active: {'h1'})..everPublished = true;
        service(local);
        emit(local);
        async.elapse(const Duration(minutes: 1));

        expect(relay.events, isEmpty);
      });
    });

    for (final restrict in [false, true]) {
      test(
        'in-flight registration checks the live '
        '${restrict ? 'restriction' : 'issuance switch'} before publishing',
        () {
          fakeAsync((async) {
            var restricted = false;
            final release = Completer<void>();
            final local = device(active: {'local'});
            service(
              local,
              restrictionOf: (_) => restricted,
              beforePublishing: release.future,
            );
            emit(local);
            async.elapse(const Duration(seconds: 6));
            expect(local.reads, greaterThan(0));
            if (restrict) {
              restricted = true;
            } else {
              registrationEnabled = false;
            }
            release.complete();
            async.flushMicrotasks();
            expect(relay.events, isEmpty);
            // A confirmed restriction can still clear tickets with the switch off.
            registrationEnabled = false;
            restricted = true;
            local.readable = false;
            emit(local, restricted: true);
            async.elapse(const Duration(seconds: 6));
            expect(relay.events.single.active, isEmpty);
            expect(relay.lastPublished!.revoked, isNull);
          });
        },
      );
    }

    test('a legacy publication and an empty relay cannot establish a '
        'fresh destination', () {
      fakeAsync((async) {
        final local = device(active: {'local'});
        service(local, hasUnboundPublication: true);
        emit(local);
        async.elapse(const Duration(seconds: 6));
        expect(local.reads, greaterThan(0));
        expect(relay.events, isEmpty);
        relay.publish((active: {'other-device'}, revoked: {}));
        async.elapse(const Duration(seconds: 6));
        expect(relay.latest.active, {'local', 'other-device'});
      });
    });

    test('ignores the state of an account that is not the current one', () {
      fakeAsync((async) {
        final local = device(active: {'h1'});
        service(local);
        feed.add((
          owner: 'd' * 64,
          active: {'h1'},
          revoked: <String>{},
          withheld: <String>{},
          restricted: false,
        ));
        async.elapse(const Duration(minutes: 1));

        expect(relay.events, isEmpty);
      });
    });

    group('a failure in ticket work', () {
      // Hashes identify contacts, so no log or report may quote one.
      const contactHash = 'hash-of-a-contact';
      late CrashReporter originalReporter;
      late _RecordingCrashReporter reporter;

      setUp(() async {
        await LogCaptureService().clearAllLogs();
        originalReporter = detachedFailureReporter;
        reporter = _RecordingCrashReporter();
        detachedFailureReporter = reporter;
      });

      tearDown(() async {
        detachedFailureReporter = originalReporter;
        await LogCaptureService().clearAllLogs();
      });

      List<LogEntry> serviceWarnings() => [
        for (final entry in LogCaptureService().getRecentLogs(
          minLevel: LogLevel.warning,
        ))
          if (entry.name == 'NotificationPreferencesService') entry,
      ];

      String logText() => [
        for (final entry in LogCaptureService().getRecentLogs())
          '${entry.message} ${entry.error} ${entry.stackTrace}',
      ].join('\n');

      test('a programming error while registering is reported as a '
          'stand-in that names only its type', () {
        fakeAsync((async) {
          final local = device(active: {'h1'})
            ..readFailure = StateError('read failed for $contactHash');
          service(local);
          emit(local);
          async.elapse(const Duration(seconds: 6));

          expect(reporter.recordedErrors.map((error) => '$error'), [
            allOf(
              contains('Push ticket registration failed: StateError'),
              isNot(contains(contactHash)),
            ),
          ]);
          final warning = serviceWarnings().single;
          expect(
            warning.message,
            'Push ticket registration failed: StateError',
          );
          expect(warning.stackTrace, isNotNull);
          expect(logText(), isNot(contains(contactHash)));
        });
      });

      test('an operational failure while registering is logged and not '
          'reported', () {
        fakeAsync((async) {
          final local = device(active: {'h1'})
            ..readFailure = TimeoutException('read of $contactHash timed out');
          service(local);
          emit(local);
          async.elapse(const Duration(seconds: 6));

          expect(
            serviceWarnings().single.message,
            'Push ticket registration failed: TimeoutException',
          );
          expect(reporter.recordedErrors, isEmpty);
          expect(logText(), isNot(contains(contactHash)));
        });
      });

      test('a programming error in the ticket state feed is reported the '
          'same way', () {
        fakeAsync((async) {
          service(device());
          feed.addError(StateError('feed lost $contactHash'));
          async.flushMicrotasks();

          expect(reporter.recordedErrors.map((error) => '$error'), [
            allOf(
              contains('Push ticket state feed failed: StateError'),
              isNot(contains(contactHash)),
            ),
          ]);
          expect(logText(), isNot(contains(contactHash)));
        });
      });
    });

    group('a ticket publish that does not go out', () {
      setUp(() async {
        await LogCaptureService().clearAllLogs();
        addTearDown(LogCaptureService().clearAllLogs);
      });

      List<String> serviceLogs(LogLevel level) => [
        for (final entry in LogCaptureService().getRecentLogs())
          if (entry.name == 'NotificationPreferencesService' &&
              entry.level == level)
            entry.message,
      ];

      test('logs why each attempt failed, then parks the publish with a '
          'warning naming the account and its attempts', () {
        fakeAsync((async) {
          final local = device(active: {'h1'})..readable = false;
          service(local);
          emit(local);
          async.elapse(const Duration(seconds: 21));

          final account = pubkeyForLogs(owner);
          expect(
            serviceLogs(LogLevel.info).where(
              (message) =>
                  message.contains(account) &&
                  message.contains(
                    'published ticket state could not be '
                    'read',
                  ),
            ),
            hasLength(4),
          );
          expect(serviceLogs(LogLevel.warning), [
            allOf(contains(account), contains('4 times')),
          ]);
        });
      });

      for (final (failure, why, arrange)
          in <(String, String, void Function(_TicketDevice))>[
            (
              'an unknown local state',
              'local ticket state is not known yet',
              (local) => local.known = false,
            ),
            (
              'an unconfirmed publish',
              'was not published and confirmed',
              (_) => relay.confirms = false,
            ),
          ]) {
        test('logs why an attempt failed: $failure', () {
          fakeAsync((async) {
            final local = device(active: {'h1'});
            arrange(local);
            service(local);
            emit(local);
            async.elapse(const Duration(seconds: 6));

            expect(serviceLogs(LogLevel.info), [
              allOf(contains(pubkeyForLogs(owner)), contains(why)),
            ]);
          });
        });
      }
    });
  });
}

class _MemoryNotificationPreferencesStore
    implements NotificationPreferencesStore {
  final publishedSchemaVersions = <String, int>{};

  @override
  Future<void> clearPreferences() async {
    preferences = null;
  }

  @override
  Future<int?> loadPublishedSchemaVersion(String pubkey) async =>
      publishedSchemaVersions[pubkey];

  @override
  Future<void> savePublishedSchemaVersion(String pubkey, int version) async {
    publishedSchemaVersions[pubkey] = version;
  }

  NotificationPreferences? preferences;
  Future<void> Function()? beforeSave;
  final dirty = <String, NotificationPreferences>{};

  /// Whether clearing a dirty snapshot fails.
  bool keepsDirty = false;

  @override
  Future<NotificationPreferences> loadPreferences() async {
    return preferences ?? const NotificationPreferences();
  }

  @override
  Future<void> savePreferences(NotificationPreferences preferences) async {
    await beforeSave?.call();
    this.preferences = preferences;
  }

  @override
  Future<bool> markDirty(
    String pubkey,
    NotificationPreferences preferences,
  ) async {
    dirty[pubkey] = preferences;
    return true;
  }

  @override
  Future<NotificationPreferencesDirtyRead> readDirty(String pubkey) async =>
      (preferences: await loadDirty(pubkey), succeeded: true);

  @override
  Future<NotificationPreferences?> loadDirty(String pubkey) async {
    return dirty[pubkey];
  }

  @override
  Future<void> clearDirty(String pubkey) async {
    dirty.remove(pubkey);
  }

  @override
  Future<void> clearDirtyIfMatches(
    String pubkey,
    NotificationPreferences preferences,
  ) async {
    if (!keepsDirty && dirty[pubkey] == preferences) {
      dirty.remove(pubkey);
    }
  }
}

/// A relay holding the kind-3083 events an account published: ticket
/// publishes and consent-only ones without ticket fields.
class _TicketRelay {
  /// The ticket publishes, oldest first, with sorted lists for comparison.
  final events = <({List<String> active, List<String> revoked})>[];

  /// The lists of the latest ticket publish, in the order they were sent.
  /// A `null` revoked list was left out of the payload.
  DmTicketPublish? lastPublished;

  /// What each ticket publish leaves registered: an omitted revoked list
  /// keeps the previous one, as the push service does.
  final _sent = <DmTicketPublished>[];

  /// Every publish in order: the index in [_sent] of a ticket publish, or
  /// `null` for a consent-only one.
  final _log = <int?>[];

  /// Whether a ticket publish is confirmed; one that is not is not kept.
  bool confirms = true;

  void publish(DmTicketPublish tickets) {
    lastPublished = tickets;
    final revoked =
        tickets.revoked ?? (_sent.isEmpty ? <String>{} : _sent.last.revoked);
    _sent.add((active: tickets.active, revoked: revoked));
    _log.add(_sent.length - 1);
    events.add((
      active: tickets.active.toList()..sort(),
      revoked: revoked.toList()..sort(),
    ));
  }

  /// A consent-only publish: no ticket fields.
  void consent() => _log.add(null);

  ({List<String> active, List<String> revoked}) get latest => events.last;

  /// What a reader sees that reads one page of the newest [window] events
  /// and does not page further: the newest ticket publish among them, `null`
  /// when a full page holds none, or nothing found when the relay holds
  /// fewer events than that.
  DmTicketRead? read({int window = 10}) {
    for (final index in _log.reversed.take(window)) {
      if (index == null) continue;
      final sent = _sent[index];
      return (
        active: {...sent.active},
        latestRevoked: {...sent.revoked},
        revoked: {...sent.revoked},
        revokedAt: {for (final hash in sent.revoked) hash: index},
        found: true,
        activeFound: true,
        revokedFound: true,
      );
    }
    if (_log.length >= window) return null;
    return (
      active: <String>{},
      latestRevoked: <String>{},
      revoked: <String>{},
      revokedAt: <String, int>{},
      found: false,
      activeFound: false,
      revokedFound: false,
    );
  }
}

/// One device's local ticket store, reading [relay] as its published state.
class _TicketDevice {
  _TicketDevice(this.relay, {required this.active, required this.revoked});

  final _TicketRelay relay;
  final Set<String> active;
  final Set<String> revoked;
  bool readable = true;
  bool known = true;
  bool everPublished = false;
  DmTicketDelivery? lastPublished;

  /// How many times the published state was read: each read costs the
  /// signer a decryption.
  int reads = 0;

  /// A published state read earlier, returned instead of the relay's.
  DmTicketRead? staleRead;

  /// Holds a read back until it completes.
  Future<void>? beforeReturningRead;
  Future<void>? beforeReturningLocalState;

  /// Thrown by every read instead of answering.
  Object? readFailure;

  final withheld = <String>{};

  DmTicketRegistrationSnapshot? get knownState {
    if (!known) return null;
    final allowed = {...active};
    final removed = {...revoked};
    final held = {...withheld};
    return (
      active: allowed,
      revoked: removed,
      withheld: held,
      isCurrent: () =>
          known &&
          setEquals(allowed, active) &&
          setEquals(removed, revoked) &&
          setEquals(held, withheld),
    );
  }

  Future<DmTicketRead?> read(String owner) async {
    reads++;
    if (readFailure case final failure?) throw failure;
    if (!readable) return null;
    final snapshot = staleRead ?? relay.read();
    final gate = beforeReturningRead;
    if (gate != null) await gate;
    return snapshot;
  }

  void absorb(Map<String, int> revokedAt) {
    revoked.addAll(revokedAt.keys);
    active.removeAll(revokedAt.keys);
  }
}
