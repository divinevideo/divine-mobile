// ABOUTME: Unit tests for ZapSheetCubit covering presets, outcomes, and top-up.
// ABOUTME: Enforces that PaymentOutcome.unknown does not allow blind retry.

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:openvine/features/wallet/bloc/zap_sheet_cubit.dart';
import 'package:wallet_repository/wallet_repository.dart';

class _StubWalletRepository implements WalletRepository {
  _StubWalletRepository({int balanceSats = 100})
    : _snapshot = WalletSnapshot(
        isEnabled: true,
        isInitialized: true,
        balances: <WalletUnitBalance>[
          WalletUnitBalance(
            mintUrl: 'https://mint.example.com',
            unit: 'sat',
            amount: balanceSats,
            proofCount: balanceSats > 0 ? 1 : 0,
          ),
        ],
        mints: const <String>['https://mint.example.com'],
      );

  WalletSnapshot _snapshot;
  final _controller = StreamController<WalletSnapshot>.broadcast();
  ZapPaymentResult nextZapResult = const ZapPaymentResult(
    outcome: PaymentOutcome.paid,
    amountSats: 21,
    rail: ZapRail.nutzap,
  );
  int nextClaimMinted = 0;

  @override
  String? get pendingExportedToken => null;

  @override
  Future<bool> checkExportedToken() async => true;

  @override
  bool get isEnabled => true;

  @override
  Stream<WalletSnapshot> get snapshotStream => _controller.stream;

  @override
  WalletSnapshot get currentSnapshot => _snapshot;

  @override
  Future<WalletInitResult> ensureInitialized({
    bool userInitiated = false,
  }) async => WalletInitResult(
    status: WalletInitStatus.adopted,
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
    quoteId: 'q-topup',
    bolt11: 'lnbc10u1ptopup',
    amountSats: amountSats,
    unit: 'sat',
  );

  @override
  Future<int> claimDeposit({
    required String mintUrl,
    required String quoteId,
  }) async {
    if (nextClaimMinted > 0) {
      final total = _snapshot.totalSats + nextClaimMinted;
      _snapshot = WalletSnapshot(
        isEnabled: true,
        isInitialized: true,
        balances: <WalletUnitBalance>[
          WalletUnitBalance(
            mintUrl: mintUrl,
            unit: 'sat',
            amount: total,
            proofCount: 2,
          ),
        ],
        mints: _snapshot.mints,
      );
      _controller.add(_snapshot);
    }
    return nextClaimMinted;
  }

  @override
  Future<int> redeemCashuToken(String encodedToken) async => 0;

  @override
  Future<String> exportCashuToken({
    required int amountSats,
    String? mintUrl,
    String? memo,
  }) async => '';

  @override
  Future<MeltQuotePreview> previewWithdrawInvoice({
    required String bolt11,
    String? mintUrl,
  }) async => MeltQuotePreview(
    mintUrl: mintUrl ?? 'https://mint.example.com',
    quoteId: 'mq-1',
    bolt11: bolt11,
    amountSats: 21,
    feeReserveSats: 1,
  );

