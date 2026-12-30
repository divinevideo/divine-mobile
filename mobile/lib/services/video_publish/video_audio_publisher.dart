// ABOUTME: Resolves the sound a video publishes with and mints its Kind 1063 audio events
// ABOUTME: Covers reuse consent, imported and provider sounds, and extracted original audio

import 'dart:io';

import 'package:blossom_upload_service/blossom_upload_service.dart';
import 'package:collection/collection.dart';
import 'package:creator_sync/creator_sync.dart';
import 'package:models/models.dart'
    show AudioEvent, NostrHexUtils, UserProfile, audioEventKind;
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/event.dart';
import 'package:openvine/constants/app_constants.dart';
import 'package:openvine/constants/nip71_migration.dart';
import 'package:openvine/exceptions/video_exceptions.dart';
import 'package:openvine/models/audio_share_attribution.dart';
import 'package:openvine/models/held_post_event.dart';
import 'package:openvine/services/audio_extraction_service.dart';
import 'package:openvine/services/auth_service.dart' hide UserProfile;
import 'package:openvine/services/local_audio_event_publisher.dart';
import 'package:openvine/services/saved_sounds_service.dart';
import 'package:openvine/services/sound_silence_trimmer.dart';
import 'package:openvine/services/upload_manager.dart';
import 'package:openvine/services/video_publish/scheduled_event_restamper.dart';
import 'package:openvine/services/video_publish/signed_event_relay_publisher.dart';
import 'package:openvine/services/video_publish/video_event_tags.dart';
import 'package:profile_repository/profile_repository.dart';
import 'package:unified_logger/unified_logger.dart';

/// Checks whether a selected sound may be reused in a newly published video.
///
/// The callback is injected by the app provider so this service remains
/// independent of Riverpod and can fail closed in tests and other wiring.
typedef AudioReuseConsentChecker = Future<bool> Function(AudioEvent sound);

/// How the audio step of a video publish ended.
sealed class VideoAudioResolution {
  const VideoAudioResolution();
}

/// The video must not publish: a required audio reference could not be
/// produced or verified. The reason has already been logged.
final class VideoAudioBlocked extends VideoAudioResolution {
  const VideoAudioBlocked();
}

/// The audio step succeeded, possibly degraded.
final class VideoAudioResolved extends VideoAudioResolution {
  const VideoAudioResolved({
    required this.tags,
    required this.reuseDegraded,
    this.heldSound,
  });

  /// Tags to append to the video event, in order: the selected-audio `e`
  /// reference, or the `allow_audio_reuse` marker with its `e` reference.
  final List<List<String>> tags;

  /// Set when the creator asked for reusable audio and it could not be
  /// produced. Two consequences: the signed event must not enter the retry
  /// cache (its tags are missing markers a retry would rebuild), and the
  /// caller is told so it can say so rather than reporting a clean success.
  final bool reuseDegraded;

  /// The sound [tags] refer to, when it was signed for a scheduled video and
  /// so is not public yet.
  final HeldPostEvent? heldSound;
}

/// How publishing an imported or extracted sound as a Kind 1063 ended.
sealed class _SoundOutcome {
  const _SoundOutcome();
}

final class _SoundPublished extends _SoundOutcome {
  const _SoundPublished(this.eventId) : held = null;

  /// Signed for a scheduled video, and not sent yet.
  _SoundPublished.held(HeldPostEvent this.held) : eventId = held.event.id;

  final String eventId;
  final HeldPostEvent? held;
}

/// The sound has nothing to hear, so it was deliberately not published.
final class _SoundSilent extends _SoundOutcome {
  const _SoundSilent();
}

/// A step failed or the operation went stale; nothing was published.
final class _SoundFailed extends _SoundOutcome {
  const _SoundFailed();
}

/// Publishes the Kind 1063 audio events that accompany a video publish and
/// resolves which sound reference the video event carries.
///
/// Three sources of sound exist, and each mints a different event:
/// * an imported local file, uploaded and credited with the creator's own
///   attribution;
/// * an external-provider catalog sound, bridged into a Kind 1063 that
///   carries the provider's credit and license;
/// * the video's own rendered audio, extracted and published as the
///   creator's reusable original sound.
///
/// Every sound this publisher uploads goes through [SoundSilenceTrimmer]
/// first: one with nothing to hear is not published, and that is not a
/// failure.
///
/// [resolveForPublish] applies the consent rules and picks the path. It is the
/// only place reuse consent is checked, so the methods that mint each Kind
/// 1063 stay private: no caller can publish a sound without passing through
/// that check first.
class VideoAudioPublisher {
  VideoAudioPublisher({
    required NostrClient nostrClient,
    required SignedEventRelayPublisher relayPublisher,
    AuthService? authService,
    BlossomUploadService? blossomUploadService,
    ProfileRepository? profileRepository,
    AudioExtractionService? audioExtractionService,
    SavedSoundsService? savedSoundsService,
    SoundSyncRepository? Function()? soundSyncRepositoryGetter,
    AudioReuseConsentChecker? audioReuseConsentChecker,
    SoundSilenceTrimmer? soundSilenceTrimmer,
  }) : _nostrClient = nostrClient,
       _relayPublisher = relayPublisher,
       _authService = authService,
       _blossomUploadService = blossomUploadService,
       _profileRepository = profileRepository,
       _audioExtractionService = audioExtractionService,
       _savedSoundsService = savedSoundsService,
       _soundSyncRepositoryGetter = soundSyncRepositoryGetter,
       _audioReuseConsentChecker = audioReuseConsentChecker,
       _soundSilenceTrimmer = soundSilenceTrimmer ?? SoundSilenceTrimmer(),
       _localAudioPublisher = LocalAudioEventPublisher(
         relayPublisher: relayPublisher,
         authService: authService,
         blossomUploadService: blossomUploadService,
         soundSilenceTrimmer: soundSilenceTrimmer,
       );

