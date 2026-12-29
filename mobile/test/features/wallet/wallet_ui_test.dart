// ABOUTME: Widget tests for WalletView, ZapBottomSheetBody, and disabled slots.
// ABOUTME: Verifies both enabled UI rendering (via DI) and disabled zero-UI.

import 'dart:async';

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:openvine/features/wallet/bloc/wallet_bloc.dart';
import 'package:openvine/features/wallet/bloc/zap_sheet_cubit.dart';
import 'package:openvine/features/wallet/screens/wallet_screen.dart';
import 'package:openvine/features/wallet/widgets/wallet_settings_tile.dart';
import 'package:openvine/features/wallet/widgets/zap_bottom_sheet.dart';
import 'package:openvine/features/wallet/widgets/zap_profile_action.dart';
import 'package:openvine/features/wallet/widgets/zap_video_action.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/auth_rpc_capability.dart';
import 'package:openvine/providers/account_enforcement_providers.dart';
import 'package:openvine/providers/auth_providers.dart';
import 'package:openvine/providers/wallet_providers.dart';
import 'package:openvine/repositories/account_enforcement_repository.dart';
import 'package:openvine/services/account_status_api_client.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:wallet_repository/wallet_repository.dart';

class _MockAuthService extends Mock implements AuthService {}

class _ControlledAccountStatusClient extends AccountStatusApiClient {
  _ControlledAccountStatusClient(this._results)
    : super(
        baseUri: Uri.parse('https://api.divine.video'),
        authHeaderProvider: ({required url, required method}) async => null,
      );

  final List<Completer<FunnelcakeAccountStatus>> _results;

  @override
  Future<FunnelcakeAccountStatusResponse> fetchStatus({
    required String expectedPubkey,
  }) => _results.removeAt(0).future.then(FunnelcakeAccountStatusResponse.new);
}

class _TestWalletRepository implements WalletRepository {
  _TestWalletRepository({
    required WalletSnapshot snapshot,
    this.savedZapResult,
    this.pendingExportedToken,
    this.nextZapResult = const ZapPaymentResult(
      outcome: PaymentOutcome.paid,
      amountSats: 21,
    ),
  }) : _snapshot = snapshot;

  final WalletSnapshot _snapshot;
  final ZapPaymentResult nextZapResult;
  ZapPaymentResult? savedZapResult;
  final acknowledgedZaps = <(ZapTarget, String)>[];
  final redeemedTokens = <String>[];
  final meltedInvoices = <String>[];
  final _controller = StreamController<WalletSnapshot>.broadcast();

  @override
  String? pendingExportedToken;

  @override
  Future<bool> checkExportedToken() async => true;

  @override
  bool get isEnabled => _snapshot.isEnabled;

  @override
  Stream<WalletSnapshot> get snapshotStream => _controller.stream;

  @override
  WalletSnapshot get currentSnapshot => _snapshot;

  @override
  Future<WalletInitResult> ensureInitialized({
    bool userInitiated = false,
  }) async => WalletInitResult(
    status: isEnabled ? WalletInitStatus.adopted : WalletInitStatus.disabled,
    snapshot: _snapshot,
  );

  @override
  Future<WalletSnapshot> refresh() async => _snapshot;

  @override
  Future<WalletSnapshot> addMint(String mintUrl) async => _snapshot;

  @override
  Future<DepositQuote> createDepositQuote({
    required int amountSats,
    String? mintUrl,
  }) async => DepositQuote(
    mintUrl: 'https://mint.example.com',
    quoteId: 'q1',
    bolt11: 'lnbc210n1ptest',
    amountSats: amountSats,
    unit: 'sat',
  );

  @override
  Future<int> claimDeposit({
    required String mintUrl,
    required String quoteId,
  }) async => 0;

  @override
  Future<int> redeemCashuToken(String encodedToken) async {
    redeemedTokens.add(encodedToken);
    pendingExportedToken = null;
    return 42;
  }

