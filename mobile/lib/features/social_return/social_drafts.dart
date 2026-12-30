// ABOUTME: Builds optional message drafts for a permitted one-to-one chat.
// ABOUTME: The same choices must still be available at explicit send time.

import 'package:models/models.dart';
import 'package:openvine/features/social_return/social_return.dart';
import 'package:openvine/l10n/l10n.dart';

typedef SocialDraft = ({
  String owner,
  String peer,
  String text,
  String? action,
  String? invitation,
});

Map<String, SocialDraft> socialDrafts({
  required AppLocalizations l10n,
  required String? owner,
  required List<String> recipients,
  required bool? hidden,
  required bool ready,
  required List<DmMessage> messages,
  required DateTime now,
  bool allowInvite = true,
  bool enabled = socialPreview,
  String date = const String.fromEnvironment('DIVINE_SIX_DATE'),
  String tabId = const String.fromEnvironment('DIVINE_SIX_TAB_ID'),
}) {
  if (!enabled ||
      !ready ||
      hidden != false ||
      owner == null ||
      owner.isEmpty ||
      recipients.length != 1 ||
      recipients.single.isEmpty ||
      recipients.single.toLowerCase() == owner.toLowerCase()) {
    return {};
  }
  final peer = recipients.single;
  final week = clipWeek(
    messages,
    owner: owner,
    peer: peer,
    now: now.millisecondsSinceEpoch ~/ 1000,
  );
  final link = editionLink(now, date: date, tabId: tabId, enabled: enabled);
  SocialDraft draft(String text, [String? action]) => (
    owner: owner,
    peer: peer,
    text: text,
    action: action,
    invitation: action == null ? null : week.invitation,
  );
  return {
    if (link != null) l10n.dmShareSix: draft(link),
    if (allowInvite && week.status == WeekStatus.available)
      l10n.dmInviteWeekAction: draft(l10n.dmInviteWeek, 'invite'),
    if (week.status == WeekStatus.invited) ...{
      l10n.dmAcceptWeek: draft(l10n.dmAcceptWeek, 'accept'),
      l10n.dmDeclineWeek: draft(l10n.dmDeclineWeek, 'leave'),
    },
    if (week.status == WeekStatus.waiting)
      l10n.dmCancelWeek: draft(l10n.dmCancelWeek, 'leave'),
    if (week.status == WeekStatus.active)
      l10n.dmExitWeek: draft(l10n.dmExitWeek, 'leave'),
  };
}
