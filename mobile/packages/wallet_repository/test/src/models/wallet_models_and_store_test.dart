// ABOUTME: Unit tests for wallet_repository domain models and WAL persistence.
// ABOUTME: Covers Equatable value semantics, JSON roundtrips, and target keys.

import 'package:cashu_client/cashu_client.dart';
import 'package:test/test.dart';
import 'package:wallet_repository/wallet_repository.dart';

void main() {
  const validC =
      '0279be667ef9dcbbac55a06295ce870b07029bfcdb2dce28d959f2815b16f81798';
  const pubkey =
      '4f355bdcb7cc0af728ef3cceb9615d90684bb5b2ca5f859ab0f0b704075871aa';

  group('Wallet models value semantics', () {
    test('constructs and compares all domain models and targetLockKey', () {
      const bal = WalletUnitBalance(
        mintUrl: 'https://mint-1.example.com',
        unit: 'sat',
        amount: 21,
        proofCount: 2,
      );
      expect(
        bal,
        equals(
          const WalletUnitBalance(
            mintUrl: 'https://mint-1.example.com',
            unit: 'sat',
            amount: 21,
            proofCount: 2,
          ),
        ),
      );
      expect(bal.props, hasLength(4));

      const snap = WalletSnapshot(
        isEnabled: true,
        isInitialized: true,
        walletPubkeyXOnly: pubkey,
        mints: <String>['https://mint-1.example.com'],
        balances: <WalletUnitBalance>[bal],
        lightningAddress: 'alice@divine.video',
        unsettledOperationCount: 1,
        nutzapsEnabled: true,
      );
      expect(snap.totalSats, equals(21));
      expect(snap.props, hasLength(8));

      expect(WalletHistoryDirection.incoming.wireValue, equals('in'));
      expect(WalletHistoryDirection.outgoing.wireValue, equals('out'));
      expect(
        WalletHistoryDirection.parse('in'),
        equals(WalletHistoryDirection.incoming),
      );
      expect(
        WalletHistoryDirection.parse('out'),
        equals(WalletHistoryDirection.outgoing),
      );
      expect(WalletHistoryDirection.parse('bogus'), isNull);

      const entry = WalletHistoryEntry(
        eventId: 'ev1',
        direction: WalletHistoryDirection.incoming,
        amount: 10,
        unit: 'sat',
        createdAt: 1765500000,
        mintUrl: 'https://mint-1.example.com',
        counterpartyPubkey: pubkey,
        nutzapEventId: 'nz1',
        memo: 'hi',
      );
      expect(entry.props, hasLength(9));

      const init = WalletInitResult(
        status: WalletInitStatus.created,
        snapshot: snap,
      );
      expect(init.isReady, isTrue);
      expect(init.props, hasLength(3));

      const targetA = ZapTarget(
        recipientPubkey: pubkey,
        videoEventId: 'ev-id',
        videoAddressableCoord: '34236:$pubkey:d1',
        videoKind: 34236,
      );
      expect(targetA.targetLockKey, equals('a:34236:$pubkey:d1'));
      expect(targetA.props, hasLength(6));

      const targetE = ZapTarget(recipientPubkey: pubkey, videoEventId: 'ev-id');
      expect(targetE.targetLockKey, equals('e:ev-id'));

      const targetP = ZapTarget(recipientPubkey: pubkey);
      expect(targetP.targetLockKey, equals('p:$pubkey'));

      const pay = ZapPaymentResult(
        outcome: PaymentOutcome.paid,
        amountSats: 21,
        rail: ZapRail.nutzap,
      );
      expect(
        pay,
        const ZapPaymentResult(
          outcome: PaymentOutcome.paid,
          amountSats: 21,
          rail: ZapRail.nutzap,
        ),
      );
      expect(
        const ZapPaymentResult(outcome: PaymentOutcome.failed, amountSats: 21),
        isNot(
          const ZapPaymentResult(
            outcome: PaymentOutcome.failed,
            amountSats: 21,
            failure: WalletPaymentFailure.insufficientBalance,
          ),
        ),
      );

      const quote = DepositQuote(
        mintUrl: 'https://mint-1.example.com',
        quoteId: 'q1',
        bolt11: 'lnbc210n1...',
        amountSats: 21,
        unit: 'sat',
        expiresAt: 1765503600,
      );
      expect(quote.props, hasLength(6));

      const mintEntry = NutzapMintEntry(
        rawUrl: 'https://mint-1.example.com/',
        normalizedUrl: 'https://mint-1.example.com',
        units: <String>['sat'],
      );
      expect(mintEntry.props, hasLength(3));

      const info = NutzapReceiveInfo(
        pubkeyXOnly: pubkey,
        lockPubkey: '02$pubkey',
        mints: <NutzapMintEntry>[mintEntry],
        relays: <String>['wss://relay.divine.video'],
      );
      expect(info.findMint('https://mint-1.example.com'), equals(mintEntry));
      expect(info.findMint('https://other.example.com'), isNull);
      expect(info.props, hasLength(4));

      const receipt = VerifiedZapReceipt(
        eventId: 'ev1',
        rail: ZapRail.nutzap,
        senderPubkey: pubkey,
        recipientPubkey: pubkey,
        amountSats: 8,
        createdAt: 1765500000,
      );
      expect(receipt.props, hasLength(10));
    });
  });

  group('WalletLocalState and WAL JSON roundtrip', () {
    test('roundtrips complete state including pending ops, caches, quotes, '
        'and retired keys', () async {
      const proof = CashuProof(
        id: '009a1f293253e41e',
        amount: 8,
        secret: 'sec-1',
        c: validC,
      );
      const pendingOut = PendingBlindedOutput(
        amount: 8,
        keysetId: '009a1f293253e41e',
        b_: validC,
        secret: 'sec-out',
        blindingFactorHex:
            '00000000000000000000000000000000'
            '00000000000000000000000000000003',
        isRecipientLocked: true,
      );
      const pendingOp = PendingMintOperation(
        id: 'op-1',
        kind: PendingOperationKind.nutzapLock,
        mintUrl: 'https://mint-1.example.com',
        unit: 'sat',
        outputs: <PendingBlindedOutput>[pendingOut],
        createdAtMs: 1765500000000,
        inputSecrets: <String>['sec-in'],
        quoteId: 'q-1',
        nutzapEventId: 'nz-1',
        targetLockKey: 'p:$pubkey',
        recipientPubkey: pubkey,
        recipientMintRawUrl: 'https://mint-1.example.com/',
        recipientRelays: <String>['wss://relay.divine.video'],
        videoEventId: 'v-1',
        videoAddressableCoord: '34236:$pubkey:d1',
        videoKind: 34236,
        comment: 'zap!',
        amountSats: 8,
        firstEmptyRestoreAtMs: 1765500010000,
        lockedProofs: <CashuProof>[proof],
        signedNutzapEventJson: '{}',
      );
      const cached = CachedTokenEvent(
        eventId: 'ev-7375',
        createdAt: 1765500000,
        mintUrl: 'https://mint-1.example.com',
        unit: 'sat',
        proofs: <CashuProof>[proof],
        deletedEventIds: <String>['old-1'],
      );
      const deposit = DepositQuote(
        mintUrl: 'https://mint-1.example.com',
        quoteId: 'dep-1',
        bolt11: 'lnbc80n1...',
        amountSats: 8,
        unit: 'sat',
        expiresAt: 1765503600,
      );

      final state = WalletLocalState(
        accountPubkey: pubkey,
        walletPrivkeyHex: '1' * 64,
        retiredPrivkeysHex: <String>['2' * 64],
        mints: const <String>['https://mint-1.example.com'],
        proofsByBucket: <String, List<CashuProof>>{
          WalletLocalState.bucketKey('https://mint-1.example.com', 'sat'):
              const <CashuProof>[proof],
        },
        liveTokenEventIds: <String, List<String>>{
          WalletLocalState.bucketKey('https://mint-1.example.com', 'sat'):
              const <String>['ev-7375'],
        },
        localWalletEventJson: '{"id":"w"}',
        localNutzapInfoEventJson: '{"id":"n"}',
        decryptedTokenCache: const <String, CachedTokenEvent>{
          'ev-7375': cached,
        },
        pendingOperations: const <PendingMintOperation>[pendingOp],
        processedNutzapIds: const <String>{'nz-done'},
        unredeemableNutzapIds: const <String>{'nz-bad'},
        activeDepositQuotes: const <DepositQuote>[deposit],
        lightningAddress: 'alice@divine.video',
        signerDeclinedAutoInit: true,
      );

      final store = InMemoryWalletLocalStore();
      await store.write(state);
      final restored = await store.read(pubkey);
      expect(restored, equals(state));
      expect(restored!.allClaimPrivkeys, equals(<String>['1' * 64, '2' * 64]));
      expect(pendingOut.props, hasLength(6));
      expect(cached.props, hasLength(6));
      expect(
        () => PendingOperationKind.parse('invalid'),
        throwsA(isA<FormatException>()),
      );

      await store.delete(pubkey);
      expect(await store.read(pubkey), isNull);
    });
  });
}
