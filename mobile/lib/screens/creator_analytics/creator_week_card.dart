// ABOUTME: Owner-only weekly report in the creator analytics dashboard.
// ABOUTME: Replaces the report on account, visibility policy or data changes.

import 'dart:async';

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/creator_week/creator_week_cubit.dart';
import 'package:openvine/features/creator_analytics/creator_week_repository.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/auth_providers.dart';
import 'package:openvine/providers/curation_providers.dart';
import 'package:openvine/providers/repository_providers.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/providers/sticker_responses_filter_provider.dart';
import 'package:openvine/router/routes/video_routes.dart';
import 'package:openvine/screens/creator_analytics/analytics_widgets.dart';
import 'package:openvine/utils/detached_future.dart';

class CreatorWeekSection extends ConsumerStatefulWidget {
  const CreatorWeekSection({
    required this.owner,
    required this.catalog,
    required this.complete,
    required this.loadedAt,
    super.key,
  });

  final String owner;
  final List<VideoEvent> catalog;
  final bool complete;
  final DateTime loadedAt;

  @override
  ConsumerState<CreatorWeekSection> createState() => _CreatorWeekSectionState();
}

class _CreatorWeekSectionState extends ConsumerState<CreatorWeekSection>
    with AutomaticKeepAliveClientMixin {
  @override
  bool get wantKeepAlive => true;

  @override
  Widget build(BuildContext context) {
    super.build(context);
    ref.watch(currentAuthStateProvider);
    ref.watch(currentAccountActivationReceiptProvider);
    final auth = ref.watch(authServiceProvider);
    final owner = widget.owner;
    bool isOwner() =>
        owner.isNotEmpty &&
        auth.isAuthenticated &&
        auth.currentPublicKeyHex == owner;
    if (!isOwner()) return const SizedBox.shrink();
    final client = ref.watch(funnelcakeApiClientProvider);
    final responses = ref.watch(videoResponsesRepositoryProvider);
    final consent = ref.watch(remixConsentRepositoryProvider);
    final preferences = ref.watch(sharedPreferencesProvider);
    final filter = ref.watch(stickerResponsesFilterProvider);
    return BlocProvider(
      key: ValueKey((
        owner,
        widget.loadedAt,
        auth,
        client,
        responses,
        filter,
        consent,
        preferences,
      )),
      create: (_) {
        final cubit = CreatorWeekCubit(
          repository: CreatorWeekRepository(
            client: client,
            preferences: preferences,
            consentForVideo: consent?.consentForVideo,
            fetchRemixesOf: responses.fetchRemixesOf,
            filter: filter,
          ),
          owner: owner,
          isOwner: isOwner,
          loadedAt: widget.loadedAt,
          catalog: widget.catalog,
          complete: widget.complete,
        );
        unawaited(cubit.load());
        return cubit;
      },
      child: const CreatorWeekCard(),
    );
  }
}

class CreatorWeekCard extends StatelessWidget {
  const CreatorWeekCard({super.key});

  Future<void> _open(BuildContext context) async {
    final target = await context.read<CreatorWeekCubit>().verifyLatestRemix();
    if (!context.mounted || target == null) return;
    await VideoDetailRouteData(
      id: target.id,
      author: target.pubkey,
    ).push<void>(context);
  }

  @override
  Widget build(BuildContext context) {
    final report = context.watch<CreatorWeekCubit>().state;
    if (report.isEmpty) return const SizedBox.shrink();
    final l10n = context.l10n;
    final locale = Localizations.localeOf(context).toString();
    final date = DateFormat.MMMd(locale);
    final number = NumberFormat.decimalPattern(locale);
    Widget label(String text) => Text(
      text,
      style: VineTheme.bodyMediumFont(color: context.vineColors.primaryText),
    );
    return Padding(
      padding: const EdgeInsets.only(bottom: 16),
      child: AnalyticsCard(
        title: l10n.analyticsCreatorHighlights,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          spacing: 8,
          children: [
            if (report.week case final week?) ...[
              label(
                l10n.analyticsWeekRange(
                  date.format(week.start),
                  date.format(week.start.add(const Duration(days: 6))),
                ),
              ),
              Wrap(
                spacing: 16,
                runSpacing: 8,
                children: [
                  for (final (name, value) in [
                    (l10n.analyticsViews, week.views),
                    (l10n.analyticsUniqueViewers, week.viewers),
                    (l10n.analyticsWeeklyLoops, week.loops),
                    (l10n.analyticsWeeklyReactors, week.reactors),
                    (l10n.analyticsWeeklyCommenters, week.commenters),
                    (l10n.analyticsWeeklyReposters, week.reposters),
                  ])
                    label('$name · ${number.format(value)}'),
                ],
              ),
              label(l10n.analyticsWeeklyScope),
            ],
            for (final badge in report.achievements)
              label(switch (badge) {
                CreatorAchievement.tenViewers => l10n.analyticsFirstTen,
                CreatorAchievement.hundredLoops => l10n.analyticsHundredLoops,
              }),
            if (report.remixers > 0) ...[
              label(l10n.analyticsRemixers(number.format(report.remixers))),
              DivineButton(
                label: l10n.analyticsWatchRemix,
                type: DivineButtonType.secondary,
                size: DivineButtonSize.small,
                onPressed: () => runDetached(
                  _open(context),
                  'open verified remix',
                  logName: 'CreatorWeekCard',
                  category: LogCategory.ui,
                ),
              ),
            ],
            label(l10n.analyticsWeeklyTip),
          ],
        ),
      ),
    );
  }
}
