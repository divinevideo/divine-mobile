// ABOUTME: Covers video previews that cannot show the player's warning overlay.
// ABOUTME: Waits for a fresh community label result when warnings are enabled.

import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:models/models.dart';
import 'package:openvine/features/feature_flags/models/feature_flag.dart';
import 'package:openvine/features/feature_flags/providers/feature_flag_providers.dart';
import 'package:openvine/models/content_filter_preference.dart';
import 'package:openvine/providers/community_content_label_provider.dart';
import 'package:openvine/providers/moderation_providers.dart';
import 'package:openvine/services/community_content_label_service.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:unified_logger/unified_logger.dart';

/// Mounts [child] only when [video] can be previewed without a warning.
/// Keep all media, including the blurhash, inside [child].
class CommunityWarningPreview extends ConsumerWidget {
  const CommunityWarningPreview({
    required this.video,
    required this.placeholder,
    required this.child,
    super.key,
  });

  final VideoEvent video;
  final Widget placeholder;
  final Widget child;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (video.warnLabels.isNotEmpty) return placeholder;
    ref.watch(contentFilterVersionProvider);
    final filters = ref.watch(contentFilterServiceProvider);
    if (filters.getPreferenceForLabels(video.contentWarningLabels) !=
        ContentFilterPreference.show) {
      return placeholder;
    }

    final enabled = ref.watch(
      isFeatureEnabledProvider(FeatureFlag.communityContentWarnings),
    );
    if (!enabled) return child;

    final labels = ref.watch(communityContentLabelServiceProvider);
    return _CheckedPreview(
      // A changed video or account must start with its own lookup and timer.
      key: ValueKey((video.id, labels)),
      video: video,
      labels: labels,
      placeholder: placeholder,
      child: child,
    );
  }
}

class _CheckedPreview extends StatefulWidget {
  const _CheckedPreview({
    required this.video,
    required this.labels,
    required this.placeholder,
    required this.child,
    required super.key,
  });

  final VideoEvent video;
  final CommunityContentLabelService labels;
  final Widget placeholder;
  final Widget child;

  @override
  State<_CheckedPreview> createState() => _CheckedPreviewState();
}

class _CheckedPreviewState extends State<_CheckedPreview> {
  Timer? _expiration;

  @override
  void initState() {
    super.initState();
    _check();
  }

  @override
  void didUpdateWidget(_CheckedPreview oldWidget) {
    super.didUpdateWidget(oldWidget);
    // Another surface can populate a previously unavailable result.
    _watchExpiration();
  }

  void _check() {
    runDetached(
      _refresh(),
      'check community warnings for a video preview',
      logName: 'CommunityWarningPreview',
      category: LogCategory.ui,
    );
  }

  Future<void> _refresh() async {
    await widget.labels.prefetch(widget.video);
    if (!mounted) return;
    // A successful empty result deliberately doesn't notify the entire feed.
    setState(_watchExpiration);
  }

  void _watchExpiration() {
    if (_expiration?.isActive ?? false) return;
    final remaining = widget.labels.remainingValidity(widget.video);
    if (remaining == null) return;
    _expiration = Timer(remaining, () {
      setState(() {});
      _check();
    });
  }

  @override
  void dispose() {
    _expiration?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.labels.warnLabelsFor(widget.video).isNotEmpty ||
        widget.labels.remainingValidity(widget.video) == null) {
      return widget.placeholder;
    }
    return widget.child;
  }
}
