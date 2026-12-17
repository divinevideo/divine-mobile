// ABOUTME: Pins where tapping the author of a playing video leads: a profile
// ABOUTME: card for someone else, the profile screen for the viewer's own.

import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/video_interactions/video_interactions_bloc.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/services/auth_service.dart' hide UserProfile;
import 'package:openvine/widgets/profile/profile_card.dart';
import 'package:openvine/widgets/user_avatar.dart';
import 'package:openvine/widgets/video_feed_item/video_feed_item.dart';

import '../../helpers/test_provider_overrides.dart';
import '../../helpers/test_pubkeys.dart';

class _MockVideoInteractionsBloc extends Mock
    implements VideoInteractionsBloc {}

final String _viewer = testPubkeyFromSeed(1);
final String _author = testPubkeyFromSeed(2);

void main() {
  group('VideoOverlayActions author', () {
    Future<void> pumpOverlay(
      WidgetTester tester, {
      required String author,
      bool canTargetAuthor = true,
    }) async {
      final interactions = _MockVideoInteractionsBloc();
      when(() => interactions.stream).thenAnswer((_) => const Stream.empty());
      when(() => interactions.state).thenReturn(const VideoInteractionsState());
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => Scaffold(
              body: BlocProvider<VideoInteractionsBloc>.value(
                value: interactions,
                child: VideoOverlayActions(
                  video: VideoEvent(
                    id: 'a' * 64,
                    pubkey: author,
                    createdAt: 1757385263,
                    content: '',
                    timestamp: DateTime(2026),
                    videoUrl: 'https://example.com/video.mp4',
                  ),
                  isVisible: true,
                  isActive: true,
                ),
              ),
            ),
          ),
          GoRoute(
            path: '/profile-view/:npub',
            builder: (_, _) => const Scaffold(body: Text('full profile')),
          ),
          GoRoute(
            path: '/profile/:npub',
            builder: (_, _) => const Scaffold(body: Text('profile tab')),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        testProviderScope(
          mockAuthService: createMockAuthService(
            authState: AuthState.authenticated,
            currentPublicKeyHex: _viewer,
          ),
          additionalOverrides: [
            // No repository yet, so the card stays on its loading state.
            profileRepositoryProvider.overrideWithValue(null),
            canTargetUserProvider(author).overrideWithValue(canTargetAuthor),
          ],
          child: MaterialApp.router(
            routerConfig: router,
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    Future<void> settleSheet(WidgetTester tester) async {
      // The card's loading indicator never settles.
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
    }

    testWidgets('tapping the avatar opens the profile card', (tester) async {
      await pumpOverlay(tester, author: _author);

      await tester.tapAt(
        tester.getTopLeft(find.byType(UserAvatar)) + const Offset(8, 8),
      );
      await settleSheet(tester);

      expect(find.byType(ProfileCard), findsOneWidget);
      expect(find.text('full profile'), findsNothing);
    });

    testWidgets('tapping the name opens the profile card', (tester) async {
      await pumpOverlay(tester, author: _author);

      await tester.tap(find.bySemanticsIdentifier('video_author_name'));
      await settleSheet(tester);

      expect(find.byType(ProfileCard), findsOneWidget);
    });

    testWidgets("tapping the viewer's own name opens the Profile tab", (
      tester,
    ) async {
      await pumpOverlay(tester, author: _viewer);

      await tester.tap(find.bySemanticsIdentifier('video_author_name'));
      await settleSheet(tester);

      expect(find.byType(ProfileCard), findsNothing);
      expect(find.text('profile tab'), findsOneWidget);
    });

    testWidgets('an author who does not accept the viewer opens the screen '
        'that explains it', (tester) async {
      await pumpOverlay(tester, author: _author, canTargetAuthor: false);

      await tester.tap(find.bySemanticsIdentifier('video_author_name'));
      await settleSheet(tester);

      expect(find.byType(ProfileCard), findsNothing);
      expect(find.text('full profile'), findsOneWidget);
    });
  });
}
