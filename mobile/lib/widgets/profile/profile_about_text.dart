// ABOUTME: A profile's bio, collapsed to a few lines with Show more/less.

import 'package:divine_ui/divine_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/widgets/linkified_text/linkified_text_widgets.dart';

/// About/bio text display with expandable "Show more/less" functionality.
class ProfileAboutText extends StatefulWidget {
  /// Creates the bio for [about].
  const ProfileAboutText({required this.about, super.key});

  /// The bio as its author wrote it.
  final String about;

  /// Maximum lines to show when collapsed.
  static const int _collapsedMaxLines = 3;

  @override
  State<ProfileAboutText> createState() => _ProfileAboutTextState();
}

class _ProfileAboutTextState extends State<ProfileAboutText> {
  bool _isExpanded = false;
  bool _needsExpansion = false;

  @override
  Widget build(BuildContext context) {
    final textStyle = VineTheme.bodyMediumFont(
      color: context.vineColors.onSurfaceVariant,
    );

    return LayoutBuilder(
      builder: (context, constraints) {
        // Measure if text exceeds max lines
        final textSpan = TextSpan(text: widget.about, style: textStyle);
        final textPainter = TextPainter(
          text: textSpan,
          maxLines: ProfileAboutText._collapsedMaxLines,
          textDirection: TextDirection.ltr,
        )..layout(maxWidth: constraints.maxWidth);

        _needsExpansion = textPainter.didExceedMaxLines;

        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (_isExpanded)
              SelectableLinkifiedText(text: widget.about, style: textStyle)
            else
              LinkifiedText(
                text: widget.about,
                style: textStyle,
                maxLines: ProfileAboutText._collapsedMaxLines,
                overflow: TextOverflow.ellipsis,
              ),
            if (_needsExpansion)
              Semantics(
                container: true,
                button: true,
                child: GestureDetector(
                  onTap: () => setState(() => _isExpanded = !_isExpanded),
                  child: Padding(
                    padding: const EdgeInsets.only(top: 4),
                    child: Text(
                      _isExpanded
                          ? context.l10n.profileShowLess
                          : context.l10n.profileShowMore,
                      style: VineTheme.bodySmallFont(
                        color: context.vineColors.accentPositive,
                      ),
                    ),
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
