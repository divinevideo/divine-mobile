// ABOUTME: Exercises the Home invitation without invoking the camera or publishing.
// ABOUTME: Checks dismissal, permission denial and revoked remix permission.
import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:clock/clock.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart' show VideoEvent;
import 'package:openvine/blocs/camera_permission/camera_permission_bloc.dart';
import 'package:openvine/features/creation_prompt/creation_prompt_card.dart';
import 'package:openvine/features/creation_prompt/creation_prompt_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/video_publish_provider.dart';
import 'package:openvine/repositories/remix_consent_repository.dart';
import 'package:openvine/services/classics_warmup.dart';
import 'package:openvine/services/draft_storage_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

import '../../helpers/go_router.dart';
import '../../helpers/test_provider_overrides.dart';

class _Storage extends Mock implements DraftStorageService {}

class _Consent extends Mock implements RemixConsentRepository {}

class _Camera extends MockBloc<CameraPermissionEvent, CameraPermissionState>
    implements CameraPermissionBloc {}

void main() {
  final owner = 'a' * 64;
  final video = VideoEvent(
    id: 'b' * 64,
    pubkey: 'c' * 64,
    createdAt: 1520772547,
    content: '',
    timestamp: DateTime(2018),
    videoUrl: 'https://example.com/test.mp4',
    isVerifiedArchive: true,
  );

  late CreationPromptCubit cubit;
  late _Consent consent;
  late _Storage storage;
  late bool editorRequested;
  late _Camera camera;
  late MockGoRouter router;
  late StreamController<CameraPermissionState> permissions;

  setUp(() async {
    SharedPreferences.setMockInitialValues({
      ClassicsWarmup.storageKey(owner): ['first', 'second', 'third'],
    });
    final prefs = await SharedPreferences.getInstance();
    cubit = CreationPromptCubit(
      preferences: prefs,
      owner: owner,
      progress: const Stream<void>.empty(),
      watchDraft: (_) => Stream.value(true),
    );
    consent = _Consent();
    storage = _Storage();
    when(() => storage.ownerPubkey).thenReturn(owner);
    editorRequested = false;
    camera = _Camera();
    router = MockGoRouter();
    permissions = StreamController<CameraPermissionState>.broadcast();
    whenListen(
      camera,
      permissions.stream,
      initialState: const CameraPermissionLoaded(.canRequest),
    );
    addTearDown(permissions.close);
    addTearDown(cubit.close);
  });

  Widget subject({bool enabled = true}) => ProviderScope(
    overrides: [
      authServiceProvider.overrideWithValue(
        createMockAuthService(currentPublicKeyHex: owner),
      ),
      remixConsentRepositoryProvider.overrideWithValue(consent),
      draftStorageServiceProvider.overrideWithValue(storage),
      videoPublishProvider.overrideWith(() {
        editorRequested = true;
        throw StateError('The editor should not be opened');
      }),
    ],
    child: MockGoRouterProvider(
      goRouter: router,
      child: MultiBlocProvider(
        providers: [
          BlocProvider<CameraPermissionBloc>.value(value: camera),
          if (enabled) BlocProvider.value(value: cubit),
        ],
        child: MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: CreationPromptCard(video: video)),
        ),
      ),
    ),
  );

  group('renders', () {
    testWidgets('absent experiment scope keeps the feed clear', (tester) async {
      await tester.pumpWidget(subject(enabled: false));
      expect(find.text('Try it'), findsNothing);
      verifyZeroInteractions(consent);
    });
  });

  group('interactions', () {
    Future<Completer<bool>> startEdit(WidgetTester tester) async {
      await withClock(
        Clock.fixed(DateTime(2020)),
        () => cubit.store.schedule('draft'),
      );
      cubit.refreshReminder();
      final check = Completer<bool>();
      when(() => storage.watchEditableDraft('draft'))
          .thenAnswer((_) => check.future.asStream());
      await tester.pumpWidget(subject());
      await tester.pumpAndSettle();
      await tester.tap(find.text('Edit'));
      await tester.pump();
      verify(() => storage.watchEditableDraft('draft')).called(1);
      return check;
    }

    testWidgets('Skip wins while Edit is validating a draft', (tester) async {
      final check = await startEdit(tester);
      await tester.tap(find.text('Skip'));
      await tester.pump();
      check.complete(true);
      await tester.pumpAndSettle();
      expect(cubit.store.reminder, isNull);
      expect(editorRequested, isFalse);
      verifyZeroInteractions(router);
    });

    testWidgets('Edit leaves a newer reminder for the same draft intact', (
      tester,
    ) async {
      final check = await startEdit(tester);
      await cubit.store.schedule('draft');
      final replacement = cubit.store.reminder;
      check.complete(true);
      await tester.pumpAndSettle();
      expect(cubit.store.reminder, replacement);
      expect(editorRequested, isFalse);
      verifyZeroInteractions(router);
    });

    testWidgets('Skip persists without opening a route', (tester) async {
      await tester.pumpWidget(subject());
      await tester.tap(find.text('Skip'));
      await tester.pump();
      expect(cubit.store.dismissed, isTrue);
      expect(find.text('Try it'), findsNothing);
      verifyZeroInteractions(router);
      verifyNever(() => camera.add(const CameraPermissionRequest()));
    });

    testWidgets('denying the camera never opens a recorder or publishes', (
      tester,
    ) async {
      await tester.pumpWidget(subject());
      await tester.tap(find.text('Try it'));
      await tester.pump();
      verify(() => camera.add(const CameraPermissionRequest())).called(1);
      permissions.add(const CameraPermissionLoaded(.canRequest));
      await tester.pumpAndSettle();
      verifyZeroInteractions(router);
      expect(cubit.state, CreationOffer.none);
    });

    testWidgets('revoked reuse leaves the original recording option', (
      tester,
    ) async {
      when(() => consent.consentForVideo(video))
          .thenAnswer((_) async => RemixConsent.blocked);
      await tester.pumpWidget(subject());
      await tester.tap(find.text('Remix'));
      await tester.pumpAndSettle();
      expect(find.text('Remix'), findsNothing);
      expect(find.text('Try it'), findsOneWidget);
      verifyZeroInteractions(router);
    });
  });
}
