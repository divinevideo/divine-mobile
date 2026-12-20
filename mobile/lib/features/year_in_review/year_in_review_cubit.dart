// ABOUTME: Owns loading, private rendering and explicit publishing for a recap.

import 'dart:async';
import 'dart:io';

import 'package:bloc/bloc.dart';
import 'package:models/models.dart'
    show
        VineSound,
        hasSoundCreditPrefix,
        optionalSoundCreditPrefix,
        soundCreditsFromContent,
        withSoundCreditLines;
import 'package:nostr_sdk/nip19/pubkey_for_logs.dart';
import 'package:openvine/blocs/close_guard.dart';
import 'package:openvine/exceptions/video_exceptions.dart';
import 'package:openvine/features/year_in_review/year_in_review_publish.dart';
import 'package:openvine/features/year_in_review/year_in_review_renderer.dart';
import 'package:openvine/features/year_in_review/year_in_review_repository.dart';
import 'package:openvine/features/year_in_review/year_in_review_sound_credits.dart';
import 'package:openvine/features/year_in_review/year_in_review_sound_credits_repository.dart';
import 'package:openvine/features/year_in_review/year_in_review_sound_takedowns.dart';
import 'package:unified_logger/unified_logger.dart';

enum YearInReviewOperation { idle, loading, rendering, publishing }

enum YearInReviewFailure { load, render, publish }

/// Posts a finished recap. It must await `checkSounds` right before it makes
/// the post public, after any upload.
typedef YearInReviewPublish = Future<Uri> Function(
  File file,
  String title,
  String caption,
  YearInReviewRecap recap,
  Future<void> Function() checkSounds,
);

class YearInReviewState {
  const YearInReviewState({
    this.recap,
    this.file,
    this.published,
    this.soundCredits = const [],
    this.audioSources = const {},
    this.operation = YearInReviewOperation.idle,
    this.failure,
  });

  final YearInReviewRecap? recap;
  final File? file;

  /// Sound credits of the clips [file] actually contains.
  final List<String> soundCredits;

  /// Addresses of the videos whose audio can be heard in [file].
  final Set<String> audioSources;
  final Uri? published;
  final YearInReviewOperation operation;
  final YearInReviewFailure? failure;

  bool get isBusy => operation != YearInReviewOperation.idle;
}

