import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter/services.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/legacy.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/blocs/video_crosspost/video_crosspost_cubit.dart';
import 'package:openvine/blocs/video_crosspost/video_crosspost_state.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/tiktok_review.dart';
import 'package:openvine/providers/auth_providers.dart';
import 'package:openvine/providers/crossposting_providers.dart';
import 'package:openvine/repositories/crossposting_repository.dart';
import 'package:openvine/services/crossposting_api_client.dart';
import 'package:openvine/services/nip98_auth_service.dart';
import 'package:openvine/widgets/crosspost_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:url_launcher_platform_interface/url_launcher_platform_interface.dart';
import 'package:visibility_detector/visibility_detector.dart';

import '../helpers/url_launcher_test_double.dart';

class _MockVideoCrosspostCubit extends MockCubit<VideoCrosspostState>
    implements VideoCrosspostCubit {}

class _MockCrosspostingApiClient extends Mock
    implements CrosspostingApiClient {}

class _MockNip98AuthService extends Mock implements Nip98AuthService {}

/// Copies [jobs] into new instances, like each decoded poll response.
List<CrosspostJob> _decoded(List<CrosspostJob> jobs) => [
  for (final job in jobs)
    CrosspostJob(
      id: job.id,
      platform: job.platform,
      status: job.status,
      externalPostUrl: job.externalPostUrl,
      errorCode: job.errorCode,
      errorMessage: job.errorMessage,
    ),
];

