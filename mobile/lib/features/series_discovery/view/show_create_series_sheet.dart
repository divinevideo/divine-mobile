// ABOUTME: The New series sheet Explore's Series tab opens from its create
// ABOUTME: button: names a series, creates it, then picks its first episodes.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/series_episode_picker/series_episode_picker_cubit.dart';
import 'package:openvine/blocs/video_series_picker/new_video_series_form_cubit.dart';
import 'package:openvine/extensions/modal_pop_extension.dart';
import 'package:openvine/features/series_discovery/cubit/create_series_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_series_selection.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/utils/pause_aware_modals.dart';
import 'package:openvine/widgets/list_info_sheet/list_info_failure_message.dart';
import 'package:openvine/widgets/list_info_sheet/list_info_sheet_layout.dart';
import 'package:openvine/widgets/series/series_episode_picker.dart';
import 'package:openvine/widgets/video_metadata/series_picker/new_video_series_form.dart';
import 'package:unified_logger/unified_logger.dart';

const String _logName = 'CreateSeriesSheet';

/// How much of the screen the sheet takes while the name is typed and while
/// episodes are picked: the sheet's largest size. The keyboard covers the
/// lower part of the screen, so a smaller sheet would sit under it.
const double _fullSize = 0.9;

/// Shows the New series sheet, the same form a post offers. Next creates the
/// series it names through [createSeries]; the sheet then grows to pick the
/// creator's published videos as its first episodes, or Skip finishes for now.
///
/// Completes with the created series, or null when the sheet closed without
/// one. A series still on its way when the sheet is closed is waited for,
/// so one the relays accept is not lost.
Future<ExistingVideoSeries?> showCreateSeriesSheet(
  BuildContext context, {
  required CreateSeries createSeries,
}) async {
  final form = NewVideoSeriesFormCubit();
  final cubit = CreateSeriesCubit(createSeries: createSeries);
  final sheetSize = DraggableScrollableController();
  try {
    await context.showVideoPausingVineBottomSheet<void>(
      title: const _Title(),
      headerPadding: listInfoSheetHeaderPadding,
      leading: const _CloseButton(),
      trailing: const _HeaderAction(),
      draggableController: sheetSize,
      initialChildSize: _fullSize,
      // The episode picker publishes updates that must finish before leaving.
      // Route drag dismissal and the outer tap catcher bypass PopScope.
      tapOutsideToDismiss: false,
      enableDrag: false,
      contentWrapper: (_, sheet) => MultiBlocProvider(
        providers: [
          BlocProvider<NewVideoSeriesFormCubit>.value(value: form),
          BlocProvider<CreateSeriesCubit>.value(value: cubit),
        ],
        child: BlocListener<CreateSeriesCubit, CreateSeriesState>(
          listenWhen: (previous, current) =>
              previous.status != current.status &&
              current.status == CreateSeriesStatus.created,
          listener: (_, _) => _grow(sheetSize),
          child: BlocSelector<CreateSeriesCubit, CreateSeriesState, bool>(
            selector: _canLeaveFreely,
            builder: (_, canLeave) => PopScope<void>(
              // Once Next is tapped, leave via Skip (with its visibility
              // notice), Done or the successful episode add, even while the
              // series is still on its way or the picker loads.
              canPop: canLeave,
              child: _GrowWithKeyboard(sheetSize: sheetSize, child: sheet),
            ),
          ),
        ),
      ),
      buildScrollBody: (scrollController) =>
          _CreateSeriesBody(scrollController: scrollController),
    );
    final settled = cubit.state.status == CreateSeriesStatus.creating
        ? await cubit.stream.firstWhere(
            (state) => state.status != CreateSeriesStatus.creating,
            orElse: () => cubit.state,
          )
        : cubit.state;
    return settled.series;
  } finally {
    await form.close();
    await cubit.close();
    sheetSize.dispose();
  }
}

/// Grows the sheet back to its full size, for the keyboard or the grid of
/// videos. It jumps rather than animates: the form whose scroll view keeps
/// the sheet's controller attached is replaced by the grid in the next frame,
/// and an animation driven by its ticker would stop there.
void _grow(DraggableScrollableController sheetSize) {
  if (sheetSize.isAttached && sheetSize.size < _fullSize) {
    sheetSize.jumpTo(_fullSize);
  }
}

