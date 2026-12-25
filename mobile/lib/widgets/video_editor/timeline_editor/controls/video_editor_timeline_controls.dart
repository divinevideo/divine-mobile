import 'package:divine_ui/divine_ui.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/widgets/aspect_ratio_icon_stretch.dart';
import 'package:openvine/widgets/video_editor/timeline_editor/controls/video_editor_timeline_action_bar.dart';

class VideoEditorTimelineControls extends StatelessWidget {
  const VideoEditorTimelineControls({
    required this.onDone,
    this.onDelete,
    this.onEdit,
    this.onFitClips,
    this.isFitClipsLocked = false,
    this.onFade,
    this.hasFade = false,
    this.fadeIcon = DivineIconName.speakerHigh,
    this.fadeSemanticLabel,
    this.onDucking,
    this.isDucking = false,
    this.onVoiceEffect,
    this.hasVoiceEffect = false,
    this.onEqualizer,
    this.hasEqualizer = false,
    this.equalizerSemanticLabel,
    this.onDuplicated,
    this.onSplit,
    this.onSeparate,
    this.onFreezeFrame,
    this.isFreezingFrame = false,
    this.onDetach,
    this.isDetaching = false,
    this.onReattach,
    this.onBackdrop,
    this.isChangingBackdrop = false,
    this.onAnimate,
    this.onKeyframes,
    this.hasKeyframes = false,
    this.isOnKeyframe = false,
    this.onTrack,
    this.hasTrack = false,
    this.trackSemanticLabel,
    this.onStyles,
    this.onSpeed,
    this.hasSpeed = false,
    this.speedSemanticLabel,
    this.onTransform,
    this.onChromaKey,
    this.isChromaKeying = false,
    this.hasChromaKey = false,
    this.onShapeMask,
    this.hasShapeMask = false,
    this.onOpacity,
    this.hasOpacity = false,
    this.onBlendMode,
    this.hasBlendMode = false,
    this.onReversed,
    this.isReversed = false,
    this.isReverseDisabled = false,
    this.onBoomerang,
    this.isBoomerang = false,
    this.isBoomeranging = false,
    this.onStabilize,
    this.isStabilized = false,
    this.isStabilizing = false,
    this.onExtractAudio,
    this.isExtractingAudio = false,
    this.isSplitting = false,
    this.onSaveToLibrary,
    this.isSavingToLibrary = false,
    this.isSaveToLibraryDisabled = false,
    this.onCopyStyle,
    this.copyStyleSemanticLabel,
    this.onPasteStyle,
    this.canPasteStyle = false,
    this.pasteStyleSemanticLabel,
    this.onMultiSelect,
    this.multiSelectSemanticLabel,
    this.onSwitchAspectRatio,
    this.isSquareVideo = false,
    this.isAspectRatioSwitchDisabled = false,
    this.transformSemanticLabel,
    this.keyframesSemanticLabel,
    this.extraControls = const [],
    super.key,
  });

  /// Extra controls inserted before the Done button — used by the stop-motion
  /// action bar to add the per-frame "frames per image" button.
  final List<Widget> extraControls;

  final VoidCallback? onDelete;
  final VoidCallback? onEdit;

  /// Trims the clips so the video ends with the selected sound and locks it
  /// there, or unlocks them when [isFitClipsLocked]. Sounds only.
  final VoidCallback? onFitClips;

  /// Whether the clips are locked to the selected sound, which highlights the
  /// Fit clips action and makes it unlock them.
  final bool isFitClipsLocked;

  /// Opens the fade in / fade out sheet. Sound and effect overlays only.
  final VoidCallback? onFade;

  /// Whether the selected sound or effect already fades in or out, which
  /// highlights the action so the fade is visible from the timeline.
  final bool hasFade;

  /// The fade button's icon. Defaults to the sound's speaker; an effect
  /// passes one that shows its strength rising and falling.
  final DivineIconName fadeIcon;

