// ABOUTME: Checks the private week and its creative tip inside Creator Analytics.
// ABOUTME: Empty data leaves no controls or fabricated totals.

import 'package:bloc_test/bloc_test.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/blocs/creator_week/creator_week_cubit.dart';
import 'package:openvine/features/creator_analytics/creator_week_repository.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/auth_providers.dart';
import 'package:openvine/providers/curation_providers.dart';
import 'package:openvine/providers/repository_providers.dart';
import 'package:openvine/providers/shared_preferences_provider.dart';
import 'package:openvine/providers/sticker_responses_filter_provider.dart';
import 'package:openvine/screens/creator_analytics/creator_week_card.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:video_responses_repository/video_responses_repository.dart';

class _Cubit extends MockCubit<CreatorWeekReport> implements CreatorWeekCubit {}

class _MockAuthService extends Mock implements AuthService {}

class _MockFunnelcakeApiClient extends Mock implements FunnelcakeApiClient {}

class _MockVideoResponsesRepository extends Mock
    implements VideoResponsesRepository {}

void main() {
  Future<void> pump(WidgetTester tester, CreatorWeekReport report) async {
    final cubit = _Cubit();
    when(() => cubit.state).thenReturn(report);
    await tester.pumpWidget(
      MaterialApp(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        theme: VineTheme.theme,
        home: Scaffold(
          body: SingleChildScrollView(
            child: SizedBox(
              width: 290,
              child: BlocProvider<CreatorWeekCubit>.value(
                value: cubit,
                child: const CreatorWeekCard(),
              ),
            ),
          ),
        ),
      ),
    );
  }

  group('renders', () {
    testWidgets('shows one week, a single threshold and a creative tip', (
      tester,
    ) async {
      await pump(
        tester,
        CreatorWeekReport(
          week: CreatorWeek(
            start: DateTime.utc(2026, 12, 21),
            views: 86,
            viewers: 13,
            loops: 121.8,
            reactors: 7,
            reposters: 1,
            commenters: 2,
          ),
        ),
      );
      expect(find.text('Dec 21 – Dec 27 UTC'), findsOneWidget);
      expect(find.text('Unique viewers · 13'), findsOneWidget);
      expect(
        find.text('Loops (including partial plays) · 121.8'),
        findsOneWidget,
      );
      expect(find.text('100 loops last week'), findsOneWidget);
      expect(find.textContaining('seamless loop'), findsOneWidget);
      expect(find.text('Watch latest remix'), findsNothing);
    });

    testWidgets('stays hidden without verified data', (tester) async {
      await pump(tester, const CreatorWeekReport());
      expect(find.text('Your creator highlights'), findsNothing);
    });

    testWidgets(
      'keeps just-earned badges and avoids refetching when scrolled away',
      (tester) async {
        tester.view.physicalSize = const Size(400, 700);
        tester.view.devicePixelRatio = 1;
        addTearDown(tester.view.resetPhysicalSize);
        addTearDown(tester.view.resetDevicePixelRatio);

        SharedPreferences.setMockInitialValues({});
        final preferences = await SharedPreferences.getInstance();
        final owner = 'a' * 64;
        final loadedAt = DateTime.utc(2026, 12, 30);
        final auth = _MockAuthService();
        when(() => auth.isAuthenticated).thenReturn(true);
        when(() => auth.currentPublicKeyHex).thenReturn(owner);
        when(() => auth.authState).thenReturn(AuthState.authenticated);
        when(() => auth.authStateStream)
            .thenAnswer((_) => const Stream.empty());
        when(
          () => auth.accountActivationChanges,
        ).thenAnswer((_) => const Stream.empty());
        when(() => auth.committedAccountActivationReceipt).thenReturn(null);

        final client = _MockFunnelcakeApiClient();
        when(
          () => client.getCreatorWeek(pubkey: owner, now: loadedAt),
        ).thenAnswer(
          (_) async => CreatorWeek(
            start: DateTime.utc(2026, 12, 21),
            views: 86,
            viewers: 13,
            loops: 121.8,
            reactors: 7,
            reposters: 1,
            commenters: 2,
          ),
        );

        final responses = _MockVideoResponsesRepository();

        await tester.pumpWidget(
          ProviderScope(
            overrides: [
              authServiceProvider.overrideWithValue(auth),
              funnelcakeApiClientProvider.overrideWithValue(client),
              videoResponsesRepositoryProvider.overrideWithValue(responses),
              remixConsentRepositoryProvider.overrideWithValue(null),
              sharedPreferencesProvider.overrideWithValue(preferences),
              stickerResponsesFilterProvider.overrideWithValue(
                (videos) => videos,
              ),
            ],
            child: MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              theme: VineTheme.theme,
              home: Scaffold(
                body: ListView(
                  children: [
                    CreatorWeekSection(
                      owner: owner,
                      catalog: const [],
                      complete: true,
                      loadedAt: loadedAt,
                    ),
                    const SizedBox(height: 2500),
                    const Text('Bottom of dashboard'),
                  ],
                ),
              ),
            ),
          ),
        );
        await tester.pumpAndSettle();

        expect(find.text('100 loops last week'), findsOneWidget);

        final scrollable = tester.state<ScrollableState>(
          find.byType(Scrollable).first,
        );
        scrollable.position.jumpTo(scrollable.position.maxScrollExtent);
        await tester.pumpAndSettle();
        expect(find.text('Bottom of dashboard'), findsOneWidget);

        scrollable.position.jumpTo(0);
        await tester.pumpAndSettle();

        expect(find.text('100 loops last week'), findsOneWidget);
        verify(
          () => client.getCreatorWeek(pubkey: owner, now: loadedAt),
        ).called(1);
      },
    );
  });
}
