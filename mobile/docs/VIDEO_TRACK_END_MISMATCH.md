# Audio/video track-end mismatch

An mp4's container duration is its *longest* track. Capture and export pipelines stop the audio and video writers independently, so the two tracks routinely end tens of milliseconds apart, and the file declares the longer one. Playing or exporting to that declared length ends on a stretch where one track has already run out — picture with no sound, or a frozen last frame. On a looping player that stretch is the loop seam (#6386).

Two independent mechanisms correct for this, at two different layers. They are easy to confuse because they are named after the same idea, and issues #7787, #7788 and #7789 all conflate them. This document is the map.

| | Export / render path | Playback path |
|---|---|---|
| Mechanism | `commonTrackEnd` shortens the *recorded clip's stored length* | `VideoClip.trimToCommonTrackEnd` clamps the *clip end the native player uses* |
| Lives in | `mobile/lib/services/video_editor/clip_media_duration.dart` | `mobile/packages/divine_video_player/lib/src/video_clip.dart` |
| Applied at | once per recording, during the recorder's metadata enrichment pass or when clip recovery rebuilds a lost clip; also to each episode when a series is saved as one video or opened in the editor as one | when a `VideoClip` is loaded, per playback surface |
| Landed in | #6439 | #6430 |
| Tolerance | at most 500 ms shortfall, audio track at least `minCommonTrackEnd` | at most 500 ms and at most 10% of playable duration |

## The export path does not use `trimToCommonTrackEnd`

`VideoRenderData.trimToCommonTrackEnd` exists in `pro_video_editor` (2.67.5, `lib/core/models/video/video_render_data_model.dart`) and defaults to `false`. **No render task in this repo sets it.** All twenty-two `VideoRenderData(...)` constructions under `mobile/lib` leave it at the default, as do the `copyWith` calls in `renderWithEncoderFallback` and `clip_mask_render.dart`.

The constructions are spread across the final-export builder and several single-purpose direct renderers. Each is named by the method that builds it rather than by line, because the line numbers in this table went stale with every new renderer. The complete inventory is:

