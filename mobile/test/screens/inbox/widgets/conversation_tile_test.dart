// ABOUTME: Widget tests for ConversationTile.
// ABOUTME: Verifies avatar, display name, last message, unread dot, and tap.

import 'package:content_blocklist_repository/content_blocklist_repository.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:dm_repository/dm_repository.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/dm/dm_hidden_members.dart';
import 'package:openvine/config/official_accounts.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/moderation_providers.dart';
import 'package:openvine/providers/user_profile_providers.dart';
import 'package:openvine/screens/inbox/dm_display_text.dart';
import 'package:openvine/screens/inbox/widgets/conversation_tile.dart';
import 'package:openvine/screens/inbox/widgets/group_conversation_avatar.dart';
import 'package:openvine/screens/inbox/widgets/moderation_identity.dart';
import 'package:openvine/widgets/user_avatar.dart';
import 'package:openvine/widgets/vine_cached_image.dart';
import 'package:skeletonizer/skeletonizer.dart';

import '../../../helpers/contrast.dart';
import '../../../helpers/retired_key_custody.dart';
import '../../../helpers/test_provider_overrides.dart';

/// The localized inbox summary for a shared video.
final String _sharedVideo = lookupAppLocalizations(
  const Locale('en'),
).inboxSharedVideoPreview;

class _MockContentBlocklistRepository extends Mock
    implements ContentBlocklistRepository {}

class _MockDmRepository extends Mock implements DmRepository {}

