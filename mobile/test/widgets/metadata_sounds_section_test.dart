// ABOUTME: Tests for MetadataSoundsSection - audio info in metadata sheet.
// ABOUTME: Tests both shared audio and original sound display modes.

import 'dart:async';

import 'package:divine_ui/divine_ui.dart';
import 'package:dm_repository/dm_repository.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/sound_requests/sound_requests_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/auth_providers.dart';
import 'package:openvine/providers/sounds_providers.dart';
import 'package:openvine/screens/sound_detail_screen.dart';
import 'package:openvine/widgets/video_feed_item/metadata/metadata_sounds_section.dart';
import 'package:unified_logger/unified_logger.dart';

import '../helpers/test_provider_overrides.dart';

class _SoundRequestsRepository extends Mock
    implements SoundRequestsRepository {}

Finder _divineIcon(DivineIconName name) =>
    find.byWidgetPredicate((w) => w is DivineIcon && w.icon == name);

MockAuthService _mockAuth({String? viewerPubkey}) {
  final mockAuth = createMockAuthService();
  when(() => mockAuth.currentPublicKeyHex).thenReturn(viewerPubkey);
  return mockAuth;
}

void main() {
  group(MetadataSoundsSection, () {
    const testAudioEventId =
        'audio0123456789abcdef0123456789abcdef0123456789abcdef0123456789ab';
    const testPubkey =
        'pubkey123456789abcdef0123456789abcdef0123456789abcdef0123456789ab';
    const testVideoId =
        'video0123456789abcdef0123456789abcdef0123456789abcdef0123456789ab';

    late AudioEvent testAudio;

    setUp(() {
      testAudio = AudioEvent(
        id: testAudioEventId,
        pubkey: testPubkey,
        createdAt: 1704067200,
        title: 'Cool Beat',
        duration: 6.2,
        url: 'https://blossom.example/audio.aac',
        mimeType: 'audio/aac',
      );
    });

    VideoEvent createVideoWithAudio({
      String content = 'Test video with audio',
    }) {
      final now = DateTime.now();
      return VideoEvent(
        id: testVideoId,
        pubkey: testPubkey,
        content: content,
        videoUrl: 'https://example.com/video.mp4',
        createdAt: now.millisecondsSinceEpoch ~/ 1000,
        timestamp: now,
        title: 'Test Video',
        audioEventId: testAudioEventId,
      );
    }

    VideoEvent createVideoWithoutAudio({
      String? authorName,
      bool? allowAudioReuse,
      bool isVerifiedArchive = false,
      InspiredByInfo? inspiredBy,
      String content = 'Test video without audio',
    }) {
      final now = DateTime.now();
      return VideoEvent(
        id: testVideoId,
        pubkey: testPubkey,
        content: content,
        videoUrl: 'https://example.com/video.mp4',
        createdAt: now.millisecondsSinceEpoch ~/ 1000,
        timestamp: now,
        title: 'Test Video',
        authorName: authorName,
        inspiredByVideo: inspiredBy,
        rawTags: {
          if (allowAudioReuse case final allowed?)
            'allow_audio_reuse': allowed.toString(),
        },
        isVerifiedArchive: isVerifiedArchive,
        archiveAudioReuseEnabled: isVerifiedArchive,
      );
    }

    Widget buildTestWidget({
      required VideoEvent video,
      AudioEvent? audioOverride,
      String? viewerPubkey,
      Object? audioError,
      bool resolvesAudio = true,
      ValueNotifier<int>? rebuilds,
      bool currentPolicyAllowsReuse = true,
    }) {
      return ProviderScope(
        overrides: [
          soundByIdProvider(testAudioEventId).overrideWith((ref) async {
            if (audioError != null) throw audioError;
            return resolvesAudio ? audioOverride ?? testAudio : null;
          }),
          authServiceProvider.overrideWithValue(
            _mockAuth(viewerPubkey: viewerPubkey),
          ),
          audioReuseConsentProvider.overrideWith(
            (ref, sound) async => currentPolicyAllowsReuse,
          ),
          audioReuseTermsProvider.overrideWith(
            (ref, sound) async => currentPolicyAllowsReuse,
          ),
        ],
        child: MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: VineTheme.theme,
          home: Scaffold(
            backgroundColor: Colors.black,
            body: rebuilds == null
                ? MetadataSoundsSection(video: video)
                : ValueListenableBuilder<int>(
                    valueListenable: rebuilds,
                    builder: (context, rebuild, child) => Column(
                      children: [
                        Text('Rebuild $rebuild'),
                        MetadataSoundsSection(video: video),
                      ],
                    ),
                  ),
          ),
        ),
      );
    }

    int renderPathLogCount() => LogCaptureService()
        .getRecentLogs()
        .where(
          (entry) =>
              entry.name == 'MetadataSoundsSection' &&
              entry.message.startsWith('Failed to load audio'),
        )
        .length;

    group('Shared audio', () {
      testWidgets(
        'offers a fresh request for a retained original sound reference',
        (tester) async {
          final repo = _SoundRequestsRepository();
          when(() => repo.ownerPubkey).thenReturn('b' * 64);
          when(repo.watchState).thenAnswer((_) => const Stream.empty());
          when(repo.start).thenAnswer((_) async {});
          final video = createVideoWithAudio().copyWith(
            eventKind: 34236,
            addressableDTag: 'clip',
          );
          when(() => repo.canRequest(video.addressableId!))
              .thenAnswer((_) async => true);
          final cubit = SoundRequestsCubit();
          await cubit.connect(repo);
          addTearDown(cubit.close);
          await tester.pumpWidget(
            BlocProvider.value(
              value: cubit,
              child: buildTestWidget(
                video: video,
                currentPolicyAllowsReuse: false,
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(
            find.text(
              lookupAppLocalizations(const Locale('en')).soundRequestAction,
            ),
            findsOneWidget,
          );
        },
      );

      testWidgets('does not log when the error fallback rebuilds', (
        tester,
      ) async {
        final rebuilds = ValueNotifier<int>(0);
        addTearDown(rebuilds.dispose);
        final logsBefore = renderPathLogCount();

        await tester.pumpWidget(
          buildTestWidget(
            video: createVideoWithAudio(),
            audioError: StateError('relay unavailable'),
            rebuilds: rebuilds,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Original sound'), findsOneWidget);
        final logsAfterInitialRender = renderPathLogCount();

        rebuilds.value = 1;
        await tester.pump();

        expect(find.text('Rebuild 1'), findsOneWidget);
        expect(renderPathLogCount(), logsAfterInitialRender);
        expect(logsAfterInitialRender, logsBefore);
      });

      testWidgets('shows sound title for video with audio reference', (
        tester,
      ) async {
        final video = createVideoWithAudio();

        await tester.pumpWidget(buildTestWidget(video: video));
        await tester.pumpAndSettle();

        expect(find.text('Cool Beat'), findsOneWidget);
      });

      testWidgets('shows public credit and credit-only status', (tester) async {
        final creditedAudio = testAudio.copyWith(
          creatorName: 'Original Artist',
          source: 'https://example.com/original',
          licenseName: 'CC BY 4.0',
          publicTags: const ['loops'],
          allowsReuse: false,
          hasExplicitReuseConsent: true,
        );

        await tester.pumpWidget(
          buildTestWidget(
            video: createVideoWithAudio(),
            audioOverride: creditedAudio,
            viewerPubkey: testPubkey,
          ),
        );
        await tester.pumpAndSettle();

        expect(find.textContaining('By Original Artist'), findsOneWidget);
        expect(find.textContaining('Shared by'), findsOneWidget);
        expect(find.text('Credit only'), findsOneWidget);
        // An Attribution licence asks to say the excerpt was changed.
        expect(
          find.text(
            'CC BY 4.0 · '
            '${lookupAppLocalizations(const Locale('en')).soundCreditEdited}',
          ),
          findsOneWidget,
        );
        expect(find.text('https://example.com/original'), findsOneWidget);
        expect(find.text('#loops'), findsOneWidget);
      });

      testWidgets('withholds reuse badge while legacy terms are pending', (
        tester,
      ) async {
        final pendingTerms = Completer<bool>();
        final legacyAudio = testAudio.copyWith(
          allowsReuse: false,
          hasExplicitReuseConsent: false,
          sourceVideoReference: '34236:$testPubkey:source-video',
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              soundByIdProvider(testAudioEventId).overrideWith((ref) async {
                return legacyAudio;
              }),
              audioReuseTermsProvider(
                legacyAudio,
              ).overrideWith((ref) => pendingTerms.future),
              authServiceProvider.overrideWithValue(_mockAuth()),
            ],
            child: MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              theme: VineTheme.theme,
              home: Scaffold(
                backgroundColor: Colors.black,
                body: MetadataSoundsSection(video: createVideoWithAudio()),
              ),
            ),
          ),
        );

        await tester.pump();
        await tester.pump();

        expect(find.text('Cool Beat'), findsOneWidget);
        expect(find.text('Credit only'), findsNothing);
        expect(find.text('Remixing allowed'), findsNothing);

        pendingTerms.complete(true);
        await tester.pumpAndSettle();

        expect(find.text('Remixing allowed'), findsOneWidget);
      });

      testWidgets('shows Sounds label', (tester) async {
        final video = createVideoWithAudio();

        await tester.pumpWidget(buildTestWidget(video: video));
        await tester.pumpAndSettle();

        expect(find.text('Sounds'), findsOneWidget);
      });

      testWidgets('shows chevron for tappable shared audio', (tester) async {
        final video = createVideoWithAudio();

        await tester.pumpWidget(buildTestWidget(video: video));
        await tester.pumpAndSettle();

        expect(_divineIcon(DivineIconName.caretRight), findsOneWidget);
      });
    });

    group('Content credit', () {
      for (final license in [null, 'Custom terms, personal use']) {
        testWidgets(
          'keeps comma-bearing creator and licence metadata: $license',
          (tester) async {
            final l10n = lookupAppLocalizations(const Locale('en'));
            final sound = AudioEvent(
              id: 'e' * 64,
              pubkey: 'a' * 64,
              createdAt: 1,
              title: 'Track, live',
              creatorName: 'Doe, Jane',
              licenseName: license,
            );
            final line = soundCreditLine(
              sound,
              includeOptionalAttribution: true,
            )!;
            final video = createVideoWithoutAudio(
              content: withSoundCreditLines('Hi', [line]),
            );

            await tester.pumpWidget(buildTestWidget(video: video));
            await tester.pumpAndSettle();

            expect(find.text('Track, live – Doe, Jane'), findsOneWidget);
            expect(
              find.text(
                license == null
                    ? l10n.soundCreditEdited
                    : '$license · ${l10n.soundCreditEdited}',
              ),
              findsOneWidget,
            );
            expect(find.textContaining('Work:'), findsNothing);
          },
        );
      }

      testWidgets('credits a sound without an event instead of calling it '
          'the original sound', (tester) async {
        final l10n = lookupAppLocalizations(const Locale('en'));
        final video = createVideoWithoutAudio(
          content:
              'Hi\n\n♪ Elevator Music – YellowTree via Freesound, CC BY 4.0 '
              'https://creativecommons.org/licenses/by/4.0/ (edited)',
        );

        await tester.pumpWidget(buildTestWidget(video: video));
        await tester.pumpAndSettle();

        expect(
          find.text('Elevator Music – YellowTree via Freesound'),
          findsOneWidget,
        );
        expect(
          find.text('CC BY 4.0 · ${l10n.soundCreditEdited}'),
          findsOneWidget,
        );
        expect(find.text(l10n.metadataOriginalSound), findsNothing);
      });

      testWidgets('lists every credited sound', (tester) async {
        final video = createVideoWithoutAudio(
          content:
              'Hi\n\n♪ Elevator Music – YellowTree via Freesound, CC BY 4.0 '
              'https://creativecommons.org/licenses/by/4.0/ (edited)\n'
              '♪ Radio Announcement – TheScarlettWitch89 via Freesound, '
              'CC BY 3.0 https://creativecommons.org/licenses/by/3.0/ (edited)',
        );

        await tester.pumpWidget(buildTestWidget(video: video));
        await tester.pumpAndSettle();

        expect(
          find.text('Elevator Music – YellowTree via Freesound'),
          findsOneWidget,
        );
        expect(
          find.text('Radio Announcement – TheScarlettWitch89 via Freesound'),
          findsOneWidget,
        );
      });

      testWidgets('lists a further credited sound under the referenced one', (
        tester,
      ) async {
        final video = createVideoWithAudio(
          content:
              'Hi\n\n♪ Elevator Music – YellowTree via Freesound, CC BY 4.0 '
              'https://creativecommons.org/licenses/by/4.0/ (edited)',
        );

        await tester.pumpWidget(buildTestWidget(video: video));
        await tester.pumpAndSettle();

        expect(find.text('Cool Beat'), findsOneWidget);
        expect(
          find.text('Elevator Music – YellowTree via Freesound'),
          findsOneWidget,
        );
      });

      for (final (name, unavailable) in [
        ('is missing', (resolvesAudio: false, audioError: null)),
        (
          'fails to load',
          (resolvesAudio: true, audioError: StateError('relay unavailable')),
        ),
      ]) {
        testWidgets('credits from the content line when the sound $name', (
          tester,
        ) async {
          final l10n = lookupAppLocalizations(const Locale('en'));
          final video = createVideoWithAudio(
            content:
                'Hi\n\n♪ Elevator Music – YellowTree via Freesound, CC BY 4.0 '
                'https://creativecommons.org/licenses/by/4.0/ (edited)',
          );

          await tester.pumpWidget(
            buildTestWidget(
              video: video,
              resolvesAudio: unavailable.resolvesAudio,
              audioError: unavailable.audioError,
            ),
          );
          await tester.pumpAndSettle();

          expect(
            find.text('Elevator Music – YellowTree via Freesound'),
            findsOneWidget,
          );
          expect(find.text(l10n.metadataOriginalSound), findsNothing);
        });
      }

      testWidgets("does not repeat the referenced sound's own credit", (
        tester,
      ) async {
        final licensed = testAudio.copyWith(
          creatorName: 'Someone',
          licenseName: 'CC BY 4.0',
          licenseUrl: 'https://creativecommons.org/licenses/by/4.0/',
        );
        final video = createVideoWithAudio(
          content: 'Hi\n\n${soundCreditLine(licensed)}',
        );

        await tester.pumpWidget(
          buildTestWidget(video: video, audioOverride: licensed),
        );
        await tester.pumpAndSettle();

        expect(find.text('Cool Beat'), findsOneWidget);
        expect(_divineIcon(DivineIconName.waveform), findsOneWidget);
      });

      testWidgets('keeps a different sound that shares the title', (
        tester,
      ) async {
        final licensed = testAudio.copyWith(
          creatorName: 'Someone',
          licenseName: 'CC BY 4.0',
          licenseUrl: 'https://creativecommons.org/licenses/by/4.0/',
        );
        final namesake = licensed.copyWith(
          id: 'f' * 64,
          creatorName: 'Someone Else',
        );
        final video = createVideoWithAudio(
          content:
              'Hi\n\n${soundCreditLine(licensed)}\n'
              '${soundCreditLine(namesake)}',
        );

        await tester.pumpWidget(
          buildTestWidget(video: video, audioOverride: licensed),
        );
        await tester.pumpAndSettle();

        expect(find.text('Cool Beat'), findsOneWidget);
        expect(find.text('Cool Beat – Someone Else'), findsOneWidget);
      });

      testWidgets(
        'does not repeat the referenced sound when its event names it '
        'differently',
        (tester) async {
          // A shipped sound is credited from the app's manifest, but the
          // video references the event Divine published for it, which can
          // name its creator and source differently.
          final published = testAudio.copyWith(
            creatorName: 'Someone',
            licenseName: 'CC BY 4.0',
            licenseUrl: 'https://creativecommons.org/licenses/by/4.0/',
          );
          final video = createVideoWithAudio(
            content:
                'Hi\n\n♪ Cool Beat – Someone via Freesound '
                'https://freesound.org/s/1/, CC BY 4.0 '
                'https://creativecommons.org/licenses/by/4.0/ (edited)',
          );

          await tester.pumpWidget(
            buildTestWidget(video: video, audioOverride: published),
          );
          await tester.pumpAndSettle();

          expect(find.text('Cool Beat'), findsOneWidget);
          expect(_divineIcon(DivineIconName.waveform), findsOneWidget);
        },
      );
    });

    group('Original sound', () {
      testWidgets('shows "Original sound" for video without audio reference', (
        tester,
      ) async {
        final video = createVideoWithoutAudio();

        await tester.pumpWidget(buildTestWidget(video: video));
        await tester.pumpAndSettle();

        expect(find.text('Original sound'), findsOneWidget);
      });

      testWidgets('shows Sounds label', (tester) async {
        final video = createVideoWithoutAudio();

        await tester.pumpWidget(buildTestWidget(video: video));
        await tester.pumpAndSettle();

        expect(find.text('Sounds'), findsOneWidget);
      });

      testWidgets('shows author name when available', (tester) async {
        final video = createVideoWithoutAudio(authorName: 'Jake Lara');

        await tester.pumpWidget(buildTestWidget(video: video));
        await tester.pumpAndSettle();

        expect(find.text('Jake Lara'), findsOneWidget);
      });

      testWidgets('credits the author when inspired-by is not a reused sound', (
        tester,
      ) async {
        // Inspired-by is a general credit, not a sound reference. With no
        // audio reference the video has its own original sound, so the credit
        // must stay with its author rather than the inspired-by creator.
        const inspiredCreatorPubkey =
            'fedcba9876543210fedcba9876543210fedcba9876543210fedcba9876543210';
        final video = createVideoWithoutAudio(
          authorName: 'Jake Lara',
          inspiredBy: const InspiredByInfo(
            addressableId: '34236:$inspiredCreatorPubkey:vine-xyz',
          ),
        );

        await tester.pumpWidget(buildTestWidget(video: video));
        await tester.pumpAndSettle();

        expect(find.text('Original sound'), findsOneWidget);
        expect(find.text('Jake Lara'), findsOneWidget);
        expect(
          find.text(UserProfile.defaultDisplayNameFor(inspiredCreatorPubkey)),
          findsNothing,
        );
      });

      testWidgets('falls back to original sound when audio event is null', (
        tester,
      ) async {
        final video = createVideoWithAudio();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              soundByIdProvider(testAudioEventId).overrideWith((ref) async {
                return null;
              }),
              authServiceProvider.overrideWithValue(_mockAuth()),
            ],
            child: MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              theme: VineTheme.theme,
              home: Scaffold(
                backgroundColor: Colors.black,
                body: MetadataSoundsSection(video: video),
              ),
            ),
          ),
        );

        await tester.pumpAndSettle();

        // Should fall back to original sound
        expect(find.text('Original sound'), findsOneWidget);
      });
    });

    group('Original sound reuse gating', () {
      testWidgets(
        'uses the current policy when audio reuse is unspecified',
        (tester) async {
          final video = createVideoWithoutAudio();

          await tester.pumpWidget(buildTestWidget(video: video));
          await tester.pumpAndSettle();

          expect(find.text('Original sound'), findsOneWidget);
          expect(_divineIcon(DivineIconName.caretRight), findsOneWidget);
        },
      );

      testWidgets('does not navigate when a display-only sound is tapped', (
        tester,
      ) async {
        final router = GoRouter(
          initialLocation: '/',
          routes: [
            GoRoute(
              path: '/',
              builder: (_, _) => Scaffold(
                body: MetadataSoundsSection(video: createVideoWithoutAudio()),
              ),
            ),
            GoRoute(
              path: SoundDetailScreen.path,
              name: SoundDetailScreen.routeName,
              builder: (_, _) => const Scaffold(body: Text('DETAIL')),
            ),
          ],
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [authServiceProvider.overrideWithValue(_mockAuth())],
            child: MaterialApp.router(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              theme: VineTheme.theme,
              routerConfig: router,
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.text('Original sound'));
        await tester.pumpAndSettle();

        expect(find.text('DETAIL'), findsNothing);
        expect(find.text('Original sound'), findsOneWidget);
      });

      testWidgets('shows chevron when the creator enabled audio reuse', (
        tester,
      ) async {
        final video = createVideoWithoutAudio(allowAudioReuse: true);

        await tester.pumpWidget(buildTestWidget(video: video));
        await tester.pumpAndSettle();

        expect(_divineIcon(DivineIconName.caretRight), findsOneWidget);
      });

      testWidgets('shows chevron for a legacy-policy verified archive', (
        tester,
      ) async {
        final video = createVideoWithoutAudio(isVerifiedArchive: true);

        await tester.pumpWidget(buildTestWidget(video: video));
        await tester.pumpAndSettle();

        expect(_divineIcon(DivineIconName.caretRight), findsOneWidget);
      });

      testWidgets('suppression removes the classic reuse entry point', (
        tester,
      ) async {
        final video = createVideoWithoutAudio(isVerifiedArchive: true);

        await tester.pumpWidget(
          buildTestWidget(video: video, currentPolicyAllowsReuse: false),
        );
        await tester.pumpAndSettle();

        expect(_divineIcon(DivineIconName.caretRight), findsNothing);
      });

      testWidgets('ignores imported reuse markers on a classic Vine', (
        tester,
      ) async {
        final video = createVideoWithoutAudio(
          allowAudioReuse: false,
          isVerifiedArchive: true,
        );

        await tester.pumpWidget(
          buildTestWidget(video: video),
        );
        await tester.pumpAndSettle();

        expect(_divineIcon(DivineIconName.caretRight), findsOneWidget);
      });

      testWidgets(
        'shows chevron for the creator viewing their own unmarked video',
        (tester) async {
          final video = createVideoWithoutAudio();

          await tester.pumpWidget(
            buildTestWidget(video: video, viewerPubkey: testPubkey),
          );
          await tester.pumpAndSettle();

          expect(_divineIcon(DivineIconName.caretRight), findsOneWidget);
        },
      );

      testWidgets('shows chevron for the creator despite a malformed marker', (
        tester,
      ) async {
        final video = createVideoWithoutAudio().copyWith(
          rawTags: const {'allow_audio_reuse': 'TRUE'},
        );

        await tester.pumpWidget(
          buildTestWidget(video: video, viewerPubkey: testPubkey),
        );
        await tester.pumpAndSettle();

        expect(_divineIcon(DivineIconName.caretRight), findsOneWidget);
      });
    });

    group('Reused sound fallback', () {
      const reusedCreatorPubkey =
          'abcdef0123456789abcdef0123456789abcdef0123456789abcdef0123456789';

      VideoEvent reusedVideo({String content = 'Reused audio'}) {
        final now = DateTime.now();
        return VideoEvent(
          id: testVideoId,
          pubkey: testPubkey,
          content: content,
          videoUrl: 'https://example.com/video.mp4',
          createdAt: now.millisecondsSinceEpoch ~/ 1000,
          timestamp: now,
          title: 'Test Video',
          authorName: 'Jake Lara',
          audioEventId: testAudioEventId,
          inspiredByVideo: const InspiredByInfo(
            addressableId: '34236:$reusedCreatorPubkey:vine-xyz',
          ),
        );
      }

      testWidgets(
        'credits the source creator when the shared audio is unresolved',
        (tester) async {
          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                soundByIdProvider(
                  testAudioEventId,
                ).overrideWith((ref) async => null),
              ],
              child: MaterialApp(
                localizationsDelegates: appLocalizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                theme: VineTheme.theme,
                home: Scaffold(
                  backgroundColor: Colors.black,
                  body: MetadataSoundsSection(video: reusedVideo()),
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.text('Original sound'), findsOneWidget);
          expect(
            find.text(UserProfile.defaultDisplayNameFor(reusedCreatorPubkey)),
            findsOneWidget,
          );
          // The reusing user's own author name must not be credited.
          expect(find.text('Jake Lara'), findsNothing);
        },
      );

      testWidgets(
        'keeps the source creator above the credits of other sounds',
        (tester) async {
          // The credit line is for music added in the editor, not for the
          // reused sound, so it must not replace the reused sound's creator.
          final video = reusedVideo(
            content:
                'Reused audio\n\n♪ Elevator Music – YellowTree via Freesound, '
                'CC BY 4.0 https://creativecommons.org/licenses/by/4.0/ '
                '(edited)',
          );

          await tester.pumpWidget(
            buildTestWidget(video: video, resolvesAudio: false),
          );
          await tester.pumpAndSettle();

          expect(find.text('Original sound'), findsOneWidget);
          expect(
            find.text(UserProfile.defaultDisplayNameFor(reusedCreatorPubkey)),
            findsOneWidget,
          );
          expect(
            find.text('Elevator Music – YellowTree via Freesound'),
            findsOneWidget,
          );
        },
      );

      testWidgets('is display-only when the reused source cannot be resolved', (
        tester,
      ) async {
        // hasAudioReference + unresolved source: the referenced creator's
        // reuse consent is unconfirmable, so the row credits them but offers
        // no reuse affordance (fail closed).
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              soundByIdProvider(
                testAudioEventId,
              ).overrideWith((ref) async => null),
            ],
            child: MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              theme: VineTheme.theme,
              home: Scaffold(
                backgroundColor: Colors.black,
                body: MetadataSoundsSection(video: reusedVideo()),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Original sound'), findsOneWidget);
        expect(_divineIcon(DivineIconName.caretRight), findsNothing);
      });

      testWidgets(
        'tapping a resolved reused sound opens the detail (no dead-end)',
        (tester) async {
          const sourceVideoId =
              'abcdef0123456789abcdef0123456789abcdef0123456789abcdef0123456789';
          final reusedSynth = AudioEvent(
            id: 'video_$sourceVideoId',
            pubkey: reusedCreatorPubkey,
            createdAt: 1704067200,
            title: 'Original sound - Source Creator',
            source: 'Original Sound',
          );

          final router = GoRouter(
            initialLocation: '/',
            routes: [
              GoRoute(
                path: '/',
                builder: (_, _) => const Scaffold(body: Text('HOME')),
              ),
              GoRoute(
                path: '/sheet',
                builder: (_, _) => Scaffold(
                  body: MetadataSoundsSection(video: createVideoWithAudio()),
                ),
              ),
              GoRoute(
                path: SoundDetailScreen.path,
                name: SoundDetailScreen.routeName,
                builder: (context, state) {
                  // Mirrors the real sound route: a resolved sound arrives via
                  // `extra`; without it the loader re-fetches and dead-ends.
                  final extra = state.extra;
                  final sound = extra is Map<String, dynamic>
                      ? extra['sound'] as AudioEvent?
                      : null;
                  return Scaffold(
                    body: Text(
                      sound != null ? 'DETAIL ${sound.id}' : 'NOT FOUND',
                    ),
                  );
                },
              ),
            ],
          );

          await tester.pumpWidget(
            ProviderScope(
              overrides: [
                soundByIdProvider(
                  testAudioEventId,
                ).overrideWith((ref) async => reusedSynth),
                authServiceProvider.overrideWithValue(_mockAuth()),
                audioReuseConsentProvider.overrideWith(
                  (ref, sound) async => true,
                ),
                audioReuseTermsProvider.overrideWith(
                  (ref, sound) async => true,
                ),
              ],
              child: MaterialApp.router(
                localizationsDelegates: appLocalizationsDelegates,
                supportedLocales: AppLocalizations.supportedLocales,
                theme: VineTheme.theme,
                routerConfig: router,
              ),
            ),
          );
          await tester.pumpAndSettle();

          unawaited(router.push<void>('/sheet'));
          await tester.pumpAndSettle();

          expect(find.text('Original sound - Source Creator'), findsOneWidget);

          await tester.tap(find.text('Original sound - Source Creator'));
          await tester.pumpAndSettle();

          expect(find.text('DETAIL video_$sourceVideoId'), findsOneWidget);
          expect(find.text('NOT FOUND'), findsNothing);
        },
      );
    });
  });
}