  static const String _logName = 'VideoAudioPublisher';

  final NostrClient _nostrClient;
  final SignedEventRelayPublisher _relayPublisher;
  final AuthService? _authService;
  final BlossomUploadService? _blossomUploadService;
  final ProfileRepository? _profileRepository;
  final AudioExtractionService? _audioExtractionService;
  final SavedSoundsService? _savedSoundsService;

  /// Mints the Kind 1063 for an imported file; shared with `AddSoundCubit`,
  /// which calls it without a source-video coordinate.
  final LocalAudioEventPublisher _localAudioPublisher;

  /// Reads the current cross-device sync repository at call time, or null
  /// until the vault key resolves. A getter rather than a captured value:
  /// the owning publisher lives behind a `keepAlive` Riverpod provider, and
  /// watching `soundSyncAvailabilityProvider` there would rebuild the
  /// provider — discarding its in-flight publish coalescer (#6018) — every
  /// time the vault key resolves, which lands strictly later than the auth
  /// transitions that provider already rebuilds on. Best-effort: a mirror
  /// failure never affects video publishing, and the next Sounds-tab
  /// reconcile pass on this device picks up anything that did not mirror.
  final SoundSyncRepository? Function()? _soundSyncRepositoryGetter;
  final AudioReuseConsentChecker? _audioReuseConsentChecker;
  final SoundSilenceTrimmer _soundSilenceTrimmer;

