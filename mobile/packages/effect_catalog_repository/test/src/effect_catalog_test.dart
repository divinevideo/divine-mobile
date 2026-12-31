import 'dart:convert';

import 'package:effect_catalog_repository/effect_catalog_repository.dart';
import 'package:test/test.dart';

import '../helpers/signed_catalog.dart';

Matcher _rejectedFor(EffectCatalogRejection reason) => throwsA(
  isA<EffectCatalogRejectedException>().having(
    (error) => error.reason,
    'reason',
    reason,
  ),
);

void main() {
  group(EffectCatalog, () {
    group('fromSignedEvent', () {
      EffectCatalog read(String source) =>
          EffectCatalog.fromSignedEvent(source, trustedKeys: {trustedKey});

      test('reads a catalog signed with a trusted key', () {
        expect(
          read(signedCatalog(revision: 12)),
          EffectCatalog(
            revision: 12,
            looks: [
              CatalogLook(
                id: 'divine.remoteLook.sunset',
                version: 1,
                state: CatalogLookState.listed,
                names: const {'en': 'Sunset', 'de': 'Sonnenuntergang'},
                tableHash: 'a' * 64,
              ),
            ],
          ),
        );
      });

      test('rejects a key it does not trust', () {
        expect(
          () => read(signedCatalog(privateKey: otherPrivateKey)),
          _rejectedFor(EffectCatalogRejection.untrustedKey),
        );
      });

      test('rejects a content that was changed after signing', () {
        expect(
          () => read(
            signedCatalog(
              tamper: (json) => json['content'] = catalogContent(revision: 2),
            ),
          ),
          _rejectedFor(EffectCatalogRejection.invalidSignature),
        );
      });

      test('rejects a trusted key put on what another key signed', () {
        final other =
            jsonDecode(signedCatalog(privateKey: otherPrivateKey))
                as Map<String, dynamic>;
        expect(
          () =>
              read(signedCatalog(tamper: (json) => json['sig'] = other['sig'])),
          _rejectedFor(EffectCatalogRejection.invalidSignature),
        );
      });

      test('rejects another event of a trusted key', () {
        for (final source in [
          signedCatalog(kind: 1),
          signedCatalog(identifier: 'divine:other'),
        ]) {
          expect(
            () => read(source),
            _rejectedFor(EffectCatalogRejection.malformed),
          );
        }
      });

      test('rejects what is no event', () {
        for (final source in ['', '<html></html>', '[]', '{"kind": 30078}']) {
          expect(
            () => read(source),
            _rejectedFor(EffectCatalogRejection.malformed),
          );
        }
      });
    });

    group('fromContent', () {
      test('rejects a content that is no catalog', () {
        for (final content in ['', '{}', '{"revision": "1", "effects": []}']) {
          expect(
            () => EffectCatalog.fromContent(content),
            _rejectedFor(EffectCatalogRejection.malformed),
          );
        }
      });

      test('leaves out only the effects it cannot draw', () {
        final catalog = EffectCatalog.fromContent(
          catalogContent(
            effects: [
              effectJson(id: 'divine.remoteLook.first'),
              effectJson(kind: 'shader1'),
              effectJson(id: 'divine.look.tealOrange'),
              effectJson(name: {'de': 'Nur Deutsch'}),
              effectJson(tableHash: '../secret'),
              'no effect',
              effectJson(id: 'divine.remoteLook.last'),
            ],
          ),
        );

        expect(
          catalog.looks.map((look) => look.id),
          ['divine.remoteLook.first', 'divine.remoteLook.last'],
        );
      });

      test('keeps a look in a state it does not know out of the picker', () {
        final catalog = EffectCatalog.fromContent(
          catalogContent(
            effects: [
              for (final state in ['listed', 'retired', 'blocked', 'later'])
                effectJson(id: 'divine.remoteLook.$state', state: state),
            ],
          ),
        );

        expect(catalog.looks.map((look) => look.state), [
          CatalogLookState.listed,
          CatalogLookState.retired,
          CatalogLookState.blocked,
          CatalogLookState.retired,
        ]);
        expect(
          catalog.listedLooks.map((look) => look.id),
          ['divine.remoteLook.listed'],
        );
        expect(catalog.blockedLooks, {'divine.remoteLook.blocked'});
      });

      test('blocks an effect it cannot read as a look', () {
        final catalog = EffectCatalog.fromContent(
          catalogContent(
            effects: [
              {'id': 'divine.remoteLook.bare', 'state': 'blocked'},
              effectJson(
                id: 'divine.remoteLook.newerKind',
                kind: 'lut65',
                state: 'blocked',
              ),
              effectJson(id: 'divine.remoteLook.shown', kind: 'lut65'),
            ],
          ),
        );

        expect(catalog.looks, isEmpty);
        expect(catalog.blockedLooks, {
          'divine.remoteLook.bare',
          'divine.remoteLook.newerKind',
        });
      });
    });

    test('finds a look by its id', () {
      final catalog = EffectCatalog.fromContent(catalogContent());

      expect(
        catalog.lookById('divine.remoteLook.sunset'),
        catalog.looks.single,
      );
      expect(catalog.lookById('divine.remoteLook.other'), isNull);
      expect(catalog.lookById(null), isNull);
    });
  });

  group(CatalogLook, () {
    test('falls back to its English name', () {
      final look = EffectCatalog.fromContent(catalogContent()).looks.single;

      expect(look.nameIn('de'), 'Sonnenuntergang');
      expect(look.nameIn('fr'), 'Sunset');
    });

    test('leaves out a name that is no text', () {
      final catalog = EffectCatalog.fromContent(
        catalogContent(
          effects: [
            effectJson(name: {'en': 'Sunset', 'de': 1}),
          ],
        ),
      );

      expect(catalog.looks.single.nameIn('de'), 'Sunset');
    });
  });
}
