// ABOUTME: Unit tests for WalletBloc covering init, deposits, tokens, and melts.
// ABOUTME: Verifies PaymentOutcome.unknown maps to withdrawUncertain feedback.

import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:openvine/features/wallet/bloc/wallet_bloc.dart';
import 'package:wallet_repository/wallet_repository.dart';

class _FakeWalletRepository implements WalletRepository {
  _FakeWalletRepository({
    WalletSnapshot? initialSnapshot,
  }) : _snapshot =
           initialSnapshot ??
           const WalletSnapshot(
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
             lightningAddress: 'alice@divine.video',
           );

  @override
  String? pendingExportedToken;

  Object? exportCheckError;
  bool exportRedeemed = false;

  @override
  Future<bool> checkExportedToken() async {
    if (exportCheckError case final error?) throw error;
    if (exportRedeemed) pendingExportedToken = null;
    return exportRedeemed;
  }

  @override
  bool get isEnabled => true;

  WalletSnapshot _snapshot;
  final _controller = StreamController<WalletSnapshot>.broadcast();
  WalletInitStatus nextInitStatus = WalletInitStatus.adopted;
  int nextClaimMinted = 0;
  ZapPaymentResult nextMeltResult = const ZapPaymentResult(
    outcome: PaymentOutcome.paid,
    amountSats: 100,
    feeSats: 1,
    rail: ZapRail.lightningMelt,
  );
  List<WalletHistoryEntry> historyEntries = const <WalletHistoryEntry>[
    WalletHistoryEntry(
      eventId: 'h1',
      direction: WalletHistoryDirection.incoming,
      amount: 500,
      unit: 'sat',
      createdAt: 1700000000,
    ),
  ];

  @override
  Stream<WalletSnapshot> get snapshotStream => _controller.stream;

  @override
  WalletSnapshot get currentSnapshot => _snapshot;

  void _emit(WalletSnapshot snapshot) {
    _snapshot = snapshot;
    _controller.add(snapshot);
  }

  @override
  Future<MeltQuotePreview> previewWithdrawInvoice({
    required String bolt11,
    String? mintUrl,
  }) async {
    if (previewWithdrawError case final error?) throw error;
    return nextWithdrawPreview ??
        MeltQuotePreview(
          mintUrl: mintUrl ?? 'https://mint.example.com',
          quoteId: 'mq-1',
          bolt11: bolt11,
          amountSats: 100,
          feeReserveSats: 2,
        );
  }

  @override
  TokenRedeemPreview inspectTokenForRedeem(String encodedToken) {
    if (previewRedeemError case final error?) throw error;
    return nextRedeemPreview ??
        TokenRedeemPreview(
          encodedToken: encodedToken,
          mintUrl: 'https://mint.example.com',
          amountSats: 42,
          unit: 'sat',
          isConfiguredMint: true,
        );
  }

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

  Object? previewWithdrawError;
  MeltQuotePreview? nextWithdrawPreview;
  Object? previewRedeemError;
  TokenRedeemPreview? nextRedeemPreview;
  int ensureInitializedCalls = 0;
  int depositCalls = 0;
  int addMintCalls = 0;

  @override
  Future<WalletInitResult> ensureInitialized({
    bool userInitiated = false,
  }) async {
    ensureInitializedCalls++;
    return WalletInitResult(status: nextInitStatus, snapshot: _snapshot);
  }

  @override
  Future<WalletSnapshot> refresh() async => _snapshot;

  @override
  Future<WalletSnapshot> addMint(String mintUrl) async {
    addMintCalls++;
    final updated = WalletSnapshot(
      isEnabled: true,
      isInitialized: true,
      balances: _snapshot.balances,
      mints: <String>[..._snapshot.mints, mintUrl],
    );
    _emit(updated);
    return updated;
  }

