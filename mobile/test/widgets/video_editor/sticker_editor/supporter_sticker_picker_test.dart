// ABOUTME: Exercises pack previews, upgrade and selection in the shared picker.
// ABOUTME: Uses the shipped catalog and an account-scoped entitlement stream.

import 'dart:async';

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:iap_repository/iap_repository.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/video_editor/sticker/video_editor_sticker_bloc.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/auth_rpc_capability.dart';
import 'package:openvine/models/dm_sticker.dart';
import 'package:openvine/providers/auth_providers.dart';
import 'package:openvine/providers/supporter_providers.dart';
import 'package:openvine/repositories/recent_stickers_repository.dart';
import 'package:openvine/repositories/sticker_repository.dart';
import 'package:openvine/screens/inbox/conversation/dm_sticker_picker.dart';
import 'package:openvine/screens/settings/supporter_screen.dart';
import 'package:openvine/services/auth_service.dart';
import 'package:openvine/services/supporter_api_client.dart';
import 'package:openvine/services/supporter_repository.dart';
import 'package:openvine/widgets/video_editor/sticker_editor/supporter_sticker_picker.dart';
import 'package:openvine/widgets/video_editor/sticker_editor/video_editor_sticker_sheet.dart';
import 'package:openvine/widgets/video_editor/video_editor_category_tabs.dart';

class _Auth extends Mock implements AuthService {}

class _Repository extends Mock implements SupporterRepository {}

class _Recent extends Mock implements RecentStickersRepository {}

class _Entitlement extends Mock implements SupporterEntitlement {}

