// ABOUTME: The list info sheet includes the name, description and visibility.
// ABOUTME: Series also offer a cover and default episode tags.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/curated_list_info/curated_list_info_cubit.dart';
import 'package:openvine/extensions/modal_pop_extension.dart';
import 'package:openvine/features/feature_flags/models/feature_flag.dart';
import 'package:openvine/features/feature_flags/providers/feature_flag_providers.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/widgets/curated_list_recovery_read_only_notice.dart';
import 'package:openvine/widgets/list_info_sheet/list_info_cover_row.dart';
import 'package:openvine/widgets/list_info_sheet/list_info_failure_message.dart';
import 'package:openvine/widgets/list_info_sheet/list_info_fields.dart';
import 'package:openvine/widgets/list_info_sheet/list_info_recovery_pending_message.dart';
import 'package:openvine/widgets/list_info_sheet/list_info_row_divider.dart';
import 'package:openvine/widgets/series/continuous_playback_switch_tile.dart';
import 'package:unified_logger/unified_logger.dart';

/// The form inside the list info sheet.
///
/// Owns the text controllers so they outlive the sheet's exit animation: the
/// route keeps rebuilding its subtree on the way out. Every value the form
/// holds lives in [CuratedListInfoCubit]; the controllers only carry it to
/// and from the fields.
class ListInfoForm extends StatefulWidget {
  /// Creates the form.
  const ListInfoForm({super.key, this.isSeries = false});

  /// Whether the list being edited is a series, which the copy names as such.
  final bool isSeries;

  @override
  State<ListInfoForm> createState() => _ListInfoFormState();
}

class _ListInfoFormState extends State<ListInfoForm> {
  late final TextEditingController _nameController;
  late final TextEditingController _descriptionController;

  @override
  void initState() {
    super.initState();
    final state = context.read<CuratedListInfoCubit>().state;
    _nameController = TextEditingController(text: state.name);
    _descriptionController = TextEditingController(text: state.description);
  }

