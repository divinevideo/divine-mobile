// ABOUTME: Tells the person, once, what the recipient can do with the clips
// ABOUTME: and drafts they send, before the first such send goes out.

import 'package:divine_ui/divine_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Preference keys of the notices shown before a first clip or draft send.
abstract final class DmShareNoticePrefs {
  /// Whether the person was told that a recipient can post their clips.
  static const String clipsNoticeShownKey = 'dm_clip_reuse_notice_shown';

  /// Whether the person was told what a shared draft hands over.
  static const String draftsNoticeShownKey = 'dm_draft_share_notice_shown';

  /// Device-scoped, not account data: a notice read once on this device need
  /// not be shown again after an account switch. Declared beside the keys so
  /// the preference-key guard can classify them.
  static const List<String> deviceScopedPrefsKeys = [
    clipsNoticeShownKey,
    draftsNoticeShownKey,
  ];
}

/// Explains, the first time only, what the recipient can do with what is
/// about to be sent: clips can be added to their own clips and posted, with
/// credit, and a draft hands over its clips and edit history.
///
/// A gallery video gets no notice: only a clip that passes the C2PA check can
/// be added on the other end, which a gallery video rarely does.
///
/// Returns whether to send: always once the notices have been read, otherwise
/// only when the sheet is confirmed rather than cancelled or dismissed.
Future<bool> confirmDmShareNotices(
  BuildContext context,
  SharedPreferences preferences, {
  required bool sendsClips,
  required bool sendsDrafts,
}) async {
  final explainClips =
      sendsClips &&
      !(preferences.getBool(DmShareNoticePrefs.clipsNoticeShownKey) ?? false);
  final explainDrafts =
      sendsDrafts &&
      !(preferences.getBool(DmShareNoticePrefs.draftsNoticeShownKey) ?? false);
  if (!explainClips && !explainDrafts) return true;

  final l10n = context.l10n;
  // The sheet opens on the root navigator, so it is popped from there.
  final navigator = Navigator.of(context, rootNavigator: true);
  final confirmed = await VineBottomSheetPrompt.show<bool>(
    context: context,
    sticker: .videoClapBoard,
    title: l10n.dmShareNoticeTitle,
    subtitle: explainClips
        ? l10n.dmAttachReuseNotice
        : l10n.libraryDraftShareNotice,
    additionalText: explainClips && explainDrafts
        ? l10n.libraryDraftShareNotice
        : null,
    primaryButtonText: l10n.videoStickerQuestionAnswerSend,
    onPrimaryPressed: () => navigator.pop(true),
    secondaryButtonText: l10n.commonCancel,
    onSecondaryPressed: () => navigator.pop(false),
  );
  if (confirmed != true) return false;

  if (explainClips) {
    await preferences.setBool(DmShareNoticePrefs.clipsNoticeShownKey, true);
  }
  if (explainDrafts) {
    await preferences.setBool(DmShareNoticePrefs.draftsNoticeShownKey, true);
  }
  return true;
}
