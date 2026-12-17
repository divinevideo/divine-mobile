import 'dart:async';
import 'dart:typed_data';

import 'package:content_blocklist_repository/content_blocklist_repository.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/divine_video_draft.dart';
import 'package:openvine/models/video_publish/video_publish_provider_state.dart';
import 'package:openvine/providers/draft_transfer_provider.dart';
import 'package:openvine/providers/moderation_providers.dart';
import 'package:openvine/providers/nostr_client_provider.dart';
import 'package:openvine/providers/social_providers.dart';
import 'package:openvine/providers/video_providers.dart';
import 'package:openvine/providers/video_publish_provider.dart';
import 'package:openvine/screens/inbox/conversation/widgets/dm_draft_badge.dart';
import 'package:openvine/screens/inbox/conversation/widgets/editable_draft_card.dart';
import 'package:openvine/screens/video_editor/video_editor_screen.dart';
import 'package:openvine/services/dm_video_decryptor.dart';
import 'package:openvine/services/dm_video_store.dart';
import 'package:openvine/services/draft_storage_service.dart';
import 'package:openvine/services/draft_transfer_service.dart';
import 'package:openvine/widgets/blurhash_display.dart';

import '../../../../helpers/test_provider_overrides.dart';

const _sender =
    'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
const _recipient =
    'bbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbbb';

class _Session extends NostrSession {
  @override
  NostrSessionReadiness build() =>
      const NostrSessionReadiness.identityKnown(pubkey: _recipient);
}

class _MockStorage extends Mock implements DraftStorageService {}

class _MockBlocklist extends Mock implements ContentBlocklistRepository {}

class _MockDecryptor extends Mock implements DmVideoDecryptor {}

class _MockTransfer extends Mock implements DraftTransferService {}

class _MockStore extends Mock implements DmVideoStore {}

class _Publisher extends VideoPublishNotifier {
  @override
  VideoPublishProviderState build() => const VideoPublishProviderState();

