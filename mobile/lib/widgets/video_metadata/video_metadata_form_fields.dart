import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/collab_room/collab_room_providers.dart';
import 'package:openvine/features/feature_flags/models/feature_flag.dart';
import 'package:openvine/features/feature_flags/providers/feature_flag_providers.dart';
import 'package:openvine/features/publishing_ideas/publishing_ideas.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/clip_manager_provider.dart';
import 'package:openvine/providers/only_me_uploads_provider.dart';
import 'package:openvine/providers/series_publish_providers.dart';
import 'package:openvine/providers/video_editor_provider.dart';
import 'package:openvine/providers/video_reply_context_provider.dart';
import 'package:openvine/widgets/video_metadata/video_metadata_audio_sharing_section.dart';
import 'package:openvine/widgets/video_metadata/video_metadata_caption_field.dart';
import 'package:openvine/widgets/video_metadata/video_metadata_clip_credits.dart';
import 'package:openvine/widgets/video_metadata/video_metadata_collaborators_input.dart';
import 'package:openvine/widgets/video_metadata/video_metadata_content_warning_selector.dart';
import 'package:openvine/widgets/video_metadata/video_metadata_expiration_selector.dart';
import 'package:openvine/widgets/video_metadata/video_metadata_field_icon.dart';
import 'package:openvine/widgets/video_metadata/video_metadata_inspired_by_input.dart';
import 'package:openvine/widgets/video_metadata/video_metadata_limit_warning_banner.dart';
import 'package:openvine/widgets/video_metadata/video_metadata_schedule_selector.dart';
import 'package:openvine/widgets/video_metadata/video_metadata_series_selector.dart';
import 'package:openvine/widgets/video_metadata/video_metadata_tags_selector.dart';
import 'package:openvine/widgets/video_metadata/video_metadata_text_field_row.dart';
import 'package:openvine/widgets/video_metadata/video_metadata_video_reuse_toggle.dart';
import 'package:publishing_suggestions/publishing_suggestions.dart';

class VideoMetadataFormFields extends ConsumerStatefulWidget {
  const VideoMetadataFormFields({
    super.key,
    this.enableIdeas = false,
    this.enableAudience = true,
    this.enableTags = true,
    this.enableExpiration = true,
    this.enableSchedule = true,
    this.enableSeries = true,
    this.enableContentWarning = true,
    this.enableCollaborators = true,
    this.enableInspiredBy = true,
    this.enableAudioReuse = true,
    this.enableVideoReply = true,
    this.seriesPartIndex = 0,
  });

  final bool enableIdeas;

  /// Published videos cannot be made local by editing their metadata.
  final bool enableAudience;
  final bool enableTags;
  final bool enableExpiration;

  /// Whether the "Post time" tile is offered. Off when editing a published
  /// video; replies, Together posts and 60s recordings hide it too.
  final bool enableSchedule;

  /// Whether the "Series" tile is offered, behind [canPostIntoSeriesProvider].
  /// Off when editing a published video; replies and Together posts hide it
  /// too (#8105).
  final bool enableSeries;
  final bool enableContentWarning;
  final bool enableCollaborators;
  final bool enableInspiredBy;
  final bool enableAudioReuse;
  final bool enableVideoReply;

  /// The part of a 60s recording whose title and description the form
  /// edits. Every part after the first has its own, empty until the user
  /// writes one; the other fields apply to the whole series.
  final int seriesPartIndex;

  @override
  ConsumerState<VideoMetadataFormFields> createState() =>
      _VideoMetadataFormFieldsState();
}

