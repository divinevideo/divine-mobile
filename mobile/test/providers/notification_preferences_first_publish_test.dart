// ABOUTME: What a device publishes to the push service (kind 3083) by itself
// ABOUTME: around its first read of the account's synced settings (#9083).

import 'dart:async';
import 'dart:convert';

import 'package:app_update_repository/app_update_repository.dart';
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:openvine/models/environment_config.dart';
import 'package:openvine/models/notification_preferences.dart';
import 'package:openvine/providers/account_preferences_provider.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/app_version_provider.dart';
import 'package:openvine/providers/environment_provider.dart';
import 'package:openvine/providers/install_source_provider.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/protected_minor_providers.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/services/auth/nostr_identity.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/notification_preferences_service.dart';
import 'package:openvine/services/notification_service.dart';
import 'package:openvine/services/push_notification_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _MockAuthService extends Mock implements AuthService {}

class _MockFirebaseMessaging extends Mock implements FirebaseMessaging {}

class _MockNostrClient extends Mock implements NostrClient {}

class _MockNotificationService extends Mock implements NotificationService {}

class _MockSharedPreferences extends Mock implements SharedPreferences {}

const _accountKey =
    '0000000000000000000000000000000000000000000000000000000000000001';
const _pushServiceKey =
    '0000000000000000000000000000000000000000000000000000000000000002';

final LocalNostrSigner _account = LocalNostrSigner(_accountKey);
final LocalNostrSigner _pushService = LocalNostrSigner(_pushServiceKey);
final String _accountPubkey = getPublicKey(_accountKey);
final String _pushServicePubkey = getPublicKey(_pushServiceKey);
final String _divineRelay = _Environment(_pushServicePubkey).relayUrl;
const _otherRelay = 'wss://relay.example';

const _defaults = NotificationPreferences();
const _likesOff = NotificationPreferences(likesEnabled: false);
const _likesAndRepostsOff = NotificationPreferences(
  likesEnabled: false,
  repostsEnabled: false,
);

int _hoursAgo(int hours) =>
    DateTime.now().millisecondsSinceEpoch ~/ 1000 - hours * 3600;

/// Two relays that store real signed events. Reads can be held back, or miss
/// the answer of the Divine relay.
class _Relays {
  final events = <Event>[];
  final _live = <(List<Filter>, StreamController<Event>)>[];
  final _statuses =
      StreamController<Map<String, RelayConnectionStatus>>.broadcast();
  Completer<void>? _held;
  bool divineAnswers = true;
  bool otherOnline = true;

  Stream<Map<String, RelayConnectionStatus>> get statuses => _statuses.stream;

  Future<QueryResult> read(List<Filter> filters) async {
    await _held?.future;
    return QueryResult(
      events: divineAnswers ? _matching(filters) : const [],
      endedBy: divineAnswers ? QueryEnd.complete : QueryEnd.deadline,
      answeredRelays: [
        if (divineAnswers) _divineRelay,
        if (otherOnline) _otherRelay,
      ],
      unsentNetworkRelayCount: otherOnline ? 0 : 1,
    );
  }

  Stream<Event> subscribe(List<Filter> filters) {
    final controller = StreamController<Event>();
    unawaited(
      read(filters).then((stored) {
        stored.events.forEach(controller.add);
        _live.add((filters, controller));
      }),
    );
    return controller.stream;
  }

  List<Event> _matching(List<Filter> filters) => [
    for (final event in events)
      if (filters.any((filter) => filter.checkEvent(event))) event,
  ];

  void store(Event event) {
    if (event.kind == EventKind.appSpecificData) {
      events.removeWhere(
        (known) =>
            known.kind == event.kind && known.dTagValue == event.dTagValue,
      );
    }
    events.add(event);
    for (final (filters, controller) in _live) {
      if (filters.any((filter) => filter.checkEvent(event))) {
        controller.add(event);
      }
    }
  }

  void hold() => _held = Completer<void>();

  void release() {
    _held?.complete();
    _held = null;
  }

  void reconnectDivine() {
    for (final state in [RelayState.disconnected, RelayState.connected]) {
      _statuses.add({
        _divineRelay: RelayConnectionStatus(url: _divineRelay, state: state),
      });
    }
  }

