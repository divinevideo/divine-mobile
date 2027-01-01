// ABOUTME: Runs the publish tool from effects.json to the uploaded catalog against
// ABOUTME: a server in memory, and reads the result with the app's own code.

import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:crypto/crypto.dart';
import 'package:effect_catalog_repository/effect_catalog_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:image/image.dart' as img;
import 'package:nostr_sdk/client_utils/keys.dart';
import 'package:nostr_sdk/nip19/nip19.dart';

import '../../../tools/generate_looks.dart';
import '../../../tools/publish_effect_catalog.dart';
import 'effect_fixtures.dart';

/// The bucket and the address it is served under.
class _Server {
  /// What the bucket holds, by key.
  final files = <String, Uint8List>{};

  /// Every upload, in order.
  final uploads = <http.BaseRequest>[];

  /// The addresses that had no file. They keep saying so, as a CDN does for a
  /// while.
  final _missing = <Uri>{};

  /// The answer to every upload, or `null` to take them.
  http.Response? refusal;

  /// Whether uploads end up where the app downloads from.
  bool isServedBucket = true;

  late final http.Client client = MockClient((request) async {
    if (request.method == 'PUT') {
      uploads.add(request);
      if (refusal case final refusal?) return refusal;
      if (isServedBucket) {
        files[request.url.path.replaceFirst('/assets/', '')] =
            request.bodyBytes;
      }
      return http.Response('', 200);
    }
    final file = files[request.url.path.substring(1)];
    if (file == null || _missing.contains(request.url)) {
      _missing.add(request.url);
      return http.Response('', 404);
    }
    return http.Response.bytes(file, 200);
  });

  EffectCatalog catalog(String pubkey, {String folder = 'staging'}) =>
      EffectCatalog.fromSignedEvent(
        utf8.decode(files['effects/$folder/catalog.json']!),
        trustedKeys: {pubkey},
      );
}

