// ABOUTME: Encrypts and decrypts a backup as a run of authenticated chunks,
// ABOUTME: so a multi-gigabyte archive never has to fit in memory.

import 'dart:math';
import 'dart:typed_data';

import 'package:async/async.dart';
import 'package:cryptography/cryptography.dart';
import 'package:library_backup/src/backup_exceptions.dart';
import 'package:library_backup/src/backup_header.dart';

/// Bytes of the Poly1305 tag after every chunk.
const int backupTagLength = 16;

/// The AEAD every chunk is sealed with.
Cipher backupCipher() => Chacha20.poly1305Aead();

/// The 12-byte nonce of chunk [index]: the file's random prefix, the index as
/// a big-endian u32, and 1 for the last chunk or 0 for any other.
///
/// The STREAM construction (Hoang, Reyhanitabar, Rogaway, Vizár): binding the
/// index stops chunks being reordered, and the last-chunk flag stops a file
/// cut at a chunk boundary from opening as a complete one.
List<int> backupChunkNonce(
  List<int> noncePrefix,
  int index, {
  required bool last,
}) {
  if (index < 0 || index > 0xFFFFFFFF) {
    throw RangeError.range(index, 0, 0xFFFFFFFF, 'index');
  }
  final nonce = ByteData(12);
  for (var i = 0; i < backupNoncePrefixLength; i++) {
    nonce.setUint8(i, noncePrefix[i]);
  }
  nonce
    ..setUint32(backupNoncePrefixLength, index)
    ..setUint8(11, last ? 1 : 0);
  return nonce.buffer.asUint8List();
}

/// Seals plaintext into chunks of the chunk size it was created with and
/// hands each sealed chunk, ciphertext followed by its tag, to its output.
///
/// A full chunk is only sealed once more plaintext follows it, because
/// whether it is the last one is part of its nonce. [close] seals whatever is
/// left, which may be empty, as the last chunk.
class BackupChunkEncryptor {
  /// Creates an encryptor.
  BackupChunkEncryptor({
    required SecretKey key,
    required List<int> noncePrefix,
    required List<int> associatedData,
    required int chunkSize,
    required Future<void> Function(List<int> sealedChunk) output,
    Cipher? cipher,
  }) : _key = key,
       _noncePrefix = noncePrefix,
       _associatedData = associatedData,
       _output = output,
       _cipher = cipher ?? backupCipher(),
       _buffer = Uint8List(chunkSize);

  final SecretKey _key;
  final List<int> _noncePrefix;
  final List<int> _associatedData;
  final Future<void> Function(List<int>) _output;
  final Cipher _cipher;
  final Uint8List _buffer;
  int _filled = 0;
  int _index = 0;
  bool _closed = false;

  /// Adds [bytes] to the plaintext.
  Future<void> add(List<int> bytes) async {
    if (_closed) throw StateError('Encryptor is closed');
    var offset = 0;
    while (offset < bytes.length) {
      if (_filled == _buffer.length) {
        await _seal(_buffer, last: false);
        _filled = 0;
      }
      final take = min(bytes.length - offset, _buffer.length - _filled);
      _buffer.setRange(_filled, _filled + take, bytes, offset);
      _filled += take;
      offset += take;
    }
  }

  /// Seals the remaining plaintext as the last chunk.
  Future<void> close() async {
    if (_closed) throw StateError('Encryptor is closed');
    _closed = true;
    await _seal(Uint8List.sublistView(_buffer, 0, _filled), last: true);
  }

  Future<void> _seal(Uint8List plaintext, {required bool last}) async {
    final box = await _cipher.encrypt(
      plaintext,
      secretKey: _key,
      nonce: backupChunkNonce(_noncePrefix, _index, last: last),
      aad: _associatedData,
    );
    _index++;
    await _output(box.concatenation(nonce: false));
  }
}

/// Opens the chunks a [BackupChunkEncryptor] sealed, reading them from
/// [source] after the header, and yields the plaintext.
///
/// Throws [CorruptedLibraryBackupException] when a chunk fails
/// authentication, when the stream ends without a last chunk, or when more
/// data follows one.
Stream<List<int>> decryptBackupChunks({
  required ChunkedStreamReader<int> source,
  required SecretKey key,
  required LibraryBackupHeader header,
  Cipher? cipher,
}) async* {
  final algorithm = cipher ?? backupCipher();
  final sealedSize = header.chunkSize + backupTagLength;
  final associatedData = header.associatedData;
  var index = 0;
  var pending = await source.readBytes(sealedSize);
  while (true) {
    var last = pending.length < sealedSize;
    Uint8List? next;
    if (!last) {
      next = await source.readBytes(1);
      last = next.isEmpty;
    }
    if (pending.length < backupTagLength) {
      throw const CorruptedLibraryBackupException('backup ends mid-chunk');
    }
    final tagStart = pending.length - backupTagLength;
    final box = SecretBox(
      Uint8List.sublistView(pending, 0, tagStart),
      nonce: backupChunkNonce(header.noncePrefix, index, last: last),
      mac: Mac(Uint8List.sublistView(pending, tagStart)),
    );
    final List<int> plaintext;
    try {
      plaintext = await algorithm.decrypt(
        box,
        secretKey: key,
        aad: associatedData,
      );
    } on SecretBoxAuthenticationError {
      throw const CorruptedLibraryBackupException(
        'chunk failed authentication',
      );
    }
    yield plaintext;
    if (last) return;
    index++;
    final rest = await source.readBytes(sealedSize - 1);
    pending =
        (BytesBuilder(copy: false)
              ..add(next!)
              ..add(rest))
            .takeBytes();
  }
}
