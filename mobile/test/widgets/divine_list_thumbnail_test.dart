// ABOUTME: Tests for DivineListThumbnail: the shared card scaffold plus its
// ABOUTME: two media variants (video fan, people collage), seams, badges,
// ABOUTME: fixed-height footer, and tap handling.

import 'dart:async';

import 'package:content_blocklist_repository/content_blocklist_repository.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart' hide AspectRatio;
import 'package:openvine/features/feature_flags/models/feature_flag.dart';
import 'package:openvine/features/feature_flags/providers/feature_flag_providers.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/content_label.dart';
import 'package:openvine/providers/community_content_label_provider.dart';
import 'package:openvine/providers/moderation_providers.dart';
import 'package:openvine/providers/user_profile_providers.dart';
import 'package:openvine/repositories/community_content_label_repository.dart';
import 'package:openvine/services/community_content_label_service.dart';
import 'package:openvine/services/content_filter_service.dart';
import 'package:openvine/utils/nostr_key_utils.dart';
import 'package:openvine/widgets/avatar_failure_cache.dart';
import 'package:openvine/widgets/divine_list_thumbnail.dart';
import 'package:openvine/widgets/linkified_text/linkified_text_widgets.dart';
import 'package:openvine/widgets/thumbnail_color_clouds.dart';
import 'package:openvine/widgets/user_avatar.dart';
import 'package:openvine/widgets/video_thumbnail_widget.dart';
import 'package:openvine/widgets/vine_cached_image.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../helpers/test_provider_overrides.dart';
import '../helpers/test_pubkeys.dart';

class _MockContentBlocklistRepository extends Mock
    implements ContentBlocklistRepository {}

class _Labels extends Mock implements CommunityContentLabelRepository {}

class _Filters extends Mock implements ContentFilterService {}

