import 'dart:async';

import 'package:clock/clock.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/nip19/nip19.dart';
import 'package:openvine/config/zendesk_config.dart';
import 'package:openvine/observability/crash_reporter.dart';
import 'package:openvine/services/nip98_auth_service.dart';
import 'package:openvine/services/zendesk_support_service.dart';

import '../helpers/test_pubkeys.dart';

const _rawNsec =
    'nsec1qqqsyrhq4p4d8hf40q7tlujzw87hqhz9axhfnm35s2a3u3rrnwsq9sp5p6';
const _rawNcryptsec = 'ncryptsec1qqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqq';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const MethodChannel channel = MethodChannel('com.openvine/zendesk_support');

  setUp(() {
    ZendeskSupportService.resetForTesting();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  // The setUp above only protects this file. Under the merged VGV isolate the
  // statics and the mock handler outlive it, so a later suite would see
  // Zendesk as initialized and answering `createTicket` — which flips
  // ContentReportingService's delivery from localOnly to reached.
  tearDown(() {
    ZendeskSupportService.resetForTesting();
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  group('ZendeskSupportService.initialize', () {
    test('returns false when credentials empty', () async {
      final result = await ZendeskSupportService.initialize(
        appId: '',
        clientId: '',
        zendeskUrl: '',
      );

      expect(result, false);
      expect(ZendeskSupportService.isAvailable, false);
    });

    test('returns true when native initialization succeeds', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (MethodCall call) async {
            if (call.method == 'initialize') {
              expect(call.arguments['appId'], 'test_app_id');
              expect(call.arguments['clientId'], 'test_client_id');
              expect(call.arguments['zendeskUrl'], 'https://test.zendesk.com');
              return true;
            }
            return null;
          });

      final result = await ZendeskSupportService.initialize(
        appId: 'test_app_id',
        clientId: 'test_client_id',
        zendeskUrl: 'https://test.zendesk.com',
      );

      expect(result, true);
      expect(ZendeskSupportService.isAvailable, true);
    });

    test('returns false when native initialization fails', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (MethodCall call) async {
            if (call.method == 'initialize') {
              throw PlatformException(code: 'INIT_FAILED', message: 'Failed');
            }
            return null;
          });

      final result = await ZendeskSupportService.initialize(
        appId: 'test',
        clientId: 'test',
        zendeskUrl: 'https://test.zendesk.com',
      );

      expect(result, false);
      expect(ZendeskSupportService.isAvailable, false);
    });

    test('a repeat call keeps a successful initialization', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (MethodCall call) async {
            if (call.method == 'initialize') return true;
            return null;
          });

      await ZendeskSupportService.initialize(
        appId: 'test',
        clientId: 'test',
        zendeskUrl: 'https://test.zendesk.com',
      );

      final second = await ZendeskSupportService.initialize(
        appId: 'test',
        clientId: 'test',
        zendeskUrl: 'https://test.zendesk.com',
      );

      // Completing the initialization gate twice used to throw out of
      // initialize() and, on the way through the catch-all, reset
      // _initialized on an SDK that had just come up fine.
      expect(second, true);
      expect(ZendeskSupportService.isAvailable, true);
    });
  });

  group('structured support form identity', () {
    for (final (name, submit) in <(String, Future<bool> Function())>[
      (
        'bug report',
        () => ZendeskSupportService.createStructuredBugReport(
          subject: 'Upload failed',
          description: 'The progress bar stopped.',
          reportId: 'test-report',
          appVersion: '1.0.0',
          deviceInfo: const {},
        ),
      ),
      (
        'feature request',
        () => ZendeskSupportService.createFeatureRequest(
          subject: 'Drag to reorder',
          description: 'Let me change the order of these items.',
        ),
      ),
    ]) {
      test(
        'cancels a $name when its account changes during SDK startup',
        () async {
          final started = Completer<void>();
          final initialize = Completer<bool>();
          var tickets = 0;
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
              .setMockMethodCallHandler(channel, (call) async {
                if (call.method == 'initialize') {
                  started.complete();
                  return initialize.future;
                }
                if (call.method == 'setAnonymousIdentity') return true;
                if (call.method == 'createTicket') {
                  tickets++;
                  return true;
                }
                return null;
              });
          ZendeskSupportService.configure(
            appId: 'test-app',
            clientId: 'test-client',
            zendeskUrl: 'https://example.test',
          );
          ZendeskSupportService.setUserIdentity(npub: 'first-test-account');
          final submitted = submit();
          await started.future;
          ZendeskSupportService.setUserIdentity(npub: 'second-test-account');
          initialize.complete(true);

          expect(await submitted, isFalse);
          expect(tickets, 0);
          expect(await submit(), isTrue);
          expect(tickets, 1);
        },
      );
    }

    test(
      'keeps a form when the signer is replaced during SDK startup',
      () async {
        final started = Completer<void>();
        final initialize = Completer<bool>();
        var tickets = 0;
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (call) async {
              if (call.method == 'initialize') {
                started.complete();
                return initialize.future;
              }
              if (call.method == 'createTicket') tickets++;
              return true;
            });
        ZendeskSupportService.configure(
          appId: 'test-app',
          clientId: 'test-client',
          zendeskUrl: 'https://example.test',
        );
        ZendeskSupportService.setTestHooks(
          jwtIdentityRefresh: ({
            required nip98Service,
            required relayManagerUrl,
          }) async => true,
        );
        ZendeskSupportService.setUserIdentity(
          npub: Nip19.encodePubKey(syntheticTestPubkey),
        );
        ZendeskSupportService.storeAuthContext(
          nip98Service: _FakeNip98AuthService(),
          relayManagerUrl: 'https://relay.example.test',
        );

        final submitted = ZendeskSupportService.createFeatureRequest(
          subject: 'Drag to reorder',
          description: 'Let me change the order of these items.',
          userPubkey: syntheticTestPubkey,
        );
        await started.future;
        ZendeskSupportService.storeAuthContext(
          nip98Service: _FakeNip98AuthService(),
          relayManagerUrl: 'https://relay.example.test',
        );
        initialize.complete(true);

        expect(await submitted, isTrue);
        expect(tickets, 1);
      },
    );

    test('cancels a form when its account signs out', () async {
      final started = Completer<void>();
      final initialize = Completer<bool>();
      var tickets = 0;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (call) async {
            if (call.method == 'initialize') {
              started.complete();
              return initialize.future;
            }
            if (call.method == 'createTicket') tickets++;
            return true;
          });
      ZendeskSupportService.configure(
        appId: 'test-app',
        clientId: 'test-client',
        zendeskUrl: 'https://example.test',
      );
      ZendeskSupportService.setUserIdentity(
        npub: Nip19.encodePubKey(syntheticTestPubkey),
      );

      final submitted = ZendeskSupportService.createFeatureRequest(
        subject: 'Drag to reorder',
        description: 'Let me change the order of these items.',
        userPubkey: syntheticTestPubkey,
      );
      await started.future;
      final cleared = ZendeskSupportService.clearUserIdentity();
      initialize.complete(true);

      expect(await submitted, isFalse);
      await cleared;
      expect(tickets, 0);
    });
  });

  group('ZendeskSupportService.configure (lazy init)', () {
    test(
      'does not invoke native initialize until a support action runs',
      () async {
        final calls = <String>[];
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (MethodCall call) async {
              calls.add(call.method);
              if (call.method == 'initialize') return true;
              if (call.method == 'setAnonymousIdentity') return true;
              if (call.method == 'showTicketList') return true;
              return null;
            });

        final configured = ZendeskSupportService.configure(
          appId: 'lazy_app',
          clientId: 'lazy_client',
          zendeskUrl: 'https://lazy.zendesk.com',
        );

        expect(configured, isTrue);
        expect(calls, isEmpty);
        expect(ZendeskSupportService.isAvailable, isFalse);

        final opened = await ZendeskSupportService.showTicketListScreen();

        expect(opened, isTrue);
        expect(ZendeskSupportService.isAvailable, isTrue);
        expect(
          calls,
          equals([
            'initialize',
            'clearUserIdentity',
            'setAnonymousIdentity',
            'showTicketList',
          ]),
        );
      },
    );

    test(
      'deduplicates concurrent lazy initialization across support calls',
      () async {
        var initCalls = 0;
        final gate = Completer<void>();
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (MethodCall call) async {
              if (call.method == 'initialize') {
                initCalls++;
                await gate.future;
                return true;
              }
              if (call.method == 'setAnonymousIdentity') return true;
              if (call.method == 'showTicketList') return true;
              return null;
            });

        ZendeskSupportService.configure(
          appId: 'lazy_app',
          clientId: 'lazy_client',
          zendeskUrl: 'https://lazy.zendesk.com',
        );

        final first = ZendeskSupportService.showTicketListScreen();
        final second = ZendeskSupportService.showTicketListScreen();
        await pumpEventQueue();
        expect(initCalls, 1);

        gate.complete();
        final results = await Future.wait([first, second]);
        expect(results, equals([true, true]));
        expect(initCalls, 1);
      },
    );

    test('returns false and unlocks gate when credentials are empty', () async {
      final configured = ZendeskSupportService.configure(
        appId: '',
        clientId: '',
        zendeskUrl: '',
      );

      expect(configured, isFalse);
      expect(ZendeskSupportService.isAvailable, isFalse);
      expect(await ZendeskSupportService.showTicketListScreen(), isFalse);
    });

    test(
      'wakes callers waiting before configure() and initializes lazily',
      () async {
        final calls = <String>[];
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (MethodCall call) async {
              calls.add(call.method);
              if (call.method == 'initialize') return true;
              if (call.method == 'clearUserIdentity') return true;
              if (call.method == 'setAnonymousIdentity') return true;
              if (call.method == 'showTicketList') return true;
              return null;
            });

        final opening = ZendeskSupportService.showTicketListScreen();
        await pumpEventQueue();
        expect(calls, isEmpty);

        final configured = ZendeskSupportService.configure(
          appId: 'lazy_app',
          clientId: 'lazy_client',
          zendeskUrl: 'https://lazy.zendesk.com',
        );
        expect(configured, isTrue);

        expect(await opening, isTrue);
        expect(ZendeskSupportService.isAvailable, isTrue);
        expect(calls, containsAllInOrder(['initialize', 'showTicketList']));
      },
    );

    test(
      'retries lazy native initialization after a transient failure',
      () async {
        var initAttempts = 0;
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (MethodCall call) async {
              if (call.method == 'initialize') {
                initAttempts++;
                if (initAttempts == 1) {
                  throw PlatformException(
                    code: 'NO_CONTROLLER',
                    message: 'Root view controller unavailable',
                  );
                }
                return true;
              }
              if (call.method == 'clearUserIdentity') return true;
              if (call.method == 'setAnonymousIdentity') return true;
              if (call.method == 'showTicketList') return true;
              return null;
            });

        ZendeskSupportService.configure(
          appId: 'lazy_app',
          clientId: 'lazy_client',
          zendeskUrl: 'https://lazy.zendesk.com',
        );

        expect(await ZendeskSupportService.showTicketListScreen(), isFalse);
        expect(ZendeskSupportService.isAvailable, isFalse);
        expect(initAttempts, 1);

        expect(await ZendeskSupportService.showTicketListScreen(), isTrue);
        expect(ZendeskSupportService.isAvailable, isTrue);
        expect(initAttempts, 2);
      },
    );

    test(
      'clears persisted native identity on first lazy init after logout',
      () async {
        final calls = <String>[];
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (MethodCall call) async {
              calls.add(call.method);
              if (call.method == 'initialize') return true;
              if (call.method == 'clearUserIdentity') return true;
              if (call.method == 'setAnonymousIdentity') return true;
              if (call.method == 'showNewTicket') return true;
              return null;
            });

        ZendeskSupportService.configure(
          appId: 'lazy_app',
          clientId: 'lazy_client',
          zendeskUrl: 'https://lazy.zendesk.com',
        );

        // Logout before native SDK ever initialized.
        await ZendeskSupportService.clearUserIdentity();
        expect(calls, isEmpty);

        final opened = await ZendeskSupportService.showNewTicketScreen();

        expect(opened, isTrue);
        expect(
          calls,
          containsAllInOrder([
            'initialize',
            'clearUserIdentity',
            'showNewTicket',
          ]),
        );
      },
    );

    test(
      'showNewTicketScreen falls back to anonymous user info under lazy init '
      'when JWT refresh fails',
      () async {
        final calls = <String>[];
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (MethodCall call) async {
              calls.add(call.method);
              if (call.method == 'initialize') return true;
              if (call.method == 'setUserIdentity') return true;
              if (call.method == 'showNewTicket') return true;
              return null;
            });

        ZendeskSupportService.configure(
          appId: 'lazy_app',
          clientId: 'lazy_client',
          zendeskUrl: 'https://lazy.zendesk.com',
        );
        ZendeskSupportService.setUserIdentity(
          npub: Nip19.encodePubKey('a' * 64),
          displayName: 'Account A',
        );
        ZendeskSupportService.storeAuthContext(
          nip98Service: _FakeNip98AuthService(),
          relayManagerUrl: 'https://relay.example',
        );

        final opened = await ZendeskSupportService.showNewTicketScreen();

        expect(opened, isTrue);
        expect(
          calls,
          containsAllInOrder([
            'initialize',
            'setUserIdentity',
            'showNewTicket',
          ]),
        );
      },
    );

    test(
      'replaces native identity on same-session account switch when JWT fails',
      () async {
        final calls = <MethodCall>[];
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (MethodCall call) async {
              calls.add(call);
              return true;
            });

        await ZendeskSupportService.initialize(
          appId: 'app',
          clientId: 'client',
          zendeskUrl: 'https://test.zendesk.com',
        );
        ZendeskSupportService.setUserIdentity(
          npub: Nip19.encodePubKey('a' * 64),
          displayName: 'User A',
        );
        ZendeskSupportService.storeAuthContext(
          nip98Service: _FakeNip98AuthService(),
          relayManagerUrl: 'https://relay.example',
        );
        ZendeskSupportService.setTestHooks(
          jwtIdentityRefresh: ({
            required Nip98AuthService nip98Service,
            required String relayManagerUrl,
          }) async => true,
        );
        expect(await ZendeskSupportService.showTicketListScreen(), isTrue);

        // Switch directly to User B without AuthState.unauthenticated and
        // fail JWT refresh. Native identity must be overwritten with User B
        // before creating a ticket so it cannot file under User A's JWT.
        ZendeskSupportService.setUserIdentity(
          npub: Nip19.encodePubKey('b' * 64),
          displayName: 'User B',
        );
        ZendeskSupportService.setTestHooks(
          jwtIdentityRefresh: ({
            required Nip98AuthService nip98Service,
            required String relayManagerUrl,
          }) async => false,
        );
        calls.clear();

        final outcome = await ZendeskSupportService.createTicketWithOutcome(
          subject: 'Switched account ticket',
          description: 'Must not use User A identity',
        );

        expect(outcome, ZendeskTicketOutcome.created);
        expect(
          calls.map((c) => c.method).toList(),
          equals(['setUserIdentity', 'createTicket']),
        );
        expect((calls.first.arguments as Map)['name'], 'User B');
      },
    );

    test(
      'createStructuredBugReport and createFeatureRequest lazily initialize '
      'native SDK after configure()',
      () async {
        final calls = <String>[];
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (MethodCall call) async {
              calls.add(call.method);
              return true;
            });

        ZendeskSupportService.configure(
          appId: 'lazy_app',
          clientId: 'lazy_client',
          zendeskUrl: 'https://lazy.zendesk.com',
        );
        ZendeskSupportService.setUserIdentity(
          npub: Nip19.encodePubKey('c' * 64),
          displayName: 'Reporter',
        );

        final bugSent = await ZendeskSupportService.createStructuredBugReport(
          subject: 'Lazy bug',
          description: 'Bug desc',
          reportId: 'rep-1',
          appVersion: '1.0.42+1000',
          deviceInfo: {'platform': 'ios'},
        );
        final featureSent = await ZendeskSupportService.createFeatureRequest(
          subject: 'Lazy feature',
          description: 'Feature desc',
        );

        expect(bugSent, isTrue);
        expect(featureSent, isTrue);
        expect(calls.where((m) => m == 'initialize').length, 1);
        expect(calls.where((m) => m == 'createTicket').length, 2);
      },
    );

    test(
      'fails closed on cold-start lazy init when both JWT and anonymous '
      'identity setup fail',
      () async {
        final calls = <String>[];
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (MethodCall call) async {
              calls.add(call.method);
              if (call.method == 'initialize') return true;
              if (call.method == 'setUserIdentity') {
                throw PlatformException(code: 'ERR', message: 'set failed');
              }
              if (call.method == 'clearUserIdentity') return true;
              return true;
            });

        ZendeskSupportService.configure(
          appId: 'lazy_app',
          clientId: 'lazy_client',
          zendeskUrl: 'https://lazy.zendesk.com',
        );
        ZendeskSupportService.setUserIdentity(
          npub: Nip19.encodePubKey('d' * 64),
          displayName: 'User D',
        );
        ZendeskSupportService.storeAuthContext(
          nip98Service: _FakeNip98AuthService(),
          relayManagerUrl: 'https://relay.example',
        );

        expect(await ZendeskSupportService.showNewTicketScreen(), isFalse);
        expect(await ZendeskSupportService.showTicketListScreen(), isFalse);
        expect(
          await ZendeskSupportService.createTicketWithOutcome(
            subject: 'Should fail closed',
            description: 'Cannot risk prior session identity',
          ),
          ZendeskTicketOutcome.failed,
        );
        expect(calls, isNot(contains('showNewTicket')));
        expect(calls, isNot(contains('showTicketList')));
        expect(calls, isNot(contains('createTicket')));
      },
    );

    test(
      'concurrent caller waits for post-init clearUserIdentity before '
      'invoking native SDK',
      () async {
        final clearStarted = Completer<void>();
        final releaseClear = Completer<void>();
        final calls = <String>[];
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (MethodCall call) async {
              calls.add(call.method);
              if (call.method == 'initialize') return true;
              if (call.method == 'clearUserIdentity') {
                if (!clearStarted.isCompleted) clearStarted.complete();
                await releaseClear.future;
                return true;
              }
              return true;
            });

        ZendeskSupportService.configure(
          appId: 'lazy_app',
          clientId: 'lazy_client',
          zendeskUrl: 'https://lazy.zendesk.com',
        );
        await ZendeskSupportService.clearUserIdentity();

        final first = ZendeskSupportService.showTicketListScreen();
        await clearStarted.future;

        // Second caller arrives after native `initialize` returned true, while
        // post-init `clearUserIdentity` is still in flight.
        final second = ZendeskSupportService.showTicketListScreen();
        await pumpEventQueue();
        expect(calls, isNot(contains('showTicketList')));

        releaseClear.complete();
        expect(await Future.wait([first, second]), equals([true, true]));
        expect(
          calls.indexOf('clearUserIdentity'),
          lessThan(calls.indexOf('showTicketList')),
        );
      },
    );

    test(
      'proactively sets anonymous identity after logout and re-login when '
      'JWT fails',
      () async {
        final calls = <String>[];
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (MethodCall call) async {
              calls.add(call.method);
              return true;
            });

        await ZendeskSupportService.initialize(
          appId: 'app',
          clientId: 'client',
          zendeskUrl: 'https://test.zendesk.com',
        );
        ZendeskSupportService.setUserIdentity(
          npub: Nip19.encodePubKey('a' * 64),
          displayName: 'User A',
        );
        await ZendeskSupportService.clearUserIdentity();

        ZendeskSupportService.setUserIdentity(
          npub: Nip19.encodePubKey('b' * 64),
          displayName: 'User B',
        );
        ZendeskSupportService.storeAuthContext(
          nip98Service: _FakeNip98AuthService(),
          relayManagerUrl: 'https://relay.example',
        );
        calls.clear();

        expect(await ZendeskSupportService.showNewTicketScreen(), isTrue);
        expect(calls, equals(['setUserIdentity', 'showNewTicket']));
      },
    );

    test(
      'disarms repeated lazy native init attempts on MissingPluginException',
      () async {
        var initAttempts = 0;
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (MethodCall call) async {
              if (call.method == 'initialize') {
                initAttempts++;
                throw MissingPluginException('No native Zendesk plugin');
              }
              return null;
            });

        ZendeskSupportService.configure(
          appId: 'lazy_app',
          clientId: 'lazy_client',
          zendeskUrl: 'https://lazy.zendesk.com',
        );

        expect(await ZendeskSupportService.showTicketListScreen(), isFalse);
        expect(await ZendeskSupportService.showTicketListScreen(), isFalse);
        expect(initAttempts, 1);
      },
    );
  });

  group('ZendeskSupportService initialization gate', () {
    // The deferred startup phase kicks off initialize() without awaiting it,
    // so the auth listener can reach these identity calls while the native
    // handshake is still in flight. Both must wait for it rather than read a
    // transiently false _initialized and give up.
    test('setJwtIdentity waits for an in-flight initialization', () async {
      final nativeStarted = Completer<void>();
      final handshake = Completer<void>();
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (MethodCall call) async {
            if (call.method == 'initialize') {
              nativeStarted.complete();
              await handshake.future;
              return true;
            }
            return null;
          });

      final nip98Service = _RecordingNip98AuthService();

      final initialization = ZendeskSupportService.initialize(
        appId: 'test',
        clientId: 'test',
        zendeskUrl: 'https://test.zendesk.com',
      );

      await nativeStarted.future;
      final identity = ZendeskSupportService.setJwtIdentity(
        nip98Service: nip98Service,
        relayManagerUrl: 'https://test-relay.divine.video',
      );
      await pumpEventQueue();
      expect(nip98Service.createAuthTokenCalls, 0);
      handshake.complete();
      await identity;
      await initialization;

      // Reaching token creation is the observable: bailing at the
      // not-initialized check would leave this at zero.
      expect(nip98Service.createAuthTokenCalls, 1);
    });

    test(
      'setAnonymousIdentityWithUserInfo waits for an in-flight initialization',
      () async {
        final nativeStarted = Completer<void>();
        final handshake = Completer<void>();
        var userIdentityCalls = 0;
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (MethodCall call) async {
              if (call.method == 'initialize') {
                nativeStarted.complete();
                await handshake.future;
                return true;
              }
              if (call.method == 'setUserIdentity') {
                userIdentityCalls++;
                return true;
              }
              return null;
            });

        ZendeskSupportService.setUserIdentity(
          npub: 'npub1testuser',
          displayName: 'Test User',
        );

        final initialization = ZendeskSupportService.initialize(
          appId: 'test',
          clientId: 'test',
          zendeskUrl: 'https://test.zendesk.com',
        );

        await nativeStarted.future;
        final identity =
            ZendeskSupportService.setAnonymousIdentityWithUserInfo();
        await pumpEventQueue();
        expect(userIdentityCalls, 0);
        handshake.complete();
        final identitySet = await identity;
        await initialization;

        // This is the identity the JWT upgrade is allowed to fall back to, so
        // losing the startup race here leaves a logged-in reporter with no
        // Zendesk identity at all.
        expect(identitySet, true);
        expect(userIdentityCalls, 1);
      },
    );

    test(
      'setAnonymousIdentity waits for an in-flight initialization',
      () async {
        final nativeStarted = Completer<void>();
        final handshake = Completer<void>();
        var anonymousIdentityCalls = 0;
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (MethodCall call) async {
              if (call.method == 'initialize') {
                nativeStarted.complete();
                await handshake.future;
                return true;
              }
              if (call.method == 'setAnonymousIdentity') {
                anonymousIdentityCalls++;
                return true;
              }
              return null;
            });

        final initialization = ZendeskSupportService.initialize(
          appId: 'test',
          clientId: 'test',
          zendeskUrl: 'https://test.zendesk.com',
        );

        await nativeStarted.future;
        final identity = ZendeskSupportService.setAnonymousIdentity();
        await pumpEventQueue();
        expect(anonymousIdentityCalls, 0);
        handshake.complete();
        final identitySet = await identity;
        await initialization;

        expect(identitySet, true);
        expect(anonymousIdentityCalls, 1);
      },
    );
  });

  group('ZendeskSupportService.showNewTicketScreen', () {
    test('returns false when not initialized', () async {
      await ZendeskSupportService.initialize(
        appId: '',
        clientId: '',
        zendeskUrl: '',
      );
      final result = await ZendeskSupportService.showNewTicketScreen();

      expect(result, false);
    });

    test('passes parameters correctly to native', () async {
      // Initialize first
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (MethodCall call) async {
            if (call.method == 'initialize') return true;
            if (call.method == 'showNewTicket') {
              expect(call.arguments['subject'], 'Test Subject');
              expect(call.arguments['description'], 'Test Description');
              expect(call.arguments['tags'], ['tag1', 'tag2']);
              return null;
            }
            return null;
          });

      await ZendeskSupportService.initialize(
        appId: 'test',
        clientId: 'test',
        zendeskUrl: 'https://test.zendesk.com',
      );

      final result = await ZendeskSupportService.showNewTicketScreen(
        subject: 'Test Subject',
        description: 'Test Description',
        tags: ['tag1', 'tag2'],
      );

      expect(result, true);
    });

    test('handles PlatformException gracefully', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (MethodCall call) async {
            if (call.method == 'initialize') return true;
            if (call.method == 'showNewTicket') {
              throw PlatformException(code: 'SHOW_FAILED', message: 'Failed');
            }
            return null;
          });

      await ZendeskSupportService.initialize(
        appId: 'test',
        clientId: 'test',
        zendeskUrl: 'https://test.zendesk.com',
      );

      final result = await ZendeskSupportService.showNewTicketScreen();

      expect(result, false);
    });

    test('retries with anonymous identity when NO_IDENTITY error', () async {
      var showNewTicketCallCount = 0;
      var setUserIdentityCalled = false;

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (MethodCall call) async {
            if (call.method == 'initialize') return true;
            if (call.method == 'setUserIdentity') {
              setUserIdentityCalled = true;
              return true;
            }
            if (call.method == 'showNewTicket') {
              showNewTicketCallCount++;
              if (showNewTicketCallCount == 1) {
                throw PlatformException(
                  code: 'NO_IDENTITY',
                  message: 'Set an identity before showing Zendesk UI',
                );
              }
              return null;
            }
            return null;
          });

      await ZendeskSupportService.initialize(
        appId: 'test',
        clientId: 'test',
        zendeskUrl: 'https://test.zendesk.com',
      );

      ZendeskSupportService.setUserIdentity(
        npub:
            'npub1test1234567890abcdef1234567890abcdef'
            '1234567890abcdef1234',
        displayName: 'Test User',
      );

      final result = await ZendeskSupportService.showNewTicketScreen();

      expect(result, isTrue);
      expect(showNewTicketCallCount, 2);
      expect(setUserIdentityCalled, isTrue);
    });

    test('returns false when NO_IDENTITY retry also fails', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (MethodCall call) async {
            if (call.method == 'initialize') return true;
            if (call.method == 'setUserIdentity') return true;
            if (call.method == 'showNewTicket') {
              throw PlatformException(
                code: 'NO_IDENTITY',
                message: 'Set an identity before showing Zendesk UI',
              );
            }
            return null;
          });

      await ZendeskSupportService.initialize(
        appId: 'test',
        clientId: 'test',
        zendeskUrl: 'https://test.zendesk.com',
      );

      ZendeskSupportService.setUserIdentity(
        npub:
            'npub1test1234567890abcdef1234567890abcdef'
            '1234567890abcdef1234',
        displayName: 'Test User',
      );

      final result = await ZendeskSupportService.showNewTicketScreen();

      expect(result, isFalse);
    });
  });

  group('ZendeskSupportService user-facing initialization gate', () {
    test('showNewTicketScreen waits for an in-flight initialization', () async {
      final initializationRelease = Completer<void>();
      var showNewTicketCalls = 0;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (MethodCall call) async {
            if (call.method == 'initialize') {
              await initializationRelease.future;
              return true;
            }
            if (call.method == 'showNewTicket') showNewTicketCalls++;
            return null;
          });

      final initialization = ZendeskSupportService.initialize(
        appId: 'test',
        clientId: 'test',
        zendeskUrl: 'https://test.zendesk.com',
      );
      final opening = ZendeskSupportService.showNewTicketScreen();
      await pumpEventQueue();

      expect(showNewTicketCalls, 0);
      initializationRelease.complete();

      expect(await opening, isTrue);
      await initialization;
      expect(showNewTicketCalls, 1);
    });

    test(
      'showTicketListScreen waits for an in-flight initialization',
      () async {
        final initializationRelease = Completer<void>();
        var showTicketListCalls = 0;
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (MethodCall call) async {
              if (call.method == 'initialize') {
                await initializationRelease.future;
                return true;
              }
              if (call.method == 'showTicketList') showTicketListCalls++;
              return null;
            });

        final initialization = ZendeskSupportService.initialize(
          appId: 'test',
          clientId: 'test',
          zendeskUrl: 'https://test.zendesk.com',
        );
        final opening = ZendeskSupportService.showTicketListScreen();
        await pumpEventQueue();

        expect(showTicketListCalls, 0);
        initializationRelease.complete();

        expect(await opening, isTrue);
        await initialization;
        expect(showTicketListCalls, 1);
      },
    );

    test('createTicket waits for an in-flight initialization', () async {
      final initializationRelease = Completer<void>();
      var createTicketCalls = 0;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (MethodCall call) async {
            if (call.method == 'initialize') {
              await initializationRelease.future;
              return true;
            }
            if (call.method == 'createTicket') {
              createTicketCalls++;
              return true;
            }
            return null;
          });

      final initialization = ZendeskSupportService.initialize(
        appId: 'test',
        clientId: 'test',
        zendeskUrl: 'https://test.zendesk.com',
      );
      final creation = ZendeskSupportService.createTicket(
        subject: 'Subject',
        description: 'Description',
      );
      await pumpEventQueue();

      expect(createTicketCalls, 0);
      initializationRelease.complete();

      expect(await creation, isTrue);
      await initialization;
      expect(createTicketCalls, 1);
    });
  });

  group('ZendeskSupportService.showTicketListScreen', () {
    test('returns false when not initialized', () async {
      await ZendeskSupportService.initialize(
        appId: '',
        clientId: '',
        zendeskUrl: '',
      );
      final result = await ZendeskSupportService.showTicketListScreen();

      expect(result, false);
    });

    test('calls native method when initialized', () async {
      var showTicketListCalled = false;

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (MethodCall call) async {
            if (call.method == 'initialize') return true;
            if (call.method == 'showTicketList') {
              showTicketListCalled = true;
              return null;
            }
            return null;
          });

      await ZendeskSupportService.initialize(
        appId: 'test',
        clientId: 'test',
        zendeskUrl: 'https://test.zendesk.com',
      );

      final result = await ZendeskSupportService.showTicketListScreen();

      expect(result, true);
      expect(showTicketListCalled, true);
    });

    test('sets a plain anonymous identity without cached user info', () async {
      final calls = <String>[];

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (MethodCall call) async {
            calls.add(call.method);
            if (call.method == 'initialize') return true;
            return null;
          });

      await ZendeskSupportService.initialize(
        appId: 'test',
        clientId: 'test',
        zendeskUrl: 'https://test.zendesk.com',
      );

      final result = await ZendeskSupportService.showTicketListScreen();

      expect(result, isTrue);
      expect(
        calls,
        containsAllInOrder(['setAnonymousIdentity', 'showTicketList']),
      );
    });

    test('retries with anonymous identity when NO_IDENTITY error', () async {
      var showTicketListCallCount = 0;
      var setUserIdentityCalled = false;

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (MethodCall call) async {
            if (call.method == 'initialize') return true;
            if (call.method == 'setUserIdentity') {
              setUserIdentityCalled = true;
              return true;
            }
            if (call.method == 'showTicketList') {
              showTicketListCallCount++;
              if (showTicketListCallCount == 1) {
                throw PlatformException(
                  code: 'NO_IDENTITY',
                  message: 'Set an identity before showing Zendesk UI',
                );
              }
              return null;
            }
            return null;
          });

      await ZendeskSupportService.initialize(
        appId: 'test',
        clientId: 'test',
        zendeskUrl: 'https://test.zendesk.com',
      );

      // Set user identity so anonymous fallback has name/email
      ZendeskSupportService.setUserIdentity(
        npub:
            'npub1test1234567890abcdef1234567890abcdef'
            '1234567890abcdef1234',
        displayName: 'Test User',
      );

      final result = await ZendeskSupportService.showTicketListScreen();

      expect(result, isTrue);
      expect(showTicketListCallCount, 2);
      expect(setUserIdentityCalled, isTrue);
    });

    test('returns false when NO_IDENTITY retry also fails', () async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (MethodCall call) async {
            if (call.method == 'initialize') return true;
            if (call.method == 'setUserIdentity') return true;
            if (call.method == 'showTicketList') {
              throw PlatformException(
                code: 'NO_IDENTITY',
                message: 'Set an identity before showing Zendesk UI',
              );
            }
            return null;
          });

      await ZendeskSupportService.initialize(
        appId: 'test',
        clientId: 'test',
        zendeskUrl: 'https://test.zendesk.com',
      );

      ZendeskSupportService.setUserIdentity(
        npub:
            'npub1test1234567890abcdef1234567890abcdef'
            '1234567890abcdef1234',
        displayName: 'Test User',
      );

      final result = await ZendeskSupportService.showTicketListScreen();

      expect(result, isFalse);
    });
  });

  group('ZendeskSupportService.setUserIdentity', () {
    test('uses NIP-05 as email when available', () {
      ZendeskSupportService.setUserIdentity(
        displayName: 'Test User',
        nip05: 'testuser@example.com',
        npub: 'npub1testtesttesttesttesttesttesttesttesttesttesttesttesttest',
      );

      expect(ZendeskSupportService.userName, 'Test User');
      expect(ZendeskSupportService.userEmail, 'testuser@example.com');
    });

    test('uses full npub as email when NIP-05 not available', () {
      const testNpub =
          'npub1abcdef1234567890abcdef1234567890abcdef1234567890abcdef12345';
      ZendeskSupportService.setUserIdentity(npub: testNpub);

      // CRITICAL: Uses full npub for unique user identification
      // Email format: {npub}@divine.video
      expect(ZendeskSupportService.userEmail, '$testNpub@divine.video');
    });

    test('uses full npub as name when no displayName or NIP-05', () {
      const testNpub =
          'npub1abcdefghijklmnopqrstuvwxyz0123456789abcdefghijklmnopqrstuv';
      ZendeskSupportService.setUserIdentity(npub: testNpub);

      // CRITICAL: Uses full npub (never truncated) for traceability
      expect(ZendeskSupportService.userName, testNpub);
    });

    test('returns true even when native SDK not initialized', () {
      final result = ZendeskSupportService.setUserIdentity(
        displayName: 'Test',
        nip05: 'test@example.com',
        npub: 'npub1test',
      );

      expect(result, true);
    });

    test('stores npub correctly', () {
      ZendeskSupportService.setUserIdentity(
        displayName: 'Test',
        npub: 'npub1test',
      );

      expect(ZendeskSupportService.userNpub, 'npub1test');
    });
  });

  group('ZendeskSupportService.clearUserIdentity', () {
    test('calls native method when initialized', () async {
      var clearIdentityCalled = false;

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (MethodCall call) async {
            if (call.method == 'initialize') return true;
            if (call.method == 'clearUserIdentity') {
              clearIdentityCalled = true;
              return null;
            }
            return null;
          });

      await ZendeskSupportService.initialize(
        appId: 'test',
        clientId: 'test',
        zendeskUrl: 'https://test.zendesk.com',
      );

      await ZendeskSupportService.clearUserIdentity();

      expect(clearIdentityCalled, true);
    });
  });

  group('ZendeskSupportService.createTicket', () {
    test('returns false when not initialized', () async {
      await ZendeskSupportService.initialize(
        appId: '',
        clientId: '',
        zendeskUrl: '',
      );
      final result = await ZendeskSupportService.createTicket(
        subject: 'Test',
        description: 'Test description',
      );

      expect(result, false);
    });

    test('passes parameters correctly to native', () async {
      String? capturedSubject;
      String? capturedDescription;
      List<dynamic>? capturedTags;

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (MethodCall call) async {
            if (call.method == 'initialize') return true;
            if (call.method == 'createTicket') {
              capturedSubject = call.arguments['subject'] as String?;
              capturedDescription = call.arguments['description'] as String?;
              capturedTags = call.arguments['tags'] as List<dynamic>?;
              return true;
            }
            return null;
          });

      await ZendeskSupportService.initialize(
        appId: 'test',
        clientId: 'test',
        zendeskUrl: 'https://test.zendesk.com',
      );

      await ZendeskSupportService.createTicket(
        subject: 'Bug Report',
        description: 'Something broke',
        tags: ['mobile', 'bug'],
      );

      expect(capturedSubject, 'Bug Report');
      expect(capturedDescription, 'Something broke');
      expect(capturedTags, ['mobile', 'bug']);
    });

    test('sanitizes public ticket fields before native submission', () async {
      Map<String, dynamic>? capturedArgs;

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (MethodCall call) async {
            if (call.method == 'initialize') return true;
            if (call.method == 'createTicket') {
              capturedArgs = Map<String, dynamic>.from(call.arguments as Map);
              return true;
            }
            return null;
          });

      await ZendeskSupportService.initialize(
        appId: 'test',
        clientId: 'test',
        zendeskUrl: 'https://test.zendesk.com',
      );

      await ZendeskSupportService.createTicket(
        subject: 'Bug $_rawNsec',
        description: 'Description $_rawNcryptsec and liz@example.com',
        customFields: [
          {'id': 123, 'value': 'Field $_rawNsec'},
        ],
      );

      expect(capturedArgs, isNotNull);
      final customFields = capturedArgs!['customFields'] as List<dynamic>;
      final customField = customFields.single as Map<dynamic, dynamic>;

      expect(capturedArgs!['subject'], isNot(contains(_rawNsec)));
      expect(capturedArgs!['description'], isNot(contains(_rawNcryptsec)));
      expect(capturedArgs!['description'], isNot(contains('liz@example.com')));
      expect(customField['value'], isNot(contains(_rawNsec)));
      expect(capturedArgs!['subject'], contains('[REDACTED]'));
      expect(capturedArgs!['description'], contains('[REDACTED]'));
      expect(customField['value'], contains('[REDACTED]'));
    });
  });

  group('ZendeskSupportService.createTicket attachmentPaths', () {
    setUp(() async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (MethodCall call) async {
            if (call.method == 'initialize') return true;
            return null;
          });
      await ZendeskSupportService.initialize(
        appId: 'test',
        clientId: 'test',
        zendeskUrl: 'https://test.zendesk.com',
      );
    });

    test('includes attachmentPaths when provided', () async {
      Map<String, dynamic>? capturedArgs;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (MethodCall call) async {
            if (call.method == 'createTicket') {
              capturedArgs = Map<String, dynamic>.from(call.arguments as Map);
              return true;
            }
            return null;
          });

      await ZendeskSupportService.createTicket(
        subject: 'Test',
        description: 'Test desc',
        attachmentPaths: ['/tmp/img1.jpg', '/tmp/img2.jpg'],
      );

      expect(capturedArgs, isNotNull);
      expect(capturedArgs!['attachmentPaths'], [
        '/tmp/img1.jpg',
        '/tmp/img2.jpg',
      ]);
    });

    test('omits attachmentPaths when null', () async {
      Map<String, dynamic>? capturedArgs;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (MethodCall call) async {
            if (call.method == 'createTicket') {
              capturedArgs = Map<String, dynamic>.from(call.arguments as Map);
              return true;
            }
            return null;
          });

      await ZendeskSupportService.createTicket(
        subject: 'Test',
        description: 'Test desc',
      );

      expect(capturedArgs, isNotNull);
      expect(capturedArgs!.containsKey('attachmentPaths'), false);
    });

    test('omits attachmentPaths when empty list', () async {
      Map<String, dynamic>? capturedArgs;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (MethodCall call) async {
            if (call.method == 'createTicket') {
              capturedArgs = Map<String, dynamic>.from(call.arguments as Map);
              return true;
            }
            return null;
          });

      await ZendeskSupportService.createTicket(
        subject: 'Test',
        description: 'Test desc',
        attachmentPaths: [],
      );

      expect(capturedArgs, isNotNull);
      expect(capturedArgs!.containsKey('attachmentPaths'), false);
    });

    test(
      'throws a sanitized attachment upload exception on upload failure',
      () async {
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (MethodCall call) async {
              if (call.method == 'createTicket') {
                throw PlatformException(
                  code: 'UPLOAD_FAILED',
                  message: 'File not found: /private/var/mobile/Containers/Data/Application/foo.jpg',
                );
              }
              return null;
            });

        await expectLater(
          () => ZendeskSupportService.createTicket(
            subject: 'Test',
            description: 'Test desc',
            attachmentPaths: ['/tmp/img1.jpg'],
          ),
          throwsA(isA<ZendeskAttachmentUploadException>()),
        );
      },
    );
  });

  group('ZendeskSupportService.createTicket native failure', () {
    late CrashReporter originalCrashReporter;
    late _RecordingCrashReporter crashReporter;
    late List<MethodCall> calls;

    // Answers every `createTicket` with [failures] in order, then success.
    Future<void> initializeWithCreateTicketFailures(
      List<PlatformException> failures,
    ) async {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (MethodCall call) async {
            calls.add(call);
            if (call.method == 'createTicket') {
              final attempt = calls
                  .where((c) => c.method == 'createTicket')
                  .length;
              if (attempt <= failures.length) throw failures[attempt - 1];
            }
            return true;
          });
      await ZendeskSupportService.initialize(
        appId: 'test',
        clientId: 'test',
        zendeskUrl: 'https://test.zendesk.com',
      );
      ZendeskSupportService.setUserIdentity(
        npub: 'npub1test1234567890abcdef1234567890abcdef1234567890abcdef1234',
        displayName: 'Test User',
      );
    }

    int createTicketCalls() =>
        calls.where((c) => c.method == 'createTicket').length;

    setUp(() {
      calls = [];
      crashReporter = _RecordingCrashReporter();
      originalCrashReporter = ZendeskSupportService.crashlytics;
      ZendeskSupportService.crashlytics = crashReporter;
      // Without a REST API token the SDK is the only delivery path, which is
      // the release-build case these tests pin.
      expect(
        ZendeskConfig.isRestApiConfigured,
        isFalse,
        reason:
            'ZENDESK_API_TOKEN is defined, so the REST fallback would run '
            'instead of the report these tests pin; run without it.',
      );
    });

    tearDown(() => ZendeskSupportService.crashlytics = originalCrashReporter);

    test('retries with anonymous identity when Android reports an '
        'authentication failure', () async {
      await initializeWithCreateTicketFailures([
        PlatformException(
          code: 'CREATE_FAILED',
          message: 'Response body was null, failed to auth user.',
          details: {'status': 400, 'networkError': false, 'authFailed': true},
        ),
      ]);

      final result = await ZendeskSupportService.createTicket(
        subject: 'Content Report',
        description: 'Test report',
      );

      expect(result, isTrue);
      expect(createTicketCalls(), 2);
      expect(
        calls.map((c) => c.method),
        ['initialize', 'createTicket', 'setUserIdentity', 'createTicket'],
      );
      expect(crashReporter.reasons, isEmpty);
    });

    test('reports a rejected ticket with its code and status', () async {
      await initializeWithCreateTicketFailures([
        PlatformException(
          code: 'CREATE_FAILED',
          message: 'Unprocessable Entity',
          details: {'status': 422, 'networkError': false, 'authFailed': false},
        ),
      ]);

      final result = await ZendeskSupportService.createTicket(
        subject: 'Content Report',
        description: 'Test report',
      );

      expect(result, isFalse);
      expect(createTicketCalls(), 1);
      expect(crashReporter.reasons, ['zendesk_sdk_create_failed']);
      expect(
        crashReporter.errors.single.toString(),
        contains('CREATE_FAILED (HTTP 422)'),
      );
      expect(crashReporter.logs.single, contains('Unprocessable Entity'));
    });

    test('reports the anonymous retry failure, not the authentication '
        'failure that led to it', () async {
      await initializeWithCreateTicketFailures([
        PlatformException(
          code: 'CREATE_FAILED',
          message: 'Response body was null, failed to auth user.',
          details: {'status': 400, 'networkError': false, 'authFailed': true},
        ),
        PlatformException(
          code: 'CREATE_FAILED',
          message: 'Unprocessable Entity',
          details: {'status': 422, 'networkError': false, 'authFailed': false},
        ),
      ]);

      final result = await ZendeskSupportService.createTicket(
        subject: 'Content Report',
        description: 'Test report',
      );

      expect(result, isFalse);
      expect(createTicketCalls(), 2);
      expect(crashReporter.reasons, ['zendesk_sdk_create_failed']);
      expect(
        crashReporter.errors.single.toString(),
        contains('CREATE_FAILED (HTTP 422)'),
      );
      expect(crashReporter.logs.single, contains('Unprocessable Entity'));
      expect(crashReporter.logs.single, isNot(contains('failed to auth user')));
    });

    test('keeps a network failure out of crash reports', () async {
      await initializeWithCreateTicketFailures([
        PlatformException(
          code: 'CREATE_FAILED',
          message: 'Unable to resolve host',
          details: {'status': -1, 'networkError': true, 'authFailed': false},
        ),
      ]);

      final result = await ZendeskSupportService.createTicket(
        subject: 'Content Report',
        description: 'Test report',
      );

      expect(result, isFalse);
      expect(createTicketCalls(), 1);
      expect(crashReporter.reasons, isEmpty);
    });

    test('redacts an email from the reported SDK reason', () async {
      await initializeWithCreateTicketFailures([
        PlatformException(
          code: 'CREATE_FAILED',
          message: 'Requester reporter@example.com is invalid',
        ),
      ]);

      await ZendeskSupportService.createTicket(
        subject: 'Content Report',
        description: 'Test report',
      );

      expect(crashReporter.logs.single, contains('is invalid'));
      expect(
        crashReporter.logs.single,
        isNot(contains('reporter@example.com')),
      );
      expect(crashReporter.errors.single.toString(), contains('is invalid'));
      expect(
        crashReporter.errors.single.toString(),
        isNot(contains('reporter@example.com')),
      );
    });

    group('outcome', () {
      // A retry service gives up on a refused ticket and keeps retrying the
      // rest, so a status in the wrong bucket either loses a ticket or retries
      // one forever.
      for (final (status, outcome) in [
        (400, ZendeskTicketOutcome.rejected),
        (403, ZendeskTicketOutcome.rejected),
        (422, ZendeskTicketOutcome.rejected),
        (408, ZendeskTicketOutcome.failed),
        (429, ZendeskTicketOutcome.failed),
        (500, ZendeskTicketOutcome.failed),
        (503, ZendeskTicketOutcome.failed),
      ]) {
        test('is ${outcome.name} for an HTTP $status', () async {
          await initializeWithCreateTicketFailures([
            PlatformException(
              code: 'CREATE_FAILED',
              message: 'HTTP $status',
              details: {
                'status': status,
                'networkError': false,
                'authFailed': false,
              },
            ),
          ]);

          final result = await ZendeskSupportService.createTicketWithOutcome(
            subject: 'Content Report',
            description: 'Test report',
          );

          expect(result, outcome);
        });
      }

      test('is failed, not rejected, for the 400 the Android SDK sends when '
          'it cannot authenticate', () async {
        const authFailure = {
          'status': 400,
          'networkError': false,
          'authFailed': true,
        };
        await initializeWithCreateTicketFailures([
          PlatformException(
            code: 'CREATE_FAILED',
            message: 'Response body was null, failed to auth user.',
            details: authFailure,
          ),
          PlatformException(
            code: 'CREATE_FAILED',
            message: 'Response body was null, failed to auth user.',
            details: authFailure,
          ),
        ]);

        final result = await ZendeskSupportService.createTicketWithOutcome(
          subject: 'Content Report',
          description: 'Test report',
        );

        expect(result, ZendeskTicketOutcome.failed);
      });

      test('is failed for a network error', () async {
        await initializeWithCreateTicketFailures([
          PlatformException(
            code: 'CREATE_FAILED',
            message: 'Unable to resolve host',
            details: {'status': -1, 'networkError': true, 'authFailed': false},
          ),
        ]);

        final result = await ZendeskSupportService.createTicketWithOutcome(
          subject: 'Content Report',
          description: 'Test report',
        );

        expect(result, ZendeskTicketOutcome.failed);
      });
    });
  });

  // Zendesk Android SDK 5.1.2 on an SDK app set up for JWT, as its
  // ZendeskAccessInterceptor and Support.provider() behave: an anonymous
  // identity is refused with a synthetic 400 and the SDK clears its stored
  // identity, a token the JWT endpoint rejects fails without clearing it, and
  // with no identity the bridge answers NO_IDENTITY.
  group('ZendeskSupportService.createTicket on a JWT SDK app', () {
    late List<String> calls;
    late String? sdkIdentity;
    late bool sdkAcceptsJwt;
    late bool refreshSucceeds;
    late bool Function(int refresh) zendeskAcceptsToken;
    late DateTime now;
    var refreshes = 0;

    setUp(() async {
      calls = [];
      sdkIdentity = null;
      sdkAcceptsJwt = false;
      refreshSucceeds = true;
      zendeskAcceptsToken = (_) => true;
      now = DateTime.utc(2026, 11, 19, 17);
      refreshes = 0;

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (MethodCall call) async {
            calls.add(call.method);
            switch (call.method) {
              case 'setUserIdentity':
                sdkIdentity = 'anonymous';
                return true;
              case 'createTicket':
                switch (sdkIdentity) {
                  case null:
                    throw PlatformException(
                      code: 'NO_IDENTITY',
                      message: 'Set an identity before creating a ticket',
                    );
                  case 'anonymous':
                    sdkIdentity = null;
                    throw PlatformException(
                      code: 'CREATE_FAILED',
                      message:
                          'The expected type of authentication is jwt. '
                          'The local identity is present.\n'
                          'The local identity is anonymous.',
                      details: {
                        'status': 400,
                        'networkError': false,
                        'authFailed': true,
                        'expectedAuth': 'jwt',
                      },
                    );
                }
                if (!sdkAcceptsJwt) {
                  throw PlatformException(
                    code: 'CREATE_FAILED',
                    message: 'Response body was null, failed to auth user.',
                    details: {
                      'status': 400,
                      'networkError': false,
                      'authFailed': true,
                    },
                  );
                }
                return true;
            }
            return true;
          });

      ZendeskSupportService.setTestHooks(
        now: () => now,
        jwtIdentityRefresh:
            ({required nip98Service, required relayManagerUrl}) async {
              refreshes++;
              calls.add('refreshJwt');
              if (!refreshSucceeds) return false;
              sdkIdentity = 'jwt';
              sdkAcceptsJwt = zendeskAcceptsToken(refreshes);
              return true;
            },
      );
      await ZendeskSupportService.initialize(
        appId: 'test',
        clientId: 'test',
        zendeskUrl: 'https://test.zendesk.com',
      );
      ZendeskSupportService.setUserIdentity(
        npub: 'npub1test1234567890abcdef1234567890abcdef1234567890abcdef1234',
        displayName: 'Test User',
      );
      ZendeskSupportService.storeAuthContext(
        nip98Service: _FakeNip98AuthService(),
        relayManagerUrl: 'https://test-relay.divine.video',
      );
      calls.clear();
    });

    Future<bool> createReportTicket() => ZendeskSupportService.createTicket(
      subject: 'Content Report',
      description: 'Test report',
    );

    test('retries a rejected JWT with a fresh one, not an anonymous identity '
        'the app refuses', () async {
      // The first pre-auth token is refused by the JWT endpoint.
      zendeskAcceptsToken = (refresh) => refresh > 1;

      final created = await createReportTicket();

      expect(created, isTrue);
      expect(calls, [
        'refreshJwt',
        'createTicket',
        'refreshJwt',
        'createTicket',
      ]);
    });

    test('sets a JWT again when the SDK dropped the one it was given '
        'moments ago', () async {
      expect(await createReportTicket(), isTrue);
      // A 401 makes the SDK clear its stored identity.
      sdkIdentity = null;
      now = now.add(const Duration(minutes: 1));
      calls.clear();

      final created = await createReportTicket();

      expect(created, isTrue);
      expect(calls, ['createTicket', 'refreshJwt', 'createTicket']);
    });

    test('does not fall back to an anonymous identity when the app expects '
        'JWT and none can be set', () async {
      refreshSucceeds = false;
      await ZendeskSupportService.setAnonymousIdentityWithUserInfo();
      calls.clear();

      final created = await createReportTicket();

      expect(created, isFalse);
      expect(calls, ['refreshJwt', 'createTicket', 'refreshJwt']);
    });
  });

  // Zendesk iOS SDK (ZendeskCoreSDK 5.0, SupportProvidersSDK 9.0) on an SDK
  // app set up for JWT, in the shapes the iOS bridge reports them: an
  // anonymous identity fails the identity check (303) and the SDK keeps it, a
  // token the JWT endpoint rejects fails the token exchange, and a ticket
  // Zendesk refuses answers with its HTTP status.
  group('ZendeskSupportService.createTicket on an iOS JWT SDK app', () {
    late List<String> calls;
    late String sdkIdentity;
    late bool sdkAcceptsJwt;
    late int? refusedWithStatus;
    late bool Function(int refresh) refreshSucceeds;
    late bool Function(int refresh) zendeskAcceptsToken;
    late CrashReporter originalCrashReporter;
    late _RecordingCrashReporter crashReporter;
    var refreshes = 0;

    PlatformException createFailed(
      String message,
      Map<String, Object> details,
    ) => PlatformException(
      code: 'CREATE_FAILED',
      message: message,
      details: {'networkError': false, ...details},
    );

    setUp(() async {
      calls = [];
      sdkIdentity = 'anonymous';
      sdkAcceptsJwt = false;
      refusedWithStatus = null;
      refreshSucceeds = (_) => true;
      zendeskAcceptsToken = (_) => true;
      refreshes = 0;
      crashReporter = _RecordingCrashReporter();
      originalCrashReporter = ZendeskSupportService.crashlytics;
      ZendeskSupportService.crashlytics = crashReporter;
      expect(
        ZendeskConfig.isRestApiConfigured,
        isFalse,
        reason:
            'ZENDESK_API_TOKEN is defined, so the REST fallback would run '
            'instead of the report these tests pin; run without it.',
      );

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (MethodCall call) async {
            calls.add(call.method);
            switch (call.method) {
              case 'setUserIdentity':
                sdkIdentity = 'anonymous';
                return true;
              case 'createTicket':
                if (sdkIdentity == 'anonymous') {
                  throw createFailed(
                    'The configured authentication type and the Identity '
                    "type do not match. Can't authenticate.",
                    {
                      'status': -1,
                      'authFailed': true,
                      'errorDomain': 'com.zendesk.core.identity',
                      'errorCode': 303,
                      'identity': 'anonymous',
                      'expectedAuth': 'jwt',
                    },
                  );
                }
                if (!sdkAcceptsJwt) {
                  throw createFailed('Default error description', {
                    'status': 401,
                    'authFailed': true,
                    'errorDomain': 'com.zendesk.sdk.core',
                    'errorCode': 1000,
                    'identity': 'jwt',
                    'expectedAuth': 'jwt',
                  });
                }
                final status = refusedWithStatus;
                if (status != null) {
                  throw createFailed('unprocessable entity', {
                    'status': status,
                    'authFailed': false,
                    'errorDomain': 'com.zendesk.sdk',
                    'errorCode': status,
                    'identity': 'jwt',
                  });
                }
                return true;
            }
            return true;
          });

      ZendeskSupportService.setTestHooks(
        jwtIdentityRefresh:
            ({required nip98Service, required relayManagerUrl}) async {
              refreshes++;
              calls.add('refreshJwt');
              if (!refreshSucceeds(refreshes)) return false;
              sdkIdentity = 'jwt';
              sdkAcceptsJwt = zendeskAcceptsToken(refreshes);
              return true;
            },
      );
      await ZendeskSupportService.initialize(
        appId: 'test',
        clientId: 'test',
        zendeskUrl: 'https://test.zendesk.com',
      );
      ZendeskSupportService.setUserIdentity(
        npub: 'npub1test1234567890abcdef1234567890abcdef1234567890abcdef1234',
        displayName: 'Test User',
      );
      ZendeskSupportService.storeAuthContext(
        nip98Service: _FakeNip98AuthService(),
        relayManagerUrl: 'https://test-relay.divine.video',
      );
      calls.clear();
    });

    tearDown(() => ZendeskSupportService.crashlytics = originalCrashReporter);

    Future<ZendeskTicketOutcome> createReportTicket() =>
        ZendeskSupportService.createTicketWithOutcome(
          subject: 'Content Report',
          description: 'Test report',
        );

    test('retries the anonymous sign-in identity with a fresh JWT', () async {
      // The refresh before the ticket fails, so the SDK still holds the
      // anonymous identity set at sign-in.
      refreshSucceeds = (refresh) => refresh > 1;

      final outcome = await createReportTicket();

      expect(outcome, ZendeskTicketOutcome.created);
      expect(calls, [
        'refreshJwt',
        'createTicket',
        'refreshJwt',
        'createTicket',
      ]);
      expect(crashReporter.errors, isEmpty);
    });

    test('retries a JWT the token exchange rejects with a fresh one', () async {
      zendeskAcceptsToken = (refresh) => refresh > 1;

      final outcome = await createReportTicket();

      expect(outcome, ZendeskTicketOutcome.created);
      expect(calls, [
        'refreshJwt',
        'createTicket',
        'refreshJwt',
        'createTicket',
      ]);
    });

    test('reports which identity the app refused when no JWT can be set, '
        'without retrying the anonymous identity it refuses', () async {
      refreshSucceeds = (_) => false;

      final outcome = await createReportTicket();

      expect(outcome, ZendeskTicketOutcome.failed);
      expect(calls, ['refreshJwt', 'createTicket', 'refreshJwt']);
      expect(
        crashReporter.errors.single.toString(),
        contains(
          'CREATE_FAILED (com.zendesk.core.identity 303, identity anonymous, '
          'expects jwt): The configured authentication type and the '
          'Identity type do not match.',
        ),
      );
    });

    test(
      'gives up on a ticket Zendesk refuses and reports its status',
      () async {
        refusedWithStatus = 422;

        final outcome = await createReportTicket();

        expect(outcome, ZendeskTicketOutcome.rejected);
        expect(calls, ['refreshJwt', 'createTicket']);
        expect(
          crashReporter.errors.single.toString(),
          contains(
            'CREATE_FAILED (HTTP 422, com.zendesk.sdk 422, identity jwt)',
          ),
        );
      },
    );

    test(
      'reports a failure the outbox keeps retrying once per session',
      () async {
        refreshSucceeds = (_) => false;

        expect(await createReportTicket(), ZendeskTicketOutcome.failed);
        expect(await createReportTicket(), ZendeskTicketOutcome.failed);

        expect(crashReporter.errors, hasLength(1));
        expect(crashReporter.logs, hasLength(2));
      },
    );
  });

  group('ZendeskSupportService identity consistency', () {
    test('same npub produces same synthetic email', () {
      const testNpub =
          'npub1consistent1234567890abcdef1234567890abcdef1234567890ab';

      ZendeskSupportService.setUserIdentity(
        displayName: 'User 1',
        npub: testNpub,
      );
      final email1 = ZendeskSupportService.userEmail;

      ZendeskSupportService.setUserIdentity(
        displayName: 'User 2',
        npub: testNpub,
      );
      final email2 = ZendeskSupportService.userEmail;

      expect(email1, email2);
    });

    test('different npubs produce different synthetic emails', () {
      ZendeskSupportService.setUserIdentity(
        npub: 'npub1user1aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
      );
      final email1 = ZendeskSupportService.userEmail;

      ZendeskSupportService.setUserIdentity(
        npub: 'npub1user2bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb',
      );
      final email2 = ZendeskSupportService.userEmail;

      expect(email1, isNot(email2));
    });
  });

  group('ZendeskSupportService.createStructuredBugReport fallback', () {
    test('uses native SDK when initialized', () async {
      var createTicketCalled = false;
      String? capturedSubject;
      List<dynamic>? capturedCustomFields;

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (MethodCall call) async {
            if (call.method == 'initialize') return true;
            if (call.method == 'createTicket') {
              createTicketCalled = true;
              capturedSubject = call.arguments['subject'] as String?;
              capturedCustomFields =
                  call.arguments['customFields'] as List<dynamic>?;
              return true;
            }
            return null;
          });

      await ZendeskSupportService.initialize(
        appId: 'test',
        clientId: 'test',
        zendeskUrl: 'https://test.zendesk.com',
      );

      final result = await ZendeskSupportService.createStructuredBugReport(
        subject: 'Test Bug',
        description: 'Something broke',
        reportId: 'test-report-123',
        appVersion: '1.0.0+42',
        deviceInfo: {'platform': 'ios', 'version': '17.0', 'model': 'iPhone'},
        stepsToReproduce: '1. Tap button\n2. See crash',
        expectedBehavior: 'Should not crash',
      );

      expect(result, isTrue);
      expect(createTicketCalled, isTrue);
      expect(capturedSubject, 'Test Bug');
      // Verify custom fields include platform, OS version, build number
      expect(capturedCustomFields, isNotNull);
      final fieldIds = capturedCustomFields!
          .map((f) => (f as Map)['id'])
          .toList();
      // Platform field
      expect(fieldIds, contains(14884176561807));
      // OS Version field
      expect(fieldIds, contains(14884157556111));
      // Build Number field
      expect(fieldIds, contains(14884184890511));
      // Steps to Reproduce field (optional, but provided)
      expect(fieldIds, contains(14677364166031));
      // Expected Behavior field (optional, but provided)
      expect(fieldIds, contains(14677341431695));
    });

    test('subject passes through without prefix modification', () async {
      String? capturedSubject;

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (MethodCall call) async {
            if (call.method == 'initialize') return true;
            if (call.method == 'createTicket') {
              capturedSubject = call.arguments['subject'] as String?;
              return true;
            }
            return null;
          });

      await ZendeskSupportService.initialize(
        appId: 'test',
        clientId: 'test',
        zendeskUrl: 'https://test.zendesk.com',
      );

      // Subject should be passed exactly as provided -- no "fix:" prefix
      await ZendeskSupportService.createStructuredBugReport(
        subject: 'Links not working in DMs',
        description: 'When I tap a link it does nothing',
        reportId: 'test-subject-001',
        appVersion: '1.0.7+497',
        deviceInfo: {'platform': 'ios'},
      );

      expect(capturedSubject, 'Links not working in DMs');
      expect(capturedSubject, isNot(startsWith('fix:')));
    });

    test(
      'includes aggregate local-storage diagnostics in the ticket',
      () async {
        String? capturedDescription;

        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (MethodCall call) async {
              if (call.method == 'initialize') return true;
              if (call.method == 'createTicket') {
                capturedDescription = call.arguments['description'] as String?;
                return true;
              }
              return null;
            });

        await ZendeskSupportService.initialize(
          appId: 'test',
          clientId: 'test',
          zendeskUrl: 'https://test.zendesk.com',
        );

        await ZendeskSupportService.createStructuredBugReport(
          subject: 'Drafts disappeared',
          description: 'The library is empty',
          reportId: 'test-local-storage-001',
          appVersion: '1.0.20+848',
          deviceInfo: {
            'platform': 'ios',
            'localStorage': {
              'databaseRecovery': {'outcome': 'recreatedKeyLoss'},
              'contentInventory': {
                'visibleDraftRows': 0,
                'foreignDraftRows': 4,
              },
            },
          },
        );

        expect(capturedDescription, contains('localStorage'));
        expect(capturedDescription, contains('recreatedKeyLoss'));
        expect(capturedDescription, contains('visibleDraftRows: 0'));
        expect(capturedDescription, contains('foreignDraftRows: 4'));
      },
    );

    test('subject with user-typed prefix is not double-prefixed', () async {
      String? capturedSubject;

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (MethodCall call) async {
            if (call.method == 'initialize') return true;
            if (call.method == 'createTicket') {
              capturedSubject = call.arguments['subject'] as String?;
              return true;
            }
            return null;
          });

      await ZendeskSupportService.initialize(
        appId: 'test',
        clientId: 'test',
        zendeskUrl: 'https://test.zendesk.com',
      );

      // If a user types "fix: something" it should pass through as-is
      await ZendeskSupportService.createStructuredBugReport(
        subject: 'fix: video upload stuck',
        description: 'Video stays at processing forever',
        reportId: 'test-subject-002',
        appVersion: '1.0.7+497',
        deviceInfo: {'platform': 'ios'},
      );

      expect(capturedSubject, 'fix: video upload stuck');
      expect(capturedSubject, isNot(startsWith('fix: fix:')));
    });

    test('redacts a credential in every assembled field', () async {
      // Each field is sanitized separately, so each needs its own evidence: a
      // mutation sweep found that subject, steps, device info, current screen
      // and the error summary were all unpinned while only the description
      // half of the assembly was covered.
      String? capturedDescription;
      String? capturedSubject;

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (MethodCall call) async {
            if (call.method == 'initialize') return true;
            if (call.method == 'createTicket') {
              capturedSubject = call.arguments['subject'] as String?;
              capturedDescription = call.arguments['description'] as String?;
              return true;
            }
            return null;
          });

      await ZendeskSupportService.initialize(
        appId: 'test',
        clientId: 'test',
        zendeskUrl: 'https://test.zendesk.com',
      );

      await ZendeskSupportService.createStructuredBugReport(
        subject: 'crash when password: SUBJECTSECRET',
        description: 'it broke, token: DESCRIPTIONSECRET',
        reportId: 'test-every-field-001',
        appVersion: '1.0.7+497',
        deviceInfo: {'platform': 'ios', 'sessionKey': 'DEVICESECRET'},
        stepsToReproduce: '1. paste api_key=STEPSSECRET',
        expectedBehavior: 'no secret=EXPECTEDSECRET in the ticket',
        currentScreen: 'CameraScreen?secret=SCREENSECRET',
        recentScreens: const [
          'home',
          'profile?token=RECENTSCREENSECRET',
        ],
        errorCounts: {'upload:password=COUNTSSECRET': 3},
        logsSummary: '[10:00] [ERROR] jwt: LOGSSECRET',
      );

      final payload = '$capturedSubject\n$capturedDescription';

      for (final secret in [
        'SUBJECTSECRET',
        'DESCRIPTIONSECRET',
        'DEVICESECRET',
        'STEPSSECRET',
        'EXPECTEDSECRET',
        'SCREENSECRET',
        'RECENTSCREENSECRET',
        'COUNTSSECRET',
        'LOGSSECRET',
      ]) {
        expect(payload, isNot(contains(secret)), reason: 'leaked $secret');
      }
      expect(capturedDescription, contains('**Recent Screens:** home'));
    });

    // Each contributed field is sanitized separately, and the containment that
    // buys is per field: a stray brace in any one of them must not reach the
    // fields printed after it. The assembled-blob pass in `createTicket` masks
    // a plain secret, so only this shape shows whether a given field's own
    // pass is doing anything - a mutation sweep found subject, steps and
    // current screen unpinned while only the description was covered.
    const fieldsUnderTest = [
      'subject',
      'description',
      'steps',
      'expected',
      'screen',
      'device',
      'errorCounts',
      'appVersion',
    ];

    for (final field in fieldsUnderTest) {
      test('a stray brace in $field cannot empty the whole report', () async {
        // `my password: {weird symbols` is how someone describes a login bug,
        // not an attack, and the field has no length limit below the cap.
        const poison = 'my password: {weird symbols and it died';
        String? capturedDescription;

        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (MethodCall call) async {
              if (call.method == 'initialize') return true;
              if (call.method == 'createTicket') {
                capturedDescription = call.arguments['description'] as String?;
                return true;
              }
              return null;
            });

        await ZendeskSupportService.initialize(
          appId: 'test',
          clientId: 'test',
          zendeskUrl: 'https://test.zendesk.com',
        );

        await ZendeskSupportService.createStructuredBugReport(
          subject: field == 'subject' ? poison : 'App crashes on upload',
          description: field == 'description' ? poison : 'it just dies',
          reportId: 'test-blast-radius-$field',
          // `appVersion` is machine-generated, so this case pins the
          // invariant that every assembled field is contained, not a reachable
          // leak - it is the field that would silently break containment if
          // someone later routed user text through it.
          appVersion: field == 'appVersion' ? poison : '1.0.7+497',
          // The device case carries a credential-*shaped key* with a
          // malformed value, not a poisoned ordinary value: the report renders
          // device info as `- **key:** value`, so only a composed-line pass
          // sees the key and the value together. A poisoned value alone is
          // caught by value-only sanitization and pins nothing.
          deviceInfo: {
            'platform': 'ios',
            if (field == 'device') 'password': '{oops',
            'version': '18.2',
          },
          stepsToReproduce: field == 'steps'
              ? poison
              : '1. open the app 2. tap record',
          expectedBehavior: field == 'expected' ? poison : 'it should upload',
          currentScreen: field == 'screen' ? poison : 'CameraScreen',
          errorCounts: {if (field == 'errorCounts') poison: 3},
          // A closing brace downstream is what an unclosed one reaches for,
          // and real logs are full of them (`Map.toString`). Without one the
          // collection branch never engages and this passes on the unquoted
          // fallback instead of the property it names.
          logsSummary:
              '[10:00] [ERROR] upload failed {code: 500}\n'
              '[10:01] [INFO] relay reconnected',
        );

        final description = capturedDescription!;
        expect(description, contains('[REDACTED]'));
        // Everything the poisoned field does not own survives.
        if (field != 'appVersion') {
          expect(description, contains('App Version: 1.0.7+497'));
        }
        expect(description, contains('ios'));
        // Printed after the device block, so it is the marker a malformed
        // device value would consume.
        expect(description, contains('18.2'));
        expect(description, contains('upload failed'));
        expect(description, contains('relay reconnected'));
        if (field != 'steps') {
          expect(description, contains('1. open the app 2. tap record'));
        }
        if (field != 'screen') {
          expect(description, contains('CameraScreen'));
        }
        if (field != 'expected') {
          expect(description, contains('it should upload'));
        }
      });
    }

    test('falls back to REST API when SDK not initialized', () async {
      // Reset _initialized by calling initialize with a handler that fails
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (MethodCall call) async {
            if (call.method == 'initialize') return false;
            return null;
          });

      await ZendeskSupportService.initialize(
        appId: 'test',
        clientId: 'test',
        zendeskUrl: 'https://test.zendesk.com',
      );

      // SDK not initialized → falls to REST API → but API token not configured
      // in test env, so returns false
      final result = await ZendeskSupportService.createStructuredBugReport(
        subject: 'Test Bug',
        description: 'Something broke',
        reportId: 'test-report-456',
        appVersion: '1.0.0+42',
        deviceInfo: {'platform': 'android', 'version': '14'},
      );

      // Without ZENDESK_API_TOKEN, REST API fallback returns false
      expect(result, isFalse);
    });

    test('extracts build number from appVersion correctly', () async {
      List<dynamic>? capturedCustomFields;

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (MethodCall call) async {
            if (call.method == 'initialize') return true;
            if (call.method == 'createTicket') {
              capturedCustomFields =
                  call.arguments['customFields'] as List<dynamic>?;
              return true;
            }
            return null;
          });

      await ZendeskSupportService.initialize(
        appId: 'test',
        clientId: 'test',
        zendeskUrl: 'https://test.zendesk.com',
      );

      await ZendeskSupportService.createStructuredBugReport(
        subject: 'Test',
        description: 'Test',
        reportId: 'test-789',
        appVersion: '2.1.0+99',
        deviceInfo: {'platform': 'ios', 'version': '18.0'},
      );

      // Verify build number extracted from "2.1.0+99" → "99"
      expect(capturedCustomFields, isNotNull);
      final buildField = capturedCustomFields!.firstWhere(
        (f) => (f as Map)['id'] == 14884184890511,
      );
      expect((buildField as Map)['value'], '99');
    });

    test('sanitizes feature request fields before native submission', () async {
      Map<String, dynamic>? capturedArgs;

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (MethodCall call) async {
            if (call.method == 'initialize') return true;
            if (call.method == 'createTicket') {
              capturedArgs = Map<String, dynamic>.from(call.arguments as Map);
              return true;
            }
            return null;
          });

      await ZendeskSupportService.initialize(
        appId: 'test',
        clientId: 'test',
        zendeskUrl: 'https://test.zendesk.com',
      );

      final result = await ZendeskSupportService.createFeatureRequest(
        subject: 'Feature $_rawNsec',
        description: 'Description $_rawNcryptsec',
        usefulness: 'Useful for liz@example.com',
        whenToUse: 'When importing $_rawNsec',
      );

      expect(result, isTrue);
      expect(capturedArgs, isNotNull);
      final customFields = capturedArgs!['customFields'] as List<dynamic>;
      final values = customFields
          .map((field) {
            return (field as Map<dynamic, dynamic>)['value'] as String;
          })
          .join('\n');

      expect(capturedArgs!['subject'], isNot(contains(_rawNsec)));
      expect(capturedArgs!['description'], isNot(contains(_rawNsec)));
      expect(capturedArgs!['description'], isNot(contains(_rawNcryptsec)));
      expect(capturedArgs!['description'], isNot(contains('liz@example.com')));
      expect(values, isNot(contains(_rawNsec)));
      expect(values, isNot(contains('liz@example.com')));
      expect(capturedArgs!['description'], contains('[REDACTED]'));
      expect(values, contains('[REDACTED]'));
    });

    test('sanitizes bug report fields before native submission', () async {
      Map<String, dynamic>? capturedArgs;

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (MethodCall call) async {
            if (call.method == 'initialize') return true;
            if (call.method == 'createTicket') {
              capturedArgs = Map<String, dynamic>.from(call.arguments as Map);
              return true;
            }
            return null;
          });

      await ZendeskSupportService.initialize(
        appId: 'test',
        clientId: 'test',
        zendeskUrl: 'https://test.zendesk.com',
      );

      final result = await ZendeskSupportService.createStructuredBugReport(
        subject: 'Crash $_rawNsec',
        description: 'Broke after importing $_rawNcryptsec',
        reportId: 'test-sanitize-001',
        appVersion: '1.0.0+42',
        deviceInfo: {'platform': 'ios', 'version': '17.0'},
        stepsToReproduce: 'Paste $_rawNsec',
        expectedBehavior: 'Mail liz@example.com',
        logsSummary: 'ERROR key=$_rawNsec',
      );

      expect(result, isTrue);
      expect(capturedArgs, isNotNull);
      final customFields = capturedArgs!['customFields'] as List<dynamic>;
      final stepsField = customFields.firstWhere(
        (f) => (f as Map)['id'] == 14677364166031,
      );
      final expectedField = customFields.firstWhere(
        (f) => (f as Map)['id'] == 14677341431695,
      );

      // The body concatenates subject, description, steps, expected and the
      // log summary, so one assertion covers every user-entered field on the
      // way into the publicly mirrored ticket.
      final description = capturedArgs!['description'] as String;
      expect(description, isNot(contains(_rawNsec)));
      expect(description, isNot(contains(_rawNcryptsec)));
      expect(description, isNot(contains('liz@example.com')));
      expect(description, contains('[REDACTED]'));
      expect(capturedArgs!['subject'], isNot(contains(_rawNsec)));
      expect(capturedArgs!['subject'], contains('[REDACTED]'));
      expect((stepsField as Map)['value'], isNot(contains(_rawNsec)));
      expect((expectedField as Map)['value'], isNot(contains('liz@example')));
    });
  });

  group('ZendeskSupportService.createFeatureRequest field isolation', () {
    tearDown(() {
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, null);
    });

    // Same containment property as the bug report builder, and the same
    // reason it needs one case per field: the assembled-blob pass in
    // `createTicket` masks a plain secret, so only the stray-brace shape shows
    // whether a given field's own pass does anything.
    const featureFields = ['subject', 'description', 'usefulness', 'whenToUse'];

    for (final field in featureFields) {
      test('a stray brace in $field cannot erase the others', () async {
        const poison = 'my password: {weird symbols and it died';
        String? capturedDescription;

        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (MethodCall call) async {
              if (call.method == 'initialize') return true;
              if (call.method == 'createTicket') {
                capturedDescription = call.arguments['description'] as String?;
                return true;
              }
              return null;
            });

        await ZendeskSupportService.initialize(
          appId: 'test',
          clientId: 'test',
          zendeskUrl: 'https://test.zendesk.com',
        );

        await ZendeskSupportService.createFeatureRequest(
          subject: field == 'subject' ? poison : 'Let me pin a vine',
          description: field == 'description' ? poison : 'it would help a lot',
          usefulness: field == 'usefulness'
              ? poison
              : 'I would use it daily {every morning}',
          whenToUse: field == 'whenToUse'
              ? poison
              : 'when I open the app {every morning}',
        );

        final description = capturedDescription!;

        expect(description, contains('[REDACTED]'));
        if (field != 'description') {
          expect(description, contains('it would help a lot'));
        }
        if (field != 'usefulness') {
          expect(description, contains('I would use it daily'));
        }
        if (field != 'whenToUse') {
          expect(description, contains('when I open the app'));
        }
      });
    }
  });

  group('ZendeskSupportService REST API', () {
    test('isRestApiAvailable returns false when token not configured', () {
      // ZendeskConfig uses String.fromEnvironment which defaults to ''
      // Without --dart-define, this will be empty
      expect(
        ZendeskConfig.apiToken.isEmpty || ZendeskConfig.isRestApiConfigured,
        isTrue,
      );
    });

    test('ZendeskConfig has default apiEmail configured', () {
      // The default email should be set for bug report submissions
      expect(ZendeskConfig.apiEmail, isNotEmpty);
      expect(ZendeskConfig.apiEmail, contains('@'));
    });

    test('createTicketViaApi returns false when API not configured', () async {
      // Without ZENDESK_API_TOKEN defined at compile time, this should return false
      final result = await ZendeskSupportService.createTicketViaApi(
        subject: 'Test Subject',
        description: 'Test Description',
      );

      // When API token is not configured, should return false
      expect(result, ZendeskConfig.isRestApiConfigured);
    });
  });

  group('storeAuthContext and JWT refresh', () {
    test('resetForTesting clears stored auth context', () {
      // storeAuthContext is a static setter -- we verify it's cleared by
      // checking that createTicket doesn't attempt a JWT refresh when
      // auth context is absent (no setJwtIdentity call in the channel log)
      ZendeskSupportService.resetForTesting();

      // After reset, auth context should be null -- createTicket should
      // skip _ensureFreshJwt and proceed directly to SDK (or return false
      // if not initialized)
      expect(ZendeskSupportService.isAvailable, false);
    });

    test(
      'createTicket without auth context still works (no refresh attempt)',
      () async {
        final methodCalls = <String>[];

        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (MethodCall call) async {
              methodCalls.add(call.method);
              if (call.method == 'initialize') return true;
              if (call.method == 'createTicket') return true;
              return null;
            });

        await ZendeskSupportService.initialize(
          appId: 'test',
          clientId: 'test',
          zendeskUrl: 'https://test.zendesk.com',
        );

        // No storeAuthContext called -- _ensureFreshJwt should be a no-op
        methodCalls.clear();

        final result = await ZendeskSupportService.createTicket(
          subject: 'Test',
          description: 'Test description',
        );

        expect(result, true);
        // Should NOT have called setJwtIdentity (no auth context stored)
        expect(methodCalls, ['createTicket']);
      },
    );

    test(
      'createTicket with auth context attempts JWT refresh before SDK call',
      () async {
        final methodCalls = <String>[];

        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (MethodCall call) async {
              methodCalls.add(call.method);
              if (call.method == 'initialize') return true;
              if (call.method == 'setJwtIdentity') return true;
              if (call.method == 'createTicket') return true;
              return null;
            });

        await ZendeskSupportService.initialize(
          appId: 'test',
          clientId: 'test',
          zendeskUrl: 'https://test.zendesk.com',
        );

        // Store auth context -- _ensureFreshJwt will attempt setJwtIdentity.
        // fetchPreAuthToken will fail (no real server), but _ensureFreshJwt
        // catches the error and proceeds. The important thing is createTicket
        // still succeeds afterward.
        ZendeskSupportService.storeAuthContext(
          nip98Service: _FakeNip98AuthService(),
          relayManagerUrl: 'https://test-relay.divine.video',
        );

        methodCalls.clear();

        final result = await ZendeskSupportService.createTicket(
          subject: 'Test',
          description: 'Test description',
        );

        // createTicket should succeed even though JWT refresh failed
        // (the refresh is best-effort, not blocking)
        expect(result, true);
        expect(methodCalls, contains('createTicket'));
      },
    );

    test('showNewTicketScreen without auth context skips refresh', () async {
      final methodCalls = <String>[];

      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(channel, (MethodCall call) async {
            methodCalls.add(call.method);
            if (call.method == 'initialize') return true;
            if (call.method == 'showNewTicket') return true;
            return null;
          });

      await ZendeskSupportService.initialize(
        appId: 'test',
        clientId: 'test',
        zendeskUrl: 'https://test.zendesk.com',
      );

      methodCalls.clear();

      final result = await ZendeskSupportService.showNewTicketScreen();

      expect(result, true);
      expect(methodCalls, ['showNewTicket']);
    });

    test(
      'showTicketListScreen without auth context sets anonymous identity',
      () async {
        final methodCalls = <String>[];

        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (MethodCall call) async {
              methodCalls.add(call.method);
              if (call.method == 'initialize') return true;
              if (call.method == 'showTicketList') return true;
              return null;
            });

        await ZendeskSupportService.initialize(
          appId: 'test',
          clientId: 'test',
          zendeskUrl: 'https://test.zendesk.com',
        );

        methodCalls.clear();

        final result = await ZendeskSupportService.showTicketListScreen();

        expect(result, true);
        expect(methodCalls, ['setAnonymousIdentity', 'showTicketList']);
      },
    );

    test(
      'showTicketListScreen falls back to anonymous identity when JWT refresh fails',
      () async {
        final methodCalls = <String>[];

        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (MethodCall call) async {
              methodCalls.add(call.method);
              if (call.method == 'initialize') return true;
              if (call.method == 'setUserIdentity') return true;
              if (call.method == 'showTicketList') return true;
              return null;
            });

        await ZendeskSupportService.initialize(
          appId: 'test',
          clientId: 'test',
          zendeskUrl: 'https://test.zendesk.com',
        );
        ZendeskSupportService.setUserIdentity(
          npub: 'npub1fallback1234567890abcdef1234567890abcdef1234567890abcdef',
          displayName: 'Fallback User',
        );
        ZendeskSupportService.storeAuthContext(
          nip98Service: _FakeNip98AuthService(),
          relayManagerUrl: 'https://relay-manager.divine.video',
        );

        methodCalls.clear();

        final result = await ZendeskSupportService.showTicketListScreen();

        expect(result, isTrue);
        expect(methodCalls, ['setUserIdentity', 'showTicketList']);
      },
    );

    test(
      'showTicketListScreen reuses a recent JWT refresh for consecutive calls',
      () async {
        final methodCalls = <String>[];
        var refreshCallCount = 0;
        final now = DateTime.utc(2026, 3, 24, 12);

        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (MethodCall call) async {
              methodCalls.add(call.method);
              if (call.method == 'initialize') return true;
              if (call.method == 'showTicketList') return true;
              return null;
            });

        await ZendeskSupportService.initialize(
          appId: 'test',
          clientId: 'test',
          zendeskUrl: 'https://test.zendesk.com',
        );

        ZendeskSupportService.storeAuthContext(
          nip98Service: _FakeNip98AuthService(),
          relayManagerUrl: 'https://relay-manager.divine.video',
        );
        ZendeskSupportService.setTestHooks(
          now: () => now,
          jwtIdentityRefresh:
              ({
                required Nip98AuthService nip98Service,
                required String relayManagerUrl,
              }) async {
                refreshCallCount++;
                return true;
              },
        );

        methodCalls.clear();

        final firstResult = await ZendeskSupportService.showTicketListScreen();
        final secondResult = await ZendeskSupportService.showTicketListScreen();

        expect(firstResult, isTrue);
        expect(secondResult, isTrue);
        expect(refreshCallCount, 1);
        expect(methodCalls.where((m) => m == 'showTicketList').length, 2);
      },
    );

    test(
      'showTicketListScreen refreshes again once cached JWT is stale',
      () async {
        var refreshCallCount = 0;
        var now = DateTime.utc(2026, 3, 24, 12);

        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (MethodCall call) async {
              if (call.method == 'initialize') return true;
              if (call.method == 'showTicketList') return true;
              return null;
            });

        await ZendeskSupportService.initialize(
          appId: 'test',
          clientId: 'test',
          zendeskUrl: 'https://test.zendesk.com',
        );

        ZendeskSupportService.storeAuthContext(
          nip98Service: _FakeNip98AuthService(),
          relayManagerUrl: 'https://relay-manager.divine.video',
        );
        ZendeskSupportService.setTestHooks(
          now: () => now,
          jwtIdentityRefresh:
              ({
                required Nip98AuthService nip98Service,
                required String relayManagerUrl,
              }) async {
                refreshCallCount++;
                return true;
              },
        );

        final firstResult = await ZendeskSupportService.showTicketListScreen();
        now = now.add(const Duration(minutes: 5));
        final secondResult = await ZendeskSupportService.showTicketListScreen();

        expect(firstResult, isTrue);
        expect(secondResult, isTrue);
        expect(refreshCallCount, 2);
      },
    );

    test(
      'clearUserIdentity clears stored auth context for future SDK actions',
      () async {
        final methodCalls = <String>[];
        var refreshCallCount = 0;

        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (MethodCall call) async {
              methodCalls.add(call.method);
              if (call.method == 'initialize') return true;
              if (call.method == 'clearUserIdentity') return true;
              if (call.method == 'showTicketList') return true;
              return null;
            });

        await ZendeskSupportService.initialize(
          appId: 'test',
          clientId: 'test',
          zendeskUrl: 'https://test.zendesk.com',
        );

        ZendeskSupportService.storeAuthContext(
          nip98Service: _FakeNip98AuthService(),
          relayManagerUrl: 'https://relay-manager.divine.video',
        );
        ZendeskSupportService.setTestHooks(
          jwtIdentityRefresh:
              ({
                required Nip98AuthService nip98Service,
                required String relayManagerUrl,
              }) async {
                refreshCallCount++;
                return true;
              },
        );

        await ZendeskSupportService.clearUserIdentity();
        methodCalls.clear();

        final result = await ZendeskSupportService.showTicketListScreen();

        expect(result, isTrue);
        expect(refreshCallCount, 0);
        expect(methodCalls, ['setAnonymousIdentity', 'showTicketList']);
      },
    );
  });

  group('queued report account ownership', () {
    test(
      'does not create a ticket after account switch during JWT refresh',
      () async {
        final methods = <String>[];
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (call) async {
              methods.add(call.method);
              return true;
            });
        await ZendeskSupportService.initialize(
          appId: 'test',
          clientId: 'test',
          zendeskUrl: 'https://support.example',
        );
        final owner = Nip19.encodePubKey('a' * 64);
        ZendeskSupportService.setUserIdentity(npub: owner);
        ZendeskSupportService.storeAuthContext(
          nip98Service: _FakeNip98AuthService(),
          relayManagerUrl: 'https://relay.example',
        );
        final refreshing = Completer<void>();
        final release = Completer<bool>();
        ZendeskSupportService.setTestHooks(
          jwtIdentityRefresh:
              ({
                required Nip98AuthService nip98Service,
                required String relayManagerUrl,
              }) {
                refreshing.complete();
                return release.future;
              },
        );
        final filing = ZendeskSupportService.createTicket(
          subject: 'Report',
          description: 'Saved by the previous account',
          expectedNpub: owner,
        );
        await refreshing.future;
        ZendeskSupportService.setUserIdentity(
          npub: Nip19.encodePubKey('b' * 64),
        );
        release.complete(true);
        expect(await filing, isFalse);
        expect(methods, isNot(contains('createTicket')));
      },
    );

    test(
      'does not install a stale JWT after account switch during token fetch',
      () async {
        final methods = <String>[];
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (call) async {
              methods.add(call.method);
              return true;
            });
        await ZendeskSupportService.initialize(
          appId: 'test',
          clientId: 'test',
          zendeskUrl: 'https://support.example',
        );
        ZendeskSupportService.setUserIdentity(
          npub: Nip19.encodePubKey('a' * 64),
        );
        final requested = Completer<void>();
        final response = Completer<http.Response>();
        final signing = http.runWithClient(
          () => ZendeskSupportService.setJwtIdentity(
            nip98Service: _RecordingUrlNip98AuthService(),
            relayManagerUrl: 'https://relay.example',
          ),
          () => MockClient((_) {
            requested.complete();
            return response.future;
          }),
        );
        await requested.future;
        ZendeskSupportService.setUserIdentity(
          npub: Nip19.encodePubKey('b' * 64),
        );
        response.complete(
          http.Response('{"success":true,"token":"test-token"}', 200),
        );
        expect(await signing, isFalse);
        expect(methods, isNot(contains('setJwtIdentity')));
      },
    );
  });

  group('fetchPreAuthToken signed URL', () {
    // The `u` tag is signed from the composed string while the POST goes to a
    // Uri built from that same string. NIP-98 binds the two and relay-manager
    // compares them as raw strings, so a base that Uri.parse would normalize
    // makes them disagree and the pre-auth call 401s — which downgrades the
    // Zendesk identity to the raw npub path this token exists to replace.
    for (final base in const [
      'https://RELAY.example',
      'HTTPS://relay.example',
      'https://relay.example:443',
      'https://relay.example/.',
      'https://relay.example/',
    ]) {
      test('is canonical for a base of $base', () async {
        final nip98 = _RecordingUrlNip98AuthService();
        http.Request? captured;

        await expectLater(
          ZendeskSupportService.fetchPreAuthToken(
            nip98Service: nip98,
            relayManagerUrl: base,
            httpClient: MockClient(
              (request) async {
                captured = request;
                return http.Response('{"success":true,"token":"t"}', 200);
              },
            ),
          ),
          completion(equals('t')),
        );

        expect(nip98.signedUrl, isNotNull);
        expect(
          nip98.signedUrl,
          equals('https://relay.example/api/zendesk/pre-auth'),
        );
        expect(nip98.signedUrl, equals(captured!.url.toString()));
      });
    }
  });
}

