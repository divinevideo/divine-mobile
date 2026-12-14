// ABOUTME: Synthetic cross-client interop test vectors (Vectors 3-8) shared with divine-web.
// ABOUTME: All keys and proofs are synthetic fixtures generated against @cashu/cashu-ts@4.14.1.

// Hex keys, CBOR tokens, and JSON vectors exceed 80 chars for exact parity.
// ignore_for_file: lines_longer_than_80_chars

/// Synthetic keys and verified vectors from cashu-zaps-coordination.md Section 6.
abstract final class InteropVectors {
  // Shared synthetic wallet P2PK keys (never real accounts or real ecash).
  static const walletPrivkeyEven =
      '0000000000000000000000000000000000000000000000000000000000000001';
  static const walletPubkeyEvenXOnly =
      '79be667ef9dcbbac55a06295ce870b07029bfcdb2dce28d959f2815b16f81798';
  static const walletPubkeyEvenCompressed =
      '0279be667ef9dcbbac55a06295ce870b07029bfcdb2dce28d959f2815b16f81798';

  static const walletPrivkeyOdd =
      '0000000000000000000000000000000000000000000000000000000000000006';
  static const walletPubkeyOddXOnly =
      'fff97bd5755eeea420453a14355235d382f6472f8568a18b2f057a1460297556';
  static const walletPubkeyOddCompressed =
      '03fff97bd5755eeea420453a14355235d382f6472f8568a18b2f057a1460297556';
  static const walletPrivkeyOddNegated =
      'fffffffffffffffffffffffffffffffebaaedce6af48a03bbfd25e8cd036413b';
  static const walletPubkeyOddEvenYCompressed =
      '02fff97bd5755eeea420453a14355235d382f6472f8568a18b2f057a1460297556';

  static const zeroAuxRand =
      '0000000000000000000000000000000000000000000000000000000000000000';

  // Vector 4 — NUT-11 P2PK secrets, digests, and reference signatures.
  static const vector4CaseASecret =
      '["P2PK",{"nonce":"0123456789abcdef0123456789abcdef0123456789abcdef0123456789abcdef","data":"0279be667ef9dcbbac55a06295ce870b07029bfcdb2dce28d959f2815b16f81798"}]';
  static const vector4CaseADigest =
      '8021b8ae16ffe5fbfb95e72f8f1a5765f2db2d7dbd407b7dd467c8e62d359eb4';
  static const vector4CaseAReferenceSig =
      '1c39b52e7a8dbb8975c9520c9bf4e2e72b677bbfdc5ae145333ed55de4a835bdf5f2f625f3c86074debee706ccf444f5aef1dc6f08f41bdfa3b9127379161a2d';
  static const vector4CaseAZeroAuxSig =
      '02cfb30c67c6176972c86521a3b4ecbe3885ad686717f06a624dd3885f4ed0eae6a1c5f32c43cc07154c06e8b1f1690de6e1fb3e3867b8b42e2a2bad95452544';

  static const vector4CaseBSecret =
      '["P2PK",{"nonce":"fedcba9876543210fedcba9876543210fedcba9876543210fedcba9876543210","data":"02fff97bd5755eeea420453a14355235d382f6472f8568a18b2f057a1460297556"}]';
  static const vector4CaseBDigest =
      'd65742c3648d78210a19a6779e29fe5e7c560a49b1480d9c76a23c3bca47b431';
  static const vector4CaseBReferenceSig =
      'd259b073b40deaf58dddfe64b3b5bec146fbc095d12431a507e14a415dbd8cab19d58d51d21a5ef89d2816580433e4e052da3eb215a3cf85616c8ba1dc44f4e2';
  static const vector4CaseBZeroAuxSig =
      'ef26e1470a12c038b62c290eeb9d740cb887ba2d17697ec1976f27c614ae4359214dab6a5f92cbc2200c376df4a9672ef1fc12aedeaa0c78199dd2af240822de';