  /// Resolves the audio reference for the video with [videoDTag], publishing
  /// whichever Kind 1063 event the selection requires first.
  ///
  /// With [videoIsSigned] it only checks that the sound may still be shared.
  /// The video keeps the sound it was signed with, and publishing that again
  /// would leave a second copy (#9303). For the same reason a video signed
  /// afresh in place of [keepSoundOf] points to the sound of that one, unless
  /// the choice to let others reuse it changed: the sound states that itself.
  /// Any other video signed afresh points to the sound that an earlier attempt
  /// at it already published with the same credit, if there is one.
  ///
  /// With [scheduledCreatedAt], the time a scheduled video is signed for, the
  /// sound is signed for that time too and handed back as
  /// [VideoAudioResolved.heldSound] instead of being sent (#12432).
  ///
  /// Returns [VideoAudioBlocked] when the publish must stop, and
  /// [VideoAudioResolved] with the tags to append otherwise.
  ///
  /// Throws:
  ///
  /// * [AudioReuseNotPermittedException] when [selectedAudio]'s own event
  ///   forbids reuse ([AudioEvent.hasExplicitReuseConsent] without
  ///   [AudioEvent.allowsReuse]). That evidence needs no relay, so it is a
  ///   refusal rather than a transport failure and is raised instead of
  ///   folded into [VideoAudioBlocked].
  /// * [AccountRestrictedPublishException] when the authoritative relay
  ///   reports the account suspended or banned while an imported or
  ///   provider sound's Kind 1063 is published.
  /// * [ScheduledSignatureTimestampException] when the signer does not keep
  ///   [scheduledCreatedAt] for an imported or provider sound.
  Future<VideoAudioResolution> resolveForPublish({
    required PendingUpload upload,
    required String videoDTag,
    required bool allowAudioReuse,
    bool videoIsSigned = false,
    Event? keepSoundOf,
    AudioEvent? selectedAudio,
    AudioShareAttribution? audioShareAttribution,
    String? selectedAudioEventId,
    String? selectedAudioRelay,
    int? scheduledCreatedAt,
  }) async {
    HeldPostEvent? heldSound;
    var selectedAudioReferenceId = selectedAudioEventId;
    var selectedAudioReferenceRelay = selectedAudioRelay;
    var renderedAudioAttribution = audioShareAttribution;

    if (selectedAudio != null && !await canReuseSelectedAudio(selectedAudio)) {
      // Only the sound's own event carries evidence strong enough to tell
      // the user the sound is the blocker: `hasExplicitReuseConsent` is read
      // off the event already in hand, with no relay in the way. The legacy
      // resolver's `false` is fail-closed rather than a verdict — it also
      // covers an unreachable Funnelcake, a source video neither it nor a
      // relay returned, and one the viewer's own block/content filters
      // dropped — so it stays an ordinary publish failure the user can retry.
      if (selectedAudio.hasExplicitReuseConsent && !selectedAudio.allowsReuse) {
        Log.warning(
          'Selected audio explicitly forbids reuse; blocking video publish',
          name: _logName,
          category: LogCategory.video,
        );
        throw AudioReuseNotPermittedException(
          selectedAudio.attributionEventId ?? selectedAudio.id,
        );
      }
      Log.warning(
        'Could not verify selected audio reuse consent; blocking video '
        'publish',
        name: _logName,
        category: LogCategory.video,
      );
      return const VideoAudioBlocked();
    }

    if (videoIsSigned) {
      return const VideoAudioResolved(tags: [], reuseDegraded: false);
    }

    if (selectedAudio?.isLocalImport == true &&
        allowAudioReuse &&
        audioShareAttribution?.isValid != true) {
      Log.error(
        'Reusable imported audio requires valid public attribution',
        name: _logName,
        category: LogCategory.video,
      );
      return const VideoAudioBlocked();
    }

    final allowAudioReuseTag = audioReuseTag(allowed: allowAudioReuse);
    if (keepSoundOf != null &&
        keepSoundOf.tags.any(
          (tag) => const ListEquality<String>().equals(tag, allowAudioReuseTag),
        )) {
      final soundTag = _soundTagOf(keepSoundOf);
      if (soundTag != null) {
        Log.info(
          'Keeping the sound published with video ${keepSoundOf.id}: '
          '${soundTag[1]}',
          name: _logName,
          category: LogCategory.video,
        );
        return VideoAudioResolved(
          tags: [allowAudioReuseTag, soundTag],
          reuseDegraded: false,
        );
      }
    }

    if (selectedAudio?.isLocalImport == true) {
      if (!allowAudioReuse) {
        selectedAudioReferenceId = null;
        selectedAudioReferenceRelay = null;
      } else {
        final userPubkey = _authService?.currentPublicKeyHex;
        final relayHint = _relayHint();
        if (userPubkey == null) {
          Log.error(
            'Cannot publish imported audio without an authenticated pubkey',
            name: _logName,
            category: LogCategory.video,
          );
          return const VideoAudioBlocked();
        }

        final earlier = _soundOfEarlierAttempt(
          videoDTag: videoDTag,
          pubkey: userPubkey,
          attribution: audioShareAttribution,
        );
        switch (earlier ??
            await _publishImportedAudioEvent(
              audio: selectedAudio!,
              attribution: audioShareAttribution!,
              allowAudioReuse: true,
              videoDTag: videoDTag,
              pubkey: userPubkey,
              relayHint: relayHint,
              scheduledCreatedAt: scheduledCreatedAt,
            )) {
          case _SoundPublished(:final eventId, :final held):
            heldSound = held;
            selectedAudioReferenceId = eventId;
            selectedAudioReferenceRelay = relayHint;
          case _SoundSilent():
            // Nothing of the import can be heard, so there is no sound to
            // credit. The video still publishes, and the rendered-audio step
            // below shares whatever the video does play, credited to the
            // creator: the import's credit describes a file nobody hears.
            Log.info(
              'Imported audio is silent; publishing the video without it',
              name: _logName,
              category: LogCategory.video,
            );
            selectedAudioReferenceId = null;
            selectedAudioReferenceRelay = null;
            renderedAudioAttribution = null;
          case _SoundFailed():
            Log.error(
              'Imported audio publishing failed; blocking video publish',
              name: _logName,
              category: LogCategory.video,
            );
            return const VideoAudioBlocked();
        }
      }
    } else if (selectedAudio?.isExternalProviderSound == true) {
      final userPubkey = _authService?.currentPublicKeyHex;
      if (userPubkey == null) {
        Log.error(
          'Cannot publish provider audio credit without an authenticated '
          'pubkey',
          name: _logName,
          category: LogCategory.video,
        );
        return const VideoAudioBlocked();
      }
      // Fixed, because the first connected relay can change between attempts.
      final relayHint = _relayPublisher.trustedRelayUrl;
      final bridge = await _publishProviderAudioBridge(
        upload: upload,
        audio: selectedAudio!,
        allowAudioReuse: allowAudioReuse,
        videoDTag: videoDTag,
        pubkey: userPubkey,
        relayHint: relayHint,
        scheduledCreatedAt: scheduledCreatedAt,
      );
      heldSound = bridge?.held;
      selectedAudioReferenceId = bridge?.eventId;
      selectedAudioReferenceRelay = relayHint;
      if (selectedAudioReferenceId == null) {
        // Only a creator who asked for reusable audio/credit loses the
        // publish over a missing bridge; otherwise the video ships without
        // the provider reference rather than stranding the user on a
        // generic failure they cannot clear.
        if (allowAudioReuse) {
          Log.error(
            'Provider credit publishing failed; blocking video publish',
            name: _logName,
            category: LogCategory.video,
          );
          return const VideoAudioBlocked();
        }
        Log.warning(
          'Provider credit publishing failed; publishing without the '
          'provider audio reference',
          name: _logName,
          category: LogCategory.video,
        );
        selectedAudioReferenceRelay = null;
      }
    }

    // This is the creator's own preference for the video's rendered audio.
    // It is independent of whether extraction produces a separate Kind 1063:
    // Funnelcake uses it to decide ordinary-video reuse, and edits already
    // preserve this symmetric true/false form.
    final tags = <List<String>>[allowAudioReuseTag];

    // Reference an existing Kind 1063 audio event (e.g., when recording with
    // a selected sound from another video).
    final hasSelectedAudioEventId =
        selectedAudioReferenceId != null && selectedAudioReferenceId.isNotEmpty;
    // A reused *original sound* carries the source video's event id behind a
    // `video_` prefix (and, from the editor timeline, a `-<timestamp>`
    // uniqueness suffix). Fall back to [AudioEvent.attributionEventId] to
    // recover the real event id so the reference survives instead of being
    // dropped and the audio mislabelled as the reusing user's own sound.
    final reusableSelectedAudioEventId =
        NostrHexUtils.isValidEventId(selectedAudioReferenceId)
        ? selectedAudioReferenceId
        : selectedAudio?.attributionEventId;
    if (hasSelectedAudioEventId && reusableSelectedAudioEventId == null) {
      Log.warning(
        'Skipping selected audio reference because it is not a Nostr event '
        'id: $selectedAudioReferenceId',
        name: _logName,
        category: LogCategory.video,
      );
    }

    if (reusableSelectedAudioEventId != null) {
      final audioRelay =
          selectedAudioReferenceRelay ?? AppConstants.defaultRelayUrl;
      tags.add(['e', reusableSelectedAudioEventId, audioRelay, 'audio']);
      Log.info(
        'Added selected audio reference e tag: $reusableSelectedAudioEventId',
        name: _logName,
        category: LogCategory.video,
      );
    }

    // Audio reuse: extract audio, upload, publish Kind 1063 event, then add
    // an e tag linking video to audio event.
    //
    // Skip when the selected audio was actually referenced above. Bundled
    // sounds yield no Nostr reference, so opting into reuse should publish the
    // rendered video audio as the user's reusable Kind 1063. External-provider
    // catalog sounds are also not referenceable, but they carry their own
    // provider/license metadata and must not be republished as the user's
    // reusable sound.
    var reuseDegraded = false;
    if (allowAudioReuse &&
        reusableSelectedAudioEventId == null &&
        selectedAudio?.isExternalProviderSound != true &&
        upload.localVideoPath.isNotEmpty) {
      Log.info(
        'Audio reuse enabled - starting audio publishing flow',
        name: _logName,
        category: LogCategory.video,
      );

      final userPubkey = _authService?.currentPublicKeyHex;
      if (userPubkey != null) {
        final relayHint = _relayHint();

        // Publish audio event first (we need its ID for the video event)
        final extracted =
            _soundOfEarlierAttempt(
              videoDTag: videoDTag,
              pubkey: userPubkey,
              attribution: renderedAudioAttribution,
            ) ??
            await _publishExtractedAudioEvent(
              videoPath: upload.localVideoPath,
              videoDTag: videoDTag,
              pubkey: userPubkey,
              relayHint: relayHint,
              videoTitle: upload.title,
              attribution: renderedAudioAttribution,
              scheduledCreatedAt: scheduledCreatedAt,
            );

        switch (extracted) {
          case _SoundPublished(eventId: final audioEventId, :final held):
            heldSound = held;
            // Format: ["e", <audio-event-id>, <relay-hint>, "audio"]
            tags.add(['e', audioEventId, relayHint, 'audio']);
            Log.info(
              'Added audio reference e tag: $audioEventId',
              name: _logName,
              category: LogCategory.video,
            );
          case _SoundSilent():
            // Not a degrade: the video plays nothing to share, so there is no
            // sound for a retry to recover, and the creator lost nothing.
            Log.info(
              'Video audio is silent; publishing without a reusable sound',
              name: _logName,
              category: LogCategory.video,
            );
          case _SoundFailed():
            // A transient extraction/upload failure degrades to a video-only
            // publish rather than discarding an already-uploaded video over a
            // glitch. The tag is not cosmetic — `allow_audio_reuse` is the
            // standalone consent marker that `_canReuseSound` reads to offer
            // in-app remixing off the video's own audio, with no Kind 1063
            // involved — so the creator loses a feature they asked for, which
            // is why this is reported rather than swallowed.
            //
            // Deliberately NOT the provider-credit bridge's rule: that block
            // blocks when `allowAudioReuse` is true and degrades only when it
            // is false, and this block is unreachable unless it is true. The
            // two are disjoint. Rendered-audio extraction is treated
            // differently on purpose — the audio it would publish is the
            // video's own, so a retry can always reconstruct it, whereas a
            // provider credit cannot be reconstructed after the fact.
            reuseDegraded = true;
            Log.warning(
              'Reusable audio failed to publish; publishing the video without '
              'it',
              name: _logName,
              category: LogCategory.video,
            );
        }
      } else {
        reuseDegraded = true;
        Log.warning(
          'No user pubkey available for requested reusable audio; '
          'publishing the video without it',
          name: _logName,
          category: LogCategory.video,
        );
      }
    }

    return VideoAudioResolved(
      tags: tags,
      reuseDegraded: reuseDegraded,
      heldSound: heldSound,
    );
  }