  @override
  Future<DepositQuote> createDepositQuote({
    required int amountSats,
    String? mintUrl,
  }) async {
    depositCalls++;
    return DepositQuote(
      mintUrl: mintUrl ?? 'https://mint.example.com',
      quoteId: 'q-123',
      bolt11: 'lnbc10u1ptest',
      amountSats: amountSats,
      unit: 'sat',
    );
  }

  @override
  Future<int> claimDeposit({
    required String mintUrl,
    required String quoteId,
  }) async {
    if (nextClaimMinted > 0) {
      final newTotal = _snapshot.totalSats + nextClaimMinted;
      _emit(
        WalletSnapshot(
          isEnabled: true,
          isInitialized: true,
          balances: <WalletUnitBalance>[
            WalletUnitBalance(
              mintUrl: mintUrl,
              unit: 'sat',
              amount: newTotal,
              proofCount: 3,
            ),
          ],
          mints: _snapshot.mints,
        ),
      );
    }
    return nextClaimMinted;
  }

  @override
  Future<int> redeemCashuToken(String encodedToken) async {
    final newTotal = _snapshot.totalSats + 42;
    _emit(
      WalletSnapshot(
        isEnabled: true,
        isInitialized: true,
        balances: <WalletUnitBalance>[
          WalletUnitBalance(
            mintUrl: 'https://mint.example.com',
            unit: 'sat',
            amount: newTotal,
            proofCount: 3,
          ),
        ],
        mints: _snapshot.mints,
      ),
    );
    return 42;
  }

  @override
  Future<String> exportCashuToken({
    required int amountSats,
    String? mintUrl,
    String? memo,
  }) async => 'cashuB_exported_$amountSats';

  @override
  Future<ZapPaymentResult> meltToInvoice({
    required String bolt11,
    String? mintUrl,
  }) async => nextMeltResult;

  @override
  Future<ZapPaymentResult?> resumeZap(ZapTarget target) async => null;

  @override
  Future<void> acknowledgeZap(ZapTarget target, String confirmationId) async {}

  @override
  Future<ZapPaymentResult> sendZap({
    required ZapTarget target,
    required int amountSats,
    String comment = '',
  }) async => nextMeltResult;

  @override
  Future<List<WalletHistoryEntry>> fetchHistory({int limit = 50}) async =>
      historyEntries;

  @override
  Future<void> clearLocalState() async {}

  @override
  Future<void> dispose() async {
    await _controller.close();
  }
}

