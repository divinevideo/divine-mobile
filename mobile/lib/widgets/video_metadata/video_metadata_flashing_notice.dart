// ABOUTME: Tells the creator on Post details that their video flashes fast
// ABOUTME: enough to need a flashing lights warning, and that it was added.

import 'dart:async';

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/video_editor_provider.dart';

/// Says that the video flashes beyond WCAG 2.3.1 and now carries a flashing
/// lights warning, once the flash check of the final render found it.
///
/// The check runs while the creator fills in the details, so the notice can
/// appear after the screen does. Renders nothing while the render is not
/// known to flash.
class VideoMetadataFlashingNotice extends ConsumerWidget {
  /// Creates the notice, laid out with [padding] only while it is visible.
  const VideoMetadataFlashingNotice({
    this.padding = const EdgeInsets.symmetric(horizontal: 16),
    super.key,
  });

  /// Space around the notice. Not applied while nothing is shown, so the
  /// hidden notice costs the surrounding layout nothing.
  final EdgeInsetsGeometry padding;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final flashes = ref.watch(
      videoEditorProvider.select(
        (s) => s.finalRenderedClip?.flashCheck?.flashes ?? false,
      ),
    );
    if (!flashes) return const SizedBox.shrink();

    return Padding(padding: padding, child: const _FlashingNotice());
  }
}

class _FlashingNotice extends StatefulWidget {
  const _FlashingNotice();

  @override
  State<_FlashingNotice> createState() => _FlashingNoticeState();
}

class _FlashingNoticeState extends State<_FlashingNotice> {
  @override
  void initState() {
    super.initState();
    // The notice appears on a state change, not a route push, so screen
    // readers get no signal of their own.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      final l10n = context.l10n;
      unawaited(
        SemanticsService.sendAnnouncement(
          View.of(context),
          '${l10n.videoMetadataFlashingNoticeTitle}. '
          '${l10n.videoMetadataFlashingNoticeMessage}',
          Directionality.of(context),
        ),
      );
    });
  }

  @override
  Widget build(BuildContext context) => DivineInfoCard(
    tone: .warning,
    icon: .warning,
    title: context.l10n.videoMetadataFlashingNoticeTitle,
    message: context.l10n.videoMetadataFlashingNoticeMessage,
  );
}
