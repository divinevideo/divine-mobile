import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/services/content_moderation_types.dart';

extension ContentFilterReasonLocalizations on AppLocalizations {
  String reportReasonTitle(ContentFilterReason reason) {
    return switch (reason) {
      ContentFilterReason.spam => reportReasonSpam,
      ContentFilterReason.harassment => reportReasonHarassment,
      ContentFilterReason.impersonation => reportReasonImpersonation,
      ContentFilterReason.violence => reportReasonViolence,
      ContentFilterReason.sexualContent => reportReasonSexualContent,
      ContentFilterReason.copyright => reportReasonCopyright,
      ContentFilterReason.falseInformation => reportReasonFalseInfo,
      ContentFilterReason.childSafety => reportReasonChildSafety,
      ContentFilterReason.csam => reportReasonCsam,
      ContentFilterReason.underageUser => reportReasonUnderageUser,
      ContentFilterReason.aiGenerated => reportReasonAiGenerated,
      ContentFilterReason.other => reportReasonOther,
    };
  }

  String reportReasonSubtitle(ContentFilterReason reason) {
    return switch (reason) {
      ContentFilterReason.spam => reportReasonSpamSubtitle,
      ContentFilterReason.harassment => reportReasonHarassmentSubtitle,
      ContentFilterReason.impersonation => reportReasonImpersonationSubtitle,
      ContentFilterReason.violence => reportReasonViolenceSubtitle,
      ContentFilterReason.sexualContent => reportReasonSexualContentSubtitle,
      ContentFilterReason.copyright => reportReasonCopyrightSubtitle,
      ContentFilterReason.falseInformation => reportReasonFalseInfoSubtitle,
      ContentFilterReason.childSafety => reportReasonChildSafetySubtitle,
      ContentFilterReason.csam => reportReasonCsamSubtitle,
      ContentFilterReason.underageUser => reportReasonUnderageUserSubtitle,
      ContentFilterReason.aiGenerated => reportReasonAiGeneratedSubtitle,
      ContentFilterReason.other => reportReasonOtherSubtitle,
    };
  }
}