  /// Whether [attribution] credits the sound that [signedVideo] shares
  /// differently than its Kind 1063 does, so that the sound needs publishing
  /// again.
  ///
  /// The published sound is read from My Sounds, which keeps each one this
  /// publisher uploads. False for a sound that is not there: a catalogue
  /// sound, another creator's, or one the creator removed.
  bool isSoundCreditChanged({
    required Event? signedVideo,
    required AudioShareAttribution? attribution,
  }) {
    if (signedVideo == null || attribution == null) return false;
    final soundId = _soundTagOf(signedVideo)?[1];
    if (soundId == null) return false;
    final shared = _savedSoundsService?.loadSounds().firstWhereOrNull(
      (sound) => sound.id == soundId,
    );
    if (shared == null) {
      Log.info(
        'Not comparing the credit of sound $soundId: it is not in My Sounds',
        name: _logName,
        category: LogCategory.video,
      );
      return false;
    }
    // Nobody can edit the pubkey, so another one means [attribution] is about
    // another sound: an import too quiet to hear, for which the video's own
    // sound was published.
    return shared.sourceVideoReference ==
            _sourceVideoReference(signedVideo.pubkey, signedVideo.dTagValue) &&
        shared.creatorPubkey == attribution.creatorPubkey &&
        !_isCreditedAs(shared, attribution);
  }