  @override
  Future<void> clearAll({bool keepAutosavedDraft = false}) async {}
}

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));
  final message = DmMessage(
    id: '1' * 64,
    conversationId: 'conversation',
    senderPubkey: _sender,
    content: 'https://media.example.test/encrypted',
    createdAt: 1,
    giftWrapId: '2' * 64,
    messageKind: 15,
  );

  setUpAll(() {
    registerFallbackValue(() => true);
    registerFallbackValue(() async => Uint8List(0));
  });

  group(EditableDraftCard, () {
    group('renders', () {
      const blurhash = 'LEHV6nWB2yk8pyo0adR*.7kCMdnj';
      DmMessage sharedDraft({String? title, String? cover}) => DmMessage(
        id: '3' * 64,
        conversationId: 'conversation',
        senderPubkey: _sender,
        content: 'https://media.example.test/encrypted',
        createdAt: 1,
        giftWrapId: '4' * 64,
        messageKind: 15,
        tags: [
          if (title != null) ['title', title],
        ],
        fileMetadata: DmFileMetadata(
          fileType: DmFileMetadata.editableDraftMimeType,
          encryptionAlgorithm: 'aes-gcm',
          decryptionKey: 'a' * 64,
          decryptionNonce: 'b' * 24,
          fileHash: 'c' * 64,
          blurhash: cover,
        ),
      );

      Future<void> pumpCard(
        WidgetTester tester,
        DmMessage message, {
        bool showPreview = true,
        bool canOpen = false,
        bool isOnSentFill = false,
        DmVideoStore? store,
      }) => tester.pumpWidget(
        testMaterialApp(
          additionalOverrides: [
            if (store != null) dmVideoStoreProvider.overrideWithValue(store),
          ],
          home: Scaffold(
            body: EditableDraftCard(
              message: message,
              canOpen: canOpen,
              showPreview: showPreview,
              isOnSentFill: isOnSentFill,
            ),
          ),
        ),
      );

      testWidgets(
        'the cover itself over its blurhash on the device that sent it',
        (tester) async {
          final draft = sharedDraft(title: 'Beach cut', cover: blurhash);
          final store = _MockStore();
          when(
            () => store.knownPreviewPathFor(draft),
          ).thenReturn('/kept/cover.preview.jpg');

          await pumpCard(tester, draft, store: store);

          final image = tester.widget<Image>(find.byType(Image));
          expect(
            (image.image as ResizeImage).imageProvider,
            isA<FileImage>().having(
              (provider) => provider.file.path,
              'path',
              '/kept/cover.preview.jpg',
            ),
          );
          expect(find.byType(BlurhashDisplay), findsOneWidget);
        },
      );

      testWidgets("the draft's title and cover", (tester) async {
        await pumpCard(
          tester,
          sharedDraft(title: 'Beach cut', cover: blurhash),
        );

        expect(find.text('Beach cut'), findsOneWidget);
        expect(
          tester.widget<BlurhashDisplay>(find.byType(BlurhashDisplay)).blurhash,
          blurhash,
        );
      });

      testWidgets('no text saying it is a shared draft, which only screen '
          'readers hear, on the cover', (tester) async {
        await pumpCard(
          tester,
          sharedDraft(title: 'Beach cut', cover: blurhash),
        );

        expect(find.text(l10n.dmSharedDraft), findsNothing);
        expect(find.bySemanticsLabel(l10n.dmSharedDraft), findsOneWidget);
      });

      testWidgets('a draft icon in place of the cover for an untitled draft '
          'without one', (tester) async {
        await pumpCard(tester, sharedDraft());

        expect(find.byType(BlurhashDisplay), findsNothing);
        expect(
          tester.widget<DivineIcon>(find.byType(DivineIcon)).icon,
          DivineIconName.videoDraft,
        );
        expect(find.bySemanticsLabel(l10n.dmSharedDraft), findsOneWidget);
        // The large icon already says it is a draft.
        expect(find.byType(DmDraftBadge), findsNothing);
      });

      testWidgets('the draft badge in the bottom start corner of the cover '
          'of an untitled sent draft', (tester) async {
        await pumpCard(
          tester,
          sharedDraft(cover: blurhash),
          isOnSentFill: true,
        );

        final cover = tester.getRect(find.byType(BlurhashDisplay));
        final badge = tester.getRect(find.byType(DmDraftBadge));
        expect(badge.left, cover.left + DmDraftBadge.inset);
        expect(badge.bottom, cover.bottom - DmDraftBadge.inset);
      });

      testWidgets('the draft badge over the cover the sending device kept, '
          'without a blurhash', (tester) async {
        final draft = sharedDraft();
        final store = _MockStore();
        when(
          () => store.knownPreviewPathFor(draft),
        ).thenReturn('/kept/cover.preview.jpg');

        await pumpCard(tester, draft, isOnSentFill: true, store: store);

        expect(find.byType(DmDraftBadge), findsOneWidget);
      });

      testWidgets('the draft badge adds nothing for screen readers to the '
          'cover, which they hear as a shared draft', (tester) async {
        await pumpCard(
          tester,
          sharedDraft(cover: blurhash),
          isOnSentFill: true,
        );

        expect(
          tester.getSemantics(find.byType(DmDraftBadge)).label,
          l10n.dmSharedDraft,
        );
        expect(find.bySemanticsLabel(l10n.dmSharedDraft), findsOneWidget);
      });

      for (final (fill, isOnSentFill, buttonType) in [
        ('the sent green', true, DivineButtonType.tertiary),
        ('a received card', false, DivineButtonType.primary),
      ]) {
        testWidgets('a $buttonType open button on $fill', (tester) async {
          await pumpCard(
            tester,
            sharedDraft(title: 'Beach cut'),
            canOpen: true,
            isOnSentFill: isOnSentFill,
          );

          final button = tester.widget<DivineButton>(
            find.ancestor(
              of: find.text(l10n.dmOpenDraft),
              matching: find.byType(DivineButton),
            ),
          );
          expect(button.type, buttonType);
          if (isOnSentFill) {
            expect(
              tester.widget<Text>(find.text('Beach cut')).style!.color,
              VineTheme.whiteText,
            );
          }
        });
      }

      testWidgets('neither title nor cover when the preview is held back', (
        tester,
      ) async {
        await pumpCard(
          tester,
          sharedDraft(title: 'Beach cut', cover: blurhash),
          showPreview: false,
        );

        expect(find.text('Beach cut'), findsNothing);
        expect(find.byType(BlurhashDisplay), findsNothing);
        expect(
          tester.widget<DivineIcon>(find.byType(DivineIcon)).icon,
          DivineIconName.videoDraft,
        );
      });
    });

    group('navigation', () {
      for (final leaveChat in [false, true]) {
        testWidgets(
          leaveChat
              ? 'keeps the next page open when an import finishes in the background'
              : 'opens the imported draft in the normal draft editor route',
          (tester) async {
            final storage = _MockStorage();
            final importer = _MockTransfer();
            final blocklist = _MockBlocklist();
            when(() => storage.ownerPubkey).thenReturn(_recipient);
            when(() => blocklist.isBlocked(_sender)).thenReturn(false);

            final draft = DivineVideoDraft.create(
              id: 'imported-draft',
              clips: [],
              title: 'Received project',
              description: '',
              hashtags: {},
              selectedApproach: 'camera',
            );
            final imported = Completer<DivineVideoDraft>();
            when(
              () => importer.importDraft(
                messageId: message.id,
                senderPubkey: _sender,
                storage: storage,
                download: any(named: 'download'),
                stillWanted: any(named: 'stillWanted'),
              ),
            ).thenAnswer((_) => imported.future);

            String? editorOrigin;
            final router = GoRouter(
              routes: [
                GoRoute(
                  path: '/',
                  builder: (_, _) => Scaffold(
                    body: EditableDraftCard(message: message, canOpen: true),
                  ),
                ),
                GoRoute(
                  path: '/profile',
                  builder: (_, _) => const Scaffold(body: Text('Profile')),
                ),
                GoRoute(
                  path: VideoEditorScreen.draftPathWithId,
                  builder: (_, state) {
                    editorOrigin = state.uri.queryParameters['from'];
                    return Scaffold(
                      body: Text(state.pathParameters['draftId']!),
                    );
                  },
                ),
              ],
            );
            addTearDown(router.dispose);

            await tester.pumpWidget(
              testProviderScope(
                mockAuthService: createMockAuthService(
                  currentPublicKeyHex: _recipient,
                ),
                additionalOverrides: [
                  nostrSessionProvider.overrideWith(_Session.new),
                  draftStorageServiceProvider.overrideWithValue(storage),
                  dmVideoDecryptorProvider.overrideWithValue(_MockDecryptor()),
                  draftTransferServiceProvider.overrideWithValue(importer),
                  contentBlocklistRepositoryProvider.overrideWithValue(
                    blocklist,
                  ),
                  videoPublishProvider.overrideWith(_Publisher.new),
                ],
                child: MaterialApp.router(
                  routerConfig: router,
                  theme: VineTheme.theme,
                  localizationsDelegates: appLocalizationsDelegates,
                  supportedLocales: AppLocalizations.supportedLocales,
                ),
              ),
            );

            verifyZeroInteractions(importer);
            await tester.tap(find.text(l10n.dmOpenDraft));
            await tester.pump();
            if (leaveChat) {
              unawaited(router.push<void>('/profile'));
              await tester.pumpAndSettle();
            }
            imported.complete(draft);
            await tester.pumpAndSettle();
            if (leaveChat) {
              expect(find.text('Profile'), findsOneWidget);
              expect(editorOrigin, isNull);
            } else {
              expect(find.text(draft.id), findsOneWidget);
              expect(editorOrigin, VideoEditorScreen.libraryOrigin);
            }
          },
        );
      }
    });
  });
}