  @override
  void dispose() {
    _nameController.dispose();
    _descriptionController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final isSeries = context.select(
      (CuratedListInfoCubit cubit) => cubit.state.isSeries,
    );
    return BlocListener<CuratedListInfoCubit, CuratedListInfoState>(
      listenWhen: (previous, current) =>
          (!previous.canClose && current.canClose) ||
          (previous.confirmDiscardDraft &&
              !current.confirmDiscardDraft &&
              !current.hasRelayConflict &&
              current.status == CuratedListInfoStatus.editing),
      listener: (context, state) {
        if (state.canClose) {
          context.popModalIfMounted();
        } else {
          _nameController.text = state.name;
          _descriptionController.text = state.description;
        }
      },
      // The scroll view ends at the keyboard rather than running behind it,
      // so a field being typed in is scrolled into view above it.
      child: Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(context).bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            // Outside the scroll view: Save sits in the pinned header, so the
            // failure it reports must not scroll out of sight.
            const _SaveFailedMessage(),
            const _RecoveryMessage(),
            Flexible(
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Padding(
                      padding: const EdgeInsets.all(16),
                      child: Column(
                        spacing: 16,
                        children: [
                          _NameField(
                            controller: _nameController,
                            isSeries: widget.isSeries,
                          ),
                          _DescriptionField(
                            controller: _descriptionController,
                          ),
                          if (isSeries) const _EpisodeTagsField(),
                        ],
                      ),
                    ),
                    const ListInfoCoverRow(),
                    const ListInfoRowDivider(),
                    _VisibilityTile(isSeries: widget.isSeries),
                    const ListInfoRowDivider(),
                    const _SeriesPlaybackRow(),
                  ],
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _SaveFailedMessage extends StatelessWidget {
  const _SaveFailedMessage();

  @override
  Widget build(BuildContext context) {
    final status = context.select(
      (CuratedListInfoCubit cubit) => cubit.state.status,
    );
    final isEditing = context.select(
      (CuratedListInfoCubit cubit) => cubit.state.isEditing,
    );
    final recoveryPending = context.select(
      (CuratedListInfoCubit cubit) =>
          cubit.state.permissionRecoveryPending || cubit.state.recoveryReadOnly,
    );
    // An already accepted change needs recovery, not an unconfirmed-change
    // warning. A failed retry still shows its error alongside that recovery.
    if (status == CuratedListInfoStatus.permissionsUnconfirmed &&
        recoveryPending) {
      return const SizedBox.shrink();
    }
    if (status != CuratedListInfoStatus.failure &&
        status != CuratedListInfoStatus.privateListFull &&
        status != CuratedListInfoStatus.permissionsUnconfirmed) {
      return const SizedBox.shrink();
    }

    final l10n = context.l10n;
    return ListInfoFailureMessage(
      status == CuratedListInfoStatus.privateListFull
          ? l10n.listPrivateConversionTooLarge
          : status == CuratedListInfoStatus.permissionsUnconfirmed
          ? l10n.listPermissionsUnconfirmed
          : isEditing
          ? l10n.listUpdateFailed
          : l10n.listCreateFailed,
    );
  }
}

class _RecoveryMessage extends StatelessWidget {
  const _RecoveryMessage();

  @override
  Widget build(BuildContext context) {
    final state = context.watch<CuratedListInfoCubit>().state;
    if (state.recoveryReadOnly) {
      return const CuratedListRecoveryReadOnlyNotice();
    }
    if (!state.needsSync) return const SizedBox.shrink();
    return Padding(
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (state.hasRelayConflict || state.permissionDraftPending)
            const _ConflictRecovery()
          else
            ListInfoRecoveryPendingMessage(
              permissionRecoveryPending: state.permissionRecoveryPending,
            ),
          DivineButton(
            label: context.l10n.listRetrySync,
            type: DivineButtonType.link,
            onPressed: state.isSaving
                ? null
                : () => runDetached(
                    context.read<CuratedListInfoCubit>().retrySync(),
                    'recover list sync',
                    logName: 'ListInfoForm',
                    category: LogCategory.ui,
                  ),
          ),
        ],
      ),
    );
  }
}

class _ConflictRecovery extends StatelessWidget {
  const _ConflictRecovery();

  @override
  Widget build(BuildContext context) {
    final cubit = context.read<CuratedListInfoCubit>();
    final state = context.watch<CuratedListInfoCubit>().state;
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Semantics(
          liveRegion: true,
          child: Text(
            state.confirmDiscardDraft
                ? l10n.listDiscardDraftConfirmation
                : state.hasRelayConflict
                ? l10n.listConflictNotice
                : l10n.listRecoveryPending,
            style: VineTheme.bodyMediumFont(
              color: context.vineColors.onSurfaceVariant,
            ),
          ),
        ),
        DivineButton(
          label: state.confirmDiscardDraft
              ? l10n.listDiscardLocalEdits
              : l10n.listUseLatestVersion,
          type: DivineButtonType.link,
          onPressed: state.isSaving
              ? null
              : state.confirmDiscardDraft
              ? () => runDetached(
                  cubit.discardDraftAndAdoptRelay(),
                  'adopt synced list',
                  logName: 'ListInfoForm',
                  category: LogCategory.ui,
                )
              : cubit.requestDiscardDraft,
        ),
        if (state.confirmDiscardDraft)
          DivineButton(
            label: l10n.commonCancel,
            type: DivineButtonType.link,
            onPressed: state.isSaving ? null : cubit.cancelDiscardDraft,
          ),
      ],
    );
  }
}

class _NameField extends StatelessWidget {
  const _NameField({required this.controller, required this.isSeries});

  final TextEditingController controller;
  final bool isSeries;

  @override
  Widget build(BuildContext context) {
    final isSaving = context.select(
      (CuratedListInfoCubit cubit) => !cubit.state.canEdit,
    );
    return ListNameField(
      controller: controller,
      labelText: isSeries ? context.l10n.seriesNameLabel : null,
      enabled: !isSaving,
      onChanged: context.read<CuratedListInfoCubit>().nameChanged,
    );
  }
}

