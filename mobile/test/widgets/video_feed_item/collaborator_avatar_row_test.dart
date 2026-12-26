// ABOUTME: Widget tests for status-aware collaborator row rendering.
// ABOUTME: Tests CollaboratorVisibilityBuilder and CollaboratorAvatarRowBody.

import 'package:collaborator_repository/collaborator_repository.dart';
import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/providers/user_profile_providers.dart';
import 'package:openvine/screens/other_profile_screen.dart';
import 'package:openvine/screens/profile_screen_router.dart';
import 'package:openvine/widgets/user_avatar.dart';
import 'package:openvine/widgets/video_feed_item/collaborator_avatar_row.dart';
import 'package:riverpod_annotation/riverpod_annotation.dart';

import '../../helpers/test_provider_overrides.dart';
import '../../helpers/test_pubkeys.dart';

class _MockCollaboratorConfirmationRepository extends Mock
    implements CollaboratorConfirmationRepository {}

Finder _divineIcon(DivineIconName icon) => find.byWidgetPredicate(
  (widget) => widget is DivineIcon && widget.icon == icon,
);

const _creatorPubkey =
    'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
const String _collab1 = syntheticTestPubkey;
const String _collab2 = syntheticOtherTestPubkey;
const _collab3 =
    'dddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddd';
const _thirdPartyPubkey =
    'eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee';

UserProfile _makeProfile(String pubkey, String name) => UserProfile(
  pubkey: pubkey,
  displayName: name,
  name: name.toLowerCase(),
  rawData: const {},
  createdAt: DateTime(2025),
  eventId: 'evt_$pubkey',
);

VideoEvent _video({
  List<String> collaborators = const [],
  String? addressableDTag,
}) => VideoEvent(
  id: 'test_video_id_00000000000000000000000000000000000000000000000000',
  pubkey: _creatorPubkey,
  createdAt: 1700000000,
  content: '',
  timestamp: DateTime.fromMillisecondsSinceEpoch(1700000000 * 1000),
  videoUrl: 'https://example.com/video.mp4',
  collaboratorPubkeys: collaborators,
  addressableDTag: addressableDTag,
);

Widget _wrap(Widget child, {List<Override> overrides = const []}) {
  return ProviderScope(
    overrides: overrides,
    child: MaterialApp(
      localizationsDelegates: appLocalizationsDelegates,
      supportedLocales: AppLocalizations.supportedLocales,
      home: Scaffold(body: child),
    ),
  );
}

AppLocalizations get _l10n => lookupAppLocalizations(const Locale('en'));

/// A third-party viewer whose collaborators have all accepted, so every
/// tagged pubkey renders without the pending decoration.
CollaboratorVisibility _allConfirmed(List<String> pubkeys) =>
    CollaboratorVisibility(
      taggedPubkeys: pubkeys,
      statusByPubkey: {
        for (final pubkey in pubkeys) pubkey: CollaboratorStatus.confirmed,
      },
      currentUserPubkey: _thirdPartyPubkey,
      creatorPubkey: _creatorPubkey,
      isResolved: true,
    );

