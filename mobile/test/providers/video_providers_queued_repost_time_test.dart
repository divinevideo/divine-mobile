// ABOUTME: Pins that a replayed repost or take-back reaches the reposts
// ABOUTME: repository with the time the user asked for it (#10810).

import 'package:content_blocklist_repository/content_blocklist_repository.dart';
import 'package:content_policy/content_policy.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/curation_providers.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/connection_status_service.dart';
import 'package:openvine/services/pending_action_service.dart';

import '../helpers/test_pubkeys.dart';

class _MockAuthService extends Mock implements AuthService {}

class _MockNostrClient extends Mock implements NostrClient {}

class _MockPendingActionService extends Mock implements PendingActionService {}

class _MockConnectionStatusService extends Mock
    implements ConnectionStatusService {}

class _MockContentBlocklistRepository extends Mock
    implements ContentBlocklistRepository {}

class _MockContentPolicyEngine extends Mock implements ContentPolicyEngine {}

class _MockFunnelcakeApiClient extends Mock implements FunnelcakeApiClient {}

void main() {
  setUpAll(() {
    registerFallbackValue(<Filter>[]);
    registerFallbackValue(Duration.zero);
    registerFallbackValue(PendingActionType.repost);
    registerFallbackValue((PendingAction _) async {});
  });

  group('repostsRepositoryProvider', () {
    late _MockNostrClient client;
    late Map<PendingActionType, Future<void> Function(PendingAction)> executors;

    final user = testPubkeyFromSeed(1);
    final author = testPubkeyFromSeed(2);
    final coordinate = '34236:$author:queued-repost-time';
    final now = DateTime.now();

    Event event(int kind, {required DateTime createdAt}) => Event(
      user,
      kind,
      [
        ['k', '34236'],
        ['a', coordinate],
        ['p', author],
      ],
      '',
      createdAt: createdAt.millisecondsSinceEpoch ~/ 1000,
    );

    Future<void> replay(PendingActionType type, {required Duration ago}) =>
        executors[type]!(
          PendingAction(
            id: type.name,
            type: type,
            targetId: coordinate,
            addressableId: coordinate,
            authorPubkey: author,
            status: PendingActionStatus.syncing,
            userPubkey: user,
            createdAt: now.subtract(ago),
          ),
        );

    setUp(() {
      client = _MockNostrClient();
      when(client.resolvePublicKey).thenAnswer((_) async => user);
      when(
        () => client.subscribe(
          any(),
          subscriptionId: any(named: 'subscriptionId'),
        ),
      ).thenAnswer((_) => const Stream<Event>.empty());
      when(() => client.unsubscribe(any())).thenAnswer((_) async {});
      when(
        () => client.readEvents(
          any(),
          requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
          timeout: any(named: 'timeout'),
        ),
      ).thenAnswer(
        (_) async => const QueryResult(
          events: [],
          endedBy: QueryEnd.complete,
          answeredNetworkRelayCount: 1,
        ),
      );
      when(
        () => client.deleteEvent(any()),
      ).thenAnswer((_) async => event(EventKind.eventDeletion, createdAt: now));

      executors = {};
      final pendingActions = _MockPendingActionService();
      when(pendingActions.getUnsettledRepostDeletions).thenAnswer(
        (_) async => <String>{},
      );
      when(() => pendingActions.registerExecutor(any(), any())).thenAnswer((
        invocation,
      ) {
        executors[invocation.positionalArguments[0] as PendingActionType] =
            invocation.positionalArguments[1]
                as Future<void> Function(PendingAction);
      });
      final authService = _MockAuthService();
      when(() => authService.authState).thenReturn(AuthState.authenticated);
      when(
        () => authService.authStateStream,
      ).thenAnswer((_) => const Stream<AuthState>.empty());
      // Null keeps the repository off the database.
      when(() => authService.currentPublicKeyHex).thenReturn(null);
      final container = ProviderContainer(
        overrides: [
          authServiceProvider.overrideWithValue(authService),
          nostrServiceProvider.overrideWithValue(client),
          connectionStatusServiceProvider.overrideWithValue(
            _MockConnectionStatusService(),
          ),
          pendingActionServiceProvider.overrideWithValue(pendingActions),
          contentBlocklistRepositoryProvider.overrideWithValue(
            _MockContentBlocklistRepository(),
          ),
          contentPolicyEngineProvider.overrideWithValue(
            _MockContentPolicyEngine(),
          ),
          funnelcakeApiClientProvider.overrideWithValue(
            _MockFunnelcakeApiClient(),
          ),
        ],
      );
      addTearDown(container.dispose);
      container.read(repostsRepositoryProvider);
    });

    test('a replayed take-back leaves a repost made after it alone', () async {
      final later = event(
        EventKind.genericRepost,
        createdAt: now.subtract(const Duration(minutes: 5)),
      );
      when(
        () => client.readEvents(
          any(
            that: predicate<List<Filter>>(
              (filters) => filters.single.a?.isNotEmpty ?? false,
            ),
          ),
          requireAllRelaysSettled: any(named: 'requireAllRelaysSettled'),
          timeout: any(named: 'timeout'),
        ),
      ).thenAnswer(
        (_) async => QueryResult(
          events: [later],
          endedBy: QueryEnd.complete,
          answeredNetworkRelayCount: 1,
        ),
      );

      await replay(PendingActionType.unrepost, ago: const Duration(hours: 1));
      verifyNever(() => client.deleteEvent(any()));

      await replay(PendingActionType.unrepost, ago: Duration.zero);
      verify(() => client.deleteEvent(later.id)).called(1);
    });

    test('a replayed take-back deletes the repost it followed, although that '
        'one was only published later', () async {
      final published = event(EventKind.genericRepost, createdAt: now);
      when(
        () => client.sendGenericRepost(
          addressableId: coordinate,
          targetKind: any(named: 'targetKind'),
          authorPubkey: author,
        ),
      ).thenAnswer((_) async => published);

      await replay(PendingActionType.repost, ago: const Duration(hours: 1));
      await replay(
        PendingActionType.unrepost,
        ago: const Duration(minutes: 30),
      );

      verify(() => client.deleteEvent(published.id)).called(1);
    });
  });
}
