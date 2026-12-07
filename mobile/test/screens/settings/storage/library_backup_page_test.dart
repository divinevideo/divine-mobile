// ABOUTME: Widget tests for the library backup screen: what each step shows,
// ABOUTME: which actions it offers, and that a running backup cannot be left.

import 'dart:async';

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/blocs/library_backup/library_backup_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/divine_video_draft.dart';
import 'package:openvine/models/library_backup_contents.dart';
import 'package:openvine/providers/app_version_provider.dart';
import 'package:openvine/providers/library_backup_providers.dart';
import 'package:openvine/screens/settings/storage/library_backup_page.dart';
import 'package:openvine/services/library_backup_service.dart';
import 'package:openvine/utils/byte_size_format.dart';
import 'package:pro_video_editor/pro_video_editor.dart';

class _MockCubit extends MockCubit<LibraryBackupState>
    implements LibraryBackupCubit {}

class _MockService extends Mock implements LibraryBackupService {}

const _home = '/home-stub';

LibraryBackupLeftOutClip _leftOut(String id, LibraryBackupLeftOutReason why) =>
    LibraryBackupLeftOutClip(
      DivineVideoClip(
        id: id,
        video: EditorVideo.file('/docs/$id.mp4'),
        duration: const Duration(seconds: 3),
        recordedAt: DateTime.utc(2026, 12, 7),
        targetAspectRatio: .vertical,
        originalAspectRatio: 9 / 16,
      ),
      why,
    );

LibraryBackupLeftOutDraft _leftOutDraft(
  String title,
  LibraryBackupLeftOutReason why,
) => LibraryBackupLeftOutDraft(
  DivineVideoDraft.create(
    id: 'draft-$title',
    clips: [_leftOut('clip-$title', why).clip],
    title: title,
    description: '',
    hashtags: const {},
    selectedApproach: 'native',
  ),
  why,
);

const _somethingLeft = LibraryBackupContents(
  records: [],
  files: [],
  clipCount: 4,
  draftCount: 1,
);

