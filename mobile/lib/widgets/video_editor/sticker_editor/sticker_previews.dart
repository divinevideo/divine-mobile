// ABOUTME: A social or info sticker while its creator sets it up, with a
// ABOUTME: lighter sample in place of whatever they have not filled in yet.

import 'package:flutter/widgets.dart';
import 'package:models/models.dart' show VideoStickerRegion;
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_editor/info_sticker.dart';
import 'package:openvine/models/video_editor/social_sticker.dart';
import 'package:openvine/widgets/video_editor/info_sticker/info_sticker_labels.dart';
import 'package:openvine/widgets/video_editor/info_sticker/info_sticker_view.dart';
import 'package:openvine/widgets/video_editor/social_sticker/interactive_sticker_card.dart';
import 'package:openvine/widgets/video_editor/social_sticker/social_sticker_labels.dart';
import 'package:openvine/widgets/video_editor/social_sticker/social_sticker_view.dart';
import 'package:openvine/widgets/video_editor/social_sticker/sticker_sample_scope.dart';
import 'package:openvine/widgets/video_editor/sticker_editor/sticker_samples.dart';

/// The social sticker [data] as it will look, with a sample drawn lighter in
/// place of what is still empty, and sample people who answered it.
///
/// The sample is only drawn: whoever places the sticker takes [data], which
/// has none of it.
class SocialStickerPreview extends StatelessWidget {
  const SocialStickerPreview({required this.data, super.key});

  final SocialStickerData data;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final sample = socialStickerSampleOf(context, data.kind);
    return _SampleSemantics(
      hasSample: !data.isComplete,
      label: l10n.socialStickerKindLabel(data.kind),
      child: StickerSampleScope(
        filledIn: data,
        child: SocialStickerView(
          data: sample == null ? data : _filled(l10n, data, sample),
          responses: sampleStickerResponses,
        ),
      ),
    );
  }

  /// [data] with [sample]'s content wherever it is blank.
  static SocialStickerData _filled(
    AppLocalizations l10n,
    SocialStickerData data,
    SocialStickerData sample,
  ) {
    if (data.kind == SocialStickerKind.link) {
      return data.withLink(
        url: data.url ?? sample.url ?? '',
        title: data.linkTitle ?? '',
      );
    }
    return data.copyWith(
      name: _orSample(data.name, sample.name),
      hashtag: _orSample(data.hashtag, switch (data.prompt?.trim()) {
        null || '' => sample.hashtag,
        // An Add yours suggests its hashtag from its prompt. When that makes
        // none, the one of the sample's prompt would not fit it either.
        final prompt =>
          SocialStickerData.hashtagForPrompt(prompt) ??
              l10n.videoEditorSocialStickerHashtagSample,
      }),
      playlistTitle: _orSample(data.playlistTitle, sample.playlistTitle),
      countdownTitle: _orSample(data.countdownTitle, sample.countdownTitle),
      pollQuestion: _orSample(data.pollQuestion, sample.pollQuestion),
      pollOptions: [
        for (final (index, option) in data.pollOptions.indexed)
          ?_orSample(
            option,
            // The sample has the two answers a poll starts with; one added
            // to them reads as its field does.
            sample.pollOptions.elementAtOrNull(index) ??
                l10n.videoEditorSocialStickerPollOptionHint('${index + 1}'),
          ),
      ],
      prompt: _orSample(data.prompt, sample.prompt),
      people: [
        ...data.people,
        ...sample.people
            .take(VideoStickerRegion.minCrewSize)
            .skip(data.people.length),
      ],
    );
  }

  static String? _orSample(String? text, String? sample) =>
      text == null || text.trim().isEmpty ? sample : text;
}

/// The info sticker [data] as it will look, with a sample drawn lighter while
/// its value is still to be read or entered.
///
/// The sample is only drawn: whoever places the sticker takes [data], which
/// has none of it.
class InfoStickerPreview extends StatelessWidget {
  const InfoStickerPreview({required this.data, super.key});

  final InfoStickerData data;

  @override
  Widget build(BuildContext context) {
    final hasSample = !data.isComplete;
    return _SampleSemantics(
      hasSample: hasSample,
      label: context.l10n.infoStickerKindLabel(data.kind),
      child: InfoStickerView(
        data: hasSample
            ? _filled(data, infoStickerSampleOf(context, data.kind))
            : data,
        isSample: hasSample,
      ),
    );
  }

  /// [data] with [sample]'s value for each it has none of; the days a counter
  /// counts to are left out, which a sticker can do without.
  static InfoStickerData _filled(
    InfoStickerData data,
    InfoStickerData sample,
  ) => data.copyWith(
    dateTime: data.dateTime ?? sample.dateTime,
    placeName: data.placeName ?? sample.placeName,
    dayNumber:
        data.dayNumber ??
        switch (data.dayTotal) {
          // The sample's day would be past the last one.
          final total? when total < (sample.dayNumber ?? 0) => total,
          _ => sample.dayNumber,
        },
    sunrise: data.sunrise ?? sample.sunrise,
    sunset: data.sunset ?? sample.sunset,
    weather: data.weather ?? sample.weather,
    temperatureCelsius: data.temperatureCelsius ?? sample.temperatureCelsius,
    altitudeMeters: data.altitudeMeters ?? sample.altitudeMeters,
    batteryLevel: data.batteryLevel ?? sample.batteryLevel,
  );
}

/// Reads [child] as [label], the kind of sticker it is, while it [hasSample]:
/// a screen reader cannot tell that a sample is drawn lighter.
class _SampleSemantics extends StatelessWidget {
  const _SampleSemantics({
    required this.hasSample,
    required this.label,
    required this.child,
  });

  final bool hasSample;
  final String label;
  final Widget child;

  @override
  Widget build(BuildContext context) => Semantics(
    label: hasSample ? label : null,
    excludeSemantics: hasSample,
    child: child,
  );
}