class _VideoMetadataFormFieldsState
    extends ConsumerState<VideoMetadataFormFields> {
  final _titleController = TextEditingController();
  final _descriptionController = TextEditingController();
  final _titleFocusNode = FocusNode();
  final _descriptionFocusNode = FocusNode();

  bool get _editsLaterPart => widget.seriesPartIndex > 0;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _fillTextFields();
    });
  }

  @override
  void didUpdateWidget(covariant VideoMetadataFormFields oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.seriesPartIndex != widget.seriesPartIndex) {
      _fillTextFields();
    }
  }

  /// Shows the title and description of the part the form edits.
  void _fillTextFields() {
    final editorState = ref.read(videoEditorProvider);
    if (_editsLaterPart) {
      final part = editorState.seriesParts[widget.seriesPartIndex];
      _titleController.text = part?.title ?? '';
      _descriptionController.text = part?.description ?? '';
    } else {
      _titleController.text = editorState.title;
      _descriptionController.text = editorState.description;
    }
  }

  void _onTitleChanged(String value) {
    final notifier = ref.read(videoEditorProvider.notifier);
    if (_editsLaterPart) {
      notifier.updateSeriesPart(widget.seriesPartIndex, title: value);
    } else {
      notifier.updateMetadata(title: value);
    }
  }

  void _onLaterPartDescriptionChanged(String value) {
    ref
        .read(videoEditorProvider.notifier)
        .updateSeriesPart(widget.seriesPartIndex, description: value);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _descriptionController.dispose();
    _titleFocusNode.dispose();
    _descriptionFocusNode.dispose();
    super.dispose();
  }

  void _applyIdea(PublishingIdea idea, IdeaField field) {
    final before = ref.read(videoEditorProvider);
    final notifier = ref.read(videoEditorProvider.notifier);
    final changeTitle = field != IdeaField.description;
    final changeDescription = field != IdeaField.title;
    final nextTitle = changeTitle ? idea.title : null;
    final nextDescription = changeDescription ? idea.description : null;
    if (!notifier.fitsMetadataLimit(
      title: nextTitle,
      description: nextDescription,
      tags: before.tags,
    )) {
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          DivineSnackbarContainer.snackBar(
            context.l10n.videoMetadataLimitReachedWarning,
            error: true,
          ),
        );
      return;
    }
    notifier.updateMetadata(
      title: nextTitle,
      description: nextDescription,
      tags: before.tags,
    );
    final applied = ref.read(videoEditorProvider);
    if (applied.metadataLimitReached) return;
    if (changeTitle) _titleController.text = applied.title;
    if (changeDescription) _descriptionController.text = applied.description;
    ScaffoldMessenger.of(context).hideCurrentSnackBar();
    ScaffoldMessenger.of(context).showSnackBar(
      DivineSnackbarContainer.snackBar(
        context.l10n.ideasApplied,
        actionLabel: context.l10n.ideasUndo,
        onActionPressed: () {
          if (!mounted) return;
          final current = ref.read(videoEditorProvider);
          final restoreTitle = changeTitle && current.title == applied.title;
          final restoreDescription =
              changeDescription && current.description == applied.description;
          notifier.updateMetadata(
            title: restoreTitle ? before.title : null,
            description: restoreDescription ? before.description : null,
            tags: current.tags,
          );
          if (restoreDescription) {
            notifier.restoreIdeasMentions(before.captionMentions);
          }
          // Undo belongs to episode one, but the form may have switched.
          if (_editsLaterPart) return;
          final restored = ref.read(videoEditorProvider);
          if (restoreTitle) _titleController.text = restored.title;
          if (restoreDescription) {
            _descriptionController.text = restored.description;
          }
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    // Reusing another creator's audio isn't the user's to offer for reuse, and
    // the publisher skips the reuse tag in that case, so hide the toggle
    // entirely rather than showing a control that does nothing.
    final reusesExternalAudio = ref.watch(
      videoEditorProvider.select((state) => state.reusesExternalAudio),
    );
    // Gated here rather than with FeatureFlagWidget: an empty child would
    // still take a `spacing` gap and double the space above the tags.
    // Ideas fill in the post's own text, which is the first part's.
    final showIdeas =
        widget.enableIdeas &&
        !_editsLaterPart &&
        ref.watch(isFeatureEnabledProvider(FeatureFlag.publishingIdeas));
    // Gated for the same reason: most posts credit nobody else.
    final showClipCredits = VideoMetadataClipCredits.creditedCreators(
      ref,
    ).isNotEmpty;
    final isReply = ref.watch(videoReplyContextProvider) != null;
    // Gated for the same reason: replies and Together posts have no post
    // time, since they are delivered to their thread or room when published.
    // They are not episodes of a series either.
    final isStandalonePost =
        !isReply && ref.watch(collabRoomPostProvider) == null;
    // The episodes of a 60s recording go out one after the other right away,
    // so it is never offered a post time. One its draft already holds stays
    // visible so it can be cleared: publishing refuses the pair.
    final postsAsSeries = ref.watch(
      clipManagerProvider.select((state) => state.postsAsSeries),
    );
    final hasPostTime = ref.watch(
      videoEditorProvider.select((state) => state.scheduledAt != null),
    );
    final showAudience =
        widget.enableAudience &&
        isStandalonePost &&
        ref.watch(videoEditorProvider.select((s) => s.canChooseAudience));
    final localOnly =
        showAudience &&
        ref.watch(videoEditorProvider.select((s) => s.localOnly));
    final showSchedule =
        !localOnly &&
        widget.enableSchedule &&
        isStandalonePost &&
        (hasPostTime || !postsAsSeries);
    final showSeries =
        !localOnly &&
        widget.enableSeries &&
        isStandalonePost &&
        ref.watch(canPostIntoSeriesProvider);

    return Padding(
      padding: const .symmetric(horizontal: 16),
      child: Column(
        mainAxisSize: .min,
        crossAxisAlignment: .stretch,
        spacing: 16,
        children: [
          if (showAudience) const _AudienceSelector(),
          const VideoMetadataLimitWarningBanner(),

          // Title input field
          _InputWrapper(
            child: VideoMetadataTextFieldRow(
              icon: .textT,
              focusNode: _titleFocusNode,
              child: DivineTextField(
                controller: _titleController,
                labelText: context.l10n.videoMetadataTitleLabel,
                focusNode: _titleFocusNode,
                textInputAction: .next,
                primaryWhenFilled: true,
                minLines: 1,
                maxLines: 5,
                onChanged: _onTitleChanged,
                onSubmitted: (_) => _descriptionFocusNode.requestFocus(),
              ),
            ),
          ),

          // Description input field
          _InputWrapper(
            child: VideoMetadataCaptionField(
              controller: _descriptionController,
              focusNode: _descriptionFocusNode,
              onSeriesPartChanged: _editsLaterPart
                  ? _onLaterPartDescriptionChanged
                  : null,
            ),
          ),

          if (showIdeas && !localOnly) PublishingIdeas(onApply: _applyIdea),

          if (showSeries)
            _InputWrapper(
              child: VideoMetadataSeriesSelector(
                seriesPartIndex: widget.seriesPartIndex,
              ),
            ),

          if (widget.enableTags)
            const _InputWrapper(child: VideoMetadataTagsSelector()),

          if (!localOnly && widget.enableExpiration)
            const _InputWrapper(child: VideoMetadataExpirationSelector()),

          if (showSchedule)
            const _InputWrapper(child: VideoMetadataScheduleSelector()),

          if (!localOnly && widget.enableCollaborators)
            const _InputWrapper(child: VideoMetadataCollaboratorsInput()),

          if (widget.enableInspiredBy)
            const _InputWrapper(child: VideoMetadataInspiredByInput()),

          if (showClipCredits)
            const _InputWrapper(child: VideoMetadataClipCredits()),

          if (widget.enableContentWarning)
            const _InputWrapper(child: VideoMetadataContentWarningSelector()),

          if (!localOnly && widget.enableAudioReuse && !reusesExternalAudio)
            const _InputWrapper(child: VideoMetadataAudioSharingSection()),

          if (!localOnly)
            const _InputWrapper(child: VideoMetadataVideoReuseToggle()),

          if (widget.enableVideoReply && isReply)
            const _InputWrapper(child: _VideoReplyVisibilityToggle()),

          const SizedBox(height: 48),
        ],
      ),
    );
  }
}

class _VideoReplyVisibilityToggle extends ConsumerWidget {
  const _VideoReplyVisibilityToggle();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final shareReplyToFeed = ref.watch(
      videoEditorProvider.select((state) => state.shareReplyToFeed),
    );

    return Material(
      type: MaterialType.transparency,
      child: DivineSwitchTile(
        leading: const VideoMetadataFieldIcon(.houseSimple),
        value: shareReplyToFeed,
        title: context.l10n.videoMetadataShareReplyToFeedTitle,
        subtitle: context.l10n.videoMetadataShareReplyToFeedSubtitle,
        onChanged: (value) {
          ref.read(videoEditorProvider.notifier).setShareReplyToFeed(value);
        },
      ),
    );
  }
}

