// ABOUTME: The playlist sticker's controls: the title it shows, and the
// ABOUTME: creator's video lists it can point to, built as they scroll in.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart' show CuratedList;
import 'package:openvine/blocs/video_editor/social_sticker/social_sticker_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/video_editor/social_sticker.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/list_providers.dart';
import 'package:openvine/utils/detached_future.dart';
import 'package:openvine/widgets/curated_list_initialization_failure.dart';
import 'package:openvine/widgets/divine_list_thumbnail.dart';
import 'package:openvine/widgets/list_info_sheet/show_list_info_sheet.dart';
import 'package:openvine/widgets/list_picker_create_button.dart';
import 'package:openvine/widgets/list_picker_row.dart';
import 'package:openvine/widgets/video_editor/info_sticker/sticker_sheet_controls.dart';
import 'package:unified_logger/unified_logger.dart';

/// The title a playlist shows, for one that points to a list. Picking a list
/// shows its name here, which the creator can then change.
class SocialStickerPlaylistTitleField extends StatefulWidget {
  const SocialStickerPlaylistTitleField({super.key});

  @override
  State<SocialStickerPlaylistTitleField> createState() =>
      _SocialStickerPlaylistTitleFieldState();
}

class _SocialStickerPlaylistTitleFieldState
    extends State<SocialStickerPlaylistTitleField> {
  late final TextEditingController _title;

  @override
  void initState() {
    super.initState();
    _title = TextEditingController(
      text: context.read<SocialStickerCubit>().state.data.playlistTitle ?? '',
    );
  }

  @override
  void dispose() {
    _title.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return BlocListener<SocialStickerCubit, SocialStickerState>(
      // Another list picked: its name replaces the title.
      listenWhen: (previous, current) =>
          previous.data.playlistAddress != current.data.playlistAddress,
      listener: (_, state) {
        final title = state.data.playlistTitle ?? '';
        _title.value = TextEditingValue(
          text: title,
          selection: TextSelection.collapsed(offset: title.length),
        );
      },
      child: Padding(
        padding: const .symmetric(horizontal: 16),
        child: DivineTextField(
          controller: _title,
          filled: true,
          labelText: context.l10n.videoEditorSocialStickerPlaylistTitleHint,
          textCapitalization: .words,
          textInputAction: .done,
          inputFormatters: [
            LengthLimitingTextInputFormatter(
              SocialStickerData.maxPlaylistTitleLength,
            ),
          ],
          onChanged: context.read<SocialStickerCubit>().playlistTitleChanged,
        ),
      ),
    );
  }
}