  /// The recorded or imported sound that an earlier attempt at the video with
  /// [videoDTag] published with the credit of [attribution], or null.
  ///
  /// My Sounds holds the only trace of it when that attempt signed no video,
  /// or when the last video signed does not share its sound. Sounds the creator
  /// saved from others, or from the published video, don't count.
  _SoundPublished? _soundOfEarlierAttempt({
    required String videoDTag,
    required String pubkey,
    required AudioShareAttribution? attribution,
  }) {
    final reference = _sourceVideoReference(pubkey, videoDTag);
    final shared = _savedSoundsService?.loadSounds().firstWhereOrNull(
      (sound) =>
          sound.sourceVideoReference == reference &&
          sound.pubkey == pubkey &&
          !sound.isOriginalSound &&
          (attribution == null || _isCreditedAs(sound, attribution)),
    );
    if (shared == null) return null;
    Log.info(
      'Sharing the sound an earlier attempt published: ${shared.id}',
      name: _logName,
      category: LogCategory.video,
    );
    return _SoundPublished(shared.id);
  }

  /// Whether [shared] was published with the credit of [attribution].
  static bool _isCreditedAs(
    AudioEvent shared,
    AudioShareAttribution attribution,
  ) {
    // A blank title or name leaves the choice to the publisher. So does the
    // default title, which Post details fills in by itself.
    bool isSame(String credit, String? published) =>
        credit.trim().isEmpty || credit.trim() == published?.trim();
    return (attribution.title.trim() == AudioEvent.originalSoundTitle ||
            isSame(attribution.title, shared.title)) &&
        isSame(attribution.creatorName, shared.creatorName) &&
        (attribution.sourceUrl?.trim() ?? '') == (shared.source ?? '').trim() &&
        const ListEquality<String>().equals(
          attribution.publicTags,
          normalizePublicAudioTags(shared.publicTags),
        );
  }

  /// Verifies that a selected sound is permitted to be reused.
  ///
  /// Bundled and local sounds do not represent another creator's Nostr
  /// event. A creator may also reuse their own sound. Every other sound with a
  /// source video must pass the fresh server policy check, including ordinary
  /// sounds with a signed grant. [resolveForPublish] asks on every call, so a
  /// later creator suppression also stops the retry of a signed video. A
  /// standalone sound has no video to suppress, so its signed terms decide.
  ///
  /// This answer is fail-closed, not a verdict: it is `false` for a refusal,
  /// for missing evidence, and for a lookup that never completed. Only
  /// [AudioEvent.hasExplicitReuseConsent] separates a real refusal out, and
  /// [resolveForPublish] handles that case before reaching here.
  Future<bool> canReuseSelectedAudio(AudioEvent sound) async {
    if (sound.isBundled ||
        sound.isLocalImport ||
        sound.isExternalProviderSound) {
      return true;
    }

    final currentPubkey = _authService?.currentPublicKeyHex;
    if (currentPubkey != null && currentPubkey == sound.pubkey) {
      return true;
    }

    final checker = _audioReuseConsentChecker;
    if (checker == null) return false;

    try {
      return await checker(sound);
    } catch (error) {
      Log.warning(
        'Unable to verify selected audio reuse consent; blocking reuse: '
        '$error',
        name: _logName,
        category: LogCategory.video,
      );
      return false;
    }
  }

  /// Uploads an imported local sound to Blossom and publishes it as a Kind
  /// 1063 credited with [attribution].
  ///
  /// Returns [_SoundSilent] when the file has nothing to hear and
  /// [_SoundFailed] when a step fails. With [scheduledCreatedAt] the sound is
  /// signed for that time and held instead of being sent.
  ///
  /// Throws [AccountRestrictedPublishException] when the authoritative relay
  /// reports the account suspended or banned.
  Future<_SoundOutcome> _publishImportedAudioEvent({
    required AudioEvent audio,
    required AudioShareAttribution attribution,
    required bool allowAudioReuse,
    required String videoDTag,
    required String pubkey,
    required String relayHint,
    required int? scheduledCreatedAt,
  }) async {
    final result = await _localAudioPublisher.publish(
      audio: audio,
      attribution: attribution,
      allowAudioReuse: allowAudioReuse,
      sourceVideoReference: _sourceVideoReference(pubkey, videoDTag),
      sourceVideoRelay: relayHint,
      scheduledCreatedAt: scheduledCreatedAt,
    );
    final LocalAudioPublished published;
    switch (result) {
      case LocalAudioPublished():
        published = result;
      case LocalAudioPublishFailed(:final failure):
        return switch (failure) {
          LocalAudioPublishFailure.silent => const _SoundSilent(),
          LocalAudioPublishFailure.invalidAttribution ||
          LocalAudioPublishFailure.fileUnavailable ||
          LocalAudioPublishFailure.notAuthenticated ||
          LocalAudioPublishFailure.uploadFailed ||
          LocalAudioPublishFailure.signingFailed ||
          LocalAudioPublishFailure.relayRejected => const _SoundFailed(),
        };
    }
    final sound = published.event;
    if (scheduledCreatedAt != null) {
      return _SoundPublished.held(HeldPostEvent(sound, savesToMySounds: true));
    }
    await savePublishedSound(sound);
    return _SoundPublished(sound.id);
  }

