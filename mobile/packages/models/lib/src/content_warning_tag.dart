/// The label a reason-less content warning records: Divine's catch-all
/// Sensitive Content label.
const genericContentWarningLabel = 'content-warning';

/// The label a NIP-36 `["content-warning", <reason>]` tag records.
///
/// NIP-36 makes the reason optional, so a missing or blank reason still asks
/// for a warning and records [genericContentWarningLabel].
String contentWarningTagLabel(String reason) =>
    reason.trim().isEmpty ? genericContentWarningLabel : reason;