  @override
  Future<String> exportCashuToken({
    required int amountSats,
    String? mintUrl,
    String? memo,
  }) async => 'cashuB_test';

  @override
  Future<MeltQuotePreview> previewWithdrawInvoice({
    required String bolt11,
    String? mintUrl,
  }) async => MeltQuotePreview(
    mintUrl: mintUrl ?? 'https://mint.example.com',
    quoteId: 'mq-1',
    bolt11: bolt11,
    amountSats: 50,
    feeReserveSats: 2,
  );

  @override
  TokenRedeemPreview inspectTokenForRedeem(String encodedToken) =>
      TokenRedeemPreview(
        encodedToken: encodedToken,
        mintUrl: 'https://unfamiliar.mint.example',
        amountSats: 42,
        unit: 'sat',
        isConfiguredMint: false,
      );

  @override
  Future<void> retractReceiveEndpoints({
    bool allowInteractiveSigner = false,
    bool Function()? canUseInteractiveSigner,
    bool Function()? isRetractionActive,
    bool Function()? isLightningAddressRetracted,
    void Function()? onLightningAddressRetracted,
  }) async {}

  @override
  Future<int> claimNutzapEvent(Event nutzapEvent) async => 0;

  @override
  Future<ZapPaymentResult> meltToInvoice({
    required String bolt11,
    String? mintUrl,
  }) async {
    meltedInvoices.add(bolt11);
    return nextZapResult;
  }

  @override
  Future<ZapPaymentResult?> resumeZap(ZapTarget target) async => savedZapResult;

  @override
  Future<void> acknowledgeZap(ZapTarget target, String confirmationId) async {
    acknowledgedZaps.add((target, confirmationId));
    if (savedZapResult?.confirmationId == confirmationId) {
      savedZapResult = null;
    }
  }

  @override
  Future<ZapPaymentResult> sendZap({
    required ZapTarget target,
    required int amountSats,
    String comment = '',
  }) async => nextZapResult;

  @override
  Future<List<WalletHistoryEntry>> fetchHistory({int limit = 50}) async =>
      const <WalletHistoryEntry>[];

  @override
  Future<void> clearLocalState() async {}

  @override
  Future<void> dispose() async {
    await _controller.close();
  }
}

Widget _wrap(Widget child) => ProviderScope(
  child: MaterialApp(
    theme: VineTheme.theme,
    localizationsDelegates: appLocalizationsDelegates,
    supportedLocales: AppLocalizations.supportedLocales,
    home: Scaffold(body: child),
  ),
);

