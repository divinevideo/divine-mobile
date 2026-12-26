// ABOUTME: Signs a creator binding over the C2PA manifest it will sit in, by
// ABOUTME: laying that manifest out once locally before ProofSign signs it.

import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:c2pa_flutter/c2pa.dart';
import 'package:http/http.dart' as http;
import 'package:meta/meta.dart';
import 'package:nostr_sdk/nip19/pubkey_for_logs.dart';
import 'package:openvine/observability/crash_reporter.dart';
import 'package:openvine/observability/reportable_error.dart';
import 'package:openvine/services/c2pa_hard_binding.dart';
import 'package:openvine/services/c2pa_manifest_layout.dart';
import 'package:openvine/services/nostr_creator_binding_service.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:path/path.dart' as p;
import 'package:unified_logger/unified_logger.dart';

/// A creator binding signed for the manifest whose hard binding has the
/// digest [hardBindingDigest].
@immutable
class BoundCreatorBinding {
  /// Creates a [BoundCreatorBinding].
  const BoundCreatorBinding({
    required this.assertion,
    required this.hardBindingDigest,
    this.layout,
    this.source,
  });

  /// The assertion to put in place of [PendingCreatorBinding.placeholder].
  final NostrCreatorBindingAssertion assertion;

  /// See [C2paHardBinding].
  final String hardBindingDigest;

  /// The manifest the layout pass wrote, to compare a signed one with.
  final C2paManifestLayout? layout;

  /// The file being signed, as it was before the layout pass.
  final C2paSourceStamp? source;
}

/// What tells whether the file at [path] was written to between two passes.
typedef C2paSourceStamp = ({String path, int bytes, DateTime modified});

typedef _ReadManifest = ({String? digest, C2paManifestLayout? layout});

/// Gets a creator binding signed for a manifest before that manifest exists.
///
/// The hard binding a creator binding signs depends on the manifest's size,
/// and the C2PA library works it out only while signing. So the file is signed
/// twice. The first pass is a layout pass: it writes the manifest with the
/// placeholder binding, a signature of zeros and the certificates from
/// ProofSign's signing configuration, which it fetches first, and its file is
/// thrown away once the hard binding has been read out of it. The caller then
/// signs with ProofSign as it always does, with the signed binding in place of
/// the placeholder. Both manifests have the same size, because C2PA pads every
/// signature to a size that depends only on the certificate chain, so the hard
/// binding comes out the same.
///
/// That rests on the C2PA library, on the plugin's builder settings and on
/// ProofSign's certificates. If one of them changes, no new clip credits
/// anyone, so both signs of it are reported and not only logged.
class C2paCreatorBindingSigner {
  /// Creates a [C2paCreatorBindingSigner].
  ///
  /// [readReport] defaults to the c2pa plugin and exists so tests can supply
  /// reader reports. [reporter] defaults to the app-wide
  /// [detachedFailureReporter], read when each error is reported.
  C2paCreatorBindingSigner({
    required C2pa c2pa,
    http.Client? httpClient,
    C2paDetailedReportReader? readReport,
    CrashReporter? reporter,
    Duration layoutTimeout = defaultLayoutTimeout,
  }) : _c2pa = c2pa,
       _get = httpClient?.get ?? http.get,
       _readReport = readReport ?? C2paHardBinding.readDetailedReport,
       _reporter = reporter,
       _layoutTimeout = layoutTimeout;

  /// Upper bound on the layout pass, which only hashes and copies the file.
  static const defaultLayoutTimeout = Duration(seconds: 20);

  /// Upper bound on the certificate request, both attempts together.
  static const requestTimeout = Duration(seconds: 10);

  /// How long the first attempt at the request may take before it is asked
  /// again. The first connection after a quiet spell can hang on a mobile
  /// network while the next one answers at once (#10064).
  static const attemptTimeout = Duration(seconds: 3);

  static const _logName = 'C2paCreatorBindingSigner';

  /// The settings the plugin gives a builder of its own, which ProofSign's
  /// pass uses, but without validating the result: the zeros never verify.
  static final String _layoutSettings = jsonEncode({
    'version': 1,
    'builder': {
      'created_assertion_labels': [
        'c2pa.actions',
        'c2pa.actions.v2',
        'c2pa.thumbnail.claim',
        'c2pa.thumbnail.ingredient',
        'c2pa.ingredient',
        'c2pa.ingredient.v3',
      ],
    },
    'verify': {'verify_after_sign': false},
  });