void main() {
  group('WalletBloc', () {
    test('emits disabled state for DisabledWalletRepository', () async {
      final bloc = WalletBloc(
        walletRepository: const DisabledWalletRepository(),
      );
      addTearDown(bloc.close);

      bloc.add(const WalletStarted());
      await pumpEventQueue();

      expect(bloc.state.status, WalletViewStatus.disabled);
    });

    test('loads snapshot, history, and handles signer decline', () async {
      final repo = _FakeWalletRepository()
        ..pendingExportedToken = 'cashuB_pending_export';
      addTearDown(repo.dispose);
      final bloc = WalletBloc(walletRepository: repo);
      addTearDown(bloc.close);

      repo.nextInitStatus = WalletInitStatus.signerRefused;
      bloc.add(const WalletStarted());
      await bloc.stream.firstWhere((s) => !s.isBusy);
      expect(bloc.state.status, WalletViewStatus.needsApproval);

      repo.nextInitStatus = WalletInitStatus.adopted;
      bloc.add(const WalletStarted());
      await bloc.stream.firstWhere(
        (s) => s.status == WalletViewStatus.ready && !s.isBusy,
      );
      expect(bloc.state.snapshot.totalSats, 500);
      expect(bloc.state.history, hasLength(1));
      expect(bloc.state.exportedToken, 'cashuB_pending_export');
      expect(bloc.state.toString(), isNot(contains('cashuB_pending_export')));
    });

    test('handles deposit quote creation, pending check, and claim', () async {
      final repo = _FakeWalletRepository();
      addTearDown(repo.dispose);
      final bloc = WalletBloc(walletRepository: repo);
      addTearDown(bloc.close);

      bloc.add(const WalletStarted());
      await bloc.stream.firstWhere(
        (s) => s.status == WalletViewStatus.ready && !s.isBusy,
      );

      bloc.add(const WalletDepositRequested(amountSats: 250));
      await bloc.stream.firstWhere((s) => s.activeDepositQuote != null);
      expect(bloc.state.activeDepositQuote!.amountSats, 250);

      repo.nextClaimMinted = 0;
      bloc.add(const WalletDepositClaimRequested());
      await bloc.stream.firstWhere(
        (s) => s.feedback.kind == WalletFeedbackKind.depositPending,
      );
      expect(bloc.state.activeDepositQuote, isNotNull);

      repo.nextClaimMinted = 250;
      bloc.add(const WalletDepositClaimRequested());
      await bloc.stream.firstWhere(
        (s) => s.feedback.kind == WalletFeedbackKind.depositClaimed,
      );
      expect(bloc.state.activeDepositQuote, isNull);
      expect(bloc.state.snapshot.totalSats, 750);
    });

    test(
      'handles redeem, export, addMint, and uncertain melt outcome',
      () async {
        final repo = _FakeWalletRepository();
        addTearDown(repo.dispose);
        final bloc = WalletBloc(walletRepository: repo);
        addTearDown(bloc.close);

        bloc.add(const WalletStarted());
        await bloc.stream.firstWhere(
          (s) => s.status == WalletViewStatus.ready && !s.isBusy,
        );

        bloc.add(const WalletRedeemTokenRequested('cashuB_test'));
        await bloc.stream.firstWhere(
          (s) => s.feedback.kind == WalletFeedbackKind.tokenRedeemed,
        );
        expect(bloc.state.feedback.amountSats, 42);

        bloc.add(const WalletExportTokenRequested(amountSats: 21));
        await bloc.stream.firstWhere((s) => s.exportedToken != null);
        expect(bloc.state.exportedToken, 'cashuB_exported_21');

        bloc.add(const WalletExportChecked());
        await bloc.stream.firstWhere(
          (s) => s.feedback.kind == WalletFeedbackKind.paymentPending,
        );
        expect(bloc.state.exportedToken, 'cashuB_exported_21');

        repo.exportRedeemed = true;
        bloc.add(const WalletExportChecked());
        await bloc.stream.firstWhere((s) => s.exportedToken == null);

        bloc.add(const WalletAddMintRequested('https://mint2.example.com'));
        await bloc.stream.firstWhere(
          (s) => s.feedback.kind == WalletFeedbackKind.mintAdded,
        );
        expect(
          bloc.state.snapshot.mints,
          contains('https://mint2.example.com'),
        );

        repo.nextMeltResult = const ZapPaymentResult(
          outcome: PaymentOutcome.unknown,
          amountSats: 100,
          rail: ZapRail.lightningMelt,
          errorMessage: 'Timeout during melt',
        );
        bloc.add(const WalletWithdrawInvoiceRequested(bolt11: 'lnbc1u1ptest'));
        await bloc.stream.firstWhere(
          (s) => s.feedback.kind == WalletFeedbackKind.withdrawUncertain,
        );
        expect(bloc.state.feedback.isError, isTrue);
      },
    );

    test(
      'reports an error when checking the export hits a closed session',
      () async {
        final repo = _FakeWalletRepository()
          ..exportCheckError = StateError('Wallet session ended');
        addTearDown(repo.dispose);
        final bloc = WalletBloc(walletRepository: repo);
        addTearDown(bloc.close);
        bloc.add(const WalletStarted());
        await bloc.stream.firstWhere(
          (s) => s.status == WalletViewStatus.ready && !s.isBusy,
        );

        bloc.add(const WalletExportChecked());
        await bloc.stream.firstWhere(
          (s) => s.feedback.kind == WalletFeedbackKind.error,
        );
      },
    );

    test(
      'previews withdraw invoice and Cashu token and handles invalid input',
      () async {
        final repo = _FakeWalletRepository();
        addTearDown(repo.dispose);
        final bloc = WalletBloc(walletRepository: repo);
        addTearDown(bloc.close);

        bloc.add(const WalletStarted());
        await bloc.stream.firstWhere(
          (s) => s.status == WalletViewStatus.ready && !s.isBusy,
        );

        bloc.add(const WalletWithdrawPreviewRequested(bolt11: 'lnbc1u1ptest'));
        await bloc.stream.firstWhere((s) => s.pendingWithdrawPreview != null);
        expect(bloc.state.pendingWithdrawPreview!.amountSats, 100);
        expect(bloc.state.pendingWithdrawPreview!.feeReserveSats, 2);

        bloc.add(const WalletWithdrawPreviewCleared());
        await bloc.stream.firstWhere((s) => s.pendingWithdrawPreview == null);

        repo.previewWithdrawError = StateError('invalid bolt11');
        bloc.add(const WalletWithdrawPreviewRequested(bolt11: 'bad-invoice'));
        await bloc.stream.firstWhere(
          (s) => s.feedback.kind == WalletFeedbackKind.error,
        );
        expect(bloc.state.feedback.failure, WalletPaymentFailure.invalidInput);

        repo.nextRedeemPreview = const TokenRedeemPreview(
          encodedToken: 'cashuB_foreign',
          mintUrl: 'https://foreign.mint.example',
          amountSats: 21,
          unit: 'sat',
          isConfiguredMint: false,
        );
        bloc.add(const WalletRedeemPreviewRequested('cashuB_foreign'));
        await bloc.stream.firstWhere((s) => s.pendingRedeemPreview != null);
        expect(bloc.state.pendingRedeemPreview!.isConfiguredMint, isFalse);
        expect(
          bloc.state.pendingRedeemPreview!.mintHost,
          'foreign.mint.example',
        );

        bloc.add(const WalletRedeemPreviewCleared());
        await bloc.stream.firstWhere((s) => s.pendingRedeemPreview == null);

        repo.previewRedeemError = const FormatException('bad token');
        bloc.add(const WalletRedeemPreviewRequested('not-a-token'));
        await bloc.stream.firstWhere(
          (s) => s.feedback.kind == WalletFeedbackKind.error,
        );
        expect(bloc.state.feedback.failure, WalletPaymentFailure.invalidInput);
      },
    );

    test('withdraw-only mode skips ensureInitialized and blocks deposit and addMint '
        'while allowing withdraw and export', () async {
      final repo = _FakeWalletRepository();
      addTearDown(repo.dispose);
      final bloc = WalletBloc(walletRepository: repo, isWithdrawOnly: true);
      addTearDown(bloc.close);

      bloc.add(const WalletStarted());
      await bloc.stream.firstWhere(
        (s) => s.status == WalletViewStatus.ready && !s.isBusy,
      );
      expect(repo.ensureInitializedCalls, 0);

      bloc.add(const WalletDepositRequested(amountSats: 100));
      bloc.add(const WalletAddMintRequested('https://new.mint.example'));
      await pumpEventQueue();
      expect(repo.depositCalls, 0);
      expect(repo.addMintCalls, 0);

      bloc.add(const WalletExportTokenRequested(amountSats: 21));
      await bloc.stream.firstWhere((s) => s.exportedToken != null);
      expect(bloc.state.exportedToken, 'cashuB_exported_21');

      bloc.add(const WalletWithdrawInvoiceRequested(bolt11: 'lnbc1u1ptest'));
      await bloc.stream.firstWhere(
        (s) => s.feedback.kind == WalletFeedbackKind.withdrawPaid,
      );
    });
  });
}