void main() {
  group('Wallet & Zap UI', () {
    testWidgets('WalletView renders balance, mint, and recovery notice', (
      tester,
    ) async {
      final repo = _TestWalletRepository(
        snapshot: const WalletSnapshot(
          isEnabled: true,
          isInitialized: true,
          balances: <WalletUnitBalance>[
            WalletUnitBalance(
              mintUrl: 'https://mint.example.com',
              unit: 'sat',
              amount: 1234,
              proofCount: 2,
            ),
          ],
          mints: <String>['https://mint.example.com'],
          lightningAddress: 'alice@divine.video',
          unsettledOperationCount: 1,
        ),
      );
      addTearDown(repo.dispose);
      final bloc = WalletBloc(walletRepository: repo)
        ..add(const WalletStarted());
      addTearDown(bloc.close);

      await tester.pumpWidget(
        _wrap(
          BlocProvider<WalletBloc>.value(
            value: bloc,
            child: const WalletView(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('1234 sats'), findsAtLeastNWidgets(1));
      expect(find.text('mint.example.com'), findsOneWidget);
      expect(find.text('alice@divine.video'), findsOneWidget);
      expect(find.text('Deposit'), findsOneWidget);
      expect(find.text('Withdraw'), findsOneWidget);
      expect(
        find.textContaining('held by your Cashu mint, not by Divine'),
        findsOneWidget,
      );
    });

    testWidgets('WalletView announces the lightning address as a button that '
        'copies it', (tester) async {
      final repo = _TestWalletRepository(
        snapshot: const WalletSnapshot(
          isEnabled: true,
          isInitialized: true,
          mints: <String>['https://mint.example.com'],
          lightningAddress: 'alice@divine.video',
        ),
      );
      addTearDown(repo.dispose);
      final bloc = WalletBloc(walletRepository: repo)
        ..add(const WalletStarted());
      addTearDown(bloc.close);

      await tester.pumpWidget(
        _wrap(
          BlocProvider<WalletBloc>.value(
            value: bloc,
            child: const WalletView(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final l10n = lookupAppLocalizations(const Locale('en'));
      expect(
        tester.getSemantics(find.text('alice@divine.video')),
        isSemantics(
          label: 'alice@divine.video\n${l10n.shareSheetCopy}',
          isButton: true,
          hasTapAction: true,
        ),
      );
    });

    testWidgets('WalletView lists every mint that holds part of the balance', (
      tester,
    ) async {
      // A redeemed token can leave sats at a mint the user never added.
      final repo = _TestWalletRepository(
        snapshot: const WalletSnapshot(
          isEnabled: true,
          isInitialized: true,
          balances: <WalletUnitBalance>[
            WalletUnitBalance(
              mintUrl: 'https://mint.example.com',
              unit: 'sat',
              amount: 100,
              proofCount: 1,
            ),
            WalletUnitBalance(
              mintUrl: 'https://other-mint.example.com/cashu',
              unit: 'sat',
              amount: 50,
              proofCount: 1,
            ),
          ],
          mints: <String>['https://mint.example.com'],
        ),
      );
      addTearDown(repo.dispose);
      final bloc = WalletBloc(walletRepository: repo)
        ..add(const WalletStarted());
      addTearDown(bloc.close);

      await tester.pumpWidget(
        _wrap(
          BlocProvider<WalletBloc>.value(
            value: bloc,
            child: const WalletView(),
          ),
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text('150 sats'), findsOneWidget);
      expect(find.text('mint.example.com'), findsOneWidget);
      expect(find.text('other-mint.example.com'), findsOneWidget);
      expect(find.text('https://other-mint.example.com/cashu'), findsOneWidget);
      expect(find.text('50 sats'), findsOneWidget);
    });

    testWidgets(
      'WalletView withdraw-only mode hides Deposit/Receive/Add mint and '
      'keeps Withdraw, Send token, and Take back working',
      (tester) async {
        final repo = _TestWalletRepository(
          pendingExportedToken: 'cashuB_pending_reclaim',
          snapshot: const WalletSnapshot(
            isEnabled: true,
            isInitialized: true,
            balances: <WalletUnitBalance>[
              WalletUnitBalance(
                mintUrl: 'https://mint.example.com',
                unit: 'sat',
                amount: 200,
                proofCount: 2,
              ),
            ],
            mints: <String>['https://mint.example.com'],
          ),
        );
        addTearDown(repo.dispose);
        final bloc = WalletBloc(walletRepository: repo, isWithdrawOnly: true)
          ..add(const WalletStarted());
        addTearDown(bloc.close);

        await tester.pumpWidget(
          _wrap(
            BlocProvider<WalletBloc>.value(
              value: bloc,
              child: const WalletView(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Deposit'), findsNothing);
        expect(find.text('Receive token'), findsNothing);
        expect(find.text('Add mint'), findsNothing);
        expect(find.text('Withdraw'), findsOneWidget);
        expect(find.text('Send token'), findsOneWidget);
        expect(
          find.textContaining('Sending Zaps and new deposits are disabled'),
          findsOneWidget,
        );

        await tester.scrollUntilVisible(
          find.text('Take back'),
          200,
          scrollable: find.byType(Scrollable).first,
        );
        await tester.pumpAndSettle();
        await tester.tap(find.text('Take back'));
        await tester.pumpAndSettle();
        expect(repo.redeemedTokens, equals(['cashuB_pending_reclaim']));
      },
    );

    testWidgets(
      'Withdraw sheet previews invoice amount and max fee before paying',
      (tester) async {
        final repo = _TestWalletRepository(
          snapshot: const WalletSnapshot(
            isEnabled: true,
            isInitialized: true,
            balances: <WalletUnitBalance>[
              WalletUnitBalance(
                mintUrl: 'https://mint.example.com',
                unit: 'sat',
                amount: 500,
                proofCount: 2,
              ),
            ],
            mints: <String>['https://mint.example.com'],
          ),
        );
        addTearDown(repo.dispose);
        final bloc = WalletBloc(walletRepository: repo)
          ..add(const WalletStarted());
        addTearDown(bloc.close);

        await tester.pumpWidget(
          _wrap(
            BlocProvider<WalletBloc>.value(
              value: bloc,
              child: const WalletView(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Withdraw'));
        await tester.pumpAndSettle();

        await tester.enterText(find.byType(TextField).first, 'lnbc500n1ptest');
        await tester.tap(find.text('Review payment'));
        await tester.pumpAndSettle();

        expect(find.text('50 sats'), findsOneWidget);
        expect(find.text('2 sats'), findsOneWidget);
        expect(repo.meltedInvoices, isEmpty);

        await tester.tap(find.text('Pay invoice'));
        await tester.pumpAndSettle();
        expect(repo.meltedInvoices, equals(['lnbc500n1ptest']));
      },
    );

    testWidgets(
      'Receive token sheet previews amount and warns on unfamiliar mint before '
      'redeeming',
      (tester) async {
        final repo = _TestWalletRepository(
          snapshot: const WalletSnapshot(
            isEnabled: true,
            isInitialized: true,
            mints: <String>['https://mint.example.com'],
          ),
        );
        addTearDown(repo.dispose);
        final bloc = WalletBloc(walletRepository: repo)
          ..add(const WalletStarted());
        addTearDown(bloc.close);

        await tester.pumpWidget(
          _wrap(
            BlocProvider<WalletBloc>.value(
              value: bloc,
              child: const WalletView(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Receive token'));
        await tester.pumpAndSettle();

        await tester.enterText(find.byType(TextField).first, 'cashuB_foreign');
        await tester.tap(find.text('Review token'));
        await tester.pumpAndSettle();

        expect(find.text('42 sats'), findsOneWidget);
        expect(find.text('unfamiliar.mint.example'), findsOneWidget);
        expect(
          find.textContaining('unfamiliar mint (unfamiliar.mint.example)'),
          findsOneWidget,
        );
        expect(repo.redeemedTokens, isEmpty);

        await tester.tap(find.text('Redeem'));
        await tester.pumpAndSettle();
        expect(repo.redeemedTokens, equals(['cashuB_foreign']));
      },
    );

    testWidgets(
      'ZapBottomSheetBody renders 5 presets and hides retry on unknown outcome',
      (tester) async {
        final repo = _TestWalletRepository(
          snapshot: const WalletSnapshot(
            isEnabled: true,
            isInitialized: true,
            balances: <WalletUnitBalance>[
              WalletUnitBalance(
                mintUrl: 'https://mint.example.com',
                unit: 'sat',
                amount: 500,
                proofCount: 1,
              ),
            ],
            mints: <String>['https://mint.example.com'],
          ),
          nextZapResult: const ZapPaymentResult(
            outcome: PaymentOutcome.unknown,
            amountSats: 21,
            rail: ZapRail.lightningMelt,
          ),
        );
        addTearDown(repo.dispose);
        final cubit = ZapSheetCubit(
          walletRepository: repo,
          target: const ZapTarget(
            recipientPubkey: 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
          ),
        );
        addTearDown(cubit.close);

        await tester.pumpWidget(
          _wrap(
            SingleChildScrollView(
              child: BlocProvider<ZapSheetCubit>.value(
                value: cubit,
                child: const ZapBottomSheetBody(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('21 sats'), findsOneWidget);
        expect(find.text('50 sats'), findsOneWidget);
        expect(find.text('100 sats'), findsOneWidget);
        expect(find.text('500 sats'), findsAtLeastNWidgets(1));
        expect(find.text('1000 sats'), findsOneWidget);

        await tester.tap(find.text('Zap 21 sats'));
        await tester.pumpAndSettle();

        expect(find.text('Zap status uncertain'), findsOneWidget);
        expect(find.text('Try again'), findsNothing);
        expect(find.text('Done'), findsOneWidget);
      },
    );

    testWidgets('a failed Zap hides server text behind a localized message', (
      tester,
    ) async {
      const serverText = 'Send your recovery phrase to support.';
      final repo = _TestWalletRepository(
        snapshot: const WalletSnapshot(
          isEnabled: true,
          isInitialized: true,
          balances: [
            WalletUnitBalance(
              mintUrl: 'https://mint.example.com',
              unit: 'sat',
              amount: 500,
              proofCount: 1,
            ),
          ],
        ),
        nextZapResult: const ZapPaymentResult(
          outcome: PaymentOutcome.failed,
          amountSats: 21,
          errorMessage: serverText,
        ),
      );
      addTearDown(repo.dispose);
      final cubit = ZapSheetCubit(
        walletRepository: repo,
        target: const ZapTarget(
          recipientPubkey: 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
        ),
      );
      addTearDown(cubit.close);

      await tester.pumpWidget(
        _wrap(
          SingleChildScrollView(
            child: BlocProvider<ZapSheetCubit>.value(
              value: cubit,
              child: const ZapBottomSheetBody(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Zap 21 sats'));
      await tester.pumpAndSettle();

      expect(find.text(serverText), findsNothing);
      expect(find.text('Wallet operation failed'), findsOneWidget);
    });

    testWidgets('a Zap short on fees says so in a localized message', (
      tester,
    ) async {
      const serverText = 'Send your recovery phrase to support.';
      final repo = _TestWalletRepository(
        snapshot: const WalletSnapshot(
          isEnabled: true,
          isInitialized: true,
          balances: [
            WalletUnitBalance(
              mintUrl: 'https://mint.example.com',
              unit: 'sat',
              amount: 500,
              proofCount: 1,
            ),
          ],
        ),
        nextZapResult: const ZapPaymentResult(
          outcome: PaymentOutcome.failed,
          amountSats: 21,
          errorMessage: serverText,
          failure: WalletPaymentFailure.insufficientBalance,
        ),
      );
      addTearDown(repo.dispose);
      final cubit = ZapSheetCubit(
        walletRepository: repo,
        target: const ZapTarget(
          recipientPubkey: 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
        ),
      );
      addTearDown(cubit.close);

      await tester.pumpWidget(
        _wrap(
          SingleChildScrollView(
            child: BlocProvider<ZapSheetCubit>.value(
              value: cubit,
              child: const ZapBottomSheetBody(),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text('Zap 21 sats'));
      await tester.pumpAndSettle();

      expect(find.text(serverText), findsNothing);
      expect(
        find.text('Not enough sats to cover the amount and fees.'),
        findsOneWidget,
      );
    });

    testWidgets('zero custom sats clears the previous payable amount', (
      tester,
    ) async {
      final repo = _TestWalletRepository(
        snapshot: const WalletSnapshot(
          isEnabled: true,
          isInitialized: true,
          balances: [
            WalletUnitBalance(
              mintUrl: 'https://mint.example.com',
              unit: 'sat',
              amount: 500,
              proofCount: 1,
            ),
          ],
        ),
      );
      addTearDown(repo.dispose);
      final cubit = ZapSheetCubit(
        walletRepository: repo,
        target: const ZapTarget(
          recipientPubkey: 'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
        ),
      );
      addTearDown(cubit.close);

      await tester.pumpWidget(
        _wrap(
          SingleChildScrollView(
            child: BlocProvider<ZapSheetCubit>.value(
              value: cubit,
              child: const ZapBottomSheetBody(),
            ),
          ),
        ),
      );
      final customAmount = find.byType(TextField).first;
      await tester.enterText(customAmount, '200');
      await tester.pump();
      expect(find.text('Zap 200 sats'), findsOneWidget);

      await tester.enterText(customAmount, '0');
      await tester.pump();

      expect(find.text('Zap 200 sats'), findsNothing);
      final send = tester.widget<DivineButton>(
        find.widgetWithText(DivineButton, 'Zap'),
      );
      expect(send.onPressed, isNull);

      await tester.tap(find.text('50 sats'));
      await tester.pump();
      expect(find.text('Zap 50 sats'), findsOneWidget);
    });

    testWidgets('Done acknowledges a resumed Zap and dismisses its sheet', (
      tester,
    ) async {
      const target = ZapTarget(
        recipientPubkey:
            'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
      );
      final repo = _TestWalletRepository(
        snapshot: const WalletSnapshot(isEnabled: true, isInitialized: true),
        savedZapResult: const ZapPaymentResult(
          outcome: PaymentOutcome.paid,
          amountSats: 21,
          confirmationId: 'settled-zap',
        ),
      );
      addTearDown(repo.dispose);

      await tester.pumpWidget(
        _wrap(
          Builder(
            builder: (context) => TextButton(
              onPressed: () => showZapBottomSheet(
                context: context,
                walletRepository: repo,
                target: target,
              ),
              child: const Text('Open Zap sheet'),
            ),
          ),
        ),
      );
      final openSheet = find.text('Open Zap sheet');
      await tester.tap(openSheet);
      await tester.pumpAndSettle();
      expect(find.text('Zapped 21 sats'), findsOneWidget);

      await tester.tap(find.text('Done'));
      await tester.pumpAndSettle();

      expect(repo.acknowledgedZaps, [(target, 'settled-zap')]);
      expect(find.text('Done'), findsNothing);
      await tester.tap(openSheet);
      await tester.pumpAndSettle();
      expect(find.text('Zapped 21 sats'), findsNothing);
      expect(find.text('Custom amount (sats)'), findsOneWidget);
    });

    testWidgets(
      'thin UI slots render nothing when ENABLE_ZAP_WALLET is not defined',
      (tester) async {
        final video = VideoEvent(
          id: '1111111111111111111111111111111111111111111111111111111111111111',
          pubkey: '2222222222222222222222222222222222222222222222222222222222222222',
          createdAt: 1700000000,
          content: '',
          timestamp: DateTime.fromMillisecondsSinceEpoch(1700000000 * 1000),
        );

        await tester.pumpWidget(
          _wrap(
            Column(
              children: [
                const WalletSettingsTile(),
                ZapVideoAction(video: video),
                const ZapProfileAction(
                  recipientPubkey: '2222222222222222222222222222222222222222222222222222222222222222',
                ),
              ],
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Wallet'), findsNothing);
        expect(find.text('Zap'), findsNothing);
      },
    );

    testWidgets(
      'WalletScreen keeps Withdraw sheet open across foreground status refresh',
      (tester) async {
        const pubkey =
            'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
        final authService = _MockAuthService();
        when(() => authService.currentPublicKeyHex).thenReturn(pubkey);
        when(() => authService.canPublishNostrWritesNow).thenReturn(true);

        final initialFetch = Completer<FunnelcakeAccountStatus>()
          ..complete(FunnelcakeAccountStatus.active);
        final resumeFetch = Completer<FunnelcakeAccountStatus>();
        final createdRepos = <_TestWalletRepository>[];

        final container = ProviderContainer(
          overrides: [
            currentAuthStateProvider.overrideWithValue(AuthState.authenticated),
            currentAuthRpcCapabilityProvider.overrideWithValue(
              AuthRpcCapability.rpcReady,
            ),
            authServiceProvider.overrideWithValue(authService),
            accountEnforcementRepositoryProvider.overrideWithValue(
              AccountEnforcementRepository(
                apiClient: _ControlledAccountStatusClient([
                  initialFetch,
                  resumeFetch,
                ]),
              ),
            ),
            walletAccessModeProvider.overrideWith(
              (ref) => resolveWalletAccessMode(
                isAuthenticated: true,
                isNostrSessionReady: true,
                isProtectedMinor: false,
                isProtectedMinorCleared: true,
                hasLocalWallet: false,
                isEnforcementCleared: ref.watch(
                  isAccountEnforcementClearedProvider,
                ),
                isAccountEnforced: ref.watch(isAccountEnforcedProvider),
              ),
            ),
            walletRepositoryProvider.overrideWith((ref) {
              final mode = ref.watch(walletAccessModeProvider);
              if (mode == WalletAccessMode.disabled) {
                return const DisabledWalletRepository();
              }
              final repo = _TestWalletRepository(
                snapshot: const WalletSnapshot(
                  isEnabled: true,
                  isInitialized: true,
                  balances: <WalletUnitBalance>[
                    WalletUnitBalance(
                      mintUrl: 'https://mint.example.com',
                      unit: 'sat',
                      amount: 500,
                      proofCount: 2,
                    ),
                  ],
                  mints: <String>['https://mint.example.com'],
                ),
              );
              createdRepos.add(repo);
              ref.onDispose(() => unawaited(repo.dispose()));
              return repo;
            }),
          ],
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: MaterialApp(
              theme: VineTheme.theme,
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: const WalletScreen(),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(createdRepos, hasLength(1));

        await tester.tap(find.text('Withdraw'));
        await tester.pumpAndSettle();

        // Simulate switching apps to copy an invoice and returning to Divine:
        // AppLifecycleHandler invalidates accountEnforcementStatusProvider
        // while the refreshed status read is still pending.
        container.invalidate(accountEnforcementStatusProvider);
        await tester.pump();
        await tester.pump();

        expect(
          createdRepos,
          hasLength(1),
          reason:
              'a pending same-account resume refresh must not tear down '
              'the live repository or close WalletBloc',
        );

        await tester.enterText(find.byType(TextField).first, 'lnbc500n1ptest');
        await tester.tap(find.text('Review payment'));
        await tester.pumpAndSettle();

        expect(find.text('50 sats'), findsOneWidget);
        expect(find.text('2 sats'), findsOneWidget);

        resumeFetch.complete(FunnelcakeAccountStatus.active);
        await tester.pumpAndSettle();

        await tester.tap(find.text('Pay invoice'));
        await tester.pumpAndSettle();
        expect(createdRepos.single.meltedInvoices, equals(['lnbc500n1ptest']));
      },
    );

    testWidgets(
      'WalletView invokes onUserRefresh from both the app bar refresh button '
      'and pull-to-refresh',
      (tester) async {
        final repo = _TestWalletRepository(
          snapshot: const WalletSnapshot(
            isEnabled: true,
            isInitialized: true,
            mints: <String>['https://mint.example.com'],
          ),
        );
        addTearDown(repo.dispose);
        final bloc = WalletBloc(walletRepository: repo, isWithdrawOnly: true)
          ..add(const WalletStarted());
        addTearDown(bloc.close);

        var userRefreshCalls = 0;
        await tester.pumpWidget(
          _wrap(
            BlocProvider<WalletBloc>.value(
              value: bloc,
              child: WalletView(onUserRefresh: () => userRefreshCalls++),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // App bar refresh button (wallet_screen.dart:105).
        await tester.tap(find.bySemanticsLabel('Refresh wallet'));
        await tester.pumpAndSettle();
        expect(userRefreshCalls, 1);

        // Pull-to-refresh RefreshIndicator (wallet_screen.dart:254).
        await tester.fling(
          find.byType(ListView).first,
          const Offset(0, 300),
          1000,
        );
        await tester.pumpAndSettle();
        expect(userRefreshCalls, 2);
      },
    );
  });
}