void main() {
  group('showCrosspostSheetForEvent', () {
    const eventId =
        'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb';
    const connection = CrosspostingConnection(
      id: 'connection-1',
      platform: CrosspostingPlatform.instagram,
      status: CrosspostingConnectionStatus.connected,
    );
    final l10n = lookupAppLocalizations(const Locale('en'));
    late _MockCrosspostingApiClient client;
    late ProviderContainer container;
    late Completer<List<CrosspostJob>> response;
    late bool sheetClosed;
    late int interactions;

    setUp(() {
      client = _MockCrosspostingApiClient();
      sheetClosed = false;
      interactions = 0;
      when(
        () => client.createCrossposts(
          eventId: eventId,
          platforms: ['instagram'],
        ),
      ).thenAnswer((_) => response.future);
      container = ProviderContainer(
        overrides: [
          crosspostingOwnerPubkeyProvider.overrideWithValue('a' * 64),
          crosspostingRepositoryProvider.overrideWithValue(
            CrosspostingRepository(client),
          ),
        ],
      );
    });

    tearDown(() => container.dispose());

    Future<void> openSheet(
      WidgetTester tester, {
      CrosspostingConnection target = connection,
      List<CrosspostingConnection> extra = const [],
    }) async {
      response = Completer<List<CrosspostJob>>();
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: Builder(
                builder: (context) => Column(
                  children: [
                    TextButton(
                      onPressed: () async {
                        await showCrosspostSheetForEvent(
                          context: context,
                          container: container,
                          eventId: eventId,
                          connections: [target, ...extra],
                        );
                        sheetClosed = true;
                      },
                      child: const Text('Open crosspost'),
                    ),
                    TextButton(
                      onPressed: () => interactions++,
                      child: const Text('Keep browsing'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open crosspost'));
      await tester.pumpAndSettle();
    }

    testWidgets(
      'opens review before submission and never posts on save or cancel',
      (tester) async {
        SharedPreferences.setMockInitialValues({});
        final interval = VisibilityDetectorController.instance.updateInterval;
        VisibilityDetectorController.instance.updateInterval = Duration.zero;
        addTearDown(
          () => VisibilityDetectorController.instance.updateInterval = interval,
        );
        const target = CrosspostingConnection(
          id: 'target',
          platform: CrosspostingPlatform.tiktok,
          status: CrosspostingConnectionStatus.connected,
        );
        final review = TikTokReview.parse(
          eventId,
          target.id,
          {
            'connectionId': target.id,
            'creatorInfo': {
              'creator_username': 'creator',
              'creator_nickname': 'Creator',
              'privacy_level_options': ['SELF_ONLY', 'PUBLIC_TO_EVERYONE'],
              'max_video_post_duration_sec': 60,
              'duet_disabled': false,
              'comment_disabled': false,
              'stitch_disabled': true,
            },
          },
          {
            'caption': 'original',
            'durationSeconds': 6,
            'mediaUrl': 'https://media.divine.video/test.mp4',
          },
        );
        when(() => client.reviewTikTok(eventId, target.id))
            .thenAnswer((_) async => review);
        await openSheet(tester, target: target);
        Future<void> tap(String text) async {
          final label = find.text(text);
          await tester.ensureVisible(label);
          await tester.pumpAndSettle();
          await tester.tap(label);
          await tester.pumpAndSettle();
        }

        await tap(l10n.tiktokReview);
        expect(find.text('Creator (@creator)'), findsOneWidget);
        await tester.enterText(find.byType(TextFormField), 'revised');
        await tap(l10n.tiktokSave);
        expect(find.text(l10n.tiktokSaved), findsOneWidget);
        await tap(l10n.commonCancel);
        await tap(l10n.tiktokReview);
        expect(find.text('revised'), findsOneWidget);
        final dropdown = find.byType(DropdownMenu<String>);
        DropdownMenu<String> visibility() =>
            tester.widget<DropdownMenu<String>>(dropdown);
        Future<void> choosePrivate() async {
          await tester.ensureVisible(dropdown);
          await tester.pumpAndSettle();
          await tester.tap(dropdown);
          await tester.pumpAndSettle();
          await tester.tap(find.text(l10n.tiktokOnlyMe).last);
          await tester.pumpAndSettle();
        }

        expect(visibility().initialSelection, isNull);
        await tap(l10n.tiktokCommercial);
        await tap(l10n.tiktokOtherBrand);
        expect(visibility().dropdownMenuEntries.first.enabled, isFalse);
        expect(visibility().dropdownMenuEntries.last.enabled, isTrue);
        await tap(l10n.tiktokOtherBrand);
        await choosePrivate();
        expect(visibility().initialSelection, 'SELF_ONLY');
        final branded = find.widgetWithText(
          CheckboxListTile,
          l10n.tiktokOtherBrand,
        );
        expect(tester.widget<CheckboxListTile>(branded).onChanged, isNull);
        expect(find.text(l10n.tiktokBrandedVisibility), findsOneWidget);
        await tap(l10n.tiktokCommercial);
        await tap(l10n.tiktokAgree);
        await tap(l10n.commonCancel);
        verify(() => client.reviewTikTok(eventId, target.id)).called(2);
        verifyNoMoreInteractions(client);
        when(
          () => client.createCrossposts(
            eventId: eventId,
            platforms: ['tiktok'],
            confirmation: any(named: 'confirmation'),
          ),
        ).thenAnswer(
          (_) async => const [
            CrosspostJob(
              id: 'job',
              platform: 'tiktok',
              status: CrosspostJobStatus.posted,
            ),
          ],
        );
        await tap(l10n.tiktokReview);
        expect(visibility().initialSelection, isNull);
        await choosePrivate();
        await tap(l10n.tiktokAgree);
        await tap(l10n.tiktokPost);
        final choice =
            verify(
                  () => client.createCrossposts(
                    eventId: eventId,
                    platforms: ['tiktok'],
                    confirmation: captureAny(named: 'confirmation'),
                  ),
                ).captured.single
                as TikTokConfirmation;
        expect(choice.options['confirmedCaption'], 'revised');
        expect(choice.options['privacyLevel'], 'SELF_ONLY');
        expect(sheetClosed, isTrue);
        expect(find.text(l10n.tiktokProcessing), findsOneWidget);
      },
    );

    testWidgets('a previously hidden account requires an explicit tap', (
      tester,
    ) async {
      const target = CrosspostingConnection(
        id: 'x-account',
        platform: CrosspostingPlatform.x,
        status: CrosspostingConnectionStatus.connected,
      );
      when(() => client.createCrossposts(eventId: eventId, platforms: ['x']))
          .thenAnswer(
            (_) async => const [
              CrosspostJob(
                id: 'job',
                platform: 'x',
                status: CrosspostJobStatus.failed,
                errorCode: 'provider_payment_required',
              ),
            ],
          );
      await openSheet(tester, target: target);
      await tester.tap(find.text(l10n.crosspostSubmit));
      await tester.pumpAndSettle();
      verifyZeroInteractions(client);
      await tester.tap(find.text('X'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.crosspostSubmit));
      await tester.pumpAndSettle();
      verify(() => client.createCrossposts(eventId: eventId, platforms: ['x']))
          .called(1);
      expect(
        find.text(
          l10n.crosspostPlatformFailure('X', l10n.crosspostProviderBilling),
        ),
        findsOneWidget,
      );
    });

    testWidgets('keeps all destinations reachable on short screens', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(375, 600));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await openSheet(
        tester,
        extra: [
          for (final platform in [
            CrosspostingPlatform.x,
            CrosspostingPlatform.tiktok,
            CrosspostingPlatform.youtube,
          ])
            CrosspostingConnection(
              id: platform.wireName,
              platform: platform,
              externalAccountId: 'channel',
              status: CrosspostingConnectionStatus.connected,
            ),
        ],
      );
      expect(tester.takeException(), isNull);
      final submit = find.text(l10n.tiktokReview);
      await tester.ensureVisible(submit);
      await tester.pumpAndSettle();
      expect(submit.hitTestable(), findsOneWidget);
    });

    testWidgets(
      'shows the channel and requires a fresh audience before submitting',
      (tester) async {
        const target = CrosspostingConnection(
          id: 'one',
          platform: CrosspostingPlatform.youtube,
          status: CrosspostingConnectionStatus.connected,
          externalAccountName: 'My channel',
          externalAccountId: 'channel',
        );
        const choice = (
          eventId: eventId,
          connectionId: 'one',
          channelId: 'channel',
          audience: YouTubeAudience.unlisted,
        );
        when(
          () => client.createCrossposts(
            eventId: eventId,
            platforms: ['youtube'],
            youtube: choice,
          ),
        ).thenAnswer(
          (_) async => [
            CrosspostJob.fromJson({
              'id': 'job',
              'platform': 'youtube',
              'status': 'posted',
              'youtubePrivacyStatus': 'public',
            }),
          ],
        );
        await openSheet(tester, target: target);
        expect(find.textContaining('My channel (channel)'), findsOneWidget);
        await tester.tap(find.text(l10n.crosspostSubmit));
        await tester.pumpAndSettle();
        verifyZeroInteractions(client);
        Future<void> choose() async {
          await tester.tap(find.byType(DropdownMenu<YouTubeAudience>));
          await tester.pumpAndSettle();
          await tester.tap(find.text(l10n.crosspostUnlisted).last);
          await tester.pumpAndSettle();
        }

        await choose();
        for (var i = 0; i < 2; i++) {
          await tester.tap(find.text('YouTube'));
          await tester.pumpAndSettle();
        }
        await tester.tap(find.text(l10n.crosspostSubmit));
        await tester.pumpAndSettle();
        verifyZeroInteractions(client);
        await choose();
        await tester.tap(find.text(l10n.crosspostSubmit));
        await tester.pumpAndSettle();
        verify(
          () => client.createCrossposts(
            eventId: eventId,
            platforms: ['youtube'],
            youtube: choice,
          ),
        ).called(1);
        expect(find.text(l10n.crosspostAudienceMismatch), findsOneWidget);
        expect(sheetClosed, isTrue);
      },
    );

    testWidgets('dismisses and acknowledges before the request completes', (
      tester,
    ) async {
      await openSheet(tester);
      await tester.tap(find.text(l10n.crosspostSubmit));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();

      // The request is still in flight while the sheet is already gone.
      verify(
        () => client.createCrossposts(
          eventId: eventId,
          platforms: ['instagram'],
        ),
      ).called(1);
      expect(sheetClosed, isTrue);
      expect(find.byType(CrosspostSheetView), findsNothing);
      expect(find.text(l10n.crosspostStarted), findsOneWidget);
      await tester.tap(find.text('Keep browsing'));
      await tester.pump();
      expect(interactions, 1);

      response.complete(const [
        CrosspostJob(
          id: 'job-1',
          platform: 'instagram',
          status: CrosspostJobStatus.queued,
        ),
      ]);
      when(() => client.getCrossposts(eventId: eventId)).thenAnswer(
        (_) async => const [
          CrosspostJob(
            id: 'job-1',
            platform: 'instagram',
            status: CrosspostJobStatus.posted,
          ),
        ],
      );
      await tester.pump();
      await tester.pump(const Duration(seconds: 4));
      expect(tester.takeException(), isNull);
      verify(() => client.getCrossposts(eventId: eventId)).called(1);
    });

    testWidgets('reports a platform failure while another job is pending', (
      tester,
    ) async {
      await openSheet(tester);
      await tester.tap(find.text(l10n.crosspostSubmit));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(sheetClosed, isTrue);
      const jobs = [
        CrosspostJob(
          id: 'job-1',
          platform: 'instagram',
          status: CrosspostJobStatus.failed,
          errorCode: 'not_eligible',
        ),
        CrosspostJob(
          id: 'job-2',
          platform: 'tiktok',
          status: CrosspostJobStatus.processing,
        ),
      ];
      // Each poll decodes new job objects, as the API client does, so every
      // poll emits a state and only the notified-job set prevents a repeat.
      when(() => client.getCrossposts(eventId: eventId)).thenAnswer(
        (_) async => _decoded(jobs),
      );
      response.complete(jobs);
      await tester.pumpAndSettle();
      expect(
        find.text(
          l10n.crosspostPlatformFailure(
            'Instagram',
            l10n.crosspostErrorNotEligible,
          ),
        ),
        findsOneWidget,
      );
      await tester.tap(find.text('Keep browsing'));
      expect(interactions, 1);
      await tester.pump(const Duration(seconds: 5));
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(SnackBar), findsNothing);
      // The same failed job must not produce another notification each poll.
      await tester.pump(const Duration(seconds: 3));
      await tester.pump();
      expect(find.byType(SnackBar), findsNothing);
      when(() => client.getCrossposts(eventId: eventId)).thenAnswer(
        (_) async => _decoded([
          jobs.first,
          const CrosspostJob(
            id: 'job-2',
            platform: 'tiktok',
            status: CrosspostJobStatus.failed,
            errorCode: 'not_owner',
          ),
        ]),
      );
      await tester.pump(const Duration(seconds: 3));
      await tester.pump();
      expect(
        find.text(
          l10n.crosspostPlatformFailure('TikTok', l10n.crosspostErrorNotOwner),
        ),
        findsOneWidget,
      );
    });

    testWidgets('prompts to reconnect a needs-reauth job once', (
      tester,
    ) async {
      await openSheet(tester);
      await tester.tap(find.text(l10n.crosspostSubmit));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      const jobs = [
        CrosspostJob(
          id: 'job-1',
          platform: 'instagram',
          status: CrosspostJobStatus.needsReauth,
        ),
        CrosspostJob(
          id: 'job-2',
          platform: 'tiktok',
          status: CrosspostJobStatus.processing,
        ),
      ];
      when(() => client.getCrossposts(eventId: eventId)).thenAnswer(
        (_) async => _decoded(jobs),
      );
      response.complete(jobs);
      await tester.pumpAndSettle();
      expect(
        find.text(l10n.crosspostReconnectPrompt('Instagram')),
        findsOneWidget,
      );
      await tester.pump(const Duration(seconds: 5));
      await tester.pump(const Duration(seconds: 1));
      expect(find.byType(SnackBar), findsNothing);
      await tester.pump(const Duration(seconds: 3));
      await tester.pump();
      verify(
        () => client.getCrossposts(eventId: eventId),
      ).called(greaterThan(1));
      expect(find.byType(SnackBar), findsNothing);
      // Settle the pending job so polling stops before the test ends.
      when(() => client.getCrossposts(eventId: eventId)).thenAnswer(
        (_) async => _decoded([
          jobs.first,
          const CrosspostJob(
            id: 'job-2',
            platform: 'tiktok',
            status: CrosspostJobStatus.posted,
          ),
        ]),
      );
      await tester.pump(const Duration(seconds: 3));
      await tester.pump();
    });

    testWidgets('reports an unexpected failure without blaming the network', (
      tester,
    ) async {
      await openSheet(tester);
      await tester.tap(find.text(l10n.crosspostSubmit));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(sheetClosed, isTrue);

      response.completeError(const FormatException('unexpected job shape'));
      await tester.pump();
      // The queue's subscription cancel completes in the root zone, which
      // the fake clock does not drive.
      await tester.runAsync(() async {});
      await tester.pumpAndSettle();

      expect(find.text(l10n.crosspostFailedGeneric), findsOneWidget);
      expect(find.text(l10n.crosspostErrorNetwork), findsNothing);
    });

    testWidgets('reports a retry that cannot sign as a generic failure', (
      tester,
    ) async {
      await openSheet(tester);
      // The first attempt follows the tap and may prompt; the retry for a
      // source that is not indexed yet runs in the background and may not.
      when(
        () => client.createCrossposts(
          eventId: eventId,
          platforms: ['instagram'],
        ),
      ).thenThrow(
        const CrosspostingApiException(
          'Not indexed',
          statusCode: 404,
          code: 'not_found',
        ),
      );
      when(
        () => client.createCrossposts(
          eventId: eventId,
          platforms: ['instagram'],
          allowUserInteraction: false,
        ),
      ).thenThrow(const CrosspostingPassiveSigningUnavailable());
      await tester.tap(find.text(l10n.crosspostSubmit));
      await tester.pump();
      await tester.pump(const Duration(seconds: 2));
      await tester.pump();
      await tester.runAsync(() async {});
      await tester.pumpAndSettle();

      verify(
        () => client.createCrossposts(
          eventId: eventId,
          platforms: ['instagram'],
          allowUserInteraction: false,
        ),
      ).called(1);
      expect(find.text(l10n.crosspostFailedGeneric), findsOneWidget);
      expect(find.text(l10n.crosspostErrorUnauthorized), findsNothing);
      expect(find.text(l10n.crosspostErrorNetwork), findsNothing);
    });

    testWidgets('closes the sheet, not the page under it, from a tab', (
      tester,
    ) async {
      response = Completer<List<CrosspostJob>>();
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              // A tab keeps its own navigator; the sheet opens above it on
              // the root navigator.
              body: Navigator(
                onGenerateInitialRoutes: (_, _) => [
                  MaterialPageRoute<void>(
                    builder: (_) => const Text('Tab root'),
                  ),
                  MaterialPageRoute<void>(
                    builder: (context) => TextButton(
                      onPressed: () => showCrosspostSheetForEvent(
                        context: context,
                        container: container,
                        eventId: eventId,
                        connections: [connection],
                      ),
                      child: const Text('Open crosspost'),
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open crosspost'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.crosspostSubmit));
      await tester.pumpAndSettle();

      expect(find.byType(CrosspostSheetView), findsNothing);
      expect(find.text('Open crosspost'), findsOneWidget);
      response.complete(const []);
      await tester.pumpAndSettle();
    });

    testWidgets('reports a background submission failure after dismissal', (
      tester,
    ) async {
      await openSheet(tester);
      await tester.tap(find.text(l10n.crosspostSubmit));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      await tester.pump();
      expect(sheetClosed, isTrue);

      response.completeError(
        const CrosspostingApiException(
          'Not eligible',
          statusCode: 422,
          code: 'not_eligible',
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(l10n.crosspostErrorNotEligible), findsOneWidget);
      expect(find.byType(CrosspostSheetView), findsNothing);
    });
  });

  group('showCrosspostSheetForEvent after sign-out', () {
    const eventId =
        'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb';
    const ownerPubkey =
        'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
    const connection = CrosspostingConnection(
      id: 'connection-1',
      platform: CrosspostingPlatform.instagram,
      status: CrosspostingConnectionStatus.connected,
    );
    final l10n = lookupAppLocalizations(const Locale('en'));
    late _MockCrosspostingApiClient client;
    late StateProvider<String?> owner;
    late ProviderContainer container;

    setUp(() {
      client = _MockCrosspostingApiClient();
      final signedOutClient = _MockCrosspostingApiClient();
      owner = StateProvider<String?>((_) => ownerPubkey);
      container = ProviderContainer(
        overrides: [
          nip98AuthServiceProvider.overrideWithValue(_MockNip98AuthService()),
          crosspostingOwnerPubkeyProvider.overrideWith(
            (ref) => ref.watch(owner),
          ),
          crosspostingApiClientFactoryProvider.overrideWithValue(
            ({required nip98AuthService, required ownerPubkey}) =>
                ownerPubkey == null ? signedOutClient : client,
          ),
        ],
      );
    });

    tearDown(() => container.dispose());

    Future<void> submitFromSheet(WidgetTester tester) async {
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: Builder(
                builder: (context) => TextButton(
                  onPressed: () => showCrosspostSheetForEvent(
                    context: context,
                    container: container,
                    eventId: eventId,
                    connections: [connection],
                  ),
                  child: const Text('Open crosspost'),
                ),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('Open crosspost'));
      await tester.pumpAndSettle();
      await tester.tap(find.text(l10n.crosspostSubmit));
      await tester.pumpAndSettle();
    }

    testWidgets('stops retrying a source that is not indexed yet', (
      tester,
    ) async {
      var attempts = 0;
      when(
        () => client.createCrossposts(
          eventId: eventId,
          platforms: ['instagram'],
        ),
      ).thenAnswer((_) async {
        attempts++;
        throw const CrosspostingApiException(
          'Not indexed',
          statusCode: 404,
          code: 'not_found',
        );
      });
      await submitFromSheet(tester);
      expect(attempts, 1);

      container.read(owner.notifier).state = null;
      for (var i = 0; i < 40; i++) {
        await tester.pump(const Duration(seconds: 2));
      }

      expect(attempts, 1);
      expect(find.text(l10n.crosspostErrorNetwork), findsNothing);
    });

    testWidgets('stops polling the submitted jobs', (tester) async {
      var polls = 0;
      when(
        () => client.createCrossposts(
          eventId: eventId,
          platforms: ['instagram'],
        ),
      ).thenAnswer(
        (_) async => const [
          CrosspostJob(
            id: 'job-1',
            platform: 'instagram',
            status: CrosspostJobStatus.queued,
          ),
        ],
      );
      when(() => client.getCrossposts(eventId: eventId)).thenAnswer((_) async {
        polls++;
        return _decoded(const [
          CrosspostJob(
            id: 'job-1',
            platform: 'instagram',
            status: CrosspostJobStatus.processing,
          ),
        ]);
      });
      await submitFromSheet(tester);
      await tester.pump(const Duration(seconds: 3));
      await tester.pump();
      expect(polls, 1);

      container.read(owner.notifier).state = null;
      for (var i = 0; i < 10; i++) {
        await tester.pump(const Duration(seconds: 3));
      }

      expect(polls, 1);
    });
  });

  group(CrosspostSheetView, () {
    late _MockVideoCrosspostCubit cubit;

    final l10n = lookupAppLocalizations(const Locale('en'));

    const instagramConnection = CrosspostingConnection(
      id: 'conn-1',
      platform: CrosspostingPlatform.instagram,
      status: CrosspostingConnectionStatus.connected,
      externalAccountName: 'divine.creator',
    );

    setUp(() {
      cubit = _MockVideoCrosspostCubit();
    });

    Future<void> pumpSheet(WidgetTester tester) {
      return tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: BlocProvider<VideoCrosspostCubit>.value(
              value: cubit,
              child: const CrosspostSheetView(),
            ),
          ),
        ),
      );
    }

    testWidgets('renders connected platform with account name and submits '
        'on tap', (tester) async {
      when(() => cubit.state).thenReturn(
        const VideoCrosspostState(
          status: VideoCrosspostStatus.ready,
          connections: [instagramConnection],
          selectedPlatforms: {'instagram'},
        ),
      );
      when(() => cubit.submit()).thenAnswer((_) async {});

      await pumpSheet(tester);

      expect(find.text('Instagram'), findsOneWidget);
      expect(find.text('divine.creator'), findsOneWidget);

      await tester.tap(find.text(l10n.crosspostSubmit));
      await tester.pump();

      verify(() => cubit.submit()).called(1);
    });

    testWidgets('toggles a platform when its row is tapped', (tester) async {
      when(() => cubit.state).thenReturn(
        const VideoCrosspostState(
          status: VideoCrosspostStatus.ready,
          connections: [instagramConnection],
          selectedPlatforms: {'instagram'},
        ),
      );

      await pumpSheet(tester);
      await tester.tap(find.text('Instagram'));
      await tester.pump();

      verify(() => cubit.togglePlatform('instagram')).called(1);
    });

    testWidgets('shows progress and queued label while polling', (
      tester,
    ) async {
      when(() => cubit.state).thenReturn(
        const VideoCrosspostState(
          status: VideoCrosspostStatus.polling,
          jobs: [
            CrosspostJob(
              id: 'job-1',
              platform: 'instagram',
              status: CrosspostJobStatus.queued,
            ),
          ],
        ),
      );

      await pumpSheet(tester);

      expect(find.byType(CircularProgressIndicator), findsOneWidget);
      expect(find.text(l10n.crosspostStatusQueued), findsOneWidget);
    });

    testWidgets('shows tappable permalink for a posted job', (tester) async {
      when(() => cubit.state).thenReturn(
        const VideoCrosspostState(
          status: VideoCrosspostStatus.finished,
          jobs: [
            CrosspostJob(
              id: 'job-1',
              platform: 'instagram',
              status: CrosspostJobStatus.posted,
              externalPostUrl: 'https://www.instagram.com/reel/abc/',
            ),
          ],
        ),
      );

      await pumpSheet(tester);

      expect(find.text(l10n.crosspostStatusPosted), findsOneWidget);
      expect(find.text(l10n.crosspostViewPost), findsOneWidget);
    });

    testWidgets('says so when no app can open the posted permalink', (
      tester,
    ) async {
      final originalPlatform = UrlLauncherPlatform.instance;
      addTearDown(() => UrlLauncherPlatform.instance = originalPlatform);
      UrlLauncherPlatform.instance = UrlLauncherTestDouble(
        launchError: PlatformException(code: 'ACTIVITY_NOT_FOUND'),
      );
      when(() => cubit.state).thenReturn(
        const VideoCrosspostState(
          status: VideoCrosspostStatus.finished,
          jobs: [
            CrosspostJob(
              id: 'job-1',
              platform: 'instagram',
              status: CrosspostJobStatus.posted,
              externalPostUrl: 'https://www.instagram.com/reel/abc/',
            ),
          ],
        ),
      );
      await pumpSheet(tester);

      await tester.tap(find.text(l10n.crosspostViewPost));
      await tester.pump();

      expect(find.text(l10n.profileCouldNotOpenWebsite), findsOneWidget);
    });

    testWidgets('shows localized generic text for an unmapped failed job', (
      tester,
    ) async {
      when(() => cubit.state).thenReturn(
        const VideoCrosspostState(
          status: VideoCrosspostStatus.finished,
          jobs: [
            CrosspostJob(
              id: 'job-1',
              platform: 'instagram',
              status: CrosspostJobStatus.failed,
              errorCode: 'media_rejected',
              errorMessage: 'Instagram rejected the media',
            ),
          ],
        ),
      );

      await pumpSheet(tester);

      expect(find.text(l10n.crosspostStatusFailed), findsOneWidget);
      expect(find.text(l10n.crosspostFailedGeneric), findsOneWidget);
      expect(find.text('Instagram rejected the media'), findsNothing);
    });

    testWidgets('shows localized text for a mapped failed job', (tester) async {
      when(() => cubit.state).thenReturn(
        const VideoCrosspostState(
          status: VideoCrosspostStatus.finished,
          jobs: [
            CrosspostJob(
              id: 'job-1',
              platform: 'instagram',
              status: CrosspostJobStatus.failed,
              errorCode: 'not_eligible',
              errorMessage: 'Server copy must not render',
            ),
          ],
        ),
      );

      await pumpSheet(tester);

      expect(find.text(l10n.crosspostErrorNotEligible), findsOneWidget);
      expect(find.text('Server copy must not render'), findsNothing);
    });

    testWidgets('prompts to reconnect on a needs_reauth job', (tester) async {
      when(() => cubit.state).thenReturn(
        const VideoCrosspostState(
          status: VideoCrosspostStatus.finished,
          jobs: [
            CrosspostJob(
              id: 'job-1',
              platform: 'instagram',
              status: CrosspostJobStatus.needsReauth,
              errorCode: 'needs_reauth',
            ),
          ],
        ),
      );

      await pumpSheet(tester);

      expect(
        find.text(l10n.crosspostReconnectPrompt('Instagram')),
        findsOneWidget,
      );
      expect(find.text(l10n.crosspostReconnect), findsOneWidget);
    });

    testWidgets('reconnect runs the supplied callback', (tester) async {
      var reconnected = false;
      when(() => cubit.state).thenReturn(
        const VideoCrosspostState(
          status: VideoCrosspostStatus.finished,
          jobs: [
            CrosspostJob(
              id: 'job-1',
              platform: 'instagram',
              status: CrosspostJobStatus.needsReauth,
            ),
          ],
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: BlocProvider<VideoCrosspostCubit>.value(
              value: cubit,
              child: CrosspostSheetView(onReconnect: () => reconnected = true),
            ),
          ),
        ),
      );

      await tester.tap(find.text(l10n.crosspostReconnect));
      await tester.pump();

      expect(reconnected, isTrue);
    });

    testWidgets('shows still-working note when polling timed out', (
      tester,
    ) async {
      when(() => cubit.state).thenReturn(
        const VideoCrosspostState(
          status: VideoCrosspostStatus.finished,
          pollTimedOut: true,
          jobs: [
            CrosspostJob(
              id: 'job-1',
              platform: 'instagram',
              status: CrosspostJobStatus.processing,
            ),
          ],
        ),
      );

      await pumpSheet(tester);

      expect(find.text(l10n.crosspostStillWorking), findsOneWidget);
    });

    testWidgets('shows mapped error copy after a failed submit', (
      tester,
    ) async {
      when(() => cubit.state).thenReturn(
        const VideoCrosspostState(
          status: VideoCrosspostStatus.submitFailed,
          connections: [instagramConnection],
          selectedPlatforms: {'instagram'},
          submitError: VideoCrosspostSubmitError.notEligible,
        ),
      );

      await pumpSheet(tester);

      expect(find.text(l10n.crosspostErrorNotEligible), findsOneWidget);
    });

    testWidgets('shows reconnect copy after unauthorized submit', (
      tester,
    ) async {
      when(() => cubit.state).thenReturn(
        const VideoCrosspostState(
          status: VideoCrosspostStatus.submitFailed,
          connections: [instagramConnection],
          selectedPlatforms: {'instagram'},
          submitError: VideoCrosspostSubmitError.unauthorized,
        ),
      );

      await pumpSheet(tester);

      expect(find.text(l10n.crosspostErrorUnauthorized), findsOneWidget);
    });
  });
}
