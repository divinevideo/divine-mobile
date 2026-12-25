// ABOUTME: A tutorial's music credit: one quiet line that opens a small
// ABOUTME: sheet with the creator and the license, each linking out.

import 'package:divine_ui/divine_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/camera_tips/camera_tips_context.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/utils/external_link_launcher.dart';
import 'package:unified_logger/unified_logger.dart';

/// A tutorial's music credit.
///
/// A credit in the tutorials' shape is one muted line, the work, its author
/// and the license, that opens a small sheet with the creator, where the work
/// is published and its license, each linking out. Any other credit shows as
/// written.
class CameraTipsTutorialCredit extends StatelessWidget {
  const CameraTipsTutorialCredit({required this.credit, super.key});

  final TutorialCredit credit;

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    final style = VineTheme.bodySmallFont(color: colors.mutedText);
    final work = credit.work;
    final author = credit.author;
    if (work == null || author == null) {
      return Text(credit.text, style: style);
    }
    final line = [work, author, ?credit.license?.name].join(' · ');

    return MergeSemantics(
      child: Semantics(
        button: true,
        label: context.l10n.cameraTipsCreditMusicLabel(work, author),
        child: InkWell(
          onTap: () => runDetached(
            _showDetails(context, work: work, author: author),
            'show tutorial music credit',
            logName: 'CameraTipsTutorialCredit',
            category: LogCategory.ui,
          ),
          borderRadius: .circular(8),
          // The label above reads the credit in words.
          child: ExcludeSemantics(
            child: ConstrainedBox(
              constraints: const BoxConstraints(minHeight: 48),
              child: Row(
                spacing: 6,
                children: [
                  DivineIcon(
                    icon: .musicNotesSimple,
                    size: 16,
                    color: colors.mutedText,
                  ),
                  Expanded(
                    child: Text(
                      line,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: style,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _showDetails(
    BuildContext context, {
    required String work,
    required String author,
  }) {
    final l10n = context.l10n;
    final source = credit.source;
    final license = credit.license;
    return VineBottomSheet.show<void>(
      context: context,
      scrollable: false,
      title: Text(work, maxLines: 1, overflow: TextOverflow.ellipsis),
      children: [
        _CreditDetail(
          label: l10n.cameraTipsCreditCreatorLabel,
          value: source == null
              ? author
              : l10n.cameraTipsCreditCreatorOnSource(author, source.name),
          url: source?.url,
        ),
        if (license != null)
          _CreditDetail(
            label: l10n.cameraTipsCreditLicenseLabel,
            value: license.name,
            url: license.url,
          ),
        if (credit.isEdited) const _EditedNote(),
      ],
    );
  }
}

/// A labelled line of the credit sheet, opening [url] on tap when there is
/// one.
class _CreditDetail extends StatelessWidget {
  const _CreditDetail({
    required this.label,
    required this.value,
    required this.url,
  });

  final String label;
  final String value;
  final Uri? url;

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    final url = this.url;
    final content = ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 56),
      child: Padding(
        padding: const .symmetric(horizontal: 24, vertical: 8),
        child: Row(
          spacing: 12,
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: .start,
                spacing: 2,
                children: [
                  Text(
                    label,
                    style: VineTheme.labelSmallFont(color: colors.mutedText),
                  ),
                  Text(
                    value,
                    style: VineTheme.bodyLargeFont(color: colors.primaryText),
                  ),
                ],
              ),
            ),
            if (url != null)
              DivineIcon(
                icon: .arrowUpRight,
                size: 20,
                color: colors.secondaryText,
              ),
          ],
        ),
      ),
    );
    if (url == null) return MergeSemantics(child: content);
    return MergeSemantics(
      child: Semantics(
        link: true,
        child: InkWell(
          onTap: () => runDetached(
            openExternalLink(context, url.toString()),
            'open tutorial credit link',
            logName: 'CameraTipsTutorialCredit',
            category: LogCategory.ui,
          ),
          child: content,
        ),
      ),
    );
  }
}

class _EditedNote extends StatelessWidget {
  const _EditedNote();

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const .fromLTRB(24, 4, 24, 16),
      child: Text(
        context.l10n.cameraTipsCreditEdited,
        style: VineTheme.bodySmallFont(color: context.vineColors.mutedText),
      ),
    );
  }
}