  /// Publishes a Kind 1063 that credits an external-provider catalog sound
  /// with the provider's own creator, source, and license metadata.
  ///
  /// It is stamped with when [upload] began, so another attempt at the same
  /// post signs the same event, and the relays keep one. That needs the same
  /// [relayHint] on every attempt. With [scheduledCreatedAt] it is stamped with
  /// that time instead, and held rather than sent.
  ///
  /// Returns the event, or `null` when the sound lacks durable public credit
  /// or a step fails.
  ///
  /// Throws [AccountRestrictedPublishException] when the authoritative relay
  /// reports the account suspended or banned.
  Future<_SoundPublished?> _publishProviderAudioBridge({
    required PendingUpload upload,
    required AudioEvent audio,
    required bool allowAudioReuse,
    required String videoDTag,
    required String pubkey,
    required String relayHint,
    required int? scheduledCreatedAt,
  }) async {
    final external = audio.externalSource;
    final url = audio.url;
    if (external == null ||
        url == null ||
        url.isEmpty ||
        external.sourceUrl?.trim().isEmpty != false) {
      Log.error(
        'Provider audio is missing durable public credit',
        name: _logName,
        category: LogCategory.video,
      );
      return null;
    }

    // `creator` is nullable all the way down from the sound-proxy schema, so a
    // thin catalog row credits the provider rather than losing the publish.
    final creatorName = external.creatorName?.trim().isNotEmpty ?? false
        ? external.creatorName!.trim()
        : external.providerName;

    final title = audio.title?.trim().isNotEmpty ?? false
        ? audio.title!.trim()
        : '${external.providerName} sound';
    final bridge = AudioEvent(
      id: '',
      pubkey: pubkey,
      createdAt:
          scheduledCreatedAt ??
          upload.createdAt.millisecondsSinceEpoch ~/
              Duration.millisecondsPerSecond,
      url: url,
      mimeType: audio.mimeType,
      duration: audio.duration,
      title: title,
      source: external.sourceUrl!.trim(),
      sourceVideoReference: _sourceVideoReference(pubkey, videoDTag),
      sourceVideoRelay: relayHint,
      creatorName: creatorName,
      creatorUrl: external.creatorUrl,
      licenseName: external.license.name,
      licenseUrl: external.license.url,
      publicTags: external.catalogTags,
      proxyId: external.providerSoundId,
      proxyProtocol: external.provider,
      allowsReuse: allowAudioReuse && external.license.allowsDerivatives,
    );

    final authService = _authService;
    if (authService == null || !authService.isAuthenticated) return null;
    final event = await authService.createAndSignEvent(
      kind: audioEventKind,
      content: audioEventCreditContent(
        title: title,
        creatorName: creatorName,
        sourceUrl: external.sourceUrl,
        licenseName: external.license.name,
      ),
      tags: bridge.toTags(),
      createdAt: bridge.createdAt,
    );
    if (event == null) return null;
    if (scheduledCreatedAt != null) {
      requireScheduledTimestamp(event, scheduledCreatedAt);
      return _SoundPublished.held(HeldPostEvent(event));
    }
    if (await _relayPublisher.publishViaWebSocket(event) !=
        EventPublishOutcome.published) {
      return null;
    }
    return _SoundPublished(event.id);
  }

  /// Publishes an explicitly approved owner's original video sound.
  ///
  /// Returns the published event id, or `null` when nothing was published:
  /// a step failed, the operation went stale, or the video has nothing to
  /// hear.
  Future<String?> publishOriginalSound({
    required String videoPath,
    required String videoDTag,
    required String videoTitle,
    required String ownerPubkey,
    int videoKind = 34236,
    bool Function()? isOperationCurrent,
  }) async {
    if (isOperationCurrent?.call() == false ||
        _authService?.currentPublicKeyHex != ownerPubkey) {
      return null;
    }
    final outcome = await _publishExtractedAudioEvent(
      videoPath: videoPath,
      videoDTag: videoDTag,
      videoTitle: videoTitle,
      pubkey: ownerPubkey,
      relayHint: _relayHint(),
      sourceVideoKind: videoKind,
      enforceOwner: true,
      isOperationCurrent: isOperationCurrent,
    );
    return switch (outcome) {
      _SoundPublished(:final eventId) => eventId,
      _SoundSilent() || _SoundFailed() => null,
    };
  }

