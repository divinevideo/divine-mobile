import 'package:app_update_repository/app_update_repository.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/app_update/app_update.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:url_launcher/url_launcher.dart';

/// A dismissible card that floats above the bottom navigation when a gentle
/// update is available.
class UpdateBanner extends StatelessWidget {
  /// Creates an [UpdateBanner].
  const UpdateBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return BlocSelector<
      AppUpdateBloc,
      AppUpdateState,
      ({String downloadUrl, String version})?
    >(
      selector: (state) {
        if (state.status != AppUpdateStatus.resolved) return null;
        if (state.urgency != UpdateUrgency.gentle) return null;
        final downloadUrl = state.downloadUrl;
        final version = state.latestVersion;
        if (downloadUrl == null || version == null) return null;
        return (downloadUrl: downloadUrl, version: version);
      },
      builder: (context, update) {
        if (update == null) return const SizedBox.shrink();
        return _UpdateCard(
          downloadUrl: update.downloadUrl,
          version: update.version,
        );
      },
    );
  }
}

class _UpdateCard extends StatelessWidget {
  const _UpdateCard({required this.downloadUrl, required this.version});

  static const double _maxWidth = 480;
  static const double _minHeight = 68;
  static const double _margin = 12;
  static const double _radius = 20;
  static const double _inlineActionMinWidth = 300;
  static const double _actionFontSize = 14;

  final String downloadUrl;
  final String version;

  @override
  Widget build(BuildContext context) {
    // The lime surface is the same in both appearances and is a light one, so
    // everything on it takes the light tokens.
    return Theme(
      data: VineTheme.lightTheme,
      child: Padding(
        padding: const EdgeInsets.all(_margin),
        child: ConstrainedBox(
          constraints: const BoxConstraints(
            maxWidth: _maxWidth,
            minHeight: _minHeight,
          ),
          child: DecoratedBox(
            decoration: const BoxDecoration(
              color: VineTheme.accentLime,
              borderRadius: BorderRadius.all(Radius.circular(_radius)),
              boxShadow: VineTheme.depth1,
            ),
            // The whole card opens the store. The button names the action for
            // screen readers, so this larger target stays out of semantics.
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              excludeFromSemantics: true,
              onTap: () => _launchUpdate(downloadUrl),
              child: Padding(
                padding: const EdgeInsetsDirectional.only(start: 8),
                child: LayoutBuilder(
                  builder: (context, constraints) {
                    // Leave room for the translated label and the dismiss
                    // target when the screen is narrow or the text is large.
                    final actionScale =
                        MediaQuery.textScalerOf(context)
                            .scale(_actionFontSize) /
                        _actionFontSize;
                    final inlineAction =
                        constraints.maxWidth >=
                        _inlineActionMinWidth * actionScale;
                    final action = DivineButton(
                      label: context.l10n.updateAction,
                      type: DivineButtonType.tertiary,
                      size: DivineButtonSize.tiny,
                      maxLines: inlineAction ? 1 : 3,
                      onPressed: () => _launchUpdate(downloadUrl),
                    );
                    return Column(
                      mainAxisSize: MainAxisSize.min,
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        Row(
                          children: [
                            const _ConfettiSticker(),
                            const SizedBox(width: 8),
                            Expanded(child: _UpdateMessage(version: version)),
                            if (inlineAction) ...[
                              const SizedBox(width: 8),
                              action,
                            ],
                            const _DismissButton(),
                          ],
                        ),
                        if (!inlineAction)
                          Padding(
                            padding: const EdgeInsetsDirectional.only(
                              end: 8,
                              bottom: 8,
                            ),
                            child: action,
                          ),
                      ],
                    );
                  },
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Future<void> _launchUpdate(String url) async {
    final uri = Uri.tryParse(url);
    if (uri != null) {
      await launchUrl(uri, mode: LaunchMode.externalApplication);
    }
  }
}

class _UpdateMessage extends StatelessWidget {
  const _UpdateMessage({required this.version});

  final String version;

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: MergeSemantics(
        child: Semantics(
          liveRegion: true,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                context.l10n.updateGentleTitle,
                style: VineTheme.titleSmallFont(color: colors.primaryText),
              ),
              Text(
                context.l10n.updateGentleBody(version),
                style: VineTheme.bodySmallFont(color: colors.primaryText),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The confetti cone: moving, or still when the user asked for less motion.
class _ConfettiSticker extends StatelessWidget {
  const _ConfettiSticker();

  static const double _size = 48;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: MediaQuery.disableAnimationsOf(context)
          ? const DivineSticker(
              sticker: DivineStickerName.confetti,
              size: _size,
            )
          : RepaintBoundary(
              child: Image.asset(
                'assets/animated_stickers/confetti_small.webp',
                width: _size,
                height: _size,
                fit: BoxFit.contain,
              ),
            ),
    );
  }
}

class _DismissButton extends StatelessWidget {
  const _DismissButton();

  @override
  Widget build(BuildContext context) {
    return IconButton(
      tooltip: context.l10n.commonClose,
      icon: DivineIcon(
        icon: DivineIconName.x,
        size: 18,
        color: context.vineColors.primaryText,
      ),
      onPressed: () =>
          context.read<AppUpdateBloc>().add(const AppUpdateDismissed()),
    );
  }
}
