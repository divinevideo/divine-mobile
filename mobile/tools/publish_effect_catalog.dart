// ABOUTME: Publishes effects the app offers without a release: checks them, builds
// ABOUTME: the signed effect catalog and uploads it with its files.

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:args/args.dart';
import 'package:crypto/crypto.dart';
import 'package:effect_catalog_repository/effect_catalog_check.dart';
import 'package:effect_catalog_repository/effect_catalog_format.dart';
import 'package:http/http.dart' as http;
import 'package:nostr_sdk/client_utils/keys.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/nip19/nip19.dart';
import 'package:nostr_sdk/nip19/pubkey_for_logs.dart';
import 'package:path/path.dart' as p;

import 'check_shader_effect.dart' show checkShaderEffect;
import 'effect_catalog/catalog_build.dart';
import 'effect_catalog/effect_sources.dart';
import 'effect_catalog/published_catalog.dart';
import 'effect_catalog/s3_bucket.dart';

const _usage = '''
Publishes color looks, effect mixes and shader effects for the video editor
without an app release.

  dart run tools/publish_effect_catalog.dart <command> [options]

Commands, in order:
  check   Read effects.json and the files it names, and draw its shader
          effects. Needs no network, but a Mac for the shader effects.
  build   Compare them with what is published, draw the shader effects that
          are new or changed, and write the next catalog and its files to
          --work-dir.
  sign    Sign the catalog with the key in EFFECT_CATALOG_NSEC.
  upload  Upload the new files, then the catalog. --dry-run only asks
          the server what is missing. Needs a key to the bucket in
          EFFECT_CATALOG_S3_ENDPOINT, _BUCKET, _ACCESS_KEY_ID and
          _SECRET_ACCESS_KEY, and _SESSION_TOKEN with a temporary one.

Run it from mobile/. See docs/EFFECT_CATALOG.md for effects.json and the steps.
''';

/// Where each target is published. The app reads the production one
/// (`AppConfig.effectCatalogUrl`).
const _targets = {
  'staging': 'https://static.divine.video/effects/staging',
  'production': 'https://static.divine.video/effects/v1',
};

/// A file never changes, since its hash names it.
const _fileCacheControl = 'public, max-age=31536000, immutable';
const _catalogCacheControl = 'public, max-age=300';

Future<void> main(List<String> arguments) async {
  final client = http.Client();
  try {
    exitCode = await runEffectCatalogTool(
      arguments,
      environment: Platform.environment,
      client: client,
      out: stdout,
      err: stderr,
    );
  } finally {
    client.close();
  }
}

/// Draws the shader effect in a folder and says what is wrong with it.
typedef ShaderCheck = Future<List<String>> Function(
  Directory folder, {
  void Function(String line)? log,
});

/// Runs the tool and returns its exit code.
Future<int> runEffectCatalogTool(
  List<String> arguments, {
  required Map<String, String> environment,
  required http.Client client,
  required StringSink out,
  required StringSink err,
  ShaderCheck checkShader = checkShaderEffect,
}) async {
  final parser = _parser();
  try {
    final args = parser.parse(arguments);
    final command = args.command;
    if (args['help'] == true || command == null) {
      out
        ..writeln(_usage)
        ..writeln(parser.usage);
      return 0;
    }
    final tool = _Tool(command, environment, client, out, checkShader);
    switch (command.name) {
      case 'check':
        await tool.check();
      case 'build':
        await tool.build();
      case 'sign':
        tool.sign();
      case 'upload':
        await tool.upload();
    }
    return 0;
  } on FormatException catch (error) {
    err.writeln(error.message);
    return 64;
  } on CatalogProblems catch (error) {
    err.writeln(error);
    return 1;
  } on http.ClientException catch (error) {
    err.writeln(error);
    return 1;
  } on TimeoutException catch (error) {
    err.writeln(error);
    return 1;
  }
}

