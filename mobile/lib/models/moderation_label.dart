// ABOUTME: Typed labels and metadata shared by moderation readers.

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
  });

  final double? confidence;
  final String? source;
  final bool isVerified;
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
