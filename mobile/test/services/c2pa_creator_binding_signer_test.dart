import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:c2pa_flutter/c2pa.dart';
import 'package:c2pa_flutter/c2pa_platform_interface.dart';
import 'package:fake_async/fake_async.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/observability/crash_reporter.dart';
import 'package:openvine/services/c2pa_creator_binding_signer.dart';
import 'package:openvine/services/c2pa_hard_binding.dart';
import 'package:openvine/services/nostr_creator_binding_service.dart';
import 'package:unified_logger/unified_logger.dart';

import '../helpers/test_pubkeys.dart';

class _MockManifestBuilder extends Mock implements ManifestBuilder {}

class _MockC2pa extends Mock implements C2pa {}

class _FakeSettings extends Fake implements C2paSettings {}

class _RecordingCrashReporter extends SilentCrashReporter {
  final errors = <Object>[];

  @override
  Future<void> recordError(
    Object error,
    StackTrace? stack, {
    String? reason,
  }) async => errors.add(error);
}

/// Stands in for the native settings the layout builder is created with.
class _SettingsPlatform extends C2paPlatform {
  final loaded = <Map<String, dynamic>>[];
  int disposed = 0;

  @override
  Future<int> createSettings() async => 1;

  @override
  Future<void> settingsUpdateFromString(
    int handle,
    String settings,
    String format,
  ) async => loaded.add(jsonDecode(settings) as Map<String, dynamic>);

  @override
  Future<void> settingsDispose(int handle) async => disposed++;
}

const _chain = '-----BEGIN CERTIFICATE-----\nAAAA\n-----END CERTIFICATE-----\n';

const _signer = RemoteSigner(
  configurationUrl: 'https://sign.example/api/v1/c2pa/configuration?platform=x',
  bearerToken: 'token',
);

const _pubkey =
    '385c3a6ec0b9d57a4330dbd6284989be5bd00e41c535f9ca39b6ae7c521b81cd';

NostrCreatorBindingAssertion _assertion(
  String signature, {
  String pubkey = _pubkey,
}) => NostrCreatorBindingAssertion(
  assertionLabel: NostrCreatorBindingService.assertionLabel,
  payloadJson: '{"signature":"$signature"}',
  signature: signature,
  pubkey: pubkey,
);

Map<String, dynamic> _reportWith(String hash, {String? when}) => {
  'active_manifest': 'urn:c2pa:layout',
  'manifests': {
    'urn:c2pa:layout': {
      'assertion_store': {
        'c2pa.hash.bmff.v3': {'alg': 'sha256', 'hash': hash},
        if (when != null) 'c2pa.actions.v2': {'when': when},
      },
    },
  },
};

http.Response _configuration() => http.Response(
  jsonEncode({
    'algorithm': 'es256',
    'timestamp_url': 'https://tsa.example',
    'signing_url': 'https://sign.example/sign',
    'certificate_chain': base64Encode(utf8.encode(_chain)),
  }),
  200,
);