  /// Overrides the fade button's accessibility label. Defaults to the
  /// sound-oriented copy; effect overlays pass an effect-specific label.
  final String? fadeSemanticLabel;

  /// Opens the sheet that lets the selected sound get quieter while a
  /// voice-over talks. Sounds other than voice-overs only.
  final VoidCallback? onDucking;

  /// Whether the selected sound already ducks under the voice-over, which
  /// highlights the action.
  final bool isDucking;

  /// Opens the voice effect sheet. Sounds only.
  final VoidCallback? onVoiceEffect;

  /// Whether the selected sound plays with an effect or noise reduction,
  /// which highlights the action so the effect is visible from the timeline.
  final bool hasVoiceEffect;

  /// Opens the equalizer of the selected clip or sound.
  ///
  /// A sound shows it with its other sound actions, after the voice effect.
  /// A clip, whose bar leads with the actions used most, shows it with its
  /// other audio action, right after [onExtractAudio].
  final VoidCallback? onEqualizer;

  /// Whether the selected clip or sound already plays with an equalizer, so
  /// the action shows as set.
  final bool hasEqualizer;

  /// What a screen reader says the equalizer action does; the one for a sound
  /// when null.
  final String? equalizerSemanticLabel;
  final VoidCallback? onDuplicated;
  final VoidCallback? onSplit;

  /// Breaks the selected drawing into one layer per stroke. Drawings with
  /// more than one stroke only; the inverse of Combine in multi-select.
  final VoidCallback? onSeparate;

  /// Holds the frame under the playhead still for a beat.
  final VoidCallback? onFreezeFrame;

  /// Whether that still is currently rendering. Shows the action as a
  /// spinner, matching the other render actions.
  final bool isFreezingFrame;

  /// Lifts the active clip off the timeline and onto the canvas as a layer.
  final VoidCallback? onDetach;

  /// Whether the active clip's replacement still is currently rendering. Shows
  /// the action as a spinner, matching the other render actions.
  final bool isDetaching;

  /// Puts a detached clip's layer back onto the timeline as a clip.
  final VoidCallback? onReattach;

  /// Opens the backdrop picker for the still that holds a detached clip's
  /// slot. Placeholder clips only.
  final VoidCallback? onBackdrop;

  /// Whether that still's replacement is currently rendering. Shows the action
  /// as a spinner, matching the other render actions.
  final bool isChangingBackdrop;

  /// Opens the layer enter/leave animation picker. Layer overlays only.
  final VoidCallback? onAnimate;

  /// Opens the keyframe sheet of the selected layer, or the motion editor of
  /// the selected clip. Items that keyframes can move only.
  final VoidCallback? onKeyframes;

  /// Whether the item already has keyframes, which highlights the action the
  /// way [hasChromaKey] does.
  final bool hasKeyframes;

  /// The keyframe action's semantic label, when it is not a layer's: a clip's
  /// keyframes pan, zoom and turn its picture.
  final String? keyframesSemanticLabel;

  /// Whether the playhead is on one of the layer's keyframes, which fills the
  /// action's diamond in, as the keyframe's own diamond on the timeline is.
  final bool isOnKeyframe;

  /// Frames the object the selected layer, or the centre of the selected
  /// effect, should follow and tracks it. Layer overlays that keyframes can
  /// move, and effects whose centre can be moved, only.
  final VoidCallback? onTrack;

  /// Whether the item already follows a tracked object, which highlights
  /// the action the way [hasKeyframes] does. Effect overlays only: a tracked
  /// layer shows its path as keyframes.
  final bool hasTrack;

  /// Overrides the track button's accessibility label. Defaults to the
  /// layer-oriented copy; effect overlays pass an effect-specific label.
  final String? trackSemanticLabel;

  /// Opens the saved title styles sheet. Text overlays only.
  final VoidCallback? onStyles;
  final VoidCallback? onSpeed;

