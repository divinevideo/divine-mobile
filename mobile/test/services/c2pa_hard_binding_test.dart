import 'dart:convert';
import 'dart:io';

import 'package:c2pa_flutter/c2pa.dart';
import 'package:c2pa_flutter/c2pa_platform_interface.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/services/c2pa_hard_binding.dart';
import 'package:openvine/services/nostr_creator_binding_service.dart';

/// Records how a file is read, in place of the c2pa plugin.
class _ReaderPlatform extends C2paPlatform {
  final settings = <Map<String, dynamic>>[];
  final reads = <({String path, bool detailed, int? contextHandle})>[];
  final disposed = <String>[];

  @override
  Future<int> createSettings() async => 1;

  @override
  Future<void> settingsUpdateFromString(
    int handle,
    String settings,
    String format,
  ) async => this.settings.add(jsonDecode(settings) as Map<String, dynamic>);

  @override
  Future<void> settingsDispose(int handle) async => disposed.add('settings');

  @override
  Future<int> createContext({
    int? settingsHandle,
    C2paSigner? signer,
    void Function(C2paProgress progress)? onProgress,
    C2paHttpResolver? httpResolver,
  }) async => 2;

  @override
  Future<void> contextDispose(int handle) async => disposed.add('context');

  @override
  Future<String> readFileDetailed(
    String path,
    bool detailed, {
    int? contextHandle,
  }) async {
    reads.add((path: path, detailed: detailed, contextHandle: contextHandle));
    return '{}';
  }
}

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
      // change here silently takes the credit from all of them. The app
      // signed this recording, and `C2paReaderTests` in RunnerTests holds the
      // native reader to the same report.
      test('is the one a signed recording is bound to', () {
        final report = jsonDecode(
          File(
            'test/fixtures/c2pa/signed_recording_report.json',
          ).readAsStringSync(),
        ) as Map<String, dynamic>;
        final manifests = report['manifests'] as Map<String, dynamic>;
        final manifest =
            manifests[report['active_manifest']] as Map<String, dynamic>;
        final assertions = manifest['assertion_store'] as Map<String, dynamic>;
        final binding =
            assertions[NostrCreatorBindingService.assertionLabel]
                as Map<String, dynamic>;

        expect(
          NostrCreatorBindingService.verifiedSigner(
            binding,
            hardBindingDigest: C2paHardBinding.activeDigest(report)!,
          ),
          equals(
            '385c3a6ec0b9d57a4330dbd6284989be5bd00e41c535f9ca39b6ae7c521b81cd',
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

      // A reader may shorten these, and none of them says what is hashed.
      test('does not depend on the name and the padding', () {
        final padded = _bmffHash()
          ..remove('name')
          ..addAll({'pad': "b64'AAAA'", 'pad2': '<omitted>'});

        expect(_digest(padded), equals(_digest(_bmffHash())));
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

    group('readDetailedReport', () {
      test('asks for the detailed report and only parses the file', () async {
        final platform = _ReaderPlatform();
        final previous = C2paPlatform.instance;
        C2paPlatform.instance = platform;
        addTearDown(() => C2paPlatform.instance = previous);

        await C2paHardBinding.readDetailedReport('/clip.mp4');

        expect(
          platform.reads,
          equals([(path: '/clip.mp4', detailed: true, contextHandle: 2)]),
        );
        // A layout has no valid signature, and a private clip must not make
        // the reader ask anyone about it.
        expect(
          platform.settings.single['verify'],
          equals({
            'verify_after_reading': false,
            'remote_manifest_fetch': false,
            'ocsp_fetch': false,
          }),
        );
        expect(platform.disposed, unorderedEquals(['settings', 'context']));
      });
    });
  });
}
