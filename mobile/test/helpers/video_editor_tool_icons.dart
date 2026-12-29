// ABOUTME: Icons a video editor tool must not wear, because the app already
// ABOUTME: uses them for something else.

import 'package:divine_ui/divine_ui.dart';

/// Icons with a fixed meaning in the rest of the app. On an editor tool they
/// promise the wrong action.
const Set<DivineIconName> iconsWithAnotherMeaning = {
  // Retry or reset.
  DivineIconName.arrowCounterClockwise,
  // Comments.
  DivineIconName.chatCircle,
  // Mark as read.
  DivineIconName.checks,
  // Hide content.
  DivineIconName.eyeSlash,
  // Like.
  DivineIconName.heart,
  // Zaps and the camera flash.
  DivineIconName.lightning,
  // The settings of a filter, an effect or a text.
  DivineIconName.slidersHorizontal,
  // AI and recommendations.
  DivineIconName.sparkle,
};
