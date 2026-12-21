import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/services/c2pa_hard_binding.dart';

const _label = 'urn:c2pa:3fa85f64-5717-4562-b3fc-2c963f66afa6';

/// A video's hard binding as the detailed report of c2pa-rs 0.92 prints it.
Map<String, dynamic> _bmffHash({
  Object? hash = "b64'wOIGbwGqWLyH/53D3ZLVbd8kdwxE5UDyq9QybIAJiT4='",
  List<String> exclusions = const ['/ftyp', '/mfra', '/free', '/skip'],
}) => {
  'alg': 'sha256',
  'exclusions': [
    for (final xpath in exclusions) {'xpath': xpath},
  ],
  'hash': hash,
  'name': 'jumbf manifest',
};

Map<String, dynamic> _report(Map<String, dynamic> assertions) => {
  'active_manifest': _label,
  'manifests': {
    _label: {
      'claim': <String, dynamic>{},
      'assertion_store': {
        'c2pa.actions.v2': {'actions': <dynamic>[]},
        ...assertions,
      },
    },
  },
};

String? _digest(
  Map<String, dynamic> assertion, {
  String label = 'c2pa.hash.bmff.v3',
}) => C2paHardBinding.activeDigest(_report({label: assertion}));

void main() {
  group(C2paHardBinding, () {
    group('activeDigest', () {
      // Every binding ever signed names a digest computed this way, so a
      // change here silently takes the credit from all of them.
      test('is pinned for a known hard binding', () {
        expect(
          _digest(_bmffHash()),
          equals(
            '2aa0be2fd588d9a06707183d7be79eb1d6e738cbbb3804f23cb1e7a5ae91ec67',
          ),
        );
      });

      test('does not depend on the order of the keys', () {
        final reversed = Map.fromEntries(_bmffHash().entries.toList().reversed);

        expect(_digest(reversed), equals(_digest(_bmffHash())));
      });

      test('does not depend on how the reader prints bytes', () {
        final asNumbers = _bmffHash(
          hash: base64Decode('wOIGbwGqWLyH/53D3ZLVbd8kdwxE5UDyq9QybIAJiT4='),
        );

        expect(_digest(asNumbers), equals(_digest(_bmffHash())));
      });

      test('changes with the hash', () {
        final other = _bmffHash(
          hash: "b64'nTMz8a2wn94p8bIbiPLkjDwSTVHa7Yr9UL2QoMt8cW0='",
        );

        expect(_digest(other), isNot(equals(_digest(_bmffHash()))));
      });

      // Leaving more of the file out of the hash could keep the hash itself.
      test('changes with the ranges left out of the hash', () {
        final other = _bmffHash(
          exclusions: ['/ftyp', '/mfra', '/free', '/skip', '/mdat'],
        );

        expect(_digest(other), isNot(equals(_digest(_bmffHash()))));
      });

      test('changes with the kind of hard binding', () {
        expect(
          _digest(_bmffHash(), label: 'c2pa.hash.data'),
          isNot(equals(_digest(_bmffHash()))),
        );
      });

      test('is null when nothing is active', () {
        final report = _report({'c2pa.hash.bmff.v3': _bmffHash()})
          ..remove('active_manifest');

        expect(C2paHardBinding.activeDigest(report), isNull);
      });
    });

    group('digestsByManifest', () {
      test('leaves out a manifest without a hard binding', () {
        expect(C2paHardBinding.digestsByManifest(_report({})), isEmpty);
      });

      test('leaves out a manifest with two hard bindings', () {
        final report = _report({
          'c2pa.hash.bmff.v3': _bmffHash(),
          'c2pa.hash.data': _bmffHash(),
        });

        expect(C2paHardBinding.digestsByManifest(report), isEmpty);
      });

      test('gives each manifest in the store its own digest', () {
        final report = _report({'c2pa.hash.bmff.v3': _bmffHash()});
        (report['manifests'] as Map<String, dynamic>)['urn:c2pa:recording'] = {
          'assertion_store': {
            'c2pa.hash.bmff.v3': _bmffHash(hash: "b64'AAAA'"),
          },
        };

        final digests = C2paHardBinding.digestsByManifest(report);

        expect(digests.keys, equals([_label, 'urn:c2pa:recording']));
        expect(digests.values.toSet(), hasLength(2));
      });

      test('is empty for a report that is not one', () {
        expect(C2paHardBinding.digestsByManifest(const {}), isEmpty);
      });
    });
  });
}
