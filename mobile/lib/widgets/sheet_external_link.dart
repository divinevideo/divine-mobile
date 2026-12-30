// ABOUTME: A link inside a bottom sheet that reports a failed launch in place,
// ABOUTME: because a snackbar would open underneath the sheet.

import 'dart:async';

import 'package:divine_ui/divine_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/utils/launch_external_url.dart';
import 'package:url_launcher/url_launcher.dart';

/// Builds a link to [url] and shows a notice below it when no app can open it.
class SheetExternalLink extends StatefulWidget {
  /// Creates a link to [url], drawn by [builder].
  const SheetExternalLink({
    required this.url,
    required this.builder,
    this.mode = LaunchMode.externalApplication,
    super.key,
  });

  /// The address to open.
  final String url;

  /// How [url] opens.
  final LaunchMode mode;

  /// Draws the link; call `open` when it is tapped.
  final Widget Function(BuildContext context, VoidCallback open) builder;

  @override
  State<SheetExternalLink> createState() => _SheetExternalLinkState();
}

class _SheetExternalLinkState extends State<SheetExternalLink> {
  bool _failed = false;

  Future<void> _open() async {
    if (_failed) setState(() => _failed = false);
    final opened = await launchExternalUrl(
      Uri.parse(widget.url),
      mode: widget.mode,
    );
    if (!opened && mounted) setState(() => _failed = true);
  }

  @override
  Widget build(BuildContext context) {
    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      spacing: 8,
      children: [
        widget.builder(context, () => unawaited(_open())),
        if (_failed) const LinkLaunchFailedNotice(),
      ],
    );
  }
}

/// Says that a website could not be opened.
class LinkLaunchFailedNotice extends StatelessWidget {
  /// Creates the notice.
  const LinkLaunchFailedNotice({super.key});

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    return Semantics(
      liveRegion: true,
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: colors.errorContainer,
          borderRadius: BorderRadius.circular(12),
        ),
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            spacing: 8,
            children: [
              Padding(
                padding: const EdgeInsets.only(top: 1),
                child: DivineIcon(
                  icon: DivineIconName.info,
                  size: 16,
                  color: colors.onErrorContainer,
                ),
              ),
              Expanded(
                child: Text(
                  context.l10n.profileCouldNotOpenWebsite,
                  style: VineTheme.bodySmallFont(
                    color: colors.onErrorContainer,
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