  /// Extracts the audio of the video at [videoPath], cuts its silent edges,
  /// uploads it to Blossom, and publishes it as the creator's Kind 1063
  /// original sound.
  ///
  /// Returns [_SoundSilent] when the video has nothing to hear, and
  /// [_SoundFailed] when a step fails or, with [enforceOwner], the operation
  /// goes stale. The audio title uses [attribution] or [videoTitle] when
  /// provided, falling back to "Original sound - @username". With
  /// [scheduledCreatedAt] the sound is signed for that time and held instead
  /// of being sent.
  Future<_SoundOutcome> _publishExtractedAudioEvent({
    required String videoPath,
    required String videoDTag,
    required String pubkey,
    required String relayHint,
    String? videoTitle,
    AudioShareAttribution? attribution,
    int? sourceVideoKind,
    bool enforceOwner = false,
    bool Function()? isOperationCurrent,
    int? scheduledCreatedAt,
  }) async {
    Log.info(
      'Starting audio extraction and publishing flow',
      name: _logName,
      category: LogCategory.video,
    );

    final blossomService = _blossomUploadService;
    if (blossomService == null) {
      Log.warning(
        'BlossomUploadService not available - skipping audio publishing',
        name: _logName,
        category: LogCategory.video,
      );
      return const _SoundFailed();
    }

    final audioExtractionService =
        _audioExtractionService ?? AudioExtractionService();

    AudioExtractionResult? extractionResult;
    AudibleSound? sound;
    try {
      Log.info(
        'Step 1: Extracting audio from video: $videoPath',
        name: _logName,
        category: LogCategory.video,
      );

      extractionResult = await audioExtractionService.extractAudio(
        videoPath: videoPath,
      );

      Log.info(
        'Audio extraction successful: ${extractionResult.audioFilePath}',
        name: _logName,
        category: LogCategory.video,
      );
      Log.debug(
        'Audio details: duration=${extractionResult.duration}s, '
        'size=${extractionResult.fileSize}B, '
        'mimeType=${extractionResult.mimeType}',
        name: _logName,
        category: LogCategory.video,
      );

      switch (await _soundSilenceTrimmer.trim(
        path: extractionResult.audioFilePath,
        mimeType: extractionResult.mimeType,
      )) {
        case SilentSound():
          Log.info(
            'Extracted audio has nothing to hear; not publishing it',
            name: _logName,
            category: LogCategory.video,
          );
          return const _SoundSilent();
        case final AudibleSound audible:
          sound = audible;
      }

      // A cut copy is a new file: its hash, size and length are its own,
      // and the sound starts at the cut, not where the video's audio does.
      var sha256Hash = extractionResult.sha256Hash;
      var fileSize = extractionResult.fileSize;
      var duration = extractionResult.duration;
      if (sound.trimmedDuration case final trimmed?) {
        final hash = await HashUtil.sha256File(File(sound.path));
        sha256Hash = hash.hash;
        fileSize = hash.size;
        duration = trimmed.inMicroseconds / Duration.microsecondsPerSecond;
      }

      Log.info(
        'Step 2: Uploading audio to Blossom',
        name: _logName,
        category: LogCategory.video,
      );

      final audioFile = File(sound.path);
      if (enforceOwner &&
          (isOperationCurrent?.call() == false ||
              _authService?.currentPublicKeyHex != pubkey)) {
        return const _SoundFailed();
      }
      final uploadResult = await blossomService.uploadAudio(
        audioFile: audioFile,
        mimeType: sound.mimeType,
      );

      if (!uploadResult.success) {
        Log.error(
          'Audio upload failed: ${uploadResult.errorMessage}',
          name: _logName,
          category: LogCategory.video,
        );
        return const _SoundFailed();
      }

      final audioUrl = uploadResult.fallbackUrl ?? uploadResult.url;
      if (audioUrl == null) {
        Log.error(
          'Audio upload succeeded but no URL returned',
          name: _logName,
          category: LogCategory.video,
        );
        return const _SoundFailed();
      }

      Log.info(
        'Audio upload successful: $audioUrl',
        name: _logName,
        category: LogCategory.video,
      );

      // Step 3: Create public title and creator credit.
      var creatorName = UserProfile.defaultDisplayNameFor(pubkey);
      if (_profileRepository != null) {
        try {
          final profile = await _profileRepository.fetchFreshProfile(
            pubkey: pubkey,
          );
          if (profile != null) creatorName = profile.bestDisplayName;
        } catch (e) {
          Log.warning(
            'Failed to fetch profile for audio credit: $e',
            name: _logName,
            category: LogCategory.video,
          );
        }
      }
      final audioTitle = attribution?.title.trim().isNotEmpty ?? false
          ? attribution!.title.trim()
          : (videoTitle?.trim().isNotEmpty ?? false)
          ? videoTitle!.trim()
          : 'Original sound - @$creatorName';
      final creditedCreator =
          attribution?.creatorName.trim().isNotEmpty ?? false
          ? attribution!.creatorName.trim()
          : creatorName;

      Log.info(
        'Step 3: Creating Kind 1063 audio event',
        name: _logName,
        category: LogCategory.video,
      );

      final audioEvent = AudioEvent(
        id: '', // Will be set by signing
        pubkey: pubkey,
        createdAt: DateTime.now().millisecondsSinceEpoch ~/ 1000,
        url: audioUrl,
        mimeType: sound.mimeType,
        sha256: sha256Hash,
        fileSize: fileSize,
        duration: duration,
        title: audioTitle,
        source: attribution?.sourceUrl,
        sourceVideoReference: sourceVideoKind == null
            ? _sourceVideoReference(pubkey, videoDTag)
            : '$sourceVideoKind:$pubkey:$videoDTag',
        sourceVideoRelay: relayHint,
        creatorName: creditedCreator,
        creatorPubkey: attribution?.creatorPubkey ?? pubkey,
        creatorUrl: attribution?.creatorUrl,
        licenseName: attribution?.licenseName,
        licenseUrl: attribution?.licenseUrl,
        publicTags: attribution?.publicTags ?? const [],
      );

      final authService = _authService;
      if (authService == null || !authService.isAuthenticated) {
        Log.error(
          'Auth service not available or not authenticated',
          name: _logName,
          category: LogCategory.video,
        );
        return const _SoundFailed();
      }

      if (enforceOwner &&
          (isOperationCurrent?.call() == false ||
              authService.currentPublicKeyHex != pubkey)) {
        return const _SoundFailed();
      }
      final signedAudioEvent = await authService.createAndSignEvent(
        kind: audioEventKind,
        content: audioEventCreditContent(
          title: audioTitle,
          creatorName: creditedCreator,
          sourceUrl: attribution?.sourceUrl,
          licenseName: attribution?.licenseName,
        ),
        tags: audioEvent.toTags(),
        createdAt: scheduledCreatedAt,
      );

      if (signedAudioEvent == null ||
          (enforceOwner &&
              (isOperationCurrent?.call() == false ||
                  signedAudioEvent.pubkey != pubkey ||
                  authService.currentPublicKeyHex != pubkey))) {
        Log.error(
          'Failed to create and sign audio event',
          name: _logName,
          category: LogCategory.video,
        );
        return const _SoundFailed();
      }

      Log.info(
        'Created audio event: ${signedAudioEvent.id}',
        name: _logName,
        category: LogCategory.video,
      );

      if (scheduledCreatedAt != null) {
        requireScheduledTimestamp(signedAudioEvent, scheduledCreatedAt);
        return _SoundPublished.held(
          HeldPostEvent(signedAudioEvent, savesToMySounds: true),
        );
      }

      Log.info(
        'Step 4: Publishing audio event to relays',
        name: _logName,
        category: LogCategory.video,
      );

      final publishResult = await _relayPublisher.publishViaWebSocket(
        signedAudioEvent,
      );

      if (publishResult != EventPublishOutcome.published) {
        Log.error(
          'Failed to publish audio event to relays',
          name: _logName,
          category: LogCategory.video,
        );
        return const _SoundFailed();
      }

      Log.info(
        'Audio event published successfully: ${signedAudioEvent.id}',
        name: _logName,
        category: LogCategory.video,
      );

      if (enforceOwner && isOperationCurrent?.call() == false) {
        return _SoundPublished(signedAudioEvent.id);
      }
      await savePublishedSound(signedAudioEvent);
      return _SoundPublished(signedAudioEvent.id);
    } on AudioExtractionException catch (e) {
      Log.warning(
        'Audio extraction failed: ${e.message}',
        name: _logName,
        category: LogCategory.video,
      );
      return const _SoundFailed();
    } catch (e, stackTrace) {
      Log.error(
        'Audio publishing failed: $e',
        name: _logName,
        category: LogCategory.video,
      );
      Log.verbose(
        'Stack trace: $stackTrace',
        name: _logName,
        category: LogCategory.video,
      );
      return const _SoundFailed();
    } finally {
      if (sound != null) await _soundSilenceTrimmer.deleteTrimmedCopy(sound);
      // Clean up temporary audio file
      if (extractionResult != null) {
        try {
          await audioExtractionService.cleanupAudioFile(
            extractionResult.audioFilePath,
          );
          Log.debug(
            'Cleaned up temporary audio file',
            name: _logName,
            category: LogCategory.video,
          );
        } catch (e) {
          Log.warning(
            'Failed to cleanup temporary audio file: $e',
            name: _logName,
            category: LogCategory.video,
          );
        }
      }
    }
  }