class YearInReviewCubit extends Cubit<YearInReviewState>
    with CloseGuardedEmit<YearInReviewState> {
  YearInReviewCubit({
    required this.owner,
    required YearInReviewRepository repository,
    required Future<YearInReviewRender> Function(YearInReviewRenderRequest)
    render,
    required Future<void> Function() cancelRender,
    required YearInReviewPublish publish,
    required Future<Map<String, VineSound>> Function() loadManifestSounds,
    required YearInReviewSoundTakedowns soundTakedowns,
    YearInReviewSoundCreditsRepository? soundCreditsRepository,
  }) : _repository = repository,
       _loadManifestSounds = loadManifestSounds,
       _soundTakedowns = soundTakedowns,
       _soundCreditsRepository = soundCreditsRepository,
       _render = render,
       _cancelRender = cancelRender,
       _publish = publish,
       super(const YearInReviewState());

  static const year = 2026;

  final String owner;
  final YearInReviewRepository _repository;
  final Future<YearInReviewRender> Function(YearInReviewRenderRequest) _render;
  final Future<void> Function() _cancelRender;
  final YearInReviewPublish _publish;
  final Future<Map<String, VineSound>> Function() _loadManifestSounds;
  final YearInReviewSoundTakedowns _soundTakedowns;
  final YearInReviewSoundCreditsRepository? _soundCreditsRepository;
  final _closed = Completer<void>();
  bool _closing = false;

  Future<void> load() async {
    if (_closing || state.isBusy) return;
    emit(const YearInReviewState(operation: YearInReviewOperation.loading));
    try {
      final recap = await _repository.load(owner: owner, year: year);
      if (!_closing) emitIfOpen(YearInReviewState(recap: recap));
    } catch (error, stackTrace) {
      if (_closing) return;
      _logFailure('load', error, stackTrace);
      emitIfOpen(const YearInReviewState(failure: YearInReviewFailure.load));
    }
  }

  Future<void> render(YearInReviewRenderRequest request) async {
    final recap = state.recap;
    if (_closing || recap == null || state.isBusy || state.file != null) return;
    emit(
      YearInReviewState(
        recap: recap,
        operation: YearInReviewOperation.rendering,
      ),
    );
    try {
      // Freeze the selected sources and credits before any metadata read.
      var prepared = request.withClips(
        List.unmodifiable([
          for (final clip in request.clips)
            clip.withSoundCredits(List.unmodifiable(clip.soundCredits)),
        ]),
      );
      // First, so a silenced clip is never looked up for a credit.
      if (prepared.clips.any((clip) => clip.includeAudio)) {
        prepared = prepared.withClips(
          await _soundTakedowns.silence(prepared.clips),
        );
        if (_closing) return;
      }
      if (prepared.clips.any(_needsBundledCredit)) {
        prepared = await _withBundledSoundCredits(prepared);
        // Nothing is rendering yet, so close() had nothing to cancel.
        if (_closing) return;
      }
      if (_soundCreditsRepository != null &&
          prepared.clips.any(_needsReferencedCredit)) {
        prepared = await _withReferencedSoundCredits(prepared);
        if (_closing) return;
      }
      final rendered = await _render(prepared);
      if (_closing) {
        await _remove(rendered.file);
        return;
      }
      emitIfOpen(
        YearInReviewState(
          recap: recap,
          file: rendered.file,
          soundCredits: List.unmodifiable(rendered.soundCredits),
          audioSources: Set.unmodifiable(rendered.audioSources),
        ),
      );
    } catch (error, stackTrace) {
      if (_closing) return;
      _logFailure('render', error, stackTrace);
      emitIfOpen(
        YearInReviewState(recap: recap, failure: YearInReviewFailure.render),
      );
    }
  }

  static bool _needsBundledCredit(YearInReviewRenderClip clip) =>
      clip.includeAudio && clip.bundledSoundId != null;

  /// Adds the credit of each app sound an audible clip references. A failed
  /// manifest read throws, so the render fails visibly instead of exporting
  /// the sound without its credit.
  Future<YearInReviewRenderRequest> _withBundledSoundCredits(
    YearInReviewRenderRequest request,
  ) async {
    final sounds = await _loadManifestSounds();
    return request.withClips([
      for (final clip in request.clips)
        switch (_needsBundledCredit(clip)
            ? sounds[clip.bundledSoundId]
            : null) {
          final sound? => clip.withSoundCredits(
            withBundledSoundCredit(clip.soundCredits, sound),
          ),
          null => clip,
        },
    ]);
  }

  static bool _needsReferencedCredit(YearInReviewRenderClip clip) =>
      clip.includeAudio && clip.soundEventId != null;

  /// Adds a resolved credit unless a structured credit already proves the
  /// same claim, including its licence URIs. Legacy comma-separated credits
  /// keep both lines because their field boundaries are ambiguous.
  Future<YearInReviewRenderRequest> _withReferencedSoundCredits(
    YearInReviewRenderRequest request,
  ) async {
    final repository = _soundCreditsRepository;
    final references = request.clips.where(_needsReferencedCredit).toList();
    if (repository == null || references.isEmpty) return request;
    final credits = await repository.resolve(
      references.map((clip) => clip.soundEventId!),
      cancelled: _closed.future,
    );
    return request.withClips(
      List.unmodifiable([
        for (final clip in request.clips)
          if (credits[clip.soundEventId?.toLowerCase()] case final credit?
              when _needsReferencedCredit(clip) &&
                  !_carriesCredit(clip.soundCredits, credit))
            clip.withSoundCredits(
              List.unmodifiable({
                ...clip.soundCredits,
                credit,
              }),
            )
          else
            clip,
      ]),
    );
  }

  static bool _carriesCredit(List<String> lines, String resolved) {
    if (lines.contains(resolved)) return true;
    if (!resolved.startsWith(optionalSoundCreditPrefix)) return false;
    final required = soundCreditsFromContent(resolved).singleOrNull;
    if (required == null) return false;
    return lines.any((line) {
      if (!line.startsWith(optionalSoundCreditPrefix)) return false;
      final existing = soundCreditsFromContent(line).singleOrNull;
      if (existing == null ||
          existing.work != required.work ||
          existing.license != required.license) {
        return false;
      }
      final actualUris = required.licenseUris;
      final existingUris = existing.licenseUris;
      // An unknown URI adds no information to a richer published credit.
      // Explicit URI sets must agree, including additional licence choices.
      return actualUris.isEmpty ||
          (existingUris.length == actualUris.length &&
              existingUris.containsAll(actualUris));
    });
  }

  Future<void> publish({required String title, required String caption}) async {
    final recap = state.recap;
    final file = state.file;
    final soundCredits = state.soundCredits;
    final audioSources = state.audioSources;
    if (_closing ||
        recap == null ||
        file == null ||
        state.isBusy ||
        state.published != null) {
      return;
    }
    emit(
      YearInReviewState(
        recap: recap,
        file: file,
        soundCredits: soundCredits,
        audioSources: audioSources,
        operation: YearInReviewOperation.publishing,
      ),
    );
    try {
      Future<void> checkSounds() async {
        final takenDown = await _soundTakedowns.takenDownAmong(audioSources);
        if (takenDown.isNotEmpty) {
          throw const YearInReviewSoundTakenDownException();
        }
      }

      // Also before the upload, so a taken-down sound is not sent at all.
      await checkSounds();
      final published = await _publish(
        file,
        title,
        // NIP-21 audio links precede the final canonical credit block so
        // readers can still recognize and display attributed sounds.
        withSoundCreditLines(
          withSoundCreditLines(
            caption,
            soundCredits.where((line) => !hasSoundCreditPrefix(line)),
          ),
          soundCredits.where(hasSoundCreditPrefix),
        ),
        recap,
        checkSounds,
      );
      if (_closing) return;
      emitIfOpen(
        YearInReviewState(
          recap: recap,
          file: file,
          soundCredits: soundCredits,
          audioSources: audioSources,
          published: published,
        ),
      );
    } on YearInReviewSoundTakenDownException catch (error, stackTrace) {
      _logFailure('publish', error, stackTrace);
      // The sound is already mixed into the file, so the recap has to be made
      // again without it.
      await _remove(file);
      if (_closing) return;
      emitIfOpen(
        YearInReviewState(recap: recap, failure: YearInReviewFailure.publish),
      );
    } catch (error, stackTrace) {
      // A publish keeps running after the page closes, so its failure is
      // recorded even when no page is left to show it.
      if (error is VideoPublishIdentityException) {
        addError(error, stackTrace);
      } else {
        _logFailure('publish', error, stackTrace);
      }
      if (_closing) return;
      emitIfOpen(
        YearInReviewState(
          recap: recap,
          file: file,
          soundCredits: soundCredits,
          audioSources: audioSources,
          failure: YearInReviewFailure.publish,
        ),
      );
    } finally {
      if (_closing) await _remove(file);
    }
  }

  @override
  Future<void> close() async {
    _closing = true;
    if (!_closed.isCompleted) _closed.complete();
    final file = state.file;
    try {
      await _cancelRender();
    } catch (error, stackTrace) {
      _logFailure('render cancellation', error, stackTrace);
    }
    if (file != null && state.operation != YearInReviewOperation.publishing) {
      await _remove(file);
    }
    await super.close();
  }

  Future<void> _remove(File file) async {
    try {
      if (file.existsSync()) await file.delete();
    } on FileSystemException catch (error, stackTrace) {
      _logFailure('recap file cleanup', error, stackTrace);
    }
  }

  void _logFailure(String step, Object error, StackTrace stackTrace) {
    Log.warning(
      'Year in review $step failed for ${pubkeyForLogs(owner)}',
      name: 'YearInReviewCubit',
      category: LogCategory.video,
      // Errors from rendering or signing can contain local file paths and
      // transport URLs. Only the recap's own constant-message failures keep
      // their text; any other error records its type.
      error: switch (error) {
        YearInReviewLoadException() ||
        YearInReviewRenderException() ||
        YearInReviewSoundTakenDownException() ||
        YearInReviewPublishException() => error.toString(),
        _ => error.runtimeType,
      },
      stackTrace: stackTrace,
    );
  }
}
