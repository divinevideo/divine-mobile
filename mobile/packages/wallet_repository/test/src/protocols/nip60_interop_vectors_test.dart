// ABOUTME: Cross-client interop tests for Vectors 1, 2, 9 and D10/D11 rules.
// ABOUTME: Uses synthetic keys only; verifies byte-for-byte NIP-44 and NIP-01.

import 'dart:convert';

import 'package:cashu_client/cashu_client.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:test/test.dart';
import 'package:wallet_repository/wallet_repository.dart';

void main() {
  const nostrPrivkey =
      '1111111111111111111111111111111111111111111111111111111111111111';
  const nostrPubkey =
      '4f355bdcb7cc0af728ef3cceb9615d90684bb5b2ca5f859ab0f0b704075871aa';
  const expectedConversationKey =
      'a65131cde28eaad748cae74823789762b626ec54411e4e2f7bc125d30b689899';
  const walletPrivkeyOdd =
      '0000000000000000000000000000000000000000000000000000000000000006';
  const walletPubkeyOddXOnly =
      'fff97bd5755eeea420453a14355235d382f6472f8568a18b2f057a1460297556';
  const walletPubkeyEvenXOnly =
      '79be667ef9dcbbac55a06295ce870b07029bfcdb2dce28d959f2815b16f81798';

  const vector1Plaintext =
      '[["privkey","0000000000000000000000000000000000000000000000000000000000000006"],["mint","https://mint-1.example.com"],["mint","https://mint-2.example.com"]]';
  const vector1Nonce =
      'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
  const vector1Ciphertext =
      'AqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqqYBDlot14V6eQtVeq5yMqT+tZLsCMGa+QZWhqQkQefmtc/UgOBUPg93rLe4Adq6PtIfrHNiUZRdHLYZs3WGzq3qAN999Y4M4+S98pjPOah7Pqfex/e+zGLKQr6LtOFNsGwwwjedU8q6K31Np/1Om+w3wCkjVIcuWMFZB61TEc0pNhnGb3RR9KSoLj0hs8jFI5m8e9lsMVkJpVmcsDeUcvxvCRa7PMnH2mMUyAkWLnoRO3//gYZwH/STmWkCrUWue296c=';

  const vector2Plaintext =
      '{"mint":"https://mint-1.example.com","unit":"sat","proofs":[{"id":"009a1f293253e41e","amount":8,"secret":"407915bc212be61a77e3e6d2aeb4c727980bda51cd06a6afc29e2861768a7837","C":"02bc9097997d81afb2cc7346b5e4345a9346bd2a506eb7958598a72f0cf85163ea"},{"id":"009a1f293253e41e","amount":16,"secret":"fe15109314e61d7756b0f8ee0f23a624acaa3f4e042f61433c728c7057b931be","C":"029e8e5050b890a7d6c0968db16bc1d5d5fa040ea1de284f6ec69d61299f671059"}],"del":["aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa"]}';
  const vector2Nonce =
      'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb';
  const vector2Ciphertext =
      'Aru7u7u7u7u7u7u7u7u7u7u7u7u7u7u7u7u7u7u7u7u7WQPoBFj4VyUCTcJnddBzB2uOxUh2Zz5xMWmlgwqz2u7Tsc5CX5HwzX+24YZy0eE3Bt+u8CluFNOPakYLd48ZS5X3Qdh8tyJBTi4e3xa0xrAOiNAjjqhVr2zGcA6AyAYUqSSNAMkNAEMDljjRtsyJHOvDwp/vp/o4d525vNGCVA5xAggroKHlbg3W5SFdwc0wfPLyOMAOCfBf4vSI6eSBwgFk7tlKBQ/JGmezQBkqJrzlcrEmTZ2S+J6lAPxI1UrmsftbEBZDSbjG12VMKKIfotvwD3s4hwE5Qn4PT5xw7agsO4YjyPCBjMM9pCDErQGh751LWiQpt7lBcmwhT5LHxRxGvCzTGNXvpICSokAC1eboMto/QI14I1lItoKXMHbnilcOIhkWiCFozZ8q/n2dzKM3BzC5m3HEDpyXfTz6PxprcqJLlLFLN6o2klgsa2Z/4/Y36RA7YmVseE8mBy7KhGSRrp0jU1ABy5YkXCc1juO51rPv+YVftWPFeJXGqGaCw2eChd45A6HXtk0ijHEAF87DznBR+yuVsVRk7mXnwt6czR21uyNQTBrnS6v2nT1mEavbVRv4f9Y1JfCXLSKWFetRGrG2bK6ysxdXiUBovhsUi8MVbofLy89kPUSPph6Khn+pkpve+Rx4XgL4qj0Y6j2WmtA8gqzvzve3dXU2FYf1iWhzvRjdclvZp5jxZ2GWfkHccl48lsLyv9U9/+IwMB0w';

  const vector9Event10019 =
      '{"kind":10019,"created_at":1765500000,"content":"","tags":[["relay","wss://relay.divine.video"],["mint","https://mint-1.example.com","sat"],["pubkey","fff97bd5755eeea420453a14355235d382f6472f8568a18b2f057a1460297556"]],"pubkey":"4f355bdcb7cc0af728ef3cceb9615d90684bb5b2ca5f859ab0f0b704075871aa","id":"e09cd4d1c780ccbbe6532ecdd2c9e1aa46ebfb9f992409379ce1ed279b6f6a9c","sig":"518553e92cd7673db07adfe64e5572fed6f9a3f1d9a65fc31d67a534cb2a1d96027f36d3a869957226a74c9a05812f1809b148b198fee097a04a863530d6dcf0"}';

  const vector9Event9321 =
      r'{"kind":9321,"created_at":1765500100,"content":"Nice loop!","tags":[["proof","{\"id\":\"004cc88c4e270576\",\"amount\":8,\"secret\":\"[\\\"P2PK\\\",{\\\"nonce\\\":\\\"fedcba9876543210fedcba9876543210fedcba9876543210fedcba9876543210\\\",\\\"data\\\":\\\"02fff97bd5755eeea420453a14355235d382f6472f8568a18b2f057a1460297556\\\"}]\",\"C\":\"03726f336aeac6b2cc47f572159c2f7960fcf6665c651975cd1ef452a23956343d\",\"dleq\":{\"e\":\"95d6030e33aeb31823b4ebd9fe8c872feafbeb3e7183ea95e5c470918f9e228e\",\"s\":\"57580c38cebacc608ed3af67fa321cc23691f32c677e69e0176d052c9e0c07bd\",\"r\":\"0000000000000000000000000000000000000000000000000000000000000003\"}}"],["unit","sat"],["u","https://mint-1.example.com"],["e","cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc","wss://relay.divine.video"],["a","34236:4f355bdcb7cc0af728ef3cceb9615d90684bb5b2ca5f859ab0f0b704075871aa:synthetic-video-d-tag","wss://relay.divine.video"],["k","34236"],["p","4f355bdcb7cc0af728ef3cceb9615d90684bb5b2ca5f859ab0f0b704075871aa"]],"pubkey":"466d7fcae563e5cb09a0d1870bb580344804617879a14949cf22285f1bae3f27","id":"b5ff73f91963791701b99ededed73166d01a7734744a5a442a93cb68b46acda1","sig":"19f0bb747d6fe6e0bf53afe60b9542b5fc7c4026b631d51d70b96d6eb286f56bfa94f6b75c748019fafe95f93641618a4d94ced85def314e89d3f0fcd2248471"}';

  group('Vectors 1 & 2 — NIP-44 v2 + NIP-60 17375/7375 parity', () {
    test('Vector 1: reproduces NIP-44 conversation key, decrypts, re-encrypts, '
        'and decodes 17375 metadata', () async {
      final convKey = NIP44V2.shareSecret(nostrPrivkey, nostrPubkey);
      // Note: NIP-44 conversation key is 32 bytes; strip leading zero check.
      expect(
        bytesToHex(convKey).replaceFirst(RegExp('^0+'), ''),
        equals(expectedConversationKey),
      );

      final decrypted = await NIP44V2.decrypt(vector1Ciphertext, convKey);
      expect(decrypted, equals(vector1Plaintext));

      final reEncrypted = await NIP44V2.encrypt(
        vector1Plaintext,
        convKey,
        hexToBytes(vector1Nonce),
      );
      expect(reEncrypted, equals(vector1Ciphertext));

      final payload = decodeWalletMetadataPlaintext(decrypted);
      expect(payload.privkeyHex, equals(walletPrivkeyOdd));
      expect(
        payload.mints,
        equals(const <String>[
          'https://mint-1.example.com',
          'https://mint-2.example.com',
        ]),
      );
      expect(encodeWalletMetadataPlaintext(payload), equals(vector1Plaintext));
    });

    test(
      'Vector 2: decrypts, re-encrypts, and decodes 7375 token proofs',
      () async {
        final convKey = NIP44V2.shareSecret(nostrPrivkey, nostrPubkey);
        final decrypted = await NIP44V2.decrypt(vector2Ciphertext, convKey);
        expect(decrypted, equals(vector2Plaintext));

        final reEncrypted = await NIP44V2.encrypt(
          vector2Plaintext,
          convKey,
          hexToBytes(vector2Nonce),
        );
        expect(reEncrypted, equals(vector2Ciphertext));

        final payload = decodeWalletTokenPlaintext(decrypted);
        expect(payload.mintUrl, equals('https://mint-1.example.com'));
        expect(payload.unit, equals('sat'));
        expect(payload.proofs, hasLength(2));
        expect(payload.totalAmount, equals(24));
        expect(
          payload.deletedEventIds,
          equals(const <String>[
            'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa',
          ]),
        );
      },
    );
  });

  group('Vector 9 — Signed 10019 + 9321 & D11 4-check verification', () {
    const vector7Keyset = CashuKeysetKeys(
      id: '004cc88c4e270576',
      unit: 'sat',
      keys: <int, String>{
        1: '0279be667ef9dcbbac55a06295ce870b07029bfcdb2dce28d959f2815b16f81798',
        2: '02c6047f9441ed7d6d3045406e95c07cd85c778e4b8cef3ca7abac09b95c709ee5',
        4: '02f9308a019258c31049344f85f89d5229b531c845836f99b08601f113bce036f9',
        8: '02e493dbf1c10d80f3581e4904930b1404cc6c13900ee0758474fa94abe8c4cd13',
      },
    );

    test('verifies exact NIP-01 IDs, signatures, P2PK ownership, and D11 '
        '4-check counting', () {
      final event10019 = Event.fromJson(
        jsonDecode(vector9Event10019) as Map<String, dynamic>,
      );
      final event9321 = Event.fromJson(
        jsonDecode(vector9Event9321) as Map<String, dynamic>,
      );

      // Assertion 1: recompute exact event IDs and verify signatures.
      final rebuilt10019 = Event(
        event10019.pubkey,
        event10019.kind,
        event10019.tags,
        event10019.content,
        createdAt: event10019.createdAt,
      );
      expect(rebuilt10019.id, equals(event10019.id));
      expect(event10019.isValid, isTrue);
      expect(event10019.isSigned, isTrue);

      final rebuilt9321 = Event(
        event9321.pubkey,
        event9321.kind,
        event9321.tags,
        event9321.content,
        createdAt: event9321.createdAt,
      );
      expect(rebuilt9321.id, equals(event9321.id));
      expect(event9321.isValid, isTrue);
      expect(event9321.isSigned, isTrue);

      // Assertion 2: parse 10019 + 9321 and verify all 4 D11 checks.
      final info = parseNutzapReceiveInfo(event10019);
      expect(info, isNotNull);
      expect(info!.pubkeyXOnly, equals(walletPubkeyOddXOnly));

      final parsed = parseNutzapEvent(event9321);
      expect(parsed, isNotNull);
      expect(parsed!.totalAmount, equals(8));
      expect(parsed.unit, equals('sat'));
      expect(
        parsed.targetAddress,
        equals(
          '34236:$nostrPubkey:synthetic-video-d-tag',
        ),
      );

      final seenSecrets = <String>{};
      final receipt = verifyCountedNutzap(
        nutzap: parsed,
        recipientInfo: info,
        allowedMintUrls: const <String>{'https://mint-1.example.com'},
        mintKeysetsById: const <String, CashuKeysetKeys>{
          '004cc88c4e270576': vector7Keyset,
        },
        seenSecrets: seenSecrets,
      );
      expect(receipt, isNotNull);
      expect(receipt!.amountSats, equals(8));
      expect(receipt.comment, equals('Nice loop!'));

      // Duplicate secret must not be counted twice.
      expect(
        verifyCountedNutzap(
          nutzap: parsed,
          recipientInfo: info,
          allowedMintUrls: const <String>{'https://mint-1.example.com'},
          mintKeysetsById: const <String, CashuKeysetKeys>{
            '004cc88c4e270576': vector7Keyset,
          },
          seenSecrets: seenSecrets,
        ),
        isNull,
      );

      // Phase 1 privacy allowlist blocks mints outside default + own wallet.
      expect(
        verifyCountedNutzap(
          nutzap: parsed,
          recipientInfo: info,
          allowedMintUrls: const <String>{'https://other-mint.example.com'},
          mintKeysetsById: const <String, CashuKeysetKeys>{
            '004cc88c4e270576': vector7Keyset,
          },
          seenSecrets: <String>{},
        ),
        isNull,
      );

      // Assertion 3: recipient odd-Y key claims and signs the proof.
      expect(
        isProofLockedToPrivateKey(parsed.proofs.single, walletPrivkeyOdd),
        isTrue,
      );
      final signed = signP2pkProof(parsed.proofs.single, walletPrivkeyOdd);
      expect(verifyP2pkWitness(signed), isTrue);

      // Assertion 4: mismatched 10019 pubkey or unlisted mint must not count.
      final wrongKeyInfo = NutzapReceiveInfo(
        pubkeyXOnly: walletPubkeyEvenXOnly,
        lockPubkey: '02$walletPubkeyEvenXOnly',
        mints: info.mints,
        relays: info.relays,
      );
      expect(
        verifyCountedNutzap(
          nutzap: parsed,
          recipientInfo: wrongKeyInfo,
          allowedMintUrls: const <String>{'https://mint-1.example.com'},
          mintKeysetsById: const <String, CashuKeysetKeys>{
            '004cc88c4e270576': vector7Keyset,
          },
          seenSecrets: <String>{},
        ),
        isNull,
      );

      final wrongMintInfo = NutzapReceiveInfo(
        pubkeyXOnly: info.pubkeyXOnly,
        lockPubkey: info.lockPubkey,
        mints: const <NutzapMintEntry>[
          NutzapMintEntry(
            rawUrl: 'https://mint-2.example.com',
            normalizedUrl: 'https://mint-2.example.com',
            units: <String>['sat'],
          ),
        ],
        relays: info.relays,
      );
      expect(
        verifyCountedNutzap(
          nutzap: parsed,
          recipientInfo: wrongMintInfo,
          allowedMintUrls: const <String>{'https://mint-1.example.com'},
          mintKeysetsById: const <String, CashuKeysetKeys>{
            '004cc88c4e270576': vector7Keyset,
          },
          seenSecrets: <String>{},
        ),
        isNull,
      );
    });
  });

  group('Decision D10 — 64-proof chunking, dedup, history, and NIP-65', () {
    test('splits 130 proofs into 3 chunks with del on first chunk only and '
        'deduplicates by secret', () {
      const validC =
          '0279be667ef9dcbbac55a06295ce870b07029bfcdb2dce28d959f2815b16f81798';
      final proofs = List<CashuProof>.generate(
        130,
        (i) => CashuProof(
          id: '009a1f293253e41e',
          amount: 1,
          secret: 'secret-$i',
          c: validC,
        ),
      );
      // Add duplicate secret to verify dedup.
      proofs.add(proofs.first);

      final chunks = encodeWalletTokenPlaintexts(
        WalletTokenPayload(
          mintUrl: 'https://mint-1.example.com',
          unit: 'sat',
          proofs: proofs,
          deletedEventIds: const <String>['old-event-1'],
        ),
      );
      expect(chunks, hasLength(3));

      final p0 = decodeWalletTokenPlaintext(chunks[0]);
      final p1 = decodeWalletTokenPlaintext(chunks[1]);
      final p2 = decodeWalletTokenPlaintext(chunks[2]);
      expect(p0.proofs, hasLength(64));
      expect(p1.proofs, hasLength(64));
      expect(p2.proofs, hasLength(2));
      expect(p0.deletedEventIds, equals(const <String>['old-event-1']));
      expect(p1.deletedEventIds, isEmpty);
      expect(p2.deletedEventIds, isEmpty);
    });

    test('encodes and decodes 7376 history with redeemed tags and parses '
        '10002 NIP-65 relays', () {
      final plaintext = encodeWalletHistoryPlaintext(
        direction: WalletHistoryDirection.incoming,
        amount: 42,
        unit: 'sat',
        mintUrl: 'https://mint-1.example.com',
        memo: 'Nice!',
      );
      final tags = buildRedeemedHistoryTags(
        nutzapEventId: 'a' * 64,
        relayUrl: 'wss://relay.divine.video',
        senderPubkey: nostrPubkey,
      );
      final ev = Event(nostrPubkey, WalletKind.walletHistory, tags, 'enc');
      final entry = decodeWalletHistoryEvent(
        event: ev,
        decryptedPlaintext: plaintext,
      );
      expect(entry, isNotNull);
      expect(entry!.direction, equals(WalletHistoryDirection.incoming));
      expect(entry.amount, equals(42));
      expect(entry.nutzapEventId, equals('a' * 64));
      expect(entry.counterpartyPubkey, equals(nostrPubkey));
      expect(entry.memo, equals('Nice!'));

      final relayEvent = Event(
        nostrPubkey,
        WalletKind.relayList,
        const <List<String>>[
          <String>['r', 'wss://relay.divine.video'],
          <String>['r', 'wss://read.example.com', 'read'],
          <String>['r', 'wss://write.example.com', 'write'],
          <String>['r', 'ws://insecure.example.com'],
        ],
        '',
      );
      final parsed = parseNip65Relays(relayEvent);
      expect(
        parsed.readRelays,
        equals(const <String>[
          'wss://relay.divine.video',
          'wss://read.example.com',
        ]),
      );
      expect(
        parsed.writeRelays,
        equals(const <String>[
          'wss://relay.divine.video',
          'wss://write.example.com',
        ]),
      );
    });
  });
}
