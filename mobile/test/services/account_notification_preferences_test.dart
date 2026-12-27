import 'dart:async';
import 'dart:convert';

import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:hive_ce/hive.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:openvine/blocs/notification_settings/notification_settings_cubit.dart';
import 'package:openvine/models/environment_config.dart';
import 'package:openvine/models/notification_preferences.dart';
import 'package:openvine/services/account_preference_store.dart';
import 'package:openvine/services/auth/nostr_identity.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/notification_preferences_service.dart';
import 'package:openvine/services/notification_service.dart';
import 'package:openvine/services/push_notification_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';

import 'support/fake_account_state.dart';

const _account =
    '1111111111111111111111111111111111111111111111111111111111111111';
const _incoming =
    '2222222222222222222222222222222222222222222222222222222222222222';

class _Box extends Mock implements Box<dynamic> {}

class _PushAuth extends Mock implements AuthService {}

class _PushClient extends Mock implements NostrClient {}

class _PushSigner extends Mock implements NostrSigner {}

class _PushNotifications extends Mock implements NotificationService {}

class _PushEnvironment extends EnvironmentConfig {
  const _PushEnvironment() : super(environment: AppEnvironment.staging);
  @override
  String get pushServicePubkey => '3' * 64;
}

class _HeldNativeProjection extends InMemorySharedPreferencesStore {
  _HeldNativeProjection() : super.empty();

  final entered = Completer<void>();
  final release = Completer<void>();

  @override
  Future<bool> setValue(String type, String key, Object value) async {
    if (key == 'flutter.account_preferences_projection_owner') {
      if (!entered.isCompleted) entered.complete();
      await release.future;
    }
    return super.setValue(type, key, value);
  }
}

class _MemoryPushStore implements NotificationPreferencesStore {
  NotificationPreferences saved = const NotificationPreferences();
  final dirty = <String, NotificationPreferences>{};
  Completer<void>? markDirtyGate;
  bool commitAfterGate = false;
  final markDirtyEntered = Completer<void>();
  @override
  Future<NotificationPreferences> loadPreferences() async => saved;
  @override
  Future<void> savePreferences(NotificationPreferences preferences) async {
    saved = preferences;
  }

  @override
  Future<void> clearPreferences() async {
    saved = const NotificationPreferences();
  }

  @override
  Future<bool> markDirty(
    String pubkey,
    NotificationPreferences preferences,
  ) async {
    if (!commitAfterGate) dirty[pubkey] = preferences;
    if (!markDirtyEntered.isCompleted) markDirtyEntered.complete();
    await markDirtyGate?.future;
    if (commitAfterGate) dirty[pubkey] = preferences;
    return true;
  }

  @override
  Future<NotificationPreferencesDirtyRead> readDirty(String pubkey) async =>
      (preferences: await loadDirty(pubkey), succeeded: true);

  @override
  Future<NotificationPreferences?> loadDirty(String pubkey) async =>
      dirty[pubkey];
  @override
  Future<void> clearDirty(String pubkey) async {
    dirty.remove(pubkey);
  }

  @override
  Future<void> clearDirtyIfMatches(
    String pubkey,
    NotificationPreferences preferences,
  ) async {
    if (dirty[pubkey] == preferences) dirty.remove(pubkey);
  }

  int? publishedSchemaVersion = 1;
  Completer<void>? pendingSchemaVersion;

  @override
  Future<int?> loadPublishedSchemaVersion(String pubkey) async {
    await pendingSchemaVersion?.future;
    return publishedSchemaVersion;
  }

  @override
  Future<void> savePublishedSchemaVersion(String pubkey, int version) async {}
}

/// A device signed in to an account it hasn't read yet, and what it sent to
/// the push service.
class _UnreadDevice {
  _UnreadDevice(SharedPreferences preferences)
    : port = AccountPreferenceStore(preferences) {
    service = NotificationPreferencesService(
      store: queue,
      accountPreferences: port,
      currentPubkey: () => account?.pubkey,
      isProtectedMinor: () => isProtectedMinor,
      publishPreferences: (_, preferences) async {
        ++attempts;
        await pendingSend?.future;
        if (accepts) sent.add(preferences);
        return accepts;
      },
      fetchPublishedPreferences: (_) {
        ++fetches;
        return hasPushService ? _fetch() : null;
      },
    );
  }

  final AccountPreferenceStore port;
  final queue = _MemoryPushStore();
  final sent = <NotificationPreferences>[];
  int attempts = 0;
  late final NotificationPreferencesService service;
  FakeAccountState? account;
  bool accepts = true;
  Completer<void>? pendingSend;
  bool isProtectedMinor = false;

  /// What the account published before it synced its choices. `null` while the
  /// relay does not answer.
  NotificationPreferences? published = const NotificationPreferences();
  bool isDecryptable = true;
  bool hasPushService = true;
  Completer<void>? pendingFetch;
  int fetches = 0;

  void signIn(String pubkey, [Map<String, Object?> known = const {}]) {
    account = FakeAccountState(pubkey, known)..hasReadAccount = false;
    unawaited(port.bind(account!));
  }

  Future<NotificationPreferences?> _fetch() async {
    final answer = published;
    await pendingFetch?.future;
    if (!isDecryptable) throw const FormatException();
    return answer;
  }

  void turnOff(NotificationPreference preference) =>
      unawaited(service.updatePreference(preference, false));
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  group('notification settings mutation intent', () {
    late AccountPreferenceStore port;
    late FakeAccountState account;
    late NotificationPreferencesService service;
    late NotificationSettingsCubit cubit;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      port = AccountPreferenceStore(await SharedPreferences.getInstance());
      account = FakeAccountState(_account);
      await port.bind(account);
      service = NotificationPreferencesService(
        store: _MemoryPushStore(),
        accountPreferences: port,
        currentPubkey: () => account.pubkey,
        publishPreferences: (_, _) async => false,
      );
      cubit = NotificationSettingsCubit(preferencesService: service);
      await cubit.load();
    });

    tearDown(() async {
      await cubit.close();
      service.dispose();
      port.dispose();
      await account.close();
    });

    test('independent toggles survive a held native projection', () async {
      final originalStore = SharedPreferencesStorePlatform.instance;
      addTearDown(() {
        SharedPreferencesStorePlatform.instance = originalStore;
      });
      final native = _HeldNativeProjection();
      addTearDown(() {
        if (!native.release.isCompleted) native.release.complete();
      });
      SharedPreferencesStorePlatform.instance = native;
      final first = cubit.setPreference(
        NotificationPreference.likesEnabled,
        false,
      );
      await native.entered.future;
      expect(account.value('notifications/likesEnabled'), isFalse);
      final second = cubit.setPreference(
        NotificationPreference.commentsEnabled,
        false,
      );
      await pumpEventQueue();
      native.release.complete();
      await Future.wait([first, second]);
      await pumpEventQueue();

      expect(account.value('notifications/likesEnabled'), isFalse);
      expect(account.value('notifications/commentsEnabled'), isFalse);
      expect(cubit.state.preferences.likesEnabled, isFalse);
      expect(cubit.state.preferences.commentsEnabled, isFalse);
    });

    test('a newer toggle wins even while its first write is pending', () async {
      final pendingWrite = Completer<void>();
      account.pendingWrite = pendingWrite;
      final first = cubit.setPreference(
        NotificationPreference.likesEnabled,
        false,
      );
      final second = cubit.setPreference(
        NotificationPreference.likesEnabled,
        true,
      );
      await pumpEventQueue();
      expect(cubit.state.preferences.likesEnabled, isTrue);
      pendingWrite.complete();
      await Future.wait([first, second]);
      await pumpEventQueue();

      expect(account.value('notifications/likesEnabled'), isTrue);
      expect(cubit.state.preferences.likesEnabled, isTrue);
    });