  @override
  TokenRedeemPreview inspectTokenForRedeem(String encodedToken) =>
      TokenRedeemPreview(
        encodedToken: encodedToken,
        mintUrl: 'https://mint.example.com',
        amountSats: 21,
        unit: 'sat',
        isConfiguredMint: true,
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
  }) async => nextZapResult;

  @override
  Future<ZapPaymentResult?> resumeZap(ZapTarget target) async => null;

  final acknowledged = <String>[];

  @override
  Future<void> acknowledgeZap(ZapTarget target, String confirmationId) async {
    acknowledged.add(confirmationId);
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

void main() {
  const target = ZapTarget(
    recipientPubkey:
        'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
  );

  group('ZapSheetCubit', () {
    test(
      'defaults to 21 sats, updates amount/comment, and sends zap',
      () async {
        final repo = _StubWalletRepository(balanceSats: 200);
        addTearDown(repo.dispose);
        final cubit = ZapSheetCubit(walletRepository: repo, target: target);
        addTearDown(cubit.close);

        expect(cubit.state.selectedAmountSats, 21);
        cubit
          ..selectAmount(100)
          ..setComment('Great loop!');
        expect(cubit.state.selectedAmountSats, 100);
        expect(cubit.state.comment, 'Great loop!');

        await cubit.sendZap();
        expect(cubit.state.phase, ZapSheetPhase.result);
        expect(cubit.state.lastResult?.outcome, PaymentOutcome.paid);
      },
    );

    test('forbids retryFromFailure on PaymentOutcome.unknown', () async {
      final repo = _StubWalletRepository(balanceSats: 200)
        ..nextZapResult = const ZapPaymentResult(
          outcome: PaymentOutcome.unknown,
          amountSats: 21,
          rail: ZapRail.lightningMelt,
          errorMessage: 'Network timeout',
        );
      addTearDown(repo.dispose);
      final cubit = ZapSheetCubit(walletRepository: repo, target: target);
      addTearDown(cubit.close);

      await cubit.sendZap();
      expect(cubit.state.phase, ZapSheetPhase.result);
      expect(cubit.state.lastResult?.outcome, PaymentOutcome.unknown);

      // Must NOT clear uncertain result back to idle.
      cubit.retryFromFailure();
      expect(cubit.state.phase, ZapSheetPhase.result);
      expect(cubit.state.lastResult?.outcome, PaymentOutcome.unknown);
    });

    test('allows retryFromFailure on PaymentOutcome.failed', () async {
      final repo = _StubWalletRepository(balanceSats: 200)
        ..nextZapResult = const ZapPaymentResult(
          outcome: PaymentOutcome.failed,
          amountSats: 21,
          errorMessage: 'Route failed',
        );
      addTearDown(repo.dispose);
      final cubit = ZapSheetCubit(walletRepository: repo, target: target);
      addTearDown(cubit.close);

      await cubit.sendZap();
      expect(cubit.state.phase, ZapSheetPhase.result);
      cubit.retryFromFailure();
      expect(cubit.state.phase, ZapSheetPhase.idle);
      expect(cubit.state.lastResult, isNull);
    });

    test('supports inline deposit flow for insufficient balance', () async {
      final repo = _StubWalletRepository(balanceSats: 0);
      addTearDown(repo.dispose);
      final cubit = ZapSheetCubit(walletRepository: repo, target: target);
      addTearDown(cubit.close);

      expect(cubit.state.hasSufficientBalance, isFalse);
      expect(cubit.state.shortfallSats, 21);

      await cubit.startInlineDeposit();
      expect(cubit.state.phase, ZapSheetPhase.depositing);
      expect(cubit.state.depositQuote?.amountSats, 21);

      repo.nextClaimMinted = 0;
      await cubit.checkInlineDeposit();
      expect(cubit.state.depositStillPending, isTrue);

      repo.nextClaimMinted = 21;
      await cubit.checkInlineDeposit();
      expect(cubit.state.phase, ZapSheetPhase.idle);
      expect(cubit.state.hasSufficientBalance, isTrue);
    });

    test('acknowledging a paid Zap clears it in the repository', () async {
      final repo = _StubWalletRepository(balanceSats: 200)
        ..nextZapResult = const ZapPaymentResult(
          outcome: PaymentOutcome.paid,
          amountSats: 21,
          rail: ZapRail.lightningMelt,
          confirmationId: 'op-1',
        );
      addTearDown(repo.dispose);
      final cubit = ZapSheetCubit(walletRepository: repo, target: target);
      addTearDown(cubit.close);

      await cubit.sendZap();
      expect(await cubit.acknowledgePayment(), isTrue);

      expect(repo.acknowledged, ['op-1']);
    });

    test('keeps the Zap note out of diagnostics', () {
      final repo = _StubWalletRepository();
      addTearDown(repo.dispose);
      final cubit = ZapSheetCubit(walletRepository: repo, target: target)
        ..setComment('private note');
      addTearDown(cubit.close);

      expect(cubit.state.toString(), isNot(contains('private note')));
    });
  });
}
