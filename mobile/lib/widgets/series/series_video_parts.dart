// ABOUTME: What the sheets and the page that make one video of a series share:
// ABOUTME: a title with its explanation, the progress and the outcome.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:openvine/l10n/l10n.dart';

/// [count] as the language of [l10n] writes numbers.
String formattedEpisodeCount(AppLocalizations l10n, int count) =>
    NumberFormat.decimalPattern(l10n.localeName).format(count);

/// A centered [title], announced when it changes, over its [description].
class SeriesVideoMessage extends StatelessWidget {
  /// Creates a [SeriesVideoMessage].
  const SeriesVideoMessage({required this.title, this.description, super.key});

  /// What is going on, or how it ended.
  final String title;

  /// What that means for the creator.
  final String? description;

  @override
  Widget build(BuildContext context) {
    final description = this.description;
    return Column(
      mainAxisSize: MainAxisSize.min,
      spacing: 8,
      children: [
        Semantics(
          liveRegion: true,
          child: Text(
            title,
            style: VineTheme.titleMediumFont(
              color: context.vineColors.primaryText,
            ),
            textAlign: TextAlign.center,
          ),
        ),
        if (description != null)
          Text(
            description,
            style: VineTheme.bodySmallFont(
              color: context.vineColors.secondaryText,
            ),
            textAlign: TextAlign.center,
          ),
      ],
    );
  }
}

/// How far the work on a series' video is.
class SeriesVideoProgress extends StatelessWidget {
  /// Creates a [SeriesVideoProgress].
  const SeriesVideoProgress({required this.title, this.value, super.key});

  /// The step under way.
  final String title;

  /// How much of it is done, from 0 to 1, or `null` when nobody knows yet.
  final double? value;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        SeriesVideoMessage(
          title: title,
          description: context.l10n.seriesSaveVideoKeepOpen,
        ),
        DivineLinearProgressIndicator(
          value: value,
          minHeight: 6,
          borderRadius: BorderRadius.circular(3),
          color: context.vineColors.accentPositive,
          backgroundColor: context.vineColors.surfaceContainer,
        ),
      ],
    );
  }
}

/// How the work on a series' video ended, with what the creator can do next.
class SeriesVideoOutcome extends StatelessWidget {
  /// Creates a [SeriesVideoOutcome].
  const SeriesVideoOutcome({
    required this.icon,
    required this.iconColor,
    required this.title,
    required this.actions,
    this.description,
    super.key,
  });

  /// The picture over [title].
  final DivineIconName icon;

  /// The color of [icon].
  final Color iconColor;

  /// How it ended.
  final String title;

  /// What that means for the creator.
  final String? description;

  /// The buttons, the likeliest first.
  final List<Widget> actions;

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.stretch,
      spacing: 16,
      children: [
        ExcludeSemantics(
          child: DivineIcon(icon: icon, color: iconColor, size: 48),
        ),
        SeriesVideoMessage(title: title, description: description),
        Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          spacing: 8,
          children: actions,
        ),
      ],
    );
  }
}
