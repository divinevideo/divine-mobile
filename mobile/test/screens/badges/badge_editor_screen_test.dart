// ABOUTME: Widget tests for BadgeEditorScreen — what it asks for before
// ABOUTME: publishing, and what it says when nothing could be published.

import 'dart:async';

import 'package:badge_repository/badge_repository.dart';
import 'package:bloc_test/bloc_test.dart';
import 'package:blossom_upload_service/blossom_upload_service.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/event_kind.dart';
import 'package:openvine/blocs/badges/badge_editor_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/screens/badges/badge_editor_screen.dart';
import 'package:openvine/screens/relay_settings_screen.dart';

import '../../helpers/contrast.dart';
import '../../helpers/test_provider_overrides.dart';
import '../../helpers/test_pubkeys.dart';

class _MockBadgeRepository extends Mock implements BadgeRepository {}

class _MockBlossomUploadService extends Mock implements BlossomUploadService {}

class _MockBadgeEditorCubit extends MockCubit<BadgeEditorState>
    implements BadgeEditorCubit {}

void main() {
  group('BadgeEditorScreen', () {
    late _MockBadgeRepository repository;
    late _MockBlossomUploadService uploadService;
    final l10n = lookupAppLocalizations(const Locale('en'));

    setUpAll(() {
      registerFallbackValue(
        const BadgeDefinitionDraft(name: 'x', imageUrl: 'x'),
      );
      registerFallbackValue(_openedBadge);
      registerFallbackValue(_openedCoordinate);
    });

    setUp(() {
      repository = _MockBadgeRepository();
      uploadService = _MockBlossomUploadService();
      when(
        repository.loadCreatedIdentifiers,
      ).thenAnswer((_) async => const <String>{});
    });

    /// Pumps the create-a-badge editor behind a real [GoRouter], which the
    /// screen needs because it pops itself once a badge is published.
    ///
    /// Passing [cubit] pumps the view against that cubit instead of the one
    /// the screen builds, which is how a state the UI cannot reach on its own
    /// (an upload still in flight) gets rendered.
    Widget buildSubject({
      BadgeEditorCubit? cubit,
      String initialLocation = BadgeEditorScreen.createPath,
      ThemeData? theme,
    }) {
      final router = GoRouter(
        initialLocation: initialLocation,
        routes: [
          GoRoute(
            path: '/badges',
            builder: (context, _) => Scaffold(
              body: TextButton(
                onPressed: () => context.push(
                  BadgeEditorScreen.editPathFor(_openedCoordinate),
                ),
                child: const Text('badge dashboard'),
              ),
            ),
          ),
          GoRoute(
            path: BadgeEditorScreen.editPath,
            builder: (_, _) => BadgeEditorScreen(coordinate: _openedCoordinate),
          ),
          GoRoute(
            path: RelaySettingsScreen.path,
            builder: (_, _) => const Scaffold(body: Text('relay list')),
          ),
          GoRoute(
            path: BadgeEditorScreen.createPath,
            builder: (_, _) => cubit == null
                ? const BadgeEditorScreen()
                : BlocProvider<BadgeEditorCubit>.value(
                    value: cubit,
                    child: const BadgeEditorView(),
                  ),
          ),
        ],
      );
      addTearDown(router.dispose);

      return testProviderScope(
        additionalOverrides: [
          badgeRepositoryProvider.overrideWithValue(repository),
          blossomUploadServiceProvider.overrideWithValue(uploadService),
        ],
        child: MaterialApp.router(
          theme: theme,
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          routerConfig: router,
        ),
      );
    }

    testWidgets('opens without scolding the user about artwork', (
      tester,
    ) async {
      await tester.pumpWidget(buildSubject());
      await tester.pumpAndSettle();

      expect(find.text(l10n.badgeEditorArtworkAdd), findsOneWidget);
      expect(find.text(l10n.badgeEditorArtworkRequired), findsNothing);
    });

    testWidgets('asks for artwork only once Publish is pressed', (
      tester,
    ) async {
      await tester.pumpWidget(buildSubject());
      await tester.pumpAndSettle();

      await tester.enterText(
        find.byType(DivineTextField).first,
        'Scene Stealer',
      );
      await tester.pumpAndSettle();
      expect(find.text(l10n.badgeEditorArtworkRequired), findsNothing);

      final publish = find.text(l10n.badgeEditorSaveAction);
      await tester.ensureVisible(publish);
      await tester.pumpAndSettle();
      await tester.tap(publish);
      await tester.pumpAndSettle();

      expect(find.text(l10n.badgeEditorArtworkRequired), findsOneWidget);
      verifyNever(
        () => repository.createDefinition(
          identifier: any(named: 'identifier'),
          draft: any(named: 'draft'),
        ),
      );
    });

    testWidgets('keeps the fields editable while artwork uploads', (
      tester,
    ) async {
      const uploading = BadgeEditorState(
        isEditing: false,
        status: BadgeEditorStatus.ready,
        artworkStatus: BadgeArtworkStatus.uploading,
        name: 'Scene Stealer',
        identifier: 'scene-stealer',
      );
      final cubit = _MockBadgeEditorCubit();
      whenListen(
        cubit,
        Stream<BadgeEditorState>.value(uploading),
        initialState: uploading,
      );
      addTearDown(cubit.close);

      await tester.pumpWidget(buildSubject(cubit: cubit));
      // Not pumpAndSettle: the uploading spinner animates forever.
      await tester.pump();

      final fields = tester
          .widgetList<DivineTextField>(find.byType(DivineTextField))
          .toList();
      expect(fields.map((field) => field.enabled), everyElement(isTrue));

      // The artwork and Publish controls do stay locked: a second upload
      // would race the first, and publishing now would report the artwork
      // that is still in flight as missing.
      final publish = tester.widget<DivineButton>(
        find.widgetWithText(DivineButton, l10n.badgeEditorSaveAction),
      );
      expect(publish.onPressed, isNull);
      final artwork = tester.widget<DivineButton>(
        find.widgetWithText(DivineButton, l10n.badgeEditorArtworkAdd),
      );
      expect(artwork.onPressed, isNull);
    });

    testWidgets('identifier helper fits without being cut off', (tester) async {
      // At one line this rendered as "Part of the badge's address, so it stays
      // put once the badge e…", cutting the clause that carries the meaning.
      // A phone-width surface is the point: at the 800px test default the
      // helper fits on one line and the assertion proves nothing.
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(buildSubject());
      await tester.pumpAndSettle();

      final helper = tester.renderObject<RenderParagraph>(
        find.text(l10n.badgeEditorIdentifierHelp),
      );
      expect(helper.didExceedMaxLines, isFalse);
    });

    testWidgets('warns instead of replacing a badge with the same name', (
      tester,
    ) async {
      when(
        repository.loadCreatedIdentifiers,
      ).thenAnswer((_) async => const {'test'});

      await tester.pumpWidget(buildSubject());
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(DivineTextField).first, 'Test');
      await tester.pumpAndSettle();

      expect(find.text(l10n.badgeEditorIdentifierTaken), findsOneWidget);
      final publish = tester.widget<DivineButton>(
        find.widgetWithText(DivineButton, l10n.badgeEditorSaveAction),
      );
      expect(publish.onPressed, isNull);
    });

    testWidgets(
      'asks for an identifier a non-Latin name could not derive',
      (tester) async {
        await tester.pumpWidget(buildSubject());
        await tester.pumpAndSettle();

        // The slug is derived from `a-z0-9`, so a name written in another
        // script derives nothing and the user has to supply one by hand.
        await tester.enterText(find.byType(DivineTextField).first, 'スシ職人');
        await tester.pumpAndSettle();
        expect(find.text(l10n.badgeEditorIdentifierRequired), findsNothing);

        final publish = find.text(l10n.badgeEditorSaveAction);
        await tester.ensureVisible(publish);
        await tester.pumpAndSettle();
        await tester.tap(publish);
        await tester.pumpAndSettle();

        expect(find.text(l10n.badgeEditorIdentifierRequired), findsOneWidget);
        verifyNever(
          () => repository.createDefinition(
            identifier: any(named: 'identifier'),
            draft: any(named: 'draft'),
          ),
        );
      },
    );

    testWidgets('leaves Publish dead until the badge is named', (tester) async {
      await tester.pumpWidget(buildSubject());
      await tester.pumpAndSettle();

      final publish = find.text(l10n.badgeEditorSaveAction);
      await tester.ensureVisible(publish);
      await tester.pumpAndSettle();
      await tester.tap(publish);
      await tester.pumpAndSettle();

      expect(find.text(l10n.badgeEditorArtworkRequired), findsNothing);
    });

    testWidgets('leaves an identifier the way it was typed', (tester) async {
      await tester.pumpWidget(buildSubject());
      await tester.pumpAndSettle();

      final identifier = tester.widget<EditableText>(
        find.descendant(
          of: find.widgetWithText(
            DivineTextField,
            l10n.badgeEditorIdentifierLabel,
          ),
          matching: find.byType(EditableText),
        ),
      );

      // The identifier becomes the badge's address; iOS would swap an unknown
      // word for a known one as soon as the next character is typed.
      expect(identifier.autocorrect, isFalse);
      expect(
        identifier.spellCheckConfiguration?.spellCheckEnabled,
        isFalse,
      );
    });

    testWidgets('says so when Publish finds the identifier in use', (
      tester,
    ) async {
      const publishing = BadgeEditorState(
        isEditing: false,
        status: BadgeEditorStatus.saving,
        name: 'Scene Stealer',
        identifier: 'scene-stealer',
      );
      final cubit = _MockBadgeEditorCubit();
      whenListen(
        cubit,
        Stream.value(
          publishing.copyWith(
            status: BadgeEditorStatus.ready,
            takenIdentifiers: {'scene-stealer'},
          ),
        ),
        initialState: publishing,
      );
      addTearDown(cubit.close);

      await tester.pumpWidget(buildSubject(cubit: cubit));
      await tester.pumpAndSettle();

      expect(find.text(l10n.badgeEditorIdentifierTaken), findsOneWidget);
      expect(
        tester.takeAnnouncements().map((it) => it.message),
        [l10n.badgeEditorIdentifierTaken],
      );
    });

    group('publishing an edit', () {
      setUp(() {
        when(
          () => repository.loadDetailDefinition(any()),
        ).thenAnswer((_) async => _openedBadge);
      });

      /// Opens the badge from the dashboard, renames it and presses Publish.
      ///
      /// Pumps single frames from there on: the Publish spinner never settles.
      Future<void> publishRename(
        WidgetTester tester,
        Future<Nip58BadgeDefinition> Function() publish,
      ) async {
        when(
          () => repository.updateDefinition(
            opened: any(named: 'opened'),
            draft: any(named: 'draft'),
          ),
        ).thenAnswer((_) => publish());
        await tester.pumpWidget(buildSubject(initialLocation: '/badges'));
        await tester.pumpAndSettle();
        await tester.tap(find.text('badge dashboard'));
        await tester.pumpAndSettle();
        await tester.enterText(
          find.byType(DivineTextField).first,
          'Scene Boss',
        );
        await tester.pumpAndSettle();
        final button = find.text(l10n.badgeEditorSaveAction);
        await tester.ensureVisible(button);
        await tester.pumpAndSettle();
        await tester.tap(button);
        await tester.pump();
      }

      testWidgets('returns to where the form was opened from', (tester) async {
        await publishRename(tester, () async => _openedBadge);
        await tester.pumpAndSettle();

        expect(find.byType(BadgeEditorView), findsNothing);
        expect(find.text('badge dashboard'), findsOneWidget);
      });

      testWidgets('cannot be left until it is settled', (tester) async {
        final publish = Completer<Nip58BadgeDefinition>();
        await publishRename(tester, () => publish.future);
        expect(
          tester.widget<DiVineAppBar>(find.byType(DiVineAppBar)).showBackButton,
          isFalse,
        );

        await tester.binding.handlePopRoute();
        publish.completeError(const BadgeRelaysUnreachableException());
        await tester.pumpAndSettle();
        expect(find.byType(BadgeEditorView), findsOneWidget);

        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.byType(BadgeEditorView), findsNothing);
      });

      for (final (refusal, message) in <(Object, String)>[
        (
          BadgeRelaysUnansweredException(const ['wss://nos.lol']),
          l10n.badgeEditorRelaysUnanswered(1, 'nos.lol'),
        ),
        (
          BadgeRelaysUnansweredException(
            const [
              'wss://nos.lol',
              'wss://me:hunter2@haven.example:7000/inbox?key=hunter2',
            ],
          ),
          l10n.badgeEditorRelaysUnanswered(
            2,
            'nos.lol, haven.example:7000/inbox',
          ),
        ),
        (
          const BadgePrimaryRelayUnansweredException(),
          l10n.badgeEditorDivineRelayUnanswered,
        ),
        (
          const BadgeRelaysUnreachableException(),
          l10n.badgeEditorRelaysUnreachable,
        ),
        (
          const BadgeDefinitionMissingException(),
          l10n.badgeEditorDefinitionMissing,
        ),
        (Exception('no relay accepted'), l10n.badgeEditorSaveError),
      ]) {
        testWidgets('shows and announces "$message"', (tester) async {
          await publishRename(tester, () async => throw refusal);
          await tester.pumpAndSettle();

          expect(find.text(message), findsOneWidget);
          // Its own stop for a screen reader, not part of the form's heading.
          expect(tester.getSemantics(find.text(message)).label, message);
          expect(
            tester.takeAnnouncements().map((it) => it.message),
            [message],
          );
          // Only here is there something the relay list can do about it.
          expect(
            find.text(l10n.badgeEditorManageRelays),
            refusal is BadgeRelaysUnansweredException
                ? findsOneWidget
                : findsNothing,
          );
        });
      }

      testWidgets('shows readable errors in both appearances', (tester) async {
        await tester.binding.setSurfaceSize(const Size(400, 1400));
        addTearDown(() => tester.binding.setSurfaceSize(null));
        for (final (state, errors) in [
          (
            const BadgeEditorState(
              isEditing: false,
              status: BadgeEditorStatus.relaysUnreachable,
              artworkStatus: BadgeArtworkStatus.failure,
              identifier: 'scene-stealer',
              takenIdentifiers: {'scene-stealer'},
            ),
            [
              l10n.badgeEditorRelaysUnreachable,
              l10n.badgeEditorIdentifierTaken,
              l10n.badgeEditorArtworkError,
            ],
          ),
          (
            const BadgeEditorState(
              isEditing: false,
              status: BadgeEditorStatus.ready,
              submitAttempted: true,
            ),
            [
              l10n.badgeEditorIdentifierRequired,
              l10n.badgeEditorArtworkRequired,
            ],
          ),
        ]) {
          final cubit = _MockBadgeEditorCubit();
          whenListen(
            cubit,
            const Stream<BadgeEditorState>.empty(),
            initialState: state,
          );
          for (final theme in [VineTheme.theme, VineTheme.lightTheme]) {
            // A live tree would fade over from the last theme's colors.
            await tester.pumpWidget(const SizedBox.shrink());
            await tester.pumpWidget(buildSubject(cubit: cubit, theme: theme));
            await tester.pump();

            final page = tester.widget<Scaffold>(find.byType(Scaffold));
            for (final error in errors) {
              final text = tester.widget<Text>(find.text(error));
              expect(
                contrastRatio(text.style!.color!, page.backgroundColor!),
                greaterThanOrEqualTo(4.5),
                reason: '"$error" in the ${theme.brightness.name} appearance',
              );
            }
          }
        }
      });

      testWidgets('keeps the form while the relays are being managed', (
        tester,
      ) async {
        await publishRename(
          tester,
          () async =>
              throw BadgeRelaysUnansweredException(const ['wss://nos.lol']),
        );
        await tester.pumpAndSettle();

        final manage = find.text(l10n.badgeEditorManageRelays);
        await tester.ensureVisible(manage);
        await tester.pumpAndSettle();
        await tester.tap(manage);
        await tester.pumpAndSettle();
        expect(find.text('relay list'), findsOneWidget);

        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(find.text('Scene Boss'), findsOneWidget);
      });
    });
  });
}

final _openedCoordinate = BadgeCoordinate(
  pubkey: testPubkeyFromSeed(1),
  identifier: 'scene-stealer',
);

final _openedBadge = Nip58BadgeDefinition(
  event: Event.fromJson({
    'id': '1'.padLeft(64, '0'),
    'pubkey': _openedCoordinate.pubkey,
    'created_at': 1000,
    'kind': EventKind.badgeDefinition,
    'tags': const <List<String>>[],
    'content': '',
    'sig': '',
  }),
  coordinate: _openedCoordinate.value,
  dTag: _openedCoordinate.identifier,
  name: 'Scene Stealer',
  imageUrl: 'https://media.divine.video/scene.png',
);