const _nothingLeft = LibraryBackupContents(
  records: [],
  files: [],
  clipCount: 0,
  draftCount: 0,
);

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));

  /// Opens [screen] on top of a home route, as Settings opens it.
  Future<void> pumpScreen(WidgetTester tester, Widget screen) async {
    final router = GoRouter(
      initialLocation: _home,
      routes: [
        GoRoute(
          path: _home,
          builder: (_, _) => const Scaffold(body: Text('Home')),
        ),
        GoRoute(path: LibraryBackupPage.path, builder: (_, _) => screen),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      MaterialApp.router(
        localizationsDelegates: appLocalizationsDelegates,
        supportedLocales: AppLocalizations.supportedLocales,
        routerConfig: router,
      ),
    );
    unawaited(router.push(LibraryBackupPage.path));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
  }

  group(LibraryBackupView, () {
    late _MockCubit cubit;

    setUp(() => cubit = _MockCubit());

    Future<void> pumpView(WidgetTester tester, LibraryBackupState state) {
      when(() => cubit.state).thenReturn(state);
      return pumpScreen(
        tester,
        BlocProvider<LibraryBackupCubit>.value(
          value: cubit,
          child: const LibraryBackupView(),
        ),
      );
    }

    group('renders', () {
      testWidgets('explains the backup and offers both actions', (
        tester,
      ) async {
        await pumpView(tester, const LibraryBackupState());

        expect(find.text(l10n.libraryBackupIntro), findsOneWidget);
        expect(find.text(l10n.libraryBackupEncryptionNote), findsOneWidget);
        expect(find.text(l10n.libraryBackupBackUpButton), findsOneWidget);
        expect(find.text(l10n.libraryBackupRestoreButton), findsOneWidget);
      });

      testWidgets('shows how far a backup is written', (tester) async {
        await pumpView(
          tester,
          const LibraryBackupState(
            status: LibraryBackupStatus.writing,
            doneBytes: 3 * 1024 * 1024,
            totalBytes: 10 * 1024 * 1024,
          ),
        );

        expect(find.text(l10n.libraryBackupWriting), findsOneWidget);
        expect(
          find.text(
            l10n.libraryBackupProgress(
              formatByteSize(3 * 1024 * 1024),
              formatByteSize(10 * 1024 * 1024),
            ),
          ),
          findsOneWidget,
        );
        expect(find.text(l10n.libraryBackupKeepOpen), findsOneWidget);
        expect(find.text(l10n.commonCancel), findsOneWidget);
        expect(find.text(l10n.libraryBackupBackUpButton), findsNothing);
      });

      testWidgets('offers no cancel while the library is gathered', (
        tester,
      ) async {
        await pumpView(
          tester,
          const LibraryBackupState(status: LibraryBackupStatus.preparing),
        );

        expect(find.text(l10n.libraryBackupPreparing), findsOneWidget);
        expect(find.text(l10n.commonCancel), findsNothing);
      });

      testWidgets('shows what a saved backup holds', (tester) async {
        await pumpView(
          tester,
          LibraryBackupState(
            status: LibraryBackupStatus.saved,
            doneBytes: 2048,
            totalBytes: 2048,
            clipCount: 7,
            draftCount: 3,
            leftOut: [
              _leftOut('a', LibraryBackupLeftOutReason.noProof),
              _leftOut('b', LibraryBackupLeftOutReason.stopMotion),
            ],
            leftOutDrafts: [
              _leftOutDraft('Beach', LibraryBackupLeftOutReason.noProof),
            ],
          ),
        );

        expect(find.text(l10n.libraryBackupSavedTitle), findsOneWidget);
        expect(find.text('7'), findsOneWidget);
        expect(find.text('3'), findsOneWidget);
        expect(find.text(formatByteSize(2048)), findsOneWidget);
        expect(find.text(l10n.libraryBackupLeftOutLabel), findsOneWidget);
        expect(find.text('2'), findsOneWidget);
        expect(
          find.text(l10n.libraryBackupLeftOutDraftsLabel),
          findsOneWidget,
        );
        expect(find.text('1'), findsOneWidget);
      });

      testWidgets('leaves out the left-out row when every clip went in', (
        tester,
      ) async {
        await pumpView(
          tester,
          const LibraryBackupState(
            status: LibraryBackupStatus.saved,
            totalBytes: 2048,
            clipCount: 7,
          ),
        );

        expect(find.text(l10n.libraryBackupLeftOutLabel), findsNothing);
        expect(find.text(l10n.libraryBackupLeftOutDraftsLabel), findsNothing);
      });

      testWidgets('names each clip it leaves out and why', (tester) async {
        await pumpView(
          tester,
          LibraryBackupState(
            status: LibraryBackupStatus.reviewing,
            clipCount: 4,
            draftCount: 1,
            leftOut: [
              _leftOut(
                'offline',
                LibraryBackupLeftOutReason.signingUnavailable,
              ),
              _leftOut('foreign', LibraryBackupLeftOutReason.notVerified),
            ],
            pendingContents: _somethingLeft,
          ),
        );

        expect(find.text(l10n.libraryBackupLeftOutTitle), findsOneWidget);
        expect(find.text(l10n.libraryBackupLeftOutIntro), findsOneWidget);
        expect(
          find.text(l10n.libraryBackupLeftOutSigningUnavailable),
          findsOneWidget,
        );
        expect(
          find.text(l10n.libraryBackupLeftOutNotVerified),
          findsOneWidget,
        );
        expect(find.text('4'), findsOneWidget);
        expect(find.text('2'), findsOneWidget);
        expect(find.text(l10n.libraryBackupBackUpRestButton), findsOneWidget);
        expect(find.text(l10n.libraryBackupBackUpButton), findsNothing);
      });

      final reasons = {
        LibraryBackupLeftOutReason.missingFootage:
            l10n.libraryBackupLeftOutMissingFootage,
        LibraryBackupLeftOutReason.signingUnsupported:
            l10n.libraryBackupLeftOutSigningUnsupported,
        LibraryBackupLeftOutReason.stopMotion:
            l10n.libraryBackupLeftOutStopMotion,
        LibraryBackupLeftOutReason.noProof: l10n.libraryBackupLeftOutNoProof,
      };
      for (final MapEntry(key: reason, value: message) in reasons.entries) {
        testWidgets('names the ${reason.name} reason', (tester) async {
          await pumpView(
            tester,
            LibraryBackupState(
              status: LibraryBackupStatus.reviewing,
              leftOut: [_leftOut('clip', reason)],
              pendingContents: _somethingLeft,
            ),
          );

          expect(find.text(message), findsOneWidget);
        });
      }

      testWidgets('names each draft it leaves out by title and why', (
        tester,
      ) async {
        await pumpView(
          tester,
          LibraryBackupState(
            status: LibraryBackupStatus.reviewing,
            draftCount: 2,
            leftOutDrafts: [
              _leftOutDraft(
                'Beach',
                LibraryBackupLeftOutReason.signingUnavailable,
              ),
              _leftOutDraft('', LibraryBackupLeftOutReason.notVerified),
            ],
            pendingContents: _somethingLeft,
          ),
        );

        expect(find.text('Beach'), findsOneWidget);
        expect(find.text(l10n.draftUntitled), findsOneWidget);
        expect(
          find.text(l10n.libraryBackupLeftOutDraftSigningUnavailable),
          findsOneWidget,
        );
        expect(
          find.text(l10n.libraryBackupLeftOutDraftNotVerified),
          findsOneWidget,
        );
        expect(find.text(l10n.libraryBackupLeftOutDraftsLabel), findsOneWidget);
        expect(find.text(l10n.libraryBackupLeftOutLabel), findsNothing);
      });

      final draftReasons = {
        LibraryBackupLeftOutReason.missingFootage:
            l10n.libraryBackupLeftOutDraftMissingFootage,
        LibraryBackupLeftOutReason.signingUnsupported:
            l10n.libraryBackupLeftOutSigningUnsupported,
        LibraryBackupLeftOutReason.stopMotion:
            l10n.libraryBackupLeftOutStopMotion,
        LibraryBackupLeftOutReason.noProof:
            l10n.libraryBackupLeftOutDraftNoProof,
      };
      for (final MapEntry(key: reason, value: message)
          in draftReasons.entries) {
        testWidgets('names the ${reason.name} reason of a draft', (
          tester,
        ) async {
          await pumpView(
            tester,
            LibraryBackupState(
              status: LibraryBackupStatus.reviewing,
              leftOutDrafts: [_leftOutDraft('Beach', reason)],
              pendingContents: _somethingLeft,
            ),
          );

          expect(find.text(message), findsOneWidget);
        });
      }

      testWidgets('says so when no clip can go in', (tester) async {
        await pumpView(
          tester,
          LibraryBackupState(
            status: LibraryBackupStatus.reviewing,
            leftOut: [_leftOut('clip', LibraryBackupLeftOutReason.noProof)],
            pendingContents: _nothingLeft,
          ),
        );

        expect(find.text(l10n.libraryBackupNothingLeft), findsOneWidget);
        expect(find.text(l10n.libraryBackupBackUpRestButton), findsNothing);
        expect(find.text(l10n.libraryBackupDoneButton), findsOneWidget);
      });

      testWidgets('shows what a restore brought back and left out', (
        tester,
      ) async {
        await pumpView(
          tester,
          const LibraryBackupState(
            status: LibraryBackupStatus.restored,
            restoreResult: LibraryRestoreResult(
              restoredClips: 5,
              restoredDrafts: 2,
              alreadyPresent: 4,
              conflicting: 1,
            ),
          ),
        );

        expect(find.text(l10n.libraryBackupRestoredTitle), findsOneWidget);
        expect(find.text('5'), findsOneWidget);
        expect(find.text(l10n.libraryBackupAlreadyHereLabel), findsOneWidget);
        expect(find.text('4'), findsOneWidget);
        expect(find.text(l10n.libraryBackupConflictLabel), findsOneWidget);
        expect(find.text(l10n.libraryBackupUnreadableLabel), findsNothing);
      });

      testWidgets('counts what a restore left out without valid credentials', (
        tester,
      ) async {
        await pumpView(
          tester,
          const LibraryBackupState(
            status: LibraryBackupStatus.restored,
            restoreResult: LibraryRestoreResult(
              restoredClips: 2,
              unproven: 3,
            ),
          ),
        );

        expect(find.text(l10n.libraryBackupUnprovenLabel), findsOneWidget);
        expect(find.text('3'), findsOneWidget);
      });

      final failures = {
        LibraryBackupFailure.nothingToBackUp: l10n.libraryBackupNothingToBackUp,
        LibraryBackupFailure.signer: l10n.libraryBackupSignerFailed,
        LibraryBackupFailure.wrongAccount: l10n.libraryBackupWrongAccount,
        LibraryBackupFailure.notABackup: l10n.libraryBackupNotABackup,
        LibraryBackupFailure.newerVersion: l10n.libraryBackupNewerVersion,
        LibraryBackupFailure.damaged: l10n.libraryBackupDamaged,
        LibraryBackupFailure.unchecked: l10n.libraryBackupCheckUnavailable,
        LibraryBackupFailure.storage: l10n.libraryBackupStorageFailed,
        LibraryBackupFailure.unknown: l10n.commonSomethingWentWrong,
      };
      for (final MapEntry(key: failure, value: message) in failures.entries) {
        testWidgets('names the ${failure.name} failure', (tester) async {
          await pumpView(
            tester,
            LibraryBackupState(
              status: LibraryBackupStatus.failed,
              failure: failure,
            ),
          );

          expect(find.text(message), findsOneWidget);
        });
      }
    });

    group('interactions', () {
      testWidgets('starts a backup and a restore', (tester) async {
        when(() => cubit.backUp()).thenAnswer((_) async {});
        when(() => cubit.restore()).thenAnswer((_) async {});
        await pumpView(tester, const LibraryBackupState());

        await tester.tap(find.text(l10n.libraryBackupBackUpButton));
        await tester.tap(find.text(l10n.libraryBackupRestoreButton));

        verify(() => cubit.backUp()).called(1);
        verify(() => cubit.restore()).called(1);
      });

      testWidgets('backs up the rest or stops from the review', (
        tester,
      ) async {
        when(() => cubit.backUpRest()).thenAnswer((_) async {});
        await pumpView(
          tester,
          LibraryBackupState(
            status: LibraryBackupStatus.reviewing,
            leftOut: [_leftOut('clip', LibraryBackupLeftOutReason.noProof)],
            pendingContents: _somethingLeft,
          ),
        );

        await tester.tap(find.text(l10n.libraryBackupBackUpRestButton));
        await tester.tap(find.text(l10n.commonCancel));

        verify(() => cubit.backUpRest()).called(1);
        verify(() => cubit.dismiss()).called(1);
      });

      testWidgets('cancels a running restore', (tester) async {
        await pumpView(
          tester,
          const LibraryBackupState(status: LibraryBackupStatus.restoring),
        );

        await tester.tap(find.text(l10n.commonCancel));

        verify(() => cubit.cancel()).called(1);
      });

      testWidgets('returns to the start from a result', (tester) async {
        await pumpView(
          tester,
          const LibraryBackupState(
            status: LibraryBackupStatus.failed,
            failure: LibraryBackupFailure.damaged,
          ),
        );

        await tester.tap(find.text(l10n.libraryBackupDoneButton));

        verify(() => cubit.dismiss()).called(1);
      });

      testWidgets('announces a saved backup', (tester) async {
        whenListen(
          cubit,
          Stream.value(
            const LibraryBackupState(status: LibraryBackupStatus.saved),
          ),
          initialState: const LibraryBackupState(
            status: LibraryBackupStatus.writing,
          ),
        );
        await pumpScreen(
          tester,
          BlocProvider<LibraryBackupCubit>.value(
            value: cubit,
            child: const LibraryBackupView(),
          ),
        );

        expect(
          tester.takeAnnouncements().map((a) => a.message),
          contains(l10n.libraryBackupSavedTitle),
        );
      });
    });

    group('navigation', () {
      testWidgets('cannot be left while a backup runs', (tester) async {
        await pumpView(
          tester,
          const LibraryBackupState(status: LibraryBackupStatus.writing),
        );

        await tester.binding.handlePopRoute();
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));

        expect(find.byType(LibraryBackupView), findsOneWidget);
        expect(find.text('Home'), findsNothing);
      });

      testWidgets('goes back when idle', (tester) async {
        await pumpView(tester, const LibraryBackupState());

        await tester.binding.handlePopRoute();
        await tester.pump();
        await tester.pump(const Duration(seconds: 1));

        expect(find.byType(LibraryBackupView), findsNothing);
        expect(find.text('Home'), findsOneWidget);
      });
    });
  });

  group(LibraryBackupPage, () {
    Future<void> pumpPage(
      WidgetTester tester,
      Future<LibraryBackupService?> Function() service,
    ) => pumpScreen(
      tester,
      ProviderScope(
        overrides: [
          libraryBackupServiceProvider.overrideWith((_) => service()),
          appVersionProvider.overrideWithValue('1.0.0'),
          libraryBackupScreenAwakeProvider.overrideWithValue(
            ({required enabled}) async {},
          ),
        ],
        child: const LibraryBackupPage(),
      ),
    );

    testWidgets('offers the backup once the account can sign', (tester) async {
      await pumpPage(tester, () async => _MockService());

      expect(find.byType(LibraryBackupView), findsOneWidget);
      expect(find.text(l10n.libraryBackupBackUpButton), findsOneWidget);
    });

    testWidgets('says the account is not ready without a signer', (
      tester,
    ) async {
      await pumpPage(tester, () async => null);

      expect(find.text(l10n.libraryBackupUnavailable), findsOneWidget);
      expect(find.byType(LibraryBackupView), findsNothing);
    });

    testWidgets('waits while the account is being prepared', (tester) async {
      final pending = Completer<LibraryBackupService?>();
      await pumpPage(tester, () => pending.future);

      expect(find.byType(LibraryBackupView), findsNothing);
      expect(find.text(l10n.libraryBackupUnavailable), findsNothing);
      expect(find.bySemanticsLabel(l10n.commonLoading), findsOneWidget);
    });
  });
}
