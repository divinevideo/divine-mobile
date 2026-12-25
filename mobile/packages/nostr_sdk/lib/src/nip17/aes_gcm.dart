// ABOUTME: AES-256-GCM as NIST SP 800-38D writes it, for NIP-17 Kind 15 files.
// ABOUTME: Its block counter wraps within its low 32 bits, as the standard says.

import 'dart:typed_data';

import 'package:cryptography/cryptography.dart'
    show SecretBoxAuthenticationError;
import 'package:pointycastle/api.dart' show KeyParameter;
import 'package:pointycastle/block/aes.dart';

/// Length in bytes of the tag AES-GCM appends to what it encrypts.
const int aesGcmTagLength = 16;

/// Length in bytes of an AES-256 key.
const int aesGcmKeyLength = 32;

const int _blockLength = 16;
const int _wordsPerBlock = 4;
const int _bitsPerBlock = 128;
const int _byteValues = 256;

/// How many words of [_Ghash]'s table one byte of a block takes up.
const int _wordsPerBytePosition = _byteValues * _wordsPerBlock;

/// The nonce length GCM counts from as it is. It hashes any other length.
const int _unhashedNonceLength = 12;

/// Where the 32-bit block counter sits in a counter block.
const int _counterOffset = 12;

/// Encrypts [plaintext] with AES-256-GCM, returning the encrypted bytes
/// followed by their 16-byte tag.
///
/// [nonce] may be any length but empty, and must never be used twice under
/// one [key]: `FileEncryption.encrypt` generates both, and is what code
/// outside this package calls.
///
/// Throws an [ArgumentError], which quotes neither, when [key] is not 32
/// bytes or [nonce] is empty.
Uint8List aesGcmEncrypt({
  required Uint8List key,
  required Uint8List nonce,
  required Uint8List plaintext,
}) {
  final gcm = _AesGcm(key, nonce);
  final ciphertext = Uint8List(plaintext.length + aesGcmTagLength);
  gcm.applyKeystream(plaintext, ciphertext);
  final tag = gcm.tagFor(
    Uint8List.sublistView(ciphertext, 0, plaintext.length),
  );
  ciphertext.setRange(plaintext.length, ciphertext.length, tag);
  return ciphertext;
}

/// Decrypts [ciphertext], which is the encrypted bytes followed by their
/// 16-byte tag, with AES-256-GCM.
///
/// Throws a [SecretBoxAuthenticationError] when the tag does not match, so
/// the bytes, the [key] or the [nonce] are not the sender's. Throws an
/// [ArgumentError], which quotes neither, when [key] is not 32 bytes, [nonce]
/// is empty or [ciphertext] is shorter than a tag.
Uint8List aesGcmDecrypt({
  required Uint8List key,
  required Uint8List nonce,
  required Uint8List ciphertext,
}) {
  if (ciphertext.length < aesGcmTagLength) {
    throw ArgumentError.value(
      ciphertext.length,
      'ciphertext.length',
      'too short to contain GCM tag',
    );
  }
  // Views, not copies: a received video can be 100 MB.
  final bodyLength = ciphertext.length - aesGcmTagLength;
  final body = Uint8List.sublistView(ciphertext, 0, bodyLength);
  final gcm = _AesGcm(key, nonce);

  final tag = gcm.tagFor(body);
  // Every byte is compared, so the time taken says nothing about which differ.
  var difference = 0;
  for (var i = 0; i < aesGcmTagLength; i++) {
    difference |= tag[i] ^ ciphertext[bodyLength + i];
  }
  if (difference != 0) throw SecretBoxAuthenticationError();

  final plaintext = Uint8List(bodyLength);
  gcm.applyKeystream(body, plaintext);
  return plaintext;
}

