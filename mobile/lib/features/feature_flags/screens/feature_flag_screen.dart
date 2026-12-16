// ABOUTME: Settings screen for managing feature flag states and overrides
// ABOUTME: Provides UI for toggling flags, viewing descriptions, and resetting to defaults

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/constants/semantic_ids.dart';
import 'package:openvine/extensions/safe_pop_extension.dart';
import 'package:openvine/features/feature_flags/models/feature_flag.dart';
import 'package:openvine/features/feature_flags/providers/feature_flag_providers.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/environment_provider.dart';
import 'package:openvine/router/routes/minor_account_review_routes.dart';
import 'package:openvine/widgets/rounded_content_panel.dart';

class FeatureFlagScreen extends ConsumerWidget {
  const FeatureFlagScreen({super.key});

  static const routeName = 'feature-flags';
  static const subpath = 'feature-flags';
  static const path = '/settings/$subpath';
  static const fallbackPath = '/settings';

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final service = ref.watch(featureFlagServiceProvider);
    final state = ref.watch(featureFlagStateProvider);
    final showInternalFlags = ref.watch(isDeveloperModeEnabledProvider);
    final visibleFlags = FeatureFlag.values
        .where(
          (flag) =>
              service.isAvailable(flag) &&
              (!flag.isInternal || showInternalFlags),
        )
        .toList(growable: false);

    return Scaffold(
      backgroundColor: context.vineColors.nav,
      appBar: DiVineAppBar(
        title: context.l10n.featureFlagTitle,
        showBackButton: true,
        onBackPressed: () => context.safePop(fallback: fallbackPath),
        actions: [
          DiVineAppBarAction(
            icon: SvgIconSource(DivineIconName.arrowCounterClockwise.assetPath),
            onPressed: () async {
              await service.resetAllFlags();
            },
            tooltip: context.l10n.featureFlagResetAllTooltip,
            semanticLabel: context.l10n.featureFlagResetAllTooltip,
          ),
        ],
      ),
      body: RoundedContentPanel(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: ListView.builder(
              padding: .only(bottom: MediaQuery.viewPaddingOf(context).bottom),
              itemCount: visibleFlags.length,
              itemBuilder: (context, index) {
                final flag = visibleFlags[index];
                final isEnabled = state[flag] ?? false;

                // The switch row's own merge sits below the identifier, so
                // merge again here: one node then carries the identifier, the
                // tap and the on/off state the E2E flow asserts.
                return Column(
                  children: [
                    MergeSemantics(
                      child: Semantics(
                        identifier: flag == FeatureFlag.accountSwitching
                            ? SemanticIds.featureFlagAccountSwitching
                            : null,
                        toggled: isEnabled,
                        child: DivineSwitchTile(
                          title: flag.displayName,
                          subtitle: flag.description,
                          value: isEnabled,
                          onChanged: (value) async {
                            await service.setFlag(flag, value);
                          },
                        ),
                      ),
                    ),
                    if (flag == FeatureFlag.minorConsentInAppRecording &&
                        isEnabled)
                      Padding(
                        padding: const EdgeInsets.all(16),
                        child: DivineButton(
                          label: context.l10n.minorAccountReviewTitle,
                          expanded: true,
                          onPressed: () =>
                              const MinorAccountReviewWelcomeRouteData()
                                  .push<void>(context),
                        ),
                      ),
                  ],
                );
              },
            ),
          ),
        ),
      ),
    );
  }
}
