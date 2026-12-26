// ABOUTME: Minimal pure-Dart RFC 8949 CBOR codec for Cashu v4 tokens.
// ABOUTME: Supports maps, arrays, ints, strings, bytes, bools, and null.

import 'dart:convert';
import 'dart:typed_data';

import 'package:cashu_client/src/exceptions/cashu_exception.dart';

/// Encodes a Dart value (Map, List, String, Uint8List, int, bool, null) into
/// RFC 8949 CBOR bytes.
Uint8List encodeCbor(Object? value) {
  final builder = BytesBuilder(copy: false);
  _writeValue(builder, value);
  return builder.takeBytes();
}

/// Decodes RFC 8949 CBOR bytes into a Dart object (Map, List, String,
/// Uint8List, int, double, bool, null).
///
/// Throws [CashuTokenCodecException] on malformed input or trailing bytes.
Object? decodeCbor(Uint8List bytes) {
  if (bytes.isEmpty) {
    throw const CashuTokenCodecException('Empty CBOR payload');
  }
  final reader = _CborReader(bytes);
  final value = reader.readValue();
  if (!reader.isAtEnd) {
    throw const CashuTokenCodecException('Trailing bytes after CBOR payload');
  }
  return value;
}

void _writeValue(BytesBuilder out, Object? value) {
  if (value == null) {
    out.addByte(0xf6);
    return;
  }
  if (value is bool) {
    out.addByte(value ? 0xf5 : 0xf4);
    return;
  }
  if (value is int) {
    if (value >= 0) {
      _writeMajorAndLength(out, 0, value);
    } else {
      _writeMajorAndLength(out, 1, -1 - value);
    }
    return;
  }
  if (value is Uint8List) {
    _writeMajorAndLength(out, 2, value.length);
    out.add(value);
    return;
  }
  if (value is String) {
    final encoded = utf8.encode(value);
    _writeMajorAndLength(out, 3, encoded.length);
    out.add(encoded);
    return;
  }
  if (value is List<Object?>) {
    _writeMajorAndLength(out, 4, value.length);
    for (final item in value) {
      _writeValue(out, item);
    }
    return;
  }
  if (value is Map<Object?, Object?>) {
    _writeMajorAndLength(out, 5, value.length);
    for (final entry in value.entries) {
      _writeValue(out, entry.key);
      _writeValue(out, entry.value);
    }
    return;
  }
  throw CashuTokenCodecException(
    'Unsupported CBOR value type: ${value.runtimeType}',
  );
}

void _writeMajorAndLength(BytesBuilder out, int majorType, int length) {
  if (length < 0) {
    throw const CashuTokenCodecException('CBOR unsigned integer overflow');
  }
  final prefix = majorType << 5;
  if (length < 24) {
    out.addByte(prefix | length);
  } else if (length <= 0xff) {
    out
      ..addByte(prefix | 24)
      ..addByte(length);
  } else if (length <= 0xffff) {
    final buf = ByteData(2)..setUint16(0, length);
    out
      ..addByte(prefix | 25)
      ..add(buf.buffer.asUint8List());
  } else if (length <= 0xffffffff) {
    final buf = ByteData(4)..setUint32(0, length);
    out
      ..addByte(prefix | 26)
      ..add(buf.buffer.asUint8List());
  } else {
    // Split into two 32-bit halves so encoding works on both VM and dart2js.
    final high = length ~/ 0x100000000;
    final low = length - (high * 0x100000000);
    final buf = ByteData(8)
      ..setUint32(0, high)
      ..setUint32(4, low);
    out
      ..addByte(prefix | 27)
      ..add(buf.buffer.asUint8List());
  }
}

/// Maximum nesting depth permitted when decoding untrusted CBOR payloads.
const int _maxCborDepth = 32;

/// Maximum unsigned integer supported without signed 64-bit wraparound or
/// IEEE-754 precision loss on web (`2^53 - 1`, ~90 million BTC in sats).
const int _maxSafeHigh32 = 0x001fffff;

class _CborReader {
  _CborReader(this._bytes) : _view = ByteData.sublistView(_bytes);

  final Uint8List _bytes;
  final ByteData _view;
  int _offset = 0;

  bool get isAtEnd => _offset >= _bytes.length;

  int _readByte() {
    if (_offset >= _bytes.length) {
      throw const CashuTokenCodecException('Unexpected end of CBOR payload');
    }
    return _bytes[_offset++];
  }

