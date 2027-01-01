import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:cache_sync/cache_sync.dart';
import 'package:crypto/crypto.dart';
import 'package:effect_catalog_repository/src/catalog_file.dart';
import 'package:effect_catalog_repository/src/effect_catalog.dart';
import 'package:effect_catalog_repository/src/effect_catalog_client.dart';
import 'package:effect_catalog_repository/src/effect_catalog_exceptions.dart';
import 'package:meta/meta.dart';
import 'package:path/path.dart' as p;

/// The catalog as it was published, and what it says.
typedef _SignedCatalog = ({String source, EffectCatalog catalog});

/// The effect catalog and the files of its looks and shader effects, kept on
/// the device.
///
/// Both are the same for every account, so neither goes when the account
/// changes.
class EffectCatalogRepository {
  /// Creates a repository that accepts catalogs signed with one of
  /// [trustedKeys], public keys in hex, and keeps the files in the folder
  /// [tablesDirectory] resolves to. [platform] is the name of the one the app
  /// runs on, which the catalog can switch shader effects off for.
  EffectCatalogRepository({
    required EffectCatalogClient client,
    required Set<String> trustedKeys,
    required Future<Directory> Function() tablesDirectory,
    required String platform,
  }) : _client = client,
       _trustedKeys = trustedKeys,
       _tablesDirectory = tablesDirectory,
       _platform = platform;

  /// The key the catalog is cached under.
  @visibleForTesting
  static const cacheKey = 'effect_catalog:v1';

  /// How long a catalog counts as current, so the app asks for a new one at
  /// most this often.
  static const refreshInterval = Duration(hours: 6);

  final EffectCatalogClient _client;
  final Set<String> _trustedKeys;
  final Future<Directory> Function() _tablesDirectory;
  final String _platform;

  /// The downloads under way, by the name of the file.
  final _pendingFiles = <String, Future<String>>{};
  Future<_SignedCatalog>? _pendingCatalog;

  /// The catalog checked last, so the same one is not checked again: every
  /// check verifies a signature.
  _SignedCatalog? _checked;

  /// The newest catalog read since the app started. A block in it holds even
  /// when it could not be stored.
  EffectCatalog? _newest;

  final _newCatalogs = StreamController<EffectCatalog>.broadcast();

  /// Every new catalog that was accepted, whoever asked for it.
  Stream<EffectCatalog> get newCatalogs => _newCatalogs.stream;

  /// The newest catalog read since the app started, or `null` while there is
  /// none.
  EffectCatalog? get newestCatalog => _newest;

  /// Whether this build trusts any key. Where it does not, there is no
  /// catalog and nothing is downloaded, not even a table a draft names.
  bool get isEnabled => _trustedKeys.isNotEmpty;

  /// The newest catalog on the device or read since the app started, however
  /// old, or `null` when there is none. Never uses the network.
  Future<EffectCatalog?> storedCatalog() async {
    if (!isEnabled) return null;
    // Reading one makes it the newest, unless a newer one was read before.
    await _readCachedCatalog();
    await _readDurableCatalog();
    return _newest;
  }

  /// The newest catalog there is within [patience]: a new one, if the one on
  /// the device is older than [refreshInterval], and otherwise that one, or
  /// `null` when there is none.
  ///
  /// For an export, which must not draw an effect that was blocked meanwhile,
  /// but has to go on without a network as well. A new catalog that takes
  /// longer is kept once it is here.
  Future<EffectCatalog?> currentCatalog({
    Duration patience = const Duration(seconds: 3),
  }) async {
    try {
      await watchCatalog().drain<void>().timeout(patience);
    } on Exception {
      // Not here in time, not downloaded or not accepted: the one on the
      // device counts, and opening the effects picker logs why.
    }
    return storedCatalog();
  }

  /// The catalog on the device, if there is one, and then a new one, if that
  /// is older than [refreshInterval].
  ///
  /// The stream ends with an [EffectCatalogDownloadException] when a new one
  /// cannot be downloaded and with an [EffectCatalogRejectedException] when it
  /// is not accepted. The one on the device stays either way.
  Stream<EffectCatalog> watchCatalog() {
    if (!isEnabled) return const Stream.empty();
    return CacheSync.watchOne<_SignedCatalog>(
      key: cacheKey,
      ttl: refreshInterval,
      policy: CacheFetchPolicy.cacheFirst,
      fetch: _fetchCatalog,
      fromJson: _check,
      toJson: (signed) => signed.source,
    ).map((result) => result.data.catalog);
  }

  Future<_SignedCatalog> _fetchCatalog() {
    final pending = _pendingCatalog;
    if (pending != null) return pending;
    final operation = _doFetchCatalog();
    _pendingCatalog = operation;
    return operation.whenComplete(() {
      if (identical(_pendingCatalog, operation)) _pendingCatalog = null;
    });
  }

  Future<_SignedCatalog> _doFetchCatalog() async {
    final fetched = _check(await _client.fetchCatalog());
    final stored = await storedCatalog();
    if (stored != null && fetched.catalog.revision < stored.revision) {
      throw const EffectCatalogRejectedException(.olderRevision);
    }
    await _writeDurableCatalog(fetched.source);
    _newCatalogs.add(fetched.catalog);
    return fetched;
  }

  Future<void> _readCachedCatalog() async {
    try {
      await CacheSync.readEntry<_SignedCatalog>(
        key: cacheKey,
        fromJson: _check,
      );
    } on Object {
      // A cache that cannot be opened must not cost the catalog in the file,
      // nor an export its looks.
    }
  }