/// Grows the sheet whenever the keyboard opens, so a sheet dragged smaller
/// does not leave the field being typed in under the keyboard.
class _GrowWithKeyboard extends StatefulWidget {
  const _GrowWithKeyboard({required this.sheetSize, required this.child});

  final DraggableScrollableController sheetSize;
  final Widget child;

  @override
  State<_GrowWithKeyboard> createState() => _GrowWithKeyboardState();
}

class _GrowWithKeyboardState extends State<_GrowWithKeyboard> {
  bool _keyboardOpen = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final open = MediaQuery.viewInsetsOf(context).bottom > 0;
    if (open && !_keyboardOpen) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _grow(widget.sheetSize);
      });
    }
    _keyboardOpen = open;
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

bool _isPicking(CreateSeriesCubit cubit) =>
    cubit.state.status == CreateSeriesStatus.created;

/// Whether the sheet may close without Skip or Done: only before Next, or
/// after creating the series failed.
bool _canLeaveFreely(CreateSeriesState state) => switch (state.status) {
  CreateSeriesStatus.editing || CreateSeriesStatus.failed => true,
  CreateSeriesStatus.creating || CreateSeriesStatus.created => false,
};

/// New series while it is named, Add episodes once it exists.
class _Title extends StatelessWidget {
  const _Title();

  @override
  Widget build(BuildContext context) {
    final picking = context.select(_isPicking);
    return Text(
      picking
          ? context.l10n.seriesAddEpisodesAction
          : context.l10n.videoSeriesNewSeries,
    );
  }
}

/// Closes the sheet before the series exists, and is off while it is on its
/// way. After that, Skip or Done leaves it.
class _CloseButton extends StatelessWidget {
  const _CloseButton();

  @override
  Widget build(BuildContext context) {
    if (context.select(_isPicking)) return const SizedBox.shrink();
    final canLeave = context.select(
      (CreateSeriesCubit cubit) => _canLeaveFreely(cubit.state),
    );
    return DivineIconButton(
      icon: DivineIconName.x,
      type: DivineIconButtonType.secondary,
      size: DivineIconButtonSize.small,
      semanticLabel: context.l10n.commonClose,
      onPressed: canLeave ? () => context.popModalIfMounted() : null,
    );
  }
}

/// Next while the series is named, then Skip while its episodes are picked,
/// or Done once it holds one.
class _HeaderAction extends StatelessWidget {
  const _HeaderAction();

  @override
  Widget build(BuildContext context) {
    final state = context.select((CreateSeriesCubit cubit) => cubit.state);
    if (state.status == CreateSeriesStatus.created && state.hasEpisodes) {
      return DivineButton(
        label: context.l10n.listDone,
        size: DivineButtonSize.small,
        onPressed: state.addingEpisodes
            ? null
            : () => context.popModalIfMounted(),
      );
    }
    if (state.status == CreateSeriesStatus.created) {
      return DivineButton(
        label: context.l10n.seriesCreateSkip,
        type: DivineButtonType.secondary,
        size: DivineButtonSize.small,
        onPressed: state.addingEpisodes ? null : () => _skip(context),
      );
    }
    final series = context.select(
      (NewVideoSeriesFormCubit form) => form.series,
    );
    final creating = state.status == CreateSeriesStatus.creating;
    return DivineButton(
      label: context.l10n.seriesCreateNext,
      size: DivineButtonSize.small,
      isLoading: creating,
      onPressed: series == null || creating
          ? null
          : () {
              // The request carries what is typed now; the form is locked
              // until it settles, so nothing typed meanwhile is lost.
              FocusManager.instance.primaryFocus?.unfocus();
              runDetached(
                context.read<CreateSeriesCubit>().create(series),
                'create a series',
                logName: _logName,
                category: LogCategory.ui,
              );
            },
    );
  }

