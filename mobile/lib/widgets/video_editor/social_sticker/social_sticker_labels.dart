// ABOUTME: The localized names of social sticker kinds and sound credit
// ABOUTME: designs, for the sticker sheets and the timeline.

import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_editor/social_sticker.dart';

extension SocialStickerLabels on AppLocalizations {
  /// What [kind] is called: "Mention", "Crew", "Hashtag", "Link", "Playlist",
  /// "Challenge", "Sound", "Countdown", "Reply", "Poll", "Quiz", "Slider",
  /// "Question", "Add yours", "Replies" or "I'm in".
  String socialStickerKindLabel(SocialStickerKind kind) => switch (kind) {
    SocialStickerKind.mention => videoEditorSocialStickerMention,
    SocialStickerKind.crew => videoEditorSocialStickerCrew,
    SocialStickerKind.hashtag => videoEditorSocialStickerHashtag,
    SocialStickerKind.link => videoEditorSocialStickerLink,
    SocialStickerKind.playlist => videoEditorSocialStickerPlaylist,
    SocialStickerKind.challenge => videoEditorSocialStickerChallenge,
    SocialStickerKind.soundCredit => videoEditorSocialStickerSoundCredit,
    SocialStickerKind.countdown => videoEditorSocialStickerCountdown,
    SocialStickerKind.reply => videoEditorSocialStickerReply,
    SocialStickerKind.poll => videoEditorSocialStickerPoll,
    SocialStickerKind.quiz => videoEditorSocialStickerQuiz,
    SocialStickerKind.slider => videoEditorSocialStickerSlider,
    SocialStickerKind.question => videoEditorSocialStickerQuestion,
    SocialStickerKind.addYours => videoEditorSocialStickerAddYours,
    SocialStickerKind.replies => videoEditorSocialStickerReplies,
    SocialStickerKind.rsvp => videoEditorSocialStickerRsvp,
  };

  /// What [design] is called: "Note", "Record" and so on.
  String socialStickerSoundDesignLabel(SocialStickerSoundDesign design) =>
      switch (design) {
        SocialStickerSoundDesign.note => videoEditorSocialStickerSoundNote,
        SocialStickerSoundDesign.vinyl => videoEditorSocialStickerSoundVinyl,
        SocialStickerSoundDesign.cassette =>
          videoEditorSocialStickerSoundCassette,
        SocialStickerSoundDesign.equalizer =>
          videoEditorSocialStickerSoundEqualizer,
        SocialStickerSoundDesign.player => videoEditorSocialStickerSoundPlayer,
      };
}
