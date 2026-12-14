// ABOUTME: Tests the shared account-deletion entry point end to end.
// ABOUTME: Pins that a coordinator-accepted deletion feeds the recovery gate.

import 'dart:async';

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/blocs/account_deletion_recovery/account_deletion_recovery_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/account_deletion_attempt.dart';
import 'package:openvine/models/auth_rpc_capability.dart';
import 'package:openvine/models/signer_readiness.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/owned_divine_username_provider.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/providers/user_profile_providers.dart';
import 'package:openvine/providers/wallet_providers.dart';
import 'package:openvine/repositories/account_deletion_recovery_repository.dart';
import 'package:openvine/router/route_paths.dart';
import 'package:openvine/services/account_deletion_service.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/user_data_cleanup_service.dart';
import 'package:openvine/widgets/delete_account_action.dart';
import 'package:profile_repository/profile_repository.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../helpers/test_provider_overrides.dart';

class _MockAccountDeletionService extends Mock
    implements AccountDeletionService {}

class _MockAuthService extends Mock implements AuthService {}

class _MockRecoveryCubit extends Mock implements AccountDeletionRecoveryCubit {}

class _MockDeletionRepository extends Mock
    implements AccountDeletionRecoveryRepository {}

const _pubkeyHex =
    '3bf0c63fcb93463407af97a5e5ee64fa883d107ef9e558472c4eb9aaaefa459d';

const _recoverable = AccountDeletionAttempt(
  id: 'attempt-id',
  status: AccountDeletionAttemptStatus.recoverable,
);

const _processing = AccountDeletionAttempt(
  id: 'attempt-id',
  status: AccountDeletionAttemptStatus.processing,
);

const _completed = AccountDeletionAttempt(
  id: 'attempt-id',
  status: AccountDeletionAttemptStatus.completed,
);

const _terminalFailure = AccountDeletionAttempt(
  id: 'attempt-id',
  status: AccountDeletionAttemptStatus.terminalFailure,
);

