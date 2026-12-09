// ABOUTME: A preview's resolved media preference and localized-warning inputs.
// ABOUTME: Shared by the policy evaluator, cubit and presentation layer.
import 'package:openvine/models/content_filter_preference.dart';

typedef FindPeoplePreviewDecision = ({
  ContentFilterPreference preference,
  List<String> warnLabels,
  // Normalized raw identities keep distinct unknown warnings separate, while
  // warnLabels stays canonical for existing localized presentation.
  List<String> rawWarnLabels,
});