  Uint8List _readSlice(int length) {
    if (length < 0 || _offset + length > _bytes.length) {
      throw const CashuTokenCodecException('CBOR slice exceeds payload bounds');
    }
    final slice = Uint8List.sublistView(_bytes, _offset, _offset + length);
    _offset += length;
    return Uint8List.fromList(slice);
  }

  int _readUint(int additionalInfo) {
    if (additionalInfo < 24) return additionalInfo;
    if (additionalInfo == 24) return _readByte();
    if (additionalInfo == 25) {
      _requireBytes(2);
      final value = _view.getUint16(_offset);
      _offset += 2;
      return value;
    }
    if (additionalInfo == 26) {
      _requireBytes(4);
      final value = _view.getUint32(_offset);
      _offset += 4;
      return value;
    }
    if (additionalInfo == 27) {
      _requireBytes(8);
      final high = _view.getUint32(_offset);
      final low = _view.getUint32(_offset + 4);
      _offset += 8;
      if (high > _maxSafeHigh32) {
        throw const CashuTokenCodecException(
          'CBOR 64-bit integer exceeds safe bounds',
        );
      }
      return (high * 0x100000000) + low;
    }
    throw CashuTokenCodecException(
      'Invalid CBOR additional info: $additionalInfo',
    );
  }

  void _requireBytes(int count) {
    if (_offset + count > _bytes.length) {
      throw const CashuTokenCodecException('Unexpected end of CBOR payload');
    }
  }

  Object? readValue({int depth = 0}) {
    if (depth > _maxCborDepth) {
      throw const CashuTokenCodecException(
        'CBOR nesting depth exceeds maximum limit',
      );
    }
    final initial = _readByte();
    final major = initial >> 5;
    final info = initial & 0x1f;

    switch (major) {
      case 0:
        return _readUint(info);
      case 1:
        return -1 - _readUint(info);
      case 2:
        if (info == 31) {
          final builder = BytesBuilder(copy: false);
          while (true) {
            if (_peekByte() == 0xff) {
              _offset++;
              return builder.takeBytes();
            }
            final chunk = readValue(depth: depth + 1);
            if (chunk is! Uint8List) {
              throw const CashuTokenCodecException(
                'Indefinite CBOR byte string chunk must be a byte string',
              );
            }
            builder.add(chunk);
          }
        }
        return _readSlice(_readUint(info));
      case 3:
        if (info == 31) {
          final buffer = StringBuffer();
          while (true) {
            if (_peekByte() == 0xff) {
              _offset++;
              return buffer.toString();
            }
            final chunk = readValue(depth: depth + 1);
            if (chunk is! String) {
              throw const CashuTokenCodecException(
                'Indefinite CBOR text string chunk must be a text string',
              );
            }
            buffer.write(chunk);
          }
        }
        final raw = _readSlice(_readUint(info));
        try {
          return utf8.decode(raw);
        } on FormatException catch (error) {
          throw CashuTokenCodecException('Invalid UTF-8 in CBOR string', error);
        }
      case 4:
        final items = <Object?>[];
        if (info == 31) {
          while (_peekByte() != 0xff) {
            items.add(readValue(depth: depth + 1));
          }
          _offset++;
          return items;
        }
        final length = _readUint(info);
        for (var i = 0; i < length; i++) {
          items.add(readValue(depth: depth + 1));
        }
        return items;
      case 5:
        final map = <Object?, Object?>{};
        if (info == 31) {
          while (_peekByte() != 0xff) {
            final key = readValue(depth: depth + 1);
            final value = readValue(depth: depth + 1);
            map[key] = value;
          }
          _offset++;
          return map;
        }
        final length = _readUint(info);
        for (var i = 0; i < length; i++) {
          final key = readValue(depth: depth + 1);
          final value = readValue(depth: depth + 1);
          map[key] = value;
        }
        return map;
      case 6:
        // Skip semantic tag number and return tagged value.
        _readUint(info);
        return readValue(depth: depth + 1);
      case 7:
        if (info == 20) return false;
        if (info == 21) return true;
        if (info == 22 || info == 23) return null;
        if (info == 26) {
          _requireBytes(4);
          final value = _view.getFloat32(_offset);
          _offset += 4;
          return value;
        }
        if (info == 27) {
          _requireBytes(8);
          final value = _view.getFloat64(_offset);
          _offset += 8;
          return value;
        }
        throw CashuTokenCodecException('Unsupported CBOR simple value: $info');
      default:
        throw CashuTokenCodecException('Invalid CBOR major type: $major');
    }
  }

  int _peekByte() {
    if (_offset >= _bytes.length) {
      throw const CashuTokenCodecException('Unexpected end of CBOR payload');
    }
    return _bytes[_offset];
  }
}