class _InputWrapper extends StatelessWidget {
  const _InputWrapper({required this.child});

  final Widget child;

  static const _borderRadius = 24.0;

  @override
  Widget build(BuildContext context) {
    return ClipRRect(
      borderRadius: .circular(_borderRadius),
      child: DecoratedBox(
        decoration: BoxDecoration(
          color: context.vineColors.surface,
          borderRadius: .circular(_borderRadius),
        ),
        child: child,
      ),
    );
  }
}

class _AudienceSelector extends ConsumerWidget {
  const _AudienceSelector();

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final (local, busy) = ref.watch(
      videoEditorProvider.select(
        (s) => (s.localOnly, s.isSavingDraft || s.isPosting),
      ),
    );
    final l10n = context.l10n;
    return Column(
      crossAxisAlignment: .stretch,
      spacing: 8,
      children: [
        Text(
          l10n.videoAudienceLabel,
          style: VineTheme.titleSmallFont(color: context.vineColors.onSurface),
        ),
        DivineSegmentedControl<bool>(
          semanticLabel: l10n.videoAudienceLabel,
          segments: [
            DivineSegment(value: false, label: l10n.videoAudienceEveryone),
            DivineSegment(value: true, label: l10n.videoAudienceOnlyMe),
          ],
          selected: local,
          onChanged: busy
              ? null
              : (value) => ref
                    .read(videoEditorProvider.notifier)
                    .setLocalOnly(value: value),
        ),
        if (local)
          Text(
            ref.watch(onlyMeUploadsProvider)
                ? l10n.videoAudiencePrivateHelp
                : l10n.videoAudienceLocalHelp,
            style: VineTheme.bodySmallFont(
              color: context.vineColors.onSurfaceVariant,
            ),
          ),
      ],
    );
  }
}
