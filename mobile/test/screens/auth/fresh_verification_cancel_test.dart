// ABOUTME: Exercises fresh verification ownership through both real signup callers
// ABOUTME: Fresh close preserves resume credentials; restored close consumes only its attempt

import 'package:bloc_test/bloc_test.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:keycast_flutter/keycast_flutter.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/blocs/divine_auth/divine_auth_cubit.dart';
import 'package:openvine/blocs/email_verification/email_verification_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/social_sign_in_providers.dart';
import 'package:openvine/repositories/social_sign_in_repository.dart';
import 'package:openvine/router/routes/auth_routes.dart';
import 'package:openvine/router/routes/router_guards.dart';
import 'package:openvine/screens/auth/create_account_screen.dart';
import 'package:openvine/screens/auth/email_verification_screen.dart';
import 'package:openvine/screens/auth/login_options_screen.dart';
import 'package:openvine/services/pending_verification_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/test_provider_overrides.dart';

class _Storage extends Mock implements FlutterSecureStorage {}

class _OAuth extends Mock implements KeycastOAuth {}

class _SocialSignIn extends Mock implements SocialSignInRepository {}

class _Verification extends MockCubit<EmailVerificationState>
    implements EmailVerificationCubit {}

void main() {
  setUpAll(() => registerFallbackValue(SocialProvider.google));

  group('fresh verification ownership', () {
    for (final createAccount in [true, false]) {
      for (final successor in [false, true]) {
        final caller = createAccount ? 'create account' : 'sign in';
        testWidgets(
          '$caller fresh close preserves PIN resume; restored close scopes cleanup (successor $successor)',
          (tester) async {
            SharedPreferences.setMockInitialValues({});
            final preferences = await SharedPreferences.getInstance();
            final storage = _Storage();
            final records = <String, String>{};
            when(
              () => storage.write(
                key: any(named: 'key'),
                value: any(named: 'value'),
              ),
            ).thenAnswer((call) async {
              records[call.namedArguments[#key]! as String] =
                  call.namedArguments[#value]! as String;
            });
            when(() => storage.read(key: any(named: 'key'))).thenAnswer(
              (call) async => records[call.namedArguments[#key]! as String],
            );
            when(() => storage.delete(key: any(named: 'key')))
                .thenAnswer((call) async {
                  records.remove(call.namedArguments[#key]! as String);
                });
            final pendingService = PendingVerificationService(
              storage,
              preferences,
              storageQueue: PendingVerificationStorageQueue(),
            );
            final saved = (await pendingService.save(
              deviceCode: 'older-device',
              verifier: 'older-verifier',
              email: 'signup@example.com',
            ))!;
            final auth = createMockAuthService();
            when(() => auth.isAnonymous).thenReturn(false);
            when(() => auth.hasExpiredOAuthSession).thenReturn(false);
            final social = _SocialSignIn();
            when(() => social.isAvailable(any())).thenReturn(false);
            when(social.confirmAvailability).thenAnswer((_) async {});
            final verification = _Verification();
            const polling = EmailVerificationState(
              status: EmailVerificationStatus.polling,
              pendingEmail: 'signup@example.com',
            );
            whenListen(
              verification,
              const Stream<EmailVerificationState>.empty(),
              initialState: polling,
            );
            when(() => verification.submitPin(any())).thenAnswer((_) async {});
            final router = GoRouter(
              initialLocation: '/entry',
              routes: [
                GoRoute(path: '/', builder: (_, _) => const Scaffold()),
                GoRoute(
                  path: '/entry',
                  builder: (_, _) => createAccount
                      ? const CreateAccountScreen()
                      : const LoginOptionsScreen(),
                ),
                ...authRoutes().where(
                  (route) =>
                      route is GoRoute &&
                      route.path == EmailVerificationScreen.path,
                ),
              ],
            );
            addTearDown(router.dispose);
            await tester.pumpWidget(
              ProviderScope(
                overrides: [
                  ...getStandardTestOverrides(
                    mockAuthService: auth,
                    mockSharedPreferences: preferences,
                  ),
                  oauthClientProvider.overrideWithValue(_OAuth()),
                  pendingVerificationServiceProvider.overrideWithValue(
                    pendingService,
                  ),
                  socialSignInRepositoryProvider.overrideWithValue(social),
                ],
                child: BlocProvider<EmailVerificationCubit>.value(
                  value: verification,
                  child: MaterialApp.router(
                    localizationsDelegates: appLocalizationsDelegates,
                    supportedLocales: AppLocalizations.supportedLocales,
                    theme: VineTheme.theme,
                    routerConfig: router,
                  ),
                ),
              ),
            );
            await tester.pumpAndSettle();
            final authCubit = BlocProvider.of<DivineAuthCubit>(
              tester.element(find.byType(DivineAuthTextField).first),
            );
            authCubit.emitIfOpen(
              DivineAuthEmailVerification(
                email: saved.email,
                deviceCode: saved.deviceCode,
                verifier: saved.verifier,
                attemptId: saved.attemptId,
              ),
            );
            await tester.pump();
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 400));
            expect(find.byType(EmailVerificationScreen), findsOneWidget);
            verify(
              () => verification.startPolling(
                deviceCode: saved.deviceCode,
                verifier: saved.verifier,
                email: saved.email,
              ),
            ).called(1);
            final freshUri = router.routeInformationProvider.value.uri;
            expect(freshUri.queryParameters, isNot(contains('email')));
            expect(freshUri.queryParameters, isNot(contains('deviceCode')));
            expect(freshUri.queryParameters, isNot(contains('verifier')));
            await tester.tap(
              find.byWidgetPredicate(
                (w) => w is DivineIcon && w.icon == DivineIconName.x,
              ),
            );
            await tester.pumpAndSettle();
            expect(find.byType(EmailVerificationScreen), findsNothing);
            final retained = await pendingService.loadAttempt(saved.attemptId!);
            expect(
              retained?.deviceCode,
              saved.deviceCode,
              reason: 'Fresh signup close must keep the credentials for later PIN/email-link resume',
            );
            expect(retained?.verifier, saved.verifier);
            expect(retained?.email, saved.email);
            expect(freshUri.queryParameters, {'attempt': saved.attemptId});

            // Actual restoration opts into the escape-hatch cleanup contract.
            clearInteractions(verification);
            router.go(pendingEmailVerificationRestoreLocation(retained)!);
            await tester.pump();
            await tester.pump();
            await tester.pump(const Duration(milliseconds: 400));
            verify(
              () => verification.startPolling(
                deviceCode: saved.deviceCode,
                verifier: saved.verifier,
                email: saved.email,
              ),
            ).called(1);
            final l10n = lookupAppLocalizations(const Locale('en'));
            expect(find.text(l10n.authVerificationPinPrompt), findsOneWidget);
            await tester.enterText(find.byType(TextFormField), '123456');
            await tester.pump();
            await tester.tap(
              find.widgetWithText(DivineButton, l10n.authVerificationPinSubmit),
            );
            await tester.pump();
            verify(() => verification.submitPin('123456')).called(1);
            if (successor) {
              // Keep A's old payload around so the restored close must actually
              // consume A; merely checking the now-current pointer would miss it.
              when(() => storage.delete(key: saved.attemptId!))
                  .thenThrow(StateError('synthetic cleanup refusal'));
              await pendingService.save(
                deviceCode: 'newer-device',
                verifier: 'newer-verifier',
                email: saved.email,
              );
              expect(records[saved.attemptId], contains('older-device'));
            }
            await tester.tap(
              find.byWidgetPredicate(
                (w) => w is DivineIcon && w.icon == DivineIconName.x,
              ),
            );
            await tester.pumpAndSettle();
            expect(find.byType(EmailVerificationScreen), findsNothing);
            final afterRestoreClose = await pendingService.load();
            if (successor) {
              expect(afterRestoreClose?.deviceCode, 'newer-device');
              expect(afterRestoreClose?.verifier, 'newer-verifier');
              expect(afterRestoreClose?.email, saved.email);
              expect(records[saved.attemptId], '{}');
            } else {
              expect(afterRestoreClose, isNull);
            }
          },
        );
      }
    }
  });
}