void main() {
  const currentPubkey =
      'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
  const otherPubkey =
      'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb';

  final now = DateTime.now();
  final nowUnix = now.millisecondsSinceEpoch ~/ 1000;

  UserProfile createTestProfile({String? displayName, String? name}) {
    return UserProfile(
      pubkey: otherPubkey,
      displayName: displayName,
      name: name,
      rawData: const {},
      createdAt: now,
      eventId:
          'cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc',
    );
  }

  DmConversation createTestConversation({
    String? lastMessageContent,
    int? lastMessageTimestamp,
    bool isRead = true,
  }) {
    return DmConversation(
      id: 'dddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddd',
      participantPubkeys: const [currentPubkey, otherPubkey],
      isGroup: false,
      createdAt: nowUnix,
      lastMessageContent: lastMessageContent,
      lastMessageTimestamp: lastMessageTimestamp,
      isRead: isRead,
    );
  }

  /// The [SemanticsProperties] of the tile's own outermost Semantics wrapper.
  ///
  /// `onLongPressHint` lands in `SemanticsHintOverrides`, which `SemanticsData`
  /// does not expose, so the widget's declared properties are the accessible
  /// assertion point.
  SemanticsProperties tileSemantics(WidgetTester tester) {
    return tester
        .widget<Semantics>(
          find
              .descendant(
                of: find.byType(ConversationTile),
                matching: find.byType(Semantics),
              )
              .first,
        )
        .properties;
  }

  group(ConversationTile, () {
    group('renders', () {
      testWidgets('renders $UserAvatar', (tester) async {
        final testProfile = createTestProfile(displayName: 'Alice');
        final testConversation = createTestConversation();

        await tester.pumpWidget(
          testMaterialApp(
            additionalOverrides: [
              fetchUserProfileProvider(
                otherPubkey,
              ).overrideWith((ref) async => testProfile),
            ],
            home: Scaffold(
              body: ConversationTile(
                conversation: testConversation,
                currentUserPubkey: currentPubkey,
                onTap: () {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.byType(UserAvatar), findsOneWidget);
      });

      testWidgets('a group row draws its members, not the viewer, in the '
          'group avatar', (tester) async {
        const secondPeer =
            'eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee';
        final group = DmConversation(
          id: 'dddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddd',
          participantPubkeys: const [currentPubkey, otherPubkey, secondPeer],
          isGroup: true,
          createdAt: nowUnix,
        );

        await tester.pumpWidget(
          testMaterialApp(
            additionalOverrides: [
              for (final pubkey in const [otherPubkey, secondPeer])
                fetchUserProfileProvider(
                  pubkey,
                ).overrideWith((ref) async => null),
            ],
            home: Scaffold(
              body: ConversationTile(
                conversation: group,
                currentUserPubkey: currentPubkey,
                onTap: () {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          tester
              .widget<GroupConversationAvatar>(
                find.byType(GroupConversationAvatar),
              )
              .memberPubkeys,
          equals(const [otherPubkey, secondPeer]),
        );
      });

      testWidgets('names a note to yourself "Me", not with your own name', (
        tester,
      ) async {
        final l10n = lookupAppLocalizations(const Locale('en'));
        final ownProfile = UserProfile(
          pubkey: currentPubkey,
          displayName: 'Alex',
          rawData: const {},
          createdAt: now,
          eventId: 'cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc',
        );

        await tester.pumpWidget(
          testMaterialApp(
            additionalOverrides: [
              fetchUserProfileProvider(
                currentPubkey,
              ).overrideWith((ref) async => ownProfile),
            ],
            home: Scaffold(
              body: ConversationTile(
                conversation: DmConversation(
                  id: 'eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee',
                  participantPubkeys: const [currentPubkey, currentPubkey],
                  isGroup: false,
                  createdAt: nowUnix,
                ),
                currentUserPubkey: currentPubkey,
                onTap: () {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text(l10n.dmNoteToSelfName), findsOneWidget);
        expect(find.text('Alex'), findsNothing);
      });

      testWidgets('renders display name from profile', (tester) async {
        final testProfile = createTestProfile(displayName: 'Alice');
        final testConversation = createTestConversation();

        await tester.pumpWidget(
          testMaterialApp(
            additionalOverrides: [
              fetchUserProfileProvider(
                otherPubkey,
              ).overrideWith((ref) async => testProfile),
            ],
            home: Scaffold(
              body: ConversationTile(
                conversation: testConversation,
                currentUserPubkey: currentPubkey,
                onTap: () {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Alice'), findsOneWidget);
      });

      testWidgets(
        'uses a loading identity before revealing the generated fallback',
        (tester) async {
          final testConversation = createTestConversation();
          final generatedName = UserProfile.defaultDisplayNameFor(otherPubkey);

          await tester.pumpWidget(
            testMaterialApp(
              additionalOverrides: [
                fetchUserProfileProvider(
                  otherPubkey,
                ).overrideWith((ref) async => null),
                profileIdentityResolvingProvider(
                  otherPubkey,
                ).overrideWithValue(true),
              ],
              home: Scaffold(
                body: ConversationTile(
                  conversation: testConversation,
                  currentUserPubkey: currentPubkey,
                  onTap: () {},
                ),
              ),
            ),
          );
          await tester.pump();

          expect(tileSemantics(tester).label, contains('Loading'));
          expect(
            tester
                .widgetList<Skeletonizer>(find.bySubtype<Skeletonizer>())
                .every((skeletonizer) => skeletonizer.enabled),
            isTrue,
          );

          await tester.pump(const Duration(seconds: 8));
          await tester.pumpAndSettle();

          expect(find.text(generatedName), findsOneWidget);
          expect(
            tester
                .widgetList<Skeletonizer>(find.bySubtype<Skeletonizer>())
                .every((skeletonizer) => !skeletonizer.enabled),
            isTrue,
          );
        },
      );

      testWidgets('paints a brand-green heart in a display name', (
        tester,
      ) async {
        final testProfile = createTestProfile(
          displayName: 'Alice $divineGreenHeart',
        );
        final testConversation = createTestConversation();

        await tester.pumpWidget(
          testMaterialApp(
            additionalOverrides: [
              fetchUserProfileProvider(
                otherPubkey,
              ).overrideWith((ref) async => testProfile),
            ],
            home: Scaffold(
              body: ConversationTile(
                conversation: testConversation,
                currentUserPubkey: currentPubkey,
                onTap: () {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final heartFinder = find.byWidgetPredicate(
          (widget) =>
              widget is DivineIcon && widget.icon == DivineIconName.heartFill,
        );
        expect(heartFinder, findsOneWidget);
        expect(
          tester.widget<DivineIcon>(heartFinder).color,
          VineTheme.vineGreen,
        );
      });

      group('file message preview', () {
        final spanish = lookupAppLocalizations(const Locale('es'));

        Future<void> pumpTile(WidgetTester tester, String storedPreview) async {
          await tester.pumpWidget(
            testMaterialApp(
              locale: const Locale('es'),
              additionalOverrides: [
                fetchUserProfileProvider(otherPubkey).overrideWith(
                  (ref) async => createTestProfile(displayName: 'Alice'),
                ),
              ],
              home: Scaffold(
                body: ConversationTile(
                  conversation: createTestConversation(
                    lastMessageContent: storedPreview,
                    lastMessageTimestamp: nowUnix,
                  ),
                  currentUserPubkey: currentPubkey,
                  onTap: () {},
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
        }

        for (final (kind, words) in [
          (DmFilePreview.file, spanish.inboxFilePreviewFile),
          (DmFilePreview.photo, spanish.inboxFilePreviewPhoto),
          (DmFilePreview.video, spanish.inboxFilePreviewVideo),
          (DmFilePreview.audio, spanish.inboxFilePreviewAudio),
        ]) {
          testWidgets('writes the ${kind.name} preview in the app language', (
            tester,
          ) async {
            await pumpTile(tester, kind.token);

            expect(
              find.textContaining(words, findRichText: true),
              findsOneWidget,
            );
            expect(
              find.textContaining(kind.token, findRichText: true),
              findsNothing,
            );
          });
        }

        testWidgets('shows literal text that matches an old file preview', (
          tester,
        ) async {
          await pumpTile(tester, 'Sent a photo');

          expect(
            find.textContaining('Sent a photo', findRichText: true),
            findsOne,
          );
        });

        testWidgets("leaves a message's own words as they are", (
          tester,
        ) async {
          await pumpTile(tester, 'nos vemos a las ocho');

          expect(
            find.textContaining('nos vemos a las ocho', findRichText: true),
            findsOneWidget,
          );
        });
      });

      testWidgets('renders last message content', (tester) async {
        final testProfile = createTestProfile(displayName: 'Alice');
        final testConversation = createTestConversation(
          lastMessageContent: 'Hey, how are you?',
          lastMessageTimestamp: nowUnix,
        );

        await tester.pumpWidget(
          testMaterialApp(
            additionalOverrides: [
              fetchUserProfileProvider(
                otherPubkey,
              ).overrideWith((ref) async => testProfile),
            ],
            home: Scaffold(
              body: ConversationTile(
                conversation: testConversation,
                currentUserPubkey: currentPubkey,
                onTap: () {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Hey, how are you?'), findsOneWidget);
      });

      testWidgets('bounds an oversized last-message preview', (tester) async {
        final testProfile = createTestProfile(displayName: 'Alice');
        final prefix = 'a' * dmPreviewDisplayCodeUnits;
        final testConversation = createTestConversation(
          lastMessageContent: '${prefix}hidden suffix',
          lastMessageTimestamp: nowUnix,
        );

        await tester.pumpWidget(
          testMaterialApp(
            additionalOverrides: [
              fetchUserProfileProvider(
                otherPubkey,
              ).overrideWith((ref) async => testProfile),
            ],
            home: Scaffold(
              body: ConversationTile(
                conversation: testConversation,
                currentUserPubkey: currentPubkey,
                onTap: () {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text(prefix), findsOneWidget);
        expect(find.textContaining('hidden suffix'), findsNothing);
      });

      testWidgets(
        'renders without crashing when the last message contains an '
        'unpaired UTF-16 surrogate',
        (tester) async {
          // The preview renders through plain Text rather than
          // LinkifiedText, so it does not inherit the span builder's
          // guard and has to sanitize the rumor body itself. Without it
          // the paragraph builder throws during layout.
          // See https://github.com/divinevideo/divine-mobile/issues/6516.
          final testProfile = createTestProfile(displayName: 'Alice');
          final testConversation = createTestConversation(
            lastMessageContent: 'before${String.fromCharCode(0xD83D)}after',
            lastMessageTimestamp: nowUnix,
          );

          await tester.pumpWidget(
            testMaterialApp(
              additionalOverrides: [
                fetchUserProfileProvider(
                  otherPubkey,
                ).overrideWith((ref) async => testProfile),
              ],
              home: Scaffold(
                body: ConversationTile(
                  conversation: testConversation,
                  currentUserPubkey: currentPubkey,
                  onTap: () {},
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(tester.takeException(), isNull);
          expect(find.text('before�after'), findsOneWidget);
        },
      );

      testWidgets(
        'last message preview uses VineTheme.onSurfaceVariant',
        (tester) async {
          // PR #3548 picked onSurfaceVariant for the preview; a later
          // drift slid it back to onSurfaceMuted (one shade darker) and
          // shipped without anyone catching it. Pin the color so the
          // same drift can't recur silently.
          final testProfile = createTestProfile(displayName: 'Alice');
          final testConversation = createTestConversation(
            lastMessageContent: 'Hey, how are you?',
            lastMessageTimestamp: nowUnix,
          );

          await tester.pumpWidget(
            testMaterialApp(
              additionalOverrides: [
                fetchUserProfileProvider(
                  otherPubkey,
                ).overrideWith((ref) async => testProfile),
              ],
              home: Scaffold(
                body: ConversationTile(
                  conversation: testConversation,
                  currentUserPubkey: currentPubkey,
                  onTap: () {},
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          final preview = tester.widget<Text>(find.text('Hey, how are you?'));
          expect(preview.style?.color, equals(VineTheme.onSurfaceVariant));
        },
      );

      testWidgets('previews a sticker message as a sticker', (tester) async {
        final testProfile = createTestProfile(displayName: 'Alice');
        final testConversation = createTestConversation(
          lastMessageContent: ':balloon_dog:',
          lastMessageTimestamp: nowUnix,
        );

        await tester.pumpWidget(
          testMaterialApp(
            additionalOverrides: [
              fetchUserProfileProvider(
                otherPubkey,
              ).overrideWith((ref) async => testProfile),
            ],
            home: Scaffold(
              body: ConversationTile(
                conversation: testConversation,
                currentUserPubkey: currentPubkey,
                onTap: () {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final l10n = lookupAppLocalizations(const Locale('en'));
        expect(find.text(l10n.dmSticker), findsOneWidget);
        expect(find.textContaining(':balloon_dog:'), findsNothing);
      });

      // #3662 — the structured collab invite carries a deterministic
      // plaintext fallback ('...Open diVine to review and accept.') so
      // legacy clients can still see something. Inside diVine that copy
      // is misleading; the conversation list should show a localized
      // label instead.
      testWidgets(
        'replaces legacy collab invite plaintext with localized preview',
        (tester) async {
          final testProfile = createTestProfile(displayName: 'Alice');
          final testConversation = createTestConversation(
            lastMessageContent:
                'You were invited to collaborate on Skate loop. '
                'Open diVine to review and accept.',
            lastMessageTimestamp: nowUnix,
          );

          await tester.pumpWidget(
            testMaterialApp(
              additionalOverrides: [
                fetchUserProfileProvider(
                  otherPubkey,
                ).overrideWith((ref) async => testProfile),
              ],
              home: Scaffold(
                body: ConversationTile(
                  conversation: testConversation,
                  currentUserPubkey: currentPubkey,
                  onTap: () {},
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          final l10n = lookupAppLocalizations(const Locale('en'));
          expect(
            find.text(l10n.inboxConversationCollabInvitePreview),
            findsOneWidget,
          );
          expect(
            find.textContaining('Open diVine to review and accept'),
            findsNothing,
          );
        },
      );

      testWidgets(
        'recognizes a legacy collab invite beyond the preview limit',
        (tester) async {
          final testProfile = createTestProfile(displayName: 'Alice');
          final testConversation = createTestConversation(
            lastMessageContent:
                '${'a' * dmPreviewDisplayCodeUnits} '
                'Open Divine to review and accept.',
            lastMessageTimestamp: nowUnix,
          );

          await tester.pumpWidget(
            testMaterialApp(
              additionalOverrides: [
                fetchUserProfileProvider(
                  otherPubkey,
                ).overrideWith((ref) async => testProfile),
              ],
              home: Scaffold(
                body: ConversationTile(
                  conversation: testConversation,
                  currentUserPubkey: currentPubkey,
                  onTap: () {},
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          final l10n = lookupAppLocalizations(const Locale('en'));
          expect(
            find.text(l10n.inboxConversationCollabInvitePreview),
            findsOneWidget,
          );
          expect(
            find.textContaining('Open Divine to review and accept'),
            findsNothing,
          );
        },
      );

      testWidgets(
        'strips divine.video URL and prefixes a camera icon for shared-video DMs',
        (tester) async {
          // VideoSharingService composes a share DM as
          //   [personal message?]
          //   "title"
          //   <blank>
          //   https://divine.video/video/<id>
          // The conversation preview shouldn't surface the URL; it should
          // render an inline cameraRetro icon (the same glyph as the
          // bottom-nav camera button) followed by the localized share summary.
          final testProfile = createTestProfile(displayName: 'Alice');
          final testConversation = createTestConversation(
            lastMessageContent:
                '"#DIVINE #TEAMFB @shutupphia"\n\n'
                'https://divine.video/video/abc123',
            lastMessageTimestamp: nowUnix,
          );

          await tester.pumpWidget(
            testMaterialApp(
              additionalOverrides: [
                fetchUserProfileProvider(
                  otherPubkey,
                ).overrideWith((ref) async => testProfile),
              ],
              home: Scaffold(
                body: ConversationTile(
                  conversation: testConversation,
                  currentUserPubkey: currentPubkey,
                  onTap: () {},
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(
            find.textContaining(_sharedVideo),
            findsOneWidget,
          );
          expect(
            find.textContaining('https://divine.video'),
            findsNothing,
          );
          final cameraIcon = find.byWidgetPredicate(
            (widget) =>
                widget is DivineIcon &&
                widget.icon == DivineIconName.cameraRetro &&
                widget.color == VineTheme.whiteText,
          );
          expect(cameraIcon, findsOneWidget);
        },
      );

      testWidgets(
        'strips a shared-video URL that names its author',
        (tester) async {
          const author =
              'e7d3e7d3e7d3e7d3e7d3e7d3e7d3e7d3e7d3e7d3e7d3e7d3e7d3e7d3e7d3e7d3';
          final testConversation = createTestConversation(
            lastMessageContent:
                '"Skate loop"\n\n'
                'https://divine.video/video/abc123?author=$author',
            lastMessageTimestamp: nowUnix,
          );

          await tester.pumpWidget(
            testMaterialApp(
              additionalOverrides: [
                fetchUserProfileProvider(otherPubkey).overrideWith(
                  (ref) async => createTestProfile(displayName: 'Alice'),
                ),
              ],
              home: Scaffold(
                body: ConversationTile(
                  conversation: testConversation,
                  currentUserPubkey: currentPubkey,
                  onTap: () {},
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(find.textContaining(_sharedVideo), findsOneWidget);
          expect(find.textContaining('https://divine.video'), findsNothing);
        },
      );

      for (final example in [
        (
          body: 'https://divine.video/video/untitled',
          structured: false,
          expected: _sharedVideo,
        ),
        (
          body: 'Watch this\n\n"Template title"\n\nhttps://divine.video/video/clip',
          structured: false,
          // Preserves quoted lines after removing dmVideoQuotedTitleLine;
          // Text.rich clips this 3rd line at maxLines: 2.
          expected: '$_sharedVideo\nWatch this\n"Template title"',
        ),
        (
          body: '"A personal note"\nnostr:nevent1abc',
          structured: true,
          expected: '$_sharedVideo\n"A personal note"',
        ),
        (
          body: '"Quoted note"\n\nhttps://divine.video/video/untitled',
          structured: false,
          expected: '$_sharedVideo\n"Quoted note"',
        ),
        (
          body: '"Quoted note"\n\nhttps://divine.video/video/untitled',
          structured: true,
          expected: '$_sharedVideo\n"Quoted note"',
        ),
        (
          body: 'Read https://divine.video/video/clip when you can',
          structured: false,
          expected: 'Read https://divine.video/video/clip when you can',
        ),
        (
          body: 'https://example.org/ordinary',
          structured: false,
          expected: 'https://example.org/ordinary',
        ),
      ]) {
        testWidgets('previews ${example.body}', (tester) async {
          await tester.pumpWidget(
            testMaterialApp(
              additionalOverrides: [
                fetchUserProfileProvider(otherPubkey).overrideWith(
                  (ref) async => createTestProfile(displayName: 'Alice'),
                ),
              ],
              home: Scaffold(
                body: ConversationTile(
                  conversation: createTestConversation(
                    lastMessageContent: example.body,
                  ).copyWith(lastMessageIsVideoShare: example.structured),
                  currentUserPubkey: currentPubkey,
                  onTap: () {},
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
          expect(find.textContaining(example.expected), findsOneWidget);
        });
      }

      testWidgets(
        'plain-text preview does not include the camera icon',
        (tester) async {
          final testProfile = createTestProfile(displayName: 'Alice');
          final testConversation = createTestConversation(
            lastMessageContent: 'Hey, how are you?',
            lastMessageTimestamp: nowUnix,
          );

          await tester.pumpWidget(
            testMaterialApp(
              additionalOverrides: [
                fetchUserProfileProvider(
                  otherPubkey,
                ).overrideWith((ref) async => testProfile),
              ],
              home: Scaffold(
                body: ConversationTile(
                  conversation: testConversation,
                  currentUserPubkey: currentPubkey,
                  onTap: () {},
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(
            find.byWidgetPredicate(
              (widget) =>
                  widget is DivineIcon &&
                  widget.icon == DivineIconName.cameraRetro,
            ),
            findsNothing,
          );
        },
      );

      testWidgets('renders unread indicator when conversation is unread', (
        tester,
      ) async {
        final testProfile = createTestProfile(displayName: 'Alice');
        final testConversation = createTestConversation(isRead: false);

        await tester.pumpWidget(
          testMaterialApp(
            additionalOverrides: [
              fetchUserProfileProvider(
                otherPubkey,
              ).overrideWith((ref) async => testProfile),
            ],
            home: Scaffold(
              body: ConversationTile(
                conversation: testConversation,
                currentUserPubkey: currentPubkey,
                onTap: () {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // The unread dot is an 8x8 Container with BoxShape.circle
        final dotFinder = find.byWidgetPredicate(
          (widget) =>
              widget is Container &&
              widget.constraints?.maxWidth == 8 &&
              widget.constraints?.maxHeight == 8,
        );
        expect(dotFinder, findsOneWidget);
      });

      testWidgets(
        'does not render unread indicator when conversation is read',
        (tester) async {
          final testProfile = createTestProfile(displayName: 'Alice');
          final testConversation = createTestConversation();

          await tester.pumpWidget(
            testMaterialApp(
              additionalOverrides: [
                fetchUserProfileProvider(
                  otherPubkey,
                ).overrideWith((ref) async => testProfile),
              ],
              home: Scaffold(
                body: ConversationTile(
                  conversation: testConversation,
                  currentUserPubkey: currentPubkey,
                  onTap: () {},
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          // No 8x8 circle Container should exist
          final dotFinder = find.byWidgetPredicate(
            (widget) =>
                widget is Container &&
                widget.constraints?.maxWidth == 8 &&
                widget.constraints?.maxHeight == 8,
          );
          expect(dotFinder, findsNothing);
        },
      );

      testWidgets('renders emphasized preview when conversation is unread', (
        tester,
      ) async {
        final testProfile = createTestProfile(displayName: 'Alice');
        final testConversation = createTestConversation(
          lastMessageContent: 'Hey, how are you?',
          lastMessageTimestamp: nowUnix,
          isRead: false,
        );

        await tester.pumpWidget(
          testMaterialApp(
            additionalOverrides: [
              fetchUserProfileProvider(
                otherPubkey,
              ).overrideWith((ref) async => testProfile),
            ],
            home: Scaffold(
              body: ConversationTile(
                conversation: testConversation,
                currentUserPubkey: currentPubkey,
                onTap: () {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final preview = tester.widget<Text>(find.text('Hey, how are you?'));
        expect(preview.style?.fontWeight, equals(FontWeight.w600));
        expect(preview.style?.color, equals(VineTheme.whiteText));
      });

      testWidgets('renders muted preview when conversation is read', (
        tester,
      ) async {
        final testProfile = createTestProfile(displayName: 'Alice');
        final testConversation = createTestConversation(
          lastMessageContent: 'Hey, how are you?',
          lastMessageTimestamp: nowUnix,
        );

        await tester.pumpWidget(
          testMaterialApp(
            additionalOverrides: [
              fetchUserProfileProvider(
                otherPubkey,
              ).overrideWith((ref) async => testProfile),
            ],
            home: Scaffold(
              body: ConversationTile(
                conversation: testConversation,
                currentUserPubkey: currentPubkey,
                onTap: () {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final preview = tester.widget<Text>(find.text('Hey, how are you?'));
        expect(preview.style?.fontWeight, equals(FontWeight.w400));
        expect(preview.style?.color, equals(VineTheme.onSurfaceVariant));
      });

      testWidgets('announces unread status in the semantic label', (
        tester,
      ) async {
        final l10n = lookupAppLocalizations(const Locale('en'));
        final testProfile = createTestProfile(displayName: 'Alice');
        final testConversation = createTestConversation(
          lastMessageContent: 'Hey, how are you?',
          lastMessageTimestamp: nowUnix,
          isRead: false,
        );

        await tester.pumpWidget(
          testMaterialApp(
            additionalOverrides: [
              fetchUserProfileProvider(
                otherPubkey,
              ).overrideWith((ref) async => testProfile),
            ],
            home: Scaffold(
              body: ConversationTile(
                conversation: testConversation,
                currentUserPubkey: currentPubkey,
                onTap: () {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final semantics = tester.getSemantics(find.byType(ConversationTile));
        expect(
          semantics.label,
          contains(l10n.inboxConversationTileLabelUnread('Alice')),
        );
      });

      testWidgets('omits the unread prefix from the label when read', (
        tester,
      ) async {
        final l10n = lookupAppLocalizations(const Locale('en'));
        final testProfile = createTestProfile(displayName: 'Alice');
        final testConversation = createTestConversation(
          lastMessageContent: 'Hey, how are you?',
          lastMessageTimestamp: nowUnix,
        );

        await tester.pumpWidget(
          testMaterialApp(
            additionalOverrides: [
              fetchUserProfileProvider(
                otherPubkey,
              ).overrideWith((ref) async => testProfile),
            ],
            home: Scaffold(
              body: ConversationTile(
                conversation: testConversation,
                currentUserPubkey: currentPubkey,
                onTap: () {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final semantics = tester.getSemantics(find.byType(ConversationTile));
        expect(
          semantics.label,
          contains(l10n.inboxConversationTileLabel('Alice')),
        );
        expect(
          semantics.label,
          isNot(contains(l10n.inboxConversationTileLabelUnread('Alice'))),
        );
      });
    });

    group('interactions', () {
      testWidgets('calls onTap when tapped', (tester) async {
        var tapped = false;
        final testProfile = createTestProfile(displayName: 'Alice');
        final testConversation = createTestConversation();

        await tester.pumpWidget(
          testMaterialApp(
            additionalOverrides: [
              fetchUserProfileProvider(
                otherPubkey,
              ).overrideWith((ref) async => testProfile),
            ],
            home: Scaffold(
              body: ConversationTile(
                conversation: testConversation,
                currentUserPubkey: currentPubkey,
                onTap: () => tapped = true,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.tap(find.byType(ConversationTile));
        await tester.pumpAndSettle();

        expect(tapped, isTrue);
      });

      testWidgets('calls onLongPress when long-pressed', (tester) async {
        var longPressed = false;
        final testProfile = createTestProfile(displayName: 'Alice');
        final testConversation = createTestConversation();

        await tester.pumpWidget(
          testMaterialApp(
            additionalOverrides: [
              fetchUserProfileProvider(
                otherPubkey,
              ).overrideWith((ref) async => testProfile),
            ],
            home: Scaffold(
              body: ConversationTile(
                conversation: testConversation,
                currentUserPubkey: currentPubkey,
                onTap: () {},
                onLongPress: () => longPressed = true,
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        await tester.longPress(find.byType(ConversationTile));
        await tester.pumpAndSettle();

        expect(longPressed, isTrue);
      });
    });

    group('highlight', () {
      testWidgets(
        'applies $VineTheme.containerLow background when highlighted',
        (tester) async {
          final testProfile = createTestProfile(displayName: 'Alice');
          final testConversation = createTestConversation();

          await tester.pumpWidget(
            testMaterialApp(
              additionalOverrides: [
                fetchUserProfileProvider(
                  otherPubkey,
                ).overrideWith((ref) async => testProfile),
              ],
              home: Scaffold(
                body: ConversationTile(
                  conversation: testConversation,
                  currentUserPubkey: currentPubkey,
                  highlighted: true,
                  onTap: () {},
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          final decoratedBox = tester.widget<DecoratedBox>(
            find
                .descendant(
                  of: find.byType(ConversationTile),
                  matching: find.byType(DecoratedBox),
                )
                .first,
          );
          final decoration = decoratedBox.decoration as BoxDecoration;
          expect(decoration.color, equals(VineTheme.containerLow));
        },
      );

      testWidgets('has no background color when not highlighted', (
        tester,
      ) async {
        final testProfile = createTestProfile(displayName: 'Alice');
        final testConversation = createTestConversation();

        await tester.pumpWidget(
          testMaterialApp(
            additionalOverrides: [
              fetchUserProfileProvider(
                otherPubkey,
              ).overrideWith((ref) async => testProfile),
            ],
            home: Scaffold(
              body: ConversationTile(
                conversation: testConversation,
                currentUserPubkey: currentPubkey,
                onTap: () {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        final decoratedBox = tester.widget<DecoratedBox>(
          find
              .descendant(
                of: find.byType(ConversationTile),
                matching: find.byType(DecoratedBox),
              )
              .first,
        );
        final decoration = decoratedBox.decoration as BoxDecoration;
        expect(decoration.color, isNull);
      });
    });

    group('fixed-identity overrides (#6283)', () {
      testWidgets('displayNameOverride wins over the resolved profile', (
        tester,
      ) async {
        final testProfile = createTestProfile(displayName: 'Alice');

        await tester.pumpWidget(
          testMaterialApp(
            additionalOverrides: [
              fetchUserProfileProvider(
                otherPubkey,
              ).overrideWith((ref) async => testProfile),
            ],
            home: Scaffold(
              body: ConversationTile(
                conversation: createTestConversation(),
                currentUserPubkey: currentPubkey,
                onTap: () {},
                displayNameOverride: 'Divine Moderation',
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Divine Moderation'), findsOneWidget);
        expect(find.text('Alice'), findsNothing);
      });

      testWidgets('displayNameOverride also wins before the profile '
          'repository is ready', (tester) async {
        // profileRepositoryProvider is null until the relay client is ready,
        // so the tile's fallback is a generated "Adjective Animal N" name.
        // A pinned, known account must never render that.
        await tester.pumpWidget(
          testMaterialApp(
            additionalOverrides: [
              fetchUserProfileProvider(
                otherPubkey,
              ).overrideWith((ref) async => null),
            ],
            home: Scaffold(
              body: ConversationTile(
                conversation: createTestConversation(),
                currentUserPubkey: currentPubkey,
                onTap: () {},
                displayNameOverride: 'Divine Moderation',
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Divine Moderation'), findsOneWidget);
        expect(
          find.text(UserProfile.defaultDisplayNameFor(otherPubkey)),
          findsNothing,
        );
      });

      testWidgets('subtitleOverride replaces the message preview', (
        tester,
      ) async {
        await tester.pumpWidget(
          testMaterialApp(
            additionalOverrides: [
              fetchUserProfileProvider(
                otherPubkey,
              ).overrideWith((ref) async => null),
            ],
            home: Scaffold(
              body: ConversationTile(
                conversation: createTestConversation(
                  lastMessageContent: 'Hello',
                ),
                currentUserPubkey: currentPubkey,
                onTap: () {},
                subtitleOverride: 'Bugs, moderation, account stuff.',
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('Bugs, moderation, account stuff.'), findsOneWidget);
        expect(find.text('Hello'), findsNothing);
      });

      testWidgets('advertises no long-press hint when no handler is given', (
        tester,
      ) async {
        await tester.pumpWidget(
          testMaterialApp(
            additionalOverrides: [
              fetchUserProfileProvider(
                otherPubkey,
              ).overrideWith((ref) async => null),
            ],
            home: Scaffold(
              body: ConversationTile(
                conversation: createTestConversation(),
                currentUserPubkey: currentPubkey,
                onTap: () {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        // The hint is a promise to assistive tech; without onLongPress there
        // is no action sheet to open, so promising one is a lie.
        expect(tileSemantics(tester).hintOverrides?.onLongPressHint, isNull);
      });

      testWidgets('keeps the long-press hint when a handler IS given', (
        tester,
      ) async {
        await tester.pumpWidget(
          testMaterialApp(
            additionalOverrides: [
              fetchUserProfileProvider(
                otherPubkey,
              ).overrideWith((ref) async => null),
            ],
            home: Scaffold(
              body: ConversationTile(
                conversation: createTestConversation(),
                currentUserPubkey: currentPubkey,
                onTap: () {},
                onLongPress: () {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(
          tileSemantics(tester).hintOverrides?.onLongPressHint,
          isNotNull,
        );
      });
    });

    group('moderation avatar (#6283)', () {
      final moderationPubkey = kPinnedOfficialAccounts
          .firstWhere((account) => account.role == 'moderation')
          .pubkeyHex;

      Finder lockFinder() => find.byWidgetPredicate(
        (widget) =>
            widget is DivineIcon && widget.icon == DivineIconName.lockSimple,
        description: 'closed-thread lock',
      );

      Finder moderationMarkFinder() => find.byWidgetPredicate(
        (widget) =>
            widget is DivineIcon && widget.icon == DivineIconName.divineMark,
        description: 'bundled Divine mark',
      );

      Future<void> pumpTileFor(
        WidgetTester tester,
        String counterparty, {
        String? picture,
      }) async {
        await tester.pumpWidget(
          testMaterialApp(
            additionalOverrides: [
              fetchUserProfileProvider(counterparty).overrideWith(
                (ref) async => UserProfile(
                  pubkey: counterparty,
                  displayName: 'Divine Moderation',
                  picture: picture,
                  rawData: const {},
                  createdAt: now,
                  eventId:
                      'cccccccccccccccccccccccccccccccccccccccccccccccccc'
                      'cccccccccccccc',
                ),
              ),
            ],
            home: Scaffold(
              body: ConversationTile(
                conversation: DmConversation(
                  id:
                      'dddddddddddddddddddddddddddddddddddddddddddddddddd'
                      'dddddddddddddd',
                  participantPubkeys: [currentPubkey, counterparty],
                  isGroup: false,
                  createdAt: nowUnix,
                ),
                currentUserPubkey: currentPubkey,
                onTap: () {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      testWidgets('an ordinary account keeps its kind-0 picture', (
        tester,
      ) async {
        await pumpTileFor(
          tester,
          otherPubkey,
          picture: 'https://divine.video/avatar.png',
        );

        expect(find.byType(VineCachedImage), findsOneWidget);
        expect(moderationMarkFinder(), findsNothing);
      });

      testWidgets('the moderation account renders the bundled mark instead '
          'of its kind-0 picture', (tester) async {
        // divine-logo.svg colours itself through a <style> block that
        // flutter_svg's parser discards, so the account's own picture paints
        // opaque black on the dark inbox surface.
        await pumpTileFor(
          tester,
          moderationPubkey,
          picture: 'https://divine.video/divine-logo.svg',
        );

        expect(moderationMarkFinder(), findsOneWidget);
        expect(find.byType(VineCachedImage), findsNothing);
        final emblem = tester.widget<DivineIcon>(moderationMarkFinder());
        expect(emblem.color, VineTheme.onPrimaryButton);
        // UserAvatar paints nothing behind fixed artwork, so the avatar's own
        // fill is all that keeps the dark mark visible on a dark inbox.
        final fill = tester.widget<ColoredBox>(
          find.descendant(
            of: find.byType(ModerationAvatar),
            matching: find.byType(ColoredBox),
          ),
        );
        expect(
          contrastRatio(emblem.color!, fill.color),
          greaterThanOrEqualTo(3),
        );
        // A square avatar would crop the 3.8:1 wordmark to its middle.
        expect(
          find.byWidgetPredicate(
            (widget) =>
                widget is DivineIcon && widget.icon == DivineIconName.logo,
          ),
          findsNothing,
        );
      });

      testWidgets('a retired moderation pubkey is covered too', (tester) async {
        // A thread opened before the #2321 rotation stays keyed on the old
        // pubkey, and it is the same team on the other end of it.
        await pumpTileFor(tester, kLegacyModerationPubkeys.first);

        expect(moderationMarkFinder(), findsOneWidget);
      });

      // The cases above stub a kind-0 that already carries the right name, so
      // they cannot catch the naming half. A retired key is the case that
      // still has no kind-0 to read anywhere — funnelcake answers for it with
      // `profile: null`, which maps to `UserProfileNotPublished` and
      // short-circuits the relay fallback outright, so the lookup can only
      // return null (#6416). The CURRENT key does resolve today: its kind-0
      // (`17e11af3…`, 2026-03-12) is on relay.divine.video and funnelcake
      // serves it — see mobile/docs/RETIRED_MODERATION_KEYS.md. The
      // substitution still has to hold for both, because a name the viewer
      // has never seen on an enforcement notice is the failure either way.
      group('with no profile to resolve', () {
        final l10n = lookupAppLocalizations(const Locale('en'));

        Future<void> pumpUnprofiledTileFor(
          WidgetTester tester,
          String counterparty,
        ) async {
          await tester.pumpWidget(
            testMaterialApp(
              additionalOverrides: [
                fetchUserProfileProvider(
                  counterparty,
                ).overrideWith((ref) async => null),
              ],
              home: Scaffold(
                body: ConversationTile(
                  conversation: DmConversation(
                    id:
                        'dddddddddddddddddddddddddddddddddddddddddddddddddd'
                        'dddddddddddddd',
                    participantPubkeys: [currentPubkey, counterparty],
                    isGroup: false,
                    createdAt: nowUnix,
                  ),
                  currentUserPubkey: currentPubkey,
                  onTap: () {},
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();
        }

        testWidgets('a retired thread is still named as moderation', (
          tester,
        ) async {
          final retired = kLegacyModerationPubkeys.first;

          await pumpUnprofiledTileFor(tester, retired);

          expect(find.text(l10n.inboxSupportRowTitle), findsOneWidget);
          expect(find.text(l10n.dmRetiredThreadClosedTitle), findsOneWidget);
          // Without the override this row rendered Divine's own mark
          // beside a generated "Adjective Animal N" stranger.
          expect(
            find.text(UserProfile.defaultDisplayNameFor(retired)),
            findsNothing,
          );
        });

        testWidgets('a retired thread is marked closed, not previewed', (
          tester,
        ) async {
          // Name and mark are deliberately identical to the live pinned
          // support row, so the closed sentence used to be the only thing
          // separating them — rendered in the preview's own slot, font and
          // colour, which reads as "the last thing they said" rather than as
          // a status (#7847). The lock is what makes it scan as one.
          await pumpUnprofiledTileFor(tester, kLegacyModerationPubkeys.first);

          expect(lockFinder(), findsOneWidget);
        });

        // #10151. A room send is refused whole when any member is, so a room
        // that includes a retired key is closed wherever that member sorts.
        testWidgets('a group with a retired member is marked closed, not '
            'previewed', (tester) async {
          await tester.pumpWidget(
            testMaterialApp(
              additionalOverrides: [
                fetchUserProfileProvider(
                  otherPubkey,
                ).overrideWith((ref) async => null),
              ],
              home: Scaffold(
                body: ConversationTile(
                  conversation: DmConversation(
                    id: 'e' * 64,
                    participantPubkeys: [
                      currentPubkey,
                      otherPubkey,
                      kLegacyModerationPubkeys.first,
                    ],
                    isGroup: true,
                    createdAt: nowUnix,
                    lastMessageContent: 'the last thing said',
                  ),
                  currentUserPubkey: currentPubkey,
                  onTap: () {},
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          expect(lockFinder(), findsOneWidget);
          expect(find.text('the last thing said'), findsNothing);
        });

        // #10151. A room's members are whoever its author listed, so a room
        // is never named for the moderation account in it, even in
        // production, where that account's own profile carries Divine's name.
        testWidgets('a room that includes the moderation account is named for '
            'another member', (tester) async {
          final l10n = lookupAppLocalizations(const Locale('en'));
          await tester.pumpWidget(
            testMaterialApp(
              additionalOverrides: [
                fetchUserProfileProvider(moderationPubkey).overrideWith(
                  (ref) async => UserProfile(
                    pubkey: moderationPubkey,
                    displayName: l10n.inboxSupportRowTitle,
                    rawData: const {},
                    createdAt: DateTime(2026),
                    eventId: 'f' * 64,
                  ),
                ),
                fetchUserProfileProvider(
                  otherPubkey,
                ).overrideWith((ref) async => null),
              ],
              home: Scaffold(
                body: ConversationTile(
                  conversation: DmConversation(
                    id: 'e' * 64,
                    participantPubkeys: [
                      currentPubkey,
                      moderationPubkey,
                      otherPubkey,
                    ],
                    isGroup: true,
                    createdAt: nowUnix,
                  ),
                  currentUserPubkey: currentPubkey,
                  onTap: () {},
                ),
              ),
            ),
          );
          await tester.pumpAndSettle();

          // Named for the other member alone: the moderation account is
          // neither the room's name nor one of the names listed.
          expect(
            find.text(UserProfile.defaultDisplayNameFor(otherPubkey)),
            findsOneWidget,
          );
          expect(find.textContaining(l10n.inboxSupportRowTitle), findsNothing);
        });

        testWidgets('a live moderation thread carries no lock', (
          tester,
        ) async {
          await pumpUnprofiledTileFor(tester, moderationPubkey);

          expect(lockFinder(), findsNothing);
        });

        testWidgets('an ordinary thread carries no lock', (tester) async {
          await pumpUnprofiledTileFor(tester, otherPubkey);

          expect(lockFinder(), findsNothing);
        });

        testWidgets('the current key is named without a kind-0 too', (
          tester,
        ) async {
          await pumpUnprofiledTileFor(tester, moderationPubkey);

          expect(find.text(l10n.inboxSupportRowTitle), findsOneWidget);
        });

        testWidgets(
          'an ordinary account still falls back to a generated name',
          (
            tester,
          ) async {
            await pumpUnprofiledTileFor(tester, otherPubkey);

            expect(
              find.text(UserProfile.defaultDisplayNameFor(otherPubkey)),
              findsOneWidget,
            );
            expect(find.text(l10n.inboxSupportRowTitle), findsNothing);
          },
        );
      });
    });

    // Official branding follows recorded custody (#9963): a retired key keeps
    // Divine's name and mark only while nobody can sign as it. The
    // closed-thread treatment is a safety behavior and holds for every custody.
    group('a retired moderation key, by recorded custody (#9963)', () {
      final l10n = lookupAppLocalizations(const Locale('en'));
      final retired = shippedRetiredKey;

      Finder moderationMarkFinder() => find.byWidgetPredicate(
        (widget) =>
            widget is DivineIcon && widget.icon == DivineIconName.divineMark,
        description: 'bundled Divine mark',
      );

      Finder lockFinder() => find.byWidgetPredicate(
        (widget) =>
            widget is DivineIcon && widget.icon == DivineIconName.lockSimple,
        description: 'closed-thread lock',
      );

      Future<void> pumpTileFor(
        WidgetTester tester,
        RetiredKeyCustody custody,
      ) async {
        await tester.pumpWidget(
          testMaterialApp(
            additionalOverrides: [
              retiredKeyCustody(custody),
              // The key's holder controls its kind-0, so the test gives it one
              // that tries to look official.
              fetchUserProfileProvider(retired).overrideWith(
                (ref) async => UserProfile(
                  pubkey: retired,
                  displayName: 'Looks Official',
                  picture: 'https://example.invalid/looks-official.png',
                  rawData: const {},
                  createdAt: now,
                  eventId: 'c' * 64,
                ),
              ),
            ],
            home: Scaffold(
              body: ConversationTile(
                conversation: DmConversation(
                  id: 'd' * 64,
                  participantPubkeys: [currentPubkey, retired],
                  isGroup: false,
                  createdAt: nowUnix,
                ),
                currentUserPubkey: currentPubkey,
                onTap: () {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      for (final custody in keptCustodies) {
        testWidgets("${custody.name}: keeps Divine's name and mark", (
          tester,
        ) async {
          await pumpTileFor(tester, custody);

          expect(find.text(l10n.inboxSupportRowTitle), findsOneWidget);
          expect(moderationMarkFinder(), findsOneWidget);
          expect(find.text(l10n.dmFormerModerationAccountName), findsNothing);
        });
      }

      for (final custody in withdrawnCustodies) {
        testWidgets('${custody.name}: neutral label, no mark, no picture', (
          tester,
        ) async {
          await pumpTileFor(tester, custody);

          expect(find.text(l10n.dmFormerModerationAccountName), findsOneWidget);
          expect(find.text(l10n.inboxSupportRowTitle), findsNothing);
          expect(find.text('Looks Official'), findsNothing);
          expect(moderationMarkFinder(), findsNothing);
          expect(find.byType(VineCachedImage), findsNothing);
        });
      }

      for (final custody in RetiredKeyCustody.values) {
        testWidgets('${custody.name}: the thread still reads as closed', (
          tester,
        ) async {
          await pumpTileFor(tester, custody);

          expect(lockFinder(), findsOneWidget);
          expect(find.text(l10n.dmRetiredThreadClosedTitle), findsOneWidget);
        });
      }
    });

    group('deleted accounts', () {
      Future<void> pumpTile(
        WidgetTester tester, {
        required bool vanished,
        Locale? locale,
        bool identityResolving = false,
        bool settle = true,
      }) async {
        await tester.pumpWidget(
          testMaterialApp(
            locale: locale,
            additionalOverrides: [
              fetchUserProfileProvider(otherPubkey).overrideWith(
                (ref) async => createTestProfile(displayName: 'meylis.divine'),
              ),
              profileVanishedProvider(
                otherPubkey,
              ).overrideWith((ref) => vanished),
              profileIdentityResolvingProvider(
                otherPubkey,
              ).overrideWithValue(identityResolving),
            ],
            home: Scaffold(
              body: ConversationTile(
                conversation: createTestConversation(
                  lastMessageContent: 'hi',
                  lastMessageTimestamp: nowUnix,
                ),
                currentUserPubkey: currentPubkey,
                onTap: () {},
              ),
            ),
          ),
        );
        if (settle) {
          await tester.pumpAndSettle();
        } else {
          await tester.pump();
          await tester.pump();
        }
      }

      testWidgets('replaces the display name for a deleted account', (
        tester,
      ) async {
        await pumpTile(tester, vanished: true);

        final l10n = lookupAppLocalizations(const Locale('en'));
        expect(find.text(l10n.profileDeletedAccountName), findsOneWidget);
        expect(find.text('meylis.divine'), findsNothing);
      });

      testWidgets('reads the deleted-account copy from l10n', (tester) async {
        // Pump in German and require the German string. Asserting the German
        // copy is *absent* from an English pump passes whether or not the
        // widget reads l10n, so it proved nothing.
        await pumpTile(tester, vanished: true, locale: const Locale('de'));

        final de = lookupAppLocalizations(const Locale('de'));
        expect(find.text(de.profileDeletedAccountName), findsOneWidget);
      });

      testWidgets('drops the avatar for a deleted account', (tester) async {
        await pumpTile(tester, vanished: true);

        expect(find.byType(VineCachedImage), findsNothing);
      });

      testWidgets('does not hide a deleted identity behind profile loading', (
        tester,
      ) async {
        await pumpTile(
          tester,
          vanished: true,
          identityResolving: true,
          settle: false,
        );

        final l10n = lookupAppLocalizations(const Locale('en'));
        expect(find.text(l10n.profileDeletedAccountName), findsOneWidget);
        expect(
          tileSemantics(tester).label,
          contains(l10n.profileDeletedAccountName),
        );
        expect(
          tester
              .widgetList<Skeletonizer>(find.bySubtype<Skeletonizer>())
              .every((skeletonizer) => !skeletonizer.enabled),
          isTrue,
        );
      });

      testWidgets('leaves a live account untouched', (tester) async {
        await pumpTile(tester, vanished: false);

        final l10n = lookupAppLocalizations(const Locale('en'));
        expect(find.text('meylis.divine'), findsOneWidget);
        expect(find.text(l10n.profileDeletedAccountName), findsNothing);
      });

      testWidgets('keeps the last message so the thread stays readable', (
        tester,
      ) async {
        // The messages are the viewer's own copy — a vanish cannot retract
        // them, and hiding them would destroy the viewer's history.
        await pumpTile(tester, vanished: true);

        expect(find.text('hi'), findsOneWidget);
      });
    });

    // #8428. A group row is titled for the room, so a preview that does not
    // say who wrote the last message reads as if the room said it.
    group('group preview sender (#8428)', () {
      const memberPubkey =
          'cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc';
      final l10n = lookupAppLocalizations(const Locale('en'));

      DmConversation conversationWith({
        required String? lastSender,
        String? content = 'see you at 8',
        bool isGroup = true,
        String? subject,
        String? lastMessageSubject,
      }) => DmConversation(
        id: 'dddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddd',
        participantPubkeys: isGroup
            ? const [currentPubkey, otherPubkey, memberPubkey]
            : const [currentPubkey, otherPubkey],
        isGroup: isGroup,
        createdAt: nowUnix,
        lastMessageContent: content,
        lastMessageSubject: lastMessageSubject,
        lastMessageTimestamp: nowUnix,
        lastMessageSenderPubkey: lastSender,
        subject: subject,
      );

      UserProfile memberProfile(String name) => UserProfile(
        pubkey: memberPubkey,
        displayName: name,
        rawData: const {},
        createdAt: now,
        eventId: 'c' * 64,
      );

      Future<void> pumpRow(
        WidgetTester tester,
        DmConversation conversation, {
        bool memberVanished = false,
        bool memberResolving = false,
        bool memberHasProfile = true,
      }) async {
        await tester.pumpWidget(
          testMaterialApp(
            additionalOverrides: [
              fetchUserProfileProvider(
                otherPubkey,
              ).overrideWith(
                (ref) async => createTestProfile(displayName: 'Alice'),
              ),
              fetchUserProfileProvider(
                memberPubkey,
              ).overrideWith(
                (ref) async => memberHasProfile ? memberProfile('Bob') : null,
              ),
              profileVanishedProvider(
                memberPubkey,
              ).overrideWith((ref) => memberVanished),
              profileIdentityResolvingProvider(
                memberPubkey,
              ).overrideWithValue(memberResolving),
            ],
            home: Scaffold(
              body: ConversationTile(
                conversation: conversation,
                currentUserPubkey: currentPubkey,
                onTap: () {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      String prefixFor(String name) =>
          l10n.inboxConversationPreviewSenderPrefix(name);

      testWidgets('leads the preview with the member who wrote it', (
        tester,
      ) async {
        await pumpRow(tester, conversationWith(lastSender: memberPubkey));

        expect(find.text('${prefixFor('Bob')}see you at 8'), findsOneWidget);
        // The room keeps its own title; the sender is not the row's name.
        expect(find.text('Bob'), findsNothing);
      });

      testWidgets('leaves the preview alone when the viewer wrote it', (
        tester,
      ) async {
        await pumpRow(tester, conversationWith(lastSender: currentPubkey));

        expect(find.text('see you at 8'), findsOneWidget);
      });

      testWidgets('recognises the viewer whatever case the key is stored in', (
        tester,
      ) async {
        await pumpRow(
          tester,
          conversationWith(lastSender: currentPubkey.toUpperCase()),
        );

        expect(find.text('see you at 8'), findsOneWidget);
      });

      testWidgets('leaves a one-to-one preview alone', (tester) async {
        await pumpRow(
          tester,
          conversationWith(lastSender: otherPubkey, isGroup: false),
        );

        expect(find.text('see you at 8'), findsOneWidget);
        expect(find.textContaining(prefixFor('Alice')), findsNothing);
      });

      testWidgets('leaves a preview alone when the row never recorded who '
          'wrote it', (tester) async {
        await pumpRow(tester, conversationWith(lastSender: null));

        expect(find.text('see you at 8'), findsOneWidget);
      });

      testWidgets('leads a shared-video preview too, ahead of its camera '
          'icon', (tester) async {
        await pumpRow(
          tester,
          conversationWith(
            lastSender: memberPubkey,
            content: '"Skate loop"\n\nhttps://divine.video/video/abc123',
          ),
        );

        final preview = tester.widget<Text>(
          find.textContaining(_sharedVideo),
        );
        expect(preview.textSpan!.toPlainText(), startsWith(prefixFor('Bob')));
        expect(find.textContaining('https://divine.video'), findsNothing);
        expect(
          find.byWidgetPredicate(
            (widget) =>
                widget is DivineIcon &&
                widget.icon == DivineIconName.cameraRetro,
          ),
          findsOneWidget,
        );
      });

      testWidgets('names a deleted account as one, not by its last name', (
        tester,
      ) async {
        await pumpRow(
          tester,
          conversationWith(lastSender: memberPubkey),
          memberVanished: true,
        );

        expect(
          find.text(
            '${prefixFor(l10n.profileDeletedAccountName)}see you at 8',
          ),
          findsOneWidget,
        );
      });

      // A rename carries no text: the row says who renamed the group.
      group('after a rename', () {
        testWidgets('names the member who renamed it', (tester) async {
          await pumpRow(
            tester,
            conversationWith(
              lastSender: memberPubkey,
              content: '',
              subject: 'Pier crew',
              lastMessageSubject: 'Pier crew',
            ),
          );

          expect(
            find.text(l10n.inboxGroupRenamedBy('Bob', 'Pier crew')),
            findsOneWidget,
          );
          expect(find.textContaining(prefixFor('Bob')), findsNothing);
        });

        testWidgets('says "You" when the viewer renamed it', (tester) async {
          await pumpRow(
            tester,
            conversationWith(
              lastSender: currentPubkey,
              content: '',
              subject: 'Pier crew',
              lastMessageSubject: 'Pier crew',
            ),
          );

          expect(
            find.text(l10n.inboxGroupRenamedByYou('Pier crew')),
            findsOneWidget,
          );
        });

        testWidgets('names no one while the member is still being resolved', (
          tester,
        ) async {
          await pumpRow(
            tester,
            conversationWith(
              lastSender: memberPubkey,
              content: '',
              subject: 'Pier crew',
              lastMessageSubject: 'Pier crew',
            ),
            memberResolving: true,
            memberHasProfile: false,
          );

          expect(
            find.text(l10n.inboxGroupRenamed('Pier crew')),
            findsOneWidget,
          );
        });

        // A rename still sending, or one that landed after a newer rename,
        // gave a name the room no longer carries.
        testWidgets('names the name that message gave, not the room name', (
          tester,
        ) async {
          await pumpRow(
            tester,
            conversationWith(
              lastSender: currentPubkey,
              content: '',
              subject: 'Old',
              lastMessageSubject: 'New',
            ),
          );

          expect(find.text(l10n.inboxGroupRenamedByYou('New')), findsOneWidget);
          expect(find.text(l10n.inboxGroupRenamedByYou('Old')), findsNothing);
          expect(find.text('Old'), findsOneWidget, reason: 'the row title');
        });

        testWidgets('reads a message with no text and no name as no rename', (
          tester,
        ) async {
          await pumpRow(
            tester,
            conversationWith(
              lastSender: memberPubkey,
              content: '',
              subject: 'Pier crew',
            ),
          );

          expect(
            find.text(l10n.inboxGroupRenamedBy('Bob', 'Pier crew')),
            findsNothing,
          );
          expect(find.text(prefixFor('Bob')), findsOneWidget);
        });

        testWidgets('keeps a message with text as the preview', (
          tester,
        ) async {
          await pumpRow(
            tester,
            conversationWith(lastSender: memberPubkey, subject: 'Pier crew'),
          );

          expect(find.text('${prefixFor('Bob')}see you at 8'), findsOneWidget);
          expect(
            find.text(l10n.inboxGroupRenamedBy('Bob', 'Pier crew')),
            findsNothing,
          );
        });

        // A one-to-one has no group to rename, whatever another client tags
        // its messages with.
        testWidgets('reads no rename in a one-to-one', (tester) async {
          await pumpRow(
            tester,
            conversationWith(
              lastSender: otherPubkey,
              content: '',
              isGroup: false,
              subject: 'Topic',
              lastMessageSubject: 'Topic',
            ),
          );

          expect(find.text('Alice'), findsOneWidget);
          expect(find.textContaining('Topic'), findsNothing);
        });
      });

      testWidgets('shows the bare preview while the writer is still being '
          'resolved, never a generated name', (tester) async {
        await pumpRow(
          tester,
          conversationWith(lastSender: memberPubkey),
          memberResolving: true,
          memberHasProfile: false,
        );

        expect(find.text('see you at 8'), findsOneWidget);
        expect(
          find.textContaining(UserProfile.defaultDisplayNameFor(memberPubkey)),
          findsNothing,
        );
      });
    });

    group('a group with a blocked member (#10150)', () {
      const memberPubkey =
          'cccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccccc';
      const lastMessage = 'see you at 8';
      final l10n = lookupAppLocalizations(const Locale('en'));

      DmConversation conversationWith({
        required String lastSender,
        bool isGroup = true,
      }) => DmConversation(
        id: 'dddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddd',
        participantPubkeys: isGroup
            ? const [currentPubkey, otherPubkey, memberPubkey]
            : const [currentPubkey, otherPubkey],
        isGroup: isGroup,
        createdAt: nowUnix,
        lastMessageContent: lastMessage,
        lastMessageTimestamp: nowUnix,
        lastMessageSenderPubkey: lastSender,
      );

      Future<ContentBlocklistRepository> blocklistBlocking(
        WidgetTester tester,
        List<String> pubkeys,
      ) async {
        final blocklist = ContentBlocklistRepository();
        addTearDown(blocklist.dispose);
        await tester.runAsync(
          () => blocklist.blockUsers(pubkeys, ourPubkey: currentPubkey),
        );
        expect(pubkeys.every(blocklist.isBlocked), isTrue);
        return blocklist;
      }

      Future<void> pumpRow(
        WidgetTester tester,
        DmConversation conversation, {
        required ContentBlocklistRepository blocklist,
      }) async {
        await tester.pumpWidget(
          testMaterialApp(
            additionalOverrides: [
              contentBlocklistRepositoryProvider.overrideWithValue(blocklist),
              fetchUserProfileProvider(otherPubkey).overrideWith(
                (ref) async => createTestProfile(displayName: 'Alice'),
              ),
              fetchUserProfileProvider(memberPubkey).overrideWith(
                (ref) async => UserProfile(
                  pubkey: memberPubkey,
                  displayName: 'Bob',
                  rawData: const {},
                  createdAt: now,
                  eventId: 'c' * 64,
                ),
              ),
            ],
            home: Scaffold(
              body: ConversationTile(
                conversation: conversation,
                currentUserPubkey: currentPubkey,
                onTap: () {},
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();
      }

      String prefixFor(String name) =>
          l10n.inboxConversationPreviewSenderPrefix(name);

      testWidgets(
        "shows Hidden message instead of a blocked member's last message",
        (tester) async {
          final blocklist = await blocklistBlocking(tester, [memberPubkey]);

          await pumpRow(
            tester,
            conversationWith(lastSender: memberPubkey),
            blocklist: blocklist,
          );

          expect(find.text(l10n.dmHiddenMessageLabel), findsOneWidget);
          expect(find.textContaining(lastMessage), findsNothing);
          // The "Name: " lead would name the person the viewer blocked.
          expect(find.textContaining(prefixFor('Bob')), findsNothing);
        },
      );

      testWidgets(
        "shows Hidden message for a member on the viewer's own mute list",
        (tester) async {
          // A mute hides a member without blocking them, so only the DM-hide
          // set can answer this.
          final blocklist = _MockContentBlocklistRepository();
          when(() => blocklist.isBlocked(any())).thenReturn(false);
          when(
            () => blocklist.shouldFilterFromDms(any()),
          ).thenAnswer(
            (invocation) =>
                invocation.positionalArguments.first == memberPubkey,
          );

          await pumpRow(
            tester,
            conversationWith(lastSender: memberPubkey),
            blocklist: blocklist,
          );

          expect(find.text(l10n.dmHiddenMessageLabel), findsOneWidget);
          expect(find.textContaining(lastMessage), findsNothing);
        },
      );

      testWidgets(
        "keeps a visible member's last message in a group with a blocked "
        'member',
        (tester) async {
          final blocklist = await blocklistBlocking(tester, [otherPubkey]);

          await pumpRow(
            tester,
            conversationWith(lastSender: memberPubkey),
            blocklist: blocklist,
          );

          expect(find.text('${prefixFor('Bob')}$lastMessage'), findsOneWidget);
          expect(find.text(l10n.dmHiddenMessageLabel), findsNothing);
        },
      );

      testWidgets('keeps a one-to-one preview unchanged', (tester) async {
        final blocklist = await blocklistBlocking(tester, [otherPubkey]);

        await pumpRow(
          tester,
          conversationWith(lastSender: otherPubkey, isGroup: false),
          blocklist: blocklist,
        );

        expect(find.text(lastMessage), findsOneWidget);
        expect(find.text(l10n.dmHiddenMessageLabel), findsNothing);
      });

      testWidgets('keeps the preview of a group where every member is '
          'blocked, like a blocked one-to-one', (tester) async {
        final blocklist = await blocklistBlocking(tester, [
          otherPubkey,
          memberPubkey,
        ]);

        await pumpRow(
          tester,
          conversationWith(lastSender: memberPubkey),
          blocklist: blocklist,
        );

        expect(find.text('${prefixFor('Bob')}$lastMessage'), findsOneWidget);
        expect(find.text(l10n.dmHiddenMessageLabel), findsNothing);
      });

      group('read as the inbox reads it', () {
        const visibleMessage = 'running late';

        // The unread dot is the tile's only 8x8 box.
        final unreadDot = find.byWidgetPredicate(
          (widget) =>
              widget is Container &&
              widget.constraints?.maxWidth == 8 &&
              widget.constraints?.maxHeight == 8,
        );

        /// The stored row — unread, last written by the blocked member — read
        /// through the pass the Messages list and its badge share, with the
        /// repository answering what the members the viewer sees last wrote.
        Future<DmConversation> rowAsSeen({
          required ContentBlocklistRepository blocklist,
          required DmVisibleActivity visibleActivity,
        }) async {
          final stored = conversationWith(
            lastSender: memberPubkey,
          ).copyWith(isRead: false);
          final dmRepository = _MockDmRepository();
          when(
            () => dmRepository.visibleActivityExcluding({
              stored.id: {memberPubkey},
            }),
          ).thenAnswer((_) async => {stored.id: visibleActivity});
          final seen = await dmConversationsAsSeen(
            conversations: [stored],
            currentUserPubkey: currentPubkey,
            isHidden: blocklist.shouldFilterFromDms,
            isBlockedByUs: blocklist.isBlocked,
            dmRepository: dmRepository,
          );
          return seen.single;
        }

        testWidgets('shows no unread dot or emphasis when only the blocked '
            'member wrote after the read cursor', (tester) async {
          final blocklist = await blocklistBlocking(tester, [memberPubkey]);
          final row = await rowAsSeen(
            blocklist: blocklist,
            visibleActivity: (
              lastMessageContent: visibleMessage,
              lastMessageTimestamp: nowUnix - 60,
              lastMessageSenderPubkey: otherPubkey,
              lastMessageIsVideoShare: false,
              lastMessageSubject: null,
              hasUnread: false,
            ),
          );

          await pumpRow(tester, row, blocklist: blocklist);

          expect(unreadDot, findsNothing);
          final preview = tester.widget<Text>(
            find.text('${prefixFor('Alice')}$visibleMessage'),
          );
          expect(preview.style?.fontWeight, equals(FontWeight.w400));
          expect(find.textContaining(lastMessage), findsNothing);
        });

        testWidgets('keeps the unread dot when a visible member wrote after '
            'the read cursor', (tester) async {
          final blocklist = await blocklistBlocking(tester, [memberPubkey]);
          final row = await rowAsSeen(
            blocklist: blocklist,
            visibleActivity: (
              lastMessageContent: visibleMessage,
              lastMessageTimestamp: nowUnix - 60,
              lastMessageSenderPubkey: otherPubkey,
              lastMessageIsVideoShare: false,
              lastMessageSubject: null,
              hasUnread: true,
            ),
          );

          await pumpRow(tester, row, blocklist: blocklist);

          expect(unreadDot, findsOneWidget);
          final preview = tester.widget<Text>(
            find.text('${prefixFor('Alice')}$visibleMessage'),
          );
          expect(preview.style?.fontWeight, equals(FontWeight.w600));
        });

        testWidgets('shows Hidden message without a dot or emphasis when '
            'nobody else wrote in the room', (tester) async {
          final blocklist = await blocklistBlocking(tester, [memberPubkey]);
          final row = await rowAsSeen(
            blocklist: blocklist,
            visibleActivity: (
              lastMessageContent: null,
              lastMessageTimestamp: null,
              lastMessageSenderPubkey: null,
              lastMessageIsVideoShare: false,
              lastMessageSubject: null,
              hasUnread: false,
            ),
          );

          await pumpRow(tester, row, blocklist: blocklist);

          expect(unreadDot, findsNothing);
          final preview = tester.widget<Text>(
            find.text(l10n.dmHiddenMessageLabel),
          );
          expect(preview.style?.fontWeight, equals(FontWeight.w400));
        });
      });

      testWidgets('shows the last message again once the member is unblocked', (
        tester,
      ) async {
        final blocklist = await blocklistBlocking(tester, [memberPubkey]);
        await pumpRow(
          tester,
          conversationWith(lastSender: memberPubkey),
          blocklist: blocklist,
        );
        expect(find.text(l10n.dmHiddenMessageLabel), findsOneWidget);

        await tester.runAsync(() => blocklist.unblockUser(memberPubkey));
        ProviderScope.containerOf(
          tester.element(find.byType(ConversationTile)),
        ).read(blocklistVersionProvider.notifier).increment();
        await tester.pumpAndSettle();

        expect(find.text('${prefixFor('Bob')}$lastMessage'), findsOneWidget);
        expect(find.text(l10n.dmHiddenMessageLabel), findsNothing);
      });

      group('names the row', () {
        testWidgets('for a member the viewer has not blocked', (tester) async {
          final blocklist = await blocklistBlocking(tester, [otherPubkey]);

          await pumpRow(
            tester,
            conversationWith(lastSender: memberPubkey),
            blocklist: blocklist,
          );

          // The blocked member is not listed either.
          expect(find.text('Bob'), findsOneWidget);
          expect(find.textContaining('Alice'), findsNothing);
        });

        testWidgets("for a member who is not on the viewer's own mute list", (
          tester,
        ) async {
          // A mute hides a member without blocking them, so only the DM-hide
          // set can answer this.
          final blocklist = _MockContentBlocklistRepository();
          when(() => blocklist.isBlocked(any())).thenReturn(false);
          when(() => blocklist.shouldFilterFromDms(any())).thenAnswer(
            (invocation) => invocation.positionalArguments.first == otherPubkey,
          );

          await pumpRow(
            tester,
            conversationWith(lastSender: memberPubkey),
            blocklist: blocklist,
          );

          // The blocked member is not listed either.
          expect(find.text('Bob'), findsOneWidget);
          expect(find.textContaining('Alice'), findsNothing);
        });

        testWidgets('as it always has when every member is blocked', (
          tester,
        ) async {
          final blocklist = await blocklistBlocking(tester, [
            otherPubkey,
            memberPubkey,
          ]);

          await pumpRow(
            tester,
            conversationWith(lastSender: memberPubkey),
            blocklist: blocklist,
          );

          expect(find.text('Alice'), findsOneWidget);
          expect(find.text('Alice, Bob'), findsNothing);
        });

        testWidgets('for the first member again once they are unblocked', (
          tester,
        ) async {
          final blocklist = await blocklistBlocking(tester, [otherPubkey]);
          await pumpRow(
            tester,
            conversationWith(lastSender: memberPubkey),
            blocklist: blocklist,
          );
          expect(find.text('Bob'), findsOneWidget);

          await tester.runAsync(() => blocklist.unblockUser(otherPubkey));
          ProviderScope.containerOf(
            tester.element(find.byType(ConversationTile)),
          ).read(blocklistVersionProvider.notifier).increment();
          await tester.pumpAndSettle();

          expect(find.text('Alice, Bob'), findsOneWidget);
        });

        testWidgets('for the peer of a one-to-one the viewer blocked', (
          tester,
        ) async {
          final blocklist = await blocklistBlocking(tester, [otherPubkey]);

          await pumpRow(
            tester,
            conversationWith(lastSender: otherPubkey, isGroup: false),
            blocklist: blocklist,
          );

          expect(find.text('Alice'), findsOneWidget);
        });
      });
    });
  });
}