void main() {
  setUpAll(() {
    registerFallbackValue(_FakeSettings());
    registerFallbackValue(_signer);
  });

  group(C2paCreatorBindingSigner, () {
    late _MockC2pa c2pa;
    late _MockManifestBuilder builder;
    late _SettingsPlatform platform;
    late C2paPlatform previousPlatform;
    late _RecordingCrashReporter reporter;
    late List<http.Request> requests;
    late List<String> signedDigests;
    late List<String> events;

    /// Where the layout pass wrote its file.
    String? layoutPath;

    final layoutDigest = C2paHardBinding.activeDigest(_reportWith('layout'))!;
    final placeholder = _assertion('0');
    final signed = _assertion('1');

    void stubSignFile(Future<BuilderFileSignResult> Function() result) {
      when(
        () => builder.signFile(
          sourcePath: any(named: 'sourcePath'),
          destPath: any(named: 'destPath'),
          signer: any(named: 'signer'),
        ),
      ).thenAnswer((invocation) {
        events.add('sign');
        layoutPath = invocation.namedArguments[#destPath] as String;
        File(layoutPath!).writeAsStringSync('layout');
        return result();
      });
    }

    setUp(() {
      previousPlatform = C2paPlatform.instance;
      platform = _SettingsPlatform();
      C2paPlatform.instance = platform;
      c2pa = _MockC2pa();
      builder = _MockManifestBuilder();
      reporter = _RecordingCrashReporter();
      requests = [];
      signedDigests = [];
      events = [];
      layoutPath = null;
      when(() => c2pa.createBuilderWithSettings(any(), any()))
          .thenAnswer((_) async => builder);
      when(builder.dispose).thenAnswer((_) async {});
      stubSignFile(() async => const BuilderFileSignResult(manifestSize: 1));
    });

    tearDown(() {
      C2paPlatform.instance = previousPlatform;
    });

    PendingCreatorBinding pending({NostrCreatorBindingAssertion? result}) =>
        PendingCreatorBinding(
          placeholder: placeholder,
          sign: (digest) async {
            signedDigests.add(digest);
            return result;
          },
        );

    C2paCreatorBindingSigner buildSigner({
      Future<http.Response> Function(http.Request request)? respond,
      C2paDetailedReportReader? readReport,
      Duration layoutTimeout = C2paCreatorBindingSigner.defaultLayoutTimeout,
    }) => C2paCreatorBindingSigner(
      c2pa: c2pa,
      httpClient: MockClient((request) async {
        requests.add(request);
        return respond?.call(request) ?? _configuration();
      }),
      readReport: readReport ?? (_) async => jsonEncode(_reportWith('layout')),
      reporter: reporter,
      layoutTimeout: layoutTimeout,
    );

    Future<BoundCreatorBinding?> bind(
      C2paCreatorBindingSigner signer,
      PendingCreatorBinding binding, {
      String sourcePath = '/clips/take.mp4',
    }) => signer.bind(
      binding,
      sourcePath: sourcePath,
      signer: _signer,
      manifestJson: (binding) => 'manifest with ${binding.signature}',
      configure: (_) async => events.add('configure'),
    );

    group('bind', () {
      test('signs the hard binding of a manifest laid out with the '
          'placeholder', () async {
        String? readPath;

        final bound = await bind(
          buildSigner(
            readReport: (path) async {
              readPath = path;
              return jsonEncode(_reportWith('layout'));
            },
          ),
          pending(result: signed),
        );

        expect(bound?.assertion, same(signed));
        expect(bound?.hardBindingDigest, equals(layoutDigest));
        expect(signedDigests, equals([layoutDigest]));
        expect(readPath, equals(layoutPath));
        expect(events, equals(['configure', 'sign']));
        verify(
          () => c2pa.createBuilderWithSettings('manifest with 0', any()),
        ).called(1);
      });

      // The size C2PA reserves for the signature follows from the length of
      // the chain, so any other chain would shift the hard binding.
      test("lays the manifest out with ProofSign's certificates and no real "
          'signature', () async {
        await bind(buildSigner(), pending(result: signed));

        final request = requests.single;
        expect(request.url.toString(), equals(_signer.configurationUrl));
        expect(request.headers['Authorization'], equals('Bearer token'));
        final signer =
            verify(
                  () => builder.signFile(
                    sourcePath: '/clips/take.mp4',
                    destPath: any(named: 'destPath'),
                    signer: captureAny(named: 'signer'),
                  ),
                ).captured.single
                as CallbackSigner;
        expect(signer.certificateChainPem, equals(_chain));
        expect(signer.tsaUrl, isNull);
        expect(await signer.signCallback(utf8.encode('claim')), hasLength(64));
      });

      test(
        'does not validate the layout, whose signature is not one',
        () async {
          await bind(buildSigner(), pending(result: signed));

          expect(
            platform.loaded.single['verify'],
            equals({'verify_after_sign': false}),
          );
          expect(platform.disposed, equals(1));
        },
      );

      // ProofSign's pass gets these from the plugin. An assertion listed as
      // gathered instead of created changes the size of the claim.
      test('lists the same assertions as created as the plugin does', () async {
        await bind(buildSigner(), pending(result: signed));

        expect(
          platform.loaded.single['builder'],
          equals({
            'created_assertion_labels': [
              'c2pa.actions',
              'c2pa.actions.v2',
              'c2pa.thumbnail.claim',
              'c2pa.thumbnail.ingredient',
              'c2pa.ingredient',
              'c2pa.ingredient.v3',
            ],
          }),
        );
      });

      test('deletes the layout', () async {
        await bind(buildSigner(), pending(result: signed));

        expect(layoutPath, isNotNull);
        expect(File(layoutPath!).parent.existsSync(), isFalse);
      });

      test('gives null and logs the account when it does not sign', () async {
        final pubkey = testPubkeyFromSeed(9981);
        final bound = await bind(
          buildSigner(),
          PendingCreatorBinding(
            placeholder: _assertion('0', pubkey: pubkey),
            sign: (digest) async {
              signedDigests.add(digest);
              return null;
            },
          ),
        );

        expect(signedDigests, hasLength(1));
        expect(bound, isNull);
        final log = LogCaptureService().getRecentLogs().singleWhere(
          (log) => log.message.contains(pubkey),
        );
        expect(log.level, equals(LogLevel.warning));
        expect(reporter.errors, isEmpty);
      });

      test('gives null when ProofSign refuses the request', () async {
        final bound = await bind(
          buildSigner(respond: (_) async => http.Response('', 401)),
          pending(result: signed),
        );

        expect(bound, isNull);
        expect(events, isEmpty);
      });

      test('gives null and deletes the layout when it fails', () async {
        stubSignFile(() async => throw const C2paSdkException('no space'));

        final bound = await bind(buildSigner(), pending(result: signed));

        expect(bound, isNull);
        expect(signedDigests, isEmpty);
        expect(layoutPath, isNotNull);
        expect(File(layoutPath!).parent.existsSync(), isFalse);
      });

      test('gives null and reports a layout without a hard binding', () async {
        final bound = await bind(
          buildSigner(readReport: (_) async => '{"manifests":{}}'),
          pending(result: signed),
        );

        expect(bound, isNull);
        expect(signedDigests, isEmpty);
        expect(
          '${reporter.errors.single}',
          allOf(
            contains('no hard binding to sign'),
            isNot(contains(_pubkey)),
            isNot(contains('/clips/')),
          ),
        );
      });

      test('gives up on a layout that hangs and deletes it once it is '
          'done', () async {
        final native = Completer<BuilderFileSignResult>();
        stubSignFile(() => native.future);

        final bound = await bind(
          buildSigner(layoutTimeout: Duration.zero),
          pending(result: signed),
        );

        expect(bound, isNull);
        final directory = File(layoutPath!).parent;
        expect(directory.existsSync(), isTrue);

        native.complete(const BuilderFileSignResult(manifestSize: 1));
        await pumpEventQueue();
        expect(directory.existsSync(), isFalse);
      });

      test('asks ProofSign again when the first request hangs', () {
        fakeAsync((async) {
          unawaited(
            bind(
              buildSigner(
                respond: (_) => requests.length == 1
                    ? Completer<http.Response>().future
                    : Future.value(http.Response('', 500)),
              ),
              pending(result: signed),
            ),
          );

          async.elapse(C2paCreatorBindingSigner.attemptTimeout);

          expect(requests, hasLength(2));
        });
      });
    });

    group('reportIfUnbound', () {
      final bound = BoundCreatorBinding(
        assertion: signed,
        hardBindingDigest: layoutDigest,
      );

      /// Logs naming the digest of the manifest whose hash is [hash], which
      /// no other test uses.
      Iterable<LogEntry> logsNaming(String hash) {
        final digest = C2paHardBinding.activeDigest(_reportWith(hash))!;
        return LogCaptureService().getRecentLogs().where(
          (log) => log.message.contains(digest),
        );
      }

      test('reports a signed manifest with another hard binding', () async {
        await buildSigner(
          readReport: (_) async => jsonEncode(_reportWith('unbound')),
        ).reportIfUnbound('/clips/signed.mp4', bound);

        final log = logsNaming('unbound').single;
        expect(log.level, equals(LogLevel.error));
        expect(
          log.message,
          allOf(
            contains(layoutDigest),
            contains(_pubkey),
            contains('/clips/signed.mp4'),
          ),
        );
        // The crash reporter learns neither the account nor the file.
        expect(
          '${reporter.errors.single}',
          allOf(
            contains(layoutDigest),
            isNot(contains(_pubkey)),
            isNot(contains('/clips/')),
          ),
        );
      });

      group('says what changed since the layout pass', () {
        late Directory directory;
        late File source;

        setUp(() {
          directory = Directory.systemTemp.createTempSync('c2pa_mismatch_');
          source = File('${directory.path}/take.mp4')
            ..writeAsStringSync('footage');
        });

        tearDown(() => directory.deleteSync(recursive: true));

        /// Binds a layout holding [layoutWhen], then reports a signed file
        /// that holds [signedWhen] instead.
        Future<String> report({
          required String layoutWhen,
          required String signedWhen,
          void Function()? betweenPasses,
        }) async {
          final signedFile = File('${directory.path}/signed.mp4')
            ..writeAsStringSync('layout and more');
          final signer = buildSigner(
            readReport: (path) async => jsonEncode(
              path == signedFile.path
                  ? _reportWith('changed', when: signedWhen)
                  : _reportWith('layout', when: layoutWhen),
            ),
          );
          final made = await bind(
            signer,
            pending(result: signed),
            sourcePath: source.path,
          );
          betweenPasses?.call();
          await signer.reportIfUnbound(signedFile.path, made!);
          return '${reporter.errors.single}';
        }

        test('names the part whose size moved, and quotes none of '
            'it', () async {
          final message = await report(
            layoutWhen: '2026-12-25T21:45:01.123Z',
            signedWhen: '2026-12-25T21:45:01.123456Z',
          );

          expect(
            message,
            allOf(
              contains('assertion_store/c2pa.actions.v2/when 24 -> 27'),
              contains('hard binding differs in c2pa.hash.bmff.v3/hash'),
              contains('file size 6 -> 15'),
              contains('source file unchanged'),
            ),
          );
          expect(
            message,
            allOf(
              isNot(contains('2026-12-25')),
              isNot(contains(directory.path)),
              isNot(contains(_pubkey)),
            ),
          );
        });

        test('says so when the source file was written to', () async {
          final message = await report(
            layoutWhen: 'same',
            signedWhen: 'same',
            betweenPasses: () => source.writeAsStringSync('other footage'),
          );

          expect(message, contains('source file changed (7 -> 13 bytes)'));
        });
      });

      test('still reports when there is no layout to compare', () async {
        await buildSigner(
          readReport: (_) async => jsonEncode(_reportWith('uncompared')),
        ).reportIfUnbound('/clips/signed.mp4', bound);

        expect(
          '${reporter.errors.single}',
          allOf(
            contains('the two manifests could not be compared'),
            contains('source file not compared'),
          ),
        );
      });

      test('logs nothing for the manifest it was made for', () async {
        const hash = 'bound';
        await buildSigner(
          readReport: (_) async => jsonEncode(_reportWith(hash)),
        ).reportIfUnbound(
          '/clips/signed.mp4',
          BoundCreatorBinding(
            assertion: signed,
            hardBindingDigest: C2paHardBinding.activeDigest(
              _reportWith(hash),
            )!,
          ),
        );

        expect(logsNaming(hash), isEmpty);
        expect(reporter.errors, isEmpty);
      });
    });
  });
}