ArgParser _parser() {
  final parser = ArgParser()..addFlag('help', abbr: 'h', negatable: false);
  void addSource(ArgParser command) => command.addOption(
    'source',
    mandatory: true,
    help: 'The folder with effects.json.',
  );
  void addTarget(ArgParser command) => command
    ..addOption('work-dir', mandatory: true, help: 'Holds the built catalog.')
    ..addOption('target', mandatory: true, allowed: _targets.keys);

  addSource(parser.addCommand('check'));
  final build = parser.addCommand('build');
  addSource(build);
  addTarget(build);
  build
    ..addOption(
      'pubkey',
      mandatory: true,
      help: 'The account that signs the catalog, as npub or hex.',
    )
    ..addFlag(
      'first',
      negatable: false,
      help: 'Required while nothing is published yet.',
    )
    ..addFlag(
      'new-key',
      negatable: false,
      help:
          'Required when another account signed the published catalog. The app '
          'has to know the new one already.',
    );
  addTarget(parser.addCommand('sign'));
  final upload = parser.addCommand('upload');
  addTarget(upload);
  upload
    ..addFlag('dry-run', negatable: false)
    ..addFlag(
      'confirm-production',
      negatable: false,
      help: 'Required to upload what every app gets.',
    );
  return parser;
}

class _Tool {
  _Tool(
    this._args,
    this._environment,
    this._client,
    this._out,
    this._checkShader,
  );

  final ArgResults _args;
  final Map<String, String> _environment;
  final http.Client _client;
  final StringSink _out;
  final ShaderCheck _checkShader;

  late final String _target = _option('target');

  late final _published = PublishedFolder(_targets[_target]!, _client);

  /// One folder per target, so what is built and signed for staging cannot
  /// end up in production. It is laid out like the folder on the server.
  late final _folder = Directory(p.join(_option('work-dir'), _target));

  late final _unsignedFile = File(p.join(_folder.path, 'unsigned.json'));
  late final _signedFile = File(p.join(_folder.path, 'catalog.json'));

  String _option(String name) {
    final value = _args.wasParsed(name) ? _args[name] as String : '';
    if (value.isEmpty) throw FormatException('--$name is missing.');
    return value;
  }

  EffectsFile _readEffects() {
    final languages = appLanguages(Directory(p.join('lib', 'l10n')));
    if (languages.isEmpty) {
      throw const FormatException('Run this from mobile/.');
    }
    return readEffects(Directory(_option('source')), languages: languages);
  }

  /// The effects a mix can have, which a test keeps equal to the app's.
  AppEffects _appEffects() => AppEffects.fromJson(
    jsonDecode(
      File(p.join('tools', 'catalog_effects.json')).readAsStringSync(),
    ) as Map<String, dynamic>,
  );

  Future<void> check() async {
    final built = buildCatalog(
      source: _readEffects(),
      published: null,
      publishedTables: const {},
      appEffects: _appEffects(),
    );
    await _drawShaders(built);
    _writeWarnings(built);
    _out.writeln('Nothing is wrong with ${_option('source')}.');
  }

  /// Throws [CatalogProblems] when a shader effect looks different on Android
  /// and iOS, flashes without saying so, or cannot be drawn at all.
  Future<void> _drawShaders(CatalogBuild built) async {
    final problems = <String>[];
    for (final shader in built.shadersToDraw) {
      _out.writeln('Drawing ${shader.id}.');
      final found = await _checkShader(
        shader.folder,
        log: (line) => _out.writeln('  $line'),
      );
      problems.addAll(found.map((problem) => '${shader.id}: $problem'));
    }
    if (problems.isNotEmpty) throw CatalogProblems(problems);
  }

  void _writeWarnings(CatalogBuild built) {
    for (final warning in built.warnings) {
      _out.writeln('Warning: $warning');
    }
  }

