// ABOUTME: Resolves discovery preview warnings without changing feed policy.
// ABOUTME: Server and personal trusted labels both honor Show/Warn/Hide.
import 'package:openvine/models/content_label.dart';
import 'package:openvine/models/find_people_preview_decision.dart';
import 'package:openvine/services/content_filter_service.dart';

FindPeoplePreviewDecision evaluateFindPeoplePreviewLabels({
  required Iterable<String> creatorLabels,
  required Iterable<String> trustedLabels,
  required Iterable<String> moderationLabels,
  required ContentFilterService filters,
  required bool isOwner,
}) {
  var preference = ContentFilterPreference.show;
  final warnings = <String>{};
  final rawWarnings = <String>{};
  void consider(String value, {required bool creator}) {
    final normalized = value.trim().toLowerCase();
    final adultMarker = normalized.startsWith('#')
        ? normalized.substring(1)
        : normalized;
    final known = ContentLabel.fromValue(
      adultMarker == 'adult' || adultMarker == 'nsfw' ? 'nudity' : value,
    );
    final label = known ?? ContentLabel.other;
    var next = creator
        ? filters.getCreatorSelfLabelPreference(label, isOwner: isOwner)
        : filters.getPreference(label);
    // A new warning category is not proof that the viewer opted into it.
    if ((known == null || known == ContentLabel.other) &&
        next == ContentFilterPreference.show) {
      next = ContentFilterPreference.warn;
    }
    // A generic age restriction does not identify an adult category. Honor
    // every adult playback restriction before allowing an explicit reveal.
    if (normalized == 'age-restricted' &&
        filters.adultPlaybackPreference == ContentFilterPreference.hide) {
      next = ContentFilterPreference.hide;
    }
    if (next == ContentFilterPreference.hide) {
      preference = ContentFilterPreference.hide;
    } else if (next == ContentFilterPreference.warn) {
      if (preference != ContentFilterPreference.hide) {
        preference = ContentFilterPreference.warn;
      }
      warnings.add(label.value);
      rawWarnings.add(normalized);
    }
  }

  for (final label in creatorLabels) {
    consider(label, creator: true);
  }
  for (final label in [...trustedLabels, ...moderationLabels]) {
    consider(label, creator: false);
  }
  return (
    preference: preference,
    warnLabels: List.unmodifiable(warnings),
    rawWarnLabels: List.unmodifiable(rawWarnings.toList()..sort()),
  );
}