  /// Whether the selected sound plays at a speed other than 1, which
  /// highlights the Speed action. Sound overlays only.
  final bool hasSpeed;

  /// Overrides the speed button's accessibility label. Defaults to the
  /// clip-oriented copy; sound overlays pass a sound-specific label.
  final String? speedSemanticLabel;
  final VoidCallback? onTransform;

  /// Overrides the transform button's accessibility label. Defaults to the
  /// clip-oriented copy; the stop-motion action bar passes a frame-specific
  /// label because it transforms a single still, not the clip.
  final String? transformSemanticLabel;

  /// Opens the green-screen editor for the active clip.
  final VoidCallback? onChromaKey;

  /// Whether the active clip's green screen is currently being baked into its
  /// file. Shows the action as a spinner, matching the other render actions.
  final bool isChromaKeying;

  /// Whether the active clip already carries a green screen, which
  /// highlights the action so the effect is visible from the timeline.
  final bool hasChromaKey;

  /// Opens the shape mask editor for the selected clip or layer.
  final VoidCallback? onShapeMask;

  /// Whether the selected clip or layer already shows through a shape mask,
  /// which highlights the action the way [hasChromaKey] does.
  final bool hasShapeMask;

  /// Opens the opacity slider for a layer.
  final VoidCallback? onOpacity;

  /// Whether the layer is already see-through somewhere, which highlights the
  /// action the way [hasChromaKey] does.
  final bool hasOpacity;

  /// Opens the blend modes for a layer.
  final VoidCallback? onBlendMode;

  /// Whether the layer is already blended with the video beneath it, which
  /// highlights the action the way [hasChromaKey] does.
  final bool hasBlendMode;

  final VoidCallback? onReversed;
  final bool isReversed;

  /// Whether Reverse should be shown disabled: a boomerang plays the same
  /// backwards as forwards. Greyed rather than removed, so the actions after
  /// it stay put.
  final bool isReverseDisabled;

  /// Turns the clip into a boomerang that plays forward and then backward, or
  /// back into the clip it was made from when [isBoomerang].
  final VoidCallback? onBoomerang;

  /// Whether the clip is a boomerang, which highlights the action the way
  /// [isReversed] does.
  final bool isBoomerang;

  /// Whether the clip's boomerang is rendering, which shows the action as a
  /// spinner.
  final bool isBoomeranging;

  /// Steadies a shaky clip, or restores it when [isStabilized].
  final VoidCallback? onStabilize;

  /// Whether the clip is stabilized, which highlights the action the way
  /// [isReversed] does.
  final bool isStabilized;

  /// Whether the clip is being stabilized, which disables the action.
  final bool isStabilizing;
  final VoidCallback? onExtractAudio;
  final bool isExtractingAudio;

  /// Whether a split of the active clip is currently rendering. Renders the
  /// Split action disabled (rather than removing it) so the control stays in
  /// place instead of confusingly disappearing mid-operation.
  final bool isSplitting;

  /// Saves the active clip to the clip library as a standalone clip.
  final VoidCallback? onSaveToLibrary;

  /// Whether the active clip is currently being re-encoded for the library.
  /// Shows the Save action as a spinner.
  final bool isSavingToLibrary;

  /// Whether Save should be shown disabled because a library re-encode of some
  /// (possibly other) clip is already running. Only one save runs at a time, so
  /// the button is greyed rather than left tappable-but-ignored. Distinct from
  /// [isSavingToLibrary], which additionally swaps the button for a spinner on
  /// the clip actually being saved.
  final bool isSaveToLibraryDisabled;

  /// Copies the style of the selected clip or layer, for [onPasteStyle] to
  /// put on others.
  final VoidCallback? onCopyStyle;

  /// What a screen reader says [onCopyStyle] does.
  final String? copyStyleSemanticLabel;

  /// Puts the copied style on the selected clip or layer.
  final VoidCallback? onPasteStyle;