  Future<void> build() async {
    final source = _readEffects();
    final pubkey = _pubkeyOption();
    final published = await _published.catalog();
    if (published == null && _args['first'] != true) {
      throw CatalogProblems.single(
        '${_published.baseUrl} has no catalog. Pass --first if that is right.',
      );
    }
    if (published != null && _args['first'] == true) {
      throw CatalogProblems.single(
        '${_published.baseUrl} has revision ${published.revision} already, so '
        'this is not the first.',
      );
    }
    if (published != null &&
        published.signer != pubkey &&
        _args['new-key'] != true) {
      throw CatalogProblems.single(
        'The published catalog is signed by ${pubkeyForLogs(published.signer)}'
        '. Pass --new-key if the app knows the new account.',
      );
    }

    final built = buildCatalog(
      source: source,
      published: published,
      publishedTables: await _tablesOf(published),
      appEffects: _appEffects(),
    );
    await _drawShaders(built);
    final event = Event(pubkey, EffectCatalog.eventKind, [
      ['d', EffectCatalog.eventIdentifier],
    ], built.content);
    _folder.createSync(recursive: true);
    for (final MapEntry(key: path, value: bytes) in built.files.entries) {
      File(p.join(_folder.path, path))
        ..parent.createSync(recursive: true)
        ..writeAsBytesSync(bytes);
    }
    // The signature of an earlier build does not cover this one.
    if (_signedFile.existsSync()) _signedFile.deleteSync();
    _unsignedFile.writeAsStringSync(jsonEncode(event.toJson()..remove('sig')));

    built.changes.forEach(_out.writeln);
    _writeWarnings(built);
    _out.writeln('Built revision ${built.revision} in ${_folder.path}.');
  }

  Future<Map<String, Uint8List>> _tablesOf(PublishedCatalog? catalog) async {
    final tables = <String, Uint8List>{};
    for (final effect in catalog?.effects ?? const <Map<String, dynamic>>[]) {
      for (final CatalogAsset(:hash, :text, :path) in assetsOf(effect)) {
        // The texts of a shader effect are compared by hash alone.
        if (text != null) continue;
        final bytes = await _published.fetchFresh(path);
        if (bytes == null || sha256.convert(bytes).toString() != hash) {
          throw CatalogProblems.single(
            '${effect['id']}: its published color table $hash is missing or '
            'damaged on the server.',
          );
        }
        tables[hash] = bytes;
      }
    }
    return tables;
  }

  String _pubkeyOption() {
    final value = _option('pubkey');
    final pubkey = value.startsWith('npub1') ? Nip19.decode(value) : value;
    if (!pubkeyIsOnCurve(pubkey)) {
      throw const FormatException('--pubkey is not a public key.');
    }
    return pubkey.toLowerCase();
  }

  void sign() {
    final event = _readUnsigned();
    final secret = _environment['EFFECT_CATALOG_NSEC'] ?? '';
    final key = secret.startsWith('nsec1') ? Nip19.decode(secret) : secret;
    if (!keyIsValid(key)) {
      throw const FormatException(
        'Set EFFECT_CATALOG_NSEC to the private key of the account.',
      );
    }
    if (getPublicKey(key) != event.pubkey) {
      throw CatalogProblems.single(
        'EFFECT_CATALOG_NSEC is not the key of ${pubkeyForLogs(event.pubkey)}.',
      );
    }
    event.sign(key);
    _signedFile.writeAsStringSync(jsonEncode(event.toJson()));
    _out.writeln(
      'Signed revision ${_readSigned().revision} as '
      '${pubkeyForLogs(event.pubkey)}.',
    );
  }

  Event _readUnsigned() {
    if (!_unsignedFile.existsSync()) {
      throw CatalogProblems.single(
        '${_folder.path} is empty. Run build first.',
      );
    }
    return Event.fromJson(
      jsonDecode(_unsignedFile.readAsStringSync()) as Map<String, dynamic>,
    );
  }

  /// The signed catalog, whichever tool signed it.
  PublishedCatalog _readSigned() {
    final unsigned = _readUnsigned();
    if (!_signedFile.existsSync()) {
      throw CatalogProblems.single(
        '${_folder.path} is unsigned. Run sign first.',
      );
    }
    final PublishedCatalog signed;
    try {
      signed = PublishedCatalog.parse(_signedFile.readAsStringSync());
    } on EffectCatalogRejectedException catch (error) {
      throw CatalogProblems.single(
        '${_signedFile.path}: $error',
      );
    }
    if (signed.signer != unsigned.pubkey ||
        signed.content != unsigned.content) {
      throw CatalogProblems.single(
        '${_signedFile.path} is not the catalog that was built.',
      );
    }
    return signed;
  }