  /// Explains how empty series are listed and finishes adding episodes.
  static Future<void> _skip(BuildContext context) async {
    final navigator = Navigator.of(context, rootNavigator: true);
    final skip = await VineBottomSheetPrompt.show<bool>(
      context: context,
      sticker: .storyboard,
      title: context.l10n.seriesCreateEmptyTitle,
      subtitle: context.l10n.seriesCreateEmptyBody,
      primaryButtonText: context.l10n.seriesCreateSkip,
      onPrimaryPressed: () => navigator.pop(true),
      secondaryButtonText: context.l10n.commonCancel,
      onSecondaryPressed: () => navigator.pop(false),
    );
    if (skip == true && context.mounted) context.popModalIfMounted();
  }
}

/// The form until the series exists, then the grid of videos to add to it.
class _CreateSeriesBody extends StatelessWidget {
  const _CreateSeriesBody({required this.scrollController});

  /// The sheet's, for the form: it keeps the sheet's size controller attached.
  final ScrollController scrollController;

  @override
  Widget build(BuildContext context) {
    final state = context.select((CreateSeriesCubit cubit) => cubit.state);
    final series = state.series;
    if (state.status == CreateSeriesStatus.created && series != null) {
      return SeriesEpisodePickerScope(
        ownerPubkey: series.pubkey,
        listId: series.listId,
        messageBuilder: (_, message) => Center(child: message),
        child: const CreateSeriesEpisodeStep(),
      );
    }
    // The form ends at the keyboard rather than running behind it, so the
    // field being typed in is scrolled into view above it.
    return Padding(
      padding: EdgeInsets.only(bottom: MediaQuery.viewInsetsOf(context).bottom),
      child: Column(
        children: [
          if (state.status == CreateSeriesStatus.failed)
            ListInfoFailureMessage(context.l10n.videoSeriesNotCreated),
          Expanded(
            child: AbsorbPointer(
              absorbing: state.status == CreateSeriesStatus.creating,
              child: NewVideoSeriesForm(scrollController: scrollController),
            ),
          ),
        ],
      ),
    );
  }
}

/// Picks the first episodes, over the nearest [CreateSeriesCubit],
/// [SeriesEpisodePickerCubit] and the owner's profile feed, and closes the
/// sheet once they are added.
class CreateSeriesEpisodeStep extends StatefulWidget {
  @visibleForTesting
  const CreateSeriesEpisodeStep({super.key});

  @override
  State<CreateSeriesEpisodeStep> createState() =>
      _CreateSeriesEpisodeStepState();
}

class _CreateSeriesEpisodeStepState extends State<CreateSeriesEpisodeStep> {
  late final CreateSeriesCubit _creation;

  @override
  void initState() {
    super.initState();
    _creation = context.read<CreateSeriesCubit>();
  }

  @override
  void dispose() {
    // If the list becomes unavailable, the picker is removed and can no
    // longer report its outcome. Keep the explicit Skip exit available.
    _creation.episodesAdding(adding: false);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final (status, left) = context.select(
      (SeriesEpisodePickerCubit cubit) =>
          (cubit.state.status, cubit.state.selected.length),
    );
    return BlocListener<SeriesEpisodePickerCubit, SeriesEpisodePickerState>(
      listenWhen: (previous, current) => previous.status != current.status,
      listener: (context, picker) {
        _creation.episodesAdding(
          adding: picker.status == SeriesEpisodePickerStatus.adding,
        );
        // Some videos can land in the series while others, or the cleanup of
        // a moved video's old series, fail. The series is no longer empty
        // then, so the empty-series notice no longer applies.
        if (picker.seriesHoldsEpisodes) _creation.episodesAdded();
        if (picker.status == SeriesEpisodePickerStatus.success) {
          context.popModalIfMounted();
        }
      },
      child: Column(
        children: [
          if (status == SeriesEpisodePickerStatus.failure)
            ListInfoFailureMessage(
              context.l10n.seriesAddEpisodesFailure(left),
            ),
          Expanded(
            child: AbsorbPointer(
              absorbing: status == SeriesEpisodePickerStatus.adding,
              child: const SeriesEpisodePickerGrid(),
            ),
          ),
          const SeriesEpisodePickerAddBar(),
        ],
      ),
    );
  }
}