  /// Whether a style that fits is copied. The paste action stays in place but
  /// disabled while there is none, so copying one does not reshuffle the bar.
  final bool canPasteStyle;

  /// What a screen reader says [onPasteStyle] does.
  final String? pasteStyleSemanticLabel;
  final VoidCallback? onMultiSelect;

  /// Overrides the multi-select button's accessibility label. Defaults to the
  /// clip-oriented copy; draw-layer callers pass a drawing-specific label.
  final String? multiSelectSemanticLabel;

  /// Switches the whole video between square and 9:16. The button names the
  /// shape a tap switches to.
  final VoidCallback? onSwitchAspectRatio;

  /// Whether the video is square now, so [onSwitchAspectRatio] makes it 9:16.
  final bool isSquareVideo;

  /// Keeps [onSwitchAspectRatio] in place but disabled, while a clip is still
  /// being rendered.
  final bool isAspectRatioSwitchDisabled;
  final VoidCallback? onDone;

  @override
  Widget build(BuildContext context) {
    final equalizer = onEqualizer == null
        ? null
        : TimelineActionButton(
            key: const ValueKey('equalizer'),
            icon: .faders,
            label: context.l10n.videoEditorEqualizerLabel,
            semanticLabel:
                equalizerSemanticLabel ??
                context.l10n.videoEditorEqualizerSoundSemanticLabel,
            onPressed: onEqualizer,
            type: hasEqualizer ? .primary : .secondary,
          );
    final equalizerWithClipAudio = onExtractAudio != null;
    // Each tile is keyed, so it keeps its own fill fade and icon swap when
    // another selection adds or drops a tile before it.
    return TimelineActionBar(
      actions: [
        if (onDelete != null)
          TimelineActionButton(
            key: const ValueKey('delete'),
            icon: .trash,
            label: context.l10n.videoEditorDeleteLabel,
            semanticLabel:
                context.l10n.videoEditorDeleteSelectedItemSemanticLabel,
            onPressed: onDelete,
            type: .error,
          ),
        if (onEdit != null)
          TimelineActionButton(
            key: const ValueKey('edit'),
            icon: .pencilSimple,
            label: context.l10n.videoEditorEditLabel,
            semanticLabel:
                context.l10n.videoEditorEditSelectedItemSemanticLabel,
            onPressed: onEdit,
          ),
        if (onFade != null)
          TimelineActionButton(
            key: const ValueKey('fade'),
            icon: fadeIcon,
            label: context.l10n.videoEditorFadeLabel,
            semanticLabel:
                fadeSemanticLabel ??
                context.l10n.videoEditorFadeSoundSemanticLabel,
            onPressed: onFade,
            type: hasFade ? .primary : .secondary,
          ),
        if (onDucking != null)
          TimelineActionButton(
            key: const ValueKey('ducking'),
            icon: .chatCircle,
            label: context.l10n.videoEditorDuckingLabel,
            semanticLabel: context.l10n.videoEditorDuckingSemanticLabel,
            onPressed: onDucking,
            type: isDucking ? .primary : .secondary,
          ),
        if (onVoiceEffect != null)
          TimelineActionButton(
            key: const ValueKey('voiceEffect'),
            icon: .microphone,
            label: context.l10n.videoEditorVoiceEffectLabel,
            semanticLabel: context.l10n.videoEditorVoiceEffectSemanticLabel,
            onPressed: onVoiceEffect,
            type: hasVoiceEffect ? .primary : .secondary,
          ),
        if (equalizer != null && !equalizerWithClipAudio) equalizer,
        if (onFitClips != null)
          TimelineActionButton(
            key: const ValueKey('fitClips'),
            icon: .fitClips,
            label: context.l10n.videoEditorFitClipsLabel,
            semanticLabel: isFitClipsLocked
                ? context.l10n.videoEditorUnlockClipsSemanticLabel
                : context.l10n.videoEditorFitClipsSemanticLabel,
            onPressed: onFitClips,
            type: isFitClipsLocked ? .primary : .secondary,
          ),
        if (onDuplicated != null)
          TimelineActionButton(
            key: const ValueKey('duplicated'),
            icon: .copy,
            label: context.l10n.videoEditorDuplicateLabel,
            semanticLabel:
                context.l10n.videoEditorDuplicateSelectedItemSemanticLabel,
            onPressed: onDuplicated,
          ),
        if (onSplit != null)
          TimelineActionButton(
            key: const ValueKey('split'),
            icon: .scissors,
            label: context.l10n.videoEditorSplitLabel,
            semanticLabel:
                context.l10n.videoEditorSplitSelectedClipSemanticLabel,
            onPressed: isSplitting ? null : onSplit,
          ),
        if (onSeparate != null)
          TimelineActionButton(
            key: const ValueKey('separate'),
            icon: .separate,
            label: context.l10n.videoEditorSeparateLabel,
            semanticLabel: context.l10n.videoEditorSeparateDrawingSemanticLabel,
            onPressed: onSeparate,
          ),
        if (onDetach != null)
          TimelineActionButton(
            key: const ValueKey('detach'),
            icon: .stackSimple,
            label: context.l10n.videoEditorDetachLabel,
            semanticLabel: context.l10n.videoEditorDetachSemanticLabel,
            onPressed: isDetaching ? null : onDetach,
            isLoading: isDetaching,
          ),
        if (onReattach != null)
          TimelineActionButton(
            key: const ValueKey('reattach'),
            icon: .arrowBendDownLeft,
            label: context.l10n.videoEditorReattachLabel,
            semanticLabel: context.l10n.videoEditorReattachSemanticLabel,
            onPressed: onReattach,
          ),
        if (onBackdrop != null)
          TimelineActionButton(
            key: const ValueKey('backdrop'),
            icon: .image,
            label: context.l10n.videoEditorBackdropLabel,
            semanticLabel: context.l10n.videoEditorBackdropSemanticLabel,
            onPressed: isChangingBackdrop ? null : onBackdrop,
            isLoading: isChangingBackdrop,
          ),
        if (onAnimate != null)
          TimelineActionButton(
            key: const ValueKey('animate'),
            icon: .animation,
            label: context.l10n.videoEditorLayerAnimationLabel,
            semanticLabel:
                context.l10n.videoEditorLayerAnimationButtonSemanticLabel,
            onPressed: onAnimate,
          ),
        if (onKeyframes != null)
          TimelineActionButton(
            key: const ValueKey('keyframes'),
            icon: isOnKeyframe ? .diamondFill : .diamond,
            iconSwapTransition: _keyframeFill(filling: isOnKeyframe),
            label: context.l10n.videoEditorKeyframesLabel,
            semanticLabel:
                keyframesSemanticLabel ??
                context.l10n.videoEditorKeyframesButtonSemanticLabel,
            onPressed: onKeyframes,
            type: hasKeyframes ? .primary : .secondary,
          ),
        if (onTrack != null)
          TimelineActionButton(
            key: const ValueKey('track'),
            icon: .crosshair,
            label: context.l10n.videoEditorTrackLabel,
            semanticLabel:
                trackSemanticLabel ??
                context.l10n.videoEditorTrackButtonSemanticLabel,
            onPressed: onTrack,
            type: hasTrack ? .primary : .secondary,
          ),
        if (onStyles != null)
          TimelineActionButton(
            key: const ValueKey('styles'),
            icon: .bookmarkSimple,
            label: context.l10n.videoEditorTitleStylesLabel,
            semanticLabel:
                context.l10n.videoEditorTitleStylesButtonSemanticLabel,
            onPressed: onStyles,
          ),
        if (onSpeed != null)
          TimelineActionButton(
            key: const ValueKey('speed'),
            icon: .lightning,
            label: context.l10n.videoEditorSpeedLabel,
            semanticLabel:
                speedSemanticLabel ??
                context.l10n.videoEditorSetClipSpeedSemanticLabel,
            onPressed: isExtractingAudio ? null : onSpeed,
            type: hasSpeed ? .primary : .secondary,
          ),
        if (onTransform != null)
          TimelineActionButton(
            key: const ValueKey('transform'),
            icon: .cropRotate,
            label: context.l10n.videoEditorTransformLabel,
            semanticLabel:
                transformSemanticLabel ??
                context.l10n.videoEditorTransformSelectedClipSemanticLabel,
            onPressed: onTransform,
          ),
        if (onChromaKey != null)
          TimelineActionButton(
            key: const ValueKey('chromaKey'),
            icon: .colorMask,
            label: context.l10n.videoEditorChromaKeyLabel,
            semanticLabel: context.l10n.videoEditorChromaKeySemanticLabel,
            onPressed: isChromaKeying ? null : onChromaKey,
            isLoading: isChromaKeying,
            type: hasChromaKey ? .primary : .secondary,
          ),
        if (onShapeMask != null)
          TimelineActionButton(
            key: const ValueKey('shapeMask'),
            icon: .heart,
            label: context.l10n.videoEditorShapeMaskLabel,
            semanticLabel: context.l10n.videoEditorShapeMaskSemanticLabel,
            onPressed: onShapeMask,
            type: hasShapeMask ? .primary : .secondary,
          ),
        if (onOpacity != null)
          TimelineActionButton(
            key: const ValueKey('opacity'),
            icon: .dropHalf,
            label: context.l10n.videoEditorOpacityLabel,
            semanticLabel: context.l10n.videoEditorOpacitySemanticLabel,
            onPressed: onOpacity,
            type: hasOpacity ? .primary : .secondary,
          ),
        if (onBlendMode != null)
          TimelineActionButton(
            key: const ValueKey('blendMode'),
            icon: .intersect,
            label: context.l10n.videoEditorBlendLabel,
            semanticLabel: context.l10n.videoEditorBlendSemanticLabel,
            onPressed: onBlendMode,
            type: hasBlendMode ? .primary : .secondary,
          ),
        if (onReversed != null)
          TimelineActionButton(
            key: const ValueKey('reversed'),
            icon: .arrowCounterClockwise,
            label: context.l10n.videoEditorReverseLabel,
            semanticLabel: context.l10n.videoEditorReverseClipSemanticLabel,
            onPressed: isReverseDisabled ? null : onReversed,
            type: isReversed ? .primary : .secondary,
          ),
        if (onBoomerang != null)
          TimelineActionButton(
            key: const ValueKey('boomerang'),
            icon: .infinity,
            label: context.l10n.videoEditorBoomerangLabel,
            semanticLabel: context.l10n.videoEditorBoomerangClipSemanticLabel,
            onPressed: isBoomeranging ? null : onBoomerang,
            isLoading: isBoomeranging,
            type: isBoomerang ? .primary : .secondary,
          ),
        if (onStabilize != null)
          TimelineActionButton(
            key: const ValueKey('stabilize'),
            icon: .stabilization,
            label: context.l10n.videoEditorStabilizeLabel,
            semanticLabel: context.l10n.videoEditorStabilizeSemanticLabel,
            onPressed: isStabilizing ? null : onStabilize,
            isLoading: isStabilizing,
            type: isStabilized ? .primary : .secondary,
          ),
        if (onExtractAudio != null)
          TimelineActionButton(
            key: const ValueKey('extractAudio'),
            icon: .waveform,
            label: context.l10n.videoEditorExtractAudioLabel,
            semanticLabel:
                context.l10n.videoEditorExtractAudioFromClipSemanticLabel,
            onPressed: isExtractingAudio ? null : onExtractAudio,
            isLoading: isExtractingAudio,
          ),
        if (equalizer != null && equalizerWithClipAudio) equalizer,
        if (onFreezeFrame != null)
          TimelineActionButton(
            key: const ValueKey('freezeFrame'),
            icon: .pauseCircle,
            label: context.l10n.videoEditorFreezeFrameLabel,
            semanticLabel: context.l10n.videoEditorFreezeFrameSemanticLabel,
            onPressed: isFreezingFrame ? null : onFreezeFrame,
            isLoading: isFreezingFrame,
          ),
        if (onSaveToLibrary != null)
          TimelineActionButton(
            key: const ValueKey('saveToLibrary'),
            icon: .save,
            label: context.l10n.videoEditorSaveClip,
            semanticLabel: context.l10n.videoEditorSaveSelectedClip,
            onPressed: isSavingToLibrary || isSaveToLibraryDisabled
                ? null
                : onSaveToLibrary,
            isLoading: isSavingToLibrary,
          ),
        if (onCopyStyle != null)
          TimelineActionButton(
            key: const ValueKey('copyStyle'),
            icon: .paintBrush,
            label: context.l10n.videoEditorCopyStyleLabel,
            semanticLabel:
                copyStyleSemanticLabel ??
                context.l10n.videoEditorCopyClipStyleSemanticLabel,
            onPressed: onCopyStyle,
          ),
        if (onPasteStyle != null)
          TimelineActionButton(
            key: const ValueKey('pasteStyle'),
            icon: .paintBucket,
            label: context.l10n.videoEditorPasteStyleLabel,
            semanticLabel:
                pasteStyleSemanticLabel ??
                context.l10n.videoEditorPasteClipStyleSemanticLabel,
            onPressed: canPasteStyle ? onPasteStyle : null,
          ),
        if (onMultiSelect != null)
          TimelineActionButton(
            key: const ValueKey('multiSelect'),
            icon: .checks,
            label: context.l10n.videoEditorMultiSelectLabel,
            semanticLabel:
                multiSelectSemanticLabel ??
                context.l10n.videoEditorMultiSelectSemanticLabel,
            onPressed: onMultiSelect,
          ),
        if (onSwitchAspectRatio != null)
          TimelineActionButton(
            key: const ValueKey('switchAspectRatio'),
            icon: isSquareVideo ? .cropPortrait : .cropSquare,
            // The icon shows the format a tap switches to.
            iconSwapTransition: aspectRatioIconStretch(
              toSquare: !isSquareVideo,
            ),
            label: isSquareVideo
                ? context.l10n.videoEditorMakeVerticalLabel
                : context.l10n.videoEditorMakeSquareLabel,
            semanticLabel: isSquareVideo
                ? context.l10n.videoEditorMakeVerticalSemanticLabel
                : context.l10n.videoEditorMakeSquareSemanticLabel,
            onPressed: isAspectRatioSwitchDisabled ? null : onSwitchAspectRatio,
          ),
        ...extraControls,
        TimelineActionButton(
          key: const ValueKey('done'),
          icon: .check,
          label: context.l10n.videoEditorDoneLabel,
          semanticLabel:
              context.l10n.videoEditorFinishTimelineEditingSemanticLabel,
          onPressed: onDone,
        ),
      ],
    );
  }
}

/// Fills the keyframe diamond from its centre as the playhead lands on a
/// keyframe, and empties it back into the centre as it leaves: the outline
/// stays put while the filled diamond grows or shrinks inside it.
DivineIconSwapTransitionBuilder _keyframeFill({required bool filling}) {
  return (child, progress, {required incoming}) {
    // The filled diamond comes in while filling and goes out while emptying;
    // the outline is drawn as is.
    if (incoming != filling) return child;
    return Transform.scale(
      scale: filling
          ? Curves.easeOutBack.transform(progress)
          : 1 - Curves.easeIn.transform(progress),
      child: child,
    );
  };
}
