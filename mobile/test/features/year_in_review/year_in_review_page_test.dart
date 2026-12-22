// ABOUTME: Widget tests for the year-in-review recap view and its entry tile:
// ABOUTME: render request, confirm-before-post, gallery save, omitted clips.

import 'dart:convert';
import 'dart:io';

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/services.dart' show MethodChannel, PlatformException;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:funnelcake_api_client/funnelcake_api_client.dart'
    show AudioReusePolicy, FunnelcakeTimeoutException;
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/nostr_sdk.dart' show Event, Nip19;
import 'package:openvine/features/feature_flags/models/feature_flag.dart';
import 'package:openvine/features/feature_flags/providers/feature_flag_providers.dart';
import 'package:openvine/features/year_in_review/year_in_review_cubit.dart';
import 'package:openvine/features/year_in_review/year_in_review_page.dart';
import 'package:openvine/features/year_in_review/year_in_review_renderer.dart';
import 'package:openvine/features/year_in_review/year_in_review_repository.dart';
import 'package:openvine/features/year_in_review/year_in_review_sound_credits_repository.dart';
import 'package:openvine/features/year_in_review/year_in_review_sound_takedowns.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/environment_config.dart';
import 'package:openvine/providers/auth_providers.dart';
import 'package:openvine/providers/environment_provider.dart';
import 'package:openvine/providers/nip05_verification_provider.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/permissions_providers.dart';
import 'package:openvine/providers/service_providers.dart';
import 'package:openvine/providers/sounds_providers.dart';
import 'package:openvine/providers/upload_media_providers.dart';
import 'package:openvine/providers/user_profile_providers.dart';
import 'package:openvine/providers/video_providers.dart';
import 'package:openvine/services/auth_service.dart' hide UserProfile;
import 'package:openvine/services/gallery_save_service.dart';
import 'package:openvine/services/nip98_auth_service.dart';
import 'package:openvine/services/upload_manager.dart';
import 'package:openvine/services/video_event_publisher.dart';
import 'package:permissions_service/permissions_service.dart';
import 'package:pro_video_editor/pro_video_editor.dart' show EditorVideo;
import 'package:shared_preferences/shared_preferences.dart';
import 'package:sounds_repository/sounds_repository.dart';
import 'package:videos_repository/videos_repository.dart';

import '../../helpers/test_provider_overrides.dart' show FixedNostrSession;
import '../../helpers/test_pubkeys.dart';
import '../../helpers/year_in_review_takedowns.dart';

class _MockYearInReviewRepository extends Mock
    implements YearInReviewRepository {}

class _MockGallerySaveService extends Mock implements GallerySaveService {}

class _MockNostrClient extends Mock implements NostrClient {}

class _MockAuthService extends Mock implements AuthService {}

class _MockNip98AuthService extends Mock implements Nip98AuthService {}

class _MockVideosRepository extends Mock implements VideosRepository {}

class _MockSoundsRepository extends Mock implements SoundsRepository {}

class _MockUploadManager extends Mock implements UploadManager {}

class _MockVideoEventPublisher extends Mock implements VideoEventPublisher {}

class _MockPermissionsService extends Mock implements PermissionsService {}

const String _owner = syntheticTestPubkey;
const _verifiedClaim = 'jamie@example.com';
final AppLocalizations _l10n = lookupAppLocalizations(const Locale('en'));

/// A video eligible for the recap: the owner's, with a progressive HTTPS URL.
VideoEvent _video(int seed, {String content = '', String? audioEventId}) =>
    VideoEvent(
      id: seed.toRadixString(16).padLeft(64, '0'),
      pubkey: _owner,
      createdAt: 1767225600 + seed,
      content: content,
      timestamp: DateTime.utc(2026, 3, seed),
      videoUrl: 'https://media.example/video$seed.mp4',
      audioEventId: audioEventId,
      addressableDTag: 'video-$seed',
    );

YearInReviewRecap _recap(List<VideoEvent> videos) => YearInReviewRecap(
  lastDay: DateTime.utc(2026, 11, 30),
  posts: 12,
  uniqueViewers: null,
  comments: null,
  likes: null,
  videos: videos,
);

