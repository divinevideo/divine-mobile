import 'package:models/models.dart';
import 'package:openvine/models/content_label.dart';
import 'package:openvine/services/content_filter_service.dart';
import 'package:openvine/services/moderation_label_service.dart';
import 'package:openvine/utils/nsfw_storefront_policy.dart';

/// Content-warning labels separated by who applied them.
typedef EffectiveContentLabelSources = ({
  List<String> creator,
  List<String> trusted,
});

typedef EffectiveContentFilterDecision = ({
  ContentFilterPreference preference,
  List<String> warnLabels,
  EffectiveContentLabelSources effectiveSources,
});

/// Why the content labels on a video hide it from the current viewer.
///
/// Values are ordered from least to most restrictive; when several labels
/// hide a video, the most restrictive reason applies.
enum ContentFilterHideReason {
  /// The labels do not hide the video.
  none,

  /// A preference the viewer chose hides it.
  viewerPreference,

  /// A preference the viewer chose hides an adult category, which this
  /// storefront manages on the website only.
  adultPreferenceOnWebsite,

  /// The age gate hides it until the viewer confirms they are an adult.
  ageVerificationRequired,

  /// The age gate hides it from a protected minor.
  protectedMinor,

  /// A label on it is in [ContentFilterService.alwaysFilteredCategories].
  alwaysFiltered;

  /// Whether the viewer may choose to watch the video anyway.
  bool get allowsOverride => index <= viewerPreference.index;
}

ContentFilterHideReason _hideReasonFor(
  ContentLabel label,
  ContentFilterService contentFilterService,
) {
  if (ContentFilterService.alwaysFilteredCategories.contains(label)) {
    return ContentFilterHideReason.alwaysFiltered;
  }
  if (ContentFilterService.ageRestrictedCategories.contains(label)) {
    final age = contentFilterService.ageVerificationService;
    if (age.isProtectedMinor) return ContentFilterHideReason.protectedMinor;
    if (!age.isAdultContentVerified) {
      return ContentFilterHideReason.ageVerificationRequired;
    }
  }
  // The label that hides the video is already resolved from hashtags and
  // unrecognized values, so this agrees with the NSFW badge.
  if (usesWebOnlyNsfwControls && isNsfwContentLabel(label.value)) {
    return ContentFilterHideReason.adultPreferenceOnWebsite;
  }
  return ContentFilterHideReason.viewerPreference;
}

bool contentOwnerMatches(String authorPubkey, String? viewerPubkey) =>
    viewerPubkey != null &&
    authorPubkey.toLowerCase() == viewerPubkey.toLowerCase();

/// Applies content preferences without losing label provenance.
///
/// Creator-applied labels preserve known-minor restrictions and self-attested
/// adult preferences; other hidden self-labels warn the creator (see
/// [ContentFilterService.getCreatorSelfLabelPreference]). Trusted and
/// server-applied moderation labels remain hide-capable for every viewer.
EffectiveContentFilterDecision resolveEffectiveContentFilterDecision({
  required EffectiveContentLabelSources sources,
  required List<String> moderationLabels,
  required ContentFilterService contentFilterService,
  required bool isOwner,
}) => _resolveDecision(
  sources: sources,
  moderationLabels: moderationLabels,
  contentFilterService: contentFilterService,
  isOwner: isOwner,
);

/// Resolves why the labels hide a video from the current viewer, through the
/// same per-label preferences as [resolveEffectiveContentFilterDecision], so
/// a surface can tell a choice the viewer may override from the age gate or a
/// category Divine always filters.
ContentFilterHideReason resolveContentFilterHideReason({
  required EffectiveContentLabelSources sources,
  required List<String> moderationLabels,
  required ContentFilterService contentFilterService,
  required bool isOwner,
}) {
  var hideReason = ContentFilterHideReason.none;
  _resolveDecision(
    sources: sources,
    moderationLabels: moderationLabels,
    contentFilterService: contentFilterService,
    isOwner: isOwner,
    onHidden: (label) {
      final reason = _hideReasonFor(label, contentFilterService);
      if (reason.index > hideReason.index) hideReason = reason;
    },
  );
  return hideReason;
}