void main() {
  group('startAccountDeletionFlow', () {
    late _MockAccountDeletionService deletionService;
    late _MockAuthService authService;
    late _MockDeletionRepository repository;

    setUp(() {
      deletionService = _MockAccountDeletionService();
      authService = _MockAuthService();
      repository = _MockDeletionRepository();
      when(() => authService.currentPublicKeyHex).thenReturn(_pubkeyHex);
      when(() => authService.authState).thenReturn(AuthState.authenticated);
      when(() => authService.signerReadiness).thenReturn(SignerReadiness.ready);
      when(authService.checkAccountDeletionReadiness)
          .thenAnswer((_) async => AccountDeletionReadiness.ready);
      when(repository.prepare).thenAnswer((_) async => _recoverable);
      when(repository.fetchCurrent).thenAnswer((_) async => _processing);
      when(
        () => repository.submit(
          attemptId: any(named: 'attemptId'),
          vanishEventId: any(named: 'vanishEventId'),
        ),
      ).thenAnswer((_) async => _processing);
      when(
        () => deletionService.deleteAccount(
          onProgress: any(named: 'onProgress'),
          expectedPubkey: any(named: 'expectedPubkey'),
        ),
      ).thenAnswer((_) async => DeleteAccountResult.createSuccess('event-id'));
      when(authService.signOut).thenAnswer((_) async {});
    });

    for (final unmountDuring in [null, 'submission', 'sign-out', 'failure']) {
      testWidgets(
        'records the recovery receipt when caller ${unmountDuring == null ? 'stays mounted' : 'unmounts during $unmountDuring'}',
        (tester) async {
          SharedPreferences.setMockInitialValues(<String, Object>{});
          final sharedPreferences = await SharedPreferences.getInstance();
          final container = ProviderContainer(
            overrides: [
              sharedPreferencesProvider.overrideWithValue(sharedPreferences),
              authServiceProvider.overrideWithValue(authService),
              currentAuthStateProvider.overrideWithValue(
                AuthState.authenticated,
              ),
              currentAuthRpcCapabilityProvider.overrideWithValue(
                AuthRpcCapability.rpcReady,
              ),
              accountDeletionServiceProvider.overrideWithValue(deletionService),
              accountDeletionRecoveryRepositoryProvider.overrideWithValue(
                repository,
              ),
              walletAccountDeletionGuardProvider.overrideWithValue(
                (_) async => null,
              ),
              ownedDivineUsernameProvider.overrideWith(
                (ref) async => const DivineUsernameNotFound(),
              ),
              fetchUserProfileProvider(_pubkeyHex)
                  .overrideWith((ref) async => null),
            ],
          );
          addTearDown(container.dispose);

          // The confirmation sheet closes through GoRouter, so the host needs one.
          final router = GoRouter(
            routes: [
              GoRoute(
                path: '/',
                builder: (_, _) => Scaffold(
                  body: Consumer(
                    builder: (context, ref, _) => ElevatedButton(
                      key: const Key('delete'),
                      onPressed: () => startAccountDeletionFlow(
                        context: context,
                        ref: ref,
                        screenName: 'Test',
                      ),
                      child: const Text('Delete'),
                    ),
                  ),
                ),
              ),
              GoRoute(
                path: '/finished',
                builder: (_, _) => const Scaffold(body: Text('Finished')),
              ),
            ],
          );
          addTearDown(router.dispose);
          final pendingOperation = Completer<void>();
          if (unmountDuring == 'failure') {
            when(authService.signOut).thenThrow(
              const UserDataCleanupException('Could not verify sign out'),
            );
          } else if (unmountDuring == 'submission') {
            when(
              () => repository.submit(
                attemptId: any(named: 'attemptId'),
                vanishEventId: any(named: 'vanishEventId'),
              ),
            ).thenAnswer((_) async {
              router.go('/finished');
              await pendingOperation.future;
              return _processing;
            });
          } else if (unmountDuring == 'sign-out') {
            when(authService.signOut).thenAnswer((_) async {
              router.go('/finished');
              await pendingOperation.future;
            });
          }
          await tester.pumpWidget(
            UncontrolledProviderScope(
              container: container,
              child: MaterialApp.router(
                localizationsDelegates: appLocalizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                routerConfig: router,
              ),
            ),
          );

          await tester.tap(find.byKey(const Key('delete')));
          await tester.pumpAndSettle();
          // No handle in the profile, so the sheet asks for the DELETE token.
          await tester.enterText(find.byType(TextField), 'DELETE');
          await tester.pumpAndSettle();
          final l10n = lookupAppLocalizations(const Locale('en'));
          await tester.tap(
            find.widgetWithText(
              DivineButton,
              l10n.deleteAccountDeleteAllContentButton,
            ),
          );
          await tester.pumpAndSettle();

          if (unmountDuring != null && unmountDuring != 'failure') {
            try {
              expect(find.byKey(const Key('delete')), findsNothing);
              expect(find.text('Finished'), findsOneWidget);
            } finally {
              // Keep the mocked repository/authService callback from hanging
              // forever if either assertion above fails.
              pendingOperation.complete();
            }
            await tester.pumpAndSettle();
          }
          expect(tester.takeException(), isNull);

          final receipt = container.read(
            submittedAccountDeletionAttemptProvider,
          );
          expect(receipt?.pubkeyHex, _pubkeyHex);
          expect(receipt?.attempt, same(_processing));
          expect(receipt?.vanishEventId, 'event-id');
          // The signer is gone the moment the coordinator accepts: the gate must
          // be fed by the record, never by a lookup. Read under real time so a
          // provider that reached the lookup fails here instead of hanging on
          // its retry timers.
          when(repository.fetchCurrent).thenThrow(
            const AccountDeletionRecoveryException(
              'Could not authorize deletion attempt request',
            ),
          );
          final current = await tester.runAsync(
            () => container.read(currentAccountDeletionAttemptProvider.future),
          );
          expect(current, same(_processing));
          verifyNever(repository.fetchCurrent);
          verify(authService.signOut).called(1);
          if (unmountDuring == 'failure') {
            final owner = container.read(
              submittedAccountDeletionMonitorProvider,
            )!;
            expect(
              owner.state.status,
              AccountDeletionRecoveryStatus.signOutFailed,
            );
            when(authService.signOut).thenAnswer((_) async {});
            await owner.retrySignOut();
            expect(
              owner.state.status,
              AccountDeletionRecoveryStatus.processing,
            );
            expect(
              container.read(submittedAccountDeletionAttemptProvider),
              isNotNull,
            );
            verify(authService.signOut).called(1);
          }
          await container
              .read(submittedAccountDeletionMonitorProvider)
              ?.close();
        },
      );
    }

    testWidgets(
      'a completed submit finishes cleanup without a dialog snackbar',
      (tester) async {
        String? activePubkey = _pubkeyHex;
        when(
          () => authService.currentPublicKeyHex,
        ).thenAnswer((_) => activePubkey);
        when(
          () => repository.submit(
            attemptId: any(named: 'attemptId'),
            vanishEventId: any(named: 'vanishEventId'),
          ),
        ).thenAnswer((_) async => _completed);
        when(
          () =>
              authService.signOut(deleteKeys: true, deleteLocalUserData: true),
        ).thenAnswer((_) async => activePubkey = null);

        SharedPreferences.setMockInitialValues(<String, Object>{});
        final sharedPreferences = await SharedPreferences.getInstance();
        final container = ProviderContainer(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(sharedPreferences),
            authServiceProvider.overrideWithValue(authService),
            currentAuthStateProvider.overrideWithValue(AuthState.authenticated),
            currentAuthRpcCapabilityProvider.overrideWithValue(
              AuthRpcCapability.rpcReady,
            ),
            accountDeletionServiceProvider.overrideWithValue(deletionService),
            accountDeletionRecoveryRepositoryProvider.overrideWithValue(
              repository,
            ),
            walletAccountDeletionGuardProvider.overrideWithValue(
              (_) async => null,
            ),
            ownedDivineUsernameProvider.overrideWith(
              (ref) async => const DivineUsernameNotFound(),
            ),
            fetchUserProfileProvider(
              _pubkeyHex,
            ).overrideWith((ref) async => null),
          ],
        );
        addTearDown(container.dispose);

        final router = GoRouter(
          routes: [
            GoRoute(
              path: '/',
              builder: (_, _) => Scaffold(
                body: Consumer(
                  builder: (context, ref, _) => ElevatedButton(
                    key: const Key('delete'),
                    onPressed: () => startAccountDeletionFlow(
                      context: context,
                      ref: ref,
                      screenName: 'Test',
                    ),
                    child: const Text('Delete'),
                  ),
                ),
              ),
            ),
          ],
        );
        addTearDown(router.dispose);
        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp.router(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              routerConfig: router,
            ),
          ),
        );

        await tester.tap(find.byKey(const Key('delete')));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField), 'DELETE');
        await tester.pumpAndSettle();
        final l10n = lookupAppLocalizations(const Locale('en'));
        await tester.tap(
          find.widgetWithText(
            DivineButton,
            l10n.deleteAccountDeleteAllContentButton,
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));

        final receipt = container.read(submittedAccountDeletionAttemptProvider);
        expect(receipt?.pubkeyHex, _pubkeyHex);
        expect(receipt?.attempt, same(_completed));
        verify(
          () =>
              authService.signOut(deleteKeys: true, deleteLocalUserData: true),
        ).called(1);
        verifyNever(() => authService.signOut());
        expect(find.text(l10n.accountDeletionRecoveryBody), findsNothing);
        expect(find.text(l10n.accountDeletionCancelAttemptBody), findsNothing);
        expect(find.text(l10n.accountDeletionProcessingBody), findsNothing);
        await container.read(submittedAccountDeletionMonitorProvider)?.close();
      },
    );
    testWidgets(
      'route disposal during receipt persistence still starts recovery',
      (tester) async {
        final preferences = createMockSharedPreferences();
        final persistGate = Completer<bool>();
        when(
          () => preferences.setString(any(), any()),
        ).thenAnswer((_) => persistGate.future);

        final container = ProviderContainer(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(preferences),
            authServiceProvider.overrideWithValue(authService),
            currentAuthStateProvider.overrideWithValue(AuthState.authenticated),
            currentAuthRpcCapabilityProvider.overrideWithValue(
              AuthRpcCapability.rpcReady,
            ),
            accountDeletionServiceProvider.overrideWithValue(deletionService),
            accountDeletionRecoveryRepositoryProvider.overrideWithValue(
              repository,
            ),
            walletAccountDeletionGuardProvider.overrideWithValue(
              (_) async => null,
            ),
            ownedDivineUsernameProvider.overrideWith(
              (ref) async => const DivineUsernameNotFound(),
            ),
            fetchUserProfileProvider(
              _pubkeyHex,
            ).overrideWith((ref) async => null),
          ],
        );
        addTearDown(container.dispose);

        final router = GoRouter(
          routes: [
            GoRoute(
              path: '/',
              builder: (_, _) => Scaffold(
                body: Consumer(
                  builder: (context, ref, _) => ElevatedButton(
                    key: const Key('delete'),
                    onPressed: () => startAccountDeletionFlow(
                      context: context,
                      ref: ref,
                      screenName: 'Test',
                    ),
                    child: const Text('Delete'),
                  ),
                ),
              ),
            ),
            GoRoute(
              path: '/finished',
              builder: (_, _) => const Scaffold(body: Text('Finished')),
            ),
          ],
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp.router(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              routerConfig: router,
            ),
          ),
        );

        await tester.tap(find.byKey(const Key('delete')));
        await tester.pumpAndSettle();
        await tester.enterText(find.byType(TextField), 'DELETE');
        await tester.pumpAndSettle();
        final l10n = lookupAppLocalizations(const Locale('en'));
        await tester.tap(
          find.widgetWithText(
            DivineButton,
            l10n.deleteAccountDeleteAllContentButton,
          ),
        );
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 400));
        // The receipt write is in flight and no submission has started yet.
        verify(() => preferences.setString(any(), any())).called(1);
        verifyNever(
          () => repository.submit(
            attemptId: any(named: 'attemptId'),
            vanishEventId: any(named: 'vanishEventId'),
          ),
        );

        // Leave the source route while the write is still pending, so the
        // callback can only reach the owner through the captured container.
        router.go('/finished');
        await tester.pumpAndSettle();
        expect(find.text('Finished'), findsOneWidget);
        expect(find.byKey(const Key('delete')), findsNothing);

        persistGate.complete(true);
        await tester.pumpAndSettle();

        final receipt = container.read(submittedAccountDeletionAttemptProvider);
        expect(receipt?.pubkeyHex, _pubkeyHex);
        verify(
          () => repository.submit(
            attemptId: any(named: 'attemptId'),
            vanishEventId: any(named: 'vanishEventId'),
          ),
        ).called(1);
        expect(receipt?.attempt, same(_processing));
        final owner = container.read(submittedAccountDeletionMonitorProvider);
        expect(
          owner?.state.status,
          isNot(AccountDeletionRecoveryStatus.initial),
        );
        await owner?.close();
      },
    );

    Future<_MockRecoveryCubit> tapDeleteWithOtherAccountPending(
      WidgetTester tester, {
      required AccountDeletionRecoveryState monitorState,
    }) async {
      final recoveryCubit = _MockRecoveryCubit();
      when(() => recoveryCubit.state).thenReturn(monitorState);
      when(() => recoveryCubit.resume(_processing)).thenAnswer((_) async {});
      SharedPreferences.setMockInitialValues(<String, Object>{});
      final sharedPreferences = await SharedPreferences.getInstance();
      final container = ProviderContainer(
        overrides: [
          sharedPreferencesProvider.overrideWithValue(sharedPreferences),
          authServiceProvider.overrideWithValue(authService),
          currentAuthStateProvider.overrideWithValue(AuthState.authenticated),
          currentAuthRpcCapabilityProvider.overrideWithValue(
            AuthRpcCapability.rpcReady,
          ),
          accountDeletionServiceProvider.overrideWithValue(deletionService),
          accountDeletionRecoveryRepositoryProvider.overrideWithValue(
            repository,
          ),
          ownedDivineUsernameProvider.overrideWith(
            (ref) async => const DivineUsernameNotFound(),
          ),
          fetchUserProfileProvider(
            _pubkeyHex,
          ).overrideWith((ref) async => null),
          submittedAccountDeletionMonitorProvider.overrideWithValue(
            recoveryCubit,
          ),
        ],
      );
      addTearDown(container.dispose);
      await container
          .read(submittedAccountDeletionAttemptProvider.notifier)
          .record(
            pubkeyHex: 'different-account-pubkey',
            attempt: _processing,
            vanishEventId: 'other-vanish-event-id',
          );

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: Consumer(
                builder: (context, ref, _) => ElevatedButton(
                  key: const Key('delete'),
                  onPressed: () => startAccountDeletionFlow(
                    context: context,
                    ref: ref,
                    screenName: 'Test',
                  ),
                  child: const Text('Delete'),
                ),
              ),
            ),
          ),
        ),
      );

      await tester.tap(find.byKey(const Key('delete')));
      await tester.pump();
      return recoveryCubit;
    }

    // Lets the flow run to wherever it would go if it were not blocked. Past
    // the block it opens the confirmation sheet, whose confirm button is what
    // this looks for.
    Future<void> expectFlowStopped(WidgetTester tester) async {
      await tester.pumpAndSettle();
      final l10n = lookupAppLocalizations(const Locale('en'));
      expect(
        find.widgetWithText(
          DivineButton,
          l10n.deleteAccountDeleteAllContentButton,
        ),
        findsNothing,
      );
    }

    testWidgets('a pending receipt blocks deletion for another account', (
      tester,
    ) async {
      final recoveryCubit = await tapDeleteWithOtherAccountPending(
        tester,
        monitorState: const AccountDeletionRecoveryState(
          status: AccountDeletionRecoveryStatus.processing,
          attempt: _processing,
          pollingPaused: true,
        ),
      );

      final l10n = lookupAppLocalizations(const Locale('en'));
      expect(
        find.text(l10n.accountDeletionOtherAccountPending),
        findsOneWidget,
      );
      expect(find.text(l10n.supportContactSupport), findsOneWidget);
      verify(() => recoveryCubit.resume(_processing)).called(1);
      await expectFlowStopped(tester);
    });

    testWidgets(
      'a pending receipt that is not overdue blocks deletion without support',
      (tester) async {
        final recoveryCubit = await tapDeleteWithOtherAccountPending(
          tester,
          monitorState: const AccountDeletionRecoveryState(
            status: AccountDeletionRecoveryStatus.processing,
            attempt: _processing,
          ),
        );

        final l10n = lookupAppLocalizations(const Locale('en'));
        expect(
          find.text(l10n.accountDeletionOtherAccountPending),
          findsOneWidget,
        );
        expect(find.text(l10n.supportContactSupport), findsNothing);
        verifyNever(() => recoveryCubit.resume(_processing));
        await expectFlowStopped(tester);
      },
    );

    testWidgets(
      'the blocked-delete explanation outlasts the default snackbar duration',
      (tester) async {
        await tapDeleteWithOtherAccountPending(
          tester,
          monitorState: const AccountDeletionRecoveryState(
            status: AccountDeletionRecoveryStatus.processing,
            attempt: _processing,
          ),
        );

        // Let the snackbar finish entering, wait past the 4-second default,
        // then let any dismissal animation run.
        await tester.pump(const Duration(milliseconds: 300));
        await tester.pump(const Duration(seconds: 6));
        await tester.pump(const Duration(milliseconds: 300));

        final l10n = lookupAppLocalizations(const Locale('en'));
        expect(
          find.text(l10n.accountDeletionOtherAccountPending),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'a pending receipt whose deletion failed blocks deletion with support',
      (tester) async {
        final recoveryCubit = await tapDeleteWithOtherAccountPending(
          tester,
          monitorState: const AccountDeletionRecoveryState(
            status: AccountDeletionRecoveryStatus.terminalFailure,
            attempt: _terminalFailure,
          ),
        );

        final l10n = lookupAppLocalizations(const Locale('en'));
        expect(
          find.text(l10n.accountDeletionOtherAccountPending),
          findsOneWidget,
        );
        expect(find.text(l10n.supportContactSupport), findsOneWidget);
        verifyNever(() => recoveryCubit.resume(_processing));
        await expectFlowStopped(tester);
      },
    );

    testWidgets(
      'a pending receipt whose submission is unconfirmed and overdue blocks '
      'deletion with support',
      (tester) async {
        final recoveryCubit = await tapDeleteWithOtherAccountPending(
          tester,
          monitorState: const AccountDeletionRecoveryState(
            status: AccountDeletionRecoveryStatus.confirmingSubmission,
            attempt: _recoverable,
            pollingPaused: true,
          ),
        );

        final l10n = lookupAppLocalizations(const Locale('en'));
        expect(find.text(l10n.supportContactSupport), findsOneWidget);
        verify(() => recoveryCubit.resume(_processing)).called(1);
        await expectFlowStopped(tester);
      },
    );

    testWidgets(
      'tapping Contact support after leaving the screen opens support '
      'without throwing',
      (tester) async {
        final recoveryCubit = _MockRecoveryCubit();
        when(() => recoveryCubit.state).thenReturn(
          const AccountDeletionRecoveryState(
            status: AccountDeletionRecoveryStatus.processing,
            attempt: _processing,
            pollingPaused: true,
          ),
        );
        when(() => recoveryCubit.resume(_processing)).thenAnswer((_) async {});
        SharedPreferences.setMockInitialValues(<String, Object>{});
        final sharedPreferences = await SharedPreferences.getInstance();
        final container = ProviderContainer(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(sharedPreferences),
            authServiceProvider.overrideWithValue(authService),
            currentAuthStateProvider.overrideWithValue(AuthState.authenticated),
            currentAuthRpcCapabilityProvider.overrideWithValue(
              AuthRpcCapability.rpcReady,
            ),
            accountDeletionServiceProvider.overrideWithValue(deletionService),
            accountDeletionRecoveryRepositoryProvider.overrideWithValue(
              repository,
            ),
            ownedDivineUsernameProvider.overrideWith(
              (ref) async => const DivineUsernameNotFound(),
            ),
            fetchUserProfileProvider(
              _pubkeyHex,
            ).overrideWith((ref) async => null),
            submittedAccountDeletionMonitorProvider.overrideWithValue(
              recoveryCubit,
            ),
          ],
        );
        addTearDown(container.dispose);
        await container
            .read(submittedAccountDeletionAttemptProvider.notifier)
            .record(
              pubkeyHex: 'different-account-pubkey',
              attempt: _processing,
              vanishEventId: 'other-vanish-event-id',
            );

        final router = GoRouter(
          routes: [
            GoRoute(
              path: '/',
              builder: (context, state) => Scaffold(
                body: Consumer(
                  builder: (context, ref, _) => ElevatedButton(
                    key: const Key('delete'),
                    onPressed: () => startAccountDeletionFlow(
                      context: context,
                      ref: ref,
                      screenName: 'Test',
                    ),
                    child: const Text('Delete'),
                  ),
                ),
              ),
            ),
            GoRoute(
              path: '/other',
              builder: (_, _) => const Scaffold(body: Text('Other screen')),
            ),
            GoRoute(
              path: RoutePaths.supportCenter,
              builder: (_, _) => const Scaffold(body: Text('Support center')),
            ),
          ],
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp.router(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              routerConfig: router,
            ),
          ),
        );

        await tester.tap(find.byKey(const Key('delete')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        final l10n = lookupAppLocalizations(const Locale('en'));
        expect(find.text(l10n.supportContactSupport), findsOneWidget);

        // Leave the screen that showed the snackbar; the app-level
        // ScaffoldMessenger keeps the action snackbar visible.
        router.go('/other');
        await tester.pumpAndSettle();
        expect(find.byKey(const Key('delete')), findsNothing);
        expect(find.text('Other screen'), findsOneWidget);
        expect(find.text(l10n.supportContactSupport), findsOneWidget);

        await tester.tap(find.text(l10n.supportContactSupport));
        await tester.pumpAndSettle();

        expect(tester.takeException(), isNull);
        expect(find.text('Support center'), findsOneWidget);
      },
    );

    testWidgets(
      'tapping Contact support after unmounting without GoRouter does not '
      'throw',
      (tester) async {
        final recoveryCubit = _MockRecoveryCubit();
        when(() => recoveryCubit.state).thenReturn(
          const AccountDeletionRecoveryState(
            status: AccountDeletionRecoveryStatus.processing,
            attempt: _processing,
            pollingPaused: true,
          ),
        );
        when(() => recoveryCubit.resume(_processing)).thenAnswer((_) async {});
        SharedPreferences.setMockInitialValues(<String, Object>{});
        final sharedPreferences = await SharedPreferences.getInstance();
        final container = ProviderContainer(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(sharedPreferences),
            authServiceProvider.overrideWithValue(authService),
            currentAuthStateProvider.overrideWithValue(AuthState.authenticated),
            currentAuthRpcCapabilityProvider.overrideWithValue(
              AuthRpcCapability.rpcReady,
            ),
            accountDeletionServiceProvider.overrideWithValue(deletionService),
            accountDeletionRecoveryRepositoryProvider.overrideWithValue(
              repository,
            ),
            ownedDivineUsernameProvider.overrideWith(
              (ref) async => const DivineUsernameNotFound(),
            ),
            fetchUserProfileProvider(
              _pubkeyHex,
            ).overrideWith((ref) async => null),
            submittedAccountDeletionMonitorProvider.overrideWithValue(
              recoveryCubit,
            ),
          ],
        );
        addTearDown(container.dispose);
        await container
            .read(submittedAccountDeletionAttemptProvider.notifier)
            .record(
              pubkeyHex: 'different-account-pubkey',
              attempt: _processing,
              vanishEventId: 'other-vanish-event-id',
            );

        final showTrigger = ValueNotifier<bool>(true);
        addTearDown(showTrigger.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: ValueListenableBuilder<bool>(
                  valueListenable: showTrigger,
                  builder: (context, visible, _) {
                    if (!visible) return const SizedBox.shrink();
                    return Consumer(
                      builder: (context, ref, _) => ElevatedButton(
                        key: const Key('delete'),
                        onPressed: () => startAccountDeletionFlow(
                          context: context,
                          ref: ref,
                          screenName: 'Test',
                        ),
                        child: const Text('Delete'),
                      ),
                    );
                  },
                ),
              ),
            ),
          ),
        );

        await tester.tap(find.byKey(const Key('delete')));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 500));

        final l10n = lookupAppLocalizations(const Locale('en'));
        expect(find.text(l10n.supportContactSupport), findsOneWidget);

        showTrigger.value = false;
        await tester.pump();
        expect(find.byKey(const Key('delete')), findsNothing);
        expect(find.text(l10n.supportContactSupport), findsOneWidget);

        await tester.tap(find.text(l10n.supportContactSupport));
        await tester.pump();

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'blocks account deletion and routes to Wallet when wallet guard reports '
      'unmoved funds or pending state',
      (tester) async {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        final sharedPreferences = await SharedPreferences.getInstance();
        final container = ProviderContainer(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(sharedPreferences),
            authServiceProvider.overrideWithValue(authService),
            currentAuthStateProvider.overrideWithValue(AuthState.authenticated),
            currentAuthRpcCapabilityProvider.overrideWithValue(
              AuthRpcCapability.rpcReady,
            ),
            accountDeletionServiceProvider.overrideWithValue(deletionService),
            accountDeletionRecoveryRepositoryProvider.overrideWithValue(
              repository,
            ),
            walletAccountDeletionGuardProvider.overrideWithValue(
              (_) async => const WalletAccountDeletionBlock(
                reason: WalletAccountDeletionBlockReason.hasBalance,
                balanceSats: 150,
              ),
            ),
          ],
        );
        addTearDown(container.dispose);

        var openedWallet = false;
        final router = GoRouter(
          routes: [
            GoRoute(
              path: '/',
              builder: (_, _) => Scaffold(
                body: Consumer(
                  builder: (context, ref, _) => ElevatedButton(
                    key: const Key('delete'),
                    onPressed: () => startAccountDeletionFlow(
                      context: context,
                      ref: ref,
                      screenName: 'Test',
                    ),
                    child: const Text('Delete'),
                  ),
                ),
              ),
            ),
            GoRoute(
              path: RoutePaths.wallet,
              builder: (_, _) {
                openedWallet = true;
                return const Scaffold(body: Text('Wallet Route'));
              },
            ),
          ],
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp.router(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              routerConfig: router,
            ),
          ),
        );

        await tester.tap(find.byKey(const Key('delete')));
        await tester.pumpAndSettle();

        final l10n = lookupAppLocalizations(const Locale('en'));
        expect(find.text(l10n.walletDeleteAccountBlockedTitle), findsOneWidget);
        expect(
          find.text(l10n.walletDeleteAccountBlockedBalanceAmount(150)),
          findsOneWidget,
        );
        verifyNever(
          () => deletionService.deleteAccount(
            onProgress: any(named: 'onProgress'),
            expectedPubkey: any(named: 'expectedPubkey'),
          ),
        );

        await tester.tap(find.text(l10n.walletOpenWalletAction));
        await tester.pumpAndSettle();
        expect(openedWallet, isTrue);
      },
    );

    testWidgets(
      'allows proceeding past unmovable wallet funds after explicit permanent '
      'forfeit confirmation',
      (tester) async {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        final sharedPreferences = await SharedPreferences.getInstance();
        final container = ProviderContainer(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(sharedPreferences),
            authServiceProvider.overrideWithValue(authService),
            currentAuthStateProvider.overrideWithValue(AuthState.authenticated),
            currentAuthRpcCapabilityProvider.overrideWithValue(
              AuthRpcCapability.rpcReady,
            ),
            accountDeletionServiceProvider.overrideWithValue(deletionService),
            accountDeletionRecoveryRepositoryProvider.overrideWithValue(
              repository,
            ),
            ownedDivineUsernameProvider.overrideWith(
              (ref) async => const DivineUsernameNotFound(),
            ),
            fetchUserProfileProvider(
              _pubkeyHex,
            ).overrideWith((ref) async => null),
            walletAccountDeletionGuardProvider.overrideWithValue(
              (_) async => const WalletAccountDeletionBlock(
                reason: WalletAccountDeletionBlockReason.hasBalance,
                balanceSats: 150,
              ),
            ),
          ],
        );
        addTearDown(container.dispose);

        final router = GoRouter(
          routes: [
            GoRoute(
              path: '/',
              builder: (_, _) => Scaffold(
                body: Consumer(
                  builder: (context, ref, _) => ElevatedButton(
                    key: const Key('delete'),
                    onPressed: () => startAccountDeletionFlow(
                      context: context,
                      ref: ref,
                      screenName: 'Test',
                    ),
                    child: const Text('Delete'),
                  ),
                ),
              ),
            ),
          ],
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp.router(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              routerConfig: router,
            ),
          ),
        );

        await tester.tap(find.byKey(const Key('delete')));
        await tester.pumpAndSettle();

        final l10n = lookupAppLocalizations(const Locale('en'));
        await tester.tap(find.text(l10n.walletDeleteAccountAnywayAction));
        await tester.pumpAndSettle();

        expect(find.text(l10n.walletDeleteAccountForfeitTitle), findsOneWidget);
        expect(
          find.text(l10n.walletDeleteAccountForfeitWarningAmount(150)),
          findsOneWidget,
        );

        await tester.tap(
          find.text(l10n.walletDeleteAccountConfirmForfeitAction),
        );
        await tester.pumpAndSettle();

        // Standard destructive account-deletion confirmation sheet opens next.
        expect(
          find.text(l10n.deleteAccountDeleteAllContentButton),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      're-checks wallet guard inside onConfirm and aborts if new funds arrive '
      'while confirmation sheet is open',
      (tester) async {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        final sharedPreferences = await SharedPreferences.getInstance();
        WalletAccountDeletionBlock? currentBlock;
        final container = ProviderContainer(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(sharedPreferences),
            authServiceProvider.overrideWithValue(authService),
            currentAuthStateProvider.overrideWithValue(AuthState.authenticated),
            currentAuthRpcCapabilityProvider.overrideWithValue(
              AuthRpcCapability.rpcReady,
            ),
            accountDeletionServiceProvider.overrideWithValue(deletionService),
            accountDeletionRecoveryRepositoryProvider.overrideWithValue(
              repository,
            ),
            ownedDivineUsernameProvider.overrideWith(
              (ref) async => const DivineUsernameNotFound(),
            ),
            fetchUserProfileProvider(
              _pubkeyHex,
            ).overrideWith((ref) async => null),
            walletAccountDeletionGuardProvider.overrideWithValue(
              (_) async => currentBlock,
            ),
          ],
        );
        addTearDown(container.dispose);

        final router = GoRouter(
          routes: [
            GoRoute(
              path: '/',
              builder: (_, _) => Scaffold(
                body: Consumer(
                  builder: (context, ref, _) => ElevatedButton(
                    key: const Key('delete'),
                    onPressed: () => startAccountDeletionFlow(
                      context: context,
                      ref: ref,
                      screenName: 'Test',
                    ),
                    child: const Text('Delete'),
                  ),
                ),
              ),
            ),
          ],
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp.router(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              routerConfig: router,
            ),
          ),
        );

        await tester.tap(find.byKey(const Key('delete')));
        await tester.pumpAndSettle();

        // Funds arrive while the user is typing DELETE in the sheet.
        currentBlock = const WalletAccountDeletionBlock(
          reason: WalletAccountDeletionBlockReason.hasBalance,
          balanceSats: 21,
        );

        await tester.enterText(find.byType(TextField), 'DELETE');
        await tester.pumpAndSettle();
        final l10n = lookupAppLocalizations(const Locale('en'));
        await tester.tap(
          find.widgetWithText(
            DivineButton,
            l10n.deleteAccountDeleteAllContentButton,
          ),
        );
        await tester.pumpAndSettle();

        verifyNever(
          () => deletionService.deleteAccount(
            onProgress: any(named: 'onProgress'),
            expectedPubkey: any(named: 'expectedPubkey'),
          ),
        );
        expect(
          find.text(l10n.walletDeleteAccountBlockedBalanceAmount(21)),
          findsOneWidget,
        );
      },
    );

    testWidgets(
      'after a forfeit, a balance that arrives before confirmation still '
      'aborts deletion',
      (tester) async {
        SharedPreferences.setMockInitialValues(<String, Object>{});
        final sharedPreferences = await SharedPreferences.getInstance();
        // The person accepts losing a pending export, then a deposit lands
        // while they type DELETE. The primary reason does not change, so only
        // a comparison of the whole block can catch the new balance.
        var currentBlock = const WalletAccountDeletionBlock(
          reason: WalletAccountDeletionBlockReason.hasPendingExport,
          hasPendingExport: true,
        );
        final container = ProviderContainer(
          overrides: [
            sharedPreferencesProvider.overrideWithValue(sharedPreferences),
            authServiceProvider.overrideWithValue(authService),
            currentAuthStateProvider.overrideWithValue(AuthState.authenticated),
            currentAuthRpcCapabilityProvider.overrideWithValue(
              AuthRpcCapability.rpcReady,
            ),
            accountDeletionServiceProvider.overrideWithValue(deletionService),
            accountDeletionRecoveryRepositoryProvider.overrideWithValue(
              repository,
            ),
            ownedDivineUsernameProvider.overrideWith(
              (ref) async => const DivineUsernameNotFound(),
            ),
            fetchUserProfileProvider(
              _pubkeyHex,
            ).overrideWith((ref) async => null),
            walletAccountDeletionGuardProvider.overrideWithValue(
              (_) async => currentBlock,
            ),
          ],
        );
        addTearDown(container.dispose);

        final router = GoRouter(
          routes: [
            GoRoute(
              path: '/',
              builder: (_, _) => Scaffold(
                body: Consumer(
                  builder: (context, ref, _) => ElevatedButton(
                    key: const Key('delete'),
                    onPressed: () => startAccountDeletionFlow(
                      context: context,
                      ref: ref,
                      screenName: 'Test',
                    ),
                    child: const Text('Delete'),
                  ),
                ),
              ),
            ),
          ],
        );
        addTearDown(router.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp.router(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              routerConfig: router,
            ),
          ),
        );

        await tester.tap(find.byKey(const Key('delete')));
        await tester.pumpAndSettle();
        final l10n = lookupAppLocalizations(const Locale('en'));
        await tester.tap(find.text(l10n.walletDeleteAccountAnywayAction));
        await tester.pumpAndSettle();
        await tester.tap(
          find.text(l10n.walletDeleteAccountConfirmForfeitAction),
        );
        await tester.pumpAndSettle();

        currentBlock = const WalletAccountDeletionBlock(
          reason: WalletAccountDeletionBlockReason.hasPendingExport,
          hasPendingExport: true,
          balanceSats: 21,
        );

        await tester.enterText(find.byType(TextField), 'DELETE');
        await tester.pumpAndSettle();
        await tester.tap(
          find.widgetWithText(
            DivineButton,
            l10n.deleteAccountDeleteAllContentButton,
          ),
        );
        await tester.pumpAndSettle();

        verifyNever(
          () => deletionService.deleteAccount(
            onProgress: any(named: 'onProgress'),
            expectedPubkey: any(named: 'expectedPubkey'),
          ),
        );
        expect(
          find.text(l10n.walletDeleteAccountBlockedExport),
          findsOneWidget,
        );
        // The second warning offers no forfeit; the person starts over.
        expect(find.text(l10n.walletDeleteAccountAnywayAction), findsNothing);
      },
    );
  });
}
