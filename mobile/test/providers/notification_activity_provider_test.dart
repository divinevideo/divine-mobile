import 'dart:async';

import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_key_manager/nostr_key_manager.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/nip55/android_nostr_signer.dart';
import 'package:nostr_sdk/signer/nostr_signer.dart';
import 'package:openvine/models/environment_config.dart';
import 'package:openvine/providers/app_version_provider.dart';
import 'package:openvine/providers/auth_providers.dart';
import 'package:openvine/providers/environment_provider.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/notification_activity_provider.dart';
import 'package:openvine/providers/service_providers.dart';
import 'package:openvine/services/auth/nostr_identity.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/ios_background_task_service.dart';
import 'package:openvine/services/local_key_signer.dart';
import 'package:openvine/services/nip98_auth_service.dart';
import 'package:openvine/services/notification_activity_session_coordinator.dart';

class _FakeBackgroundTaskHandle implements BackgroundTaskHandle {
  _FakeBackgroundTaskHandle(this.id, this._onEnd);

  final int id;
  final void Function(int id) _onEnd;

  @override
  Future<void> end() async => _onEnd(id);
}

class _FakeBackgroundTaskGuard implements BackgroundTaskGuard {
  final List<String> begunNames = [];
  final List<int> endedIds = [];
  final Set<int> activeIds = {};
  int _nextId = 1;

  @override
  Future<BackgroundTaskHandle?> begin(String name) async {
    begunNames.add(name);
    final id = _nextId++;
    activeIds.add(id);
    return _FakeBackgroundTaskHandle(id, (endedId) {
      activeIds.remove(endedId);
      endedIds.add(endedId);
    });
  }
}

class _MockAuthService extends Mock implements AuthService {}

class _MockNostrClient extends Mock implements NostrClient {}

class _MockNostrSigner extends Mock implements NostrSigner {}

class _MockAndroidNostrSigner extends Mock implements AndroidNostrSigner {}

class _Session extends NostrSession {
  @override
  NostrSessionReadiness build() => const NostrSessionReadiness.signedOut();
}