  Future<void> dispose() async {
    for (final (_, controller) in _live) {
      await controller.close();
    }
    await _statuses.close();
  }
}

Future<Event> _signed(
  int kind,
  List<List<String>> tags,
  String content,
  int createdAt,
) async => (await _account.signEvent(
  Event(_accountPubkey, kind, tags, content, createdAt: createdAt),
))!;

/// Kind 30078 as another device of the account wrote it.
Future<Event> _syncedChoices(
  Map<String, bool> choices, {
  required int at,
}) async => _signed(
  EventKind.appSpecificData,
  [
    ['d', 'divine/preferences/v1'],
  ],
  (await _account.nip44Encrypt(
    _accountPubkey,
    jsonEncode({
      'version': 1,
      'entries': {
        for (final MapEntry(:key, :value) in choices.entries)
          'notifications/$key': {'value': value, 'updated_at': at * 1000},
      },
    }),
  ))!,
  at,
);

/// Kind 3083 as another device of the account wrote it.
Future<Event> _pushChoices(
  NotificationPreferences choices, {
  required int at,
}) async => _signed(
  PushNotificationService.pushPreferencesKind,
  [
    ['p', _pushServicePubkey],
    ['app', PushNotificationService.pushAppIdentifier],
  ],
  (await _account.nip44Encrypt(
    _pushServicePubkey,
    jsonEncode({'kinds': choices.toKindsList()}),
  ))!,
  at,
);

/// SharedPreferences of one device.
SharedPreferences _devicePreferences() {
  final data = <String, Object>{};
  final preferences = _MockSharedPreferences();
  Object? read(Invocation call) => data[call.positionalArguments.first];
  Future<bool> write(Invocation call) async {
    data[call.positionalArguments[0] as String] =
        call.positionalArguments[1] as Object;
    return true;
  }

  when(preferences.getKeys).thenAnswer((_) => data.keys.toSet());
  when(() => preferences.get(any())).thenAnswer(read);
  when(
    () => preferences.containsKey(any()),
  ).thenAnswer((call) => data.containsKey(call.positionalArguments.first));
  when(
    () => preferences.getString(any()),
  ).thenAnswer((call) => read(call) as String?);
  when(
    () => preferences.getBool(any()),
  ).thenAnswer((call) => read(call) as bool?);
  when(
    () => preferences.getInt(any()),
  ).thenAnswer((call) => read(call) as int?);
  when(
    () => preferences.getStringList(any()),
  ).thenAnswer((call) => read(call) as List<String>?);
  when(() => preferences.setString(any(), any())).thenAnswer(write);
  when(() => preferences.setBool(any(), any())).thenAnswer(write);
  when(() => preferences.setInt(any(), any())).thenAnswer(write);
  when(() => preferences.setStringList(any(), any())).thenAnswer(write);
  when(() => preferences.remove(any())).thenAnswer((call) async {
    data.remove(call.positionalArguments.first);
    return true;
  });
  return preferences;
}

/// The push outbox of one device.
class _PushStore implements NotificationPreferencesStore {
  NotificationPreferences? saved;
  final dirty = <String, NotificationPreferences>{};
  final schema = <String, int>{};

  @override
  Future<NotificationPreferences> loadPreferences() async => saved ?? _defaults;

  @override
  Future<void> savePreferences(NotificationPreferences preferences) async =>
      saved = preferences;

  @override
  Future<void> clearPreferences() async => saved = null;

  @override
  Future<bool> markDirty(
    String pubkey,
    NotificationPreferences preferences,
  ) async {
    dirty[pubkey] = preferences;
    return true;
  }

  @override
  Future<NotificationPreferences?> loadDirty(String pubkey) async =>
      dirty[pubkey];

  @override
  Future<NotificationPreferencesDirtyRead> readDirty(String pubkey) async =>
      (preferences: dirty[pubkey], succeeded: true);

  @override
  Future<void> clearDirty(String pubkey) async => dirty.remove(pubkey);

  @override
  Future<void> clearDirtyIfMatches(
    String pubkey,
    NotificationPreferences preferences,
  ) async {
    if (dirty[pubkey] == preferences) dirty.remove(pubkey);
  }