/// One key and nonce, ready to encrypt or to authenticate.
class _AesGcm {
  _AesGcm(Uint8List key, Uint8List nonce) {
    if (key.length != aesGcmKeyLength) {
      throw ArgumentError('key must be $aesGcmKeyLength bytes');
    }
    if (nonce.isEmpty) throw ArgumentError('nonce must not be empty');
    _aes.init(true, KeyParameter(key));

    final hashKey = Uint8List(_blockLength);
    _aes.processBlock(Uint8List(_blockLength), 0, hashKey, 0);
    _hashKeyProducts = _Ghash.productsOf(hashKey);

    if (nonce.length == _unhashedNonceLength) {
      _preCounterBlock
        ..setRange(0, _unhashedNonceLength, nonce)
        ..[_blockLength - 1] = 1;
    } else {
      final hash = _Ghash(_hashKeyProducts)
        ..add(nonce)
        ..addLength(nonce.length);
      _preCounterBlock.setAll(0, hash.digest());
    }
  }

  final AESEngine _aes = AESEngine();
  late final Uint32List _hashKeyProducts;

  /// The counter block the tag is masked with. The first block of data uses
  /// the next one.
  final Uint8List _preCounterBlock = Uint8List(_blockLength);

  /// Writes [input] XORed with the keystream to the start of [output].
  void applyKeystream(Uint8List input, Uint8List output) {
    final counter = Uint8List.fromList(_preCounterBlock);
    final counterView = ByteData.sublistView(counter);
    final keystream = Uint8List(_blockLength);
    final keystreamView = ByteData.sublistView(keystream);
    final inputView = ByteData.sublistView(input);
    final outputView = ByteData.sublistView(output);

    final wholeBlocksEnd = input.length - input.length % _blockLength;
    for (var i = 0; i < wholeBlocksEnd; i += _blockLength) {
      _stepCounter(counterView);
      _aes.processBlock(counter, 0, keystream, 0);
      for (var word = 0; word < _blockLength; word += 4) {
        outputView.setUint32(
          i + word,
          inputView.getUint32(i + word) ^ keystreamView.getUint32(word),
        );
      }
    }
    if (wholeBlocksEnd < input.length) {
      _stepCounter(counterView);
      _aes.processBlock(counter, 0, keystream, 0);
      for (var i = wholeBlocksEnd; i < input.length; i++) {
        output[i] = input[i] ^ keystream[i - wholeBlocksEnd];
      }
    }
  }

  /// Moves [counter] on to the next block.
  ///
  /// Only its last 32 bits step, and they wrap to zero on their own. Carrying
  /// into the rest of the block decrypts another app's file to the wrong
  /// bytes from there on, with a tag that still matches.
  static void _stepCounter(ByteData counter) {
    counter.setUint32(
      _counterOffset,
      (counter.getUint32(_counterOffset) + 1) & 0xffffffff,
    );
  }

  /// The tag that authenticates [body], the encrypted bytes.
  Uint8List tagFor(Uint8List body) {
    final hash = _Ghash(_hashKeyProducts)
      ..add(body)
      ..addLength(body.length);
    final tag = hash.digest();
    final mask = Uint8List(_blockLength);
    _aes.processBlock(_preCounterBlock, 0, mask, 0);
    for (var i = 0; i < aesGcmTagLength; i++) {
      tag[i] ^= mask[i];
    }
    return tag;
  }
}

/// GCM's hash: each block is XORed into the state, which is then multiplied
/// by the hash key in GF(2^128).
///
/// A block is held as four big-endian 32-bit words, so the arithmetic is the
/// same on the web, where an integer keeps only 53 bits.
class _Ghash {
  _Ghash(this._hashKeyProducts);

  /// For each of a block's 16 bytes, and each value that byte can hold, that
  /// byte times the hash key, four words apiece. Multiplying a block is then
  /// 16 lookups, where going bit by bit took most of the time a file takes.
  final Uint32List _hashKeyProducts;

  final Uint32List _state = Uint32List(_wordsPerBlock);