/// A sliver of the creator's video lists, one row each, the picked one
/// checked and a private one dimmed, under a note on why and a button that
/// makes a new list.
/// Only the rows scrolled into view are built, however many lists there are.
/// A spinner while the lists load, and a note when there are none.
class SocialStickerPlaylistChoices extends ConsumerWidget {
  const SocialStickerPlaylistChoices({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l10n = context.l10n;
    final listsAsync = ref.watch(curatedListsStateProvider);
    if (listsAsync.hasError && !listsAsync.isLoading) {
      return SliverToBoxAdapter(
        child: Center(
          child: CuratedListInitializationFailure(
            onRetry: () => ref.invalidate(curatedListsStateProvider),
          ),
        ),
      );
    }
    if (!listsAsync.hasValue) {
      return const SliverToBoxAdapter(
        child: Padding(
          padding: .all(16),
          child: Center(child: DivineCircularProgressIndicator()),
        ),
      );
    }
    final owner = ref.watch(authServiceProvider).currentPublicKeyHex;
    final service = ref.read(curatedListsStateProvider.notifier).service;
    final choices = owner == null
        ? const <CuratedList>[]
        : SocialStickerData.playlistChoices(service?.myLists ?? const []);
    final create = owner == null
        ? null
        : _CreateListButton(
            lists: () => service?.myLists ?? const [],
            owner: owner,
          );
    if (choices.isEmpty) {
      return SliverToBoxAdapter(
        child: Column(
          crossAxisAlignment: .stretch,
          children: [
            StickerSheetNote(text: l10n.videoEditorSocialStickerPlaylistEmpty),
            ?create,
          ],
        ),
      );
    }
    final selected = context.select(
      (SocialStickerCubit cubit) => cubit.state.data.playlistAddress,
    );
    // Only a finished pass for the current owner and preview policy may
    // supply a row's images, as in the list picker.
    final hydration = ref.watch(myListsWithThumbnailsProvider);
    final hydrated = switch (hydration) {
      AsyncData(isLoading: false, :final value) => value,
      _ => null,
    };
    final thumbnailsById = {
      for (final list in hydrated ?? const <CuratedList>[])
        if (list.thumbnailUrls.isNotEmpty)
          list.authorScopedId: list.thumbnailUrls,
    };
    return SliverMainAxisGroup(
      slivers: [
        SliverToBoxAdapter(
          child: Column(
            crossAxisAlignment: .stretch,
            spacing: 8,
            children: [
              StickerSheetNote(
                text: l10n.videoEditorSocialStickerPlaylistNote,
              ),
              // Above the rows, so it shows however many lists come first.
              if (!choices.every(SocialStickerData.canPointTo))
                StickerSheetNote(
                  text: l10n.videoEditorSocialStickerPlaylistPrivateNote,
                ),
              ?create,
            ],
          ),
        ),
        SliverList.builder(
          itemCount: choices.length,
          itemBuilder: (context, index) {
            final list = choices[index];
            return _PlaylistRow(
              list: list,
              thumbnailUrls: thumbnailsById[list.authorScopedId] ?? const [],
              thumbnailsPending: hydration.isLoading,
              isSelected:
                  selected ==
                  SocialStickerData.playlistAddressOf(list, owner: owner!),
              onTap: SocialStickerData.canPointTo(list)
                  ? () => context.read<SocialStickerCubit>().playlistPicked(
                      list,
                      owner: owner,
                    )
                  : null,
            );
          },
        ),
      ],
    );
  }
}

/// Opens the sheet that makes a new list, and points the playlist to the
/// list made there.
class _CreateListButton extends StatelessWidget {
  const _CreateListButton({required this.lists, required this.owner});

  /// The creator's lists as they stand, read before and after the new one
  /// is made.
  final List<CuratedList> Function() lists;

  /// The creator, who writes the new list.
  final String owner;

  Future<void> _create(BuildContext context) async {
    // Read before the await: the sticker sheet may be gone once it returns.
    final cubit = context.read<SocialStickerCubit>();
    final before = [...lists()];
    final outcome = await showListInfoSheet(context);
    if (outcome != ListInfoSheetOutcome.saved || cubit.isClosed) return;
    cubit.playlistCreated(
      before: before,
      after: lists(),
      owner: owner,
    );
  }

  @override
  Widget build(BuildContext context) {
    return ListPickerCreateButton(
      onPressed: () => runDetached(
        _create(context),
        'make a list for a playlist sticker',
        logName: 'SocialStickerPlaylist',
        category: LogCategory.ui,
      ),
    );
  }
}

/// One of the creator's video lists, with its count and whether it is
/// public; dimmed and not tappable while [onTap] is null, as for a private
/// list.
class _PlaylistRow extends StatelessWidget {
  const _PlaylistRow({
    required this.list,
    required this.thumbnailUrls,
    required this.thumbnailsPending,
    required this.isSelected,
    required this.onTap,
  });

  /// Dims a row that cannot be picked, as divine_ui's disabled controls do.
  static const double _disabledOpacity = 0.5;

  final CuratedList list;
  final List<String> thumbnailUrls;
  final bool thumbnailsPending;
  final bool isSelected;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final l10n = context.l10n;
    final visibility = SocialStickerData.canPointTo(list)
        ? l10n.listVisibilityPublic
        : l10n.listVisibilityPrivate;
    return Opacity(
      opacity: onTap == null ? _disabledOpacity : 1,
      // The row's ink needs a Material between it and the sheet.
      child: Material(
        type: .transparency,
        child: ListPickerRow(
          media: DivineListMedia.videos(
            placeholderSeed: list.id,
            thumbnailUrls: thumbnailUrls,
            videoCount: list.videoEventIds.length,
            pending: thumbnailsPending,
            showCount: false,
          ),
          title: list.name,
          meta:
              '${l10n.listVideoCount(list.videoEventIds.length)} • $visibility',
          isSelected: isSelected,
          onTap: onTap,
        ),
      ),
    );
  }
}