class _DescriptionField extends StatelessWidget {
  const _DescriptionField({required this.controller});

  final TextEditingController controller;

  @override
  Widget build(BuildContext context) {
    final isSaving = context.select(
      (CuratedListInfoCubit cubit) => !cubit.state.canEdit,
    );
    return ListDescriptionField(
      controller: controller,
      enabled: !isSaving,
      onChanged: context.read<CuratedListInfoCubit>().descriptionChanged,
    );
  }
}

class _EpisodeTagsField extends ConsumerWidget {
  const _EpisodeTagsField();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    if (!ref.watch(isFeatureEnabledProvider(FeatureFlag.seriesEpisodeTags))) {
      return const SizedBox.shrink();
    }
    final tags = context.select(
      (CuratedListInfoCubit cubit) => cubit.state.episodeTags,
    );
    final isSaving = context.select(
      (CuratedListInfoCubit cubit) => !cubit.state.canEdit,
    );
    return ListEpisodeTagsField(
      tags: tags,
      enabled: !isSaving,
      onChanged: context.read<CuratedListInfoCubit>().episodeTagsChanged,
    );
  }
}

/// A series' choice to play as one video, while
/// [FeatureFlag.seriesContinuousPlayback] is on, and nothing for any other
/// list.
class _SeriesPlaybackRow extends ConsumerWidget {
  const _SeriesPlaybackRow();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final isSeries = context.select(
      (CuratedListInfoCubit cubit) => cubit.state.isSeries,
    );
    final offered = ref.watch(
      isFeatureEnabledProvider(FeatureFlag.seriesContinuousPlayback),
    );
    if (!isSeries || !offered) return const SizedBox.shrink();
    return const Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [_ContinuousPlaybackTile(), ListInfoRowDivider()],
    );
  }
}

class _ContinuousPlaybackTile extends StatelessWidget {
  const _ContinuousPlaybackTile();

  @override
  Widget build(BuildContext context) {
    final continuous = context.select(
      (CuratedListInfoCubit cubit) => cubit.state.playsContinuously,
    );
    final isSaving = context.select(
      (CuratedListInfoCubit cubit) => !cubit.state.canEdit,
    );
    return ContinuousPlaybackSwitchTile(
      value: continuous,
      onChanged: isSaving
          ? null
          : (value) => context
                .read<CuratedListInfoCubit>()
                .continuousPlaybackChanged(continuous: value),
    );
  }
}

class _VisibilityTile extends StatelessWidget {
  const _VisibilityTile({required this.isSeries});

  final bool isSeries;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final isPublic = context.select(
      (CuratedListInfoCubit cubit) => cubit.state.isPublic,
    );
    final isSaving = context.select(
      (CuratedListInfoCubit cubit) => !cubit.state.canEdit,
    );
    final dropsChosenCover = context.select(
      (CuratedListInfoCubit cubit) => cubit.state.savingDropsChosenCover,
    );
    // The sheet paints its surface with a ColoredBox, which would hide the
    // tile's ink; its own Material puts the ink back on top.
    return Material(
      type: MaterialType.transparency,
      child: DivineSwitchTile(
        title: l10n.listMakePublicLabel,
        // A private list still shows its name, description, tags and cover,
        // which the owner has to be told before choosing it.
        subtitle: isPublic
            ? (isSeries
                  ? l10n.seriesMakePublicSubtitle
                  : l10n.listMakePublicSubtitle)
            : dropsChosenCover
            ? l10n.seriesPrivateDropsCoverSubtitle
            : l10n.listPrivateListSubtitle,
        value: isPublic,
        onChanged: isSaving
            ? null
            : (value) => context.read<CuratedListInfoCubit>().visibilityChanged(
                isPublic: value,
              ),
      ),
    );
  }
}