  final C2pa _c2pa;
  final Future<http.Response> Function(Uri url, {Map<String, String>? headers})
  _get;
  final C2paDetailedReportReader _readReport;
  final CrashReporter? _reporter;
  final Duration _layoutTimeout;

  /// Signs [binding] for the manifest that [signer] is about to put into the
  /// file at [sourcePath].
  ///
  /// [manifestJson] gives that manifest with the binding it is handed, and
  /// [configure] adds the rest of it to a builder. Both have to do the same
  /// again for the caller's own pass, down to the length of every timestamp.
  ///
  /// Returns null when any step fails, such as an unreachable ProofSign or an
  /// account that cannot sign. The file is then signed without a binding
  /// rather than not at all.
  Future<BoundCreatorBinding?> bind(
    PendingCreatorBinding binding, {
    required String sourcePath,
    required RemoteSigner signer,
    required String Function(NostrCreatorBindingAssertion binding) manifestJson,
    Future<void> Function(ManifestBuilder builder)? configure,
  }) async {
    try {
      final source = _stamp(sourcePath);
      final (:digest, :layout) = await _layOut(
        sourcePath: sourcePath,
        certificateChain: await _fetchCertificateChain(signer),
        manifestJson: manifestJson(binding.placeholder),
        configure: configure,
      );
      if (digest == null) {
        _reportBroken(
          'Signing without a creator binding: no hard binding to sign',
          'for ${pubkeyForLogs(binding.pubkey)} in "$sourcePath"',
        );
        return null;
      }
      final assertion = await binding.sign(digest);
      if (assertion == null) {
        Log.warning(
          'Signing without a creator binding: no usable signature from '
          '${pubkeyForLogs(binding.pubkey)}',
          name: _logName,
          category: LogCategory.video,
        );
        return null;
      }
      return BoundCreatorBinding(
        assertion: assertion,
        hardBindingDigest: digest,
        layout: layout,
        source: source,
      );
    } on Object catch (error, stackTrace) {
      Log.warning(
        'Signing without a creator binding: $error',
        name: _logName,
        category: LogCategory.video,
        error: error,
        stackTrace: stackTrace,
      );
      return null;
    }
  }

  /// Reports when the manifest signed into [signedPath] is not the one [bound]
  /// was made for.
  ///
  /// It always should be. When it is not, the file is as good as one signed
  /// without a binding, but without this the credit would go missing without
  /// a trace.
  Future<void> reportIfUnbound(
    String signedPath,
    BoundCreatorBinding bound,
  ) async {
    try {
      final (:digest, :layout) = await _readManifest(signedPath);
      if (digest == bound.hardBindingDigest) return;
      _reportBroken(
        'The signed manifest is not the one its creator binding names: '
            '${_differences(bound, layout)}; '
            'signed $digest, bound to ${bound.hardBindingDigest}',
        'for ${pubkeyForLogs(bound.assertion.pubkey)} in "$signedPath"',
      );
    } on Object catch (error, stackTrace) {
      Log.warning(
        'Could not compare the signed manifest with its creator binding',
        name: _logName,
        category: LogCategory.video,
        error: error,
        stackTrace: stackTrace,
      );
    }
  }

  /// What changed between the layout pass and the file that was kept, without
  /// naming the file or quoting its manifest.
  static String _differences(
    BoundCreatorBinding bound,
    C2paManifestLayout? signed,
  ) {
    final before = bound.source;
    final after = before == null ? null : _stamp(before.path);
    final layout = bound.layout;
    return [
      if (layout == null || signed == null)
        'the two manifests could not be compared'
      else
        layout.differencesFrom(signed),
      if (before == null || after == null)
        'source file not compared'
      else if (before == after)
        'source file unchanged'
      else
        'source file changed (${before.bytes} -> ${after.bytes} bytes)',
    ].join('; ');
  }

  static C2paSourceStamp? _stamp(String path) {
    final stat = FileStat.statSync(path);
    if (stat.type == FileSystemEntityType.notFound) return null;
    return (path: path, bytes: stat.size, modified: stat.modified);
  }

  /// Logs [message] with [details], and hands [message] alone to the crash
  /// reporter: it names no account and no file.
  void _reportBroken(String message, String details) {
    Log.error(
      '$message, $details',
      name: _logName,
      category: LogCategory.video,
    );
    unawaited(
      (_reporter ?? detachedFailureReporter).recordError(
        Reportable(StateError(message), context: _logName),
        StackTrace.current,
        reason: _logName,
      ),
    );
  }

