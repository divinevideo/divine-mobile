// ABOUTME: The rows of social and interactive stickers in the sticker sheet,
// ABOUTME: each shown with a sample of what it looks like; a tap hands on its
// ABOUTME: kind.

import 'package:clock/clock.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_editor/social_sticker.dart';
import 'package:openvine/widgets/video_editor/info_sticker/sticker_sheet_controls.dart';
import 'package:openvine/widgets/video_editor/social_sticker/interactive_sticker_card.dart';
import 'package:openvine/widgets/video_editor/social_sticker/social_sticker_labels.dart';
import 'package:openvine/widgets/video_editor/social_sticker/social_sticker_view.dart';

/// A horizontal row of the social stickers; tapping one calls [onSelected]
/// with its [SocialStickerKind]. The playlist is offered whether or not the
/// creator has a list yet: its sheet says how to make one public.
///
/// The sound credit is offered only with a [soundCredit] to show, which a
/// video has when one of its sounds has a title, and the challenge only with
/// a [challenge], which a video recorded for one has.
class SocialStickerKindRow extends StatelessWidget {
  const SocialStickerKindRow({
    required this.onSelected,
    this.soundCredit,
    this.challenge,
    super.key,
  });

  /// Called with the kind of the tapped sticker.
  final ValueChanged<SocialStickerKind> onSelected;

  /// The credit for the video's first creditable sound, or `null` when it
  /// has none.
  final SocialStickerData? soundCredit;

  /// The sticker pointing to the challenge the video is recorded for, or
  /// `null` when it is recorded for none.
  final SocialStickerData? challenge;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final samples = [
      // The challenge the video is recorded for comes first: it is why the
      // creator is here.
      ?challenge,
      SocialStickerData(
        kind: SocialStickerKind.mention,
        name: l10n.videoEditorSocialStickerMentionSample,
      ),
      SocialStickerData(
        kind: SocialStickerKind.hashtag,
        hashtag: l10n.videoEditorSocialStickerHashtagSample,
      ),
      // A domain is not translated; Divine's own stands in for any.
      const SocialStickerData(
        kind: SocialStickerKind.link,
        url: 'https://divine.video',
      ),
      SocialStickerData(
        kind: SocialStickerKind.playlist,
        playlistTitle: l10n.videoEditorSocialStickerPlaylistSample,
      ),
      ?soundCredit,
      // Four people, so the sample shows how a crew counts the rest; only the
      // first two are named on it.
      SocialStickerData(
        kind: SocialStickerKind.crew,
        people: [
          for (final (index, name) in [
            l10n.videoEditorSocialStickerCrewSampleFirst,
            l10n.videoEditorSocialStickerCrewSampleSecond,
            l10n.videoEditorSocialStickerCrewSampleFirst,
            l10n.videoEditorSocialStickerCrewSampleSecond,
          ].indexed)
            SocialStickerPerson(pubkey: '$index', name: name),
        ],
      ),
    ];
    return _SampleRow(samples: samples, onSelected: onSelected);
  }
}

/// A horizontal row of the interactive stickers; tapping one calls
/// [onSelected] with its [SocialStickerKind].
///
/// Replies and Add yours, the most used, come right after the countdown, and
/// the RSVP after them. The reply is offered only with a [reply] to show,
/// which a video recorded as a reply has. The interactive cards, replies, Add
/// yours, an RSVP, a poll, quiz, slider and question, are offered only while
/// the video has none of them, [hasInteractiveCard] being false: a video
/// carries one. The question is offered only when [canAskQuestion], the RSVP
/// only when [canPlanEvent].
class InteractiveStickerKindRow extends StatelessWidget {
  const InteractiveStickerKindRow({
    required this.onSelected,
    this.reply,
    this.hasInteractiveCard = false,
    this.canAskQuestion = true,
    this.canPlanEvent = true,
    super.key,
  });

  /// Called with the kind of the tapped sticker.
  final ValueChanged<SocialStickerKind> onSelected;

  /// The sticker showing what the video replies to, or `null` when it
  /// replies to nothing.
  final SocialStickerData? reply;

