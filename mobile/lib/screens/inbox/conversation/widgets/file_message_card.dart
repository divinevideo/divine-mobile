// ABOUTME: Body of an encrypted file message Divine has no way to open: what
// ABOUTME: it is, and that it cannot be opened yet.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:openvine/l10n/l10n.dart';

/// What an encrypted photo or file shows in place of its message text, which
/// on the wire is the address of its encrypted file.
class FileMessageCard extends StatelessWidget {
  /// Creates a [FileMessageCard].
  const FileMessageCard({
    required this.isPhoto,
    required this.isOnSentFill,
    super.key,
  });

  /// Whether the file is a photo, rather than some other or an unknown type.
  final bool isPhoto;

  /// Whether the card sits on a sent bubble's fixed fill, whose ink is fixed
  /// too, rather than on a themed one.
  final bool isOnSentFill;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.vineColors;
    final ink = isOnSentFill ? VineTheme.whiteText : colors.onSurface;
    return Row(
      mainAxisSize: MainAxisSize.min,
      spacing: 12,
      children: [
        ExcludeSemantics(
          child: DivineIcon(
            icon: isPhoto ? DivineIconName.image : DivineIconName.file,
            color: ink,
          ),
        ),
        Flexible(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                isPhoto
                    ? l10n.inboxFileMessagePhoto
                    : l10n.inboxFileMessageFile,
                style: VineTheme.bodyMediumFont(color: ink),
              ),
              Text(
                l10n.inboxFileMessageUnopenable,
                style: VineTheme.bodySmallFont(
                  color: isOnSentFill ? ink : colors.onSurfaceMuted,
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}
