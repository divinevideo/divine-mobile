import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart'
    show
        AudioEvent,
        AudioExternalSource,
        AudioLicenseMetadata,
        ClipSourceCredit,
        CuratedList,
        VineSound;
import 'package:openvine/collab_room/collab_room_providers.dart';
import 'package:openvine/constants/video_editor_constants.dart';
import 'package:openvine/features/feature_flags/models/feature_flag.dart';
import 'package:openvine/features/feature_flags/providers/feature_flag_providers.dart';
import 'package:openvine/features/publishing_ideas/publishing_ideas.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/clip_manager_state.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/video_editor/video_editor_provider_state.dart';
import 'package:openvine/models/video_reply_context.dart';
import 'package:openvine/models/video_series_part.dart';
import 'package:openvine/models/video_series_selection.dart';
import 'package:openvine/providers/auth_providers.dart';
import 'package:openvine/providers/clip_manager_provider.dart';
import 'package:openvine/providers/only_me_uploads_provider.dart';
import 'package:openvine/providers/repository_providers.dart';
import 'package:openvine/providers/video_editor_provider.dart';
import 'package:openvine/providers/video_reply_context_provider.dart';
import 'package:openvine/widgets/video_metadata/modes/classic/video_metadata_classic_bottom_bar.dart';
import 'package:openvine/widgets/video_metadata/video_metadata_caption_field.dart';
import 'package:openvine/widgets/video_metadata/video_metadata_clip_credits.dart';
import 'package:openvine/widgets/video_metadata/video_metadata_collaborators_input.dart';
import 'package:openvine/widgets/video_metadata/video_metadata_content_warning_selector.dart';
import 'package:openvine/widgets/video_metadata/video_metadata_expiration_selector.dart';
import 'package:openvine/widgets/video_metadata/video_metadata_field_icon.dart';
import 'package:openvine/widgets/video_metadata/video_metadata_form_fields.dart';
import 'package:openvine/widgets/video_metadata/video_metadata_inspired_by_input.dart';
import 'package:openvine/widgets/video_metadata/video_metadata_series_selector.dart';
import 'package:openvine/widgets/video_metadata/video_metadata_tags_selector.dart';

import 'package:pro_image_editor/pro_image_editor.dart';
import 'package:pro_video_editor/pro_video_editor.dart';
import 'package:publishing_suggestions/publishing_suggestions.dart';

import '../../helpers/test_provider_overrides.dart';