  @override
  Future<int?> loadPublishedSchemaVersion(String pubkey) async =>
      schema[pubkey];

  @override
  Future<void> savePublishedSchemaVersion(String pubkey, int version) async =>
      schema[pubkey] = version;
}

/// A remote signer: every answer arrives after [turns] trips through the
/// event queue. Simulates a slow Keycast signer.
class _SlowSigner extends LocalNostrSigner {
  _SlowSigner(this.turns) : super(_accountKey);

  final int turns;

  @override
  Future<String?> nip44Encrypt(String pubkey, String plaintext) async {
    await pumpEventQueue(times: turns);
    return super.nip44Encrypt(pubkey, plaintext);
  }

  @override
  Future<String?> nip44Decrypt(String pubkey, String ciphertext) async {
    await pumpEventQueue(times: turns);
    return super.nip44Decrypt(pubkey, ciphertext);
  }

  @override
  Future<Event?> signEvent(Event event) async {
    await pumpEventQueue(times: turns);
    return super.signEvent(event);
  }
}

class _Environment extends EnvironmentConfig {
  const _Environment(this.pushKey) : super(environment: AppEnvironment.local);

  final String pushKey;

  @override
  String get pushServicePubkey => pushKey;
}

class _Session extends NostrSession {
  @override
  NostrSessionReadiness build() =>
      NostrSessionReadiness.identityKnown(pubkey: _accountPubkey);
}

/// One installed app: what it keeps on disk, and the running process.
class _Device {
  _Device(this.relays, {NostrSigner? signer}) : signer = signer ?? _account;

  final _Relays relays;
  final NostrSigner signer;
  final SharedPreferences preferences = _devicePreferences();
  final pushStore = _PushStore();
  final _sent = <Event>[];
  ProviderContainer? _container;

  NotificationPreferencesService get settings =>
      _container!.read(notificationPreferencesServiceProvider);

  /// The event kinds in every push setting sent since the last call.
  Future<List<List<int>>> takeSentKinds() async {
    final payloads = [
      for (final event in _sent)
        jsonDecode(
          (await _pushService.nip44Decrypt(event.pubkey, event.content))!,
        ) as Map<String, dynamic>,
    ];
    _sent.clear();
    return [
      for (final payload in payloads) (payload['kinds'] as List).cast<int>(),
    ];
  }

