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
                state: CatalogEntryState.listed,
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
          CatalogEntryState.listed,
          CatalogEntryState.retired,
          CatalogEntryState.blocked,
          CatalogEntryState.retired,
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

    group('mixes', () {
      List<CatalogMix> read(List<Object?> effects) => EffectCatalog.fromContent(
        catalogContent(effects: effects),
      ).mixes;

      test('are read next to the looks', () {
        final catalog = EffectCatalog.fromContent(
          catalogContent(effects: [mixJson(), effectJson()]),
        );

        expect(catalog.mixes, const [
          CatalogMix(
            id: 'divine.mix.newYear',
            state: CatalogEntryState.listed,
            names: {'en': 'New Year', 'de': 'Neujahr'},
            effects: [
              CatalogMixEffect(name: 'glow', strength: 0.6),
              CatalogMixEffect(name: 'divine.fireworks', strength: 1),
            ],
          ),
        ]);
        expect(catalog.looks.single.id, 'divine.remoteLook.sunset');
      });

      test('are left out whole when one of their effects cannot be read', () {
        const good = {'effect': 'glow', 'strength': 0.6};
        for (final bad in <Object?>[
          {'effect': 'glow'},
          {'effect': 1, 'strength': 0.5},
          {'effect': 'glow', 'strength': '0.5'},
          {'effect': 'glow', 'strength': 1.1},
          {'effect': 'glow', 'strength': -0.1},
          'glow',
        ]) {
          expect(
            read([
              mixJson(effects: [good, bad]),
            ]),
            isEmpty,
            reason: '$bad',
          );
        }
      });

      test('are left out without effects, an English name or an id of their '
          'own', () {
        expect(
          read([
            mixJson(effects: const <Object?>[]),
            mixJson(effects: 'glow'),
            mixJson(name: {'de': 'Neujahr'}),
            mixJson(id: 'divine.remoteLook.newYear'),
          ]),
          isEmpty,
        );
      });

      test('are only offered while they are listed', () {
        final catalog = EffectCatalog.fromContent(
          catalogContent(
            effects: [
              for (final state in ['listed', 'retired', 'blocked', 'later'])
                mixJson(id: 'divine.mix.$state', state: state),
            ],
          ),
        );

        expect(catalog.mixes, hasLength(4));
        expect(
          catalog.listedMixes.map((mix) => mix.id),
          ['divine.mix.listed'],
        );
        expect(catalog.blockedLooks, isEmpty);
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

  group('shader effects', () {
    EffectCatalog read(List<Object?> effects, {Object? shadersOffOn}) =>
        EffectCatalog.fromContent(
          catalogContent(effects: effects, shadersOffOn: shadersOffOn),
          platform: 'ios',
        );

    test('stand next to the looks, each kind in its order', () {
      final catalog = read([
        shaderJson(id: 'divine.remoteShader.a'),
        effectJson(),
        shaderJson(id: 'divine.remoteShader.b'),
      ]);

      expect(catalog.looks, hasLength(1));
      expect(catalog.listedShaders.map((shader) => shader.id), [
        'divine.remoteShader.a',
        'divine.remoteShader.b',
      ]);
      expect(
        catalog.shaderById('divine.remoteShader.b'),
        catalog.shaders.last,
      );
      expect(catalog.shaderById('divine.remoteShader.c'), isNull);
    });

    test('are the same when the catalog says the same', () {
      expect(read([shaderJson()]), read([shaderJson()]));
      expect(
        read([shaderJson()]),
        isNot(read([shaderJson(glslHash: 'e' * 64)])),
      );
    });

    test('leaves out only the ones this build cannot draw', () {
      const slider = {'type': 'slider', 'key': 'size', 'label': 'size'};
      final catalog = read([
        ...[
          shaderJson(id: 'divine.remoteLook.tide'),
          shaderJson(kind: 'shader2'),
          shaderJson(name: {'de': 'Nur Deutsch'}),
          shaderJson(category: null),
          shaderJson(flashes: 'no'),
          shaderJson(glslHash: '../secret'),
          shaderJson(metalHash: 'A' * 64),
          shaderJson(settings: 'none'),
          shaderJson(settings: List.filled(ShaderSpec.maxSettings + 1, slider)),
          shaderJson(
            settings: [
              {...slider, 'default': 0.5},
              {...slider, 'default': 0.5},
            ],
          ),
          for (final setting in <Object?>[
            'size',
            {...slider, 'default': 2},
            {...slider, 'default': 0.5, 'min': 1, 'max': 1},
            {...slider, 'default': 0.5, 'max': '1'},
            {...slider, 'default': 0.5, 'unit': 1},
            {...slider, 'default': '0.5'},
            {...slider, 'default': 0.5, 'key': 'size; }'},
            {...slider, 'default': 0.5, 'type': 'later'},
            {...slider, 'default': 1, 'type': 'toggle'},
            {...slider, 'default': 0.5, 'type': 'color'},
          ])
            shaderJson(settings: [setting]),
        ],
        shaderJson(id: 'divine.remoteShader.last', settings: null),
      ]);

      expect(catalog.shaders.map((shader) => shader.id), [
        'divine.remoteShader.last',
      ]);
    });

    test('blocks an effect by its id, also one it cannot read', () {
      final catalog = read([
        effectJson(id: 'divine.remoteLook.blocked', state: 'blocked'),
        shaderJson(id: 'divine.remoteShader.blocked', state: 'blocked'),
        shaderJson(
          id: 'divine.remoteShader.newer',
          kind: 'shader2',
          state: 'blocked',
        ),
        shaderJson(id: 'divine.remoteShader.retired', state: 'retired'),
        shaderJson(),
      ]);

      expect(
        [
          'divine.remoteLook.blocked',
          'divine.remoteShader.blocked',
          'divine.remoteShader.newer',
        ].every(catalog.isBlocked),
        isTrue,
      );
      expect(
        [
          'divine.remoteShader.retired',
          'divine.remoteShader.tide',
          'divine.remoteShader.unknown',
        ].any(catalog.isBlocked),
        isFalse,
      );
      expect(catalog.listedShaders.map((shader) => shader.id), [
        'divine.remoteShader.tide',
      ]);
    });

    test('blocks one a catalog built in the app holds as blocked', () {
      final blocked = read([shaderJson(state: 'blocked')]).shaders;
      final look = read([effectJson(state: 'blocked')]).looks;
      final catalog = EffectCatalog(revision: 1, looks: look, shaders: blocked);

      expect(catalog.isBlocked(blocked.single.id), isTrue);
      expect(catalog.isBlocked(look.single.id), isTrue);
    });

    test('blocks the texts of a blocked one, whatever names them', () {
      final catalog = read([
        shaderJson(state: 'blocked'),
        shaderJson(
          id: 'divine.remoteShader.other',
          glslHash: 'd' * 64,
          metalHash: 'e' * 64,
        ),
      ]);

      expect(['b' * 64, 'c' * 64].every(catalog.isTextBlocked), isTrue);
      expect(['d' * 64, 'e' * 64, null].any(catalog.isTextBlocked), isFalse);
    });

    test('switched off on this platform blocks every shader effect and no '
        'look', () {
      final catalog = read(
        [
          effectJson(),
          shaderJson(),
        ],
        shadersOffOn: ['ios'],
      );

      expect(catalog.areShadersOff, isTrue);
      expect(catalog.listedShaders, isEmpty);
      expect(catalog.isBlocked('divine.remoteShader.tide'), isTrue);
      expect(catalog.isBlocked('divine.remoteShader.unknown'), isTrue);
      expect(catalog.isBlocked('divine.remoteLook.sunset'), isFalse);
    });

    test('stay on when they are switched off somewhere else', () {
      final catalog = read([shaderJson()], shadersOffOn: ['macos']);

      expect(catalog.areShadersOff, isFalse);
      expect(catalog.listedShaders, hasLength(1));
    });

    test('reject a switch that cannot be read, rather than leave it on', () {
      expect(
        () => read([shaderJson()], shadersOffOn: 'ios'),
        _rejectedFor(EffectCatalogRejection.malformed),
      );
    });
  });

  group(ShaderSpec, () {
    test('reads back what a draft keeps of it', () {
      final spec = EffectCatalog.fromContent(
        catalogContent(
          effects: [
            shaderJson(
              flashes: true,
              settings: [
                {
                  'type': 'slider',
                  'key': 'size',
                  'label': 'size',
                  'group': 'look',
                  'unit': 'share',
                  'default': 1,
                  'min': 0.5,
                  'max': 2,
                },
                {
                  'type': 'color',
                  'key': 'color',
                  'label': 'color',
                  'default': 0xffff0000,
                },
                {
                  'type': 'toggle',
                  'key': 'glow',
                  'label': 'glow',
                  'default': true,
                },
                {
                  'type': 'toggle',
                  'key': 'grain',
                  'label': 'grain',
                  'default': false,
                },
                {'type': 'shuffle', 'key': 'seed', 'label': 'shuffle'},
              ],
            ),
          ],
        ),
      ).shaders.single.spec;

      expect(spec.flashes, isTrue);
      expect(spec.settings.map((setting) => setting.defaultValue), [
        1,
        0xffff0000,
        1,
        0,
        0,
      ]);
      expect(
        ShaderSpec.fromJson(jsonDecode(jsonEncode(spec.toJson()))),
        spec,
      );
    });
  });

  group(ShaderSetting, () {
    test('cannot take a key the app stores something else under, nor place '
        'the center by anything but a slider', () {
      ShaderSetting? read(String key, {String type = 'slider'}) =>
          ShaderSetting.fromJson({
            'type': type,
            'key': key,
            'label': 'size',
            'default': type == 'toggle' ? true : 0.5,
          });

      expect(read('size'), isNotNull);
      expect(read('centerX'), isNotNull);
      expect(read('size', type: 'toggle'), isNotNull);
      expect(read('centerX', type: 'toggle'), isNull);
      for (final key in ShaderSetting.reservedKeys) {
        expect(read(key), isNull, reason: key);
      }
    });

    ShaderSpec specWith(List<String> keys) => ShaderSpec.fromJson(
      shaderJson(
        settings: [
          for (final key in keys)
            {'type': 'slider', 'key': key, 'label': 'size', 'default': 0.5},
        ],
      ),
    )!;

    test('is read by the shader under a name of its own', () {
      final spec = specWith(['size', 'dotSize']);

      expect(spec.inputs.map((setting) => setting.inputName), [
        'pSize',
        'pDotSize',
      ]);
    });

    test('is no input where it places the center', () {
      final spec = specWith(['centerX', 'size', 'centerY']);

      expect(spec.settings, hasLength(3));
      expect(spec.inputs.map((setting) => setting.key), ['size']);
    });

    test('hands a color over as red, green and blue', () {
      const color = ShaderSetting(
        type: ShaderSettingType.color,
        key: 'color',
        label: 'color',
        defaultValue: 0xffff0033,
      );

      expect(color.inputValuesOf(color.defaultValue), [1, 0, 0.2]);
      expect(specWith(['size']).inputs.single.inputValuesOf(0.5), [0.5]);
    });
  });

  group(CatalogShader, () {
    test('falls back to its English name', () {
      final shader = EffectCatalog.fromContent(
        catalogContent(effects: [shaderJson()]),
      ).shaders.single;

      expect(shader.nameIn('de'), 'Gezeiten');
      expect(shader.nameIn('fr'), 'Tide');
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
