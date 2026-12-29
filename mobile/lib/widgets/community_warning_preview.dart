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
import 'package:openvine/utils/detached_future.dart';

/// Mounts [child] only when [video] can be previewed without a warning.
/// Keep all media, including the blurhash, inside [child].
class CommunityWarningPreview extends ConsumerWidget {
  const CommunityWarningPreview({
    required this.video,
    required this.placeholder,
    required this.child,
    this.warningBuilder,
    this.resolvedWarnings,
    super.key,
  });

  final VideoEvent video;
  final Widget placeholder;
  final Widget child;

  /// The full feed decision for grids that also check trusted labels and
  /// hashtags, used in place of the labels on [video]. Empty leaves only the
  /// community check. Other callers may have only raw creator labels.
  final List<String>? resolvedWarnings;

  /// Supplies the effective warning labels when a warning is known. An
  /// unresolved community lookup always uses the neutral [placeholder].
  final Widget Function(List<String> labels)? warningBuilder;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final warnings =
        resolvedWarnings ??
        (video.warnLabels.isNotEmpty ? video.warnLabels : null);
    if (warnings != null) {
      if (warnings.isNotEmpty) {
        return warningBuilder?.call(warnings) ?? placeholder;
      }
    } else {
      ref.watch(contentFilterVersionProvider);
      final filters = ref.watch(contentFilterServiceProvider);
      if (filters.getPreferenceForLabels(video.contentWarningLabels) !=
          ContentFilterPreference.show) {
        return warningBuilder?.call(video.contentWarningLabels) ?? placeholder;
      }
    }

    final enabled = ref.watch(
      isFeatureEnabledProvider(FeatureFlag.communityContentWarnings),
    );
    if (!enabled) return child;

    // Select only the service instance identity so unrelated notifyListeners()
    // calls on other videos do not rebuild every mounted grid tile.
    final labels = ref.watch(
      communityContentLabelServiceProvider.select((service) => service),
    );
    return _CheckedPreview(
      // A changed video or account must start with its own lookup and timer.
      key: ValueKey((video.id, labels)),
      video: video,
      placeholder: placeholder,
      warningBuilder: warningBuilder,
      child: child,
    );
  }
}

class _CheckedPreview extends ConsumerStatefulWidget {
  const _CheckedPreview({
    required this.video,
    required this.placeholder,
    required this.child,
    required this.warningBuilder,
    required super.key,
  });

  final VideoEvent video;
  final Widget placeholder;
  final Widget child;
  final Widget Function(List<String> labels)? warningBuilder;

  @override
  ConsumerState<_CheckedPreview> createState() => _CheckedPreviewState();
}

class _CheckedPreviewState extends ConsumerState<_CheckedPreview> {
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
    await ref
        .read(communityContentLabelServiceProvider)
        .prefetchPreview(widget.video, isMounted: () => mounted);
    if (!mounted) return;
    // A successful empty result deliberately doesn't notify the entire feed.
    setState(_watchExpiration);
  }

  void _watchExpiration() {
    if (_expiration?.isActive ?? false) return;
    final remaining = ref
        .read(communityContentLabelServiceProvider)
        .remainingValidity(widget.video);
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
    // Re-evaluate cached community warnings when the viewer changes their
    // content-filter preferences (e.g. warn -> show) even when the parent
    // grid tile skipped rebuilding.
    ref.watch(contentFilterVersionProvider);
    // Select only this video's raw cache state (pure Map read, no ref.read
    // inside select) so unrelated notifyListeners() on other videos do not
    // rebuild this tile.
    final cacheState = ref.watch(
      communityContentLabelServiceProvider.select(
        (service) => service.cacheStateFor(widget.video),
      ),
    );
    final warnings = ref
        .read(communityContentLabelServiceProvider)
        .warnLabelsFor(widget.video);
    if (warnings.isNotEmpty) {
      return widget.warningBuilder?.call(warnings.toList()) ??
          widget.placeholder;
    }
    if (!cacheState.complete) return widget.placeholder;
    return widget.child;
  }
}