  /// Adds [sound], which the creator just made public, to My Sounds here and
  /// on their other devices.
  ///
  /// Best-effort: the sound is out either way, so a failure is only logged.
  Future<void> savePublishedSound(Event sound) async {
    final savedSoundsService = _savedSoundsService;
    if (savedSoundsService == null) return;
    try {
      final audio = AudioEvent.fromNostrEvent(sound);
      await savedSoundsService.saveSound(audio);
      await _mirrorSavedSound(audio);
      Log.info(
        'Saved published audio event to My Sounds: ${sound.id}',
        name: _logName,
        category: LogCategory.video,
      );
    } catch (e) {
      Log.warning(
        'Failed to save published audio event to My Sounds: $e',
        name: _logName,
        category: LogCategory.video,
      );
    }
  }

  /// Mirrors a sound just saved to "My Sounds" to the user's other devices.
  ///
  /// Best-effort, matching the [SavedSoundsService.saveSound] call before it:
  /// a sync failure must never surface as a failed video publish. Any
  /// failure — expected (relay down, vault key unavailable) or not — is
  /// logged and swallowed, same as this file's other "My Sounds" errors.
  Future<void> _mirrorSavedSound(AudioEvent audio) async {
    final repository = _soundSyncRepositoryGetter?.call();
    if (repository == null) return;
    try {
      await repository.publishLocalChange(audio.id);
    } catch (e) {
      Log.warning(
        'Failed to sync saved audio event to other devices: $e',
        name: _logName,
        category: LogCategory.video,
      );
    }
  }

  /// The first connected relay, or the default relay before any connects.
  String _relayHint() {
    final connected = _nostrClient.connectedRelays;
    return connected.isNotEmpty
        ? connected.first
        : AppConstants.defaultRelayUrl;
  }

  /// The tag that names the sound of [video], or null when it names none.
  static List<String>? _soundTagOf(Event video) => video.tags.firstWhereOrNull(
    (tag) => tag.length > 3 && tag.first == 'e' && tag[3] == 'audio',
  );

  /// The `kind:pubkey:d-tag` coordinate of the video a sound came from.
  static String _sourceVideoReference(String pubkey, String videoDTag) =>
      '${NIP71VideoKinds.getPreferredAddressableKind()}:$pubkey:$videoDTag';
}