  Future<void> _readDurableCatalog() async {
    try {
      final file = await _catalogFile();
      if (!file.existsSync()) return;
      // Damaged bytes become a catalog that is rejected and deleted, instead
      // of a file that fails to read every time.
      final source = utf8.decode(
        await file.readAsBytes(),
        allowMalformed: true,
      );
      try {
        _check(source);
      } on EffectCatalogRejectedException {
        await file.delete();
      }
    } on FileSystemException {
      // As for the cache: an export goes on without it.
    }
  }

  Future<void> _writeDurableCatalog(String source) async {
    try {
      final file = await _catalogFile();
      await file.parent.create(recursive: true);
      // Renamed into place, so nothing ever reads a half written catalog.
      final part = File('${file.path}.part');
      await part.writeAsString(source, flush: true);
      await part.rename(file.path);
    } on FileSystemException {
      // Best-effort: a full disk or unwritable folder must not discard a
      // valid catalog the session just accepted.
    }
  }

  Future<File> _catalogFile() => _fileNamed('catalog.json');

  _SignedCatalog _check(String source) {
    final checked = _checked;
    if (checked != null && checked.source == source) return checked;
    final catalog = EffectCatalog.fromSignedEvent(
      source,
      trustedKeys: _trustedKeys,
      platform: _platform,
    );
    final newest = _newest;
    if (newest == null || catalog.revision >= newest.revision) {
      _newest = catalog;
    }
    return _checked = (source: source, catalog: catalog);
  }

  /// The path of the color table with the hash [tableHash], or `null` when it
  /// is not on the device.
  Future<String?> storedTable(String tableHash) =>
      _stored(tableHash, _tableName(tableHash));

  /// The path of the color table with the hash [tableHash], downloaded unless
  /// it is already on the device. Calls for the same one share the download.
  ///
  /// Throws an [EffectCatalogDownloadException] when it cannot be downloaded,
  /// a [LookTableRejectedException] when what comes back is another file or no
  /// table, and a [FileSystemException] when it cannot be written.
  Future<String> keepTable(String tableHash) => _keep(
    tableHash,
    name: _tableName(tableHash),
    fetch: () => _client.fetchTable(tableHash),
    accepts: _isTable,
    rejection: LookTableRejectedException(tableHash),
  );

  /// The path of the [file] with the hash [hash], or `null` when it is not on
  /// the device.
  Future<String?> storedFile(CatalogFile file, String hash) =>
      _stored(hash, file.nameOf(hash));

  /// The path of the [file] with the hash [hash], downloaded unless it is
  /// already on the device. Calls for the same one share the download.
  ///
  /// Throws an [EffectCatalogDownloadException] when it cannot be downloaded,
  /// a [CatalogFileRejectedException] when what comes back is another file,
  /// and a [FileSystemException] when it cannot be written.
  Future<String> keepFile(CatalogFile file, String hash) => _keep(
    hash,
    name: file.nameOf(hash),
    fetch: () => _client.fetchFile(file, hash),
    accepts: CatalogFile.accepts,
    rejection: CatalogFileRejectedException(hash),
  );

  static String _tableName(String tableHash) => '$tableHash.png';

  Future<String?> _stored(String hash, String name) async {
    if (!isEnabled || !isCatalogFileHash(hash)) return null;
    final file = await _fileNamed(name);
    return file.existsSync() ? file.path : null;
  }

  Future<String> _keep(
    String hash, {
    required String name,
    required Future<Uint8List> Function() fetch,
    required bool Function(Uint8List bytes) accepts,
    required Exception rejection,
  }) {
    final pending = _pendingFiles[name];
    if (pending != null) return pending;
    final operation = _download(
      hash,
      name: name,
      fetch: fetch,
      accepts: accepts,
      rejection: rejection,
    );
    _pendingFiles[name] = operation;
    return operation.whenComplete(() {
      _pendingFiles.removeWhere((pendingName, _) => pendingName == name);
    });
  }

  Future<String> _download(
    String hash, {
    required String name,
    required Future<Uint8List> Function() fetch,
    required bool Function(Uint8List bytes) accepts,
    required Exception rejection,
  }) async {
    if (!isCatalogFileHash(hash)) throw rejection;
    final stored = await _stored(hash, name);
    if (stored != null) return stored;
    if (!isEnabled) {
      throw const EffectCatalogDownloadException('no trusted key');
    }

    final bytes = await fetch();
    if (sha256.convert(bytes).toString() != hash || !accepts(bytes)) {
      throw rejection;
    }
    final file = await _fileNamed(name);
    await file.parent.create(recursive: true);
    // Renamed into place, so nothing ever reads a half written file.
    final part = File('${file.path}.part');
    await part.writeAsBytes(bytes, flush: true);
    return (await part.rename(file.path)).path;
  }

  Future<File> _fileNamed(String name) async =>
      File(p.join((await _tablesDirectory()).path, name));
}

const _pngSignature = [0x89, 0x50, 0x4e, 0x47, 0x0d, 0x0a, 0x1a, 0x0a];

/// Whether [bytes] are a PNG in the size of a color table: 33 slices of 33×33
/// pixels side by side. The renderers read nothing else.
bool _isTable(Uint8List bytes) {
  if (bytes.length < 24) return false;
  for (final (index, byte) in _pngSignature.indexed) {
    if (bytes[index] != byte) return false;
  }
  // The header chunk comes first: its length, its name, the width, the height.
  final header = ByteData.sublistView(bytes);
  return header.getUint32(16) == 1089 && header.getUint32(20) == 33;
}
