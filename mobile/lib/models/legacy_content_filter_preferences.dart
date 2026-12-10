// ABOUTME: Shared decoding of legacy content policy and old adult preferences.
// ABOUTME: Normalizes label aliases while retaining every unreadable known choice.
import 'dart:convert';

import 'package:openvine/models/content_filter_preference.dart';
import 'package:openvine/models/content_label.dart';

final class LegacyContentFilterPreferences {
  LegacyContentFilterPreferences._(
    Map<ContentLabel, ContentFilterPreference> choices,
    Set<ContentLabel> unknown,
  ) : choices = Map.unmodifiable(choices),
      unknown = Set.unmodifiable(unknown);

  static const storageKey = 'content_filter_prefs';
  static const migrationStorageKey = 'content_filter_migrated';
  static const adultPreferenceStorageKey = 'adult_content_preference';
  static const Set<ContentLabel> adultCategories = {
    ContentLabel.nudity,
    ContentLabel.sexual,
    ContentLabel.porn,
  };

  final Map<ContentLabel, ContentFilterPreference> choices;
  final Set<ContentLabel> unknown;
  bool get isReadable => unknown.isEmpty;

  static ContentFilterPreference? preference(Object? value) => switch (value) {
    'show' => ContentFilterPreference.show,
    'warn' => ContentFilterPreference.warn,
    'hide' => ContentFilterPreference.hide,
    _ => null,
  };

  static ContentFilterPreference? adultPreference(Object? index) {
    if (index is! int) return null;
    return switch (index) {
      0 => ContentFilterPreference.show,
      1 => ContentFilterPreference.warn,
      2 => ContentFilterPreference.hide,
      _ => null,
    };
  }

  factory LegacyContentFilterPreferences.decode(Object? source) {
    final choices = <ContentLabel, ContentFilterPreference>{};
    final unknown = <ContentLabel>{};
    if (source == null) {
      return LegacyContentFilterPreferences._(choices, unknown);
    }
    dynamic decoded;
    if (source is String) {
      try {
        decoded = jsonDecode(source);
      } on FormatException {
        // An unreadable document can contain a choice for every category.
      }
    }
    if (decoded is! Map<String, dynamic>) {
      return LegacyContentFilterPreferences._(
        choices,
        ContentLabel.values.toSet(),
      );
    }
    for (final entry in decoded.entries) {
      final label = ContentLabel.fromValue(entry.key);
      if (label == null) continue;
      final choice = preference(entry.value);
      if (choice == null) {
        unknown.add(label);
      } else {
        // Match the renderer: the last valid canonical/alias entry wins.
        // An unreadable entry still keeps policy unknown, wherever it occurs.
        choices[label] = choice;
      }
    }
    return LegacyContentFilterPreferences._(choices, unknown);
  }

  /// Older defaults fill known-missing categories, never unknown saved choices.
  LegacyContentFilterPreferences withAdultPreference(
    ContentFilterPreference? older,
  ) {
    if (older == null) return this;
    return LegacyContentFilterPreferences._({
      ...choices,
      for (final label in adultCategories)
        if (!choices.containsKey(label) && !unknown.contains(label))
          label: older,
    }, unknown);
  }
}