UserProfile _profile({String? nip05}) => UserProfile(
  pubkey: _owner,
  rawData: const {},
  createdAt: DateTime.utc(2026),
  eventId: 'f' * 64,
  displayName: 'Jamie Rivers',
  nip05: nip05,
);

/// Records what the view hands to the cubit's injected render and publish.
class _Recorder {
  _Recorder({
    this.omittedClips = 0,
    this.sounds = const {},
    this.soundTakedowns,
  });

  final YearInReviewSoundTakedowns? soundTakedowns;

  final Map<String, AudioEvent> sounds;

  final int omittedClips;
  final renders = <YearInReviewRenderRequest>[];
  final publishes = <({String title, String caption})>[];

  YearInReviewCubit cubit(
    YearInReviewRecap recap, {
    Future<YearInReviewRecap> Function()? load,
  }) {
    final repository = _MockYearInReviewRepository();
    when(
      () => repository.load(owner: _owner, year: YearInReviewCubit.year),
    ).thenAnswer((_) async => load == null ? recap : load());
    return YearInReviewCubit(
      soundTakedowns: soundTakedowns ?? noSoundTakedowns(),
      owner: _owner,
      repository: repository,
      render: (request) async {
        renders.add(request);
        if (omittedClips > 0) request.onOmittedClips?.call(omittedClips);
        // Never created on disk, so close() has nothing to delete. Every
        // requested clip is treated as retained.
        return YearInReviewRender(
          file: File(
            '${Directory.systemTemp.path}/year_in_review_page_test_recap.mp4',
          ),
          soundCredits: {
            for (final clip in request.clips)
              if (clip.includeAudio) ...clip.soundCredits,
          }.toList(),
          audioSources: {
            for (final clip in request.clips) ...clip.audioSources,
          },
        );
      },
      cancelRender: () async {},
      loadManifestSounds: () async => {_yay.id: _yay},
      soundCreditsRepository: YearInReviewSoundCreditsRepository(
        loadSound: (id) async => sounds[id],
      ),
      publish: (file, title, caption, recap, _) async {
        publishes.add((title: title, caption: caption));
        return Uri.parse('https://divine.video/video/recap');
      },
    );
  }
}

/// The manifest's `freesound_yay` entry (CC BY 4.0). A device-local custom
/// sound is never in the shipped manifest, so it is never credited.
final _yay = VineSound.fromJson(const {
  'id': 'freesound_yay',
  'title': 'YAY!',
  'assetPath': 'assets/sounds/yay.mp3',
  'durationMs': 4762,
  'artist': 'IFartInUrGeneralDirection',
  'license': 'CC BY 4.0',
  'licenseUrl': 'https://creativecommons.org/licenses/by/4.0/',
  'sourceUrl':
      'https://freesound.org/people/IFartInUrGeneralDirection/sounds/61691/',
});

Future<void> _pumpView(
  WidgetTester tester,
  YearInReviewCubit cubit, {
  UserProfile? profile,
  Nip05VerificationStatus verification = Nip05VerificationStatus.pending,
  GallerySaveService? gallerySaveService,
  PermissionsService? permissionsService,
  Locale locale = const Locale('en'),
}) async {
  // Tall enough that every ListView child is built without scrolling.
  tester.view.physicalSize = const Size(1080, 4000);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  addTearDown(cubit.close);
  // The preview's native player is unavailable here: fail its creation at
  // once instead of leaving a platform call pending for the whole test.
  const playerChannel = MethodChannel('divine_video_player');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        ..setMockMethodCallHandler(
          playerChannel,
          (_) async => throw PlatformException(code: 'unavailable'),
        );
  addTearDown(() => messenger.setMockMethodCallHandler(playerChannel, null));
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        userProfileReactiveProvider(
          _owner,
        ).overrideWith((ref) => Stream.value(profile)),
        if (profile?.nip05 case final claim?)
          nip05ClaimVerificationProvider(
            Nip05Claim(pubkey: _owner, nip05: claim),
          ).overrideWith((ref) async => verification),
        if (gallerySaveService != null)
          gallerySaveServiceProvider.overrideWithValue(gallerySaveService),
        if (permissionsService != null)
          permissionsServiceProvider.overrideWithValue(permissionsService),
      ],
      child: MaterialApp(
        locale: locale,
        theme: VineTheme.theme,
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        home: Scaffold(
          body: BlocProvider<YearInReviewCubit>.value(
            value: cubit,
            child: const YearInReviewView(),
          ),
        ),
      ),
    ),
  );
  await tester.pump();
  await tester.pump();
}