    test(
      'a rejected account write never changes the displayed choice',
      () async {
        final pendingWrite = Completer<void>();
        account.pendingWrite = pendingWrite;
        final mutation = cubit.setPreference(
          NotificationPreference.likesEnabled,
          false,
        );
        final rejected = expectLater(mutation, throwsStateError);
        await pumpEventQueue();
        expect(cubit.state.preferences.likesEnabled, isTrue);
        pendingWrite.completeError(StateError('account storage refused'));
        await rejected;

        expect(cubit.state.preferences.likesEnabled, isTrue);
        expect(account.value('notifications/likesEnabled'), isNull);
      },
    );
  });

  group('account notification preferences', () {
    group('ordered production push delivery', () {
      setUpAll(() {
        registerFallbackValue(Event(_account, 1, [], '', createdAt: 1));
        registerFallbackValue(<String>[]);
        registerFallbackValue(Duration.zero);
      });
      for (final heldStage in ['encryption', 'signing', 'completion']) {
        test('latest remote flags survive reverse $heldStage order', () async {
          SharedPreferences.setMockInitialValues({});
          final port = AccountPreferenceStore(
            await SharedPreferences.getInstance(),
          );
          final account = FakeAccountState(_account, {
            'notifications/mentionsEnabled': false,
          });
          await port.bind(account);
          final store = _MemoryPushStore()..markDirtyGate = Completer<void>();
          final signer = _PushSigner();
          final auth = _PushAuth();
          final client = _PushClient();
          final identity = BunkerNostrIdentity(
            pubkey: _account,
            remoteSigner: signer,
          );
          when(() => auth.currentIdentity).thenReturn(identity);
          final entered = Completer<void>();
          final release = Completer<void>();
          final delivered = <Event>[];
          final done = Completer<void>();
          var encrypted = 0;
          var signed = 0;
          var handedOff = 0;
          var timestamp = 1700000000;
          when(() => signer.nip44Encrypt(any(), any()))
              .thenAnswer((call) async {
                if (encrypted++ == 0 && heldStage == 'encryption') {
                  entered.complete();
                  await release.future;
                }
                return call.positionalArguments[1] as String;
              });
          when(
            () => auth.createAndSignEvent(
              kind: any(named: 'kind'),
              content: any(named: 'content'),
              tags: any(named: 'tags'),
              createdAt: any(named: 'createdAt'),
            ),
          ).thenAnswer((call) async {
            if (signed++ == 0 && heldStage == 'signing') {
              entered.complete();
              await release.future;
            }
            return Event(
              _account,
              call.namedArguments[#kind] as int,
              call.namedArguments[#tags] as List<List<String>>,
              call.namedArguments[#content] as String,
              createdAt:
                  (call.namedArguments[#createdAt] as int?) ?? timestamp++,
            );
          });
          when(
            () => client.publishEventAwaitOk(
              any(),
              targetRelays: any(named: 'targetRelays'),
              timeout: any(named: 'timeout'),
            ),
          ).thenAnswer((call) async {
            final event = call.positionalArguments.first as Event;
            if (handedOff++ == 0 && heldStage == 'completion') {
              entered.complete();
              await release.future;
            }
            delivered.add(event);
            if (delivered.length == 2) done.complete();
            return PublishOutcome(
              eventId: event.id,
              acceptedBy: const ['wss://relay.example'],
              rejectedBy: const {},
              noResponseFrom: const [],
            );
          });
          final push = PushNotificationService(
            authService: auth,
            nostrClient: client,
            notificationService: _PushNotifications(),
            environmentConfig: const _PushEnvironment(),
            getToken: () async => null,
          );
          final service = NotificationPreferencesService(
            store: store,
            currentPubkey: () => _account,
            accountPreferences: port,
            publishPreferences: (_, prefs) => push.updatePreferences(prefs),
          );
          addTearDown(service.dispose);
          final update = service.updatePreferences(
            const NotificationPreferences(
              likesEnabled: false,
              mentionsEnabled: false,
            ),
          );
          await store.markDirtyEntered.future;
          account.receive({'notifications/commentsEnabled': false});
          await pumpEventQueue();
          store.markDirtyGate!.complete();
          await update;
          await entered.future;
          await pumpEventQueue();
          release.complete();
          await done.future;
          await pumpEventQueue();
          final current = await service.loadPreferences();
          expect(jsonDecode(delivered.last.content), {
            'kinds': current.toKindsList(),
            'campaignsEnabled': current.campaignsEnabled,
            'deliveryMode': current.deliveryMode,
          });
          expect(current.likesEnabled, isFalse);
          expect(current.commentsEnabled, isFalse);
          expect(store.dirty, isEmpty);
          expect(account.localWrites, 1);
          service.dispose();
          push.dispose();
          port.dispose();
          await account.close();
        });
      }

      test('a status change cut short by an account switch is dropped without '
          'an error', () async {
        SharedPreferences.setMockInitialValues({});
        final port = AccountPreferenceStore(
          await SharedPreferences.getInstance(),
        );
        final account = FakeAccountState(_account);
        await port.bind(account);
        final store = _MemoryPushStore()..markDirtyGate = Completer<void>();
        final service = NotificationPreferencesService(
          store: store,
          currentPubkey: () => _account,
          accountPreferences: port,
          isProtectedMinor: () => true,
          publishPreferences: (_, _) async => true,
        );
        addTearDown(() async {
          service.dispose();
          port.dispose();
          await account.close();
        });

        final change = service.protectedMinorStatusChanged();
        await store.markDirtyEntered.future;
        final next = FakeAccountState(_account);
        addTearDown(next.close);
        await port.bind(next);
        store.markDirtyGate!.complete();

        await expectLater(change, completes);
      });

      test('a summarized choice reaches the push service', () async {
        SharedPreferences.setMockInitialValues({});
        final port = AccountPreferenceStore(
          await SharedPreferences.getInstance(),
        );
        final account = FakeAccountState(_account);
        await port.bind(account);
        final store = _MemoryPushStore();
        final signer = _PushSigner();
        final auth = _PushAuth();
        final client = _PushClient();
        when(() => auth.currentIdentity).thenReturn(
          BunkerNostrIdentity(pubkey: _account, remoteSigner: signer),
        );
        when(
          () => signer.nip44Encrypt(any(), any()),
        ).thenAnswer((call) async => call.positionalArguments[1] as String);
        when(
          () => auth.createAndSignEvent(
            kind: any(named: 'kind'),
            content: any(named: 'content'),
            tags: any(named: 'tags'),
            createdAt: any(named: 'createdAt'),
          ),
        ).thenAnswer(
          (call) async => Event(
            _account,
            call.namedArguments[#kind] as int,
            call.namedArguments[#tags] as List<List<String>>,
            call.namedArguments[#content] as String,
            createdAt: 1700000000,
          ),
        );
        final delivered = Completer<Event>();
        when(
          () => client.publishEventAwaitOk(
            any(),
            targetRelays: any(named: 'targetRelays'),
            timeout: any(named: 'timeout'),
          ),
        ).thenAnswer((call) async {
          final event = call.positionalArguments.first as Event;
          if (!delivered.isCompleted) delivered.complete(event);
          return PublishOutcome(
            eventId: event.id,
            acceptedBy: const ['wss://relay.example'],
            rejectedBy: const {},
            noResponseFrom: const [],
          );
        });
        final push = PushNotificationService(
          authService: auth,
          nostrClient: client,
          notificationService: _PushNotifications(),
          environmentConfig: const _PushEnvironment(),
          getToken: () async => null,
        );
        final service = NotificationPreferencesService(
          store: store,
          currentPubkey: () => _account,
          accountPreferences: port,
          publishPreferences: (_, prefs) => push.updatePreferences(prefs),
        );
        addTearDown(() async {
          service.dispose();
          push.dispose();
          port.dispose();
          await account.close();
        });

        await service.updatePreference(
          NotificationPreference.summarizedDeliveryEnabled,
          true,
        );
        final event = await delivered.future;

        expect(
          jsonDecode(event.content),
          containsPair('deliveryMode', 'summarized'),
        );
        expect(
          (await service.loadPreferences()).summarizedDeliveryEnabled,
          isTrue,
        );
      });
    });

    group('production dirty store failures', () {
      test(
        'an acknowledged choice cannot overwrite unread newer durable intent',
        () async {
          SharedPreferences.setMockInitialValues({});
          final port = AccountPreferenceStore(
            await SharedPreferences.getInstance(),
          );
          final account = FakeAccountState(_account);
          await port.bind(account);
          addTearDown(port.dispose);
          addTearDown(account.close);
          final box = _Box();
          final persisted = <Object, Object?>{};
          const dirtyKey = 'push_preferences_dirty_$_account';
          var failRead = false;
          when(() => box.get(any())).thenAnswer((call) {
            if (call.positionalArguments.first == dirtyKey && failRead) {
              throw StateError('dirty read unavailable');
            }
            return persisted[call.positionalArguments.first];
          });
          when(() => box.put(any(), any())).thenAnswer((call) async {
            persisted[call.positionalArguments.first as Object] =
                call.positionalArguments[1];
          });
          when(() => box.delete(any())).thenAnswer((call) async {
            persisted.remove(call.positionalArguments.first);
          });
          final store = HiveNotificationPreferencesStore(
            openBox: () async => box,
            openDirtyBox: () async => box,
          );
          const old = NotificationPreferences(commentsEnabled: false);
          const latest = NotificationPreferences(likesEnabled: false);
          final published = <NotificationPreferences>[];
          final service = NotificationPreferencesService(
            store: store,
            accountPreferences: port,
            currentPubkey: () => _account,
            publishPreferences: (_, prefs) async {
              published.add(prefs);
              if (published.length == 1) failRead = true;
              return true;
            },
          );
          addTearDown(service.dispose);
          await service.updatePreferences(old);
          await pumpEventQueue();
          expect(published, [old]);
          expect(await store.markDirty(_account, latest), isTrue);
          expect(
            await service.syncDirtyPreferencesForPubkey(_account),
            NotificationPreferencesSyncOutcome.stillDirty,
          );
          expect(jsonDecode(persisted[dirtyKey]! as String), latest.toJson());
          expect(published, [old]);
          failRead = false;
          expect(
            await service.syncDirtyPreferencesForPubkey(_account),
            NotificationPreferencesSyncOutcome.publishedAndCleared,
          );
          expect(published, [old, latest]);
          expect(await store.loadDirty(_account), isNull);
        },
      );

      for (final sameChoice in [true, false]) {
        test(
          'successful explicit queue coalesces and deduplicates, same choice: '
          '$sameChoice',
          () async {
            SharedPreferences.setMockInitialValues({});
            final port = AccountPreferenceStore(
              await SharedPreferences.getInstance(),
            );
            final account = FakeAccountState(_account);
            await port.bind(account);
            addTearDown(port.dispose);
            addTearDown(account.close);
            final box = _Box();
            final persisted = <Object, Object?>{};
            when(
              () => box.get(any()),
            ).thenAnswer((call) => persisted[call.positionalArguments.first]);
            when(() => box.put(any(), any())).thenAnswer((call) async {
              persisted[call.positionalArguments.first as Object] =
                  call.positionalArguments[1];
            });
            when(() => box.delete(any())).thenAnswer((call) async {
              persisted.remove(call.positionalArguments.first);
            });
            final store = HiveNotificationPreferencesStore(
              openBox: () async => box,
              openDirtyBox: () async => box,
            );
            const old = NotificationPreferences();
            const latest = NotificationPreferences(
              likesEnabled: false,
              commentsEnabled: false,
            );
            await store.markDirty(_account, old);
            final entered = Completer<void>();
            final release = Completer<void>();
            final published = <NotificationPreferences>[];
            final service = NotificationPreferencesService(
              store: store,
              currentPubkey: () => _account,
              accountPreferences: port,
              publishPreferences: (_, prefs) async {
                published.add(prefs);
                if (published.length == 1) {
                  entered.complete();
                  await release.future;
                }
                return true;
              },
            );
            addTearDown(service.dispose);
            final predecessor = service.syncDirtyPreferencesForPubkey(_account);
            await entered.future;
            if (sameChoice) {
              await service.updatePreferences(old);
            } else {
              account.receive({'notifications/commentsEnabled': false});
              await pumpEventQueue();
              account.receive({'notifications/likesEnabled': false});
              await pumpEventQueue();
            }
            release.complete();
            await predecessor;
            await pumpEventQueue();
            expect(published, [old, if (!sameChoice) latest]);
            expect(await store.loadDirty(_account), isNull);
            expect(
              await service.syncDirtyPreferencesForPubkey(_account),
              NotificationPreferencesSyncOutcome.nothingToDrain,
            );
            expect(published, [old, if (!sameChoice) latest]);
          },
        );
      }

      for (final storageFailure in ['put', 'read']) {
        for (final predecessorAccepted in [true, false]) {
          for (final delivery in ['accepted', 'refused', 'thrown']) {
            test('$storageFailure with predecessor $predecessorAccepted and '
                'new delivery $delivery retains the explicit account choice', () async {
              SharedPreferences.setMockInitialValues({});
              final port = AccountPreferenceStore(
                await SharedPreferences.getInstance(),
              );
              final account = FakeAccountState(_account);
              await port.bind(account);
              addTearDown(port.dispose);
              addTearDown(account.close);
              final preferencesBox = _Box();
              final dirtyBox = _Box();
              final persisted = <Object, Object?>{};
              const dirtyKey = 'push_preferences_dirty_$_account';
              var failStorage = false;
              var storageFailed = false;
              when(() => preferencesBox.get(any())).thenReturn(null);
              when(() => dirtyBox.get(any())).thenAnswer((call) {
                final key = call.positionalArguments.first;
                if (key == dirtyKey &&
                    failStorage &&
                    storageFailure == 'read') {
                  storageFailed = true;
                  throw StateError('dirty read refused');
                }
                return persisted[key];
              });
              when(() => dirtyBox.put(any(), any())).thenAnswer((call) async {
                final key = call.positionalArguments[0] as Object;
                if (key == dirtyKey && failStorage && storageFailure == 'put') {
                  storageFailed = true;
                  // Failed Hive backend writes roll back the optimistic cache;
                  // the production store catches this error and leaves P1.
                  throw StateError('dirty put rolled back');
                }
                persisted[key] = call.positionalArguments[1];
              });
              when(() => dirtyBox.delete(any())).thenAnswer((call) async {
                persisted.remove(call.positionalArguments.first);
              });
              final store = HiveNotificationPreferencesStore(
                openBox: () async => preferencesBox,
                openDirtyBox: () async => dirtyBox,
              );
              const old = NotificationPreferences();
              const latest = NotificationPreferences(commentsEnabled: false);
              await store.markDirty(_account, old);
              final entered = Completer<void>();
              final release = Completer<void>();
              final published = <NotificationPreferences>[];
              var latestAttempts = 0;
              final service = NotificationPreferencesService(
                store: store,
                currentPubkey: () => _account,
                accountPreferences: port,
                publishPreferences: (_, prefs) async {
                  published.add(prefs);
                  if (published.length == 1) {
                    entered.complete();
                    await release.future;
                    return predecessorAccepted;
                  }
                  if (prefs == latest && latestAttempts++ == 0) {
                    if (delivery == 'thrown') {
                      throw StateError('publish refused');
                    }
                    return delivery == 'accepted';
                  }
                  return true;
                },
              );
              addTearDown(service.dispose);
              final predecessor = service.syncDirtyPreferencesForPubkey(
                _account,
              );
              await entered.future;
              failStorage = true;
              account.receive({'notifications/commentsEnabled': false});
              await pumpEventQueue();
              release.complete();
              await predecessor;
              await pumpEventQueue();
              expect(storageFailed, isTrue);
              expect(published, [old, latest]);
              expect(await service.loadPreferences(), latest);
              expect(account.localWrites, 0);
              // Recovery uses the existing no-argument retry path. No new
              // account event or explicit preference snapshot is supplied.
              failStorage = false;
              await service.syncDirtyPreferencesForPubkey(_account);
              expect(published.last, latest);
              expect(latestAttempts, delivery == 'accepted' ? 1 : 2);
              expect(await store.loadDirty(_account), isNull);
              final attempts = published.length;
              expect(
                await service.syncDirtyPreferencesForPubkey(_account),
                NotificationPreferencesSyncOutcome.nothingToDrain,
              );
              expect(published, hasLength(attempts));
            });
          }
        }
      }
    });

    group('ordered delivery lifecycle', () {
      for (final failure in ['refused', 'thrown']) {
        test(
          'a $failure delivery retains and retries the latest dirty snapshot',
          () async {
            final store = _MemoryPushStore();
            const old = NotificationPreferences(likesEnabled: false);
            const latest = NotificationPreferences(
              likesEnabled: false,
              commentsEnabled: false,
            );
            store.dirty[_account] = old;
            final entered = Completer<void>();
            final release = Completer<void>();
            final published = <NotificationPreferences>[];
            final service = NotificationPreferencesService(
              store: store,
              currentPubkey: () => _account,
              publishPreferences: (_, prefs) async {
                published.add(prefs);
                if (published.length == 1) {
                  entered.complete();
                  await release.future;
                  if (failure == 'thrown') {
                    throw StateError('publication failed');
                  }
                  return false;
                }
                return true;
              },
            );
            addTearDown(service.dispose);
            final first = service.syncDirtyPreferencesForPubkey(_account);
            final failureObserved = failure == 'thrown'
                ? expectLater(first, throwsStateError)
                : null;
            await entered.future;
            store.dirty[_account] = latest;
            final retry = service.syncDirtyPreferencesForPubkey(_account);
            await pumpEventQueue();
            expect(published, [old]);
            release.complete();
            if (failureObserved != null) {
              await failureObserved;
            } else {
              expect(
                await first,
                NotificationPreferencesSyncOutcome.stillDirty,
              );
            }
            expect(
              await retry,
              NotificationPreferencesSyncOutcome.publishedAndCleared,
            );
            expect(published, [old, latest]);
            expect(store.dirty, isEmpty);
            expect(
              await service.syncDirtyPreferencesForPubkey(_account),
              NotificationPreferencesSyncOutcome.nothingToDrain,
            );
            expect(published, [old, latest]);
          },
        );
      }
      for (final ending in ['switch', 'dispose']) {
        test(
          '$ending cancels queued delivery without blocking another owner',
          () async {
            final store = _MemoryPushStore();
            store.dirty[_account] = const NotificationPreferences(
              likesEnabled: false,
            );
            store.dirty[_incoming] = const NotificationPreferences(
              commentsEnabled: false,
            );
            var owner = _account;
            final entered = Completer<void>();
            final release = Completer<void>();
            final published = <String>[];
            final service = NotificationPreferencesService(
              store: store,
              currentPubkey: () => owner,
              publishPreferences: (pubkey, _) async {
                published.add(pubkey);
                if (pubkey == _account) {
                  entered.complete();
                  await release.future;
                }
                return true;
              },
            );
            addTearDown(service.dispose);
            final first = service.syncDirtyPreferencesForPubkey(_account);
            await entered.future;
            final queued = service.syncDirtyPreferencesForPubkey(_account);
            if (ending == 'switch') {
              owner = _incoming;
              expect(
                await service.syncDirtyPreferencesForPubkey(_incoming),
                NotificationPreferencesSyncOutcome.publishedAndCleared,
              );
            } else {
              service.dispose();
            }
            release.complete();
            expect(await first, NotificationPreferencesSyncOutcome.stillDirty);
            expect(await queued, NotificationPreferencesSyncOutcome.stillDirty);
            expect(published, [_account, if (ending == 'switch') _incoming]);
            expect(store.dirty[_account], isNotNull);
            expect(store.dirty.containsKey(_incoming), ending == 'dispose');
          },
        );
      }
    });

    for (final mode in [
      'held initial load',
      'cached migration',
      'unawaited reload',
    ]) {
      test(
        '$mode reads the incoming account without async cancellation errors',
        () async {
          SharedPreferences.setMockInitialValues({
            'current_user_pubkey_hex': _account,
          });
          final port = AccountPreferenceStore(
            await SharedPreferences.getInstance(),
          );
          final outgoing = FakeAccountState(_account);
          final incoming = FakeAccountState(_incoming);
          await incoming.setValue('notifications/commentsEnabled', false);
          await port.bind(outgoing);
          final box = _Box();
          when(() => box.get(any())).thenReturn(
            jsonEncode(
              const NotificationPreferences(likesEnabled: false).toJson(),
            ),
          );
          when(() => box.put(any(), any())).thenAnswer((_) async {});
          when(() => box.delete(any())).thenAnswer((_) async {});
          final opened = Completer<void>();
          final release = Completer<Box<dynamic>>();
          var owner = _account;
          final service = NotificationPreferencesService(
            store: HiveNotificationPreferencesStore(
              openBox: () {
                if (!opened.isCompleted) opened.complete();
                return release.future;
              },
              openDirtyBox: () async => box,
            ),
            currentPubkey: () => owner,
            publishPreferences: (_, _) async => true,
            accountPreferences: port,
          );
          late NotificationSettingsCubit cubit;
          final errors = <Object>[];
          await runZonedGuarded(() async {
            cubit = NotificationSettingsCubit(preferencesService: service);
            if (mode == 'cached migration') {
              release.complete(box);
              await cubit.load();
            }
            Future<void>? load;
            if (mode == 'unawaited reload') {
              outgoing.receive({'notifications/likesEnabled': false});
              await opened.future;
            } else {
              load = cubit.load().catchError(errors.add);
              if (mode != 'cached migration') await opened.future;
            }
            owner = _incoming;
            await port.bind(incoming);
            if (!release.isCompleted) release.complete(box);
            await load;
            await pumpEventQueue();
          }, (error, _) => errors.add(error));
          expect(errors, isEmpty);
          expect(cubit.state.preferences.commentsEnabled, isFalse);
          expect(cubit.state.preferences.likesEnabled, isTrue);
          expect(incoming.values, {'notifications/commentsEnabled': false});
          await cubit.close();
          service.dispose();
          port.dispose();
          await outgoing.close();
          await incoming.close();
        },
      );
    }
    test(
      'remote flags refresh settings and push registration without echo; reset persists null',
      () async {
        SharedPreferences.setMockInitialValues({});
        final preferences = await SharedPreferences.getInstance();
        final port = AccountPreferenceStore(preferences);
        final repository = FakeAccountState(_account);
        await port.bind(repository);
        final push = _MemoryPushStore();
        final registrations = <NotificationPreferences>[];
        final service = NotificationPreferencesService(
          store: push,
          currentPubkey: () => _account,
          accountPreferences: port,
          publishPreferences: (_, preferences) async {
            registrations.add(preferences);
            return true;
          },
        );
        final cubit = NotificationSettingsCubit(preferencesService: service);
        await cubit.load();
        repository.receive({
          'notifications/likesEnabled': false,
          'notifications/campaignsEnabled': true,
          'notifications/directMessagesEnabled': true,
        });
        await pumpEventQueue();
        expect(cubit.state.preferences.likesEnabled, isFalse);
        expect(cubit.state.preferences.campaignsEnabled, isTrue);
        expect(registrations.last.likesEnabled, isFalse);
        expect(registrations.last.directMessagesEnabled, isTrue);
        expect(repository.localWrites, 0);
        await cubit.resetToDefaults();
        expect(repository.value('notifications/likesEnabled'), isNull);
        expect(repository.contains('notifications/likesEnabled'), isTrue);
        expect(cubit.state.preferences, const NotificationPreferences());
        expect(
          Map.fromEntries(
            repository.values.entries.where(
              (entry) => entry.key.startsWith('notifications/'),
            ),
          ),
          {
            for (final preference in NotificationPreference.values)
              'notifications/${preference.name}': null,
          },
        );
        expect(registrations.last.directMessagesEnabled, isFalse);
        await cubit.close();
        service.dispose();
        port.dispose();
        await repository.close();
      },
    );

    test(
      'local choices persist only changed fields and complete while push network is offline',
      () async {
        SharedPreferences.setMockInitialValues({});
        final port = AccountPreferenceStore(
          await SharedPreferences.getInstance(),
        );
        final repository = FakeAccountState(_account);
        await port.bind(repository);
        final network = Completer<bool>();
        final service = NotificationPreferencesService(
          store: _MemoryPushStore(),
          currentPubkey: () => _account,
          accountPreferences: port,
          publishPreferences: (_, _) => network.future,
        );
        await service.updatePreferences(
          const NotificationPreferences(likesEnabled: false),
        );
        expect(
          Map.fromEntries(
            repository.values.entries.where(
              (e) => e.key.startsWith('notifications/'),
            ),
          ),
          {'notifications/likesEnabled': false},
        );
        network.complete(false);
        await pumpEventQueue();
        service.dispose();
        port.dispose();
        await repository.close();
      },
    );
    for (final reset in [false, true]) {
      test(
        'remote flags during held local ${reset ? 'reset' : 'update'} converge',
        () async {
          SharedPreferences.setMockInitialValues({});
          final port = AccountPreferenceStore(
            await SharedPreferences.getInstance(),
          );
          final repository = FakeAccountState(_account, {
            if (reset) 'notifications/likesEnabled': false,
          });
          await port.bind(repository);
          final push = _MemoryPushStore()..markDirtyGate = Completer<void>();
          final registrations = <NotificationPreferences>[];
          final service = NotificationPreferencesService(
            store: push,
            currentPubkey: () => _account,
            accountPreferences: port,
            publishPreferences: (_, preferences) async {
              registrations.add(preferences);
              return true;
            },
          );
          final update = reset
              ? service.resetToDefaults()
              : service.updatePreferences(
                  const NotificationPreferences(likesEnabled: false),
                );
          await push.markDirtyEntered.future;
          await pumpEventQueue();
          repository.receive({'notifications/commentsEnabled': false});
          await pumpEventQueue();
          final writes = repository.localWrites;
          push.markDirtyGate!.complete();
          await update;
          await pumpEventQueue();
          final current = await service.loadPreferences();
          expect(current.commentsEnabled, isFalse);
          expect(current.likesEnabled, reset);
          expect(registrations.last, current);
          expect(
            repository.localWrites,
            writes,
            reason: 'remote refresh never echoes',
          );
          expect(push.dirty, isEmpty);
          service.dispose();
          port.dispose();
          await repository.close();
        },
      );
    }

    for (final mode in ['switch', 'dispose', 'retry', 'later edit']) {
      test(
        'queued remote refresh respects $mode after a held local write',
        () async {
          SharedPreferences.setMockInitialValues({});
          final port = AccountPreferenceStore(
            await SharedPreferences.getInstance(),
          );
          final outgoing = FakeAccountState(_account);
          final incoming = FakeAccountState(_incoming, {
            'notifications/followsEnabled': false,
          });
          await port.bind(outgoing);
          final push = _MemoryPushStore()
            ..markDirtyGate = Completer<void>()
            ..commitAfterGate = mode == 'later edit';
          final dirtyGate = push.markDirtyGate!;
          final registrations = <(String, NotificationPreferences)>[];
          var owner = _account;
          var accepts = mode != 'retry';
          final service = NotificationPreferencesService(
            store: push,
            currentPubkey: () => owner,
            accountPreferences: port,
            publishPreferences: (owner, preferences) async {
              registrations.add((owner, preferences));
              return accepts;
            },
          );
          final update = service.updatePreferences(
            const NotificationPreferences(likesEnabled: false),
          );
          await push.markDirtyEntered.future;
          outgoing.receive({'notifications/commentsEnabled': false});
          await pumpEventQueue();
          Future<void>? later;
          if (mode == 'later edit') {
            push.markDirtyGate = null;
            later = service.updatePreferences(
              const NotificationPreferences(commentsEnabled: false),
            );
            await pumpEventQueue();
          } else if (mode == 'switch') {
            owner = _incoming;
            await port.bind(incoming);
          } else if (mode == 'dispose') {
            service.dispose();
          }
          dirtyGate.complete();
          await update;
          await later;
          await pumpEventQueue();
          if (mode == 'dispose') {
            expect(registrations, isEmpty);
          } else {
            final current = await service.loadPreferences();
            expect(registrations.last, (owner, current));
            if (mode == 'switch') {
              expect(
                registrations.every((entry) => entry.$1 == _incoming),
                isTrue,
              );
              expect(incoming.localWrites, 0);
            } else if (mode == 'retry') {
              expect(push.dirty[_account], current);
              accepts = true;
              await service.syncDirtyPreferencesForPubkey(_account);
              expect(push.dirty, isEmpty);
              expect(registrations.last.$2, current);
            } else {
              expect(current.likesEnabled, isTrue);
              expect(current.commentsEnabled, isFalse);
            }
          }
          service.dispose();
          port.dispose();
          await outgoing.close();
          await incoming.close();
        },
      );
    }

    test('unrelated preference arrival does not cancel a pending push registration', () async {
      SharedPreferences.setMockInitialValues({});
      final port = AccountPreferenceStore(
        await SharedPreferences.getInstance(),
      );
      final repository = FakeAccountState(_account);
      await port.bind(repository);
      final push = _MemoryPushStore()..markDirtyGate = Completer<void>();
      final registrations = <NotificationPreferences>[];
      final service = NotificationPreferencesService(
        store: push,
        currentPubkey: () => _account,
        accountPreferences: port,
        publishPreferences: (_, preferences) async {
          registrations.add(preferences);
          return true;
        },
      );
      repository.receive({'notifications/likesEnabled': false});
      await pumpEventQueue();
      repository.receive({'content_language': 'es'});
      await pumpEventQueue();
      push.markDirtyGate!.complete();
      await pumpEventQueue();
      expect(registrations.single.likesEnabled, isFalse);
      service.dispose();
      port.dispose();
      await repository.close();
    });
  });

  group('before the account is read', () {
    const likesOff = NotificationPreferences(likesEnabled: false);
    const repostsOff = NotificationPreferences(repostsEnabled: false);
    const storedLikesOff = {'notifications/likesEnabled': false};
    late SharedPreferences preferences;

    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      preferences = await SharedPreferences.getInstance();
    });

    void run(void Function(FakeAsync clock, _UnreadDevice device) body) =>
        fakeAsync((clock) {
          final device = _UnreadDevice(preferences)..signIn(_account);
          clock.flushMicrotasks();
          body(clock, device);
          device.service.dispose();
          device.port.dispose();
          clock.flushMicrotasks();
          expect(clock.pendingTimers, isEmpty);
        });

    NotificationPreferencesSyncOutcome? drain(
      FakeAsync clock,
      _UnreadDevice device,
    ) {
      NotificationPreferencesSyncOutcome? outcome;
      unawaited(
        device.service
            .syncDirtyPreferencesForPubkey(_account)
            .then((it) => outcome = it),
      );
      clock.flushMicrotasks();
      return outcome;
    }

    test('the device queues and sends nothing by itself', () {
      run((clock, device) {
        unawaited(device.service.markDirtyIfSchemaOutdated(_account));
        clock.flushMicrotasks();
        expect(device.queue.dirty, isEmpty);
        expect(
          drain(clock, device),
          equals(NotificationPreferencesSyncOutcome.awaitingAccount),
        );
        clock.elapse(const Duration(minutes: 1));
        expect(device.sent, isEmpty);
      });
    });

    test('the read sends the choices it found', () {
      run((clock, device) {
        device.account!.answer(storedLikesOff);
        clock.flushMicrotasks();
        expect(device.sent, equals([likesOff]));
      });
    });

    test('choices left over from an earlier session wait for the read', () {
      run((clock, device) {
        device.queue.dirty[_account] = repostsOff;
        expect(
          drain(clock, device),
          equals(NotificationPreferencesSyncOutcome.awaitingAccount),
        );
        clock.elapse(const Duration(minutes: 1));
        expect(device.sent, isEmpty);

        device.account!.answer(storedLikesOff);
        clock.flushMicrotasks();
        expect(device.sent, equals([likesOff]));
        expect(device.queue.dirty, isEmpty);
      });
    });

    test('a changed setting waits for the other choices of the account', () {
      run((clock, device) {
        device.turnOff(NotificationPreference.repostsEnabled);
        clock.elapse(const Duration(milliseconds: 4999));
        expect(device.sent, isEmpty);

        device.account!.answer(storedLikesOff);
        clock.elapse(const Duration(minutes: 1));
        expect(
          device.sent,
          equals([likesOff.copyWith(repostsEnabled: false)]),
        );
      });
    });

    test('a changed setting is sent after five seconds without them', () {
      run((clock, device) {
        device.turnOff(NotificationPreference.repostsEnabled);
        clock.elapse(const Duration(milliseconds: 4999));
        expect(device.sent, isEmpty);
        clock.elapse(const Duration(milliseconds: 1));
        expect(device.sent, equals([repostsOff]));

        device.turnOff(NotificationPreference.commentsEnabled);
        clock.flushMicrotasks();
        expect(
          device.sent.last,
          equals(repostsOff.copyWith(commentsEnabled: false)),
        );

        device.account!.answer(storedLikesOff);
        clock.flushMicrotasks();
        expect(
          device.sent.last,
          equals(
            repostsOff.copyWith(commentsEnabled: false, likesEnabled: false),
          ),
        );
        expect(device.sent, hasLength(3));
      });
    });

    test('a change that failed to send without them goes out after a read that '
        'finds nothing new', () {
      run((clock, device) {
        device
          ..accepts = false
          ..turnOff(NotificationPreference.repostsEnabled);
        clock.elapse(NotificationPreferencesService.accountReadGrace);
        expect(device.queue.dirty, equals({_account: repostsOff}));

        device
          ..accepts = true
          ..account!.answer();
        clock.flushMicrotasks();
        expect(device.sent, equals([repostsOff]));
        expect(device.queue.dirty, isEmpty);
      });
    });

    test('a change that failed to send after the read goes out once the relay '
        'answers again', () {
      run((clock, device) {
        device.account!.answer(storedLikesOff);
        clock.flushMicrotasks();
        device
          ..accepts = false
          ..turnOff(NotificationPreference.repostsEnabled);
        clock.flushMicrotasks();
        expect(device.sent, equals([likesOff]));
        expect(device.attempts, equals(2));

        // Reads that no relay answers announce the account as well.
        for (var unanswered = 0; unanswered < 3; unanswered++) {
          device.account!.receive({});
          clock.flushMicrotasks();
        }
        expect(device.attempts, equals(2));

        device
          ..accepts = true
          ..account!.answer();
        clock.flushMicrotasks();
        expect(
          device.sent,
          equals([likesOff, likesOff.copyWith(repostsEnabled: false)]),
        );
      });
    });

    test('a change that keeps failing is not sent with every answer', () {
      run((clock, device) {
        device.account!.answer(storedLikesOff);
        clock.flushMicrotasks();
        device
          ..accepts = false
          ..turnOff(NotificationPreference.repostsEnabled);
        clock.flushMicrotasks();
        expect(device.attempts, equals(2));

        for (var answers = 0; answers < 5; answers++) {
          device.account!.answer();
          clock.flushMicrotasks();
        }
        expect(device.attempts, equals(3));

        // A new change is a new reason to try.
        device.turnOff(NotificationPreference.commentsEnabled);
        clock.flushMicrotasks();
        device.account!.answer();
        clock.flushMicrotasks();
        expect(device.attempts, equals(5));
      });
    });

    test('a change that went out in the meantime is not sent again', () {
      run((clock, device) {
        device.account!.answer(storedLikesOff);
        clock.flushMicrotasks();
        device
          ..accepts = false
          ..turnOff(NotificationPreference.repostsEnabled);
        clock.flushMicrotasks();

        device.accepts = true;
        unawaited(device.service.syncDirtyPreferencesForPubkey(_account));
        clock.flushMicrotasks();
        expect(device.sent, hasLength(2));

        device.account!.answer();
        clock.flushMicrotasks();
        expect(device.sent, hasLength(2));
      });
    });

    test('a second change does not make the first one wait longer', () {
      run((clock, device) {
        device.turnOff(NotificationPreference.repostsEnabled);
        clock.elapse(const Duration(seconds: 4));
        device.turnOff(NotificationPreference.commentsEnabled);
        clock.elapse(const Duration(seconds: 1));
        expect(
          device.sent,
          equals([repostsOff.copyWith(commentsEnabled: false)]),
        );
      });
    });

    test('a change waiting for one account sends nothing for the next', () {
      run((clock, device) {
        device.turnOff(NotificationPreference.repostsEnabled);
        clock.elapse(const Duration(seconds: 2));
        device.signIn(_incoming);
        clock.elapse(const Duration(seconds: 1));
        device.turnOff(NotificationPreference.commentsEnabled);
        clock.elapse(const Duration(milliseconds: 4999));
        expect(device.sent, isEmpty);

        clock.elapse(const Duration(milliseconds: 1));
        expect(
          device.sent,
          equals([const NotificationPreferences(commentsEnabled: false)]),
        );
      });
    });

    test(
      'a failed send is repeated once a new session has read the account',
      () async {
        final device = _UnreadDevice(preferences)
          ..accepts = false
          ..signIn(_account);
        addTearDown(device.port.dispose);
        addTearDown(device.service.dispose);
        await pumpEventQueue();
        device.account!.answer(storedLikesOff);
        await pumpEventQueue();
        expect(device.queue.dirty, equals({_account: likesOff}));

        device
          ..accepts = true
          ..signIn(_account, storedLikesOff);
        await pumpEventQueue();
        expect(
          await device.service.syncDirtyPreferencesForPubkey(_account),
          equals(NotificationPreferencesSyncOutcome.awaitingAccount),
        );
        expect(device.sent, isEmpty);

        device.account!.answer(storedLikesOff);
        await pumpEventQueue();
        expect(device.sent, equals([likesOff]));
      },
    );

    test('a rebuilt session does not make a change wait longer', () {
      run((clock, device) {
        device.turnOff(NotificationPreference.repostsEnabled);
        clock.elapse(const Duration(seconds: 3));
        device.signIn(_account, {'notifications/repostsEnabled': false});
        clock.elapse(const Duration(milliseconds: 1999));
        expect(device.sent, isEmpty);
        clock.elapse(const Duration(milliseconds: 1));
        expect(device.sent, equals([repostsOff]));
      });
    });

    test('choices of the previous account are not sent for the next one', () {
      run((clock, device) {
        final previous = device.account!..answer(storedLikesOff);
        clock.flushMicrotasks();
        expect(device.sent, equals([likesOff]));

        // Signed in to the next account, whose choices are not bound yet.
        device.account = FakeAccountState(_incoming);
        previous.receive({'notifications/repostsEnabled': false});
        clock.elapse(const Duration(minutes: 1));
        expect(device.sent, equals([likesOff]));
      });
    });

    test('an expired wait cannot send the previous account choices '
        'for a new login', () {
      run((clock, device) {
        final previous = device.account!;
        device.turnOff(NotificationPreference.repostsEnabled);
        clock.elapse(NotificationPreferencesService.accountReadGrace);
        expect(device.sent, equals([repostsOff]));

        device.account = FakeAccountState(_incoming);
        previous.receive(storedLikesOff);
        clock.flushMicrotasks();
        expect(device.sent, equals([repostsOff]));
        expect(device.queue.dirty, isEmpty);
      });
    });

    group('and belongs to a protected minor', () {
      final summarized = const NotificationPreferences().copyWith(
        summarizedDeliveryEnabled: true,
      );
      final likesOffSummarized = likesOff.copyWith(
        summarizedDeliveryEnabled: true,
      );

      void changeStatus(
        FakeAsync clock,
        _UnreadDevice device, {
        required bool isProtectedMinor,
      }) {
        device.isProtectedMinor = isProtectedMinor;
        unawaited(device.service.protectedMinorStatusChanged());
        clock.flushMicrotasks();
      }

      test('summarized delivery goes out after five seconds without the other '
          'choices', () {
        run((clock, device) {
          changeStatus(clock, device, isProtectedMinor: true);
          clock.elapse(const Duration(milliseconds: 4999));
          expect(device.sent, isEmpty);
          clock.elapse(const Duration(milliseconds: 1));
          expect(device.sent, equals([summarized]));

          device.account!.answer(storedLikesOff);
          clock.flushMicrotasks();
          expect(device.sent, equals([summarized, likesOffSummarized]));
        });
      });

      test('a read within five seconds sends it once, with the other '
          'choices', () {
        run((clock, device) {
          changeStatus(clock, device, isProtectedMinor: true);
          clock.elapse(const Duration(milliseconds: 4999));
          device.account!.answer(storedLikesOff);
          clock.elapse(const Duration(minutes: 1));
          expect(device.sent, equals([likesOffSummarized]));
        });
      });

      test('a status known at launch waits no longer', () {
        run((clock, device) {
          device.isProtectedMinor = true;
          unawaited(device.service.markDirtyIfSchemaOutdated(_account));
          clock.elapse(NotificationPreferencesService.accountReadGrace);
          expect(device.sent, equals([summarized]));
        });
      });

      test('older choices that cannot be decrypted do not hold it back', () {
        run((clock, device) {
          device
            ..isDecryptable = false
            ..account!.answer();
          clock.flushMicrotasks();
          changeStatus(clock, device, isProtectedMinor: true);
          clock.elapse(NotificationPreferencesService.accountReadGrace);
          expect(device.sent, equals([summarized]));
          expect(device.fetches, equals(1));
        });
      });

      test('a setting changed meanwhile lets such a signer try again', () {
        run((clock, device) {
          device
            ..published = likesOff
            ..isDecryptable = false
            ..account!.answer();
          clock.flushMicrotasks();
          changeStatus(clock, device, isProtectedMinor: true);
          clock.elapse(const Duration(seconds: 1));
          expect(device.fetches, equals(1));

          device
            ..isDecryptable = true
            ..turnOff(NotificationPreference.repostsEnabled);
          clock.flushMicrotasks();
          expect(
            device.sent,
            equals([likesOffSummarized.copyWith(repostsEnabled: false)]),
          );
        });
      });

      test('a rebuilt session sends it although no choice changed', () {
        run((clock, device) {
          device.account!.answer(storedLikesOff);
          clock.flushMicrotasks();
          expect(device.sent, equals([likesOff]));

          device.signIn(_account, storedLikesOff);
          clock.flushMicrotasks();
          changeStatus(clock, device, isProtectedMinor: true);
          clock.elapse(NotificationPreferencesService.accountReadGrace);
          expect(device.sent, equals([likesOff, likesOffSummarized]));
        });
      });

      test('nothing goes out while the last send was summarized already', () {
        run((clock, device) {
          device
            ..queue.publishedSchemaVersion = -1
            ..isProtectedMinor = true;
          unawaited(device.service.markDirtyIfSchemaOutdated(_account));
          clock.elapse(const Duration(minutes: 1));
          expect(device.sent, isEmpty);
        });
      });

      test('a removed status waits for the read', () {
        run((clock, device) {
          device.queue.publishedSchemaVersion =
              -NotificationPreferencesService.publishedKindsSchemaVersion;
          changeStatus(clock, device, isProtectedMinor: false);
          clock.elapse(const Duration(minutes: 1));
          expect(device.sent, isEmpty);

          device.account!.answer(storedLikesOff);
          clock.flushMicrotasks();
          expect(device.sent, equals([likesOff]));
        });
      });

      test('a status removed within five seconds sends nothing', () {
        run((clock, device) {
          changeStatus(clock, device, isProtectedMinor: true);
          clock.elapse(const Duration(seconds: 2));
          changeStatus(clock, device, isProtectedMinor: false);
          clock.elapse(const Duration(minutes: 1));
          expect(device.sent, isEmpty);
        });
      });

      test('a status removed after five seconds waits for the read', () {
        run((clock, device) {
          changeStatus(clock, device, isProtectedMinor: true);
          clock.elapse(NotificationPreferencesService.accountReadGrace);
          expect(device.sent, equals([summarized]));

          device.queue.publishedSchemaVersion =
              -NotificationPreferencesService.publishedKindsSchemaVersion;
          changeStatus(clock, device, isProtectedMinor: false);
          clock.elapse(const Duration(minutes: 1));
          expect(device.sent, equals([summarized]));

          device.account!.answer(storedLikesOff);
          clock.flushMicrotasks();
          expect(device.sent, equals([summarized, likesOff]));
        });
      });

      test('a status removed after a failed send waits for the read', () {
        run((clock, device) {
          device.accepts = false;
          changeStatus(clock, device, isProtectedMinor: true);
          clock.elapse(NotificationPreferencesService.accountReadGrace);
          expect(device.attempts, equals(1));

          device.accepts = true;
          changeStatus(clock, device, isProtectedMinor: false);
          clock.elapse(const Duration(minutes: 1));
          expect(device.sent, isEmpty);
        });
      });

      test('a send that is queued when the status is removed waits for the '
          'read', () {
        run((clock, device) {
          final failing = device.pendingSend = Completer<void>();
          device.accepts = false;
          changeStatus(clock, device, isProtectedMinor: true);
          clock.elapse(NotificationPreferencesService.accountReadGrace);
          expect(device.attempts, equals(1));
          drain(clock, device);
          device.isProtectedMinor = false;
          failing.complete();
          clock.flushMicrotasks();
          expect(device.attempts, equals(1));

          device
            ..accepts = true
            ..account!.answer();
          clock.flushMicrotasks();
          expect(device.sent, equals([const NotificationPreferences()]));
        });
      });

      test('a status that comes back waits five seconds again', () {
        run((clock, device) {
          changeStatus(clock, device, isProtectedMinor: true);
          clock.elapse(const Duration(seconds: 2));
          changeStatus(clock, device, isProtectedMinor: false);
          clock.elapse(const Duration(seconds: 8));
          changeStatus(clock, device, isProtectedMinor: true);
          clock.elapse(const Duration(milliseconds: 4999));
          expect(device.sent, isEmpty);
          clock.elapse(const Duration(milliseconds: 1));
          expect(device.sent, equals([summarized]));
        });
      });

      test('a setting changed afterwards goes out although the status was '
          'removed while it was queued', () {
        run((clock, device) {
          changeStatus(clock, device, isProtectedMinor: true);
          final slow = device.pendingSend = Completer<void>();
          clock.elapse(NotificationPreferencesService.accountReadGrace);
          device.turnOff(NotificationPreference.repostsEnabled);
          clock.flushMicrotasks();
          expect(device.attempts, equals(1));

          device.isProtectedMinor = false;
          slow.complete();
          clock.elapse(NotificationPreferencesService.accountReadGrace);
          expect(device.sent, equals([summarized, repostsOff]));
        });
      });

      test('a setting changed afterwards goes out although its send failed '
          'before the status was removed', () {
        run((clock, device) {
          changeStatus(clock, device, isProtectedMinor: true);
          clock.elapse(NotificationPreferencesService.accountReadGrace);
          device
            ..accepts = false
            ..turnOff(NotificationPreference.repostsEnabled);
          clock.flushMicrotasks();
          expect(device.attempts, equals(2));

          device.accepts = true;
          changeStatus(clock, device, isProtectedMinor: false);
          clock.elapse(NotificationPreferencesService.accountReadGrace);
          expect(device.sent, equals([summarized, repostsOff]));
        });
      });

      test('a setting changed before the account is bound goes out as '
          'well', () {
        fakeAsync((clock) {
          final device = _UnreadDevice(preferences)
            ..account = FakeAccountState(_account);
          changeStatus(clock, device, isProtectedMinor: true);
          final slow = device.pendingSend = Completer<void>();
          clock.elapse(NotificationPreferencesService.accountReadGrace);
          expect(device.attempts, equals(1));
          device.turnOff(NotificationPreference.repostsEnabled);
          clock.flushMicrotasks();

          device.isProtectedMinor = false;
          slow.complete();
          clock.elapse(NotificationPreferencesService.accountReadGrace);
          expect(device.sent, equals([summarized, repostsOff]));
          device.service.dispose();
          device.port.dispose();
        });
      });

      test('a setting changed once the status is removed waits for the '
          'read', () {
        run((clock, device) {
          changeStatus(clock, device, isProtectedMinor: true);
          clock.elapse(NotificationPreferencesService.accountReadGrace);
          changeStatus(clock, device, isProtectedMinor: false);
          device.turnOff(NotificationPreference.repostsEnabled);
          clock.elapse(const Duration(milliseconds: 4999));
          expect(device.sent, equals([summarized]));
          clock.elapse(const Duration(milliseconds: 1));
          expect(device.sent, equals([summarized, repostsOff]));
        });
      });

      test('a status that arrives after launch waits five seconds from '
          'then', () {
        run((clock, device) {
          unawaited(device.service.markDirtyIfSchemaOutdated(_account));
          clock.elapse(const Duration(seconds: 3));
          changeStatus(clock, device, isProtectedMinor: true);
          clock.elapse(const Duration(milliseconds: 4999));
          expect(device.sent, isEmpty);
          clock.elapse(const Duration(milliseconds: 1));
          expect(device.sent, equals([summarized]));
        });
      });

      test('a setting changed on another account does not send for the one '
          'that waited', () {
        run((clock, device) {
          changeStatus(clock, device, isProtectedMinor: true);
          clock.elapse(const Duration(seconds: 1));
          device
            ..isProtectedMinor = false
            ..signIn(_incoming);
          clock.flushMicrotasks();
          device
            ..account!.answer(storedLikesOff)
            ..turnOff(NotificationPreference.repostsEnabled);
          clock.flushMicrotasks();
          expect(device.sent, hasLength(1));

          device.signIn(_account);
          clock.elapse(NotificationPreferencesService.accountReadGrace);
          expect(device.sent, hasLength(1));
        });
      });

      test('a queued send that was held back goes out after a read that finds '
          'nothing new', () {
        run((clock, device) {
          changeStatus(clock, device, isProtectedMinor: true);
          final slow = device.pendingSend = Completer<void>();
          clock.elapse(NotificationPreferencesService.accountReadGrace);
          unawaited(device.service.syncDirtyPreferencesForPubkey(_account));
          clock.flushMicrotasks();
          device.isProtectedMinor = false;
          slow.complete();
          clock.flushMicrotasks();
          expect(device.sent, equals([summarized]));

          device.account!.answer();
          clock.flushMicrotasks();
          expect(
            device.sent,
            equals([summarized, const NotificationPreferences()]),
          );
        });
      });

      test('a second change after the read keeps the wait of the first one '
          'for a rebuilt session', () {
        run((clock, device) {
          device
            ..accepts = false
            ..turnOff(NotificationPreference.repostsEnabled);
          clock.elapse(const Duration(seconds: 1));
          device.account!.answer();
          clock.flushMicrotasks();
          device.turnOff(NotificationPreference.commentsEnabled);
          clock.flushMicrotasks();
          expect(device.sent, isEmpty);

          device
            ..accepts = true
            ..signIn(_account, {
              'notifications/repostsEnabled': false,
              'notifications/commentsEnabled': false,
            });
          unawaited(device.service.syncDirtyPreferencesForPubkey(_account));
          clock.elapse(const Duration(milliseconds: 3999));
          expect(device.sent, isEmpty);
          clock.elapse(const Duration(milliseconds: 1));
          expect(
            device.sent,
            equals([repostsOff.copyWith(commentsEnabled: false)]),
          );
        });
      });

      test('repeated checks do not make it wait longer', () {
        run((clock, device) {
          device.isProtectedMinor = true;
          for (var second = 0; second < 5; second++) {
            unawaited(device.service.markDirtyIfSchemaOutdated(_account));
            clock.elapse(const Duration(seconds: 1));
          }
          expect(device.sent, equals([summarized]));
        });
      });

      test('a rebuilt session sends it when the read answers during the '
          'check', () {
        run((clock, device) {
          device.account!.answer(storedLikesOff);
          clock.flushMicrotasks();
          device.signIn(_account, storedLikesOff);
          clock.flushMicrotasks();
          expect(device.sent, equals([likesOff]));

          final check = device.queue.pendingSchemaVersion = Completer<void>();
          changeStatus(clock, device, isProtectedMinor: true);
          device.account!.answer(storedLikesOff);
          clock.flushMicrotasks();
          check.complete();
          clock.flushMicrotasks();
          expect(device.sent, equals([likesOff, likesOffSummarized]));
        });
      });

      test('a waiting change goes out although the status came and went', () {
        run((clock, device) {
          device.turnOff(NotificationPreference.repostsEnabled);
          clock.elapse(const Duration(seconds: 1));
          changeStatus(clock, device, isProtectedMinor: true);
          clock.elapse(const Duration(seconds: 1));
          changeStatus(clock, device, isProtectedMinor: false);
          clock.elapse(const Duration(seconds: 3));
          expect(device.sent, equals([repostsOff]));
        });
      });

      test('a setting changed meanwhile goes out although the status was '
          'removed', () {
        run((clock, device) {
          changeStatus(clock, device, isProtectedMinor: true);
          clock.elapse(const Duration(seconds: 2));
          device.turnOff(NotificationPreference.repostsEnabled);
          clock.elapse(const Duration(seconds: 1));
          changeStatus(clock, device, isProtectedMinor: false);
          clock.elapse(NotificationPreferencesService.accountReadGrace);
          expect(device.sent, equals([repostsOff]));
        });
      });

      test('nothing waits once the device has signed out', () {
        run((clock, device) {
          device.isProtectedMinor = true;
          unawaited(device.service.markDirtyIfSchemaOutdated(_account));
          device.service.dispose();
          clock.flushMicrotasks();
          expect(clock.pendingTimers, isEmpty);
        });
      });

      test('a late check for the previous account leaves the change of the '
          'next one alone', () {
        run((clock, device) {
          device
            ..signIn(_incoming)
            ..turnOff(NotificationPreference.repostsEnabled);
          clock.elapse(const Duration(seconds: 2));
          device.isProtectedMinor = true;
          unawaited(device.service.markDirtyIfSchemaOutdated(_account));
          clock.elapse(const Duration(seconds: 3));
          expect(
            device.sent,
            equals([repostsOff.copyWith(summarizedDeliveryEnabled: true)]),
          );
        });
      });
    });

    test('a signed-out device drops the change it was holding', () {
      run((clock, device) {
        device.turnOff(NotificationPreference.repostsEnabled);
        clock.flushMicrotasks();
        device.service.dispose();
        clock.elapse(const Duration(minutes: 1));
        expect(device.sent, isEmpty);
      });
    });

    test('a change is dropped when its account goes before the wait ends', () {
      run((clock, device) {
        device.turnOff(NotificationPreference.repostsEnabled);
        clock.flushMicrotasks();
        device.port.detach();
        clock.elapse(const Duration(minutes: 1));
        expect(device.sent, isEmpty);
      });
    });

    test('older choices are not looked for beside synced ones', () {
      run((clock, device) {
        device.published = repostsOff;
        device.account!.answer(storedLikesOff);
        clock.flushMicrotasks();
        expect(device.fetches, isZero);
        expect(device.sent, equals([likesOff]));
      });
    });

    group('and turns out to hold no choices', () {
      test('the ones it published earlier are taken over', () {
        run((clock, device) {
          device.published = likesOff;
          device.account!.answer();
          clock.flushMicrotasks();
          expect(device.sent, equals([likesOff]));
          expect(device.account!.value('notifications/likesEnabled'), isFalse);
          expect(
            device.account!.contains('notifications/directMessagesEnabled'),
            isFalse,
          );
        });
      });

      test('the defaults are sent once when it published none', () {
        run((clock, device) {
          final fetch = device.pendingFetch = Completer<void>();
          device.account!.answer();
          clock.flushMicrotasks();
          expect(device.sent, isEmpty);

          fetch.complete();
          clock.elapse(const Duration(minutes: 1));
          expect(device.sent, equals([const NotificationPreferences()]));
          expect(
            device.account!.data.keys.where(
              (key) => key.startsWith('notifications/'),
            ),
            isEmpty,
          );
        });
      });

      test('a change made meanwhile is kept beside the older choices', () {
        run((clock, device) {
          device
            ..published = likesOff
            ..turnOff(NotificationPreference.repostsEnabled);
          clock.flushMicrotasks();
          device.account!.answer();
          clock.flushMicrotasks();
          expect(
            device.sent,
            equals([likesOff.copyWith(repostsEnabled: false)]),
          );
        });
      });

      test('consent to direct messages is not taken over', () {
        run((clock, device) {
          device.published = likesOff.copyWith(directMessagesEnabled: true);
          device.account!.answer();
          clock.flushMicrotasks();
          expect(device.account!.value('notifications/likesEnabled'), isFalse);
          expect(
            device.account!.contains('notifications/directMessagesEnabled'),
            isFalse,
          );
          expect(device.sent, equals([likesOff]));
        });
      });

      test('nothing is sent while the older choices cannot be read', () {
        run((clock, device) {
          device.published = null;
          device.account!.answer();
          clock.flushMicrotasks();
          expect(
            drain(clock, device),
            equals(NotificationPreferencesSyncOutcome.awaitingAccount),
          );
          clock.elapse(const Duration(minutes: 1));
          expect(device.sent, isEmpty);

          device.published = likesOff;
          device.account!.receive({});
          clock.flushMicrotasks();
          expect(device.sent, equals([likesOff]));
        });
      });

      test('a silent relay is asked again after pauses that double up to a '
          'minute', () {
        run((clock, device) {
          device.published = null;
          device.account!.answer();
          clock.flushMicrotasks();
          var asked = device.fetches;
          expect(asked, greaterThan(0));
          for (final pause in [1, 2, 4, 8, 16, 32, 60, 60]) {
            clock.elapse(Duration(seconds: pause - 1));
            expect(device.fetches, equals(asked));
            clock.elapse(const Duration(seconds: 1));
            expect(device.fetches, equals(++asked));
          }

          device.published = likesOff;
          clock.elapse(const Duration(hours: 1));
          expect(device.sent, equals([likesOff]));
          expect(device.fetches, equals(asked + 1));
        });
      });

      test('a signer that cannot decrypt them is asked once', () {
        run((clock, device) {
          device
            ..isDecryptable = false
            ..account!.answer();
          clock.flushMicrotasks();
          // The account also announces reads that changed nothing.
          device.account!.receive({});
          clock.elapse(const Duration(hours: 1));

          expect(device.fetches, equals(1));
          expect(device.sent, isEmpty);
        });
      });

      test('a pause that was running does not ask such a signer again', () {
        run((clock, device) {
          device
            ..published = null
            ..account!.answer();
          clock.flushMicrotasks();
          final asked = device.fetches;

          device
            ..isDecryptable = false
            ..account!.receive({});
          clock.elapse(const Duration(hours: 1));

          expect(device.fetches, equals(asked + 1));
        });
      });

      test('a changed setting gives such a signer another try', () {
        run((clock, device) {
          device
            ..published = likesOff
            ..isDecryptable = false
            ..account!.answer();
          clock.flushMicrotasks();
          expect(device.fetches, equals(1));

          device
            ..isDecryptable = true
            ..turnOff(NotificationPreference.repostsEnabled);
          clock.flushMicrotasks();

          expect(
            device.sent,
            equals([repostsOff.copyWith(likesEnabled: false)]),
          );
        });
      });

      test('several changed settings give it only one', () {
        run((clock, device) {
          device
            ..isDecryptable = false
            ..account!.answer();
          clock.flushMicrotasks();
          device.turnOff(NotificationPreference.repostsEnabled);
          clock.elapse(const Duration(seconds: 2));
          device.turnOff(NotificationPreference.likesEnabled);
          clock.elapse(const Duration(hours: 1));
          device.turnOff(NotificationPreference.followsEnabled);
          clock.elapse(const Duration(hours: 1));

          expect(device.fetches, equals(2));
          expect(
            device.sent.last,
            equals(
              repostsOff.copyWith(likesEnabled: false, followsEnabled: false),
            ),
          );
        });
      });

      test('the next sign-in asks its signer again', () async {
        final device = _UnreadDevice(preferences)
          ..isDecryptable = false
          ..signIn(_account);
        addTearDown(device.port.dispose);
        addTearDown(device.service.dispose);
        await pumpEventQueue();
        device.account!.answer();
        await pumpEventQueue();
        expect(device.fetches, equals(1));

        device
          ..isDecryptable = true
          ..published = likesOff
          ..signIn(_incoming);
        await pumpEventQueue();
        device.account!.answer();
        await pumpEventQueue();
        expect(device.sent, equals([likesOff]));
      });

      test('they are looked for again when they could not be saved', () {
        run((clock, device) {
          device
            ..published = likesOff
            ..account!.pendingWrite = (Completer<void>()
              ..future.ignore()
              ..completeError(StateError('disk full')))
            ..account!.answer();
          clock.flushMicrotasks();
          expect(device.sent, isEmpty);

          device.account!
            ..pendingWrite = null
            ..receive({});
          clock.flushMicrotasks();
          expect(device.sent, equals([likesOff]));
        });
      });

      test('nobody is asked again while there is no push service', () {
        run((clock, device) {
          device
            ..hasPushService = false
            ..account!.answer();
          clock.flushMicrotasks();
          final asked = device.fetches;
          expect(asked, greaterThan(0));

          clock.elapse(const Duration(hours: 1));
          expect(device.fetches, equals(asked));
        });
      });

      test('they are not looked for again after the service is gone', () {
        for (final isAsking in [true, false]) {
          run((clock, device) {
            final fetch = isAsking ? Completer<void>() : null;
            device
              ..pendingFetch = fetch
              ..published = null
              ..account!.answer();
            clock.flushMicrotasks();
            final asked = device.fetches;
            expect(asked, greaterThan(0));

            device.service.dispose();
            fetch?.complete();
            clock.elapse(const Duration(hours: 1));
            expect(device.fetches, equals(asked));
          });
        }
      });

      test('a changed setting waits five seconds for them', () {
        run((clock, device) {
          device.published = null;
          device.account!.answer();
          clock.flushMicrotasks();
          device.turnOff(NotificationPreference.repostsEnabled);
          clock.elapse(const Duration(milliseconds: 4999));
          expect(device.sent, isEmpty);
          clock.elapse(const Duration(milliseconds: 1));
          expect(device.sent, equals([repostsOff]));

          device.published = likesOff;
          device.account!.receive({});
          clock.flushMicrotasks();
          expect(
            device.sent.last,
            equals(repostsOff.copyWith(likesEnabled: false)),
          );
        });
      });

      test('they are taken over at the next launch when a change went out '
          'without them', () {
        late Map<String, Object?> synced;
        run((clock, device) {
          device
            ..published = null
            ..turnOff(NotificationPreference.repostsEnabled)
            ..account!.answer();
          clock.elapse(const Duration(seconds: 5));
          expect(device.sent, equals([repostsOff]));
          synced = device.account!.values;
        });

        run((clock, device) {
          device
            ..published = likesOff
            ..account!.answer(synced);
          clock.flushMicrotasks();
          expect(
            device.sent,
            equals([
              const NotificationPreferences(
                likesEnabled: false,
                repostsEnabled: false,
              ),
            ]),
          );
        });
      });

      test(
        'a second device recovers older choices after an early edit',
        () async {
          late Map<String, Object?> synced;
          run((clock, device) {
            device
              ..published = null
              ..turnOff(NotificationPreference.repostsEnabled)
              ..account!.answer();
            clock.flushMicrotasks();
            expect(device.sent, isEmpty);
            synced = device.account!.values;
            expect(synced['notifications/repostsEnabled'], isFalse);
          });

          // A fresh installation has only the synced snapshot and push history.
          SharedPreferences.setMockInitialValues({});
          preferences = await SharedPreferences.getInstance();
          run((clock, device) {
            device
              ..published = likesOff
              ..account!.answer(synced);
            clock.flushMicrotasks();
            expect(
              device.sent,
              equals([repostsOff.copyWith(likesEnabled: false)]),
            );
          });
        },
      );

      test('a drain looks for them when no change of the account does', () {
        run((clock, device) {
          device.published = likesOff;
          device.account!
            ..hasReadAccount = true
            ..keysAtFirstRead = const {};
          drain(clock, device);
          expect(device.sent, equals([likesOff]));
        });
      });

      test('they are looked for once at a time', () {
        run((clock, device) {
          final fetch = device.pendingFetch = Completer<void>();
          device.published = likesOff;
          device.account!
            ..answer()
            ..receive({});
          clock.flushMicrotasks();
          drain(clock, device);
          expect(device.fetches, equals(1));

          fetch.complete();
          clock.flushMicrotasks();
          expect(device.sent, equals([likesOff]));
        });
      });

      test('they are given to no other account', () async {
        final device = _UnreadDevice(preferences)..signIn(_account);
        addTearDown(device.port.dispose);
        addTearDown(device.service.dispose);
        await pumpEventQueue();
        final fetch = device.pendingFetch = Completer<void>();
        device.published = likesOff;
        device.account!.answer();
        await pumpEventQueue();
        expect(device.fetches, equals(1));

        device
          ..pendingFetch = null
          ..published = repostsOff
          ..signIn(_incoming);
        await pumpEventQueue();
        device.account!.answer();
        await pumpEventQueue();
        expect(device.sent, equals([repostsOff]));

        fetch.complete();
        await pumpEventQueue();
        expect(
          device.account!.value('notifications/repostsEnabled'),
          isFalse,
        );
        expect(device.sent, equals([repostsOff]));
      });
    });
  });
}
