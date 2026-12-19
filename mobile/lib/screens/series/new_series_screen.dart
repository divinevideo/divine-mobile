// ABOUTME: Creates a public series in Library before its first episode exists.
// ABOUTME: Reuses the post form, keeping the name available if publishing fails.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/blocs/video_series_picker/new_video_series_form_cubit.dart';
import 'package:openvine/extensions/safe_pop_extension.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/curated_list_editor_session_provider.dart';
import 'package:openvine/providers/series_publish_providers.dart';
import 'package:openvine/widgets/video_metadata/series_picker/new_video_series_form.dart';

/// Starts an empty series without starting a video or modifying the editor.
class NewSeriesScreen extends ConsumerWidget {
  const NewSeriesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final session = ref.watch(curatedListEditorSessionProvider);
    final owner = session.currentOwnerPubkey;
    return BlocProvider(
      key: ValueKey((session, owner)),
      create: (_) => NewVideoSeriesFormCubit(),
      child: _CreateSeriesView(session: session, owner: owner),
    );
  }
}

class _CreateSeriesView extends ConsumerStatefulWidget {
  const _CreateSeriesView({required this.session, required this.owner});

  final CuratedListEditorSession session;
  final String? owner;

  @override
  ConsumerState<_CreateSeriesView> createState() => _CreateSeriesViewState();
}

class _CreateSeriesViewState extends ConsumerState<_CreateSeriesView> {
  bool _saving = false;
  bool _failed = false;

  Future<void> _create() async {
    final request = context.read<NewVideoSeriesFormCubit>().series;
    final create = ref.read(createSeriesForPublishProvider);
    if (_saving ||
        request == null ||
        create == null ||
        widget.owner == null ||
        widget.owner != widget.session.currentOwnerPubkey) {
      return;
    }
    FocusManager.instance.primaryFocus?.unfocus();
    setState(() {
      _saving = true;
      _failed = false;
    });
    final created = await create(request);
    if (!mounted) return;
    setState(() {
      _saving = false;
      _failed = created == null;
    });
    if (created != null && (ModalRoute.of(context)?.isCurrent ?? false)) {
      context.safePop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final colors = context.vineColors;
    final hasName = context.select(
      (NewVideoSeriesFormCubit form) => form.series != null,
    );
    final enabled = ref.watch(canPostIntoSeriesProvider);
    return PopScope<void>(
      canPop: !_saving,
      child: Scaffold(
        backgroundColor: colors.surface,
        appBar: DiVineAppBar(
          title: l10n.videoSeriesNewSeries,
          showBackButton: !_saving,
          backButtonSemanticLabel: l10n.commonBack,
          onBackPressed: () {
            if (!_saving) context.safePop();
          },
        ),
        body: SafeArea(
          child: !enabled || (widget.owner?.isEmpty ?? true)
              ? Center(
                  child: Text(
                    enabled
                        ? l10n.librarySeriesSignIn
                        : l10n.routeInvalidListId,
                  ),
                )
              : AbsorbPointer(
                  absorbing: _saving,
                  child: NewVideoSeriesForm(
                    footer: Column(
                      spacing: 16,
                      children: [
                        Text(
                          l10n.librarySeriesVisibility,
                          style: VineTheme.bodyMediumFont(
                            color: colors.onSurfaceVariant,
                          ),
                        ),
                        if (_failed)
                          Semantics(
                            liveRegion: true,
                            child: Text(
                              l10n.videoSeriesNotCreated,
                              style: VineTheme.bodyMediumFont(
                                color: colors.onErrorContainer,
                              ),
                            ),
                          ),
                        DivineButton(
                          label: l10n.listCreate,
                          expanded: true,
                          isLoading: _saving,
                          onPressed: hasName && !_saving ? _create : null,
                        ),
                      ],
                    ),
                  ),
                ),
        ),
      ),
    );
  }
}
