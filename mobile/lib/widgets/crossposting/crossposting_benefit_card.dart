// ABOUTME: Benefit-forward CTA shown in crossposting settings when nothing
// ABOUTME: is connected yet, routing to native OAuth or the web fallback.

import 'dart:async';

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openvine/blocs/crossposting_settings/crossposting_settings_cubit.dart';
import 'package:openvine/features/crossposting/crossposting_analytics.dart';
import 'package:openvine/features/crossposting/crossposting_navigation.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/analytics_providers.dart';
import 'package:openvine/repositories/crossposting_repository.dart';
import 'package:openvine/widgets/crossposting/crossposting_platform_icon.dart';
import 'package:openvine/widgets/settings/settings_card.dart';

/// Encourages a creator with no connected platform to connect one.
class CrosspostingBenefitCard extends ConsumerStatefulWidget {
  const CrosspostingBenefitCard({
    required this.platform,
    this.busy = false,
    this.connecting = false,
    super.key,
  });

  final CrosspostingPlatform platform;

  /// Whether another action is under way, which holds the button.
  final bool busy;

  /// Whether that action is connecting [platform].
  final bool connecting;

  @override
  ConsumerState<CrosspostingBenefitCard> createState() =>
      _CrosspostingBenefitCardState();
}

class _CrosspostingBenefitCardState
    extends ConsumerState<CrosspostingBenefitCard> {
  @override
  void initState() {
    super.initState();
    unawaited(
      logCrosspostCtaShown(
        ref.read(analyticsEventSinkProvider),
        surface: CrosspostCtaSurface.settings,
        cta: CrosspostCta.connect,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    return SettingsCard(
      padding: const EdgeInsets.fromLTRB(20, 28, 20, 20),
      child: Column(
        children: [
          _DivineToPlatform(platform: widget.platform),
          const SizedBox(height: 20),
          Text(
            context.l10n.crosspostingBenefitTitle,
            textAlign: TextAlign.center,
            style: VineTheme.titleLargeFont(color: colors.primaryText),
          ),
          const SizedBox(height: 8),
          Text(
            context.l10n.crosspostingBenefitBody,
            textAlign: TextAlign.center,
            style: VineTheme.bodyMediumFont(color: colors.secondaryText),
          ),
          const SizedBox(height: 20),
          DivineButton(
            label: context.l10n.crosspostingBenefitConnect(
              widget.platform.displayName,
            ),
            expanded: true,
            isLoading: widget.connecting,
            onPressed: widget.busy
                ? null
                : () => unawaited(_connect(context, ref)),
          ),
        ],
      ),
    );
  }

  Future<void> _connect(BuildContext context, WidgetRef ref) async {
    unawaited(
      logCrosspostCtaTapped(
        ref.read(analyticsEventSinkProvider),
        surface: CrosspostCtaSurface.settings,
        cta: CrosspostCta.connect,
      ),
    );
    final container = ProviderScope.containerOf(context, listen: false);
    if (await openCrosspostingWebSetupIfRequired(container)) return;
    if (!context.mounted) return;
    unawaited(
      context.read<CrosspostingSettingsCubit>().connect(widget.platform),
    );
  }
}

/// Divine's mark, a trail of dots, and the platform's logo.
class _DivineToPlatform extends StatelessWidget {
  const _DivineToPlatform({required this.platform});

  final CrosspostingPlatform platform;

  static const double _tileSize = 64;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: Row(
        mainAxisAlignment: MainAxisAlignment.center,
        spacing: 12,
        children: [
          Container(
            width: _tileSize,
            height: _tileSize,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              color: VineTheme.vineGreen,
              borderRadius: BorderRadius.circular(_tileSize * 0.36),
            ),
            child: const DivineIcon(
              icon: DivineIconName.divineMark,
              size: 34,
              color: VineTheme.onPrimaryButton,
            ),
          ),
          for (final opacity in const [0.35, 0.65, 1.0])
            Container(
              width: 6,
              height: 6,
              decoration: BoxDecoration(
                color: VineTheme.vineGreen.withValues(alpha: opacity),
                shape: BoxShape.circle,
              ),
            ),
          SettingsIconTile(icon: platform.icon, size: _tileSize),
        ],
      ),
    );
  }
}