void main() {
  group(VideoMetadataFormFields, () {
    Widget buildWidget({
      VideoEditorProviderState? state,
      VideoEditorNotifier? editor,
      bool enableTags = true,
      bool enableExpiration = true,
      bool enableContentWarning = true,
      bool enableCollaborators = true,
      bool enableInspiredBy = true,
      bool enableSchedule = true,
      bool enableSeries = true,
      int seriesPartIndex = 0,
      bool enableIdeas = false,
      bool publishingIdeasEnabled = false,
      bool videoSeriesEnabled = false,
      bool seriesPlayerEnabled = true,
      bool sixtySecondRecording = false,
      VideoReplyContext? replyContext,
      String? collabRoomId,
      List<ClipSourceCredit> clipCredits = const [],
      bool onlyMeUploads = false,
    }) {
      return ProviderScope(
        overrides: [
          onlyMeUploadsProvider.overrideWithValue(onlyMeUploads),
          authServiceProvider.overrideWithValue(
            createMockAuthService(currentPublicKeyHex: _viewer),
          ),
          videoEditorProvider.overrideWith(
            () =>
                editor ??
                _MockVideoEditorNotifier(
                  state ?? VideoEditorProviderState(),
                  clipCredits: clipCredits,
                ),
          ),
          isFeatureEnabledProvider(
            FeatureFlag.publishingIdeas,
          ).overrideWithValue(publishingIdeasEnabled),
          clipManagerProvider.overrideWith(
            () => _IdeasClipManager(sixtySeconds: sixtySecondRecording),
          ),
          isFeatureEnabledProvider(
            FeatureFlag.videoSeries,
          ).overrideWithValue(videoSeriesEnabled),
          isFeatureEnabledProvider(
            FeatureFlag.seriesPlayer,
          ).overrideWithValue(seriesPlayerEnabled),
          curatedListsStateProvider.overrideWith(_NoListsState.new),
          videoReplyContextProvider.overrideWith(
            () => _TestVideoReplyContextNotifier(replyContext),
          ),
          collabRoomPostProvider.overrideWith(
            () => _TestCollabRoomPostNotifier(collabRoomId),
          ),
        ],
        child: MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: SingleChildScrollView(
              child: VideoMetadataFormFields(
                enableTags: enableTags,
                enableExpiration: enableExpiration,
                enableContentWarning: enableContentWarning,
                enableCollaborators: enableCollaborators,
                enableInspiredBy: enableInspiredBy,
                enableSchedule: enableSchedule,
                enableSeries: enableSeries,
                seriesPartIndex: seriesPartIndex,
                enableIdeas: enableIdeas,
              ),
            ),
          ),
        ),
      );
    }

    testWidgets('renders $VideoMetadataFormFields', (tester) async {
      await tester.pumpWidget(buildWidget());
      await tester.pumpAndSettle();

      expect(find.byType(VideoMetadataFormFields), findsOneWidget);
    });

    testWidgets('starts every field with an icon of its own', (tester) async {
      tester.view.physicalSize = const Size(400, 1600);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);

      List<DivineIconName> fieldIcons() => tester
          .widgetList<VideoMetadataFieldIcon>(
            find.byType(VideoMetadataFieldIcon),
          )
          .map((fieldIcon) => fieldIcon.icon)
          .toList();
      Set<double> iconColumns() => {
        for (final element in find.byType(VideoMetadataFieldIcon).evaluate())
          tester.getCenter(find.byWidget(element.widget)).dx,
      };

      // A reply has no series or post time, so it takes two forms to see
      // every field.
      await tester.pumpWidget(buildWidget(videoSeriesEnabled: true));
      await tester.pumpAndSettle();
      expect(fieldIcons(), [
        DivineIconName.textT,
        DivineIconName.textAlignLeft,
        DivineIconName.queue,
        DivineIconName.hash,
        DivineIconName.hourglass,
        DivineIconName.calendar,
        DivineIconName.userPlus,
        DivineIconName.lightbulb,
        DivineIconName.warning,
        DivineIconName.musicNote,
        DivineIconName.filmSlate,
      ]);
      expect(iconColumns(), hasLength(1));

      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pumpWidget(
        buildWidget(
          replyContext: const VideoReplyContext(
            rootEventId: 'root-id',
            rootEventKind: 34236,
            rootAuthorPubkey: 'root-author',
          ),
        ),
      );
      await tester.pumpAndSettle();
      expect(fieldIcons().last, DivineIconName.houseSimple);
      expect(iconColumns(), hasLength(1));
    });

    testWidgets('lines a clip credit up with the text of the fields', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildWidget(
          clipCredits: const [ClipSourceCredit(authorPubkey: _author)],
        ),
      );
      await tester.pumpAndSettle();
      final l10n = lookupAppLocalizations(const Locale('en'));

      expect(
        tester.getTopLeft(find.textContaining('Uses a clip from')).dx,
        tester.getTopLeft(find.text(l10n.videoMetadataVideoReuseTitle)).dx,
      );
    });

    testWidgets('a tap on the icon of a text field starts typing', (
      tester,
    ) async {
      await tester.pumpWidget(buildWidget());
      await tester.pumpAndSettle();
      final l10n = lookupAppLocalizations(const Locale('en'));

      for (final (icon, label) in [
        (DivineIconName.textT, l10n.videoMetadataTitleLabel),
        (DivineIconName.textAlignLeft, l10n.videoMetadataDescriptionLabel),
      ]) {
        final field = find.byWidgetPredicate(
          (w) => w is DivineTextField && w.labelText == label,
        );
        FocusNode? focusNode() =>
            tester.widget<DivineTextField>(field).focusNode;
        expect(focusNode()?.hasFocus, isFalse);

        await tester.tap(
          find.byWidgetPredicate(
            (w) => w is VideoMetadataFieldIcon && w.icon == icon,
          ),
        );
        await tester.pump();

        expect(focusNode()?.hasFocus, isTrue);
      }
    });

    testWidgets('Only me hides posting options until Everyone is chosen', (
      tester,
    ) async {
      final l10n = lookupAppLocalizations(const Locale('en'));
      await tester.pumpWidget(buildWidget(videoSeriesEnabled: true));
      await tester.pumpAndSettle();
      expect(find.text(l10n.videoAudienceLocalHelp), findsNothing);
      expect(find.text(l10n.videoMetadataScheduleLabel), findsOneWidget);

      final local = find.text(l10n.videoAudienceOnlyMe);
      await tester.ensureVisible(local);
      await tester.pumpAndSettle();
      await tester.tap(local);
      await tester.pumpAndSettle();
      expect(find.text(l10n.videoAudienceLocalHelp), findsOneWidget);
      expect(find.text(l10n.videoMetadataScheduleLabel), findsNothing);
      expect(find.byType(VideoMetadataSeriesSelector), findsNothing);

      await tester.tap(find.text(l10n.videoAudienceEveryone));
      await tester.pumpAndSettle();
      expect(find.text(l10n.videoAudienceLocalHelp), findsNothing);
      expect(find.text(l10n.videoMetadataScheduleLabel), findsOneWidget);
    });

    testWidgets('Only me says that it uploads where it does', (tester) async {
      final l10n = lookupAppLocalizations(const Locale('en'));
      await tester.pumpWidget(
        buildWidget(
          state: VideoEditorProviderState(localOnly: true),
          onlyMeUploads: true,
        ),
      );
      await tester.pumpAndSettle();

      expect(find.text(l10n.videoAudiencePrivateHelp), findsOneWidget);
      expect(find.text(l10n.videoAudienceLocalHelp), findsNothing);
      // Nobody else sees the post, so there is no time to post it at.
      expect(find.text(l10n.videoMetadataScheduleLabel), findsNothing);
    });

    testWidgets('cannot offer local-only for a partly published series', (
      tester,
    ) async {
      final l10n = lookupAppLocalizations(const Locale('en'));
      await tester.pumpWidget(
        buildWidget(
          state: VideoEditorProviderState(seriesPartsPublished: 1),
          sixtySecondRecording: true,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(l10n.videoAudienceOnlyMe), findsNothing);
    });

    testWidgets('renders Title text field', (tester) async {
      await tester.pumpWidget(buildWidget());
      await tester.pumpAndSettle();

      expect(
        find.byWidgetPredicate(
          (w) => w is DivineTextField && w.labelText == 'Title',
        ),
        findsOneWidget,
      );
    });

    testWidgets('renders Description text field', (tester) async {
      await tester.pumpWidget(buildWidget());
      await tester.pumpAndSettle();

      expect(
        find.byWidgetPredicate(
          (w) => w is DivineTextField && w.labelText == 'Description',
        ),
        findsOneWidget,
      );
    });

    testWidgets('updates title via provider on text change', (tester) async {
      late _MockVideoEditorNotifier mockNotifier;

      mockNotifier = _MockVideoEditorNotifier(VideoEditorProviderState());

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authServiceProvider.overrideWithValue(createMockAuthService()),
            videoEditorProvider.overrideWith(() => mockNotifier),
            isFeatureEnabledProvider(
              FeatureFlag.videoSeries,
            ).overrideWithValue(false),
          ],
          child: const MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: SingleChildScrollView(child: VideoMetadataFormFields()),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final titleField = find.byWidgetPredicate(
        (w) => w is DivineTextField && w.labelText == 'Title',
      );
      await tester.enterText(titleField, 'My Video');
      await tester.pumpAndSettle();

      expect(mockNotifier.lastTitle, equals('My Video'));
    });

    testWidgets('updates description via provider on text change', (
      tester,
    ) async {
      late _MockVideoEditorNotifier mockNotifier;

      mockNotifier = _MockVideoEditorNotifier(VideoEditorProviderState());

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authServiceProvider.overrideWithValue(createMockAuthService()),
            videoEditorProvider.overrideWith(() => mockNotifier),
            isFeatureEnabledProvider(
              FeatureFlag.videoSeries,
            ).overrideWithValue(false),
          ],
          child: const MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: SingleChildScrollView(child: VideoMetadataFormFields()),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final descField = find.byWidgetPredicate(
        (w) => w is DivineTextField && w.labelText == 'Description',
      );
      await tester.enterText(descField, 'A description');
      await tester.pumpAndSettle();

      expect(mockNotifier.lastDescription, equals('A description'));
    });

    group('series part', () {
      final state = VideoEditorProviderState(
        title: 'Summit day',
        description: 'The whole climb',
        seriesParts: const {
          1: VideoSeriesPartDetails(title: 'The climb'),
          2: VideoSeriesPartDetails(description: 'Made it'),
        },
      );

      Future<_MockVideoEditorNotifier> pumpPart(
        WidgetTester tester,
        ValueNotifier<int> partIndex,
      ) async {
        final notifier = _MockVideoEditorNotifier(state);
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authServiceProvider.overrideWithValue(createMockAuthService()),
              videoEditorProvider.overrideWith(() => notifier),
              isFeatureEnabledProvider(
                FeatureFlag.videoSeries,
              ).overrideWithValue(false),
            ],
            child: MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: SingleChildScrollView(
                  child: ValueListenableBuilder<int>(
                    valueListenable: partIndex,
                    builder: (_, index, _) =>
                        VideoMetadataFormFields(seriesPartIndex: index),
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
        return notifier;
      }

      Finder field(String label) => find.byWidgetPredicate(
        (w) => w is DivineTextField && w.labelText == label,
      );

      String textOf(WidgetTester tester, String label) =>
          tester.widget<DivineTextField>(field(label)).controller!.text;

      testWidgets('undoing an idea leaves the next episode open', (
        tester,
      ) async {
        final editor = _RealMetadataVideoEditorNotifier(state);
        Widget episode(int index) => buildWidget(
          editor: editor,
          seriesPartIndex: index,
          enableIdeas: true,
          publishingIdeasEnabled: true,
          sixtySecondRecording: true,
        );
        await tester.pumpWidget(episode(0));
        await tester.pumpAndSettle();
        tester
            .widget<PublishingIdeas>(find.byType(PublishingIdeas))
            .onApply(
              const PublishingIdea(title: 'Peak', description: 'View'),
              IdeaField.both,
            );
        await tester.pumpAndSettle();
        expect(textOf(tester, 'Title'), 'Peak');
        await tester.pumpWidget(episode(1));
        await tester.pumpAndSettle();
        expect(textOf(tester, 'Title'), 'The climb');
        final l10n = lookupAppLocalizations(const Locale('en'));
        await tester.tap(find.text(l10n.ideasUndo));
        await tester.pumpAndSettle();
        expect(textOf(tester, 'Title'), 'The climb');
        expect(textOf(tester, 'Description'), isEmpty);
        await tester.pumpWidget(episode(0));
        await tester.pumpAndSettle();
        expect(textOf(tester, 'Title'), 'Summit day');
        expect(textOf(tester, 'Description'), 'The whole climb');
      });

      testWidgets('shows the text of the open part', (tester) async {
        final partIndex = ValueNotifier(1);
        addTearDown(partIndex.dispose);
        await pumpPart(tester, partIndex);

        expect(textOf(tester, 'Title'), equals('The climb'));
        expect(textOf(tester, 'Description'), isEmpty);

        partIndex.value = 2;
        await tester.pumpAndSettle();
        expect(textOf(tester, 'Title'), isEmpty);
        expect(textOf(tester, 'Description'), equals('Made it'));

        partIndex.value = 0;
        await tester.pumpAndSettle();
        expect(textOf(tester, 'Title'), equals('Summit day'));
        expect(textOf(tester, 'Description'), equals('The whole climb'));
      });

      testWidgets("leaves a later part's empty field empty", (tester) async {
        final partIndex = ValueNotifier(2);
        addTearDown(partIndex.dispose);
        await pumpPart(tester, partIndex);

        expect(textOf(tester, 'Title'), isEmpty);
        expect(find.text('Summit day'), findsNothing);

        partIndex.value = 1;
        await tester.pumpAndSettle();
        expect(textOf(tester, 'Description'), isEmpty);
        expect(find.text('The whole climb'), findsNothing);
      });

      testWidgets('writes a later part, not the post', (tester) async {
        final partIndex = ValueNotifier(1);
        addTearDown(partIndex.dispose);
        final notifier = await pumpPart(tester, partIndex);

        await tester.enterText(field('Title'), 'The scramble');
        await tester.enterText(field('Description'), 'Hands needed');
        await tester.pumpAndSettle();

        expect(
          notifier.seriesPartEdits,
          equals([(1, 'The scramble', null), (1, null, 'Hands needed')]),
        );
        expect(notifier.lastTitle, isNull);
        expect(notifier.lastDescription, isNull);
      });
    });

    group('post time tile (#3538)', () {
      final l10n = lookupAppLocalizations(const Locale('en'));

      double gapBetweenExpirationAndCollaborators(WidgetTester tester) {
        Rect boxOf(Finder child) => tester.getRect(
          find.ancestor(of: child, matching: find.byType(ClipRRect)).first,
        );
        final expiration = boxOf(find.byType(VideoMetadataExpirationSelector));
        final collaborators = boxOf(
          find.byType(VideoMetadataCollaboratorsInput),
        );
        return collaborators.top - expiration.bottom;
      }

      testWidgets('renders when scheduling is on', (tester) async {
        await tester.pumpWidget(buildWidget());
        await tester.pumpAndSettle();

        expect(find.text(l10n.videoMetadataScheduleLabel), findsOneWidget);
      });

      testWidgets('hides when enableSchedule is false', (tester) async {
        await tester.pumpWidget(buildWidget(enableSchedule: false));
        await tester.pumpAndSettle();

        expect(find.text(l10n.videoMetadataScheduleLabel), findsNothing);
      });

      testWidgets('hides for a video reply without leaving a gap', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildWidget(
            replyContext: const VideoReplyContext(
              rootEventId: 'root-id',
              rootEventKind: 34236,
              rootAuthorPubkey: 'root-author',
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text(l10n.videoMetadataScheduleLabel), findsNothing);
        expect(gapBetweenExpirationAndCollaborators(tester), equals(16));
      });

      testWidgets('hides for a Together post without leaving a gap', (
        tester,
      ) async {
        await tester.pumpWidget(buildWidget(collabRoomId: 'f' * 32));
        await tester.pumpAndSettle();

        expect(find.text(l10n.videoMetadataScheduleLabel), findsNothing);
        expect(gapBetweenExpirationAndCollaborators(tester), equals(16));
      });

      testWidgets('hides for a 60s recording, which keeps its series', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildWidget(videoSeriesEnabled: true, sixtySecondRecording: true),
        );
        await tester.pumpAndSettle();

        expect(find.text(l10n.videoMetadataScheduleLabel), findsNothing);
        expect(find.byType(VideoMetadataSeriesSelector), findsOneWidget);
      });

      testWidgets('shows a post time a 60s draft already holds, so it can be '
          'cleared', (tester) async {
        await tester.pumpWidget(
          buildWidget(
            videoSeriesEnabled: true,
            sixtySecondRecording: true,
            state: VideoEditorProviderState(
              scheduledAt: DateTime.utc(2030, 1, 1, 9),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text(l10n.videoMetadataScheduleLabel), findsOneWidget);
        expect(find.byType(VideoMetadataSeriesSelector), findsOneWidget);
      });
    });

    group('series tile (#8105)', () {
      final l10n = lookupAppLocalizations(const Locale('en'));
      const series = ExistingVideoSeries(
        '30005:$_viewer:series-d-tag',
        name: 'Road trip',
      );
      const replyContext = VideoReplyContext(
        rootEventId: 'root-id',
        rootEventKind: 34236,
        rootAuthorPubkey: 'root-author',
      );

      testWidgets('stays hidden while the feature is off', (tester) async {
        await tester.pumpWidget(buildWidget());
        await tester.pumpAndSettle();

        expect(find.byType(VideoMetadataSeriesSelector), findsNothing);
      });

      testWidgets('renders with the feature on', (tester) async {
        await tester.pumpWidget(buildWidget(videoSeriesEnabled: true));
        await tester.pumpAndSettle();

        expect(find.text(l10n.videoMetadataSeriesLabel), findsOneWidget);
      });

      testWidgets('stays hidden while series playback is off', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildWidget(videoSeriesEnabled: true, seriesPlayerEnabled: false),
        );
        await tester.pumpAndSettle();

        expect(find.byType(VideoMetadataSeriesSelector), findsNothing);
      });

      testWidgets('hides when enableSeries is false', (tester) async {
        await tester.pumpWidget(
          buildWidget(videoSeriesEnabled: true, enableSeries: false),
        );
        await tester.pumpAndSettle();

        expect(find.byType(VideoMetadataSeriesSelector), findsNothing);
      });

      testWidgets('hides for a video reply', (tester) async {
        await tester.pumpWidget(
          buildWidget(videoSeriesEnabled: true, replyContext: replyContext),
        );
        await tester.pumpAndSettle();

        expect(find.byType(VideoMetadataSeriesSelector), findsNothing);
      });

      testWidgets('hides for a Together post', (tester) async {
        await tester.pumpWidget(
          buildWidget(videoSeriesEnabled: true, collabRoomId: 'f' * 32),
        );
        await tester.pumpAndSettle();

        expect(find.byType(VideoMetadataSeriesSelector), findsNothing);
      });

      testWidgets('still offers a series once the post has a post time', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildWidget(
            videoSeriesEnabled: true,
            state: VideoEditorProviderState(
              scheduledAt: DateTime.utc(2030, 1, 1, 9),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(VideoMetadataSeriesSelector), findsOneWidget);
        expect(find.text(l10n.videoMetadataScheduleLabel), findsOneWidget);
      });

      testWidgets('still offers a post time once the post is in a series', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildWidget(
            videoSeriesEnabled: true,
            state: VideoEditorProviderState(seriesSelection: series),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text(l10n.videoMetadataScheduleLabel), findsOneWidget);
        expect(
          find.text(l10n.videoMetadataSeriesValue('Road trip', '1')),
          findsOneWidget,
        );
      });

      testWidgets('shows the post time but no series while series are '
          'off', (tester) async {
        await tester.pumpWidget(
          buildWidget(state: VideoEditorProviderState(seriesSelection: series)),
        );
        await tester.pumpAndSettle();

        expect(find.text(l10n.videoMetadataScheduleLabel), findsOneWidget);
        expect(find.byType(VideoMetadataSeriesSelector), findsNothing);
      });
    });

    testWidgets('hides tags section when enableTags is false', (tester) async {
      await tester.pumpWidget(buildWidget(enableTags: false));
      await tester.pumpAndSettle();

      expect(find.text('Tags'), findsNothing);
    });

    testWidgets(
      'keeps the regular gap above tags while publishing ideas are off',
      (tester) async {
        await tester.pumpWidget(buildWidget(enableIdeas: true));
        await tester.pumpAndSettle();

        final descriptionBottom = tester
            .getBottomLeft(find.byType(VideoMetadataCaptionField))
            .dy;
        final tagsTop = tester
            .getTopLeft(find.byType(VideoMetadataTagsSelector))
            .dy;

        expect(tagsTop - descriptionBottom, moreOrLessEquals(16));
      },
    );

    testWidgets(
      'ignores the publishing ideas flag when enableIdeas is false',
      (tester) async {
        await tester.pumpWidget(buildWidget(publishingIdeasEnabled: true));
        await tester.pumpAndSettle();

        expect(find.byType(PublishingIdeas), findsNothing);
      },
    );

    testWidgets(
      'explains why an idea that exceeds the byte budget was rejected',
      (tester) async {
        final description = 'x' * (VideoEditorConstants.maxMetadataBytes - 1);
        final editor = _RealMetadataVideoEditorNotifier(
          VideoEditorProviderState(title: 'a', description: description),
        );
        await tester.pumpWidget(
          buildWidget(
            editor: editor,
            enableIdeas: true,
            publishingIdeasEnabled: true,
          ),
        );
        await tester.pumpAndSettle();

        final idea = tester.widget<PublishingIdeas>(
          find.byType(PublishingIdeas),
        );
        idea.onApply(
          const PublishingIdea(title: 'too long', description: ''),
          IdeaField.title,
        );
        await tester.pump();
        final l10n = lookupAppLocalizations(const Locale('en'));
        expect(
          find.widgetWithText(SnackBar, l10n.videoMetadataLimitReachedWarning),
          findsOneWidget,
        );

        final container = ProviderScope.containerOf(
          tester.element(find.byType(VideoMetadataFormFields)),
        );
        final state = container.read(videoEditorProvider);
        expect(state.title, 'a');
        expect(state.description, description);
        expect(state.metadataLimitReached, isFalse);
      },
    );

    testWidgets('shows MetadataLimitWarningBanner when present', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildWidget(
          state: VideoEditorProviderState(metadataLimitReached: true),
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text('64KB limit reached. Remove some content to continue.'),
        findsOneWidget,
      );
    });

    testWidgets('hides MetadataLimitWarningBanner when limit not reached', (
      tester,
    ) async {
      await tester.pumpWidget(buildWidget());
      await tester.pumpAndSettle();

      expect(
        find.text('64KB limit reached. Remove some content to continue.'),
        findsNothing,
      );
    });

    testWidgets(
      'keeps warning visible and description synced when title changes after '
      'an over-64KB caption paste',
      (tester) async {
        final container = ProviderContainer(
          overrides: [
            authServiceProvider.overrideWithValue(
              createMockAuthService(currentPublicKeyHex: _viewer),
            ),
            videoEditorProvider.overrideWith(
              _RealMetadataVideoEditorNotifier.new,
            ),
            isFeatureEnabledProvider(
              FeatureFlag.publishingIdeas,
            ).overrideWithValue(false),
            isFeatureEnabledProvider(
              FeatureFlag.videoSeries,
            ).overrideWithValue(false),
            videoReplyContextProvider.overrideWith(
              () => _TestVideoReplyContextNotifier(null),
            ),
            collabRoomPostProvider.overrideWith(
              () => _TestCollabRoomPostNotifier(null),
            ),
          ],
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: SingleChildScrollView(
                  child: VideoMetadataFormFields(),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final titleField = find.byType(TextField).at(0);
        final descriptionField = find.byType(TextField).at(1);

        await tester.enterText(descriptionField, 'old caption');
        await tester.pump();
        expect(
          container.read(videoEditorProvider).description,
          'old caption',
        );

        final overLimitCaption = 'x' * ((64 * 1024) + 50);
        await tester.enterText(descriptionField, overLimitCaption);
        await tester.pump();

        expect(
          find.text('64KB limit reached. Remove some content to continue.'),
          findsOneWidget,
        );
        expect(
          container.read(videoEditorProvider).metadataLimitReached,
          isTrue,
        );
        expect(
          container.read(videoEditorProvider).description,
          overLimitCaption,
        );

        // Editing the title must not falsely clear the 64KB warning or revert
        // to the prior accepted caption.
        await tester.enterText(titleField, 'updated title');
        await tester.pump();

        expect(
          find.text('64KB limit reached. Remove some content to continue.'),
          findsOneWidget,
        );
        expect(
          container.read(videoEditorProvider).metadataLimitReached,
          isTrue,
        );
        expect(
          container.read(videoEditorProvider).description,
          overLimitCaption,
        );

        // Shortening back within 64KB clears the banner and keeps both fields
        // synchronized.
        await tester.enterText(descriptionField, 'trimmed caption');
        await tester.pump();

        expect(
          find.text('64KB limit reached. Remove some content to continue.'),
          findsNothing,
        );
        expect(
          container.read(videoEditorProvider).metadataLimitReached,
          isFalse,
        );
        expect(
          container.read(videoEditorProvider).title,
          'updated title',
        );
        expect(
          container.read(videoEditorProvider).description,
          'trimmed caption',
        );

        // Flush autosave debounce timer.
        await tester.pump(const Duration(seconds: 1));
      },
    );

    testWidgets(
      'keeps warning visible and Post disabled for a restored over-64KB draft '
      'until the description is shortened',
      (tester) async {
        final overLimitCaption =
            'x' * (VideoEditorConstants.maxMetadataBytes + 64);
        final restoredState = VideoEditorProviderState(
          title: 'Restored draft',
          description: overLimitCaption,
          finalRenderedClip: DivineVideoClip(
            id: 'rendered-clip',
            video: EditorVideo.file('test.mp4'),
            duration: const Duration(seconds: 3),
            recordedAt: DateTime(2026),
            targetAspectRatio: .square,
            originalAspectRatio: 9 / 16,
          ),
        );
        final container = ProviderContainer(
          overrides: [
            authServiceProvider.overrideWithValue(
              createMockAuthService(currentPublicKeyHex: _viewer),
            ),
            videoEditorProvider.overrideWith(
              () => _RealMetadataVideoEditorNotifier(restoredState),
            ),
            isFeatureEnabledProvider(
              FeatureFlag.publishingIdeas,
            ).overrideWithValue(false),
            isFeatureEnabledProvider(
              FeatureFlag.videoSeries,
            ).overrideWithValue(false),
            videoReplyContextProvider.overrideWith(
              () => _TestVideoReplyContextNotifier(null),
            ),
            collabRoomPostProvider.overrideWith(
              () => _TestCollabRoomPostNotifier(null),
            ),
          ],
        );
        addTearDown(container.dispose);

        await tester.pumpWidget(
          UncontrolledProviderScope(
            container: container,
            child: const MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: SingleChildScrollView(
                  child: VideoMetadataFormFields(),
                ),
                bottomNavigationBar: VideoMetadataClassicBottomBar(),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          find.text('64KB limit reached. Remove some content to continue.'),
          findsOneWidget,
        );
        expect(container.read(videoEditorProvider).isValidToPost, isFalse);
        expect(
          tester
              .widget<AnimatedOpacity>(
                find
                    .descendant(
                      of: find.byType(VideoMetadataClassicBottomBar),
                      matching: find.byType(AnimatedOpacity),
                    )
                    .first,
              )
              .opacity,
          lessThan(1),
        );

        final descriptionField = find.byType(TextField).at(1);
        await tester.enterText(descriptionField, 'shortened caption');
        await tester.pumpAndSettle();

        expect(
          find.text('64KB limit reached. Remove some content to continue.'),
          findsNothing,
        );
        expect(container.read(videoEditorProvider).isValidToPost, isTrue);
        expect(
          tester
              .widget<AnimatedOpacity>(
                find
                    .descendant(
                      of: find.byType(VideoMetadataClassicBottomBar),
                      matching: find.byType(AnimatedOpacity),
                    )
                    .first,
              )
              .opacity,
          equals(1.0),
        );
      },
    );

    testWidgets('reply visibility toggle updates shareReplyToFeed', (
      tester,
    ) async {
      final mockNotifier = _MockVideoEditorNotifier(VideoEditorProviderState());

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authServiceProvider.overrideWithValue(createMockAuthService()),
            videoEditorProvider.overrideWith(() => mockNotifier),
            isFeatureEnabledProvider(
              FeatureFlag.videoSeries,
            ).overrideWithValue(false),
            videoReplyContextProvider.overrideWith(
              () => _TestVideoReplyContextNotifier(
                const VideoReplyContext(
                  rootEventId: 'root-id',
                  rootEventKind: 34236,
                  rootAuthorPubkey: 'author-pubkey',
                ),
              ),
            ),
          ],
          child: const MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: SingleChildScrollView(child: VideoMetadataFormFields()),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final l10n = AppLocalizations.of(
        tester.element(find.byType(VideoMetadataFormFields)),
      );
      final tile = find.widgetWithText(
        DivineSwitchTile,
        l10n.videoMetadataShareReplyToFeedTitle,
      );
      expect(tile, findsOneWidget);
      expect(tester.widget<DivineSwitchTile>(tile).value, isFalse);

      await tester.ensureVisible(tile);
      await tester.pumpAndSettle();

      final toggle = find.descendant(
        of: tile,
        matching: find.byType(Switch),
      );
      expect(toggle, findsOneWidget);

      await tester.tap(toggle);
      await tester.pumpAndSettle();

      expect(mockNotifier.lastShareReplyToFeed, isTrue);
      expect(tester.widget<DivineSwitchTile>(tile).value, isTrue);
    });

    testWidgets('leaves out the reply visibility toggle when not a reply', (
      tester,
    ) async {
      final l10n = lookupAppLocalizations(const Locale('en'));

      await tester.pumpWidget(buildWidget());
      await tester.pumpAndSettle();

      expect(find.text(l10n.videoMetadataShareReplyToFeedTitle), findsNothing);
    });

    testWidgets("audio reuse toggle is shown for the user's own audio", (
      tester,
    ) async {
      await tester.pumpWidget(buildWidget());
      await tester.pumpAndSettle();

      final l10n = AppLocalizations.of(
        tester.element(find.byType(VideoMetadataFormFields)),
      );
      expect(
        find.widgetWithText(
          DivineSwitchTile,
          l10n.soundAllowRemix,
        ),
        findsOneWidget,
      );
    });

    testWidgets(
      "audio reuse toggle is hidden when reusing another creator's sound",
      (tester) async {
        await tester.pumpWidget(
          buildWidget(
            state: VideoEditorProviderState(
              selectedSound: AudioEvent(
                id: 'video_${'b' * 64}',
                pubkey: 'c' * 64,
                createdAt: 1700000000,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final l10n = AppLocalizations.of(
          tester.element(find.byType(VideoMetadataFormFields)),
        );
        expect(
          find.widgetWithText(
            DivineSwitchTile,
            l10n.soundAllowRemix,
          ),
          findsNothing,
        );
      },
    );

    testWidgets('audio reuse toggle is shown for a bundled divine sound', (
      tester,
    ) async {
      await tester.pumpWidget(
        buildWidget(
          state: VideoEditorProviderState(
            selectedSound: AudioEvent.fromBundledSound(
              VineSound(
                id: 'boom',
                title: 'Vine Boom',
                assetPath: 'assets/sounds/vine-boom.mp3',
                duration: const Duration(seconds: 1),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();

      final l10n = AppLocalizations.of(
        tester.element(find.byType(VideoMetadataFormFields)),
      );
      expect(
        find.widgetWithText(
          DivineSwitchTile,
          l10n.soundAllowRemix,
        ),
        findsOneWidget,
      );
    });

    testWidgets('audio reuse is locked off by a later restricted track', (
      tester,
    ) async {
      AudioEvent providerSound(bool allowsDerivatives) => AudioEvent(
        id: 'external_provider_sound_$allowsDerivatives',
        pubkey: AudioEvent.externalProviderMarker,
        createdAt: 1700000000,
        externalSource: AudioExternalSource(
          provider: 'catalog',
          providerSoundId: '$allowsDerivatives',
          providerName: 'Catalog',
          sourceUrl: 'https://example.com/sound',
          previewUrl: 'https://example.com/preview.mp3',
          license: AudioLicenseMetadata(
            type: 'test',
            name: 'Test',
            url: 'https://example.com/terms',
            allowsCommercialUse: false,
            allowsDerivatives: allowsDerivatives,
            requiresAttribution: false,
          ),
        ),
      );
      await tester.pumpWidget(
        buildWidget(
          state: VideoEditorProviderState(
            allowAudioReuse: true,
            editorEditingParameters:
                CompleteParameters.fromMap(<String, dynamic>{}).copyWith(
                  meta: {
                    VideoEditorConstants.audioStateHistoryKey: [
                      providerSound(true).toJson(),
                      providerSound(false).toJson(),
                    ],
                  },
                ),
          ),
        ),
      );
      await tester.pumpAndSettle();
      final l10n = AppLocalizations.of(
        tester.element(find.byType(VideoMetadataFormFields)),
      );
      final tile = tester.widget<DivineSwitchTile>(
        find.widgetWithText(DivineSwitchTile, l10n.soundAllowRemix),
      );
      expect(tile.value, isFalse);
      expect(tile.onChanged, isNull);
      expect(tile.subtitle, l10n.soundCreditOnly);
    });

    group('clip credits', () {
      double gapBetweenInspiredByAndContentWarning(WidgetTester tester) {
        Rect boxOf(Finder child) => tester.getRect(
          find.ancestor(of: child, matching: find.byType(ClipRRect)).first,
        );
        final inspiredBy = boxOf(find.byType(VideoMetadataInspiredByInput));
        final contentWarning = boxOf(
          find.byType(VideoMetadataContentWarningSelector),
        );
        return contentWarning.top - inspiredBy.bottom;
      }

      testWidgets('keeps the normal gap when no other creator is credited', (
        tester,
      ) async {
        await tester.pumpWidget(buildWidget());
        await tester.pumpAndSettle();

        expect(gapBetweenInspiredByAndContentWarning(tester), equals(16));
        expect(find.byType(VideoMetadataClipCredits), findsNothing);
      });

      testWidgets('keeps the normal gap when only the viewer is credited', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildWidget(clipCredits: [_credit(_viewer)]),
        );
        await tester.pumpAndSettle();

        expect(gapBetweenInspiredByAndContentWarning(tester), equals(16));
        expect(find.byType(VideoMetadataClipCredits), findsNothing);
      });

      testWidgets('shows the credit row when another creator is credited', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildWidget(clipCredits: [_credit(_author)]),
        );
        await tester.pumpAndSettle();

        final l10n = AppLocalizations.of(
          tester.element(find.byType(VideoMetadataFormFields)),
        );
        expect(find.byType(VideoMetadataClipCredits), findsOneWidget);
        expect(
          find.textContaining(
            l10n.videoMetadataClipCreditRow('').trim(),
          ),
          findsOneWidget,
        );
      });
    });

    group('video reuse toggle', () {
      testWidgets('starts on and turns off when tapped', (tester) async {
        final mockNotifier = _MockVideoEditorNotifier(
          VideoEditorProviderState(),
        );

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authServiceProvider.overrideWithValue(createMockAuthService()),
              videoEditorProvider.overrideWith(() => mockNotifier),
              isFeatureEnabledProvider(
                FeatureFlag.videoSeries,
              ).overrideWithValue(false),
            ],
            child: const MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: SingleChildScrollView(child: VideoMetadataFormFields()),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final l10n = AppLocalizations.of(
          tester.element(find.byType(VideoMetadataFormFields)),
        );
        final tile = find.widgetWithText(
          DivineSwitchTile,
          l10n.videoMetadataVideoReuseTitle,
        );
        expect(tester.widget<DivineSwitchTile>(tile).value, isTrue);

        await tester.ensureVisible(tile);
        await tester.pumpAndSettle();
        await tester.tap(
          find.descendant(of: tile, matching: find.byType(Switch)),
        );
        await tester.pumpAndSettle();

        expect(mockNotifier.lastAllowVideoReuse, isFalse);
        expect(tester.widget<DivineSwitchTile>(tile).value, isFalse);
      });

      testWidgets('is locked off when the sound forbids derivatives', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildWidget(
            state: VideoEditorProviderState(
              selectedSound: AudioEvent(
                id: 'external_provider_freesound_42',
                pubkey: AudioEvent.externalProviderMarker,
                createdAt: 1700000000,
                externalSource: AudioExternalSource(
                  provider: 'freesound',
                  providerSoundId: '42',
                  providerName: 'Freesound',
                  sourceUrl: 'https://freesound.org/s/42',
                  previewUrl: 'https://cdn.example.com/42.mp3',
                  license: AudioLicenseMetadata(
                    type: 'cc-by-nd',
                    name: 'CC BY-ND 4.0',
                    url: 'https://creativecommons.org/licenses/by-nd/4.0/',
                    allowsCommercialUse: true,
                    allowsDerivatives: false,
                    requiresAttribution: true,
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final l10n = AppLocalizations.of(
          tester.element(find.byType(VideoMetadataFormFields)),
        );
        final tile = tester.widget<DivineSwitchTile>(
          find.widgetWithText(
            DivineSwitchTile,
            l10n.videoMetadataVideoReuseTitle,
          ),
        );
        expect(tile.value, isFalse);
        expect(tile.onChanged, isNull);
        expect(
          tile.subtitle,
          equals(l10n.videoMetadataVideoReuseSoundLicenseSubtitle),
        );
      });
    });
  });
}

const _viewer =
    'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
const _author =
    'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb';

ClipSourceCredit _credit(String author) =>
    ClipSourceCredit.fromAddressableId(addressableId: '34236:$author:clip');

class _MockVideoEditorNotifier extends VideoEditorNotifier {
  _MockVideoEditorNotifier(this._state, {this.clipCredits = const []});

  final VideoEditorProviderState _state;
  final List<ClipSourceCredit> clipCredits;

  @override
  List<ClipSourceCredit> get clipSourceCredits => clipCredits;

  String? lastTitle;
  String? lastDescription;
  bool? lastShareReplyToFeed;
  bool? lastAllowVideoReuse;

  @override
  VideoEditorProviderState build() => _state;

  @override
  void updateMetadata({String? title, String? description, Set<String>? tags}) {
    if (title != null) lastTitle = title;
    if (description != null) lastDescription = description;
  }

  final seriesPartEdits = <(int, String?, String?)>[];

  @override
  void updateSeriesPart(int index, {String? title, String? description}) {
    seriesPartEdits.add((index, title, description));
  }

  @override
  void setShareReplyToFeed(bool shareReplyToFeed) {
    lastShareReplyToFeed = shareReplyToFeed;
    state = state.copyWith(shareReplyToFeed: shareReplyToFeed);
  }

  @override
  void setAllowVideoReuse(bool allowVideoReuse) {
    lastAllowVideoReuse = allowVideoReuse;
    state = state.copyWith(allowVideoReuse: allowVideoReuse);
  }
}

class _RealMetadataVideoEditorNotifier extends VideoEditorNotifier {
  _RealMetadataVideoEditorNotifier([VideoEditorProviderState? initialState])
    : _initialState = initialState ?? VideoEditorProviderState();

  final VideoEditorProviderState _initialState;

  @override
  VideoEditorProviderState build() => _initialState;

  @override
  void triggerAutosave() {}
}

class _IdeasClipManager extends ClipManagerNotifier {
  _IdeasClipManager({this.sixtySeconds = false});

  /// Whether the clips are a 60s recording, posted as a series.
  final bool sixtySeconds;

  @override
  ClipManagerState build() => sixtySeconds
      ? ClipManagerState(
          maxOutputDuration: VideoEditorConstants.seriesMaxDuration,
        )
      : ClipManagerState();
}

/// The account's lists, loaded without a list service: no series to offer.
class _NoListsState extends CuratedListsState {
  @override
  Future<List<CuratedList>> build() async => const [];
}

class _TestCollabRoomPostNotifier extends CollabRoomPostNotifier {
  _TestCollabRoomPostNotifier(this._initialRoomId);

  final String? _initialRoomId;

  @override
  String? build() => _initialRoomId;
}

class _TestVideoReplyContextNotifier extends VideoReplyContextNotifier {
  _TestVideoReplyContextNotifier(this._initialState);

  final VideoReplyContext? _initialState;

  @override
  VideoReplyContext? build() => _initialState;
}
