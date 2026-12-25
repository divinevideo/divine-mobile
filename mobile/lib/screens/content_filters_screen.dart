// ABOUTME: Per-category content filter settings screen with Show/Warn/Hide controls
// ABOUTME: Grouped cards with an icon control per content category

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/content_filters/content_filters_cubit.dart';
import 'package:openvine/blocs/content_filters/content_filters_state.dart';
import 'package:openvine/constants/text_scale_limits.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/l10n/localized_content_label_name.dart';
import 'package:openvine/models/content_label.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/protected_minor_providers.dart';
import 'package:openvine/router/route_paths.dart';
import 'package:openvine/screens/settings/search/settings_search_item.dart';
import 'package:openvine/services/content_filter_service.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/utils/nsfw_storefront_policy.dart';
import 'package:openvine/widgets/branded_loading_indicator.dart';
import 'package:openvine/widgets/rounded_content_panel.dart';
import 'package:openvine/widgets/settings/settings_card.dart';
import 'package:unified_logger/unified_logger.dart';

/// Page: bridges the filter + age services into [ContentFiltersCubit].
class ContentFiltersScreen extends ConsumerWidget {
  const ContentFiltersScreen({super.key});

  static const routeName = 'content-filters';
  static const String path = RoutePaths.contentFilters;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final contentFilterService = ref.watch(contentFilterServiceProvider);
    final ageVerificationService = ref.watch(ageVerificationServiceProvider);
    final isProtectedMinor = ref.watch(isProtectedMinorProvider);
    return BlocProvider(
      // Both are moderation services that can be rebuilt; re-key so the Cubit
      // reloads with fresh instances rather than operating on stale ones.
      key: ValueKey((contentFilterService, ageVerificationService)),
      create: (_) {
        final cubit = ContentFiltersCubit(
          contentFilterService: contentFilterService,
          ageVerificationService: ageVerificationService,
        );
        runDetached(
          cubit.load(),
          'load content filter preferences',
          logName: 'ContentFiltersScreen',
          category: LogCategory.ui,
        );
        return cubit;
      },
      child: ContentFiltersView(isProtectedMinor: isProtectedMinor),
    );
  }
}

/// View: renders the per-category filter controls from the Cubit state.
class ContentFiltersView extends StatelessWidget {
  @visibleForTesting
  const ContentFiltersView({this.isProtectedMinor = false, super.key});

  final bool isProtectedMinor;

  static const List<ContentLabel> _adultLabels = [
    ContentLabel.nudity,
    ContentLabel.sexual,
  ];

  static const List<ContentLabel> _substanceLabels = [
    ContentLabel.alcohol,
    ContentLabel.tobacco,
    ContentLabel.drugs,
  ];