void main() {
  final en = lookupAppLocalizations(const Locale('en'));
  const active = SupporterEntitlement(productId: 'test', source: .server);

  group(SupporterStickerPicker, () {
    late StreamController<SupporterEntitlement> changes;
    late List<StickerData?> picked;

    // Each widget test has its own fake clock. A cached asset future from
    // another test would schedule its callbacks on the previous clock.
    void clearCatalog() {
      rootBundle
        ..evict('assets/stickers/stickers.json')
        ..evict('assets/stickers/i18n/en.json');
    }

    setUp(clearCatalog);
    tearDown(clearCatalog);

    Future<void> open(
      WidgetTester tester, {
      bool video = false,
      bool signedIn = true,
      bool configured = true,
      bool confirmedInactive = false,
      bool billingAvailable = true,
      SupporterEntitlement initial = SupporterEntitlement.inactive,
    }) async {
      picked = [];
      changes = StreamController<SupporterEntitlement>.broadcast();
      addTearDown(changes.close);
      final auth = _Auth();
      when(() => auth.isAuthenticated).thenReturn(signedIn);
      when(() => auth.canPublishNostrWritesNow).thenReturn(false);
      final repo = _Repository();
      when(() => repo.current).thenReturn(initial);
      if (confirmedInactive) {
        when(() => repo.snapshot).thenReturn(
          const SupporterAccountSnapshot(
            entitlement: SupporterEntitlement.inactive,
            status: .expired,
          ),
        );
      }
      when(() => repo.changes).thenAnswer((_) => changes.stream);
      when(() => repo.settledPurchases).thenAnswer((_) => const Stream.empty());
      when(() => repo.validator).thenReturn(StubEntitlementValidator());
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (context, _) => Scaffold(
              body: TextButton(
                onPressed: () async {
                  picked.add(
                    video
                        ? await _videoPicker(context)
                        : await showDmStickerPicker(context),
                  );
                },
                child: const Text('open'),
              ),
            ),
          ),
          GoRoute(
            path: SupporterScreen.path,
            builder: (context, _) => Scaffold(
              body: TextButton(
                onPressed: () => context.pop(),
                child: const Text('back from plans'),
              ),
            ),
          ),
        ],
      );
      addTearDown(router.dispose);
      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            supporterApiConfiguredProvider.overrideWithValue(configured),
            supporterStoreBillingAvailableProvider.overrideWithValue(
              billingAvailable,
            ),
            authServiceProvider.overrideWithValue(auth),
            currentAuthStateProvider.overrideWithValue(
              signedIn ? AuthState.authenticated : AuthState.unauthenticated,
            ),
            currentAuthRpcCapabilityProvider.overrideWithValue(
              AuthRpcCapability.rpcReady,
            ),
            supporterRepositoryProvider.overrideWithValue(repo),
          ],
          child: MaterialApp.router(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            routerConfig: router,
            builder: (context, child) => MediaQuery(
              data: MediaQuery.of(context).copyWith(disableAnimations: true),
              child: child!,
            ),
          ),
        ),
      );
      await tester.tap(find.text('open'));
      await tester.pumpAndSettle();
    }

    Finder packLocks() => find.byWidgetPredicate(
      (widget) =>
          widget is DivineIcon && widget.icon == DivineIconName.lockSimple,
    );

    for (final (:who, :signedIn, :configured) in [
      (who: 'someone signed out', signedIn: false, configured: true),
      (who: 'a build without supporters', signedIn: true, configured: false),
    ]) {
      testWidgets('offers $who the Originals without the packs', (
        tester,
      ) async {
        await open(tester, signedIn: signedIn, configured: configured);
        expect(find.bySemanticsLabel('Miso'), findsNothing);
        // The pick proves the catalog had loaded when the packs were missing.
        await tester.tap(find.bySemanticsLabel('Balloon dog'));
        await tester.pumpAndSettle();
        expect(
          picked.single!.assetPath,
          DivineStickerName.balloonDog.assetPath,
        );
      });
    }

    testWidgets('previews a locked pack and unlocks it on return from plans', (
      tester,
    ) async {
      await open(tester, confirmedInactive: true);
      expect(packLocks(), findsNWidgets(10));
      await tester.tap(find.bySemanticsLabel('Miso'));
      await tester.pumpAndSettle();
      expect(
        tester.getSemantics(find.text('Miso')).flagsCollection.isHeader,
        isTrue,
      );
      expect(find.text(en.supporterStickerPacks), findsOneWidget);
      await tester.tap(find.bySemanticsLabel('Miso · Love'));
      await tester.pumpAndSettle();
      expect(picked, isEmpty);
      await tester.tap(find.text(en.supporterJoinLabel));
      await tester.pumpAndSettle();
      changes.add(active);
      await tester.tap(find.text('back from plans'));
      await tester.pumpAndSettle();
      expect(find.text(en.supporterJoinLabel), findsNothing);
      expect(packLocks(), findsNothing);
      await tester.tap(find.bySemanticsLabel('Miso · Love'));
      await tester.pumpAndSettle();
      final sent = DmSticker.fromStickerData(picked.single!)!;
      expect(sent.name, DivineStickerName.misoLove);
      expect(
        DmSticker.ofContent(DmSticker.contentFor(sent.name), [
          DmSticker.emojiTagFor(sent.name),
        ]),
        sent,
      );
    });

    for (final billing in [true, false]) {
      testWidgets(
        billing
            ? 'unconfirmed members can check their status before joining'
            : 'a build without billing offers a membership check',
        (tester) async {
          await open(
            tester,
            confirmedInactive: !billing,
            billingAvailable: billing,
          );
          await tester.tap(find.bySemanticsLabel('Miso'));
          await tester.pumpAndSettle();
          expect(find.text(en.supporterJoinLabel), findsNothing);
          await tester.tap(find.text(en.supporterTitle));
          await tester.pumpAndSettle();
          expect(find.text('back from plans'), findsOneWidget);
        },
      );
    }

    testWidgets('tapping a clipped pack brings its lock into view', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(390, 780));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await open(tester);
      final pack = find.bySemanticsLabel('Pixel').first;
      await tester.drag(find.bySemanticsLabel('Miso'), const Offset(-228, 0));
      await tester.pumpAndSettle();
      expect(tester.getRect(pack).right, greaterThan(390));
      await tester.tap(pack);
      await tester.pumpAndSettle();
      expect(tester.getRect(pack).right, lessThanOrEqualTo(390));
      expect(pack.hitTestable(), findsOneWidget);
    });

    testWidgets('a supporter can scroll to the last pack on a phone', (
      tester,
    ) async {
      await tester.binding.setSurfaceSize(const Size(390, 780));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      await open(tester, initial: active);
      final last = find.bySemanticsLabel('Hype');
      expect(last.hitTestable(), findsNothing);
      await tester.drag(find.bySemanticsLabel('Miso'), const Offset(-520, 0));
      await tester.pumpAndSettle();
      await tester.tap(last);
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Hype · WOW!'));
      await tester.pumpAndSettle();
      expect(picked.single!.assetPath, DivineStickerName.hypeWow.assetPath);
    });

    testWidgets('a picked pack sticker keeps its pack through JSON', (
      tester,
    ) async {
      await open(tester, video: true, initial: active);
      await tester.tap(find.bySemanticsLabel('Pip'));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Pip · Party'));
      await tester.pumpAndSettle();
      final restored = StickerData.fromJson(picked.single!.toJson());
      expect(restored.assetPath, DivineStickerName.pipParty.assetPath);
      expect(restored.packData.packName, 'Pip');
    });

    testWidgets(
      'losing membership locks the open pack and leaves Originals available',
      (tester) async {
        await open(tester, initial: active);
        await tester.tap(find.bySemanticsLabel('Boo'));
        await tester.pumpAndSettle();
        changes.add(SupporterEntitlement.inactive);
        await tester.pumpAndSettle();
        await tester.tap(find.bySemanticsLabel('Boo · Cool'));
        await tester.pumpAndSettle();
        expect(picked, isEmpty);
        expect(find.text(en.supporterTitle), findsOneWidget);
        await tester.tap(
          find.bySemanticsLabel(en.videoEditorStickersDivineOriginals),
        );
        await tester.pumpAndSettle();
        expect(
          find.text(en.videoEditorStickersDivineOriginals),
          findsOneWidget,
        );
        await tester.tap(find.bySemanticsLabel('Balloon dog'));
        await tester.pumpAndSettle();
        expect(
          picked.single!.assetPath,
          DivineStickerName.balloonDog.assetPath,
        );
      },
    );

    testWidgets('opening a pack clears the search', (tester) async {
      await open(tester, video: true);
      List<String> tabs() => tester
          .widget<VideoEditorCategoryTabs>(find.byType(VideoEditorCategoryTabs))
          .labels;
      final unfiltered = tabs();
      expect(unfiltered, isNotEmpty);
      await tester.enterText(find.byType(TextField), 'avocado');
      await tester.pumpAndSettle();
      expect(find.byType(VideoEditorCategoryTabs), findsNothing);
      await tester.tap(find.bySemanticsLabel('Miso'));
      await tester.pumpAndSettle();
      await tester.tap(
        find.bySemanticsLabel(en.videoEditorStickersDivineOriginals),
      );
      await tester.pumpAndSettle();
      expect(tabs(), unfiltered);
    });

    testWidgets('an expired entitlement only allows a preview', (tester) async {
      await open(
        tester,
        initial: active.copyWith(expirationDate: DateTime.utc(2020)),
      );
      await tester.tap(find.bySemanticsLabel('Pip'));
      await tester.pumpAndSettle();
      await tester.tap(find.bySemanticsLabel('Pip · Love'));
      await tester.pumpAndSettle();
      expect(picked, isEmpty);
      expect(find.text(en.supporterTitle), findsOneWidget);
    });

    testWidgets('membership that runs out with the pack open stops the pick', (
      tester,
    ) async {
      final entitlement = _Entitlement();
      when(() => entitlement.isSupporter).thenReturn(true);
      await open(tester, initial: entitlement);
      await tester.tap(find.bySemanticsLabel('Miso'));
      await tester.pumpAndSettle();
      expect(find.text(en.supporterJoinLabel), findsNothing);
      // The clock passes the expiry date, which emits nothing to rebuild on.
      when(() => entitlement.isSupporter).thenReturn(false);
      await tester.tap(find.bySemanticsLabel('Miso · Love'));
      await tester.pumpAndSettle();
      expect(picked, isEmpty);
      expect(packLocks(), findsNWidgets(10));
      expect(find.text(en.supporterTitle), findsOneWidget);
      changes.add(active);
      await tester.pumpAndSettle();
      expect(packLocks(), findsNothing);
      await tester.tap(find.bySemanticsLabel('Miso · Love'));
      await tester.pumpAndSettle();
      expect(picked.single!.assetPath, DivineStickerName.misoLove.assetPath);
    });

    test('search and recents cannot bypass a locked pack', () async {
      final recent = _Recent();
      when(() => recent.assetPaths).thenReturn([
        DivineStickerName.pipParty.assetPath,
        DivineStickerName.cat.assetPath,
      ]);
      final bloc = VideoEditorStickerBloc(
        stickerRepository: StickerRepository(),
        recentStickersRepository: recent,
        onPrecacheStickers: (_) {},
      )..add(const VideoEditorStickerLoad('en'));
      addTearDown(bloc.close);
      final loaded = await bloc.stream.firstWhere(
        (s) => s is! VideoEditorStickerLoading,
      ) as VideoEditorStickerLoaded;
      expect(loaded.stickers, hasLength(180));
      expect(
        loaded.supporterPacks.keys.map((pack) => pack.packName),
        unorderedEquals([
          'Miso',
          'Pip',
          'Boo',
          'Orbit',
          'Snack Club',
          'Bloom',
          'Rewind',
          'Pixel',
          'Splash',
          'Hype',
        ]),
      );
      expect(loaded.supporterPacks.values, everyElement(hasLength(8)));
      for (final pack in loaded.supporterPacks.values) {
        for (final sticker in pack) {
          final sent = DmSticker.fromStickerData(sticker)!;
          expect(sent.animated, isFalse);
          expect(
            DmSticker.ofContent(DmSticker.contentFor(sent.name), [
              DmSticker.emojiTagFor(sent.name),
            ])?.name.assetPath,
            sticker.assetPath,
          );
        }
      }
      expect(loaded.recent.single.assetPath, DivineStickerName.cat.assetPath);
      bloc.add(const VideoEditorStickerSearch('party'));
      final results = await bloc.stream.first as VideoEditorStickerLoaded;
      expect(results.stickers, isNotEmpty);
      expect(
        results.stickers.every((s) => s.packData == StickerPackData.fallback),
        isTrue,
      );
    });
  });
}

Future<StickerData?> _videoPicker(BuildContext context) =>
    VineBottomSheet.show<StickerData>(
      context: context,
      showHeader: false,
      maxChildSize: 1,
      initialChildSize: 1,
      buildScrollBody: (controller) => BlocProvider(
        create: (_) => VideoEditorStickerBloc(
          stickerRepository: StickerRepository(),
          onPrecacheStickers: (_) {},
        )..add(const VideoEditorStickerLoad('en')),
        child: SupporterStickerPicker(
          scrollController: controller,
          originals: VideoEditorStickerSheet(
            scrollController: controller,
            setUpInfoSticker: (_) async => null,
            setUpSocialSticker: (_) async => null,
          ),
        ),
      ),
    );
