// ABOUTME: Reads the track list of a remote zip with two range requests, and one
// ABOUTME: track out of a downloaded zip, for sources that ship albums as zips.

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;

/// One file in a zip, as its central directory describes it.
class ZipEntry {
  const ZipEntry({
    required this.name,
    required this.method,
    required this.compressedSize,
    required this.size,
    required this.localHeaderOffset,
  });

  /// The path inside the zip.
  final String name;

  /// 0 for stored, 8 for deflated; no other method is read.
  final int method;
  final int compressedSize;

  /// The uncompressed size in bytes.
  final int size;
  final int localHeaderOffset;
}

/// The end-of-central-directory record is at most this far from the end: 22
/// bytes plus a comment of up to 65,535.
const int _maxEndRecordLength = 22 + 0xFFFF;

/// A range request that takes longer fails the catalog instead of hanging it.
const _requestTimeout = Duration(seconds: 60);

const _endRecordSignature = 0x06054b50;
const _entrySignature = 0x02014b50;
const _localHeaderSignature = 0x04034b50;

/// The files of the zip at [url], read without downloading it: one request
/// for its tail, which holds the central directory of most albums, and one
/// more when the directory starts before that tail.
///
/// Throws [HttpException] when the server does not answer a range request,
/// [TimeoutException] when it takes over a minute, and [FormatException] for
/// a zip64 archive or a damaged directory.
Future<List<ZipEntry>> listRemoteZip(
  http.Client client,
  Uri url, {
  required String userAgent,
}) async {
  final tail = await _range(
    client,
    url,
    'bytes=-$_maxEndRecordLength',
    userAgent,
  );
  final directory = findCentralDirectory(tail.bytes, tail.totalLength);
  final tailStart = tail.totalLength - tail.bytes.length;
  final Uint8List bytes;
  if (directory.offset >= tailStart) {
    final start = directory.offset - tailStart;
    bytes = Uint8List.sublistView(tail.bytes, start, start + directory.size);
  } else {
    final end = directory.offset + directory.size - 1;
    bytes = (await _range(
      client,
      url,
      'bytes=${directory.offset}-$end',
      userAgent,
    )).bytes;
  }
  return parseCentralDirectory(bytes, directory.entryCount);
}

/// Where the central directory of a zip [totalLength] bytes long starts, how
/// long it is and how many entries it lists, read from [tail], the zip's
/// last bytes.
///
/// Throws [FormatException] when [tail] holds no end record, or the archive
/// is zip64.
({int offset, int size, int entryCount}) findCentralDirectory(
  Uint8List tail,
  int totalLength,
) {
  final data = ByteData.sublistView(tail);
  for (var i = tail.length - 22; i >= 0; i--) {
    if (data.getUint32(i, Endian.little) != _endRecordSignature) continue;
    final entryCount = data.getUint16(i + 10, Endian.little);
    final size = data.getUint32(i + 12, Endian.little);
    final offset = data.getUint32(i + 16, Endian.little);
    if (entryCount == 0xFFFF || size == 0xFFFFFFFF || offset == 0xFFFFFFFF) {
      throw const FormatException('zip64 archives are not supported');
    }
    if (offset + size > totalLength) {
      throw const FormatException('The central directory runs past the end');
    }
    return (offset: offset, size: size, entryCount: entryCount);
  }
  throw const FormatException('No end of central directory record');
}

/// The [entryCount] entries of the central directory in [bytes].
///
/// Names are UTF-8 when the entry says so and code page 437 otherwise, read
/// as Latin-1, which matches it for the ASCII names albums use.
///
/// Throws [FormatException] for a damaged directory.
List<ZipEntry> parseCentralDirectory(Uint8List bytes, int entryCount) {
  final data = ByteData.sublistView(bytes);
  final entries = <ZipEntry>[];
  var position = 0;
  for (var index = 0; index < entryCount; index++) {
    if (position + 46 > bytes.length ||
        data.getUint32(position, Endian.little) != _entrySignature) {
      throw FormatException('Damaged central directory at entry $index');
    }
    final flags = data.getUint16(position + 8, Endian.little);
    final nameLength = data.getUint16(position + 28, Endian.little);
    final extraLength = data.getUint16(position + 30, Endian.little);
    final commentLength = data.getUint16(position + 32, Endian.little);
    final nameBytes = Uint8List.sublistView(
      bytes,
      position + 46,
      position + 46 + nameLength,
    );
    entries.add(
      ZipEntry(
        name: flags & 0x800 != 0
            ? const Utf8Decoder(allowMalformed: true).convert(nameBytes)
            : latin1.decode(nameBytes),
        method: data.getUint16(position + 10, Endian.little),
        compressedSize: data.getUint32(position + 20, Endian.little),
        size: data.getUint32(position + 24, Endian.little),
        localHeaderOffset: data.getUint32(position + 42, Endian.little),
      ),
    );
    position += 46 + nameLength + extraLength + commentLength;
  }
  return entries;
}

/// The file [name] in the downloaded [zip].
///
/// Throws [FormatException] when the zip has no such file, stores it with a
/// method other than stored or deflated, or the unpacked size is wrong.
Future<Uint8List> readZipEntry(File zip, String name) async {
  final file = await zip.open();
  try {
    final length = await file.length();
    await file.setPosition(
      length > _maxEndRecordLength ? length - _maxEndRecordLength : 0,
    );
    final tail = await file.read(_maxEndRecordLength);
    final directory = findCentralDirectory(tail, length);
    await file.setPosition(directory.offset);
    final entries = parseCentralDirectory(
      await file.read(directory.size),
      directory.entryCount,
    );
    final entry = entries.firstWhere(
      (entry) => entry.name == name,
      orElse: () => throw FormatException('No such file in the zip', name),
    );

    await file.setPosition(entry.localHeaderOffset);
    final header = ByteData.sublistView(await file.read(30));
    if (header.getUint32(0, Endian.little) != _localHeaderSignature) {
      throw FormatException('Damaged local header', name);
    }
    final skip =
        header.getUint16(26, Endian.little) +
        header.getUint16(28, Endian.little);
    await file.setPosition(entry.localHeaderOffset + 30 + skip);
    final packed = await file.read(entry.compressedSize);
    final Uint8List unpacked = switch (entry.method) {
      0 => packed,
      8 => Uint8List.fromList(ZLibDecoder(raw: true).convert(packed)),
      _ => throw FormatException(
        'Unsupported compression method ${entry.method}',
        name,
      ),
    };
    if (unpacked.length != entry.size) {
      throw FormatException(
        'Unpacked ${unpacked.length} of ${entry.size} '
        'bytes',
        name,
      );
    }
    return unpacked;
  } finally {
    await file.close();
  }
}

Future<({Uint8List bytes, int totalLength})> _range(
  http.Client client,
  Uri url,
  String range,
  String userAgent,
) async {
  final response = await client
      .get(url, headers: {'User-Agent': userAgent, 'Range': range})
      .timeout(_requestTimeout);
  final total = RegExp(r'/(\d+)$').firstMatch(
    response.headers['content-range'] ?? '',
  );
  if (response.statusCode != 206 || total == null) {
    throw HttpException(
      'GET $url with $range answered ${response.statusCode}, not a range',
    );
  }
  return (bytes: response.bodyBytes, totalLength: int.parse(total.group(1)!));
}