| Render task | Construction | Reaches |
|---|---|---|
| final export (editor render, publish, draft render), transition seam preview, merge clips, and save clip to library | `lib/services/video_editor/video_editor_render_service.dart`, `_concatenateSegments` | `renderWithEncoderFallback` |
| per-clip aspect-ratio normalization before the concatenation | `lib/services/video_editor/clip_normalization_render.dart`, `_renderNormalizedClip` | `renderWithEncoderFallback` |
| limit a clip to the recording limit | `lib/services/video_editor/video_editor_render_service.dart`, `limitClipDuration` | `cancelAndRender` |
| crop to aspect ratio for the gallery save | `lib/services/video_editor/video_editor_render_service.dart`, `cropToAspectRatio` | `cancelAndRender` |
| composite the detached clips over the finished track (the export's second pass) | `lib/services/video_editor/detached_clip_render_pass.dart`, `composite` | `renderWithEncoderFallback` |
| bake a detached clip's speed before it becomes a layer | `lib/services/video_editor/detached_clip_render_pass.dart`, `_resolveVideo` | `renderNativeVideoToFile` |
| render a split-screen layout into one clip | `lib/services/video_editor/split_screen_layout_render_service.dart`, `render` | `renderWithEncoderFallback` |
| bake a split-screen cell's speed before it becomes a layer | `lib/services/video_editor/split_screen_layout_render_service.dart`, `_footageOf` | `cancelAndRender` |
| bake chroma key — two constructions: one keyed segment over a color or image, or a composition for a video or transparent background | `lib/services/video_editor/chroma_key_bake_service.dart`, `buildTask` | `cancelAndRender` |
| bake playback speed | `lib/services/video_editor/clip_speed_render_service.dart`, `_render` | `renderNativeVideoToFile` |
| stabilize clip | `lib/services/video_editor/clip_stabilization_service.dart`, `_stabilizeClip` | `renderNativeVideoToFile` |
| boomerang | `lib/services/video_editor/video_editor_boomerang_service.dart`, `renderBoomerang` | `renderNativeVideoToFile` |
| reverse clip | `lib/services/video_editor/video_editor_reverse_service.dart`, `reverseClip` | `renderNativeVideoToFile` |
| transform clip | `lib/services/video_editor/video_editor_transform_service.dart`, `transformClip` | `renderNativeVideoToFile` |
| loop repair | `lib/services/video_editor/native_loop_alignment_client.dart`, `_render` | `renderNativeVideoToFile`, through `PveLoopNativeBackend` |
| extract a clip's sound under a speed ramp | `lib/services/audio_extraction_service.dart`, `extractRampedAudioForDraft` | `renderNativeVideoToFile` |
| materialize a multi-clip draft for upload | `lib/services/video_publish/draft_upload_materializer.dart`, `materialize` | `renderNativeVideoToFile` |
| cut a rendered video into the parts of a series | `lib/services/video_publish/series_part_cutter.dart`, `cut` | `cancelAndRender` |
| add a download watermark | `lib/services/watermark_download_service.dart`, `_renderWithWatermark` | `renderNativeVideoToFile` |
| save a series as one video | `lib/services/series_video_save_service.dart`, `join` | `renderWithEncoderFallback` |
| fit an episode of another shape into a series opened in the editor | `lib/services/series_video_edit_service.dart`, `_renderCentered` | `renderWithEncoderFallback` |
| Year in Review video | `lib/features/year_in_review/year_in_review_renderer.dart`, `_buildStory` | `renderWithEncoderFallback` |

`renderWithEncoderFallback` retries the encode its caller hands it, which is `cancelAndRender` or `renderNativeVideoToFile`, and `cancelAndRender` ends in `renderNativeVideoToFile`. Every task therefore reaches the native renderer through `renderNativeVideoToFile`.

This is deliberate, and #6439 measured both reasons for it:

- **It fixes the symptom a layer too late.** The trim happens in the native renderer, after the whole editor has already authored trims, layer windows, transitions and filter windows against the un-trimmed length. On a two-clip export with a 300 ms gap per clip, the native trim moved clip 2's start from 3.00 s to 2.70 s while an overlay anchored to clip 2 still fired at 3.00 s — 300 ms late, accumulating across clips. That drift is what #7787 describes.
- **It is Apple-only.** The shipped `pro_video_editor` 2.67.5 still says Android has no equivalent clamp and that compositions ignore the flag. On a Galaxy S25 a 300 ms gap rendered to the same 284 ms with and without it.

Correcting the recorded clip's length instead is platform-independent and keeps the editor timeline and the export in step, so the export follows from the existing per-segment `endTime` with no special-casing.

## Where `trimToCommonTrackEnd` is actually set

Every site below is playback. Sites not listed take the constructor default, `false`.

| Site | Value | Intended? |
|---|---|---|
| `packages/infinite_video_feed/lib/src/utils/source_loader.dart` (`setSourceWithFallbacks` required parameter) | caller-selected | Yes. The feed passes `true`; the subtitle editor passes `false`. Requiring the choice prevents a new caller from inheriting playback policy silently — which is also why the sibling policy flag, `applyTypedFailoverPolicy`, is required rather than defaulted (#8902). The dartdoc describes both as a choice, with no norm to deviate from. |
| `packages/infinite_video_feed/lib/src/widgets/infinite_video_feed.dart` — five sites: the cached file, the network open behind an unreadable cached file, the plain network open, the runtime failover source, and the source retried after processing | `true` | Yes. Looping single-clip feed playback is exactly the case the flag is documented for, and hiding the loop seam on already-published video is why #6430 exists. Named by role rather than by line, because the line numbers here went stale twice (#8901). All five are pinned by the `loop-seam policy` group in `packages/infinite_video_feed/test/src/widgets/infinite_video_feed_test.dart`: flipping any one to `false` fails it (#8899). |
| `lib/widgets/subtitle_editor/subtitle_editor_stage.dart:62` | `false` | Yes, and the rationale is inline: the caption timeline is drawn from the container duration, so a clamp would put the last half-second of the axis out of the preview's reach. |
| `lib/extensions/divine_video_clip_player_mapping.dart` (`toPlayerVideoClip`, editor preview) and `lib/services/video_editor/transition_seam_render_service.dart` (`buildSeamAwarePlayerClips`, seam preview clips) | default `false` | Yes. These are segments of a multi-clip timeline, where the field's own dartdoc says the clamp would cut content rather than a seam. `toPlayerVideoClip` is also how the library preview sheet (`video_clip_preview.dart`, further down) reaches the player, and its `end` already carries the clip's corrected length. |
| `lib/screens/comments/widgets/video_comment_player.dart` | `true` | Yes. It loops one finished clip without a duration axis, so hiding a short track-end seam matches feed playback. It plays on tap, which is why it once needed the `full` buffer profile to have Android read the remote clip's track lengths before the load (#8897); Android now clips at the track end before the first frame on every profile. `video_comment_player_test.dart` pins the flag. |
| `lib/providers/series_playback_providers.dart` (`continuousEpisodeClipProvider`, the cached file and the network clip) | `true` | Yes, although a series playing as one video is a multi-clip timeline. Each clip is a whole published episode rather than a segment of one, so its track-end mismatch would be a gap before the next episode starts, and the feed cuts the same episode off at the same place. Because every clip sets the flag, Android, iOS and macOS also fade out an episode that ends loud when the next one starts silent, which otherwise clicked (#12598). |
| `lib/widgets/camera_tips/camera_tips_video_player.dart` | `true` | Yes. It loops one finished clip without a duration axis, as the feed does. |
| `lib/widgets/owner_media_player.dart` (a creator's own private video) | `true` | Yes. It loops one finished clip without a duration axis, as the feed does. |
| `lib/main_b2_playback_qa.dart` | `true` | Yes. A debug-only entry point for checking B2 playback by hand, so it loads clips the way the feed does. |
| `lib/screens/video_editor/video_clip_chroma_key_screen.dart`, `lib/screens/video_editor/video_clip_transform_screen.dart`, `lib/widgets/video_editor/main_editor/video_editor_canvas.dart` (single-clip trim-drag preview), and `lib/widgets/video_clip/video_clip_preview.dart` (the library preview sheet, through `toPlayerVideoClip`) | default `false` | Yes. All four pass an explicit `end` derived from `clip.duration`, and a second native clamp could shorten playback again and make the timeline endpoint unreachable. Note the scope of the first half of that argument: only a **recorded** clip stores a corrected common track end in `duration` — `commonTrackEnd` has four callers: three in `video_recorder_bloc.dart` and `clip_recovery_service.dart`, and one in `series_video_save_service.dart`, which cuts an episode for the export and stores no clip. An **imported** clip takes `metadata.duration` (`lib/services/video_clip_import_service.dart`, `_durationFor`) and a **re-rendered** clip takes `metaData.duration` (`lib/services/video_editor/video_editor_render_service.dart`), both raw container durations. For those two, `end` can sit past the audio track end. Leaving the flag off is still right here — the clamp is not the fix for that — but the mismatch is real and belongs to the export path in the first half of this document, not to this row. The library preview sheet joined this row in #8898: #8810 had read it as "one finished clip" and set the flag, but its subject is always a library `DivineVideoClip` (its only caller is `clips_tab.dart`), the same subject the two editor screens in this row play. Running the native rule on it produced a *third* boundary rather than removing a seam — Divine's clips are short, and below five seconds the `10%` term binds tighter than the `500 ms` one, so the clamp declined on exactly the clips it was added for. It also ignored the clip's own trim, volume and speed. |
| `lib/screens/video_metadata/video_metadata_preview_screen.dart` and `lib/widgets/video_metadata/modes/classic/video_metadata_classic_preview_thumbnail.dart` | `true` | Yes. These loop the finished render without a duration axis and should use the same loop boundary as the feed that will play that file after publication. |
| `lib/widgets/video_editor/chroma_key/chroma_key_backdrop.dart` | default `false` | Yes. `ChromaKeyBakeService.backdropSegments` tiles the export using the backdrop's container duration. Clamping only the preview would move its loop boundary away from the exported result; the backdrop is muted, so an audio-shorter seam is inaudible. |
| `lib/screens/video_metadata/video_metadata_cover_screen.dart` | default `false` | Yes, and deliberately unlike the row above it. Both surfaces open the **same file** — `state.finalRenderedClip` — from the same publish flow (`video_metadata_capture_app_bar.dart` opens the preview, `video_metadata_capture_clip_preview.dart` opens the cover picker), so one render gets two loop boundaries. That is the intended split: the preview loops with no axis and should match the feed, while the cover picker scrubs against the container duration returned by `getMetadata`, so clamping the player would make the end of that axis unreachable. The axis, not the file, decides. |
| `lib/blocs/video_recorder/video_recorder_bloc.dart` — the two `DivineVideoPlayerController.preload` calls in `_enrichAndSaveClip`, named by role for the same reason as the feed row | default `false` | Yes. These calls only preload metadata and initial buffer data into the native cache; they do not create a looping playback surface. |

Platform support is per-backend and documented on the field. Web and Linux ignore it. Apple reads both tracks before building the composition, local or remote, and starts a looping clip past an empty edit of at most 100 ms that opens either track — `AVPlayerLooper` otherwise held the last frame ~200 ms at every restart. Android takes the track lengths from its own extractor while it parses the container during prepare (`TrackEndCapturingExtractorsFactory`) and clips the source there (`CommonTrackEndMediaSource`), before the first frame, on every source and every `VideoBufferProfile`, with no metadata read in front of the load. The same parse reports where the first frame is shown, and a clip whose picture an empty edit of at most 100 ms delays starts there instead of at zero: every derivative carries a 21–23 ms empty video edit, and media3 honours it, so each restart held the previous lap's last frame that much longer. Apple needs no such trim — the edit costs nothing under `AVPlayerLooper` (divinevideo/divine-blossom#235). Until then Android read the lengths a second time with a `MediaExtractor`: a `full` player waited for that read (#8897), and a `feed` player started at once and installed a late clamp at the first loop restart by swapping its item, which re-prepared the source and froze that restart for ~300 ms on every video opened from a grid or started cold. Neither platform clamps an HLS source: an HLS asset exposes no tracks to Apple, and a playlist has no container for Android to read them from.

## What the record says, and what the code says

PR #6439's description frames its first, abandoned revision — which did pass `trimToCommonTrackEnd` into the native renderer — and then explains under "Why not fix this at export time" that the merged version does not. The merged diff touches five files (`video_recorder_bloc.dart`, `clip_manager_provider.dart`, `clip_media_duration.dart`, and their two tests) and contains no occurrence of `trimToCommonTrackEnd`.

So the premise shared by #7787, #7788 and #7789 — that `_concatenateSegments` passes the flag to its render callers — does not hold against `main`. `_concatenateSegments` has never passed it, and the flag those issues name belongs to the player, from #6430.