  /// Runs the layout pass and returns the digest of the hard binding it wrote,
  /// with the layout of the manifest around it.
  Future<_ReadManifest> _layOut({
    required String sourcePath,
    required String certificateChain,
    required String manifestJson,
    required Future<void> Function(ManifestBuilder builder)? configure,
  }) async {
    final directory = await Directory.systemTemp.createTemp('c2pa_layout_');
    // A timeout does not stop the native call, which may still write into the
    // directory, so the directory is deleted only once the call has settled.
    Future<void>? abandoned;
    try {
      final builder = await _createBuilder(manifestJson);
      try {
        await configure?.call(builder);
        final layoutPath = p.join(
          directory.path,
          'layout${p.extension(sourcePath)}',
        );
        final signing = builder.signFile(
          sourcePath: sourcePath,
          destPath: layoutPath,
          signer: CallbackSigner(
            // Padding hides the size of the signature as well, so this need
            // not be the algorithm ProofSign uses.
            algorithm: SigningAlgorithm.es256,
            certificateChainPem: certificateChain,
            signCallback: (_) async => Uint8List(64),
          ),
        );
        try {
          await signing.timeout(_layoutTimeout);
        } on TimeoutException {
          abandoned = signing;
          rethrow;
        }
        return await _readManifest(layoutPath);
      } finally {
        // Not awaited: dispose() waits for every queued builder call, so
        // after a timeout it would wait for the one that was given up on.
        runDetached(
          builder.dispose(),
          'dispose the C2PA layout builder',
          logName: _logName,
          category: LogCategory.video,
        );
      }
    } finally {
      if (abandoned == null) {
        _delete(directory);
      } else {
        unawaited(_deleteAfter(abandoned, directory));
      }
    }
  }

  Future<ManifestBuilder> _createBuilder(String manifestJson) async {
    final settings = await C2paSettings.create();
    try {
      await settings.updateFromString(_layoutSettings, 'json');
      return await _c2pa.createBuilderWithSettings(manifestJson, settings);
    } finally {
      await settings.dispose();
    }
  }

  Future<_ReadManifest> _readManifest(String filePath) async {
    final json = await _readReport(filePath);
    if (json == null) return (digest: null, layout: null);
    final report = jsonDecode(json) as Map<String, dynamic>;
    return (
      digest: C2paHardBinding.activeDigest(report),
      layout: _layoutOf(report, filePath),
    );
  }

  /// Null when the layout cannot be taken: it only serves a report, so it must
  /// not cost the file its credit.
  static C2paManifestLayout? _layoutOf(
    Map<String, dynamic> report,
    String filePath,
  ) {
    try {
      return C2paManifestLayout.ofReport(
        report,
        fileBytes: _stamp(filePath)?.bytes,
      );
    } on Object catch (error) {
      Log.warning(
        'Could not take the layout of a manifest',
        name: _logName,
        category: LogCategory.video,
        error: error,
      );
      return null;
    }
  }

  /// The PEM certificate chain ProofSign signs with, from the configuration
  /// [signer] will read as well.
  Future<String> _fetchCertificateChain(RemoteSigner signer) async {
    final url = Uri.parse(signer.configurationUrl);
    final headers = {
      'Accept': 'application/json',
      'Authorization': 'Bearer ${signer.bearerToken}',
    };
    http.Response response;
    try {
      response = await _get(url, headers: headers).timeout(attemptTimeout);
    } on TimeoutException {
      response = await _get(
        url,
        headers: headers,
      ).timeout(requestTimeout - attemptTimeout);
    }
    if (response.statusCode != 200) {
      throw http.ClientException(
        'Signing configuration request returned ${response.statusCode}',
      );
    }
    final configuration = jsonDecode(response.body) as Map<String, dynamic>;
    return utf8.decode(
      base64Decode(configuration['certificate_chain'] as String),
    );
  }

  static Future<void> _deleteAfter(
    Future<void> abandoned,
    Directory directory,
  ) async {
    try {
      await abandoned;
    } on Object {
      // The abandoned call failed on its own. Its files still have to go.
    }
    _delete(directory);
  }

  static void _delete(Directory directory) {
    try {
      directory.deleteSync(recursive: true);
    } on FileSystemException {
      // Best effort: the system clears its temporary directory as well.
    }
  }
}
