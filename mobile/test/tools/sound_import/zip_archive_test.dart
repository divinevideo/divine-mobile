// ABOUTME: Tests reading a zip's track list over range requests and one track
// ABOUTME: out of a downloaded zip, against small zips built in the test.

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';

import '../../../tools/sound_import/zip_archive.dart';

/// A zip holding [files], deflated when [deflate] says so, its names marked
/// UTF-8, with [comment] at the end.
Uint8List _zip(
  Map<String, List<int>> files, {
  bool deflate = false,
  String comment = '',
}) {
  final out = BytesBuilder();
  final directory = BytesBuilder();
  void u16(BytesBuilder b, int v) =>
      b.add((ByteData(2)..setUint16(0, v, Endian.little)).buffer.asUint8List());
  void u32(BytesBuilder b, int v) =>
      b.add((ByteData(4)..setUint32(0, v, Endian.little)).buffer.asUint8List());

  for (final MapEntry(key: name, value: data) in files.entries) {
    final nameBytes = utf8.encode(name);
    final packed = deflate ? ZLibEncoder(raw: true).convert(data) : data;
    final offset = out.length;
    u32(out, 0x04034b50);
    u16(out, 20);
    u16(out, 0x800);
    u16(out, deflate ? 8 : 0);
    u32(out, 0);
    u32(out, 0);
    u32(out, packed.length);
    u32(out, data.length);
    u16(out, nameBytes.length);
    u16(out, 0);
    out
      ..add(nameBytes)
      ..add(packed);

    u32(directory, 0x02014b50);
    u16(directory, 20);
    u16(directory, 20);
    u16(directory, 0x800);
    u16(directory, deflate ? 8 : 0);
    u32(directory, 0);
    u32(directory, 0);
    u32(directory, packed.length);
    u32(directory, data.length);
    u16(directory, nameBytes.length);
    u16(directory, 0);
    u16(directory, 0);
    u16(directory, 0);
    u16(directory, 0);
    u32(directory, 0);
    u32(directory, offset);
    directory.add(nameBytes);
  }
  final directoryOffset = out.length;
  final directoryBytes = directory.takeBytes();
  out.add(directoryBytes);
  final commentBytes = utf8.encode(comment);
  u32(out, 0x06054b50);
  u16(out, 0);
  u16(out, 0);
  u16(out, files.length);
  u16(out, files.length);
  u32(out, directoryBytes.length);
  u32(out, directoryOffset);
  u16(out, commentBytes.length);
  out.add(commentBytes);
  return out.takeBytes();
}

/// Serves [zip] to range requests the way a web server does.
MockClient _rangeServer(Uint8List zip, {List<String>? ranges}) =>
    MockClient((request) async {
      final range = request.headers['Range']!;
      ranges?.add(range);
      final suffix = RegExp(r'^bytes=-(\d+)$').firstMatch(range);
      final span = RegExp(r'^bytes=(\d+)-(\d+)$').firstMatch(range);
      final int start;
      final int end;
      if (suffix != null) {
        final length = int.parse(suffix.group(1)!);
        start = length >= zip.length ? 0 : zip.length - length;
        end = zip.length - 1;
      } else {
        start = int.parse(span!.group(1)!);
        end = int.parse(span.group(2)!);
      }
      return http.Response.bytes(
        zip.sublist(start, end + 1),
        206,
        headers: {'content-range': 'bytes $start-$end/${zip.length}'},
      );
    });

void main() {
  group('listRemoteZip', () {
    test('lists the tracks from the zip tail', () async {
      final zip = _zip({
        'Album/01 Opening.mp3': List.filled(300, 1),
        'Licence CC0.txt': utf8.encode('CC0'),
      });

      final entries = await listRemoteZip(
        _rangeServer(zip),
        Uri.parse('https://example.com/album.zip'),
        userAgent: 'test',
      );

      expect(
        entries.map((entry) => (entry.name, entry.size)),
        equals([('Album/01 Opening.mp3', 300), ('Licence CC0.txt', 3)]),
      );
    });

    test(
      'asks for the directory separately when it starts before the tail',
      () async {
        final ranges = <String>[];
        // A long comment pushes the directory out of the 65,557-byte tail.
        final zip = _zip({
          'Tale.mp3': [1, 2, 3],
        }, comment: 'x' * 65535);

        final entries = await listRemoteZip(
          _rangeServer(zip, ranges: ranges),
          Uri.parse('https://example.com/album.zip'),
          userAgent: 'test',
        );

        expect(entries.single.name, equals('Tale.mp3'));
        expect(ranges, hasLength(2));
      },
    );

    test('fails when the server ignores the range', () async {
      final client = MockClient(
        (request) async => http.Response.bytes(_zip({'a.mp3': []}), 200),
      );

      await expectLater(
        listRemoteZip(
          client,
          Uri.parse('https://example.com/album.zip'),
          userAgent: 'test',
        ),
        throwsA(isA<HttpException>()),
      );
    });
  });

  group('readZipEntry', () {
    late Directory temp;

    setUp(() => temp = Directory.systemTemp.createTempSync('zip_archive'));
    tearDown(() => temp.deleteSync(recursive: true));

    File write(Uint8List bytes) =>
        File('${temp.path}/album.zip')..writeAsBytesSync(bytes);

    test('reads a stored track', () async {
      final track = List.generate(1000, (i) => i % 251);
      final zip = write(_zip({'01.mp3': track, '02.mp3': List.filled(5, 9)}));

      expect(await readZipEntry(zip, '01.mp3'), equals(track));
    });

    test('reads a deflated track', () async {
      final track = utf8.encode('la ' * 500);
      final zip = write(_zip({'Album/Ünïcode.mp3': track}, deflate: true));

      expect(await readZipEntry(zip, 'Album/Ünïcode.mp3'), equals(track));
    });

    test('fails for a track the zip does not hold', () async {
      final zip = write(_zip({'01.mp3': List.filled(5, 1)}));

      await expectLater(
        readZipEntry(zip, '02.mp3'),
        throwsA(isA<FormatException>()),
      );
    });
  });
}
