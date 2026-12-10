// ABOUTME: Storefront policy for adult/NSFW content controls.
// ABOUTME: Keeps Apple App Store builds free of in-app NSFW toggles; managed on divine.video.

import 'package:flutter/foundation.dart';
import 'package:openvine/models/content_label.dart';
import 'package:openvine/models/legacy_content_filter_preferences.dart';

/// Canonical web settings URL where users manage NSFW access for their account.
const String kWebNsfwSettingsUrl = 'https://divine.video/settings/moderation';

@visibleForTesting
bool? debugUsesWebOnlyNsfwControlsOverride;

/// Whether the current storefront requires NSFW enable/disable controls to live
/// exclusively on the website (Apple App Store Guideline 1.2).
bool get usesWebOnlyNsfwControls =>
    debugUsesWebOnlyNsfwControlsOverride ??
    (!kIsWeb &&
        (defaultTargetPlatform == TargetPlatform.iOS ||
            defaultTargetPlatform == TargetPlatform.macOS));

/// Whether [rawLabel] resolves to a canonical adult/NSFW category.
bool isNsfwContentLabel(String rawLabel) {
  final parsed = ContentLabel.fromValue(rawLabel);
  return parsed != null &&
      LegacyContentFilterPreferences.adultCategories.contains(parsed);
}

/// Whether any label in [labels] belongs to an adult/NSFW category.
bool hasNsfwLabels(Iterable<String> labels) => labels.any(isNsfwContentLabel);