  static Uint32List productsOf(Uint8List hashKey) {
    final view = ByteData.sublistView(hashKey);
    var v0 = view.getUint32(0);
    var v1 = view.getUint32(4);
    var v2 = view.getUint32(8);
    var v3 = view.getUint32(12);
    final products = Uint32List(_blockLength * _wordsPerBytePosition);

    // A byte with one bit set: the hash key times x for each bit before it,
    // which is what algorithm 1 of the standard adds for that bit.
    for (var bit = 0; bit < _bitsPerBlock; bit++) {
      final entry =
          (bit ~/ 8) * _wordsPerBytePosition +
          (0x80 >> (bit % 8)) * _wordsPerBlock;
      products[entry] = v0;
      products[entry + 1] = v1;
      products[entry + 2] = v2;
      products[entry + 3] = v3;
      // Times x: one bit to the right, reduced by the field's polynomial.
      final carry = v3 & 1;
      v3 = (v3 >>> 1) | ((v2 & 1) << 31);
      v2 = (v2 >>> 1) | ((v1 & 1) << 31);
      v1 = (v1 >>> 1) | ((v0 & 1) << 31);
      v0 = v0 >>> 1;
      if (carry != 0) v0 ^= 0xe1000000;
    }

    // Any other byte: its highest bit's product plus the product of the rest.
    for (var position = 0; position < _blockLength; position++) {
      final base = position * _wordsPerBytePosition;
      for (var highest = 2; highest < _byteValues; highest *= 2) {
        for (var rest = 1; rest < highest; rest++) {
          for (var word = 0; word < _wordsPerBlock; word++) {
            products[base + (highest + rest) * _wordsPerBlock + word] =
                products[base + highest * _wordsPerBlock + word] ^
                products[base + rest * _wordsPerBlock + word];
          }
        }
      }
    }
    return products;
  }

  /// Absorbs [data], padding its last block with zeros.
  void add(Uint8List data) {
    final view = ByteData.sublistView(data);
    final wholeBlocksEnd = data.length - data.length % _blockLength;
    for (var i = 0; i < wholeBlocksEnd; i += _blockLength) {
      _addBlock(view, i);
    }
    if (wholeBlocksEnd < data.length) {
      final last = Uint8List(_blockLength)
        ..setRange(0, data.length - wholeBlocksEnd, data, wholeBlocksEnd);
      _addBlock(ByteData.sublistView(last), 0);
    }
  }

  /// Absorbs the closing block: the length in bits of the data just added,
  /// after that of the associated data, which these files never carry.
  void addLength(int bytes) {
    // Two words for a 64-bit count of bits, eight to a byte.
    _state[2] ^= bytes ~/ 0x20000000;
    _state[3] ^= (bytes % 0x20000000) * 8;
    _multiplyByHashKey();
  }

  Uint8List digest() {
    final digest = Uint8List(_blockLength);
    final view = ByteData.sublistView(digest);
    for (var word = 0; word < _wordsPerBlock; word++) {
      view.setUint32(word * 4, _state[word]);
    }
    return digest;
  }

  void _addBlock(ByteData view, int offset) {
    for (var word = 0; word < _wordsPerBlock; word++) {
      _state[word] ^= view.getUint32(offset + word * 4);
    }
    _multiplyByHashKey();
  }

  void _multiplyByHashKey() {
    final products = _hashKeyProducts;
    var z0 = 0;
    var z1 = 0;
    var z2 = 0;
    var z3 = 0;
    var position = 0;
    for (var word = 0; word < _wordsPerBlock; word++) {
      final bytes = _state[word];
      for (var shift = 24; shift >= 0; shift -= 8) {
        final entry = position + ((bytes >>> shift) & 0xff) * _wordsPerBlock;
        z0 ^= products[entry];
        z1 ^= products[entry + 1];
        z2 ^= products[entry + 2];
        z3 ^= products[entry + 3];
        position += _wordsPerBytePosition;
      }
    }
    _state[0] = z0;
    _state[1] = z1;
    _state[2] = z2;
    _state[3] = z3;
  }
}
