import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/services/c2pa_manifest_layout.dart';

Map<String, dynamic> _report(
  Map<String, dynamic> manifest, {
  Map<String, dynamic> others = const {},
}) => {
  'active_manifest': 'active',
  'manifests': {'active': manifest, ...others},
};

C2paManifestLayout _layout(
  Map<String, dynamic> manifest, {
  int? fileBytes = 100,
  Map<String, dynamic> others = const {},
}) => C2paManifestLayout.ofReport(
  _report(manifest, others: others),
  fileBytes: fileBytes,
)!;

void main() {
  group(C2paManifestLayout, () {
    group('ofReport', () {
      test('gives null without an active manifest', () {
        expect(C2paManifestLayout.ofReport({}, fileBytes: 1), isNull);
        expect(
          C2paManifestLayout.ofReport({
            'active_manifest': 'gone',
            'manifests': {'other': <String, dynamic>{}},
          }, fileBytes: 1),
          isNull,
        );
      });
    });

    group('differencesFrom', () {
      test('finds nothing between equal manifests', () {
        final manifest = {
          'claim': {'instance_id': 'xmp:1'},
          'assertion_store': {
            'c2pa.hash.data': {
              'hash': [1, 2, 3],
            },
          },
        };

        expect(
          _layout(manifest).differencesFrom(_layout(manifest)),
          equals(
            'same file size; hard binding differs in nothing; '
            'sizes differ in nothing',
          ),
        );
      });

      test('names a hard binding field that changed at the same size', () {
        Map<String, dynamic> manifest(int start) => {
          'assertion_store': {
            'c2pa.hash.data': {
              'alg': 'sha256',
              'exclusions': [
                {'start': start, 'length': 50},
              ],
            },
          },
        };

        expect(
          _layout(manifest(10)).differencesFrom(_layout(manifest(20))),
          allOf(
            contains('hard binding differs in c2pa.hash.data/exclusions;'),
            contains('sizes differ in nothing'),
          ),
        );
      });

      test('names parts only one of the manifests has', () {
        final without = _layout({'claim': <String, dynamic>{}});
        final with_ = _layout({
          'claim': {'alg_soft': 'abc'},
        });

        expect(
          without.differencesFrom(with_),
          contains('sizes differ in claim/alg_soft none -> 3'),
        );
        expect(
          with_.differencesFrom(without),
          contains('sizes differ in claim/alg_soft 3 -> none'),
        );
      });

      test('measures what lies below the deepest named field', () {
        Map<String, dynamic> manifest(String agent) => {
          'assertion_store': {
            'c2pa.actions.v2': {
              'actions': [
                {'agent': agent},
              ],
            },
          },
        };

        expect(
          _layout(manifest('ab')).differencesFrom(_layout(manifest('abcd'))),
          contains('assertion_store/c2pa.actions.v2/actions 8 -> 10'),
        );
      });

      test('counts the manifests and says when a size is unknown', () {
        expect(
          _layout({}, fileBytes: null).differencesFrom(
            _layout({}, others: {'parent': <String, dynamic>{}}),
          ),
          allOf(
            contains('file size none -> 100'),
            contains('manifests 1 -> 2'),
          ),
        );
      });

      test('stops naming parts at the limit and counts the rest', () {
        Map<String, dynamic> manifest(String value) => {
          'claim': {
            for (var i = 0; i < C2paManifestLayout.maxNamedParts + 3; i++)
              'field$i': value,
          },
        };

        final differences = _layout(
          manifest('a'),
        ).differencesFrom(_layout(manifest('ab')));

        expect(
          'claim/'.allMatches(differences),
          hasLength(C2paManifestLayout.maxNamedParts),
        );
        expect(differences, endsWith('and 3 more'));
      });
    });
  });
}
