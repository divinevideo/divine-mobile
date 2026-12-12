// ABOUTME: NUT-06 mint info model returned by GET /v1/info.
// ABOUTME: Exposes supported NUT flags so clients can check NUT-04/05/07/10/11/12 support.

import 'package:equatable/equatable.dart';
import 'package:meta/meta.dart';

/// Mint capability metadata returned by `GET /v1/info` (NUT-06).
@immutable
class MintInfo extends Equatable {
  /// Creates a [MintInfo].
  const MintInfo({
    this.name,
    this.pubkey,
    this.version,
    this.description,
    this.nuts = const <int, dynamic>{},
  });

  /// Parses [MintInfo] from JSON.
  factory MintInfo.fromJson(Map<String, dynamic> json) {
    final parsedNuts = <int, dynamic>{};
    final rawNuts = json['nuts'];
    if (rawNuts is Map<String, dynamic>) {
      for (final entry in rawNuts.entries) {
        final nutNum = int.tryParse(entry.key);
        if (nutNum != null) {
          parsedNuts[nutNum] = entry.value;
        }
      }
    }
    final name = json['name'];
    final pubkey = json['pubkey'];
    final version = json['version'];
    final description = json['description'];
    return MintInfo(
      name: name is String ? name : null,
      pubkey: pubkey is String ? pubkey : null,
      version: version is String ? version : null,
      description: description is String ? description : null,
      nuts: Map<int, dynamic>.unmodifiable(parsedNuts),
    );
  }

  /// Human-readable mint name.
  final String? name;

  /// Optional mint Nostr/identity pubkey.
  final String? pubkey;

  /// Mint implementation version string.
  final String? version;

  /// Short mint description.
  final String? description;

  /// Raw map of NUT number -> capability payload.
  final Map<int, dynamic> nuts;

  /// Returns whether the mint advertises support for [nutNumber].
  bool supportsNut(int nutNumber) {
    final entry = nuts[nutNumber];
    if (entry == null) return false;
    if (entry is bool) return entry;
    if (entry is Map<String, dynamic>) {
      final supported = entry['supported'];
      if (supported is bool) return supported;
      final disabled = entry['disabled'];
      if (disabled is bool) return !disabled;
      return true;
    }
    return true;
  }

  @override
  List<Object?> get props => [name, pubkey, version, description, nuts];
}