void main() {
  setUp(AvatarFailureCache.instance.clear);
  tearDown(AvatarFailureCache.instance.clear);
  final now = DateTime(2025, 6, 15);
  String videoIdFor(int index) => index.toRadixString(16).padLeft(64, '0');

  CuratedList createList({
    String id = 'test-list',
    String name = 'Test List',
    String? description,
    String? imageUrl,
    List<String> videoEventIds = const [],
    List<String> thumbnailUrls = const [],
    bool isPublic = true,
  }) {
    return CuratedList(
      id: id,
      name: name,
      description: description,
      imageUrl: imageUrl,
      videoEventIds: videoEventIds,
      thumbnailUrls: thumbnailUrls,
      isPublic: isPublic,
      createdAt: now,
      updatedAt: now,
    );
  }

  final l10n = lookupAppLocalizations(const Locale('en'));

  UserList createUserList({
    List<String> pubkeys = const [],
    String? description,
  }) => UserList(
    id: 'people-1',
    name: 'Divine Team',
    description: description,
    pubkeys: pubkeys,
    createdAt: DateTime(2026),
    updatedAt: DateTime(2026),
  );

  UserProfile profileFor(
    String pubkey, {
    String? picture,
    String? displayName,
    String? eventId,
  }) => UserProfile(
    pubkey: pubkey,
    rawData: const {},
    createdAt: DateTime(2026),
    eventId: eventId ?? 'e' * 64,
    picture: picture,
    displayName: displayName,
  );

  group(DivineListThumbnail, () {
    testWidgets(
      'public people media keeps the count without resolving identities',
      (
        tester,
      ) async {
        var identityReads = 0;
        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              ...getStandardTestOverrides(),
              fetchUserProfileProvider.overrideWith((ref, pubkey) async {
                identityReads++;
                return profileFor(pubkey, displayName: 'Cached member');
              }),
              userProfileReactiveProvider.overrideWith((ref, pubkey) {
                identityReads++;
                return Stream.value(
                  profileFor(
                    pubkey,
                    displayName: 'Cached member',
                    picture: 'https://example.com/cached-member.jpg',
                  ),
                );
              }),
            ],
            child: MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: SizedBox(
                  width: 185,
                  child: DivineListMedia.people(
                    memberPubkeys: ['a' * 64, 'b' * 64],
                    showMemberIdentities: false,
                  ),
                ),
              ),
            ),
          ),
        );
        await tester.pump();
        expect(identityReads, 0);
        expect(find.text('2'), findsOneWidget);
        expect(find.text('Cached member'), findsNothing);
        expect(find.byType(UserAvatar), findsNothing);
        expect(find.byType(VineCachedImage), findsNothing);
      },
    );

    group('videos variant', () {
      Widget buildSubject({
        required CuratedList curatedList,
        VoidCallback? onTap,
        int? videoCount,
        ThemeData? theme,
        List<Override> overrides = const [],
      }) {
        return ProviderScope(
          overrides: overrides,
          child: MaterialApp(
            theme: theme,
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: Align(
                alignment: Alignment.topLeft,
                child: SizedBox(
                  width: 200,
                  height: 300,
                  child: SingleChildScrollView(
                    child: DivineListThumbnail.videos(
                      curatedList: curatedList,
                      videoCount: videoCount,
                      onTap: onTap ?? () {},
                    ),
                  ),
                ),
              ),
            ),
          ),
        );
      }

      // The first colour of each cloud's tint, in tree order.
      List<Color> cloudTints(WidgetTester tester) => [
        for (final clouds in find.byType(ThumbnailColorClouds).evaluate())
          ((tester
                          .widget<DecoratedBox>(
                            find
                                .descendant(
                                  of: find.byWidget(clouds.widget),
                                  matching: find.byType(DecoratedBox),
                                )
                                .first,
                          )
                          .decoration
                      as BoxDecoration)
                  .gradient!)
              .colors
              .first,
      ];

      testWidgets('keeps a gallery candidate hidden until its warning check', (
        tester,
      ) async {
        final video = VideoEvent(
          id: videoIdFor(1),
          pubkey: testPubkeyFromSeed(2),
          createdAt: 1750000000,
          timestamp: now,
          content: '',
          thumbnailUrl: 'https://example.com/preview.jpg',
        );
        final reply = Completer<Set<String>>();
        final source = _Labels();
        final filters = _Filters();
        when(() => source.communityLabelsForVideo(video))
            .thenAnswer((_) => reply.future);
        when(() => filters.getPreferenceForLabels(video.contentWarningLabels))
            .thenReturn(ContentFilterPreference.show);
        when(() => filters.getPreference(ContentLabel.gambling))
            .thenReturn(ContentFilterPreference.warn);
        final labels = CommunityContentLabelService(
          repository: source,
          contentFilterService: filters,
          now: tester.binding.clock.now,
        );
        final card = createList(videoEventIds: [video.id])
            .copyWith(thumbnailVideos: [video]);
        await tester.pumpWidget(
          buildSubject(
            curatedList: card,
            overrides: [
              ...getStandardTestOverrides(),
              isFeatureEnabledProvider(FeatureFlag.communityContentWarnings)
                  .overrideWithValue(true),
              communityContentLabelServiceProvider.overrideWith((_) => labels),
              contentFilterServiceProvider.overrideWithValue(filters),
            ],
          ),
        );

        final thumbnail = find.byType(PassiveAuthThumbnailImage);
        expect(thumbnail, findsNothing);
        await tester.pump(const Duration(seconds: 4));
        expect(thumbnail, findsNothing);
        reply.complete(<String>{});
        await tester.pump();
        await tester.pump();
        expect(thumbnail, findsOneWidget);

        when(() => source.communityLabelsForVideo(video))
            .thenAnswer((_) async => {'gambling'});
        await tester.pump(const Duration(minutes: 5));
        await tester.pump();
        expect(thumbnail, findsNothing);
      });

      testWidgets('renders title', (tester) async {
        await tester.pumpWidget(
          buildSubject(curatedList: createList(name: 'Dance Moves')),
        );

        expect(find.text('Dance Moves'), findsOneWidget);
      });

      testWidgets('renders description when present', (tester) async {
        await tester.pumpWidget(
          buildSubject(curatedList: createList(description: 'Great videos')),
        );

        expect(find.text('Great videos'), findsOneWidget);
      });

      testWidgets('linkifies Nostr profile references in descriptions', (
        tester,
      ) async {
        const mentionedPubkey =
            'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
        final mentionedNpub = NostrKeyUtils.encodePubKey(mentionedPubkey);

        await tester.pumpWidget(
          buildSubject(
            curatedList: createList(description: 'by nostr:$mentionedNpub'),
            overrides: [
              userProfileReactiveProvider(mentionedPubkey).overrideWith(
                (ref) => Stream.value(
                  UserProfile(
                    pubkey: mentionedPubkey,
                    displayName: 'Alice',
                    rawData: const {},
                    createdAt: DateTime(2026),
                    eventId: 'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb',
                  ),
                ),
              ),
            ],
          ),
        );
        await tester.pump();

        expect(find.byType(LinkifiedText), findsOneWidget);
        expect(find.text('by @Alice', findRichText: true), findsOneWidget);
        expect(find.textContaining('nostr:$mentionedNpub'), findsNothing);
      });

      testWidgets('renders links in the plain description style', (
        tester,
      ) async {
        // A URL in a preview is plain muted text — the whole card is the
        // tap target, so no accent color, weight, or size change.
        await tester.pumpWidget(
          buildSubject(
            curatedList: createList(
              description: 'DIY Merch: https://example.org/shop',
            ),
          ),
        );

        final richText = tester.widget<RichText>(
          find.descendant(
            of: find.byType(LinkifiedText),
            matching: find.byType(RichText),
          ),
        );
        final spanStyles = <TextStyle>[];
        richText.text.visitChildren((span) {
          if (span is TextSpan && span.style != null) {
            spanStyles.add(span.style!);
          }
          return true;
        });

        expect(spanStyles, isNotEmpty);
        for (final style in spanStyles) {
          expect(style.color, isNot(VineTheme.info));
          expect(style.fontSize, VineTheme.bodySmallFont().fontSize);
        }
      });

      testWidgets('renders no description text when null', (tester) async {
        await tester.pumpWidget(buildSubject(curatedList: createList()));

        expect(find.text('Test List'), findsOneWidget);
        // The reserved two-line box stays (see the equal-height test below),
        // but nothing is rendered into it — asserting only the title would
        // still pass if the box held a literal "null" or a stray empty Text.
        expect(find.byType(LinkifiedText), findsNothing);
      });

      testWidgets('renders no description text when empty', (tester) async {
        await tester.pumpWidget(
          buildSubject(curatedList: createList(description: '')),
        );

        expect(find.text('Test List'), findsOneWidget);
        expect(find.byType(LinkifiedText), findsNothing);
      });

      testWidgets('keeps the same card height with and without a description', (
        tester,
      ) async {
        // The footer reserves a fixed two-line description box, so
        // equal-width cards align into rows in the gallery columns.
        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: Row(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Expanded(
                      child: DivineListThumbnail.videos(
                        curatedList: createList(
                          id: 'with-description',
                          name: 'SLOP \u{1F51D} TEN',
                          description:
                              'A description long enough to wrap onto a '
                              'second line and then keep going past it.',
                        ),
                        onTap: () {},
                      ),
                    ),
                    Expanded(
                      child: DivineListThumbnail.videos(
                        curatedList: createList(id: 'without-description'),
                        onTap: () {},
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );

        final sizes = tester
            .widgetList(find.byType(DivineListThumbnail))
            .map((card) => tester.getSize(find.byWidget(card)))
            .toList();
        expect(sizes, hasLength(2));
        expect(sizes[0].height, sizes[1].height);
      });

      testWidgets('paints the fan seams over loaded thumbnails', (
        tester,
      ) async {
        // Regression: a background-positioned border sits under the
        // full-bleed thumbnail image, so populated cards lost their seams
        // while empty placeholder cards kept them.
        await tester.pumpWidget(
          buildSubject(
            curatedList: createList(
              videoEventIds: [videoIdFor(1)],
              thumbnailUrls: ['https://example.com/t.jpg'],
            ),
          ),
        );
        await tester.pump();

        final seams = tester
            .widgetList<DecoratedBox>(find.byType(DecoratedBox))
            .where(
              (box) =>
                  box.position == DecorationPosition.foreground &&
                  (box.decoration as BoxDecoration).border != null,
            )
            .toList();
        expect(seams, isNotEmpty);
        final border =
            ((seams.first.decoration as BoxDecoration).border! as Border).top;
        expect(border.color, VineTheme.darkColors.surface);
      });

      testWidgets('the media block alone drops the badge when asked', (
        tester,
      ) async {
        Widget media({required bool showCount}) => ProviderScope(
          child: MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: Scaffold(
              body: SizedBox(
                width: 177,
                child: DivineListMedia.videos(
                  placeholderSeed: 'test-list',
                  thumbnailUrls: const [],
                  videoCount: 3,
                  showCount: showCount,
                ),
              ),
            ),
          ),
        );

        // The positive control: with the badge, the same media draws "3".
        await tester.pumpWidget(media(showCount: true));
        expect(find.text('3'), findsOneWidget);

        await tester.pumpWidget(media(showCount: false));
        expect(find.text('3'), findsNothing);
      });

      testWidgets('renders the video count badge', (tester) async {
        await tester.pumpWidget(
          buildSubject(
            curatedList: createList(
              videoEventIds: [videoIdFor(1), videoIdFor(2), videoIdFor(3)],
            ),
          ),
        );

        expect(find.text('3'), findsOneWidget);
      });

      testWidgets('renders a formatted count for large numbers', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildSubject(
            curatedList: createList(
              videoEventIds: List.generate(9100, videoIdFor),
            ),
          ),
        );

        expect(find.text('9.1K'), findsOneWidget);
      });

      testWidgets(
        'renders 5 card slots with no images when thumbnailUrls is empty',
        (tester) async {
          await tester.pumpWidget(buildSubject(curatedList: createList()));

          // 5 slot clips plus the outer media-block clip.
          expect(find.byType(ClipRRect), findsNWidgets(6));
          expect(find.byType(PassiveAuthThumbnailImage), findsNothing);
        },
      );

      testWidgets('renders $PassiveAuthThumbnailImage for each thumbnail URL '
          'while keeping all 5 card slots', (tester) async {
        await tester.pumpWidget(
          buildSubject(
            curatedList: createList(
              thumbnailUrls: [
                'https://example.com/thumb1.jpg',
                'https://example.com/thumb2.jpg',
              ],
              videoEventIds: [videoIdFor(1), videoIdFor(2), videoIdFor(3)],
            ),
          ),
        );

        expect(find.byType(PassiveAuthThumbnailImage), findsNWidgets(2));
        for (final image in tester.widgetList<PassiveAuthThumbnailImage>(
          find.byType(PassiveAuthThumbnailImage),
        )) {
          expect(image.alignment, equals(Alignment.center));
        }
        // All 5 slots stay regardless of how many thumbnails arrive: 5 slot
        // clips plus the outer media-block clip, same count as the
        // no-thumbnails case above. `findsAtLeastN` on DecoratedBox could
        // not catch a drop to 3 slots — each slot builds at least two of them.
        expect(find.byType(ClipRRect), findsNWidgets(6));
      });

      testWidgets('draws colour clouds for each video without a picture and '
          'leaves the slots past the last video flat', (tester) async {
        await tester.pumpWidget(
          buildSubject(
            curatedList: createList(
              thumbnailUrls: [''],
              videoEventIds: [videoIdFor(1), videoIdFor(2), videoIdFor(3)],
            ),
          ),
        );

        // The empty URL is how the badges tab says a video has no picture.
        expect(find.byType(PassiveAuthThumbnailImage), findsNothing);
        expect(find.byType(ThumbnailColorClouds), findsNWidgets(3));
      });

      testWidgets('draws colour clouds in light mode too', (tester) async {
        // Unlike the video grid, a list fan has no BlurHash to show instead.
        await tester.pumpWidget(
          buildSubject(
            curatedList: createList(videoEventIds: [videoIdFor(1)]),
            theme: VineTheme.lightTheme,
          ),
        );

        expect(find.byType(ThumbnailColorClouds), findsOneWidget);
      });

      testWidgets('keeps the place of a video without a picture', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildSubject(
            curatedList: createList(
              thumbnailUrls: ['', 'https://example.com/thumb2.jpg'],
              videoEventIds: [videoIdFor(1), videoIdFor(2)],
            ),
          ),
        );

        final pictureSlot = tester.widget<Positioned>(
          find
              .ancestor(
                of: find.byType(PassiveAuthThumbnailImage),
                matching: find.byType(Positioned),
              )
              .first,
        );
        expect(
          pictureSlot.left,
          greaterThan(0),
          reason: "the second video's picture belongs in the second slot",
        );
      });

      testWidgets('draws a video picture over its colour clouds', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildSubject(
            curatedList: createList(
              thumbnailUrls: ['https://example.com/thumb1.jpg'],
              videoEventIds: [videoIdFor(1)],
            ),
          ),
        );

        final slot = find.ancestor(
          of: find.byType(PassiveAuthThumbnailImage),
          matching: find.byType(Stack),
        );
        // A Stack paints its last child on top.
        expect(
          tester.widget<Stack>(slot.first).children,
          equals([
            isA<ThumbnailColorClouds>(),
            isA<PassiveAuthThumbnailImage>(),
          ]),
        );
      });

      testWidgets('keeps colour clouds under a picture past a stale video '
          'count', (tester) async {
        // Explore and search pass the search index's count, which can lag
        // behind the thumbnails a list resolved.
        await tester.pumpWidget(
          buildSubject(
            curatedList: createList(
              thumbnailUrls: ['https://example.com/thumb1.jpg'],
            ),
            videoCount: 0,
          ),
        );

        expect(find.byType(PassiveAuthThumbnailImage), findsOneWidget);
        expect(find.byType(ThumbnailColorClouds), findsOneWidget);
      });

      testWidgets('keeps the colour clouds uncovered while a picture loads '
          'and after it fails', (tester) async {
        final picture = find.descendant(
          of: find.byType(PassiveAuthThumbnailImage),
          matching: find.byType(RawImage),
        );
        // The clouds sit under the picture, so anything the picture paints
        // before it has loaded would cover them.
        final cover = find.descendant(
          of: find.byType(PassiveAuthThumbnailImage),
          matching: find.byWidgetPredicate(
            (widget) => switch (widget) {
              ColoredBox(:final color) => color.a > 0,
              // A gradient paints even when the box's colour is transparent.
              DecoratedBox(
                decoration: BoxDecoration(:final color, :final gradient),
              ) =>
                (color?.a ?? 0) > 0 || (gradient?.colors.isNotEmpty ?? false),
              _ => false,
            },
          ),
        );

        await tester.pumpWidget(
          buildSubject(
            curatedList: createList(
              thumbnailUrls: ['https://cdn.divine.video/gone.jpg'],
              videoEventIds: [videoIdFor(1)],
            ),
            overrides: getStandardTestOverrides(),
          ),
        );

        expect(picture, findsOneWidget, reason: 'the picture is loading');
        expect(
          cover,
          findsNothing,
          reason: 'nothing may cover the colour clouds while it loads',
        );

        // The test binding answers every request with a 400. A
        // *.divine.video picture loads through Image, which drops its
        // RawImage on failure; other hosts go through VineCachedImage.
        await tester.runAsync(pumpEventQueue);
        await tester.pumpAndSettle();

        final slot = find.ancestor(
          of: find.byType(PassiveAuthThumbnailImage),
          matching: find.byType(Stack),
        );
        expect(
          find.descendant(
            of: slot.first,
            matching: find.byType(ThumbnailColorClouds),
          ),
          findsOneWidget,
        );
        expect(
          picture,
          findsNothing,
          reason: 'the picture must have failed, not be loading still',
        );
        expect(
          cover,
          findsNothing,
          reason:
              'no coloured or decorated box left by the failed picture may '
              'cover the colour clouds',
        );
      });

      testWidgets('gives neighbouring clouds different colours, the same on '
          'every build', (tester) async {
        Future<List<Color>> tints() async {
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pumpWidget(
            buildSubject(
              curatedList: createList(
                videoEventIds: [videoIdFor(1), videoIdFor(2), videoIdFor(3)],
              ),
            ),
          );
          return cloudTints(tester);
        }

        final first = await tints();
        expect(first.toSet(), hasLength(3));
        expect(await tints(), equals(first));
      });

      testWidgets('gives different lists different cloud colours', (
        tester,
      ) async {
        Future<Color> tintOf(String listId) async {
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pumpWidget(
            buildSubject(
              curatedList: createList(
                id: listId,
                videoEventIds: [videoIdFor(1)],
              ),
            ),
          );
          return cloudTints(tester).single;
        }

        expect(
          await tintOf('list-a'),
          isNot(equals(await tintOf('list-b'))),
        );
      });

      testWidgets('announces each card as a button', (tester) async {
        await tester.pumpWidget(
          buildSubject(curatedList: createList(name: 'Dance Moves')),
        );

        final card = tester
            .getSemantics(find.byType(DivineListThumbnail))
            .getSemanticsData();
        expect(
          card.flagsCollection.isButton,
          isTrue,
          reason: 'a list card is a tap target, not a label',
        );
        expect(card.hasAction(SemanticsAction.tap), isTrue);
      });

      testWidgets('activates through the semantics owner', (tester) async {
        // A pointer tap proves hit testing; assistive tech activates the
        // node's own action, which the excluded subtree cannot supply.
        final handle = tester.ensureSemantics();
        var tapped = false;
        await tester.pumpWidget(
          buildSubject(curatedList: createList(), onTap: () => tapped = true),
        );

        final node = tester.getSemantics(find.byType(DivineListThumbnail));
        node.owner!.performAction(node.id, SemanticsAction.tap);
        await tester.pump();

        expect(tapped, isTrue);
        handle.dispose();
      });

      testWidgets('speaks the description as the hint', (tester) async {
        await tester.pumpWidget(
          buildSubject(
            curatedList: createList(description: 'Best skate clips'),
          ),
        );

        final card = tester
            .getSemantics(find.byType(DivineListThumbnail))
            .getSemanticsData();
        expect(card.hint, equals('Best skate clips'));
      });

      testWidgets('calls onTap when tapped', (tester) async {
        var tapped = false;
        await tester.pumpWidget(
          buildSubject(curatedList: createList(), onTap: () => tapped = true),
        );

        await tester.tap(find.text('Test List'));
        await tester.pumpAndSettle();

        expect(tapped, isTrue);
      });

      testWidgets('a tap on the empty description box opens the list', (
        tester,
      ) async {
        var tapped = false;
        await tester.pumpWidget(
          buildSubject(curatedList: createList(), onTap: () => tapped = true),
        );

        await tester.tapAt(
          tester.getBottomLeft(find.byType(DivineListThumbnail)) +
              const Offset(8, -4),
        );
        await tester.pump();

        expect(tapped, isTrue);
      });

      testWidgets('a tap on a link in the description opens the list', (
        tester,
      ) async {
        var tapped = false;
        await tester.pumpWidget(
          buildSubject(
            curatedList: createList(description: 'https://example.org/shop'),
            onTap: () => tapped = true,
          ),
        );

        // The first characters are the URL itself, not blank line space.
        await tester.tapAt(
          tester.getTopLeft(find.byType(LinkifiedText)) + const Offset(6, 6),
        );
        await tester.pump();

        expect(tapped, isTrue);
      });

      testWidgets('speaks the name and video count as one label', (
        tester,
      ) async {
        // The subtree is excluded, so the title is not read twice with a
        // bare badge count in between.
        await tester.pumpWidget(
          buildSubject(
            curatedList: createList(
              name: 'My Playlist',
              videoEventIds: [videoIdFor(1), videoIdFor(2), videoIdFor(3)],
            ),
          ),
        );

        final card = tester
            .getSemantics(find.byType(DivineListThumbnail))
            .getSemanticsData();
        expect(
          card.label,
          l10n.listCardSemanticLabel(
            'My Playlist',
            'public',
            l10n.listVideoCount(3),
          ),
        );
      });

      testWidgets('marks a private list with a lock and says so', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildSubject(
            curatedList: createList(name: 'Just Mine', isPublic: false),
          ),
        );

        expect(
          find.byWidgetPredicate(
            (widget) =>
                widget is DivineIcon &&
                widget.icon == DivineIconName.lockSimple,
          ),
          findsOneWidget,
        );
        final card = tester
            .getSemantics(find.byType(DivineListThumbnail))
            .getSemanticsData();
        expect(
          card.label,
          l10n.listCardSemanticLabel(
            'Just Mine',
            'private',
            l10n.listVideoCount(0),
          ),
        );
        expect(card.label, contains(l10n.listVisibilityPrivate));
      });

      testWidgets('shows no lock on a public list', (tester) async {
        await tester.pumpWidget(
          buildSubject(curatedList: createList(name: 'Shared')),
        );

        expect(
          find.byWidgetPredicate(
            (widget) =>
                widget is DivineIcon &&
                widget.icon == DivineIconName.lockSimple,
          ),
          findsNothing,
        );
      });
    });

    group('people variant', () {
      Widget buildSubject({
        required UserList userList,
        VoidCallback? onTap,
        List<Override> profileOverrides = const [],
      }) {
        return ProviderScope(
          overrides: getStandardTestOverrides(),
          child: ProviderScope(
            overrides: profileOverrides,
            child: MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: Scaffold(
                body: SizedBox(
                  width: 185,
                  child: DivineListThumbnail.people(
                    userList: userList,
                    onTap: onTap ?? () {},
                  ),
                ),
              ),
            ),
          ),
        );
      }

      testWidgets('retires a vanished cached member name and picture', (
        tester,
      ) async {
        final member = 'a' * 64;
        var vanished = false;
        await tester.pumpWidget(
          buildSubject(
            userList: createUserList(pubkeys: [member]),
            profileOverrides: [
              profileVanishedProvider(member).overrideWith((ref) => vanished),
              userProfileReactiveProvider(member).overrideWith(
                (ref) => Stream.value(
                  profileFor(
                    member,
                    displayName: 'Cached member',
                    picture: 'https://example.com/cached-member.jpg',
                  ),
                ),
              ),
            ],
          ),
        );
        await tester.pump();
        await tester.pump();
        expect(find.text('Cached member'), findsOneWidget);
        expect(find.byType(UserAvatar), findsOneWidget);
        vanished = true;
        ProviderScope.containerOf(
          tester.element(find.byType(DivineListThumbnail)),
        ).invalidate(profileVanishedProvider(member));
        await tester.pump();
        expect(find.text('Cached member'), findsNothing);
        expect(find.byType(UserAvatar), findsNothing);
        expect(find.text(l10n.profileDeletedAccountName), findsOneWidget);
      });

      testWidgets('hides cached member identity when the blocklist changes', (
        tester,
      ) async {
        final member = 'a' * 64;
        final blocklist = _MockContentBlocklistRepository();
        var hidden = false;
        when(() => blocklist.shouldFilterFromFeeds(any())).thenAnswer(
          (_) => hidden,
        );
        await tester.pumpWidget(
          buildSubject(
            userList: createUserList(pubkeys: [member]),
            profileOverrides: [
              contentBlocklistRepositoryProvider.overrideWithValue(blocklist),
              userProfileReactiveProvider(member).overrideWith(
                (ref) => Stream.value(
                  profileFor(
                    member,
                    displayName: 'Cached member',
                    picture: 'https://example.com/blocked-member.jpg',
                  ),
                ),
              ),
            ],
          ),
        );
        await tester.pump();
        await tester.pump();
        expect(find.text('Cached member'), findsOneWidget);
        expect(find.byType(UserAvatar), findsOneWidget);
        hidden = true;
        final container = ProviderScope.containerOf(
          tester.element(find.byType(DivineListThumbnail)),
        );
        container.read(blocklistVersionProvider.notifier).increment();
        await tester.pump();
        expect(find.text('Cached member'), findsNothing);
        expect(find.byType(UserAvatar), findsNothing);
        expect(find.text('1'), findsOneWidget);
      });

      testWidgets('updates member identities from the reactive cache', (
        tester,
      ) async {
        final member = 'a' * 64;
        final profiles = StreamController<UserProfile?>();
        await tester.pumpWidget(
          buildSubject(
            userList: createUserList(pubkeys: [member]),
            profileOverrides: [
              userProfileReactiveProvider(member).overrideWith(
                (ref) => profiles.stream,
              ),
            ],
          ),
        );
        try {
          profiles.add(profileFor(member, displayName: 'First name'));
          await tester.pump();
          await tester.pump();
          expect(find.text('First name'), findsOneWidget);
          profiles.add(
            profileFor(
              member,
              displayName: 'Changed name',
              eventId: 'f' * 64,
            ),
          );
          await tester.pump();
          await tester.pump();
          expect(find.text('First name'), findsNothing);
          expect(find.text('Changed name'), findsOneWidget);
        } finally {
          // Close while the nested family-override fixture is listening; after
          // unmount it retains a paused subscription and cannot deliver done.
          final closed = profiles.close();
          await tester.pump();
          await closed;
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
        }
      });

      testWidgets('retires the previous avatar when the profile stream fails', (
        tester,
      ) async {
        final member = 'a' * 64;
        const oldPicture = 'https://example.com/previous-member.jpg';
        final profiles = StreamController<UserProfile?>();
        await tester.pumpWidget(
          buildSubject(
            userList: createUserList(pubkeys: [member]),
            profileOverrides: [
              userProfileReactiveProvider(member).overrideWith(
                (ref) => profiles.stream,
              ),
            ],
          ),
        );
        try {
          profiles.add(
            profileFor(
              member,
              displayName: 'Cached member',
              picture: oldPicture,
            ),
          );
          await tester.pump();
          await tester.pump();
          expect(find.text('Cached member'), findsOneWidget);
          expect(
            tester.widget<UserAvatar>(find.byType(UserAvatar)).imageUrl,
            oldPicture,
          );

          profiles.addError(StateError('Profile stream failed'));
          await tester.pump();
          await tester.pump();
          final state = ProviderScope.containerOf(
            tester.element(find.byType(DivineListThumbnail)),
          ).read(userProfileReactiveProvider(member));
          expect(state, isA<AsyncError<UserProfile?>>());
          expect(state.value?.picture, oldPicture);
          expect(find.byType(UserAvatar), findsNothing);
          expect(find.byType(VineCachedImage), findsNothing);
          expect(find.text('Cached member'), findsNothing);
          expect(
            find.text(UserProfile.defaultDisplayNameFor(member)),
            findsOneWidget,
          );
          expect(
            tester
                .widget<ListSkeletonizer>(find.byType(ListSkeletonizer))
                .enabled,
            isFalse,
          );
        } finally {
          // Deliver done before the nested family override pauses at unmount.
          final closed = profiles.close();
          await tester.pump();
          await closed;
          await tester.pumpWidget(const SizedBox.shrink());
          await tester.pump();
        }
      });

      testWidgets('names its members when the list has no description', (
        tester,
      ) async {
        final alice = 'a' * 64;
        final bob = 'b' * 64;
        await tester.pumpWidget(
          buildSubject(
            userList: createUserList(pubkeys: [alice, bob]),
            profileOverrides: [
              userProfileReactiveProvider(alice).overrideWith(
                (ref) => Stream<UserProfile?>.value(
                  profileFor(alice, displayName: 'Alice'),
                ),
              ),
              userProfileReactiveProvider(bob).overrideWith(
                (ref) => Stream<UserProfile?>.value(
                  profileFor(bob, displayName: 'Bob'),
                ),
              ),
            ],
          ),
        );
        await tester.pump();
        await tester.pump();

        expect(
          find.text('Alice${l10n.listMemberNamesSeparator}Bob'),
          findsOneWidget,
        );
      });

      testWidgets('keeps its own description over member names', (
        tester,
      ) async {
        final alice = 'a' * 64;
        await tester.pumpWidget(
          buildSubject(
            userList: createUserList(pubkeys: [alice], description: 'Crew'),
            profileOverrides: [
              userProfileReactiveProvider(alice).overrideWith(
                (ref) => Stream<UserProfile?>.value(
                  profileFor(alice, displayName: 'Alice'),
                ),
              ),
            ],
          ),
        );
        await tester.pump();
        await tester.pump();

        expect(find.text('Crew'), findsOneWidget);
        expect(find.textContaining('Alice'), findsNothing);
      });

      testWidgets('names a member without a profile the usual way', (
        tester,
      ) async {
        final ghost = 'f' * 64;
        await tester.pumpWidget(
          buildSubject(
            userList: createUserList(pubkeys: [ghost]),
            profileOverrides: [
              userProfileReactiveProvider(ghost)
                  .overrideWith((ref) => Stream<UserProfile?>.value(null)),
            ],
          ),
        );
        await tester.pump();
        await tester.pump();

        expect(
          find.text(UserProfile.defaultDisplayNameFor(ghost)),
          findsOneWidget,
        );
      });

      Finder glyphTiles() => find.byWidgetPredicate(
        (widget) => widget is DivineIcon && widget.icon == DivineIconName.user,
      );

      testWidgets('renders title, description, and member count', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildSubject(
            userList: createUserList(
              pubkeys: ['a' * 64, 'b' * 64, 'c' * 64, 'd' * 64],
              description: 'Curated by the team.',
            ),
            profileOverrides: [
              for (final pubkey in ['a' * 64, 'b' * 64, 'c' * 64, 'd' * 64])
                userProfileReactiveProvider(
                  pubkey,
                ).overrideWith(
                  (ref) => Stream<UserProfile?>.value(profileFor(pubkey)),
                ),
            ],
          ),
        );
        await tester.pump();

        expect(find.text('Divine Team'), findsOneWidget);
        expect(find.text('Curated by the team.'), findsOneWidget);
        // The badge shows the full member count, not the tile count.
        expect(find.text('4'), findsOneWidget);
        final card = tester
            .getSemantics(find.byType(DivineListThumbnail))
            .getSemanticsData();
        expect(
          card.label,
          l10n.listCardSemanticLabel(
            'Divine Team',
            'public',
            l10n.listMemberCount(4),
          ),
        );
        expect(
          find.byWidgetPredicate(
            (widget) =>
                widget is DivineIcon && widget.icon == DivineIconName.users,
          ),
          findsOneWidget,
        );
      });

      testWidgets('renders accent glyph tiles when profiles have no picture', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildSubject(
            userList: createUserList(pubkeys: ['a' * 64]),
            profileOverrides: [
              userProfileReactiveProvider(
                'a' * 64,
              ).overrideWith(
                (ref) => Stream<UserProfile?>.value(profileFor('a' * 64)),
              ),
            ],
          ),
        );
        await tester.pump();

        // One member without a picture plus two empty slots: all three
        // collage tiles fall back to the glyph placeholder.
        expect(glyphTiles(), findsNWidgets(3));
        expect(find.byType(VineCachedImage), findsNothing);
      });

      testWidgets('inks placeholder glyphs from the avatar palette', (
        tester,
      ) async {
        // The member keeps the accent UserAvatar gives that pubkey, and the
        // glyph takes that accent's figure ink — never white, which reads
        // at 1.16:1 on the lime fill.
        await tester.pumpWidget(
          buildSubject(
            userList: createUserList(pubkeys: ['a' * 64]),
            profileOverrides: [
              userProfileReactiveProvider(
                'a' * 64,
              ).overrideWith(
                (ref) => Stream<UserProfile?>.value(profileFor('a' * 64)),
              ),
            ],
          ),
        );
        await tester.pump();

        final expected = userAvatarPlaceholderColors(
          userAvatarToneForSeed('a' * 64),
        );
        final glyphColors = tester
            .widgetList<DivineIcon>(glyphTiles())
            .map((icon) => icon.color)
            .toList();
        expect(glyphColors, contains(expected.figure));
        expect(glyphColors, isNot(contains(VineTheme.whiteText)));
        final tileFills = tester
            .widgetList<ColoredBox>(find.byType(ColoredBox))
            .map((box) => box.color);
        expect(tileFills, contains(expected.base));
      });

      testWidgets('renders the profile picture when one resolves', (
        tester,
      ) async {
        await tester.pumpWidget(
          buildSubject(
            userList: createUserList(pubkeys: ['a' * 64]),
            profileOverrides: [
              userProfileReactiveProvider('a' * 64).overrideWith(
                (ref) => Stream<UserProfile?>.value(
                  profileFor('a' * 64, picture: 'https://example.com/a.jpg'),
                ),
              ),
            ],
          ),
        );
        await tester.pump();
        await tester.pump();

        expect(find.byType(VineCachedImage), findsOneWidget);
        expect(glyphTiles(), findsNWidgets(2));
        final image = tester.widget<VineCachedImage>(
          find.byType(VineCachedImage),
        );
        final avatarSize = tester.getSize(find.byType(UserAvatar));
        expect(image.memCacheWidth, isNotNull);
        expect(
          image.memCacheWidth,
          lessThanOrEqualTo(
            (avatarSize.longestSide * tester.view.devicePixelRatio).ceil(),
          ),
        );
      });

      testWidgets('paints the Figma seam structure over the collage', (
        tester,
      ) async {
        // Container outline 2, large tile right 2, and the two small tiles
        // splitting the horizontal seam as bottom 1 / top 1.
        await tester.pumpWidget(
          buildSubject(
            userList: createUserList(pubkeys: ['a' * 64]),
            profileOverrides: [
              userProfileReactiveProvider(
                'a' * 64,
              ).overrideWith(
                (ref) => Stream<UserProfile?>.value(profileFor('a' * 64)),
              ),
            ],
          ),
        );
        await tester.pump();

        final seams = tester
            .widgetList<DecoratedBox>(find.byType(DecoratedBox))
            .where((box) => box.position == DecorationPosition.foreground)
            .map((box) => (box.decoration as BoxDecoration).border)
            .whereType<Border>()
            .toList();

        final surface = VineTheme.darkColors.surface;
        bool only(BorderSide side, double width) =>
            side.width == width && side.color == surface;

        expect(
          seams.any(
            (b) =>
                only(b.top, 2) &&
                only(b.bottom, 2) &&
                only(b.left, 2) &&
                only(b.right, 2),
          ),
          isTrue,
          reason: 'collage container outline',
        );
        expect(
          seams.any(
            (b) =>
                only(b.right, 2) &&
                b.top == BorderSide.none &&
                b.bottom == BorderSide.none &&
                b.left == BorderSide.none,
          ),
          isTrue,
          reason: 'large tile right seam',
        );
        expect(
          seams.any(
            (b) =>
                only(b.bottom, 1) &&
                b.top == BorderSide.none &&
                b.left == BorderSide.none &&
                b.right == BorderSide.none,
          ),
          isTrue,
          reason: 'top small tile bottom half-seam',
        );
        expect(
          seams.any(
            (b) =>
                only(b.top, 1) &&
                b.bottom == BorderSide.none &&
                b.left == BorderSide.none &&
                b.right == BorderSide.none,
          ),
          isTrue,
          reason: 'bottom small tile top half-seam',
        );
      });

      testWidgets('invokes onTap when tapped', (tester) async {
        var tapped = false;
        await tester.pumpWidget(
          buildSubject(
            userList: createUserList(),
            onTap: () => tapped = true,
          ),
        );
        await tester.pump();

        await tester.tap(find.text('Divine Team'));
        expect(tapped, isTrue);
      });
    });
  });

  group(DivineListThumbnailSkeleton, () {
    Widget sideBySide({required Widget card, required Widget skeleton}) {
      return ProviderScope(
        child: MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                SizedBox(width: 180, child: card),
                SizedBox(
                  width: 180,
                  child: Skeletonizer(ignoreContainers: true, child: skeleton),
                ),
              ],
            ),
          ),
        ),
      );
    }

    testWidgets('the video silhouette stands as tall as a video card', (
      tester,
    ) async {
      // Rows stay level when placeholders give way to cards only if the
      // silhouette reserves the same media box and footer.
      await tester.pumpWidget(
        sideBySide(
          card: DivineListThumbnail.videos(
            curatedList: createList(description: 'Two lines\nof it'),
            onTap: () {},
          ),
          skeleton: const DivineListThumbnailSkeleton.videos(),
        ),
      );

      final card = tester.getSize(find.byType(DivineListThumbnail));
      final skeleton = tester.getSize(find.byType(DivineListThumbnailSkeleton));
      expect(card.height, greaterThan(0));
      expect(skeleton.height, equals(card.height));
      expect(tester.takeException(), isNull);
    });

    testWidgets('the people silhouette stands as tall as a people card', (
      tester,
    ) async {
      await tester.pumpWidget(
        sideBySide(
          card: DivineListThumbnail.people(
            userList: createUserList(description: 'Two lines\nof it'),
            onTap: () {},
          ),
          skeleton: const DivineListThumbnailSkeleton.people(),
        ),
      );

      final card = tester.getSize(find.byType(DivineListThumbnail));
      final skeleton = tester.getSize(find.byType(DivineListThumbnailSkeleton));
      expect(card.height, greaterThan(0));
      expect(skeleton.height, equals(card.height));
      expect(tester.takeException(), isNull);
    });

    testWidgets('the video silhouette fans out five slots', (tester) async {
      await tester.pumpWidget(
        sideBySide(
          card: const SizedBox(),
          skeleton: const DivineListThumbnailSkeleton.videos(),
        ),
      );

      final slots = find.descendant(
        of: find.byType(DivineListThumbnailSkeleton),
        matching: find.byType(Positioned),
      );
      expect(slots, findsNWidgets(5));
    });

    testWidgets('the people silhouette tiles the three-slot collage', (
      tester,
    ) async {
      await tester.pumpWidget(
        sideBySide(
          card: const SizedBox(),
          skeleton: const DivineListThumbnailSkeleton.people(),
        ),
      );

      // A tile bone is a filled box that rounds an outer corner of the
      // collage; the skeletonizer paints bones outside the frame's clip,
      // so the four corners have to come from the tiles themselves.
      const corner = Radius.circular(16);
      bool isTileBone(Widget w) =>
          w is DecoratedBox &&
          w.decoration is BoxDecoration &&
          (w.decoration as BoxDecoration).color != null &&
          [
            (w.decoration as BoxDecoration).borderRadius,
          ].whereType<BorderRadius>().any(
            (r) =>
                r.topLeft == corner ||
                r.topRight == corner ||
                r.bottomLeft == corner ||
                r.bottomRight == corner,
          );
      final tiles = find.descendant(
        of: find.byType(DivineListThumbnailSkeleton),
        matching: find.byWidgetPredicate(isTileBone),
      );
      expect(tiles, findsNWidgets(3));
      final radii = tester
          .widgetList<DecoratedBox>(tiles)
          .map((w) => (w.decoration as BoxDecoration).borderRadius!)
          .cast<BorderRadius>()
          .toList();
      expect(radii.where((r) => r.topLeft == corner), hasLength(1));
      expect(radii.where((r) => r.bottomLeft == corner), hasLength(1));
      expect(radii.where((r) => r.topRight == corner), hasLength(1));
      expect(radii.where((r) => r.bottomRight == corner), hasLength(1));
      // The large tile keeps the collage's Figma split.
      final large = tester.getSize(tiles.first);
      final media = tester.getSize(
        find
            .descendant(
              of: find.byType(DivineListThumbnailSkeleton),
              matching: find.byType(AspectRatio),
            )
            .first,
      );
      expect(large.width / media.width, closeTo(0.661, 0.01));
    });

    testWidgets('text bones start at the edge the text reads from', (
      tester,
    ) async {
      Future<double> startInset(TextDirection direction) async {
        await tester.pumpWidget(
          ProviderScope(
            child: MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              builder: (context, child) =>
                  Directionality(textDirection: direction, child: child!),
              home: const Scaffold(
                body: SizedBox(
                  width: 180,
                  child: Skeletonizer(
                    ignoreContainers: true,
                    child: DivineListThumbnailSkeleton.videos(),
                  ),
                ),
              ),
            ),
          ),
        );
        final frame = tester.getRect(find.byType(DivineListThumbnailSkeleton));
        final bone = tester.getRect(
          find
              .descendant(
                of: find.byType(FractionallySizedBox).first,
                matching: find.byType(DecoratedBox),
              )
              .first,
        );
        return direction == TextDirection.ltr
            ? bone.left - frame.left
            : frame.right - bone.right;
      }

      final leftToRight = await startInset(TextDirection.ltr);
      final rightToLeft = await startInset(TextDirection.rtl);
      expect(rightToLeft, closeTo(leftToRight, 0.01));
    });
  });

  group('pending thumbnails', () {
    Widget pending({
      required Widget child,
      List<Override> overrides = const [],
    }) {
      return ProviderScope(
        overrides: [...getStandardTestOverrides(), ...overrides],
        child: MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: SizedBox(width: 185, child: child)),
        ),
      );
    }

    // The skeletonizer widget is built through a subclass, so it has to be
    // found by predicate rather than by type.
    Finder skeletonizer() => find.byWidgetPredicate((w) => w is Skeletonizer);

    // Every slot that is not a bone clips its content. The frame
    // itself adds one clip around the whole fan.
    Finder slotClips() => find.descendant(
      of: find.byType(DivineListThumbnail),
      matching: find.byType(ClipRRect),
    );

    testWidgets('shimmers the fan slots a video could still fill', (
      tester,
    ) async {
      await tester.pumpWidget(
        pending(
          child: DivineListThumbnail.videos(
            curatedList: createList(
              videoEventIds: [videoIdFor(1), videoIdFor(2), videoIdFor(3)],
            ),
            thumbnailsPending: true,
            onTap: () {},
          ),
        ),
      );

      expect(
        tester.widget<Skeletonizer>(skeletonizer()).enabled,
        isTrue,
      );
      // Three of five slots are bones; the two the list can never fill
      // stay flat.
      expect(slotClips(), findsNWidgets(1 + 2));
    });

    testWidgets('a tap on the shimmering fan still opens the list', (
      tester,
    ) async {
      var tapped = false;
      await tester.pumpWidget(
        pending(
          child: DivineListThumbnail.videos(
            curatedList: createList(videoEventIds: [videoIdFor(1)]),
            thumbnailsPending: true,
            onTap: () => tapped = true,
          ),
        ),
      );

      // The skeleton swallows hit tests, so the tap lands on the card.
      await tester.tap(skeletonizer(), warnIfMissed: false);
      await tester.pump();

      expect(tapped, isTrue);
    });

    testWidgets('shimmers no slot once thumbnails are resolved', (
      tester,
    ) async {
      await tester.pumpWidget(
        pending(
          child: DivineListThumbnail.videos(
            curatedList: createList(
              videoEventIds: [videoIdFor(1), videoIdFor(2), videoIdFor(3)],
            ),
            onTap: () {},
          ),
        ),
      );

      expect(
        tester.widget<Skeletonizer>(skeletonizer()).enabled,
        isFalse,
      );
      expect(slotClips(), findsNWidgets(1 + 5));
    });

    testWidgets('shimmers a collage tile while the member profile loads', (
      tester,
    ) async {
      final member = 'c' * 64;
      final neverResolves = Completer<UserProfile?>();
      await tester.pumpWidget(
        pending(
          overrides: [
            userProfileReactiveProvider(
              member,
            ).overrideWith((ref) => neverResolves.future.asStream()),
          ],
          child: DivineListThumbnail.people(
            userList: createUserList(pubkeys: [member]),
            onTap: () {},
          ),
        ),
      );
      await tester.pump();

      expect(
        tester.widget<Skeletonizer>(skeletonizer()).enabled,
        isTrue,
      );
      // Exactly the member's tile is a bone: the one filled box with a
      // rounded collage corner.
      const corner = Radius.circular(16);
      final bones = find.descendant(
        of: find.byType(DivineListThumbnail),
        matching: find.byWidgetPredicate(
          (w) =>
              w is DecoratedBox &&
              w.decoration is BoxDecoration &&
              (w.decoration as BoxDecoration).color != null &&
              ((w.decoration as BoxDecoration).borderRadius as BorderRadius?)
                      ?.topLeft ==
                  corner,
        ),
      );
      expect(bones, findsOneWidget);
    });

    testWidgets('settles the tile once the profile is known', (tester) async {
      final member = 'c' * 64;
      await tester.pumpWidget(
        pending(
          overrides: [
            userProfileReactiveProvider(
              member,
            ).overrideWith(
              (ref) => Stream<UserProfile?>.value(profileFor(member)),
            ),
          ],
          child: DivineListThumbnail.people(
            userList: createUserList(pubkeys: [member]),
            onTap: () {},
          ),
        ),
      );
      await tester.pump();
      await tester.pump();

      expect(
        tester.widget<Skeletonizer>(skeletonizer()).enabled,
        isFalse,
      );
    });
  });
}