  /// Opens the app signed in, up to a ready Nostr session. With
  /// [serviceFirst] the preferences service exists before the account sync.
  Future<void> launch({bool serviceFirst = false}) async {
    final client = _MockNostrClient();
    when(() => client.signer).thenReturn(signer);
    when(() => client.hasKeys).thenReturn(true);
    when(() => client.publicKey).thenReturn(_accountPubkey);
    when(() => client.relayStatusStream).thenAnswer((_) => relays.statuses);
    when(() => client.subscribe(any())).thenAnswer(
      (call) =>
          relays.subscribe(call.positionalArguments.first as List<Filter>),
    );
    when(
      () => client.configuredRelays,
    ).thenReturn([_divineRelay, _otherRelay]);
    when(
      () => client.readEvents(
        any(),
        useCache: false,
        requireAllRelaysSettled: true,
      ),
    ).thenAnswer(
      (call) => relays.read(call.positionalArguments.first as List<Filter>),
    );
    when(
      () => client.readEvents(
        any(),
        tempRelays: [_divineRelay],
        relayTypes: const [RelayType.temp],
        useCache: false,
        requireAllRelaysSettled: true,
      ),
    ).thenAnswer(
      (call) => relays.read(call.positionalArguments.first as List<Filter>),
    );
    Future<PublishOutcome> publish(Invocation call) async {
      final event = call.positionalArguments.first as Event;
      relays.store(event);
      if (event.kind == PushNotificationService.pushPreferencesKind) {
        _sent.add(event);
      }
      return PublishOutcome(
        eventId: event.id,
        eventKind: event.kind,
        acceptedBy: [_divineRelay],
        rejectedBy: const {},
        noResponseFrom: const [],
      );
    }

    when(() => client.publishEventAwaitOk(any())).thenAnswer(publish);
    when(
      () => client.publishEventAwaitOk(
        any(),
        targetRelays: any(named: 'targetRelays'),
        timeout: any(named: 'timeout'),
        canPublish: any(named: 'canPublish'),
      ),
    ).thenAnswer(publish);

    final auth = _MockAuthService();
    final identity = KeycastNostrIdentity(
      pubkey: _accountPubkey,
      rpcSigner: signer,
    );
    when(() => auth.currentIdentity).thenReturn(identity);
    when(() => auth.currentPublicKeyHex).thenReturn(_accountPubkey);
    when(() => auth.authState).thenReturn(AuthState.authenticated);
    when(() => auth.authStateStream).thenAnswer((_) => const Stream.empty());
    when(
      () => auth.createAndSignEvent(
        kind: any(named: 'kind'),
        content: any(named: 'content'),
        tags: any(named: 'tags'),
        createdAt: any(named: 'createdAt'),
      ),
    ).thenAnswer(
      (call) => signer.signEvent(
        Event(
          _accountPubkey,
          call.namedArguments[#kind] as int,
          call.namedArguments[#tags] as List<List<String>>,
          call.namedArguments[#content] as String,
          createdAt: call.namedArguments[#createdAt] as int?,
        ),
      ),
    );

    final container = _container = ProviderContainer(
      overrides: [
        sharedPreferencesProvider.overrideWithValue(preferences),
        notificationPreferencesStoreProvider.overrideWithValue(pushStore),
        nostrServiceProvider.overrideWithValue(client),
        nostrSessionProvider.overrideWith(_Session.new),
        authServiceProvider.overrideWithValue(auth),
        firebaseMessagingProvider.overrideWithValue(_MockFirebaseMessaging()),
        notificationServiceProvider.overrideWithValue(
          _MockNotificationService(),
        ),
        currentEnvironmentProvider.overrideWithValue(
          _Environment(_pushServicePubkey),
        ),
        installSourceProvider.overrideWithValue(InstallSource.sideload),
        appVersionProvider.overrideWithValue('1.0.45'),
        isProtectedMinorProvider.overrideWithValue(false),
        dmTicketRegistrationProvider.overrideWithValue(null),
      ],
    );
    if (serviceFirst) {
      container.listen(notificationPreferencesServiceProvider, (_, _) {});
      await pumpEventQueue();
    }
    container
      ..listen(accountPreferenceSyncProvider, (_, _) {})
      ..listen(notificationPreferencesDirtySyncBridgeProvider, (_, _) {});
    await pumpEventQueue();
    container
        .read(nostrSessionProvider.notifier)
        .update(
          NostrSessionReadiness.nostrReady(
            pubkey: _accountPubkey,
            client: client,
          ),
        );
    await _settle();
  }

  Future<void> close() async {
    _container?.dispose();
    _container = null;
    await pumpEventQueue();
  }
}

/// Long enough for encryption, signing and publishing to finish.
Future<void> _settle() => pumpEventQueue(times: 400);

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const timezone = MethodChannel('flutter_timezone');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  late _Relays relays;

  _Device newDevice({NostrSigner? signer}) {
    final device = _Device(relays, signer: signer);
    addTearDown(device.close);
    return device;
  }

  Future<void> accountWithLikesOff() async {
    relays
      ..store(await _syncedChoices({'likesEnabled': false}, at: _hoursAgo(2)))
      ..store(await _pushChoices(_likesOff, at: _hoursAgo(2)));
  }

  setUpAll(() {
    registerFallbackValue(<Filter>[]);
    registerFallbackValue(<String>[]);
    registerFallbackValue(Duration.zero);
    registerFallbackValue(Event(_accountPubkey, 1, [], ''));
  });

  setUp(() {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    messenger.setMockMethodCallHandler(timezone, (_) async => 'Etc/UTC');
    relays = _Relays();
  });

  tearDown(() async {
    await relays.dispose();
    messenger.setMockMethodCallHandler(timezone, null);
    debugDefaultTargetPlatformOverride = null;
  });

  group('a new device', () {
    for (final serviceFirst in [false, true]) {
      test(
        'sends nothing until it has read the choices of the account'
        '${serviceFirst ? ', even if its settings load first' : ''}',
        () async {
          await accountWithLikesOff();
          relays.hold();
          final device = newDevice();
          await device.launch(serviceFirst: serviceFirst);
          expect(await device.takeSentKinds(), isEmpty);

          relays.release();
          await _settle();
          expect(await device.takeSentKinds(), [_likesOff.toKindsList()]);
        },
      );
    }

    test('sends the choices of the account through a slow signer', () async {
      await accountWithLikesOff();
      final device = newDevice(signer: _SlowSigner(20));
      await device.launch();
      expect(await device.takeSentKinds(), [_likesOff.toKindsList()]);
    });

    test('keeps waiting when only another relay answers', () async {
      await accountWithLikesOff();
      relays.divineAnswers = false;
      final device = newDevice();
      await device.launch();
      expect(await device.takeSentKinds(), isEmpty);

      relays
        ..divineAnswers = true
        ..reconnectDivine();
      await _settle();
      expect(await device.takeSentKinds(), [_likesOff.toKindsList()]);
    });

    test('adds a setting changed before the read to the choices of the '
        'account', () async {
      await accountWithLikesOff();
      relays.hold();
      final device = newDevice();
      await device.launch();
      await device.settings.updatePreference(
        NotificationPreference.repostsEnabled,
        false,
      );
      await _settle();
      expect(await device.takeSentKinds(), isEmpty);

      relays.release();
      await _settle();
      expect(await device.takeSentKinds(), [_likesAndRepostsOff.toKindsList()]);
    });

    test('takes over choices made before accounts synced them', () async {
      relays
        ..store(await _pushChoices(_likesOff, at: _hoursAgo(2)))
        ..hold();
      final device = newDevice();
      await device.launch();
      expect(await device.takeSentKinds(), isEmpty);

      relays.release();
      await _settle();
      expect(await device.takeSentKinds(), [_likesOff.toKindsList()]);

      // Without the push records, the next device can only have them synced.
      relays.events.removeWhere(
        (event) => event.kind == PushNotificationService.pushPreferencesKind,
      );
      final nextDevice = newDevice();
      await nextDevice.launch();
      expect(await nextDevice.takeSentKinds(), [_likesOff.toKindsList()]);
    });

    test('sends the defaults of an account that never chose', () async {
      relays.hold();
      final device = newDevice();
      await device.launch();
      expect(await device.takeSentKinds(), isEmpty);

      relays.release();
      await _settle();
      expect(await device.takeSentKinds(), [_defaults.toKindsList()]);
    });

    test('syncs a changed setting to the next device while a secondary relay '
        'is unreachable', () async {
      relays.otherOnline = false;
      final firstDevice = newDevice();
      await firstDevice.launch();
      expect(await firstDevice.takeSentKinds(), [_defaults.toKindsList()]);

      await firstDevice.settings.updatePreference(
        NotificationPreference.likesEnabled,
        false,
      );
      await _settle();
      expect(await firstDevice.takeSentKinds(), [_likesOff.toKindsList()]);

      final secondDevice = newDevice();
      await secondDevice.launch();
      expect(await secondDevice.takeSentKinds(), [_likesOff.toKindsList()]);
    });
  });

  group('a device that knows the account', () {
    late _Device device;

    setUp(() async {
      await accountWithLikesOff();
      device = newDevice();
      await device.launch();
      await device.close();
      expect(await device.takeSentKinds(), isNotEmpty);
    });

    test('does not send choices that another device has changed', () async {
      relays
        ..store(
          await _syncedChoices({
            'likesEnabled': false,
            'repostsEnabled': false,
          }, at: _hoursAgo(1)),
        )
        ..hold();
      await device.launch(serviceFirst: true);
      expect(await device.takeSentKinds(), isEmpty);

      relays.release();
      await _settle();
      expect(await device.takeSentKinds(), [_likesAndRepostsOff.toKindsList()]);
    });

    test('sends its choices again at launch, which repairs a reset', () async {
      relays.store(await _pushChoices(_defaults, at: _hoursAgo(1)));
      await device.launch();
      expect(await device.takeSentKinds(), [_likesOff.toKindsList()]);
    });
  });
}