  static const List<ContentLabel> _otherLabels = [
    ContentLabel.profanity,
    ContentLabel.flashingLights,
    ContentLabel.gambling,
    ContentLabel.spoiler,
    ContentLabel.misleading,
    ContentLabel.other,
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: DiVineAppBar(
        title: context.l10n.contentPreferencesContentFilters,
        showBackButton: true,
        onBackPressed: context.pop,
      ),
      backgroundColor: context.vineColors.nav,
      body: RoundedContentPanel(
        child: Align(
          alignment: Alignment.topCenter,
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: BlocBuilder<ContentFiltersCubit, ContentFiltersState>(
              builder: (context, state) {
                if (state.status != ContentFiltersStatus.ready) {
                  return const Center(child: BrandedLoadingIndicator(size: 60));
                }
                final cubit = context.read<ContentFiltersCubit>();
                return ListView(
                  padding: .fromLTRB(
                    16,
                    16,
                    16,
                    32 + MediaQuery.viewPaddingOf(context).bottom,
                  ),
                  children: [
                    if (state.isAgeVerified || isProtectedMinor)
                      const _FilterKey()
                    else
                      const _AgeGateCard(),
                    if (usesWebOnlyNsfwControls)
                      const _WebManagedNsfwNotice()
                    else
                      _CategoryGroup(
                        title: context.l10n.contentFiltersAdultContent,
                        labels: _adultLabels,
                        state: state,
                        onChanged: cubit.setPreference,
                      ),
                    _CategoryGroup(
                      title: context.l10n.contentFiltersSubstances,
                      labels: _substanceLabels,
                      state: state,
                      onChanged: cubit.setPreference,
                    ),
                    _CategoryGroup(
                      title: context.l10n.contentFiltersOther,
                      labels: _otherLabels,
                      state: state,
                      onChanged: cubit.setPreference,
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

/// The order the choices are shown in.
const List<ContentFilterPreference> _choices = [
  ContentFilterPreference.show,
  ContentFilterPreference.warn,
  ContentFilterPreference.hide,
];

/// How each choice looks and reads.
extension on ContentFilterPreference {
  DivineIconName get icon => switch (this) {
    ContentFilterPreference.show => DivineIconName.eye,
    ContentFilterPreference.warn => DivineIconName.warning,
    ContentFilterPreference.hide => DivineIconName.eyeSlash,
  };

  String label(AppLocalizations l10n) => switch (this) {
    ContentFilterPreference.show => l10n.contentFiltersShow,
    ContentFilterPreference.warn => l10n.contentFiltersWarn,
    ContentFilterPreference.hide => l10n.contentFiltersFilterOut,
  };

  String description(AppLocalizations l10n) => switch (this) {
    ContentFilterPreference.show => l10n.contentFiltersShowDescription,
    ContentFilterPreference.warn => l10n.contentFiltersWarnDescription,
    ContentFilterPreference.hide => l10n.contentFiltersFilterOutDescription,
  };
}

/// Explains the three icons every filter below uses.
class _FilterKey extends StatelessWidget {
  const _FilterKey();

  @override
  Widget build(BuildContext context) {
    return SettingsCard(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 16),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          for (final preference in _choices)
            Expanded(child: _FilterKeyEntry(preference: preference)),
        ],
      ),
    );
  }
}

class _FilterKeyEntry extends StatelessWidget {
  const _FilterKeyEntry({required this.preference});

  final ContentFilterPreference preference;

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 4),
        child: Column(
          children: [
            SettingsIconTile(
              icon: preference.icon,
              color: colors.accentPositive,
            ),
            const SizedBox(height: 8),
            Text(
              preference.label(context.l10n),
              textAlign: TextAlign.center,
              style: VineTheme.titleSmallFont(color: colors.primaryText),
            ),
            const SizedBox(height: 2),
            Text(
              preference.description(context.l10n),
              textAlign: TextAlign.center,
              style: VineTheme.bodySmallFont(color: colors.secondaryText),
            ),
          ],
        ),
      ),
    );
  }
}

class _WebManagedNsfwNotice extends StatelessWidget {
  const _WebManagedNsfwNotice();

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SettingsCardHeader(context.l10n.contentFiltersAdultContent),
        SettingsCard(
          padding: const EdgeInsets.all(16),
          child: Row(
            spacing: 16,
            children: [
              SettingsIconTile(
                icon: DivineIconName.globe,
                color: context.vineColors.onSurfaceVariant,
              ),
              Expanded(
                child: Text(
                  context.l10n.contentFiltersWebManagedNsfwMessage,
                  style: VineTheme.bodyMediumFont(
                    color: context.vineColors.secondaryText,
                  ),
                ),
              ),
            ],
          ),
        ),
      ],
    );
  }
}

/// Says why some filters are locked, and takes the person to the setting that
/// unlocks them.
class _AgeGateCard extends StatelessWidget {
  const _AgeGateCard();

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    return SettingsCard(
      padding: const EdgeInsets.all(20),
      child: Column(
        spacing: 16,
        children: [
          SettingsCardIntro(
            icon: DivineIconName.lockSimple,
            title: l10n.contentFiltersAgeGateTitle,
            body: l10n.contentFiltersAgeGateBody,
          ),
          DivineButton(
            label: l10n.contentFiltersAgeGateOpenSettings(
              l10n.settingsContentSafetyTitle,
            ),
            expanded: true,
            onPressed: () => runDetached(
              _openContentSafety(context),
              'open content safety settings',
              logName: 'ContentFiltersScreen',
              category: LogCategory.ui,
            ),
          ),
        ],
      ),
    );
  }

  Future<void> _openContentSafety(BuildContext context) async {
    await context.push(
      SettingsSearchItem.safetySettingsAgeConfirmation.location,
    );
    if (!context.mounted) return;
    // The filter service announces changed filters, not a changed age gate.
    context.read<ContentFiltersCubit>().refresh();
  }
}

