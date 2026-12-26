// ABOUTME: Records how large each part of a C2PA manifest is, so two signing
// ABOUTME: passes that should have matched can be compared after the fact.

import 'dart:convert';

import 'package:meta/meta.dart';

/// The shape of a file's active C2PA manifest: how large its parts are, but
/// nothing they say.
///
/// A creator binding holds only while the layout pass and ProofSign's pass
/// write manifests of the same size (see `C2paCreatorBindingSigner`). When
/// they do not, [differencesFrom] names the parts that moved. It is safe to
/// hand to the crash reporter: it gives field names and sizes, and no value
/// out of the manifest.
@immutable
class C2paManifestLayout {
  const C2paManifestLayout._({
    required this.fileBytes,
    required int manifestCount,
    required Map<String, int> sizes,
    required Map<String, String> hardBinding,
  }) : _manifestCount = manifestCount,
       _sizes = sizes,
       _hardBinding = hardBinding;

  /// The layout of the active manifest in the detailed [report] on a file of
  /// [fileBytes] bytes, or null when the report has no active manifest.
  static C2paManifestLayout? ofReport(
    Map<String, dynamic> report, {
    required int? fileBytes,
  }) {
    final manifests = report['manifests'];
    if (manifests is! Map<String, dynamic>) return null;
    final active = manifests[report['active_manifest']];
    if (active is! Map<String, dynamic>) return null;

    final sizes = <String, int>{};
    void measure(String path, Object? value, int depth) {
      if (value is Map<String, dynamic> && depth < _maxDepth) {
        for (final MapEntry(:key, value: child) in value.entries) {
          measure(path.isEmpty ? key : '$path/$key', child, depth + 1);
        }
      } else {
        sizes[path] = _sizeOf(value);
      }
    }

    measure('', active, 0);

    final assertions = active['assertion_store'];
    return C2paManifestLayout._(
      fileBytes: fileBytes,
      manifestCount: manifests.length,
      sizes: sizes,
      hardBinding: {
        if (assertions is Map<String, dynamic>)
          for (final MapEntry(key: label, value: assertion)
              in assertions.entries)
            if (label.startsWith(_hardBindingPrefix) &&
                assertion is Map<String, dynamic>)
              for (final MapEntry(:key, :value) in assertion.entries)
                '$label/$key': jsonEncode(value),
      },
    );
  }

  static const _hardBindingPrefix = 'c2pa.hash.';

  /// Section, assertion and field, such as
  /// `assertion_store/c2pa.actions.v2/actions`.
  static const _maxDepth = 3;

  /// How many parts [differencesFrom] names, so a manifest that differs
  /// throughout still fits in a crash report.
  static const maxNamedParts = 8;

  /// The size of the whole file, or null when it could not be read. Both
  /// passes copy the same footage, so a difference is the manifest's own.
  final int? fileBytes;

  final int _manifestCount;
  final Map<String, int> _sizes;
  final Map<String, String> _hardBinding;

  /// Says how [signed], the file that was kept, differs from this layout.
  ///
  /// The `signature` section always differs: a layout pass has no timestamp
  /// and signs with zeros. A reader does not give the size C2PA padded the
  /// signature to, so a change there shows only as another file size.
  String differencesFrom(C2paManifestLayout signed) {
    final bindingFields = [
      for (final field in {..._hardBinding.keys, ...signed._hardBinding.keys})
        if (_hardBinding[field] != signed._hardBinding[field]) field,
    ];
    final parts = [
      for (final path in {..._sizes.keys, ...signed._sizes.keys})
        if (_sizes[path] != signed._sizes[path])
          '$path ${_change(_sizes[path], signed._sizes[path])}',
    ];
    final unnamed = parts.length - maxNamedParts;
    final more = unnamed > 0 ? ' and $unnamed more' : '';
    return [
      if (fileBytes != null && fileBytes == signed.fileBytes)
        'same file size'
      else
        'file size ${_change(fileBytes, signed.fileBytes)}',
      if (_manifestCount != signed._manifestCount)
        'manifests ${_change(_manifestCount, signed._manifestCount)}',
      'hard binding differs in ${_listed(bindingFields)}',
      'sizes differ in ${_listed(parts.take(maxNamedParts))}$more',
    ].join('; ');
  }

  static String _listed(Iterable<String> items) =>
      items.isEmpty ? 'nothing' : items.join(', ');

  static String _change(int? layout, int? signed) =>
      '${layout ?? 'none'} -> ${signed ?? 'none'}';

  static int _sizeOf(Object? value) => switch (value) {
    null => 0,
    final String text => text.length,
    final List<dynamic> list => list.fold(
      list.length,
      (size, item) => size + _sizeOf(item),
    ),
    final Map<String, dynamic> map => map.entries.fold(
      0,
      (size, entry) => size + entry.key.length + _sizeOf(entry.value),
    ),
    _ => '$value'.length,
  };
}
