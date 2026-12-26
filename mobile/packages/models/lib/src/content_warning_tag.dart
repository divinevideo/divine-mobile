/// The label a reason-less content warning records: Divine's catch-all
/// Sensitive Content label.
const genericContentWarningLabel = 'content-warning';

/// Returns the creator warning declared by a NIP-36 or NIP-32 tag.
String? creatorContentWarningForTag(List<String> tag) => switch (tag) {
  ['content-warning', final reason, ...] =>
    reason.trim().isEmpty ? genericContentWarningLabel : reason,
  ['content-warning'] => genericContentWarningLabel,
  ['l', final label, 'content-warning', ...] when label.trim().isNotEmpty =>
    label,
  _ => null,
};