void main() {
  group(CollaboratorVisibilityBuilder, () {
    Future<CollaboratorVisibility> resolve(
      WidgetTester tester,
      VideoEvent? video,
    ) async {
      late CollaboratorVisibility resolved;
      await tester.pumpWidget(
        _wrap(
          CollaboratorVisibilityBuilder(
            video: video,
            builder: (context, visibility) {
              resolved = visibility;
              return const SizedBox.shrink();
            },
          ),
        ),
      );
      return resolved;
    }

    testWidgets('resolves no one when the video tags no collaborators', (
      tester,
    ) async {
      final visibility = await resolve(tester, _video());
      expect(visibility.visiblePubkeys, isEmpty);
    });

    testWidgets('resolves no one when there is no video', (tester) async {
      final visibility = await resolve(tester, null);
      expect(visibility.visiblePubkeys, isEmpty);
    });

    // Before a video's acceptance status can be looked up, an unaccepted
    // collaborator must not be shown to anyone but the author (#10001).
    group('while acceptance status is unavailable', () {
      Future<void> pumpRow(
        WidgetTester tester, {
        required String? viewerPubkey,
        CollaboratorConfirmationRepository? repository,
        String? addressableDTag = 'collab-video',
      }) async {
        await tester.pumpWidget(
          _wrap(
            // Rendered the way the feed overlay renders it.
            CollaboratorVisibilityBuilder(
              video: _video(
                collaborators: const [_collab1],
                addressableDTag: addressableDTag,
              ),
              builder: (context, visibility) =>
                  CollaboratorAvatarRowBody(visibility: visibility),
            ),
            overrides: [
              authServiceProvider.overrideWithValue(
                createMockAuthService(currentPublicKeyHex: viewerPubkey),
              ),
              collaboratorConfirmationRepositoryProvider.overrideWithValue(
                repository,
              ),
              fetchUserProfileProvider(
                _collab1,
              ).overrideWith((ref) async => _makeProfile(_collab1, 'Alice')),
            ],
          ),
        );
        await tester.pump();
      }

      testWidgets(
        'hides them from another viewer before the repository is ready',
        (tester) async {
          await pumpRow(tester, viewerPubkey: _thirdPartyPubkey);

          expect(_divineIcon(DivineIconName.users), findsNothing);
        },
      );

      testWidgets('hides them from a viewer with no pubkey', (tester) async {
        await pumpRow(
          tester,
          viewerPubkey: null,
          repository: _MockCollaboratorConfirmationRepository(),
        );

        expect(_divineIcon(DivineIconName.users), findsNothing);
      });

      testWidgets('hides them on a video with no addressable id', (
        tester,
      ) async {
        await pumpRow(
          tester,
          viewerPubkey: _thirdPartyPubkey,
          repository: _MockCollaboratorConfirmationRepository(),
          addressableDTag: null,
        );

        expect(_divineIcon(DivineIconName.users), findsNothing);
      });

      testWidgets('still shows the author their own invitees', (
        tester,
      ) async {
        await pumpRow(tester, viewerPubkey: _creatorPubkey);

        expect(_divineIcon(DivineIconName.users), findsOneWidget);
        // Unconfirmed until status loads, so the invitee renders as pending.
        expect(
          find.byWidgetPredicate(
            (w) =>
                w is Semantics &&
                w.properties.label ==
                    _l10n.videoCollaboratorPendingSemanticLabel,
          ),
          findsOneWidget,
        );
      });
    });
  });

  group(CollaboratorAvatarRowBody, () {
    group('padding', () {
      testWidgets('adds no space when every collaborator is filtered out', (
        tester,
      ) async {
        await tester.pumpWidget(
          _wrap(
            const Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                CollaboratorAvatarRowBody(
                  visibility: CollaboratorVisibility(
                    taggedPubkeys: [_collab1],
                    statusByPubkey: {_collab1: CollaboratorStatus.pending},
                    currentUserPubkey: _thirdPartyPubkey,
                    creatorPubkey: _creatorPubkey,
                    isResolved: true,
                  ),
                  padding: EdgeInsets.only(top: 4),
                ),
              ],
            ),
          ),
        );

        expect(_divineIcon(DivineIconName.users), findsNothing);
        expect(
          tester.getSize(find.byType(CollaboratorAvatarRowBody)).height,
          equals(0),
        );
      });

      testWidgets('adds the padding above a visible row', (tester) async {
        await tester.pumpWidget(
          _wrap(
            Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                CollaboratorAvatarRowBody(
                  visibility: _allConfirmed(const [_collab1]),
                  padding: const EdgeInsets.only(top: 4),
                ),
              ],
            ),
          ),
        );

        final rowTop = tester.getTopLeft(
          find.byType(CollaboratorAvatarRowBody),
        );
        final pillTop = tester.getTopLeft(
          find.bySemanticsIdentifier('collaborator_avatar_row'),
        );
        expect(pillTop.dy - rowTop.dy, equals(4));
      });
    });

    testWidgets(
      'inviter view: pending collaborator avatar dimmed with semantic label',
      (tester) async {
        await tester.pumpWidget(
          _wrap(
            const CollaboratorAvatarRowBody(
              visibility: CollaboratorVisibility(
                taggedPubkeys: [_collab1, _collab2],
                statusByPubkey: {
                  _collab1: CollaboratorStatus.pending,
                  _collab2: CollaboratorStatus.confirmed,
                },
                currentUserPubkey: _creatorPubkey,
                creatorPubkey: _creatorPubkey,
              ),
            ),
          ),
        );

        expect(find.byType(UserAvatar), findsNWidgets(2));
        // These faces are part of one pill, without individual video rings.
        expect(
          tester
              .widgetList<UserAvatar>(find.byType(UserAvatar))
              .map((face) => face.pubkey),
          everyElement(isNull),
        );
        // Exactly one avatar is wrapped in Opacity (the pending one).
        final opacityWidgets = tester.widgetList<Opacity>(find.byType(Opacity));
        expect(opacityWidgets, hasLength(1));
        expect(opacityWidgets.first.opacity, closeTo(0.55, 0.001));

        // Pending semantic label present on the dimmed avatar (find via
        // widget predicate so the test doesn't need ensureSemantics).
        expect(
          find.byWidgetPredicate(
            (w) =>
                w is Semantics &&
                w.properties.label ==
                    _l10n.videoCollaboratorPendingSemanticLabel,
          ),
          findsOneWidget,
        );
      },
    );

    testWidgets('inviter view: pending count appears in label suffix', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          const CollaboratorAvatarRowBody(
            visibility: CollaboratorVisibility(
              taggedPubkeys: [_collab1, _collab2],
              statusByPubkey: {
                _collab1: CollaboratorStatus.pending,
                _collab2: CollaboratorStatus.pending,
              },
              currentUserPubkey: _creatorPubkey,
              creatorPubkey: _creatorPubkey,
            ),
          ),
          overrides: [
            fetchUserProfileProvider(
              _collab1,
            ).overrideWith((ref) async => _makeProfile(_collab1, 'Alice')),
            fetchUserProfileProvider(
              _collab2,
            ).overrideWith((ref) async => _makeProfile(_collab2, 'Bob')),
          ],
        ),
      );
      await tester.pumpAndSettle();

      final base = _l10n.videoCollaboratorWithMore('Alice', 1);
      final expectedLabel = _l10n.videoCollaboratorWithPendingSuffix(base, 2);
      expect(find.text(expectedLabel), findsOneWidget);
    });

    testWidgets('recipient view (ignored): own avatar filtered out', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          const CollaboratorAvatarRowBody(
            visibility: CollaboratorVisibility(
              taggedPubkeys: [_collab1, _collab2],
              statusByPubkey: {
                _collab1: CollaboratorStatus.ignored,
                _collab2: CollaboratorStatus.confirmed,
              },
              currentUserPubkey: _collab1,
              creatorPubkey: _creatorPubkey,
              isResolved: true,
            ),
          ),
          overrides: [
            fetchUserProfileProvider(
              _collab1,
            ).overrideWith((ref) async => _makeProfile(_collab1, 'Alice')),
            fetchUserProfileProvider(
              _collab2,
            ).overrideWith((ref) async => _makeProfile(_collab2, 'Bob')),
          ],
        ),
      );
      await tester.pumpAndSettle();

      // Row still renders for _collab2.
      expect(_divineIcon(DivineIconName.users), findsOneWidget);
      // Label is the single-collaborator variant naming Bob — not Alice.
      expect(find.text(_l10n.videoCollaboratorWithOne('Bob')), findsOneWidget);
      expect(find.text(_l10n.videoCollaboratorWithOne('Alice')), findsNothing);
      // No pending decoration on recipient view.
      expect(find.byType(Opacity), findsNothing);
    });

    testWidgets('recipient view (ignored, sole collaborator): row shrinks', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          const CollaboratorAvatarRowBody(
            visibility: CollaboratorVisibility(
              taggedPubkeys: [_collab1],
              statusByPubkey: {_collab1: CollaboratorStatus.ignored},
              currentUserPubkey: _collab1,
              creatorPubkey: _creatorPubkey,
              isResolved: true,
            ),
          ),
        ),
      );

      expect(_divineIcon(DivineIconName.users), findsNothing);
    });

    testWidgets(
      'recipient view (confirmed): own avatar visible without decoration',
      (tester) async {
        await tester.pumpWidget(
          _wrap(
            const CollaboratorAvatarRowBody(
              visibility: CollaboratorVisibility(
                taggedPubkeys: [_collab1],
                statusByPubkey: {_collab1: CollaboratorStatus.confirmed},
                currentUserPubkey: _collab1,
                creatorPubkey: _creatorPubkey,
                isResolved: true,
              ),
            ),
          ),
        );

        expect(_divineIcon(DivineIconName.users), findsOneWidget);
        expect(find.byType(Opacity), findsNothing);
        expect(
          find.byWidgetPredicate(
            (w) =>
                w is Semantics &&
                w.properties.label ==
                    _l10n.videoCollaboratorPendingSemanticLabel,
          ),
          findsNothing,
        );
      },
    );

    testWidgets(
      'third-party view: unconfirmed collaborators are not rendered at all',
      (tester) async {
        // Pre-#6907 this row rendered every creator-tagged pubkey to third
        // parties, so tagging someone publicly credited them whether or not
        // they ever accepted.
        await tester.pumpWidget(
          _wrap(
            const CollaboratorAvatarRowBody(
              visibility: CollaboratorVisibility(
                taggedPubkeys: [_collab1, _collab2],
                statusByPubkey: {
                  _collab1: CollaboratorStatus.pending,
                  _collab2: CollaboratorStatus.pending,
                },
                currentUserPubkey: _thirdPartyPubkey,
                creatorPubkey: _creatorPubkey,
                isResolved: true,
              ),
            ),
          ),
        );

        expect(_divineIcon(DivineIconName.users), findsNothing);
      },
    );

    testWidgets(
      'third-party view: renders nothing until the query resolves',
      (tester) async {
        await tester.pumpWidget(
          _wrap(
            const CollaboratorAvatarRowBody(
              visibility: CollaboratorVisibility(
                taggedPubkeys: [_collab1],
                statusByPubkey: {_collab1: CollaboratorStatus.confirmed},
                currentUserPubkey: _thirdPartyPubkey,
                creatorPubkey: _creatorPubkey,
              ),
            ),
          ),
        );

        expect(_divineIcon(DivineIconName.users), findsNothing);
      },
    );

    testWidgets(
      'third-party view: confirmed collaborators render without decoration',
      (tester) async {
        await tester.pumpWidget(
          _wrap(
            const CollaboratorAvatarRowBody(
              visibility: CollaboratorVisibility(
                taggedPubkeys: [_collab1, _collab2],
                statusByPubkey: {
                  _collab1: CollaboratorStatus.pending,
                  _collab2: CollaboratorStatus.confirmed,
                },
                currentUserPubkey: _thirdPartyPubkey,
                creatorPubkey: _creatorPubkey,
                isResolved: true,
              ),
            ),
            overrides: [
              fetchUserProfileProvider(
                _collab1,
              ).overrideWith((ref) async => _makeProfile(_collab1, 'Alice')),
              fetchUserProfileProvider(
                _collab2,
              ).overrideWith((ref) async => _makeProfile(_collab2, 'Bob')),
            ],
          ),
        );
        await tester.pumpAndSettle();

        expect(_divineIcon(DivineIconName.users), findsOneWidget);
        expect(
          find.text(_l10n.videoCollaboratorWithOne('Bob')),
          findsOneWidget,
        );
        expect(
          find.text(_l10n.videoCollaboratorWithOne('Alice')),
          findsNothing,
        );
        // Third-party viewers never see the pending decoration.
        expect(find.byType(Opacity), findsNothing);
        expect(
          find.byWidgetPredicate(
            (w) =>
                w is Semantics &&
                w.properties.label ==
                    _l10n.videoCollaboratorPendingSemanticLabel,
          ),
          findsNothing,
        );
      },
    );

    testWidgets('multi-collaborator row opens picker with every collaborator', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          CollaboratorAvatarRowBody(
            visibility: _allConfirmed(const [_collab1, _collab2, _collab3]),
          ),
          overrides: [
            fetchUserProfileProvider(
              _collab1,
            ).overrideWith((ref) async => _makeProfile(_collab1, 'Alice')),
            fetchUserProfileProvider(
              _collab2,
            ).overrideWith((ref) async => _makeProfile(_collab2, 'Bob')),
            fetchUserProfileProvider(
              _collab3,
            ).overrideWith((ref) async => _makeProfile(_collab3, 'Casey')),
          ],
        ),
      );
      await tester.pumpAndSettle();

      expect(
        find.text(_l10n.videoCollaboratorWithMore('Alice', 2)),
        findsOneWidget,
      );
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is Semantics &&
              w.properties.label == '${_l10n.metadataCollaboratorsLabel}: 3',
        ),
        findsOneWidget,
      );
      expect(
        find.byWidgetPredicate(
          (w) =>
              w is Semantics &&
              w.properties.label == _l10n.videoCollaboratorCountLabel(3),
        ),
        findsNothing,
      );

      await tester.tap(find.text(_l10n.videoCollaboratorWithMore('Alice', 2)));
      await tester.pumpAndSettle();

      expect(find.text(_l10n.metadataCollaboratorsLabel), findsOneWidget);
      expect(find.text('Alice'), findsOneWidget);
      expect(find.text('Bob'), findsOneWidget);
      expect(find.text('Casey'), findsOneWidget);
    });

    // Pushing your own viewer route from above the tab shell stacks a second
    // shell page (#11097), so the picker row naming you goes to your tab.
    testWidgets('picker row naming you opens your Profile tab', (tester) async {
      final router = GoRouter(
        routes: [
          GoRoute(
            path: '/',
            builder: (_, _) => const Scaffold(
              body: CollaboratorAvatarRowBody(
                visibility: CollaboratorVisibility(
                  taggedPubkeys: [_collab1, _collab2, _collab3],
                  statusByPubkey: {
                    _collab1: CollaboratorStatus.confirmed,
                    _collab2: CollaboratorStatus.confirmed,
                    _collab3: CollaboratorStatus.confirmed,
                  },
                  currentUserPubkey: _collab2,
                  creatorPubkey: _creatorPubkey,
                  isResolved: true,
                ),
              ),
            ),
          ),
          GoRoute(
            path: ProfileScreenRouter.pathWithNpub,
            builder: (_, _) => const Scaffold(body: Text('profile tab')),
          ),
          GoRoute(
            path: OtherProfileScreen.pathWithNpub,
            builder: (_, _) => const Scaffold(body: Text('profile viewer')),
          ),
        ],
      );
      addTearDown(router.dispose);

      await tester.pumpWidget(
        ProviderScope(
          overrides: [
            authServiceProvider.overrideWithValue(
              createMockAuthService(currentPublicKeyHex: _collab2),
            ),
            fetchUserProfileProvider(
              _collab1,
            ).overrideWith((ref) async => _makeProfile(_collab1, 'Alice')),
            fetchUserProfileProvider(
              _collab2,
            ).overrideWith((ref) async => _makeProfile(_collab2, 'Bob')),
            fetchUserProfileProvider(
              _collab3,
            ).overrideWith((ref) async => _makeProfile(_collab3, 'Casey')),
          ],
          child: MaterialApp.router(
            routerConfig: router,
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
          ),
        ),
      );
      await tester.pumpAndSettle();
      await tester.tap(find.text(_l10n.videoCollaboratorWithMore('Alice', 2)));
      await tester.pumpAndSettle();

      await tester.tap(find.text('Bob'));
      await tester.pumpAndSettle();

      expect(find.text('profile tab'), findsOneWidget);
      expect(find.text('profile viewer'), findsNothing);
    });

    testWidgets('picker sizes to its rows instead of a fixed fraction', (
      tester,
    ) async {
      // Phone-sized, so a sheet sized as a fraction of the screen would leave
      // a visible gap under two rows.
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      await tester.pumpWidget(
        _wrap(
          CollaboratorAvatarRowBody(
            visibility: _allConfirmed(const [_collab1, _collab2]),
          ),
          overrides: [
            fetchUserProfileProvider(
              _collab1,
            ).overrideWith((ref) async => _makeProfile(_collab1, 'Alice')),
            fetchUserProfileProvider(
              _collab2,
            ).overrideWith((ref) async => _makeProfile(_collab2, 'Bob')),
          ],
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text(_l10n.videoCollaboratorWithMore('Alice', 1)));
      await tester.pumpAndSettle();

      final sheetBottom = tester.getBottomLeft(find.byType(VineBottomSheet)).dy;
      final lastRowBottom = tester
          .getBottomLeft(
            find.ancestor(
              of: find.text('Bob'),
              matching: find.byType(ListTile),
            ),
          )
          .dy;

      // Only the list's own 16px bottom padding sits under the last row.
      expect(sheetBottom - lastRowBottom, moreOrLessEquals(16));
    });

    testWidgets('dragging a picker row down closes the picker', (tester) async {
      await tester.pumpWidget(
        _wrap(
          CollaboratorAvatarRowBody(
            visibility: _allConfirmed(const [_collab1, _collab2]),
          ),
          overrides: [
            fetchUserProfileProvider(
              _collab1,
            ).overrideWith((ref) async => _makeProfile(_collab1, 'Alice')),
            fetchUserProfileProvider(
              _collab2,
            ).overrideWith((ref) async => _makeProfile(_collab2, 'Bob')),
          ],
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text(_l10n.videoCollaboratorWithMore('Alice', 1)));
      await tester.pumpAndSettle();
      expect(find.byType(VineBottomSheet), findsOneWidget);

      await tester.drag(find.text('Bob'), const Offset(0, 400));
      await tester.pumpAndSettle();

      expect(find.byType(VineBottomSheet), findsNothing);
    });

    testWidgets('picker scrolls when its rows outgrow the screen', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(375, 667);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final pubkeys = [
        for (var i = 0; i < 20; i++) i.toRadixString(16).padLeft(64, '0'),
      ];
      await tester.pumpWidget(
        _wrap(
          CollaboratorAvatarRowBody(visibility: _allConfirmed(pubkeys)),
          overrides: [
            for (final (i, pubkey) in pubkeys.indexed)
              fetchUserProfileProvider(pubkey).overrideWith(
                (ref) async => _makeProfile(pubkey, 'Collaborator $i'),
              ),
          ],
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(
        find.text(_l10n.videoCollaboratorWithMore('Collaborator 0', 19)),
      );
      await tester.pumpAndSettle();

      expect(tester.takeException(), isNull);
      final lastRow = find.text('Collaborator 19');
      expect(lastRow, findsNothing);

      await tester.scrollUntilVisible(
        lastRow,
        200,
        scrollable: find.descendant(
          of: find.byType(VineBottomSheet),
          matching: find.byType(Scrollable),
        ),
      );

      expect(lastRow, findsOneWidget);
    });

    testWidgets('expanded picker omits collaborator ignored by current user', (
      tester,
    ) async {
      await tester.pumpWidget(
        _wrap(
          const CollaboratorAvatarRowBody(
            visibility: CollaboratorVisibility(
              taggedPubkeys: [_collab1, _collab2, _collab3],
              statusByPubkey: {
                _collab1: CollaboratorStatus.ignored,
                _collab2: CollaboratorStatus.confirmed,
                _collab3: CollaboratorStatus.confirmed,
              },
              currentUserPubkey: _collab1,
              creatorPubkey: _creatorPubkey,
              isResolved: true,
            ),
          ),
          overrides: [
            fetchUserProfileProvider(
              _collab1,
            ).overrideWith((ref) async => _makeProfile(_collab1, 'Alice')),
            fetchUserProfileProvider(
              _collab2,
            ).overrideWith((ref) async => _makeProfile(_collab2, 'Bob')),
            fetchUserProfileProvider(
              _collab3,
            ).overrideWith((ref) async => _makeProfile(_collab3, 'Casey')),
          ],
        ),
      );
      await tester.pumpAndSettle();

      await tester.tap(find.text(_l10n.videoCollaboratorWithMore('Bob', 1)));
      await tester.pumpAndSettle();

      expect(find.text(_l10n.metadataCollaboratorsLabel), findsOneWidget);
      expect(find.text('Alice'), findsNothing);
      expect(find.text('Bob'), findsOneWidget);
      expect(find.text('Casey'), findsOneWidget);
    });
  });
}
