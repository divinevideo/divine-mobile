// ABOUTME: Encourages switching a connected platform to automatic
// ABOUTME: crossposting, with an honest forward-looking-only qualifier.

import 'dart:async';

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:openvine/blocs/crossposting_settings/crossposting_settings_cubit.dart';
import 'package:openvine/features/crossposting/crossposting_analytics.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/analytics_providers.dart';
import 'package:openvine/repositories/crossposting_repository.dart';
import 'package:openvine/widgets/settings/settings_card.dart';

/// Promotes automatic mode for a connected platform currently off or manual.
class CrosspostingAutoCard extends ConsumerStatefulWidget {
  const CrosspostingAutoCard({required this.platform, super.key});

  final CrosspostingPlatform platform;

  @override
  ConsumerState<CrosspostingAutoCard> createState() =>
      _CrosspostingAutoCardState();
}

class _CrosspostingAutoCardState extends ConsumerState<CrosspostingAutoCard> {
  @override
  void initState() {
    super.initState();
    unawaited(
      logCrosspostCtaShown(
        ref.read(analyticsEventSinkProvider),
        surface: CrosspostCtaSurface.settings,
        cta: CrosspostCta.automaticMode,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return SettingsCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        spacing: 16,
        children: [
          SettingsCardIntro(
            icon: DivineIconName.arrowsClockwise,
            title: context.l10n.crosspostingAutoTitle,
            body: context.l10n.crosspostingAutoBody(
              widget.platform.displayName,
            ),
          ),
          DivineButton(
            label: context.l10n.crosspostingAutoEnable,
            expanded: true,
            onPressed: () => _enableAutomatic(context, ref),
          ),
        ],
      ),
    );
  }

  void _enableAutomatic(BuildContext context, WidgetRef ref) {
    unawaited(
      logCrosspostCtaTapped(
        ref.read(analyticsEventSinkProvider),
        surface: CrosspostCtaSurface.settings,
        cta: CrosspostCta.automaticMode,
      ),
    );
    unawaited(
      context.read<CrosspostingSettingsCubit>().setMode(
        widget.platform,
        CrosspostingMode.automatic,
      ),
    );
  }
}
