// ABOUTME: Tests for dmWebmDescribe: what a WebM file declares, read by its
// ABOUTME: element structure from the first byte to the last.

import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/services/dm_webm.dart';

Uint8List _fixture(String name) =>
    File('test/fixtures/dm_audio/$name').readAsBytesSync();

/// A WebM element: [id], a one-byte length, then [body].
List<int> _element(List<int> id, List<int> body) {
  expect(body.length, lessThan(127));
  return [...id, 0x80 | body.length, ...body];
}

const _ebmlId = [0x1A, 0x45, 0xDF, 0xA3];
const _segmentWithoutLength = [0x18, 0x53, 0x80, 0x67, 0xFF];
const _tracksId = [0x16, 0x54, 0xAE, 0x6B];

List<int> _track(String codec) =>
    _element([0xAE], _element([0x86], codec.codeUnits));

void main() {
  group('dmWebmDescribe', () {
    for (final name in ['voice.webm', 'voice_copy.webm', 'voice_live.webm']) {
      test('reads the document type and the one Opus track of $name', () {
        final described = dmWebmDescribe(_fixture(name));

        expect(described?.docType, equals('webm'));
        expect(described?.trackCodecs, equals(['A_OPUS']));
      });
    }

    test('lists every track in the order the file declares them', () {
      final file = Uint8List.fromList([
        ..._element(_ebmlId, _element([0x42, 0x82], 'webm'.codeUnits)),
        ..._segmentWithoutLength,
        ..._element(_tracksId, [..._track('A_OPUS'), ..._track('V_VP9')]),
      ]);

      expect(dmWebmDescribe(file)?.trackCodecs, equals(['A_OPUS', 'V_VP9']));
    });

    test('steps over padding with whatever it holds', () {
      final file = Uint8List.fromList([
        ..._element(_ebmlId, _element([0x42, 0x82], 'webm'.codeUnits)),
        ..._segmentWithoutLength,
        // Padding that holds a whole track entry: not a track.
        ..._element([0xEC], _track('V_VP9')),
        ..._element(_tracksId, _track('A_OPUS')),
      ]);

      expect(dmWebmDescribe(file)?.trackCodecs, equals(['A_OPUS']));
    });

    group('gives nothing for', () {
      test('a file that does not open with the WebM header', () {
        expect(dmWebmDescribe(_fixture('voice.ogg')), isNull);
      });

      test('an empty file', () {
        expect(dmWebmDescribe(Uint8List(0)), isNull);
      });

      test('a file that declares more tracks than any real one', () {
        Uint8List fileOf(int tracks) => Uint8List.fromList([
          ..._element(_ebmlId, _element([0x42, 0x82], 'webm'.codeUnits)),
          ..._segmentWithoutLength,
          // Bare codec ids, two bytes each: a file can hold millions.
          for (var i = 0; i < tracks; i++) ...[0x86, 0x80],
        ]);

        expect(
          dmWebmDescribe(fileOf(dmWebmMaxTracks))?.trackCodecs,
          hasLength(dmWebmMaxTracks),
        );
        expect(dmWebmDescribe(fileOf(dmWebmMaxTracks + 1)), isNull);
      });

      test('a file cut off inside an element', () {
        final whole = _fixture('voice_copy.webm');

        expect(
          dmWebmDescribe(Uint8List.sublistView(whole, 0, whole.length - 5)),
          isNull,
        );
      });

      test('an element it steps over that gives no length', () {
        final file = Uint8List.fromList([
          ..._element(_ebmlId, _element([0x42, 0x82], 'webm'.codeUnits)),
          ..._segmentWithoutLength,
          // Padding without a length: where it ends cannot be known.
          ...[0xEC, 0xFF],
          ..._element(_tracksId, _track('A_OPUS')),
        ]);

        expect(dmWebmDescribe(file), isNull);
      });

      test('an element whose length is more than a file can hold', () {
        final file = Uint8List.fromList([
          ..._element(_ebmlId, _element([0x42, 0x82], 'webm'.codeUnits)),
          ..._segmentWithoutLength,
          // Eight bytes of length, just short of the unknown marker.
          ...[0xEC, 0x01, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFF, 0xFE],
        ]);

        expect(dmWebmDescribe(file), isNull);
      });
    });
  });
}