  // Vector 5 — cashuB (CBOR v4) & cashuA (v3) roundtrip.
  static const vector5Mint = 'https://mint-1.example.com';
  static const vector5Unit = 'sat';
  static const vector5Memo = 'Nice loop!';
  static const vector5KeysetId = '009a1f293253e41e';
  static const vector5Proof1Secret =
      '407915bc212be61a77e3e6d2aeb4c727980bda51cd06a6afc29e2861768a7837';
  static const vector5Proof1C =
      '02bc9097997d81afb2cc7346b5e4345a9346bd2a506eb7958598a72f0cf85163ea';
  static const vector5Proof2Secret =
      'fe15109314e61d7756b0f8ee0f23a624acaa3f4e042f61433c728c7057b931be';
  static const vector5Proof2C =
      '029e8e5050b890a7d6c0968db16bc1d5d5fa040ea1de284f6ec69d61299f671059';
  static const vector5CashuB =
      'cashuBpGFteBpodHRwczovL21pbnQtMS5leGFtcGxlLmNvbWF1Y3NhdGF0gaJhaUgAmh8pMlPkHmFwgqNhYQhhc3hANDA3OTE1YmMyMTJiZTYxYTc3ZTNlNmQyYWViNGM3Mjc5ODBiZGE1MWNkMDZhNmFmYzI5ZTI4NjE3NjhhNzgzN2FjWCECvJCXmX2Br7LMc0a15DRak0a9KlBut5WFmKcvDPhRY-qjYWEQYXN4QGZlMTUxMDkzMTRlNjFkNzc1NmIwZjhlZTBmMjNhNjI0YWNhYTNmNGUwNDJmNjE0MzNjNzI4YzcwNTdiOTMxYmVhY1ghAp6OUFC4kKfWwJaNsWvB1dX6BA6h3ihPbsadYSmfZxBZYWRqTmljZSBsb29wIQ';
  static const vector5CashuA =
      'cashuAeyJ0b2tlbiI6W3sibWludCI6Imh0dHBzOi8vbWludC0xLmV4YW1wbGUuY29tIiwicHJvb2ZzIjpbeyJpZCI6IjAwOWExZjI5MzI1M2U0MWUiLCJhbW91bnQiOjgsInNlY3JldCI6IjQwNzkxNWJjMjEyYmU2MWE3N2UzZTZkMmFlYjRjNzI3OTgwYmRhNTFjZDA2YTZhZmMyOWUyODYxNzY4YTc4MzciLCJDIjoiMDJiYzkwOTc5OTdkODFhZmIyY2M3MzQ2YjVlNDM0NWE5MzQ2YmQyYTUwNmViNzk1ODU5OGE3MmYwY2Y4NTE2M2VhIn0seyJpZCI6IjAwOWExZjI5MzI1M2U0MWUiLCJhbW91bnQiOjE2LCJzZWNyZXQiOiJmZTE1MTA5MzE0ZTYxZDc3NTZiMGY4ZWUwZjIzYTYyNGFjYWEzZjRlMDQyZjYxNDMzYzcyOGM3MDU3YjkzMWJlIiwiQyI6IjAyOWU4ZTUwNTBiODkwYTdkNmMwOTY4ZGIxNmJjMWQ1ZDVmYTA0MGVhMWRlMjg0ZjZlYzY5ZDYxMjk5ZjY3MTA1OSJ9XX1dLCJ1bml0Ijoic2F0IiwibWVtbyI6Ik5pY2UgbG9vcCEifQ';