/// Fails token creation like [_FakeNip98AuthService], but records whether
/// fetchPreAuthToken was reached at all. That count is what separates "the
/// initialization gate let the caller through" from "the caller bailed at the
/// not-initialized check", since both end in a false return.
class _RecordingNip98AuthService implements Nip98AuthService {
  int createAuthTokenCalls = 0;

  @override
  dynamic noSuchMethod(Invocation invocation) {
    if (invocation.memberName == #createAuthToken) {
      createAuthTokenCalls++;
    }
    return null;
  }
}

/// Minimal fake for Nip98AuthService that always fails token creation.
/// Tests that _ensureFreshJwt handles failures gracefully.
class _FakeNip98AuthService implements Nip98AuthService {
  @override
  dynamic noSuchMethod(Invocation invocation) {
    // createAuthToken and clearTokenCache are the only methods called
    // by fetchPreAuthToken. Return null/void for all calls, which causes
    // fetchPreAuthToken to throw, which _ensureFreshJwt catches gracefully.
    return null;
  }
}

/// Records the URL [ZendeskSupportService.fetchPreAuthToken] signs, and hands
/// back a usable token so the request is actually attempted.
class _RecordingUrlNip98AuthService implements Nip98AuthService {
  String? signedUrl;

  @override
  Future<Nip98Token?> createAuthToken({
    required String url,
    required HttpMethod method,
    String? payload,
    String? payloadHash,
    bool reuseCached = true,
    bool allowUserInteraction = true,
  }) async {
    signedUrl = url;
    final now = clock.now();
    return Nip98Token(
      token: 'fake-token',
      signedEvent: Event(
        '385c3a6ec0b9d57a4330dbd6284989be5bd00e41c535f9ca39b6ae7c521b81cd',
        27235,
        [
          ['u', url],
          ['method', 'POST'],
        ],
        '',
        createdAt: 1700000000,
      ),
      createdAt: now,
      expiresAt: now.add(const Duration(seconds: 45)),
    );
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => null;
}

class _RecordingCrashReporter implements CrashReporter {
  final logs = <String>[];
  final errors = <Object>[];
  final reasons = <String?>[];

  @override
  Future<void> setCustomKey(String key, Object value) async {}

  @override
  void log(String message) => logs.add(message);

  @override
  Future<void> recordError(
    Object error,
    StackTrace? stack, {
    String? reason,
  }) async {
    errors.add(error);
    reasons.add(reason);
  }
}
