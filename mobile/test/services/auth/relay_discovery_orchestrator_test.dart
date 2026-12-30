// ABOUTME: Tests for RelayDiscoveryOrchestrator — NIP-65 discovery write-backs,
// ABOUTME: stale-session guard, fallback relays, and bootstrap kind:10002.

import 'dart:async';
import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_key_manager/nostr_key_manager.dart'
    show SecureKeyContainer;
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:openvine/services/auth/nostr_identity.dart';
import 'package:openvine/services/auth/relay_discovery_orchestrator.dart';
import 'package:openvine/services/relay_discovery_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/fake_web_socket_channel.dart';

class _MockRelayDiscoveryService extends Mock
    implements RelayDiscoveryService {}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const testPrivateKey =
      '6b911fd37cdf5c81d4c0adb1ab7fa822ed253ab0ad9aa18d77257c88b29b718e';
  const testPubkey =
      '385c3a6ec0b9d57a4330dbd6284989be5bd00e41c535f9ca39b6ae7c521b81cd';
  final testNpub = Nip19.encodePubKey(testPubkey);
  const primaryRelayUrl = 'wss://relay.test.divine.video';

  group(RelayDiscoveryOrchestrator, () {
    late _MockRelayDiscoveryService discoveryService;
    late List<List<DiscoveredRelay>> userRelaysWrites;
    late List<bool> hasProfileWrites;
    late List<Event> discoveredProfileEvents;
    late List<(String, List<String>)> externalRelayCalls;
    late NostrIdentity? identity;
    late bool sessionCurrent;
    late BootstrapRelayListCallback? bootstrapCallback;

    setUp(() {
      SharedPreferences.setMockInitialValues({});
      discoveryService = _MockRelayDiscoveryService();
      userRelaysWrites = [];
      hasProfileWrites = [];
      discoveredProfileEvents = [];
      externalRelayCalls = [];
      identity = null;
      sessionCurrent = true;
      bootstrapCallback = null;
    });

    Event buildSignedKind0Event({
      String privateKey = testPrivateKey,
      String pubkey = testPubkey,
      int kind = EventKind.metadata,
      String content = '{"name":"alice","display_name":"Alice"}',
    }) {
      final event = Event(pubkey, kind, const <List<String>>[], content);
      event.sign(privateKey);
      return event;
    }

    LocalNostrIdentity localIdentity() => LocalNostrIdentity(
      keyContainer: SecureKeyContainer.fromPrivateKeyHex(testPrivateKey),
    );

    RelayDiscoveryOrchestrator buildOrchestrator({
      WebSocketChannelFactory? profileCheckChannelFactory,
      String? profileCheckIndexerUrl,
      Future<void> Function(Event event)? onExistingProfileDiscovered,
      void Function(bool hasProfile)? onHasExistingProfile,
    }) => RelayDiscoveryOrchestrator(
      relayDiscoveryService: discoveryService,
      primaryRelayUrl: primaryRelayUrl,
      isSessionCurrent: (_) => sessionCurrent,
      currentIdentity: () => identity,
      onUserRelays: userRelaysWrites.add,
      onHasExistingProfile: onHasExistingProfile ?? hasProfileWrites.add,
      onExistingProfileDiscovered:
          onExistingProfileDiscovered ??
          (event) async => discoveredProfileEvents.add(event),
      userRelaysDiscoveredCallback: () =>
          (pubkey, urls) => externalRelayCalls.add((pubkey, urls)),
      bootstrapRelayListCallback: () => bootstrapCallback,
      profileCheckChannelFactory: profileCheckChannelFactory,
      profileCheckIndexerUrl: profileCheckIndexerUrl,
    );

    group('discoverUserRelays', () {
      test('reports discovered relays and notifies the external callback '
          'with the target pubkey', () async {
        const relays = [
          DiscoveredRelay(url: 'wss://a.example'),
          DiscoveredRelay(url: 'wss://b.example', write: false),
        ];
        when(
          () => discoveryService.discoverRelays(testNpub),
        ).thenAnswer((_) async => RelayDiscoveryResult.success(relays, 'idx'));

        await buildOrchestrator().discoverUserRelays(testNpub, testPubkey);

        expect(userRelaysWrites, equals([relays]));
        expect(externalRelayCalls, hasLength(2));
        expect(externalRelayCalls.first.$1, equals(testPubkey));
        expect(
          externalRelayCalls.first.$2,
          equals(['wss://a.example', 'wss://b.example']),
        );
        expect(externalRelayCalls.last.$1, equals(testPubkey));
        expect(
          externalRelayCalls.last.$2,
          equals(IndexerRelayConfig.dmInboxTaggedRelays),
        );
      });

      test('ignores results for a stale session', () async {
        sessionCurrent = false;
        when(() => discoveryService.discoverRelays(testNpub)).thenAnswer(
          (_) async => RelayDiscoveryResult.success(const [
            DiscoveredRelay(url: 'wss://a.example'),
          ], 'idx'),
        );

        await buildOrchestrator().discoverUserRelays(testNpub, testPubkey);

        expect(userRelaysWrites, isEmpty);
        expect(externalRelayCalls, isEmpty);
      });

      test('empty discovery clears relays and connects the safe fallback '
          'set without reporting it as user relays', () async {
        when(
          () => discoveryService.discoverRelays(testNpub),
        ).thenAnswer((_) async => RelayDiscoveryResult.empty());

        await buildOrchestrator().discoverUserRelays(testNpub, testPubkey);

        expect(userRelaysWrites, equals([<DiscoveredRelay>[]]));
        expect(externalRelayCalls, hasLength(1));
        expect(
          externalRelayCalls.single.$2,
          equals(IndexerRelayConfig.safeFallbackRelays),
        );
      });

      test('discovery failure clears relays and connects the safe fallback '
          'set', () async {
        when(
          () => discoveryService.discoverRelays(testNpub),
        ).thenThrow(Exception('indexers unreachable'));

        await buildOrchestrator().discoverUserRelays(testNpub, testPubkey);

        expect(userRelaysWrites, equals([<DiscoveredRelay>[]]));
        expect(
          externalRelayCalls.single.$2,
          equals(IndexerRelayConfig.safeFallbackRelays),
        );
      });

      test('discovery failure for a stale session writes nothing', () async {
        sessionCurrent = false;
        when(
          () => discoveryService.discoverRelays(testNpub),
        ).thenThrow(Exception('indexers unreachable'));

        await buildOrchestrator().discoverUserRelays(testNpub, testPubkey);

        expect(userRelaysWrites, isEmpty);
        expect(externalRelayCalls, isEmpty);
      });
    });

    group('discoverUserRelays bootstrap (#3181)', () {
      late int bootstrapCalls;

      setUp(() {
        bootstrapCalls = 0;
        identity = localIdentity();
        bootstrapCallback = (event, relays) async {
          bootstrapCalls++;
          return true;
        };
      });

      test('publishes a starter list when the user has none', () async {
        when(
          () => discoveryService.discoverRelays(testNpub),
        ).thenAnswer((_) async => RelayDiscoveryResult.empty());

        await buildOrchestrator().discoverUserRelays(testNpub, testPubkey);

        expect(bootstrapCalls, equals(1));
      });

      test('does not publish one when no indexer answered', () async {
        when(() => discoveryService.discoverRelays(testNpub)).thenAnswer(
          (_) async => RelayDiscoveryResult.failure('No indexer answered'),
        );

        await buildOrchestrator().discoverUserRelays(testNpub, testPubkey);

        expect(bootstrapCalls, isZero);
        expect(
          externalRelayCalls.single.$2,
          equals(IndexerRelayConfig.safeFallbackRelays),
        );
      });

      test('does not publish one when discovery throws', () async {
        when(
          () => discoveryService.discoverRelays(testNpub),
        ).thenThrow(Exception('indexers unreachable'));

        await buildOrchestrator().discoverUserRelays(testNpub, testPubkey);

        expect(bootstrapCalls, isZero);
      });
    });

    group('userRelayUrls (#12788)', () {
      final found = RelayDiscoveryResult.success(const [
        DiscoveredRelay(url: 'wss://a.example'),
        DiscoveredRelay(url: 'wss://b.example', write: false),
      ], 'idx');
      const foundUrls = ['wss://a.example', 'wss://b.example'];

      Future<List<String>?> userRelayUrls(RelayDiscoveryOrchestrator subject) =>
          subject.userRelayUrls(testPubkey);

      test('waits for the lookup that sign-in started', () async {
        final lookup = Completer<RelayDiscoveryResult>();
        when(
          () => discoveryService.discoverRelays(testNpub),
        ).thenAnswer((_) => lookup.future);
        final orchestrator = buildOrchestrator();
        final signIn = orchestrator.discoverUserRelays(testNpub, testPubkey);

        final urls = userRelayUrls(orchestrator);
        lookup.complete(found);

        expect(await urls, equals(foundUrls));
        await signIn;
        verify(() => discoveryService.discoverRelays(testNpub)).called(1);
      });

      test('answers from the finished lookup without a new one', () async {
        when(
          () => discoveryService.discoverRelays(testNpub),
        ).thenAnswer((_) async => found);
        final orchestrator = buildOrchestrator();
        await orchestrator.discoverUserRelays(testNpub, testPubkey);

        expect(await userRelayUrls(orchestrator), equals(foundUrls));
        verify(() => discoveryService.discoverRelays(testNpub)).called(1);
      });

      test('is empty when the user has no list, without waiting for the '
          'starter list to be published', () async {
        identity = localIdentity();
        bootstrapCallback = (event, relays) => Completer<bool>().future;
        when(
          () => discoveryService.discoverRelays(testNpub),
        ).thenAnswer((_) async => RelayDiscoveryResult.empty());
        final orchestrator = buildOrchestrator();
        unawaited(orchestrator.discoverUserRelays(testNpub, testPubkey));

        expect(await userRelayUrls(orchestrator), isEmpty);
      });

      test('is null when no indexer answered', () async {
        when(() => discoveryService.discoverRelays(testNpub)).thenAnswer(
          (_) async => RelayDiscoveryResult.failure('No indexer answered'),
        );

        expect(await userRelayUrls(buildOrchestrator()), isNull);
      });

      test('is null when the lookup throws', () async {
        when(
          () => discoveryService.discoverRelays(testNpub),
        ).thenThrow(Exception('indexers unreachable'));

        expect(await userRelayUrls(buildOrchestrator()), isNull);
      });

      test('looks the list up again after a failure and connects its '
          'relays', () async {
        final results = [
          RelayDiscoveryResult.failure('No indexer answered'),
          found,
        ];
        when(
          () => discoveryService.discoverRelays(testNpub),
        ).thenAnswer((_) async => results.removeAt(0));
        final orchestrator = buildOrchestrator();
        await orchestrator.discoverUserRelays(testNpub, testPubkey);
        externalRelayCalls.clear();

        expect(await userRelayUrls(orchestrator), equals(foundUrls));
        await pumpEventQueue();
        expect(userRelaysWrites.last, equals(found.relays));
        expect(externalRelayCalls.first.$2, equals(foundUrls));
      });

      test('publishes the starter list after the read that started the lookup '
          'has ended', () async {
        identity = localIdentity();
        final canRead = Completer<bool>();
        bootstrapCallback = (event, relays) async {
          canRead.complete(ReadScope.current?.canRead ?? true);
          return true;
        };
        when(
          () => discoveryService.discoverRelays(testNpub),
        ).thenAnswer((_) async => RelayDiscoveryResult.empty());
        final orchestrator = buildOrchestrator();
        final read = ReadScope();

        expect(await read.run(() => userRelayUrls(orchestrator)), isEmpty);
        read.end();

        expect(await canRead.future, isTrue);
      });

      test('shares one new lookup between saves', () async {
        final lookup = Completer<RelayDiscoveryResult>();
        when(
          () => discoveryService.discoverRelays(testNpub),
        ).thenAnswer((_) => lookup.future);
        final orchestrator = buildOrchestrator();

        final saves = Future.wait([
          userRelayUrls(orchestrator),
          userRelayUrls(orchestrator),
        ]);
        lookup.complete(found);

        expect(await saves, equals([foundUrls, foundUrls]));
        verify(() => discoveryService.discoverRelays(testNpub)).called(1);
      });

      test('is null once another account signed in', () async {
        final lookup = Completer<RelayDiscoveryResult>();
        when(
          () => discoveryService.discoverRelays(testNpub),
        ).thenAnswer((_) => lookup.future);

        final urls = userRelayUrls(buildOrchestrator());
        sessionCurrent = false;
        lookup.complete(found);

        expect(await urls, isNull);
      });

      test('looks nothing up for an account that is not signed in', () async {
        when(
          () => discoveryService.discoverRelays(testNpub),
        ).thenAnswer((_) async => found);
        sessionCurrent = false;

        expect(await userRelayUrls(buildOrchestrator()), isNull);
        verifyNever(() => discoveryService.discoverRelays(any()));
      });

      test('does not answer with the list of the previous account', () async {
        when(
          () => discoveryService.discoverRelays('npub1previous'),
        ).thenAnswer((_) async => found);
        when(() => discoveryService.discoverRelays(testNpub)).thenAnswer(
          (_) async => RelayDiscoveryResult.success(const [
            DiscoveredRelay(url: 'wss://mine.example'),
          ], 'idx'),
        );
        final orchestrator = buildOrchestrator();
        await orchestrator.discoverUserRelays('npub1previous', 'previous');

        expect(
          await userRelayUrls(orchestrator),
          equals(['wss://mine.example']),
        );
      });

      test('is empty for an account created here, without a lookup', () async {
        final orchestrator = buildOrchestrator()..newAccountPubkey = testPubkey;

        expect(await userRelayUrls(orchestrator), isEmpty);
        verifyNever(() => discoveryService.discoverRelays(any()));
      });
    });

    group('publishBootstrapRelayList', () {
      test('no-ops without a current identity', () async {
        var called = false;
        bootstrapCallback = (event, relays) async {
          called = true;
          return true;
        };

        await buildOrchestrator().publishBootstrapRelayList();

        expect(called, isFalse);
      });

      test('no-ops without a registered callback', () async {
        identity = localIdentity();

        await buildOrchestrator().publishBootstrapRelayList();

        final prefs = await SharedPreferences.getInstance();
        expect(
          prefs.getBool('bootstrap_kind10002_published_$testPubkey'),
          isNull,
        );
      });

      test('signs and publishes a kind:10002 pointing at the primary relay, '
          'then sets the one-shot flag', () async {
        identity = localIdentity();
        Event? publishedEvent;
        List<String>? publishedTargets;
        bootstrapCallback = (event, relays) async {
          publishedEvent = event;
          publishedTargets = relays;
          return true;
        };

        await buildOrchestrator().publishBootstrapRelayList();

        expect(publishedEvent, isNotNull);
        expect(publishedEvent!.kind, equals(EventKind.relayListMetadata));
        expect(publishedEvent!.pubkey, equals(testPubkey));
        expect(publishedEvent!.sig, isNotEmpty);
        expect(
          publishedEvent!.tags,
          equals([
            ['r', primaryRelayUrl],
          ]),
        );
        expect(
          publishedTargets,
          equals([primaryRelayUrl, ...IndexerRelayConfig.defaultIndexers]),
        );
        final prefs = await SharedPreferences.getInstance();
        expect(
          prefs.getBool('bootstrap_kind10002_published_$testPubkey'),
          isTrue,
        );
      });

      test('leaves the flag unset when no relay accepts the event so the '
          'next login retries', () async {
        identity = localIdentity();
        bootstrapCallback = (event, relays) async => false;

        await buildOrchestrator().publishBootstrapRelayList();

        final prefs = await SharedPreferences.getInstance();
        expect(
          prefs.getBool('bootstrap_kind10002_published_$testPubkey'),
          isNull,
        );
      });

      test('skips publishing when the one-shot flag is already set', () async {
        SharedPreferences.setMockInitialValues({
          'bootstrap_kind10002_published_$testPubkey': true,
        });
        identity = localIdentity();
        var called = false;
        bootstrapCallback = (event, relays) async {
          called = true;
          return true;
        };

        await buildOrchestrator().publishBootstrapRelayList();

        expect(called, isFalse);
      });
    });

    group('checkExistingProfile', () {
      const indexerUrl = 'wss://indexer.test.divine.video';

      test(
        'reports false without network when no pubkey is available',
        () async {
          await buildOrchestrator().checkExistingProfile(null);

          expect(hasProfileWrites, equals([false]));
        },
      );

      test(
        'reports true and forwards verified kind:0 EVENT for caching',
        () async {
          final channelFactory = FakeWebSocketChannelFactory();
          final kind0 = buildSignedKind0Event();

          final future = buildOrchestrator(
            profileCheckChannelFactory: channelFactory,
            profileCheckIndexerUrl: indexerUrl,
          ).checkExistingProfile(testPubkey);

          // Let connect() finish so the inbound stream listener is attached
          // before the frame is pushed — the channel stream is broadcast and
          // drops events that arrive with no listener.
          await pumpEventQueue();
          channelFactory.lastChannel.simulateMessage(
            jsonEncode(<dynamic>['EVENT', 'sub', kind0.toJson()]),
          );
          await future;

          expect(hasProfileWrites, equals([true]));
          expect(discoveredProfileEvents, hasLength(1));
          expect(discoveredProfileEvents.single.id, equals(kind0.id));
          expect(discoveredProfileEvents.single.pubkey, equals(testPubkey));
          expect(
            discoveredProfileEvents.single.content,
            equals('{"name":"alice","display_name":"Alice"}'),
          );
          expect(channelFactory.createdChannels, hasLength(1));
        },
      );

      group('rejects a frame without caching or reporting a profile', () {
        Future<void> checkWithFrame(Object eventJson) async {
          final channelFactory = FakeWebSocketChannelFactory();
          final future = buildOrchestrator(
            profileCheckChannelFactory: channelFactory,
            profileCheckIndexerUrl: indexerUrl,
          ).checkExistingProfile(testPubkey);

          await pumpEventQueue();
          channelFactory.lastChannel
            ..simulateMessage(jsonEncode(<dynamic>['EVENT', 'sub', eventJson]))
            ..simulateMessage(jsonEncode(<dynamic>['EOSE', 'sub']));
          await future;
        }

        test('when the event payload is not a JSON object', () async {
          await checkWithFrame('not an event');

          expect(hasProfileWrites, equals([false]));
          expect(discoveredProfileEvents, isEmpty);
        });

        test('when the payload does not parse as an event', () async {
          await checkWithFrame(<String, dynamic>{
            'kind': 0,
            'pubkey': testPubkey,
          });

          expect(hasProfileWrites, equals([false]));
          expect(discoveredProfileEvents, isEmpty);
        });

        test('when the event is signed by a different pubkey', () async {
          const otherPrivateKey =
              '1111111111111111111111111111111111111111111111111111111111111111';
          await checkWithFrame(
            buildSignedKind0Event(
              privateKey: otherPrivateKey,
              pubkey: getPublicKey(otherPrivateKey),
            ).toJson(),
          );

          expect(hasProfileWrites, equals([false]));
          expect(discoveredProfileEvents, isEmpty);
        });

        test('when the event is not kind 0', () async {
          await checkWithFrame(
            buildSignedKind0Event(kind: EventKind.textNote).toJson(),
          );

          expect(hasProfileWrites, equals([false]));
          expect(discoveredProfileEvents, isEmpty);
        });

        test('when the id does not match the contents', () async {
          await checkWithFrame(
            buildSignedKind0Event().toJson()
              ..['content'] = '{"name":"tampered"}',
          );

          expect(hasProfileWrites, equals([false]));
          expect(discoveredProfileEvents, isEmpty);
        });

        test('when the event has a correct id but no signature', () async {
          final unsigned = Event(
            testPubkey,
            EventKind.metadata,
            const <List<String>>[],
            '{"name":"alice"}',
          );
          expect(unsigned.isValid, isTrue);

          await checkWithFrame(unsigned.toJson());

          expect(hasProfileWrites, equals([false]));
          expect(discoveredProfileEvents, isEmpty);
        });

        test(
          'when the signature belongs to another event by the same key',
          () async {
            final otherEvent = buildSignedKind0Event(content: '{}');
            final forged = buildSignedKind0Event().toJson()
              ..['sig'] = otherEvent.sig;

            await checkWithFrame(forged);

            expect(hasProfileWrites, equals([false]));
            expect(discoveredProfileEvents, isEmpty);
          },
        );
      });

      test('ignores a frame whose type is not a string', () async {
        final channelFactory = FakeWebSocketChannelFactory();

        final future = buildOrchestrator(
          profileCheckChannelFactory: channelFactory,
          profileCheckIndexerUrl: indexerUrl,
        ).checkExistingProfile(testPubkey);

        await pumpEventQueue();
        channelFactory.lastChannel
          ..simulateMessage(jsonEncode(<dynamic>[42, 'sub']))
          ..simulateMessage(jsonEncode(<dynamic>['EOSE', 'sub']));
        await future;

        expect(hasProfileWrites, equals([false]));
        expect(discoveredProfileEvents, isEmpty);
      });

      test(
        'decides on the first EVENT frame and ignores later frames',
        () async {
          final channelFactory = FakeWebSocketChannelFactory();
          const otherPrivateKey =
              '1111111111111111111111111111111111111111111111111111111111111111';
          final wrongAuthorEvent = buildSignedKind0Event(
            privateKey: otherPrivateKey,
            pubkey: getPublicKey(otherPrivateKey),
          );

          final future = buildOrchestrator(
            profileCheckChannelFactory: channelFactory,
            profileCheckIndexerUrl: indexerUrl,
          ).checkExistingProfile(testPubkey);

          await pumpEventQueue();
          channelFactory.lastChannel
            ..simulateMessage(
              jsonEncode(<dynamic>['EVENT', 'sub', wrongAuthorEvent.toJson()]),
            )
            ..simulateMessage(
              jsonEncode(<dynamic>[
                'EVENT',
                'sub',
                buildSignedKind0Event().toJson(),
              ]),
            );
          await future;

          expect(hasProfileWrites, equals([false]));
          expect(discoveredProfileEvents, isEmpty);
        },
      );

      test(
        'keeps hasExistingProfile true when caching the discovered profile '
        'throws',
        () async {
          final channelFactory = FakeWebSocketChannelFactory();
          final kind0 = buildSignedKind0Event();

          final future = buildOrchestrator(
            profileCheckChannelFactory: channelFactory,
            profileCheckIndexerUrl: indexerUrl,
            onExistingProfileDiscovered: (_) async {
              throw Exception('db locked');
            },
          ).checkExistingProfile(testPubkey);

          await pumpEventQueue();
          channelFactory.lastChannel.simulateMessage(
            jsonEncode(<dynamic>['EVENT', 'sub', kind0.toJson()]),
          );
          await future;

          expect(hasProfileWrites, equals([true]));
        },
      );

      test(
        'ignores profile check result and skips caching for a stale session',
        () async {
          final channelFactory = FakeWebSocketChannelFactory();
          final kind0 = buildSignedKind0Event();

          final future = buildOrchestrator(
            profileCheckChannelFactory: channelFactory,
            profileCheckIndexerUrl: indexerUrl,
          ).checkExistingProfile(testPubkey);

          await pumpEventQueue();
          sessionCurrent = false;
          channelFactory.lastChannel.simulateMessage(
            jsonEncode(<dynamic>['EVENT', 'sub', kind0.toJson()]),
          );
          await future;

          expect(hasProfileWrites, isEmpty);
          expect(discoveredProfileEvents, isEmpty);
        },
      );

      test(
        'skips caching when the session changes after the result is reported',
        () async {
          final channelFactory = FakeWebSocketChannelFactory();
          final kind0 = buildSignedKind0Event();

          final future = buildOrchestrator(
            profileCheckChannelFactory: channelFactory,
            profileCheckIndexerUrl: indexerUrl,
            onHasExistingProfile: (hasProfile) {
              hasProfileWrites.add(hasProfile);
              sessionCurrent = false;
            },
          ).checkExistingProfile(testPubkey);

          await pumpEventQueue();
          channelFactory.lastChannel.simulateMessage(
            jsonEncode(<dynamic>['EVENT', 'sub', kind0.toJson()]),
          );
          await future;

          expect(hasProfileWrites, equals([true]));
          expect(discoveredProfileEvents, isEmpty);
        },
      );

      test('uses an opaque subscription id for the profile check', () async {
        final channelFactory = FakeWebSocketChannelFactory();

        final future = buildOrchestrator(
          profileCheckChannelFactory: channelFactory,
          profileCheckIndexerUrl: indexerUrl,
        ).checkExistingProfile(testPubkey);

        await pumpEventQueue();
        final request = jsonDecode(
          channelFactory.lastChannel.sentFrames.single as String,
        ) as List<dynamic>;
        final subscriptionId = request[1] as String;
        channelFactory.lastChannel.simulateMessage(
          jsonEncode(<dynamic>['EOSE', subscriptionId]),
        );
        await future;

        expect(subscriptionId, hasLength(16));
        expect(RegExp(r'^[0-9a-z]{16}$').hasMatch(subscriptionId), isTrue);
      });

      test(
        'generates a different id for each profile check',
        () async {
          final channelFactory = FakeWebSocketChannelFactory();

          final firstFuture = buildOrchestrator(
            profileCheckChannelFactory: channelFactory,
            profileCheckIndexerUrl: indexerUrl,
          ).checkExistingProfile(testPubkey);
          await pumpEventQueue();
          final firstRequest = jsonDecode(
            channelFactory.createdChannels[0].sentFrames.single as String,
          ) as List<dynamic>;
          final firstId = firstRequest[1] as String;
          channelFactory.createdChannels[0].simulateMessage(
            jsonEncode(<dynamic>['EOSE', firstId]),
          );
          await firstFuture;

          final secondFuture = buildOrchestrator(
            profileCheckChannelFactory: channelFactory,
            profileCheckIndexerUrl: indexerUrl,
          ).checkExistingProfile(testPubkey);
          await pumpEventQueue();
          final secondRequest = jsonDecode(
            channelFactory.createdChannels[1].sentFrames.single as String,
          ) as List<dynamic>;
          final secondId = secondRequest[1] as String;
          channelFactory.createdChannels[1].simulateMessage(
            jsonEncode(<dynamic>['EOSE', secondId]),
          );
          await secondFuture;

          expect(firstId, isNot(equals(secondId)));
        },
      );

      test(
        'reports false when the indexer returns EOSE with no event',
        () async {
          final channelFactory = FakeWebSocketChannelFactory();

          final future = buildOrchestrator(
            profileCheckChannelFactory: channelFactory,
            profileCheckIndexerUrl: indexerUrl,
          ).checkExistingProfile(testPubkey);

          await pumpEventQueue();
          channelFactory.lastChannel.simulateMessage(
            jsonEncode(<dynamic>['EOSE', 'sub']),
          );
          await future;

          expect(hasProfileWrites, equals([false]));
        },
      );

      test(
        'reports false when the indexer connection cannot be established',
        () async {
          final channelFactory = FakeWebSocketChannelFactory(
            readyError: Exception('handshake failed'),
          );

          await buildOrchestrator(
            profileCheckChannelFactory: channelFactory,
            profileCheckIndexerUrl: indexerUrl,
          ).checkExistingProfile(testPubkey);

          expect(hasProfileWrites, equals([false]));
        },
      );

      test(
        'reports nothing when the connection fails for a stale session',
        () async {
          final channelFactory = FakeWebSocketChannelFactory(
            readyError: Exception('handshake failed'),
          );
          sessionCurrent = false;

          await buildOrchestrator(
            profileCheckChannelFactory: channelFactory,
            profileCheckIndexerUrl: indexerUrl,
          ).checkExistingProfile(testPubkey);

          expect(channelFactory.createdChannels, hasLength(1));
          expect(hasProfileWrites, isEmpty);
        },
      );
    });

    group('connectToFallbackRelays', () {
      test('pushes the safe fallback set through the external callback', () {
        buildOrchestrator().connectToFallbackRelays(testPubkey);

        expect(externalRelayCalls, hasLength(1));
        expect(externalRelayCalls.single.$1, equals(testPubkey));
        expect(
          externalRelayCalls.single.$2,
          equals(IndexerRelayConfig.safeFallbackRelays),
        );
      });

      test(
        'pushes the tagged DM inbox relays without reporting user relays',
        () {
          buildOrchestrator().connectToDmInboxRelays(testPubkey);

          expect(externalRelayCalls, hasLength(1));
          expect(externalRelayCalls.single.$1, equals(testPubkey));
          expect(
            externalRelayCalls.single.$2,
            equals(IndexerRelayConfig.dmInboxTaggedRelays),
          );
          expect(userRelaysWrites, isEmpty);
        },
      );
    });
  });
}