void main() {
  group('publish_effect_catalog', () {
    late Directory looks;
    late Directory work;
    late _Server server;
    late StringBuffer out;
    late StringBuffer err;

    /// The folders of the shader effects the tool drew, and what it saw.
    late List<String> drawn;
    late List<String> drawingProblems;

    final secret = '1' * 64;
    final pubkey = getPublicKey(secret);
    final otherSecret = '2' * 64;

    setUp(() {
      looks = Directory.systemTemp.createTempSync('looks-test-');
      work = Directory.systemTemp.createTempSync('looks-work-test-');
      server = _Server();
      out = StringBuffer();
      err = StringBuffer();
      drawn = [];
      drawingProblems = [];
      writeCube(looks, 'sunset', swapped);
      writeCube(looks, 'dawn', inverted);
      writeEffects(looks, [lookEntry('sunset')]);
    });
    tearDown(() {
      looks.deleteSync(recursive: true);
      work.deleteSync(recursive: true);
    });

    Future<int> run(
      List<String> arguments, {
      Map<String, String> environment = const {},
    }) => runEffectCatalogTool(
      arguments,
      environment: environment,
      client: server.client,
      out: out,
      err: err,
      // Drawing needs a Mac.
      checkShader: (folder, {log}) async {
        drawn.add(folder.path.split('/').last);
        return drawingProblems;
      },
    );

    Future<int> build({
      List<String> extra = const [],
      String target = 'staging',
      String? signer,
    }) => run([
      'build',
      '--source',
      looks.path,
      '--work-dir',
      work.path,
      '--target',
      target,
      '--pubkey',
      signer ?? pubkey,
      ...extra,
    ]);

    Future<int> sign({String target = 'staging', String? key}) => run(
      ['sign', '--work-dir', work.path, '--target', target],
      environment: {'EFFECT_CATALOG_NSEC': key ?? secret},
    );

    Future<int> upload({
      List<String> extra = const [],
      String target = 'staging',
      bool hasKey = true,
    }) => run(
      ['upload', '--work-dir', work.path, '--target', target, ...extra],
      environment: {
        if (hasKey) ...{
          'EFFECT_CATALOG_S3_ENDPOINT': 'https://bucket.example/',
          'EFFECT_CATALOG_S3_BUCKET': 'assets',
          'EFFECT_CATALOG_S3_ACCESS_KEY_ID': 'id',
          'EFFECT_CATALOG_S3_SECRET_ACCESS_KEY': 'secret',
        },
      },
    );

    /// Publishes the looks as they are. Fails the test when any step does.
    Future<void> publish({List<String> extra = const []}) async {
      expect(await build(extra: extra), equals(0), reason: '$err');
      expect(await sign(), equals(0), reason: '$err');
      expect(await upload(), equals(0), reason: '$err');
    }

    List<String> uploadedPaths() => [
      for (final request in server.uploads) request.url.path,
    ];

    group('a first catalog', () {
      test('is one the app reads, with its table beside it', () async {
        writeEffects(looks, [
          lookEntry('sunset', names: {'en': 'Sunset', 'de': 'Abendrot'}),
          lookEntry('dawn', state: 'retired'),
        ]);

        await publish(extra: ['--first']);

        final catalog = server.catalog(pubkey);
        expect(catalog.revision, equals(1));
        expect(catalog.looks, hasLength(2));
        final look = catalog.listedLooks.single;
        expect(look.nameIn('de'), equals('Abendrot'));
        final table =
            server.files['effects/staging/files/${look.tableHash}.png']!;
        expect(sha256.convert(table).toString(), equals(look.tableHash));
        expect(
          img.decodePng(table)!.getBytes(),
          equals(tableOf(swapped)),
        );
      });

      test('goes up after its table, each with its cache time', () async {
        await publish(extra: ['--first']);

        expect(server.uploads, hasLength(2));
        final [table, catalog] = server.uploads;
        expect(
          table.url.path,
          startsWith('/assets/effects/staging/files/'),
        );
        expect(table.headers['content-type'], equals('image/png'));
        expect(table.headers['cache-control'], contains('immutable'));
        expect(
          catalog.url.path,
          equals('/assets/effects/staging/catalog.json'),
        );
        expect(catalog.headers['content-type'], equals('application/json'));
        expect(
          catalog.headers['cache-control'],
          equals('public, max-age=300'),
        );
      });

      test('can hold only mixes, with no color tables', () async {
        writeEffects(looks, [
          mixEntry('newYear', {'glow': 1}),
        ]);

        await publish(extra: ['--first']);

        final catalog = server.catalog(pubkey);
        expect(catalog.revision, equals(1));
        expect(catalog.looks, isEmpty);
        expect(catalog.listedMixes.single.id, equals('divine.mix.newYear'));
        expect(
          uploadedPaths(),
          equals(['/assets/effects/staging/catalog.json']),
        );
      });

      test('is only built when asked for as the first', () async {
        expect(await build(), equals(1));

        expect('$err', contains('--first'));
        expect(work.listSync(), isEmpty);
      });

      test('is refused as the first when one is there', () async {
        await publish(extra: ['--first']);

        expect(await build(extra: ['--first']), equals(1));
        expect('$err', contains('revision 1 already'));
      });
    });

    group('a next catalog', () {
      setUp(() => publish(extra: ['--first']));

      test('adds a look and uploads only that one', () async {
        writeEffects(looks, [lookEntry('dawn'), lookEntry('sunset')]);
        server.uploads.clear();

        await publish();

        final catalog = server.catalog(pubkey);
        expect(catalog.revision, equals(2));
        expect(
          catalog.listedLooks.map((look) => look.id),
          equals(['divine.remoteLook.dawn', 'divine.remoteLook.sunset']),
        );
        expect(server.uploads, hasLength(2));
        expect('$out', contains('divine.remoteLook.dawn: new, listed'));
        expect('$out', contains('divine.remoteLook.sunset: unchanged'));
      });

      test('keeps the published file when the same colors are packed '
          'differently', () async {
        // As another version of the Dart SDK may do.
        final pixels = tableOf(swapped);
        final repacked = img.encodePng(
          img.Image.fromBytes(
            width: lutSize * lutSize,
            height: lutSize,
            bytes: pixels.buffer,
            numChannels: 3,
          ),
          level: 1,
        );
        final original = server.catalog(pubkey).looks.single.tableHash;
        final hash = sha256.convert(repacked).toString();
        expect(hash, isNot(equals(original)));
        // Publishes it that way, as if by that other version.
        final folder = '${work.path}/staging';
        final unsigned = File('$folder/unsigned.json');
        unsigned.writeAsStringSync(
          unsigned.readAsStringSync().replaceAll(original, hash),
        );
        final event =
            jsonDecode(unsigned.readAsStringSync()) as Map<String, dynamic>;
        event['id'] = sha256
            .convert(
              utf8.encode(
                jsonEncode([
                  0,
                  event['pubkey'],
                  event['created_at'],
                  event['kind'],
                  event['tags'],
                  event['content'],
                ]),
              ),
            )
            .toString();
        unsigned.writeAsStringSync(jsonEncode(event));
        expect(await sign(), equals(0), reason: '$err');
        server.files['effects/staging/files/$hash.png'] = repacked;
        server.files['effects/staging/catalog.json'] = File(
          '$folder/catalog.json',
        ).readAsBytesSync();
        server.uploads.clear();

        await publish();

        expect(server.catalog(pubkey).looks.single.tableHash, equals(hash));
        expect(
          uploadedPaths(),
          equals(['/assets/effects/staging/catalog.json']),
        );
      });

      test('needs a new version for new colors', () async {
        writeCube(looks, 'sunset', inverted);

        expect(await build(), equals(1));
        expect('$err', contains('needs version 2'));

        writeEffects(looks, [lookEntry('sunset', version: 2)]);
        await publish();

        expect(server.catalog(pubkey).looks.single.version, equals(2));
      });

      test('never goes back to an older version', () async {
        writeEffects(looks, [lookEntry('sunset', version: 2)]);
        await publish();
        writeEffects(looks, [lookEntry('sunset')]);

        expect(await build(), equals(1));
        expect('$err', contains('version 2 is already published'));
      });

      test('keeps every look that was ever published', () async {
        writeEffects(looks, [lookEntry('dawn')]);

        expect(await build(), equals(1));
        expect(
          '$err',
          contains('divine.remoteLook.sunset: is published, so it stays'),
        );
      });

      test('withdraws a look', () async {
        writeEffects(looks, [lookEntry('sunset', state: 'blocked')]);

        await publish();

        expect(
          server.catalog(pubkey).blockedLooks,
          equals({'divine.remoteLook.sunset'}),
        );
        expect('$out', contains('state listed to blocked'));
      });

      test('adds a mix, which has no file of its own', () async {
        writeEffects(looks, [
          lookEntry('sunset'),
          mixEntry('newYear', {'divine.remoteLook.sunset': 0.7, 'glow': 1}),
        ]);
        server.uploads.clear();

        await publish();

        final mix = server.catalog(pubkey).listedMixes.single;
        expect(mix.id, equals('divine.mix.newYear'));
        expect(
          mix.effects,
          equals(const [
            CatalogMixEffect(name: 'divine.remoteLook.sunset', strength: 0.7),
            CatalogMixEffect(name: 'glow', strength: 1),
          ]),
        );
        expect(
          uploadedPaths(),
          equals(['/assets/effects/staging/catalog.json']),
        );
        expect('$out', contains('divine.mix.newYear: new, listed'));
      });

      test('says when a mix changes, and keeps its id for good', () async {
        writeEffects(looks, [
          lookEntry('sunset'),
          mixEntry('newYear', {'glow': 1}),
        ]);
        await publish();

        writeEffects(looks, [
          lookEntry('sunset'),
          mixEntry('newYear', {'glow': 0.5}),
        ]);
        await publish();
        expect('$out', contains('divine.mix.newYear: effects'));

        writeEffects(looks, [lookEntry('sunset')]);
        expect(await build(), equals(1));
        expect('$err', contains('divine.mix.newYear: is published, so it'));
      });

      test('withdraws a look although a mix has it, and warns', () async {
        final mix = mixEntry('newYear', {'divine.remoteLook.sunset': 1});
        writeEffects(looks, [lookEntry('sunset'), mix]);
        await publish();
        expect('$out', isNot(contains('Warning')));

        writeEffects(looks, [lookEntry('sunset', state: 'blocked'), mix]);
        await publish();

        expect(
          server.catalog(pubkey).blockedLooks,
          equals({'divine.remoteLook.sunset'}),
        );
        expect(
          '$out',
          contains('Warning: divine.mix.newYear: divine.remoteLook.sunset is'),
        );
      });

      test('warns when the look it withdraws was never published', () async {
        writeCube(looks, 'sunst', swapped);
        writeEffects(looks, [
          lookEntry('sunset'),
          lookEntry('sunst', state: 'blocked'),
        ]);

        await publish();

        expect(
          '$out',
          contains(
            'Warning: divine.remoteLook.sunst: is blocked but was never',
          ),
        );
      });

      test('adds a shader effect and uploads its two texts', () async {
        writeShader(looks, 'honeycomb', glsl: 'glsl', metal: 'metal');
        writeEffects(looks, [lookEntry('sunset'), shaderEntry('honeycomb')]);
        server.uploads.clear();

        await publish();

        final shader = server.catalog(pubkey).listedShaders.single;
        expect(shader.id, equals('divine.remoteShader.honeycomb'));
        expect(shader.nameIn('en'), equals('honeycomb'));
        const files = '/assets/effects/staging/files';
        expect(
          uploadedPaths(),
          equals([
            '$files/${shader.spec.glslHash}.glsl',
            '$files/${shader.spec.metalHash}.metal',
            '/assets/effects/staging/catalog.json',
          ]),
        );
        expect(
          server.uploads.first.headers,
          containsPair(
            'content-type',
            'text/plain; charset=utf-8',
          ),
        );
        expect(
          utf8.decode(
            server.files['effects/staging/files/'
                '${shader.spec.metalHash}.metal']!,
          ),
          equals('metal'),
        );
        expect(drawn, equals(['honeycomb']));
        expect('$out', contains('divine.remoteShader.honeycomb: new, listed'));
      });

      test('needs a new version for another shader or setting', () async {
        writeShader(looks, 'honeycomb');
        writeEffects(looks, [lookEntry('sunset'), shaderEntry('honeycomb')]);
        await publish();

        const slider = {
          'type': 'slider',
          'key': 'size',
          'label': 'size',
          'group': 'look',
          'default': 1,
        };
        for (final (glsl, settings) in [
          ('other', const <Object?>[]),
          ('vec3 effect(vec2 p) { return tap(p); }', const [slider]),
        ]) {
          err.clear();
          writeShader(
            looks,
            'honeycomb',
            glsl: glsl,
            changes: {'settings': settings},
          );
          expect(await build(), equals(1));
          expect('$err', contains('needs version 2'));
        }

        writeShader(looks, 'honeycomb', glsl: 'other', changes: {'version': 2});
        await publish();
        expect(server.catalog(pubkey).shaders.single.spec.version, equals(2));
        expect('$out', contains('version 1 to 2, shader or settings'));

        writeShader(looks, 'honeycomb');
        expect(await build(), equals(1));
        expect('$err', contains('version 2 is already published'));
      });

      test('draws a shader effect only when it is new or changed', () async {
        writeShader(looks, 'honeycomb');
        writeEffects(looks, [lookEntry('sunset'), shaderEntry('honeycomb')]);
        await publish();
        drawn.clear();

        writeEffects(looks, [
          lookEntry('sunset'),
          shaderEntry('honeycomb', state: 'retired'),
        ]);
        await publish();
        expect(drawn, isEmpty);

        // Whether it flashes is what drawing it finds out.
        writeShader(looks, 'honeycomb', changes: {'flashes': true});
        await publish();
        expect(drawn, equals(['honeycomb']));
        expect('$out', contains('flashes false to true'));
      });

      test('withdraws a shader effect without drawing it, and draws it before '
          'it comes back', () async {
        writeShader(looks, 'honeycomb');
        writeEffects(looks, [
          lookEntry('sunset'),
          shaderEntry('honeycomb', state: 'blocked'),
        ]);
        await publish();
        expect(drawn, isEmpty);
        expect(
          server.catalog(pubkey).isBlocked('divine.remoteShader.honeycomb'),
          isTrue,
        );

        writeEffects(looks, [lookEntry('sunset'), shaderEntry('honeycomb')]);
        await publish();
        expect(drawn, equals(['honeycomb']));
      });

      test('builds nothing with a shader effect that does not pass', () async {
        writeShader(looks, 'honeycomb');
        writeEffects(looks, [lookEntry('sunset'), shaderEntry('honeycomb')]);
        drawingProblems = ['It flashes'];
        final before = File(
          '${work.path}/staging/unsigned.json',
        ).readAsStringSync();

        expect(await build(), equals(1));

        expect('$err', contains('divine.remoteShader.honeycomb: It flashes'));
        expect(
          File('${work.path}/staging/unsigned.json').readAsStringSync(),
          equals(before),
        );
      });

      test('switches shader effects off on a platform and on again', () async {
        writeShader(looks, 'honeycomb');
        final entries = [lookEntry('sunset'), shaderEntry('honeycomb')];
        writeEffects(
          looks,
          entries,
          fields: {
            'shadersOffOn': ['ios'],
          },
        );
        await publish();

        EffectCatalog catalogOn(String platform) =>
            EffectCatalog.fromSignedEvent(
              utf8.decode(server.files['effects/staging/catalog.json']!),
              trustedKeys: {pubkey},
              platform: platform,
            );
        expect(catalogOn('ios').areShadersOff, isTrue);
        expect(catalogOn('android').areShadersOff, isFalse);
        expect('$out', contains('off on ios, before on no platform'));

        writeEffects(looks, entries);
        await publish();
        expect(catalogOn('ios').areShadersOff, isFalse);
        expect('$out', contains('off on no platform, before on ios'));
      });

      test('changes the account only when told to', () async {
        final other = getPublicKey(otherSecret);

        expect(await build(signer: other), equals(1));
        expect('$err', contains('--new-key'));

        expect(
          await build(signer: Nip19.encodePubKey(other), extra: ['--new-key']),
          equals(0),
        );
        expect(await sign(key: Nip19.encodePrivateKey(otherSecret)), equals(0));
        expect(await upload(), equals(0));
        expect(server.catalog(other).revision, equals(2));
      });

      test('stops when a table is gone from the server', () async {
        server.files.removeWhere((key, _) => key.endsWith('.png'));

        expect(await build(), equals(1));
        expect('$err', contains('missing or damaged'));
      });
    });

    group('sign', () {
      test('refuses the key of another account and never shows it', () async {
        await build(extra: ['--first']);

        expect(await sign(key: otherSecret), equals(1));

        expect('$err', contains(pubkey));
        expect('$out$err', isNot(contains(otherSecret)));
        expect(await upload(), equals(1));
        expect(server.uploads, isEmpty);
      });

      test('needs a key', () async {
        await build(extra: ['--first']);

        expect(await sign(key: ''), equals(64));
      });
    });

    group('upload', () {
      test('takes no signature of an earlier build', () async {
        await build(extra: ['--first']);
        await sign();
        writeEffects(looks, [lookEntry('sunset'), lookEntry('dawn')]);
        await build(extra: ['--first']);

        expect(await upload(), equals(1));

        expect('$err', contains('Run sign first'));
        expect(server.uploads, isEmpty);
      });

      test('takes no catalog that is not the built one', () async {
        await build(extra: ['--first']);
        await sign();
        final signed = File(
          '${work.path}/staging/catalog.json',
        ).readAsStringSync();
        writeEffects(looks, [lookEntry('sunset'), lookEntry('dawn')]);
        await build(extra: ['--first']);
        File('${work.path}/staging/catalog.json').writeAsStringSync(signed);

        expect(await upload(), equals(1));

        expect('$err', contains('is not the catalog that was built'));
        expect(server.uploads, isEmpty);
      });

      test('stops when someone else published in between', () async {
        await build(extra: ['--first']);
        await sign();
        final mine = work;
        work = Directory.systemTemp.createTempSync('looks-work-test-');
        await publish(extra: ['--first']);
        work.deleteSync(recursive: true);
        work = mine;
        writeEffects(looks, [lookEntry('sunset'), lookEntry('dawn')]);
        server.uploads.clear();
        // Signed again, so it differs from the published one.
        await sign();

        expect(await upload(), equals(1));

        expect('$err', contains('Build again'));
        expect(server.uploads, isEmpty);
      });

      test('has nothing to do a second time', () async {
        await publish(extra: ['--first']);
        server.uploads.clear();

        expect(await upload(), equals(0));

        expect('$out', contains('published already'));
        expect(server.uploads, isEmpty);
      });

      test('only asks in a dry run, without a key', () async {
        await build(extra: ['--first']);
        await sign();

        expect(await upload(extra: ['--dry-run'], hasKey: false), equals(0));

        expect('$out', contains('Would publish revision 1'));
        expect(server.uploads, isEmpty);
      });

      test('names the setting that is missing', () async {
        await build(extra: ['--first']);
        await sign();

        expect(await upload(hasKey: false), equals(64));
        expect('$err', contains('EFFECT_CATALOG_S3_ENDPOINT'));
      });

      test('publishes to production only when told to', () async {
        await build(target: 'production', extra: ['--first']);
        await sign(target: 'production');

        expect(await upload(target: 'production'), equals(64));
        expect(server.uploads, isEmpty);

        expect(
          await upload(target: 'production', extra: ['--confirm-production']),
          equals(0),
          reason: '$err',
        );
        expect(server.catalog(pubkey, folder: 'v1').revision, equals(1));
      });

      test('has nothing for production after a build for staging', () async {
        await build(extra: ['--first']);
        await sign();

        expect(
          await upload(target: 'production', extra: ['--confirm-production']),
          equals(1),
        );
        expect(server.uploads, isEmpty);
      });

      test('keeps the catalog back when the app cannot get a table', () async {
        await build(extra: ['--first']);
        await sign();
        server.isServedBucket = false;

        expect(await upload(), equals(1));

        expect('$err', contains('Is the bucket the right one?'));
        expect(uploadedPaths(), everyElement(endsWith('.png')));
      });

      test(
        'keeps the catalog back on retry while a cached 404 remains',
        () async {
          await build(extra: ['--first']);
          await sign();
          server.isServedBucket = false;
          expect(await upload(), equals(1));

          server.isServedBucket = true;
          expect(await upload(), equals(1));
          expect(await upload(), equals(1));

          expect(
            server.files.containsKey('effects/staging/catalog.json'),
            isFalse,
          );
        },
      );

      test('says why the bucket refused', () async {
        await build(extra: ['--first']);
        await sign();
        server.refusal = http.Response(
          '<Error><Code>AccessDenied</Code>\n'
          '<Message>Access Denied</Message></Error>',
          403,
        );

        expect(await upload(), equals(1));

        expect('$err', contains('status 403 AccessDenied: Access Denied'));
        expect(server.files, isEmpty);
      });
    });

    group('check', () {
      test('reads the looks without asking the server', () async {
        expect(await run(['check', '--source', looks.path]), equals(0));

        expect('$out', contains('Nothing is wrong'));
        expect('$out', isNot(contains('Warning')));
      });

      test('refuses a mix the app could not show', () async {
        for (final (effects, problem) in [
          ({'sparkles': 1}, 'the app has no effect sparkles'),
          ({'strobe': 1}, 'strobe flashes'),
          ({'divine.remoteLook.dawn': 1}, 'dawn is retired'),
        ]) {
          err.clear();
          writeEffects(looks, [
            lookEntry('dawn', state: 'retired'),
            mixEntry('newYear', effects),
          ]);

          expect(await run(['check', '--source', looks.path]), equals(1));
          expect('$err', contains('divine.mix.newYear: '));
          expect('$err', contains(problem));
        }
      });

      test('draws the shader effects', () async {
        writeShader(looks, 'honeycomb');
        writeEffects(looks, [shaderEntry('honeycomb')]);

        expect(await run(['check', '--source', looks.path]), equals(0));
        expect(drawn, equals(['honeycomb']));

        drawingProblems = ['It does not change the picture'];
        expect(await run(['check', '--source', looks.path]), equals(1));
        expect('$err', contains('It does not change the picture'));
      });

      test('refuses to switch shader effects off where the app does not '
          'run', () async {
        writeEffects(
          looks,
          [lookEntry('sunset')],
          fields: {
            'shadersOffOn': ['iOS'],
          },
        );

        expect(await run(['check', '--source', looks.path]), equals(1));
        expect('$err', contains('no platform iOS'));
      });

      test('names what is wrong', () async {
        writeEffects(looks, [
          {...lookEntry('sunset'), 'state': 'new'},
        ]);

        expect(await run(['check', '--source', looks.path]), equals(1));
        expect('$err', contains('divine.remoteLook.sunset: needs a "state"'));
      });
    });
  });
}