Future<void> _makeRecap(WidgetTester tester) async {
  await tester.tap(
    find.widgetWithText(DivineButton, _l10n.yearInReviewPreview),
  );
  await tester.pump();
  await tester.pump();
}

Future<void> _tapButton(WidgetTester tester, String label) async {
  await tester.tap(find.widgetWithText(DivineButton, label));
  await tester.pump();
  await tester.pump();
}

void main() {
  setUpAll(() {
    registerFallbackValue(EditorVideo.file('/fallback.mp4'));
  });

  group(YearInReviewPage, () {
    testWidgets('makes no recap when the server cannot confirm a sound', (
      tester,
    ) async {
      final soundId = 'e' * 64;
      final video = _video(1, audioEventId: soundId);
      final client = _MockNostrClient();
      when(() => client.hasKeys).thenReturn(true);
      when(() => client.publicKey).thenReturn(_owner);
      final auth = _MockAuthService();
      when(() => auth.currentPublicKeyHex).thenReturn(_owner);
      final nip98 = _MockNip98AuthService();
      when(
        () => nip98.createAuthToken(
          url: any(named: 'url'),
          method: HttpMethod.get,
          reuseCached: false,
        ),
      ).thenAnswer(
        (_) async => Nip98Token(
          token: 'Nostr synthetic',
          signedEvent: Event(_owner, 27235, const [], ''),
          createdAt: DateTime.utc(2026, 12),
          expiresAt: DateTime.utc(2100),
        ),
      );
      final videos = _MockVideosRepository();
      when(
        () => videos.getVideosForList(
          [video.id],
          includeFeedShape: false,
          apiOnly: true,
        ),
      ).thenAnswer((_) async => [video]);
      final sounds = _MockSoundsRepository();
      when(
        () => sounds.fetchSoundByIdConfirmed(soundId),
      ).thenThrow(const FunnelcakeTimeoutException());
      tester.view.physicalSize = const Size(1080, 4000);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            isFeatureEnabledProvider(
              FeatureFlag.yearInReview,
            ).overrideWithValue(true),
            nostrSessionProvider.overrideWith(
              () => FixedNostrSession(
                NostrSessionReadiness.nostrReady(
                  pubkey: _owner,
                  client: client,
                ),
              ),
            ),
            currentEnvironmentProvider.overrideWithValue(
              EnvironmentConfig.production,
            ),
            authServiceProvider.overrideWithValue(auth),
            nip98AuthServiceProvider.overrideWithValue(nip98),
            videosRepositoryProvider.overrideWithValue(videos),
            soundsRepositoryProvider.overrideWithValue(sounds),
            uploadManagerProvider.overrideWithValue(_MockUploadManager()),
            videoEventPublisherProvider.overrideWithValue(
              _MockVideoEventPublisher(),
            ),
            instrumentedHttpClientFactoryProvider.overrideWithValue(
              () => MockClient(
                (_) async => http.Response(
                  jsonEncode({
                    'period_start': '2026-01-01T00:00:00Z',
                    'period_end': '2026-12-01T00:00:00Z',
                    'posts': 12,
                    'video_ids': [video.id],
                  }),
                  200,
                ),
              ),
            ),
            userProfileReactiveProvider(
              _owner,
            ).overrideWith((ref) => Stream.value(null)),
          ],
          child: MaterialApp(
            theme: VineTheme.theme,
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const YearInReviewPage(),
          ),
        ),
      );
      await tester.pumpAndSettle();
      await _makeRecap(tester);

      expect(find.text(_l10n.commonSomethingWentWrong), findsOneWidget);
      expect(
        find.widgetWithText(DivineButton, _l10n.yearInReviewPost),
        findsNothing,
      );
      verify(() => sounds.fetchSoundByIdConfirmed(soundId)).called(1);
      verifyNever(() => sounds.fetchSoundById(any()));
    });
  });

  group(YearInReviewView, () {
    testWidgets(
      'an API-only load failure offers Retry instead of a stats-only export',
      (
        tester,
      ) async {
        var attempts = 0;
        final recorder = _Recorder();
        final cubit = recorder.cubit(
          _recap([]),
          load: () async {
            attempts++;
            if (attempts == 1) throw const VideoApiReadUnavailableException();
            return _recap([]);
          },
        );
        await _pumpView(tester, cubit);
        expect(find.text(_l10n.commonRetry), findsOneWidget);
        expect(find.text(_l10n.yearInReviewPreview), findsNothing);
        expect(attempts, 1);

        await _tapButton(tester, _l10n.commonRetry);

        expect(attempts, 2);
        expect(find.text(_l10n.commonRetry), findsNothing);
        expect(find.text(_l10n.yearInReviewPreview), findsOneWidget);
        expect(cubit.state.recap?.videos, isEmpty);
      },
    );

    group('render request', () {
      testWidgets(
        'resolves a legacy sound reference through the recap request',
        (tester) async {
          final id = 'e' * 64;
          final video = _video(1, audioEventId: id);
          final sound = AudioEvent(
            id: id,
            pubkey: _owner,
            createdAt: 1,
            creatorName: 'Known Creator',
          );
          final recorder = _Recorder(sounds: {id: sound});
          await _pumpView(tester, recorder.cubit(_recap([video])));

          await _makeRecap(tester);

          final clip = recorder.renders.single.clips.single;
          expect(clip.audioSources, contains(video.addressableId));
          expect(clip.soundEventId, id);
          expect(clip.includeAudio, isTrue);
          expect(clip.soundCredits, [
            'nostr:${Nip19.encodeNoteId(id)}',
            '♫ “Known Creator” (edited)',
          ]);
        },
      );

      testWidgets(
        'keeps every known sound audible and credits bundled manifest sounds',
        (tester) async {
          final plain = _video(1);
          final referencesSound = _video(2, audioEventId: 'e' * 64);
          final referencesBundled = _video(
            3,
            audioEventId: 'bundled_freesound_yay',
          );
          const credit =
              '${soundCreditPrefix}Example Sound – Example Creator, CC BY 4.0 '
              '$soundCreditEditedMark';
          final creditsSound = _video(
            4,
            content: withSoundCreditLines('Dancing', const [credit]),
            audioEventId: 'd' * 64,
          );
          final malformedReference = _video(
            5,
            audioEventId: 'invalid-reference',
          );
          final referencesCustom = _video(
            6,
            audioEventId: 'bundled_my_import',
          );
          expect(referencesSound.hasAudioReference, isTrue);
          expect(referencesBundled.hasAudioReference, isTrue);
          expect(creditsSound.soundCredits, hasLength(1));
          final recorder = _Recorder();
          await _pumpView(
            tester,
            recorder.cubit(
              _recap([
                plain,
                referencesSound,
                referencesBundled,
                creditsSound,
                malformedReference,
                referencesCustom,
              ]),
            ),
          );

          await _makeRecap(tester);

          final clips = {
            for (final clip in recorder.renders.single.clips)
              clip.url.toString(): clip,
          };
          expect(
            {
              for (final MapEntry(:key, :value) in clips.entries)
                key: value.includeAudio,
            },
            equals({
              plain.videoUrl: true,
              referencesSound.videoUrl: true,
              referencesBundled.videoUrl: true,
              // Nothing can say where this sound came from.
              malformedReference.videoUrl: false,
              referencesCustom.videoUrl: true,
              creditsSound.videoUrl: true,
            }),
          );
          expect(clips[creditsSound.videoUrl]!.soundCredits, [
            credit,
            'nostr:${Nip19.encodeNoteId('d' * 64)}',
          ]);
          expect(clips[referencesSound.videoUrl]!.soundCredits, [
            'nostr:${Nip19.encodeNoteId('e' * 64)}',
          ]);
          const yayCredit =
              '${soundCreditPrefix}YAY! – IFartInUrGeneralDirection via Freesound '
              'https://freesound.org/people/IFartInUrGeneralDirection/sounds/61691/, '
              'CC BY 4.0 https://creativecommons.org/licenses/by/4.0/ '
              '$soundCreditEditedMark';
          expect(clips[referencesBundled.videoUrl]!.soundCredits, [yayCredit]);
          expect(clips[referencesCustom.videoUrl]!.soundCredits, isEmpty);
          expect(clips[malformedReference.videoUrl]!.soundCredits, isEmpty);
          expect(clips[plain.videoUrl]!.soundCredits, isEmpty);
        },
      );

      testWidgets(
        'keeps viewer estimates and their dates on the exported card',
        (tester) async {
          final recorder = _Recorder();
          final recap = YearInReviewRecap(
            lastDay: DateTime.utc(2026, 11, 30),
            posts: 12,
            uniqueViewers: 400,
            viewerStatsStart: DateTime.utc(2026, 10),
            comments: 15,
            likes: 103,
            videos: [_video(1)],
          );
          await _pumpView(tester, recorder.cubit(recap));

          final viewerLabel = _l10n.yearInReviewViewersSince('Oct 1, 2026');
          final rankingLabel = _l10n.yearInReviewTopVideos(1);
          expect(find.text('≈400 · $viewerLabel'), findsOneWidget);
          expect(find.text(rankingLabel), findsOneWidget);
          await _makeRecap(tester);

          final request = recorder.renders.single;
          expect(request.rankingLabel, rankingLabel);
          expect(
            request.periodLabel,
            _l10n.yearInReviewThrough('Nov 30, 2026'),
          );
          expect(
            [for (final stat in request.stats) (stat.value, stat.label)],
            [
              ('12', _l10n.yearInReviewPosts),
              ('≈400', viewerLabel),
              ('103', _l10n.analyticsLikes),
              ('15', _l10n.analyticsComments),
            ],
          );
        },
      );

      testWidgets(
        'uses the RTL estimate message on the page and exported card',
        (
          tester,
        ) async {
          final recorder = _Recorder();
          final recap = YearInReviewRecap(
            lastDay: DateTime.utc(2026, 11, 30),
            posts: 12,
            uniqueViewers: 400,
            comments: 15,
            likes: 103,
            videos: [_video(1)],
          );
          final arabic = lookupAppLocalizations(const Locale('ar'));
          final estimated = arabic.yearInReviewApproximateValue(
            NumberFormat.decimalPattern('ar').format(400),
          );
          await _pumpView(
            tester,
            recorder.cubit(recap),
            locale: const Locale('ar'),
          );
          expect(
            find.text('$estimated · ${arabic.analyticsUniqueViewers}'),
            findsOneWidget,
          );
          await tester.tap(
            find.widgetWithText(DivineButton, arabic.yearInReviewPreview),
          );
          await tester.pump();
          await tester.pump();
          expect(recorder.renders.single.stats[1].value, estimated);
        },
      );

      testWidgets('puts loops first, then likes and comments on each clip', (
        tester,
      ) async {
        final video = _video(1).copyWith(
          rawTags: const {'views': '11000'},
          liveLoops: 12000,
          nostrLikeCount: 34,
          nostrCommentCount: 5,
        );
        final recorder = _Recorder();
        await _pumpView(tester, recorder.cubit(_recap([video])));
        await _makeRecap(tester);

        expect(
          [
            for (final stat in recorder.renders.single.clips.single.stats)
              (stat.value, stat.label),
          ],
          [
            ('12K', _l10n.metadataLoopsLabel(12000)),
            ('34', _l10n.analyticsLikes),
            ('5', _l10n.analyticsComments),
          ],
        );
      });

      testWidgets('omits unavailable video metrics and keeps measured zero', (
        tester,
      ) async {
        final video = VideoStats.fromJson({
          'id': '1' * 64,
          'pubkey': _owner,
          'created_at': 1767225601,
          'kind': 34236,
          'video_url': 'https://media.example/video1.mp4',
          'reactions': 0,
        }).toVideoEvent();
        final recorder = _Recorder();
        await _pumpView(tester, recorder.cubit(_recap([video])));
        await _makeRecap(tester);

        expect(
          [
            for (final stat in recorder.renders.single.clips.single.stats)
              (stat.value, stat.label),
          ],
          [('0', _l10n.analyticsLikes)],
        );
      });

      testWidgets('the stats switch also hides per-video metrics', (
        tester,
      ) async {
        final video = _video(1).copyWith(
          rawTags: const {'views': '12000'},
          nostrLikeCount: 34,
          nostrCommentCount: 5,
        );
        final recorder = _Recorder();
        await _pumpView(tester, recorder.cubit(_recap([video])));
        await tester.tap(find.byType(DivineSwitchTile));
        await tester.pumpAndSettle();
        await _makeRecap(tester);

        expect(recorder.renders.single.stats, isEmpty);
        expect(recorder.renders.single.clips.single.stats, isEmpty);
      });

      testWidgets('orders clips as a countdown ending on #1', (tester) async {
        final first = _video(1);
        final second = _video(2);
        final third = _video(3);
        final recorder = _Recorder();
        await _pumpView(tester, recorder.cubit(_recap([first, second, third])));

        await _makeRecap(tester);

        final request = recorder.renders.single;
        expect(request.rankingLabel, _l10n.yearInReviewTopVideos(3));
        final clips = request.clips;
        expect(
          [for (final clip in clips) (clip.title, clip.url.toString())],
          equals([
            ('#3', third.videoUrl),
            ('#2', second.videoUrl),
            ('#1', first.videoUrl),
          ]),
        );
      });

      for (final status in [
        Nip05VerificationStatus.pending,
        Nip05VerificationStatus.failed,
      ]) {
        testWidgets('omits the cover identifier while the NIP-05 claim is '
            '${status.name}', (tester) async {
          final recorder = _Recorder();
          await _pumpView(
            tester,
            recorder.cubit(_recap([_video(1)])),
            profile: _profile(nip05: _verifiedClaim),
            verification: status,
          );

          await _makeRecap(tester);

          expect(
            recorder.renders.single.creatorIdentifier,
            isEmpty,
          );
        });
      }

      testWidgets('identifies the creator by a verified NIP-05', (
        tester,
      ) async {
        final recorder = _Recorder();
        await _pumpView(
          tester,
          recorder.cubit(_recap([_video(1)])),
          profile: _profile(nip05: _verifiedClaim),
          verification: Nip05VerificationStatus.verified,
        );

        await _makeRecap(tester);

        expect(
          recorder.renders.single.creatorIdentifier,
          equals(_verifiedClaim),
        );
      });
    });

    group('publish', () {
      testWidgets('does not publish from the first Post button', (
        tester,
      ) async {
        final recorder = _Recorder();
        await _pumpView(tester, recorder.cubit(_recap([_video(1)])));
        await _makeRecap(tester);

        await _tapButton(tester, _l10n.yearInReviewPost);

        expect(
          find.widgetWithText(DivineButton, _l10n.videoMetadataPostButton),
          findsOneWidget,
        );
        expect(recorder.publishes, isEmpty);
      });

      testWidgets('publishes the trimmed caption once confirmed', (
        tester,
      ) async {
        final recorder = _Recorder();
        await _pumpView(tester, recorder.cubit(_recap([_video(1)])));
        await _makeRecap(tester);
        await _tapButton(tester, _l10n.yearInReviewPost);

        await tester.enterText(find.byType(TextField), '  Best year yet  ');
        await _tapButton(tester, _l10n.videoMetadataPostButton);

        expect(
          recorder.publishes,
          equals([(title: _l10n.yearInReviewTitle, caption: 'Best year yet')]),
        );
      });

      testWidgets('starts over when a sound was taken down before posting', (
        tester,
      ) async {
        var takenDown = false;
        final recorder = _Recorder(
          soundTakedowns: YearInReviewSoundTakedowns(
            loadSound: (_) async => null,
            refreshPolicies: (addresses) async => {
              for (final address in addresses)
                address: AudioReusePolicy(
                  allowAudioReuse: !takenDown,
                  audioReuseSuppressed: takenDown,
                ),
            },
          ),
        );
        await _pumpView(tester, recorder.cubit(_recap([_video(1)])));
        await _makeRecap(tester);
        await _tapButton(tester, _l10n.yearInReviewPost);

        takenDown = true;
        await _tapButton(tester, _l10n.videoMetadataPostButton);

        expect(recorder.publishes, isEmpty);
        expect(find.text(_l10n.commonSomethingWentWrong), findsOneWidget);

        // The silent recap is previewed first, not left at the post step.
        await _makeRecap(tester);
        expect(recorder.renders.last.clips.single.includeAudio, isFalse);
        expect(
          find.widgetWithText(DivineButton, _l10n.yearInReviewPost),
          findsOneWidget,
        );
        expect(
          find.widgetWithText(DivineButton, _l10n.videoMetadataPostButton),
          findsNothing,
        );
      });

      testWidgets('keeps sound credits when posting an edited caption', (
        tester,
      ) async {
        const credit = '♪ Example Sound – Example Creator, CC BY 4.0 (edited)';
        final recorder = _Recorder();
        await _pumpView(
          tester,
          recorder.cubit(
            _recap([
              _video(
                1,
                content: withSoundCreditLines('Dance', [credit]),
                audioEventId: 'e' * 64,
              ),
              _video(2, content: withSoundCreditLines('Again', [credit])),
            ]),
          ),
        );
        await _makeRecap(tester);
        await _tapButton(tester, _l10n.yearInReviewPost);
        await tester.enterText(find.byType(TextField), 'My year');
        await _tapButton(tester, _l10n.videoMetadataPostButton);
        final caption = recorder.publishes.single.caption;
        final reference = 'nostr:${Nip19.encodeNoteId('e' * 64)}';
        expect(caption, 'My year\n\n$reference\n\n$credit');
        final posted = _video(1, content: caption);
        expect(posted.soundCredits.single.line, credit);
        expect(posted.displayContent, 'My year\n\n$reference');
      });

      testWidgets('gives the caption a multiline keyboard with a return key', (
        tester,
      ) async {
        final recorder = _Recorder();
        await _pumpView(tester, recorder.cubit(_recap([_video(1)])));
        await _makeRecap(tester);

        await _tapButton(tester, _l10n.yearInReviewPost);

        final caption = tester.widget<TextField>(find.byType(TextField));
        expect(caption.keyboardType, equals(TextInputType.multiline));
        expect(caption.textInputAction, equals(TextInputAction.newline));
      });
    });

    group('save', () {
      late _MockGallerySaveService saver;
      late _MockPermissionsService permissions;

      setUp(() {
        SharedPreferences.setMockInitialValues({});
        saver = _MockGallerySaveService();
        permissions = _MockPermissionsService();
      });

      testWidgets('offers the gallery permission sheet when access is '
          'denied', (tester) async {
        when(
          () => saver.saveVideoToGallery(any()),
        ).thenAnswer((_) async => const GallerySavePermissionDenied());
        when(
          permissions.checkGalleryStatus,
        ).thenAnswer((_) async => PermissionStatus.canRequest);
        await _pumpView(
          tester,
          _Recorder().cubit(_recap([_video(1)])),
          gallerySaveService: saver,
          permissionsService: permissions,
        );
        await _makeRecap(tester);

        await _tapButton(tester, _l10n.shareSheetSaveToGallery);
        await tester.pumpAndSettle();

        expect(find.byType(VineBottomSheetPrompt), findsOneWidget);
        verify(() => saver.saveVideoToGallery(any())).called(1);
      });

      testWidgets('retries once and confirms when access was granted '
          'meanwhile', (tester) async {
        final results = <GallerySaveResult>[
          const GallerySavePermissionDenied(),
          const GallerySaveSuccess(),
        ];
        when(
          () => saver.saveVideoToGallery(any()),
        ).thenAnswer((_) async => results.removeAt(0));
        when(
          permissions.checkGalleryStatus,
        ).thenAnswer((_) async => PermissionStatus.granted);
        await _pumpView(
          tester,
          _Recorder().cubit(_recap([_video(1)])),
          gallerySaveService: saver,
          permissionsService: permissions,
        );
        await _makeRecap(tester);

        await _tapButton(tester, _l10n.shareSheetSaveToGallery);
        await tester.pumpAndSettle();

        verify(() => saver.saveVideoToGallery(any())).called(2);
        expect(find.byType(VineBottomSheetPrompt), findsNothing);
        expect(
          find.descendant(
            of: find.byType(SnackBar),
            matching: find.text(_l10n.watermarkDownloadDone),
          ),
          findsOneWidget,
        );
      });

      testWidgets('stays quiet when the retry is still denied', (
        tester,
      ) async {
        when(
          () => saver.saveVideoToGallery(any()),
        ).thenAnswer((_) async => const GallerySavePermissionDenied());
        when(
          permissions.checkGalleryStatus,
        ).thenAnswer((_) async => PermissionStatus.granted);
        await _pumpView(
          tester,
          _Recorder().cubit(_recap([_video(1)])),
          gallerySaveService: saver,
          permissionsService: permissions,
        );
        await _makeRecap(tester);

        await _tapButton(tester, _l10n.shareSheetSaveToGallery);
        await tester.pumpAndSettle();

        verify(() => saver.saveVideoToGallery(any())).called(2);
        expect(find.byType(SnackBar), findsNothing);
      });
    });

    group('omitted clips', () {
      testWidgets('tells the creator when the export left videos out', (
        tester,
      ) async {
        final recorder = _Recorder(omittedClips: 1);
        await _pumpView(tester, recorder.cubit(_recap([_video(1), _video(2)])));

        await _makeRecap(tester);

        expect(find.text(_l10n.yearInReviewClipsUnavailable), findsOneWidget);
      });

      testWidgets('says nothing when every video made it into the export', (
        tester,
      ) async {
        final recorder = _Recorder();
        await _pumpView(tester, recorder.cubit(_recap([_video(1), _video(2)])));

        await _makeRecap(tester);

        expect(
          find.widgetWithText(DivineButton, _l10n.yearInReviewPost),
          findsOneWidget,
        );
        expect(find.text(_l10n.yearInReviewClipsUnavailable), findsNothing);
      });
    });
  });

  group(YearInReviewEntryTile, () {
    Future<void> pumpTile(
      WidgetTester tester, {
      required bool enabled,
      required String? signedInPubkey,
    }) async {
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            isFeatureEnabledProvider(
              FeatureFlag.yearInReview,
            ).overrideWithValue(enabled),
            nostrSessionProvider.overrideWith(
              () => FixedNostrSession(
                signedInPubkey == null
                    ? const NostrSessionReadiness.signedOut()
                    : NostrSessionReadiness.identityKnown(
                        pubkey: signedInPubkey,
                      ),
              ),
            ),
          ],
          child: MaterialApp(
            theme: VineTheme.theme,
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: const Scaffold(body: YearInReviewEntryTile()),
          ),
        ),
      );
    }

    testWidgets('links to the recap when enabled for a signed-in creator', (
      tester,
    ) async {
      await pumpTile(tester, enabled: true, signedInPubkey: _owner);

      expect(
        find.widgetWithText(DivineListTile, _l10n.yearInReviewTitle),
        findsOneWidget,
      );
    });

    testWidgets('stays hidden while the feature flag is off', (tester) async {
      await pumpTile(tester, enabled: false, signedInPubkey: _owner);

      expect(find.byType(YearInReviewEntryTile), findsOneWidget);
      expect(find.byType(DivineListTile), findsNothing);
    });

    testWidgets('stays hidden when nobody is signed in', (tester) async {
      await pumpTile(tester, enabled: true, signedInPubkey: null);

      expect(find.byType(YearInReviewEntryTile), findsOneWidget);
      expect(find.byType(DivineListTile), findsNothing);
    });

    testWidgets(
      'stays hidden where the recap cannot be rendered',
      (tester) async {
        await pumpTile(tester, enabled: true, signedInPubkey: _owner);

        expect(find.byType(YearInReviewEntryTile), findsOneWidget);
        expect(find.byType(DivineListTile), findsNothing);
      },
      variant: TargetPlatformVariant.only(TargetPlatform.windows),
    );
  });
}