class _CategoryGroup extends StatelessWidget {
  const _CategoryGroup({
    required this.title,
    required this.labels,
    required this.state,
    required this.onChanged,
  });

  final String title;
  final List<ContentLabel> labels;
  final ContentFiltersState state;
  final Future<void> Function(
    ContentLabel label,
    ContentFilterPreference preference,
  )
  onChanged;

  @override
  Widget build(BuildContext context) {
    return MediaQuery.withClampedTextScaling(
      maxScaleFactor: fixedRowTextScaleLimit,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SettingsCardHeader(title),
          SettingsCard(
            child: Column(
              children: [
                for (final (index, label) in labels.indexed) ...[
                  if (index > 0) const SettingsCardDivider(),
                  _ContentFilterRow(
                    label: label,
                    preference: state.preferenceFor(label),
                    locked: state.isLabelLocked(label),
                    onChanged: (preference) {
                      runDetached(
                        onChanged(label, preference),
                        'save content filter preference',
                        logName: 'ContentFiltersScreen',
                        category: LogCategory.ui,
                      );
                    },
                  ),
                ],
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _ContentFilterRow extends StatelessWidget {
  _ContentFilterRow({
    required this.label,
    required this.preference,
    required this.locked,
    required this.onChanged,
  }) : super(key: ValueKey('content-filter-${label.value}'));

  final ContentLabel label;
  final ContentFilterPreference preference;
  final bool locked;
  final ValueChanged<ContentFilterPreference> onChanged;

  @override
  Widget build(BuildContext context) {
    return ConstrainedBox(
      constraints: const BoxConstraints(minHeight: 68),
      child: locked
          ? _LockedFilter(label: label, preference: preference)
          : _ChangeableFilter(
              label: label,
              preference: preference,
              onChanged: onChanged,
            ),
    );
  }
}

/// A filter the age gate holds: its value and a lock, with nothing to tap.
class _LockedFilter extends StatelessWidget {
  const _LockedFilter({required this.label, required this.preference});

  final ContentLabel label;
  final ContentFilterPreference preference;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final muted = context.vineColors.mutedText;
    return MergeSemantics(
      child: Semantics(
        enabled: false,
        child: Padding(
          padding: const EdgeInsets.all(16),
          child: Row(
            spacing: 12,
            children: [
              Expanded(
                child: Text(
                  localizedContentLabelName(l10n, label),
                  style: VineTheme.titleMediumFont(color: muted),
                ),
              ),
              Text(
                preference.label(l10n),
                style: VineTheme.bodyMediumFont(color: muted),
              ),
              DivineIcon(
                icon: DivineIconName.lockSimple,
                size: 18,
                color: muted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}

class _ChangeableFilter extends StatelessWidget {
  const _ChangeableFilter({
    required this.label,
    required this.preference,
    required this.onChanged,
  });

  final ContentLabel label;
  final ContentFilterPreference preference;
  final ValueChanged<ContentFilterPreference> onChanged;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.vineColors;
    final name = localizedContentLabelName(l10n, label);
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(16, 10, 10, 10),
      child: Row(
        spacing: 12,
        children: [
          Expanded(
            // The control beside it announces both the name and the choice.
            child: ExcludeSemantics(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                spacing: 2,
                children: [
                  Text(
                    name,
                    style: VineTheme.titleMediumFont(color: colors.primaryText),
                  ),
                  Text(
                    preference.label(l10n),
                    style: VineTheme.bodySmallFont(color: colors.secondaryText),
                  ),
                ],
              ),
            ),
          ),
          DivineSegmentedControl<ContentFilterPreference>(
            semanticLabel: name,
            size: DivineSegmentedControlSize.small,
            style: DivineSegmentedControlStyle.filled,
            segments: [
              for (final choice in _choices)
                DivineSegment(
                  value: choice,
                  label: choice.label(l10n),
                  icon: choice.icon,
                ),
            ],
            selected: preference,
            onChanged: onChanged,
          ),
        ],
      ),
    );
  }
}