  /// Whether the video has an interactive card already.
  final bool hasInteractiveCard;

  /// Whether the account may ask a question: its answers come as private
  /// messages, which an account restricted to messaging Divine alone could
  /// never receive.
  final bool canAskQuestion;

  /// Whether the account may plan an event: protected minors are kept out of
  /// events, which tie them to a time and a crowd, as they are out of
  /// messages.
  final bool canPlanEvent;

  @override
  Widget build(BuildContext context) {
    final now = clock.now();
    final localeName = Localizations.localeOf(context).toString();
    final use24HourFormat = MediaQuery.alwaysUse24HourFormatOf(context);
    final sample =
        SocialStickerData.countdown(
          now: now.add(const Duration(days: 11)),
          localeName: localeName,
          use24HourFormat: use24HourFormat,
        ).copyWith(
          countdownTitle: context.l10n.videoEditorSocialStickerCountdownSample,
        );
    final l10n = context.l10n;
    final rsvp = SocialStickerData.rsvp(
      now: now.add(const Duration(days: 4)),
      localeName: localeName,
      use24HourFormat: use24HourFormat,
      // A sample is never placed: the sheet makes the sticker anew.
      id: 'sample',
    ).copyWith(countdownTitle: l10n.videoEditorSocialStickerRsvpSample);
    final mostUsed = [
      SocialStickerData.interactive(
        SocialStickerKind.replies,
        prompt: l10n.videoEditorSocialStickerRepliesSample,
      ),
      SocialStickerData.interactive(
        SocialStickerKind.addYours,
        prompt: l10n.videoEditorSocialStickerAddYoursSample,
        hashtag: SocialStickerData.hashtagForPrompt(
          l10n.videoEditorSocialStickerAddYoursSample,
        ),
      ),
    ];
    final polls = [
      SocialStickerData(
        kind: SocialStickerKind.poll,
        pollQuestion: l10n.videoEditorSocialStickerPollSampleQuestion,
        pollOptions: [
          l10n.videoEditorSocialStickerPollSampleYes,
          l10n.videoEditorSocialStickerPollSampleNo,
        ],
      ),
      // Years read the same in every language.
      SocialStickerData(
        kind: SocialStickerKind.quiz,
        pollQuestion: l10n.videoEditorSocialStickerQuizSampleQuestion,
        pollOptions: const ['2013', '2015'],
        quizAnswer: 0,
      ),
      SocialStickerData(
        kind: SocialStickerKind.slider,
        pollQuestion: l10n.videoEditorSocialStickerSliderSampleQuestion,
        sliderEmoji: '😋',
      ),
      if (canAskQuestion)
        SocialStickerData.interactive(
          SocialStickerKind.question,
          prompt: l10n.videoEditorSocialStickerQuestionSample,
        ),
    ];
    return _SampleRow(
      samples: [
        sample,
        if (!hasInteractiveCard) ...[...mostUsed, if (canPlanEvent) rsvp],
        ?reply,
        if (!hasInteractiveCard) ...polls,
      ],
      onSelected: onSelected,
    );
  }
}

/// A sideways row of [samples], each calling [onSelected] with its kind; an
/// Add yours, replies or RSVP sample shows sample people who answered.
class _SampleRow extends StatelessWidget {
  const _SampleRow({required this.samples, required this.onSelected});

  final List<SocialStickerData> samples;
  final ValueChanged<SocialStickerKind> onSelected;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return SizedBox(
      height: StickerKindTile.rowHeightOf(context, [
        for (final sample in samples) l10n.socialStickerKindLabel(sample.kind),
      ]),
      child: ListView.separated(
        scrollDirection: .horizontal,
        padding: const .symmetric(horizontal: 16),
        itemCount: samples.length,
        separatorBuilder: (_, _) => const SizedBox(width: 12),
        itemBuilder: (context, index) {
          final sample = samples[index];
          return StickerKindTile(
            label: l10n.socialStickerKindLabel(sample.kind),
            onTap: () => onSelected(sample.kind),
            child: SocialStickerView(
              data: sample,
              responses: sampleStickerResponses,
            ),
          );
        },
      ),
    );
  }
}
