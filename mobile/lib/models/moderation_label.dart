// ABOUTME: Typed labels and metadata shared by moderation readers.

import 'dart:convert';

/// A content-warning label applied by a labeler to a target event or pubkey.
class ModerationLabel {
  const ModerationLabel({
    required this.labelerPubkey,
    required this.labelValue,
    required this.targetEventId,
    this.targetAddressableId,
    this.targetPubkey,
    this.confidence,
    this.source,
    this.isVerified = false,
  });

  /// Whether two rows describe the same warning, independent of event replay.
  bool hasSameWarningAs(ModerationLabel other) =>
      (
        labelerPubkey,
        labelValue,
        targetEventId,
        targetAddressableId,
        targetPubkey,
        confidence,
        source,
        isVerified,
      ) ==
      (
        other.labelerPubkey,
        other.labelValue,
        other.targetEventId,
        other.targetAddressableId,
        other.targetPubkey,
        other.confidence,
        other.source,
        other.isVerified,
      );

  /// Pubkey of the labeler who applied this label.
  final String labelerPubkey;

  /// The label value (e.g. "nudity", "sexual", "ai-generated").
  final String labelValue;

  /// Target event ID this label applies to, if any.
  final String? targetEventId;

  /// Target addressable id this label applies to, if any.
  final String? targetAddressableId;

  /// Target pubkey this label applies to, if any.
  final String? targetPubkey;

  /// Confidence score (0.0 to 1.0) from AI detection, if available.
  final double? confidence;

  /// Source of the detection (e.g. "hiveai", "human-moderator").
  final String? source;

  /// Whether the label has been verified by a human moderator.
  final bool isVerified;
}

/// Result of AI detection analysis for a video.
class AIDetectionResult {
  const AIDetectionResult({
    required this.score,
    this.source,
    this.isVerified = false,
  });

  /// AI generation likelihood score (0.0 to 1.0).
  final double score;

  /// Source of the detection (e.g. "hiveai", "human-moderator").
  final String? source;

  /// Whether the result has been verified by a human moderator.
  final bool isVerified;
}

/// Parsed metadata from the 4th element of an `l` tag.
class ModerationLabelMetadata {
  const ModerationLabelMetadata({
    this.confidence,
    this.source,
    this.isVerified = false,
    this.isRejected = false,
  });

  /// Parses optional NIP-32 metadata, ignoring malformed metadata as before.
  static ModerationLabelMetadata? tryParse(String json) {
    try {
      final data = jsonDecode(json) as Map<String, dynamic>;
      return ModerationLabelMetadata(
        confidence: (data['confidence'] as num?)?.toDouble(),
        source: data['source'] as String?,
        isVerified: data['verified'] as bool? ?? false,
        isRejected: data['rejected'] == true,
      );
    } catch (_) {
      return null;
    }
  }

  final double? confidence;
  final String? source;
  final bool isVerified;

  /// Whether a moderator decided the category does not apply.
  final bool isRejected;
}

class PendingModerationLabel {
  const PendingModerationLabel({
    required this.value,
    required this.namespace,
    required this.metadata,
  });

  final String value;
  final String? namespace;
  final ModerationLabelMetadata? metadata;

  static String? normalizeNamespace(String value) {
    final normalized = value.trim().toLowerCase();
    return normalized.isEmpty ? null : normalized;
  }

  bool isContentWarning(Set<String> namespaces) {
    const warning = 'content-warning';
    if (namespace == warning) return true;
    // An unmarked label is only unambiguous with one warning namespace.
    return namespace == null &&
        namespaces.length == 1 &&
        namespaces.single == warning;
  }

  /// Whether this clears a category (`not-nudity`) instead of warning about it.
  ///
  /// The value alone is not enough: `not-safe-for-work` is a real warning.
  bool get isRejection =>
      (metadata?.isRejected ?? false) &&
      value.trim().toLowerCase().startsWith('not-');

  ModerationLabel toModerationLabel({
    required String labelerPubkey,
    String? targetEventId,
    String? targetAddressableId,
    String? targetPubkey,
  }) => ModerationLabel(
    labelerPubkey: labelerPubkey,
    labelValue: value,
    targetEventId: targetEventId,
    targetAddressableId: targetAddressableId,
    targetPubkey: targetPubkey,
    confidence: metadata?.confidence,
    source: metadata?.source,
    isVerified: metadata?.isVerified ?? false,
  );
}