  Future<void> upload() async {
    final catalog = _readSigned();
    final dryRun = _args['dry-run'] == true;
    if (_target == 'production' &&
        !dryRun &&
        _args['confirm-production'] != true) {
      throw const FormatException(
        'Every app gets this. Pass --confirm-production to go on.',
      );
    }
    final bucket = dryRun ? null : _bucket();
    final live = await _published.catalog();
    if (live?.source == catalog.source) {
      _out.writeln('Revision ${catalog.revision} is published already.');
      return;
    }
    if ((live?.revision ?? 0) + 1 != catalog.revision) {
      throw CatalogProblems.single(
        'Revision ${live?.revision ?? 0} is published by now, and this is '
        '${catalog.revision}. Build again.',
      );
    }

    final assets = {
      for (final effect in catalog.effects)
        for (final asset in assetsOf(effect)) asset.path: asset,
    };
    for (final asset in assets.values) {
      await _uploadFile(asset, bucket);
    }
    if (bucket == null) {
      _out.writeln('Would publish revision ${catalog.revision}.');
      return;
    }
    await bucket.put(
      _keyOf('catalog.json'),
      utf8.encode(catalog.source),
      contentType: 'application/json',
      cacheControl: _catalogCacheControl,
    );
    final now = await _published.catalog();
    if (now?.source != catalog.source) {
      throw CatalogProblems.single(
        '${_published.baseUrl} has revision ${now?.revision ?? 0} after the '
        'upload. Is the bucket the right one?',
      );
    }
    _out.writeln(
      'Published revision ${catalog.revision}. An app asks for it when it '
      'opens the effects, at most every 6 hours.',
    );
  }

  /// Uploads [asset] unless it is there, and reads it back the way the app
  /// does.
  Future<void> _uploadFile(CatalogAsset asset, S3Bucket? bucket) async {
    final CatalogAsset(:hash, :name, :path) = asset;
    final file = File(p.join(_folder.path, path));
    if (!file.existsSync()) {
      throw CatalogProblems.single(
        '${file.path} is missing. Build again.',
      );
    }
    final bytes = file.readAsBytesSync();
    if (sha256.convert(bytes).toString() != hash) {
      throw CatalogProblems.single(
        '${file.path} was changed. Build again.',
      );
    }
    final there = await _published.fetchFresh(path);
    if (there != null) {
      if (sha256.convert(there).toString() != hash) {
        throw CatalogProblems.single(
          '$name is damaged on the server.',
        );
      }
      if (bucket == null) {
        _out.writeln('$name is there.');
        return;
      }
    } else if (bucket == null) {
      _out.writeln('Would upload $name, ${bytes.length} bytes.');
      return;
    } else {
      await bucket.put(
        _keyOf(path),
        bytes,
        contentType: asset.contentType,
        cacheControl: _fileCacheControl,
      );
    }
    try {
      final served = await asset.fetchWith(
        EffectCatalogClient(
          baseUrl: _published.baseUrl,
          httpClient: _client,
        ),
      );
      if (sha256.convert(served).toString() != hash) {
        throw CatalogProblems.single(
          'The server changes $name.',
        );
      }
    } on EffectCatalogDownloadException catch (error) {
      throw CatalogProblems.single(
        '$error after its upload. Is the bucket the right one?',
      );
    }
    _out.writeln(
      there != null
          ? '$name is there.'
          : 'Uploaded $name, ${bytes.length} bytes.',
    );
  }

  /// The key of [file] in the bucket, which the server's address maps to.
  String _keyOf(String file) =>
      '${Uri.parse(_published.baseUrl).path.substring(1)}/$file';

  S3Bucket _bucket() {
    const prefix = 'EFFECT_CATALOG_S3_';
    String setting(String name) {
      final value = _environment['$prefix$name'] ?? '';
      if (value.isEmpty) throw FormatException('Set $prefix$name.');
      return value;
    }

    final sessionToken = _environment['${prefix}SESSION_TOKEN'];
    return S3Bucket(
      endpoint: setting('ENDPOINT').replaceFirst(RegExp(r'/+$'), ''),
      name: setting('BUCKET'),
      credentials: (
        accessKeyId: setting('ACCESS_KEY_ID'),
        secretAccessKey: setting('SECRET_ACCESS_KEY'),
        sessionToken: sessionToken == null || sessionToken.isEmpty
            ? null
            : sessionToken,
      ),
      client: _client,
    );
  }
}
