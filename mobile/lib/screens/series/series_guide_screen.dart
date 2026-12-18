// ABOUTME: A creator's guide to series, reached from the Series tab in Library.
// ABOUTME: Explains visibility, episode order and the difference between a draft and a post.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/extensions/safe_pop_extension.dart';
import 'package:openvine/features/feature_flags/models/feature_flag.dart';
import 'package:openvine/features/feature_flags/providers/feature_flag_providers.dart';
import 'package:openvine/l10n/l10n.dart';

/// How to start a series and keep adding episodes.
class SeriesGuideScreen extends ConsumerWidget {
  const SeriesGuideScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final colors = context.vineColors;
    return Scaffold(
      backgroundColor: colors.surface,
      appBar: DiVineAppBar(
        title: l10n.librarySeriesGuideTitle,
        showBackButton: true,
        backButtonSemanticLabel: l10n.commonBack,
        onBackPressed: context.safePop,
      ),
      body: SafeArea(
        child: Center(
          child: ConstrainedBox(
            constraints: const BoxConstraints(maxWidth: 600),
            child: ListView(
              padding: const EdgeInsets.all(20),
              children: [
                Text(
                  l10n.librarySeriesIntro,
                  style: VineTheme.headlineSmallFont(color: colors.onSurface),
                ),
                _Section(
                  DivineIconName.plus,
                  l10n.videoSeriesNewSeries,
                  l10n.librarySeriesVisibility,
                ),
                _Section(
                  DivineIconName.listNumbers,
                  l10n.seriesAddEpisodesAction,
                  l10n.librarySeriesAddHelp,
                ),
                _Section(
                  DivineIconName.filmSlate,
                  l10n.videoMetadataPostDetailsTitle,
                  l10n.librarySeriesPostHelp,
                ),
                _Section(
                  DivineIconName.listChecks,
                  l10n.seriesManageEpisodesTitle,
                  ref.watch(
                        isFeatureEnabledProvider(
                          FeatureFlag.manageSeriesEpisodes,
                        ),
                      )
                      ? '${l10n.librarySeriesOrderHelp}\n\n${l10n.librarySeriesManageHelp}'
                      : l10n.librarySeriesManageHelp,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _Section extends StatelessWidget {
  const _Section(this.icon, this.title, this.body);

  final DivineIconName icon;
  final String title;
  final String body;

  @override
  Widget build(BuildContext context) {
    final colors = context.vineColors;
    return Padding(
      padding: const EdgeInsets.only(top: 24),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        spacing: 8,
        children: [
          Row(
            spacing: 10,
            children: [
              DivineIcon(icon: icon, color: colors.accentPositive),
              Expanded(
                child: Semantics(
                  header: true,
                  child: Text(
                    title,
                    style: VineTheme.titleLargeFont(color: colors.onSurface),
                  ),
                ),
              ),
            ],
          ),
          Text(
            body,
            style: VineTheme.bodyLargeFont(color: colors.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}