EffectiveContentFilterDecision _resolveDecision({
  required EffectiveContentLabelSources sources,
  required List<String> moderationLabels,
  required ContentFilterService contentFilterService,
  required bool isOwner,
  void Function(ContentLabel label)? onHidden,
}) {
  final effective = _applyUnrecognizedLabelFallback(sources);
  final warnLabels = <String>[];
  var preference = ContentFilterPreference.show;

  void consider(
    String value, {
    required bool creatorApplied,
    required bool warningsEnabled,
  }) {
    final label = ContentLabel.fromValue(value);
    if (label == null) return;
    final next = creatorApplied
        ? contentFilterService.getCreatorSelfLabelPreference(
            label,
            isOwner: isOwner,
          )
        : contentFilterService.getPreference(label);
    if (next == ContentFilterPreference.hide) {
      preference = ContentFilterPreference.hide;
      onHidden?.call(label);
      return;
    }
    if (warningsEnabled && next == ContentFilterPreference.warn) {
      if (preference != ContentFilterPreference.hide) {
        preference = ContentFilterPreference.warn;
      }
      if (!warnLabels.contains(value)) warnLabels.add(value);
    }
  }

  for (final value in effective.creator) {
    consider(value, creatorApplied: true, warningsEnabled: true);
  }
  for (final value in effective.trusted) {
    consider(value, creatorApplied: false, warningsEnabled: true);
  }
  for (final value in moderationLabels) {
    consider(value, creatorApplied: false, warningsEnabled: false);
  }

  return (
    preference: preference,
    warnLabels: warnLabels,
    effectiveSources: effective,
  );
}

/// Treats a video whose every creator and trusted warning label names no
/// [ContentLabel] as nudity ([ContentLabel.namesNoCategory]).
///
/// The fallback follows whoever supplied the unrecognized labels, so a
/// trusted labeler's label still hides the creator's own video. A reason-less
/// warning is not unrecognized: it is [ContentLabel.other].
EffectiveContentLabelSources _applyUnrecognizedLabelFallback(
  EffectiveContentLabelSources sources,
) {
  if (!ContentLabel.namesNoCategory([...sources.creator, ...sources.trusted])) {
    return sources;
  }
  final nudity = ContentLabel.nudity.value;
  return (
    creator: [...sources.creator, if (sources.creator.isNotEmpty) nudity],
    trusted: [...sources.trusted, if (sources.trusted.isNotEmpty) nudity],
  );
}

/// Builds the effective moderation label set for a [VideoEvent].
///
/// Sources are merged in this order:
/// - creator self-labels already present on the video
/// - trusted kind-1985 labels by addressable id (`a` target)
/// - trusted kind-1985 labels by event id (`e` target)
/// - trusted kind-1985 labels by content hash (`x` target)
/// - trusted kind-1985 account labels by pubkey (`p` target)
/// - `#nsfw` / `#adult` hashtag fallback
List<String> resolveEffectiveContentLabels(
  VideoEvent video, {
  ModerationLabelService? moderationLabelService,
}) {
  final sources = resolveEffectiveContentLabelSources(
    video,
    moderationLabelService: moderationLabelService,
  );
  return {...sources.creator, ...sources.trusted}.toList();
}

/// Resolves labels without losing whether the creator or a trusted labeler
/// applied them.
EffectiveContentLabelSources resolveEffectiveContentLabelSources(
  VideoEvent video, {
  ModerationLabelService? moderationLabelService,
}) {
  final creator = <String>[];
  final trusted = <String>[];

  void addLabel(List<String> target, String? value) {
    final normalized = normalizeModerationLabelValue(value);
    if (normalized == null || target.contains(normalized)) {
      return;
    }
    target.add(normalized);
  }

  for (final label in video.contentWarningLabels) {
    addLabel(creator, label);
  }

  if (moderationLabelService != null) {
    final addressableId = video.addressableId;
    if (addressableId != null && addressableId.isNotEmpty) {
      for (final label
          in moderationLabelService.getContentWarningsByAddressableId(
            addressableId,
          )) {
        addLabel(trusted, label.labelValue);
      }
    }

    for (final label in moderationLabelService.getContentWarnings(video.id)) {
      addLabel(trusted, label.labelValue);
    }

    final sha256 = video.sha256;
    if (sha256 != null && sha256.isNotEmpty) {
      for (final label in moderationLabelService.getContentWarningsByHash(
        sha256,
      )) {
        addLabel(trusted, label.labelValue);
      }
    }

    for (final label in moderationLabelService.getLabelsForPubkey(
      video.pubkey,
    )) {
      addLabel(trusted, label.labelValue);
    }
  }

  for (final hashtag in video.hashtags) {
    final normalized = hashtag.trim().toLowerCase();
    if (normalized == 'nsfw' || normalized == 'adult') {
      addLabel(creator, 'nudity');
    }
  }

  return (creator: creator, trusted: trusted);
}

/// Normalizes a moderation label value while preserving unknown labels.
///
/// Unknown values are kept so downstream callers can decide whether to surface
/// a generic warning or ignore the label for preference resolution.
String? normalizeModerationLabelValue(String? value) {
  final normalized = value?.trim().toLowerCase();
  if (normalized == null || normalized.isEmpty) {
    return null;
  }

  return ContentLabel.fromValue(value)?.value ?? normalized;
}
