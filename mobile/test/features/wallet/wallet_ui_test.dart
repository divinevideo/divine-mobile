// ABOUTME: Widget tests for WalletView, ZapBottomSheetBody, and disabled slots.
// ABOUTME: Verifies both enabled UI rendering (via DI) and disabled zero-UI.

import 'dart:async';

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart';
import 'package:openvine/features/wallet/bloc/wallet_bloc.dart';
import 'package:openvine/features/wallet/bloc/zap_sheet_cubit.dart';
import 'package:openvine/features/wallet/screens/wallet_screen.dart';
import 'package:openvine/features/wallet/widgets/wallet_settings_tile.dart';
import 'package:openvine/features/wallet/widgets/zap_bottom_sheet.dart';
import 'package:openvine/features/wallet/widgets/zap_profile_action.dart';
import 'package:openvine/features/wallet/widgets/zap_video_action.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:wallet_repository/wallet_repository.dart';

class _TestWalletRepository implements WalletRepository {
  _TestWalletRepository({
    required WalletSnapshot snapshot,
    this.savedZapResult,
    this.nextZapResult = const ZapPaymentResult(
      outcome: PaymentOutcome.paid,
      amountSats: 21,
    ),
  }) : _snapshot = snapshot;

  final WalletSnapshot _snapshot;
  final ZapPaymentResult nextZapResult;
  ZapPaymentResult? savedZapResult;
  final acknowledgedZaps = <(ZapTarget, String)>[];
  final _controller = StreamController<WalletSnapshot>.broadcast();

  @override
  String? get pendingExportedToken => null;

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
  Future<int> redeemCashuToken(String encodedToken) async => 0;

  @override
  Future<String> exportCashuToken({
    required int amountSats,
    String? mintUrl,
    String? memo,
  }) async => 'cashuB_test';

  @override
  Future<ZapPaymentResult> meltToInvoice({
    required String bolt11,
    String? mintUrl,
  }) async => nextZapResult;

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
      expect(find.text('https://mint.example.com'), findsOneWidget);
      expect(find.text('alice@divine.video'), findsOneWidget);
      expect(find.text('Deposit'), findsOneWidget);
      expect(find.text('Withdraw'), findsOneWidget);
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
              mintUrl: 'https://other-mint.example.com',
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
      expect(find.text('https://mint.example.com'), findsOneWidget);
      expect(find.text('https://other-mint.example.com'), findsOneWidget);
      expect(find.text('50 sats'), findsOneWidget);
    });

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
  });
}