void main() {
  group('notification activity lifecycle', () {
    const owner =
        'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
    late _MockAuthService auth;
    late _MockNostrClient client;
    late ProviderContainer container;
    late List<NotificationActivityUpdate> sent;
    late ValueNotifier<bool> sessionExpired;

    setUp(() {
      sessionExpired = ValueNotifier(false);
      auth = _MockAuthService();
      when(() => auth.expiredOAuthSessionListenable).thenReturn(sessionExpired);
      when(() => auth.isAuthenticated).thenReturn(true);
      when(() => auth.currentPublicKeyHex).thenReturn(owner);
      when(() => auth.authStateStream)
          .thenAnswer((_) => const Stream<AuthState>.empty());
      client = _MockNostrClient();
      when(() => client.hasKeys).thenReturn(true);
      when(() => client.publicKey).thenReturn(owner);
      sent = [];
      container = ProviderContainer(
        overrides: [
          authServiceProvider.overrideWithValue(auth),
          currentEnvironmentProvider.overrideWithValue(
            EnvironmentConfig.production,
          ),
          nostrSessionProvider.overrideWith(_Session.new),
          notificationActivitySendProvider.overrideWithValue(
            (_, update, _) async => sent.add(update),
          ),
        ],
      );
      addTearDown(container.dispose);
    });

    void ready() => container
        .read(nostrSessionProvider.notifier)
        .update(
          NostrSessionReadiness.nostrReady(pubkey: owner, client: client),
        );

    testWidgets('restored ready account reports current foreground once', (
      tester,
    ) async {
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      container.read(notificationActivitySyncProvider);
      await tester.pump();
      expect(sent, isEmpty);
      ready();
      await tester.pump();
      expect(sent.single.state, NotificationActivityState.foreground);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(sent, hasLength(1));
      container.dispose();
      await tester.pump();
    });

    testWidgets('inactive pauses heartbeats without ending the visit', (
      tester,
    ) async {
      const interval = NotificationActivitySessionCoordinator.heartbeatInterval;
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      container.read(notificationActivitySyncProvider);
      ready();
      await tester.pump();
      expect(sent.single.visit, 1);

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      await tester.pump(interval * 3);
      expect(sent, hasLength(1));

      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(sent, hasLength(2), reason: 'foreground presence is refreshed');
      expect(sent.last.visit, 1);
      expect(sent.last.state, NotificationActivityState.foreground);
      await tester.pump(interval);
      expect(sent, hasLength(3));
      expect(sent.last.visit, 1);
      container.dispose();
      await tester.pump();
    });

    testWidgets('background startup waits for a real resumed transition', (
      tester,
    ) async {
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      ready();
      container.read(notificationActivitySyncProvider);
      await tester.pump();
      expect(sent, isEmpty);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(sent.single.state, NotificationActivityState.foreground);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      expect(sent.map((update) => update.state), [
        NotificationActivityState.foreground,
        NotificationActivityState.background,
      ]);
      container.dispose();
      await tester.pump();
    });

    for (final (name, identity) in [
      (
        'bunker',
        BunkerNostrIdentity(pubkey: owner, remoteSigner: _MockNostrSigner()),
      ),
      (
        'browser extension',
        Nip07NostrIdentity(pubkey: owner, nip07Signer: _MockNostrSigner()),
      ),
    ]) {
      testWidgets('a $name account never starts reporting activity', (
        tester,
      ) async {
        when(() => auth.currentIdentity).thenReturn(identity);
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        container.read(notificationActivitySyncProvider);
        ready();
        await tester.pump();
        await tester.pump(
          NotificationActivitySessionCoordinator.heartbeatInterval * 2,
        );
        expect(sent, isEmpty);
        container.dispose();
        await tester.pump();
      });
    }

    testWidgets('an Amber account keeps reporting activity', (tester) async {
      when(() => auth.currentIdentity).thenReturn(
        AmberNostrIdentity(
          pubkey: owner,
          amberSigner: _MockAndroidNostrSigner(),
        ),
      );
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      container.read(notificationActivitySyncProvider);
      ready();
      await tester.pump();
      expect(sent.single.state, NotificationActivityState.foreground);
      container.dispose();
      await tester.pump();
    });

    testWidgets('an account restored offline reports once its signer arrives', (
      tester,
    ) async {
      final authStates = StreamController<AuthState>.broadcast();
      addTearDown(authStates.close);
      when(() => auth.authStateStream).thenAnswer((_) => authStates.stream);
      when(() => auth.currentIdentity)
          .thenReturn(PubkeyOnlyNostrIdentity(pubkey: owner));
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      container.read(notificationActivitySyncProvider);
      ready();
      await tester.pump();
      expect(sent, isEmpty);

      // AuthService repeats the same state when the signer replaces the
      // pubkey-only identity.
      when(() => auth.currentIdentity).thenReturn(
        KeycastNostrIdentity(pubkey: owner, rpcSigner: _MockNostrSigner()),
      );
      authStates.add(AuthState.authenticated);
      await tester.pump();
      expect(sent.single.state, NotificationActivityState.foreground);
      container.dispose();
      await tester.pump();
    });

    testWidgets(
      'a Divine account stops reporting while its session is expired',
      (tester) async {
        final authStates = StreamController<AuthState>.broadcast();
        addTearDown(authStates.close);
        when(() => auth.authStateStream).thenAnswer((_) => authStates.stream);
        when(() => auth.currentIdentity).thenReturn(
          KeycastNostrIdentity(pubkey: owner, rpcSigner: _MockNostrSigner()),
        );
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        container.read(notificationActivitySyncProvider);
        ready();
        await tester.pump();
        expect(sent, hasLength(1));

        // Keycast refuses a refresh while the auth state stays authenticated.
        sessionExpired.value = true;
        await tester.pump(
          NotificationActivitySessionCoordinator.heartbeatInterval * 2,
        );
        expect(sent, hasLength(1));

        // Signing in again clears the flag and repeats the auth state.
        sessionExpired.value = false;
        authStates.add(AuthState.authenticated);
        await tester.pump();
        expect(sent, hasLength(2));
        expect(sent.last.state, NotificationActivityState.foreground);
        container.dispose();
        await tester.pump();
      },
    );

    testWidgets(
      'an expired session with a key on the device keeps reporting',
      (tester) async {
        final keys = SecureKeyContainer.fromPrivateKeyHex('1' * 64);
        addTearDown(keys.dispose);
        sessionExpired.value = true;
        when(() => auth.currentIdentity).thenReturn(
          KeycastNostrIdentity(
            pubkey: owner,
            rpcSigner: _MockNostrSigner(),
            localSigner: LocalKeySigner(keys),
          ),
        );
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        container.read(notificationActivitySyncProvider);
        ready();
        await tester.pump();
        expect(sent, hasLength(1));
        await tester.pump(
          NotificationActivitySessionCoordinator.heartbeatInterval,
        );
        expect(sent, hasLength(2));
        container.dispose();
        await tester.pump();
      },
    );

    for (final (name, identity, error, stops) in [
      (
        'Amber not signing',
        AmberNostrIdentity(
          pubkey: owner,
          amberSigner: _MockAndroidNostrSigner(),
        ),
        const Nip98AuthException('signer unavailable'),
        true,
      ),
      (
        'an unreachable server on an Amber account',
        AmberNostrIdentity(
          pubkey: owner,
          amberSigner: _MockAndroidNostrSigner(),
        ),
        const FunnelcakeTimeoutException(),
        false,
      ),
      (
        'a Keycast outage',
        KeycastNostrIdentity(pubkey: owner, rpcSigner: _MockNostrSigner()),
        const Nip98AuthException('signer unavailable'),
        false,
      ),
    ]) {
      testWidgets(
        '$name ${stops ? 'stops the retries' : 'is retried without an end'}',
        (tester) async {
          var attempts = 0;
          final failing = ProviderContainer(
            overrides: [
              authServiceProvider.overrideWithValue(auth),
              currentEnvironmentProvider.overrideWithValue(
                EnvironmentConfig.production,
              ),
              nostrSessionProvider.overrideWith(_Session.new),
              notificationActivitySendProvider.overrideWithValue((
                _,
                _,
                _,
              ) async {
                attempts++;
                throw error;
              }),
            ],
          );
          addTearDown(failing.dispose);
          when(() => auth.currentIdentity).thenReturn(identity);
          tester.binding.handleAppLifecycleStateChanged(
            AppLifecycleState.resumed,
          );
          failing.read(notificationActivitySyncProvider);
          failing
              .read(nostrSessionProvider.notifier)
              .update(
                NostrSessionReadiness.nostrReady(pubkey: owner, client: client),
              );
          await tester.pump();
          // Four retries fit into the first 110 seconds.
          for (var second = 0; second < 111; second++) {
            await tester.pump(const Duration(seconds: 1));
          }
          expect(attempts, 5);

          for (var second = 0; second < 180; second++) {
            await tester.pump(const Duration(seconds: 1));
          }
          expect(attempts, stops ? 5 : 8);
          failing.dispose();
          await tester.pump();
        },
      );
    }

    testWidgets(
      'a ready client belonging to another owner cannot report activity',
      (tester) async {
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        container.read(notificationActivitySyncProvider);
        when(() => client.publicKey).thenReturn('b' * 64);
        ready();
        await tester.pump();
        expect(sent, isEmpty);
        container.dispose();
        await tester.pump();
      },
    );

    testWidgets(
      'a session ready for another account cannot report activity',
      (tester) async {
        // Mid-switch: auth names the new account while the session is still
        // ready for the previous one.
        const previous =
            'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb';
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        container.read(notificationActivitySyncProvider);
        when(() => client.publicKey).thenReturn(previous);
        container
            .read(nostrSessionProvider.notifier)
            .update(
              NostrSessionReadiness.nostrReady(
                pubkey: previous,
                client: client,
              ),
            );
        await tester.pump();
        expect(sent, isEmpty);
        container.dispose();
        await tester.pump();
      },
    );

    testWidgets(
      'acquires background task once on hidden without duplicating on paused/detached or firing on transient inactive',
      (tester) async {
        final guard = _FakeBackgroundTaskGuard();
        final bgCompleter = Completer<void>();
        final localSent = <NotificationActivityUpdate>[];
        final localContainer = ProviderContainer(
          overrides: [
            authServiceProvider.overrideWithValue(auth),
            currentEnvironmentProvider.overrideWithValue(
              EnvironmentConfig.production,
            ),
            nostrSessionProvider.overrideWith(_Session.new),
            notificationActivityBackgroundTaskProvider.overrideWithValue(guard),
            notificationActivitySendProvider.overrideWithValue(
              (_, update, _) async {
                localSent.add(update);
                if (update.state == NotificationActivityState.background) {
                  await bgCompleter.future;
                }
              },
            ),
          ],
        );
        addTearDown(localContainer.dispose);

        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        localContainer.read(notificationActivitySyncProvider);
        localContainer
            .read(nostrSessionProvider.notifier)
            .update(
              NostrSessionReadiness.nostrReady(pubkey: owner, client: client),
            );
        await tester.pump();
        expect(localSent.single.state, NotificationActivityState.foreground);
        expect(guard.begunNames, isEmpty);

        // Transient system dialog (inactive -> resumed) does not end visit or
        // request a background task.
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.inactive,
        );
        await tester.pump();
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pump();
        expect(localSent, hasLength(1));
        expect(guard.begunNames, isEmpty);

        // Real background sequence: inactive -> hidden -> paused.
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.inactive,
        );
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
        await tester.pump();
        expect(guard.begunNames, ['notification_activity_background']);
        expect(guard.activeIds, {1});

        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        await tester.pump();
        expect(guard.begunNames, hasLength(1));
        expect(localSent, hasLength(2));

        bgCompleter.complete();
        await tester.pump();
        expect(guard.activeIds, isEmpty);
        expect(guard.endedIds, [1]);

        // Returning to foreground sends visit 2 without a background task.
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.inactive,
        );
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        await tester.pump();
        expect(localSent.map((u) => (u.state, u.visit)), [
          (NotificationActivityState.foreground, 1),
          (NotificationActivityState.background, 1),
          (NotificationActivityState.foreground, 2),
        ]);
        expect(guard.begunNames, hasLength(1));

        // Transitioning all the way to detached after paused does not duplicate.
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.inactive,
        );
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.detached,
        );
        await tester.pump();
        expect(guard.begunNames, hasLength(2));
        expect(guard.activeIds, isEmpty);
        expect(guard.endedIds, [1, 2]);
        expect(localSent.map((u) => (u.state, u.visit)), [
          (NotificationActivityState.foreground, 1),
          (NotificationActivityState.background, 1),
          (NotificationActivityState.foreground, 2),
          (NotificationActivityState.background, 2),
        ]);
        localContainer.dispose();
        await tester.pump();
      },
    );

    testWidgets(
      'rapid hidden->resumed releases background task and delivers newer foreground visit after late failure',
      (tester) async {
        final guard = _FakeBackgroundTaskGuard();
        final bgCompleter = Completer<void>();
        final localSent = <NotificationActivityUpdate>[];
        final localContainer = ProviderContainer(
          overrides: [
            authServiceProvider.overrideWithValue(auth),
            currentEnvironmentProvider.overrideWithValue(
              EnvironmentConfig.production,
            ),
            nostrSessionProvider.overrideWith(_Session.new),
            notificationActivityBackgroundTaskProvider.overrideWithValue(guard),
            notificationActivitySendProvider.overrideWithValue(
              (_, update, _) async {
                localSent.add(update);
                if (update.state == NotificationActivityState.background) {
                  await bgCompleter.future;
                }
              },
            ),
          ],
        );
        addTearDown(localContainer.dispose);

        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        localContainer.read(notificationActivitySyncProvider);
        localContainer
            .read(nostrSessionProvider.notifier)
            .update(
              NostrSessionReadiness.nostrReady(pubkey: owner, client: client),
            );
        await tester.pump();

        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.inactive,
        );
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
        await tester.pump();
        expect(guard.activeIds, {1});

        // Rapid return to foreground before background POST finishes.
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.inactive,
        );
        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        bgCompleter.completeError(const FunnelcakeTimeoutException());
        await tester.pump();

        expect(guard.activeIds, isEmpty);
        expect(guard.endedIds, [1]);
        expect(localSent.map((u) => (u.state, u.visit)), [
          (NotificationActivityState.foreground, 1),
          (NotificationActivityState.background, 1),
          (NotificationActivityState.foreground, 2),
        ]);
        localContainer.dispose();
        await tester.pump();
      },
    );

    testWidgets(
      'Android background transition completes cleanly without invoking iOS background task channel',
      (tester) async {
        const channel = MethodChannel('divine/background_task');
        var channelCalls = 0;
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(channel, (_) async {
              channelCalls++;
              return 1;
            });
        addTearDown(() {
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
              .setMockMethodCallHandler(channel, null);
        });

        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.resumed,
        );
        container.read(notificationActivitySyncProvider);
        ready();
        await tester.pump();

        tester.binding.handleAppLifecycleStateChanged(
          AppLifecycleState.inactive,
        );
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
        tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
        await tester.pump();

        expect(channelCalls, 0);
        expect(sent.map((u) => u.state), [
          NotificationActivityState.foreground,
          NotificationActivityState.background,
        ]);
        container.dispose();
        await tester.pump();
      },
      variant: TargetPlatformVariant.only(TargetPlatform.android),
    );
  });

  group('notificationActivitySendProvider', () {
    const owner =
        'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
    const update = NotificationActivityUpdate(
      sessionId: 'c8da3021-9bd3-48fb-81e6-4b709a5b86f3',
      sequence: 1,
      visit: 1,
      state: NotificationActivityState.foreground,
    );

    test('signs the clock-skew retry without user interaction', () async {
      final auth = _MockAuthService();
      when(() => auth.isAuthenticated).thenReturn(true);
      when(() => auth.currentPublicKeyHex).thenReturn(owner);
      var passive = 0;
      var interactive = 0;
      Event signed(Invocation invocation) => Event(
        owner,
        27235,
        invocation.namedArguments[#tags]! as List<List<String>>,
        '',
        createdAt: invocation.namedArguments[#createdAt] as int?,
      );
      when(
        () => auth.createAndSignEvent(
          kind: any(named: 'kind'),
          content: any(named: 'content'),
          tags: any(named: 'tags'),
          createdAt: any(named: 'createdAt'),
          allowUserInteraction: false,
        ),
      ).thenAnswer((invocation) async {
        passive++;
        return signed(invocation);
      });
      when(
        () => auth.createAndSignEvent(
          kind: any(named: 'kind'),
          content: any(named: 'content'),
          tags: any(named: 'tags'),
          createdAt: any(named: 'createdAt'),
        ),
      ).thenAnswer((invocation) async {
        interactive++;
        return signed(invocation);
      });
      final nip98 = Nip98AuthService(authService: auth);
      addTearDown(nip98.dispose);
      final requests = <http.Request>[];
      final container = ProviderContainer(
        overrides: [
          nip98AuthServiceProvider.overrideWithValue(nip98),
          currentEnvironmentProvider.overrideWithValue(
            EnvironmentConfig.production,
          ),
          appVersionProvider.overrideWithValue('1.0.0'),
          instrumentedHttpClientFactoryProvider.overrideWithValue(
            () => MockClient((request) async {
              requests.add(request);
              if (requests.length == 1) {
                return http.Response(
                  '{"error":"Auth failed: event timestamp is in the future"}',
                  401,
                  headers: {'date': 'Thu, 29 Oct 2026 19:00:00 GMT'},
                );
              }
              return http.Response('', 204);
            }),
          ),
        ],
      );
      addTearDown(container.dispose);

      await container.read(notificationActivitySendProvider)(
        owner,
        update,
        () => true,
      );

      expect(requests, hasLength(2));
      expect(passive, 2);
      expect(interactive, 0);
    });
  });
}