  // Vector 6 — NUT-12 DLEQ proof on odd-Y P2PK proof.
  static const vector6MintPubkey8 =
      '02e493dbf1c10d80f3581e4904930b1404cc6c13900ee0758474fa94abe8c4cd13';
  static const vector6KeysetId = '004cc88c4e270576';
  static const vector6BlindingFactorR =
      '0000000000000000000000000000000000000000000000000000000000000003';
  static const vector6Y =
      '021e7a6118a0bf0c73327b27ea87c7fe699e1e9276fc67f87c820ccb488fb8e8bf';
  static const vector6BPrime =
      '02636b363991430c4747c361beca13c713a751586e2538b8748a8de947431aa680';
  static const vector6CPrime =
      '02690d203ce50202215194eff5b1a6c1d17b5aaf0432257757e309eb4ea66deca8';
  static const vector6C =
      '03726f336aeac6b2cc47f572159c2f7960fcf6665c651975cd1ef452a23956343d';
  static const vector6DleqE =
      '95d6030e33aeb31823b4ebd9fe8c872feafbeb3e7183ea95e5c470918f9e228e';
  static const vector6DleqS =
      '57580c38cebacc608ed3af67fa321cc23691f32c677e69e0176d052c9e0c07bd';
  static const vector6ProofJsonString =
      r'{"id":"004cc88c4e270576","amount":8,"secret":"[\"P2PK\",{\"nonce\":\"fedcba9876543210fedcba9876543210fedcba9876543210fedcba9876543210\",\"data\":\"02fff97bd5755eeea420453a14355235d382f6472f8568a18b2f057a1460297556\"}]","C":"03726f336aeac6b2cc47f572159c2f7960fcf6665c651975cd1ef452a23956343d","dleq":{"e":"95d6030e33aeb31823b4ebd9fe8c872feafbeb3e7183ea95e5c470918f9e228e","s":"57580c38cebacc608ed3af67fa321cc23691f32c677e69e0176d052c9e0c07bd","r":"0000000000000000000000000000000000000000000000000000000000000003"}}';

  // Vector 7 — NUT-02 keyset IDs v1/v2 and cashuB short IDs.
  static const vector7Keys = <int, String>{
    1: '0279be667ef9dcbbac55a06295ce870b07029bfcdb2dce28d959f2815b16f81798',
    2: '02c6047f9441ed7d6d3045406e95c07cd85c778e4b8cef3ca7abac09b95c709ee5',
    4: '02f9308a019258c31049344f85f89d5229b531c845836f99b08601f113bce036f9',
    8: '02e493dbf1c10d80f3581e4904930b1404cc6c13900ee0758474fa94abe8c4cd13',
  };
  static const vector7IdV1 = '004cc88c4e270576';
  static const vector7IdV2 =
      '01951dcaa787de07f3af1eae0f9a3cbd17f5553f0648000825769bb7bc72cef29c';
  static const vector7IdV2Short = '01951dcaa787de07';
  static const vector7IdV2WithFee100 =
      '01992203e0d82c7a83c7b3a48a5d1fa18833ce928caec5afcde9d3353051e33cb2';
  static const vector7CashuBV2 =
      'cashuBo2FteBpodHRwczovL21pbnQtMS5leGFtcGxlLmNvbWF1Y3NhdGF0gaJhaUgBlR3Kp4feB2FwgaNhYQhhc3hANDA3OTE1YmMyMTJiZTYxYTc3ZTNlNmQyYWViNGM3Mjc5ODBiZGE1MWNkMDZhNmFmYzI5ZTI4NjE3NjhhNzgzN2FjWCEC5JPb8cENgPNYHkkEkwsUBMxsE5AO4HWEdPqUq-jEzRM';

  // Vector 10 — NUT-20 signature for collecting a Lightning-address payment.
  static const vector10QuoteId = '9d745270-1405-46de-b5c5-e2762b4f5e00';
  static const vector10KeysetId = '004cc88c4e270576';
  static const vector10Output1BPrime =
      '022f8bde4d1a07209355b4a7250a5c5128e88b84bddc619ab7cba8d569b240efe4';
  static const vector10Output2BPrime =
      '025cbdf0646e5db4eaa398f365f2ea7a0e3d419b7e0330e39ce92bddedcac4f9bc';
  static const vector10ExpectedMessage =
      '9d745270-1405-46de-b5c5-e2762b4f5e00022f8bde4d1a07209355b4a7250a5c5128e88b84bddc619ab7cba8d569b240efe4025cbdf0646e5db4eaa398f365f2ea7a0e3d419b7e0330e39ce92bddedcac4f9bc';
  static const vector10ExpectedDigest =
      '3897c531bf4ed421bec14c7a5ec121d613e740c5f43b91c877fc29789a6d7068';
  static const vector10ZeroAuxSignature =
      '43d57f85acf88ce819962c77c4ec9f82a4a614c2152ca137fd8e23287e76949e26cc6d34696812358aa3323a9e36a29b5dc07d33232ae09bb91d7b8902d847cf';
}
