// ABOUTME: Widget tests for arranging a series: dragging, live numbers,
// ABOUTME: removing, adding, saving and leaving with unsaved changes.

import 'dart:async';

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/semantics.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/manage_series_episodes/manage_series_episodes_cubit.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/list_providers.dart';
import 'package:openvine/screens/series/manage_series_episodes_screen.dart';
import 'package:openvine/services/curated_list_service.dart';

import '../../helpers/large_screen_layout.dart';
import '../../helpers/test_provider_overrides.dart';
import '../../helpers/test_pubkeys.dart';

class _MockCuratedListService extends Mock implements CuratedListService {}

class _Settled extends VideoEventsByIdsSettled {
  @override
  bool build(List<String> videoIds) => true;
}

final String _owner = testPubkeyFromSeed(1);
final String _seriesId = '$_owner:road-trip';

String _episode(String dTag) => '34236:$_owner:$dTag';

VideoEvent _video(String dTag, {String? title}) => VideoEvent(
  id: 'id-$dTag',
  pubkey: _owner,
  eventKind: 34236,
  addressableDTag: dTag,
  title: title ?? 'Video $dTag',
  content: '',
  videoUrl: 'https://example.com/$dTag.mp4',
  createdAt: 1704067200,
  timestamp: DateTime.utc(2024, 1, 10, 12),
);

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));

  late _MockCuratedListService service;
  late List<String> items;
  late Map<String, VideoEvent> videos;

  setUp(() {
    service = _MockCuratedListService();
    items = ['one', 'two', 'three'].map(_episode).toList();
    videos = {
      for (final dTag in ['one', 'two', 'three', 'four'])
        _episode(dTag): _video(dTag),
    };
    when(() => service.getListById(_seriesId)).thenAnswer(
      (_) => CuratedList(
        id: 'road-trip',
        name: 'Road trip',
        pubkey: _owner,
        videoEventIds: items,
        createdAt: DateTime.utc(2026),
        updatedAt: DateTime.utc(2026),
        preservedTags: const [
          ['series', 'true'],
        ],
      ),
    );
  });

  void answerSave(Future<bool> Function() answer) => when(
    () => service.arrangeSeries(
      any(),
      before: any(named: 'before'),
      after: any(named: 'after'),
      removedAliases: any(named: 'removedAliases'),
    ),
  ).thenAnswer((_) => answer());

  /// Opens the list over a page that records what it was popped with.
  Future<List<Object?>> pumpList(
    WidgetTester tester, {
    Future<int?> Function()? onAdd,
    double textScale = 1,
  }) async {
    setTestWindowSize(tester, 402, height: 874);
    tester.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
    final results = <Object?>[];
    final router = GoRouter(
      routes: [
        GoRoute(
          path: '/',
          builder: (context, _) => TextButton(
            onPressed: () async =>
                results.add(await context.push<bool>('/manage')),
            child: const Text('open'),
          ),
        ),
        GoRoute(
          path: '/manage',
          builder: (_, _) => BlocProvider(
            create: (_) => ManageSeriesEpisodesCubit(
              service: service,
              seriesId: _seriesId,
            ),
            child: ManageSeriesEpisodesView(
              onAddEpisodes: onAdd == null ? null : (_) => onAdd(),
            ),
          ),
        ),
      ],
    );
    addTearDown(router.dispose);
    await tester.pumpWidget(
      testProviderScope(
        additionalOverrides: [
          videoEventsByIdsProvider.overrideWith(
            (ref, ids) => Stream.value([for (final id in ids) ?videos[id]]),
          ),
          videoEventsByIdsSettledProvider.overrideWith2((_) => _Settled()),
        ],
        child: MaterialApp.router(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          theme: VineTheme.theme,
          routerConfig: router,
        ),
      ),
    );
    await tester.tap(find.text('open'));
    await tester.pumpAndSettle();
    return results;
  }

  Finder handle(int episode) => find
      .byWidgetPredicate(
        (widget) => widget is DivineIcon && widget.icon == .dotsSixVertical,
      )
      .at(episode - 1);
  Finder removeButton(int episode) => find.bySemanticsLabel(
    l10n.seriesRemoveEpisodeSemanticLabel('$episode'),
  );
  Finder confirmButton() => find.widgetWithText(
    DivineButton,
    l10n.seriesRemoveEpisodeConfirmButton,
  );

  /// Takes [episode] out and confirms it.
  Future<void> remove(WidgetTester tester, int episode) async {
    await tester.tap(removeButton(episode));
    await tester.pumpAndSettle();
    await tester.tap(confirmButton());
    await tester.pumpAndSettle();
  }

  Finder saveButton() =>
      find.bySemanticsLabel(l10n.profileSetupUnsavedChangesSaveButton);
  Finder closeButton() => find.bySemanticsLabel(l10n.commonClose);

  /// The titles on screen from top to bottom.
  List<String> titles(WidgetTester tester) {
    final found = [
      for (final element in find.textContaining('Video ').evaluate())
        (
          (element.widget as Text).data!,
          tester.getTopLeft(find.byWidget(element.widget)).dy,
        ),
    ]..sort((a, b) => a.$2.compareTo(b.$2));
    return [for (final (title, _) in found) title];
  }

  /// The number in the row of [title].
  String numberOf(WidgetTester tester, String title) {
    final y = tester.getCenter(find.text(title)).dy;
    return [
      for (final number in ['1', '2', '3', '4'])
        for (final element in find.text(number).evaluate())
          if ((tester.getCenter(find.byWidget(element.widget)).dy - y).abs() <
              40)
            number,
    ].single;
  }

  group(ManageSeriesEpisodesView, () {
    group('renders', () {
      testWidgets('the episodes in order with their dates', (tester) async {
        await pumpList(tester);

        expect(titles(tester), ['Video one', 'Video two', 'Video three']);
        expect(numberOf(tester, 'Video three'), '3');
        expect(
          find.text(l10n.seriesEpisodePosted('Jan 10, 2024')),
          findsNWidgets(3),
        );
        expect(find.text(l10n.seriesAddEpisodesAction), findsNothing);
      });

      testWidgets('an episode whose video is gone, and one without a title', (
        tester,
      ) async {
        videos
          ..remove(_episode('two'))
          ..[_episode('three')] = _video('three', title: '');

        await pumpList(tester);

        expect(find.text(l10n.curatedListVideoNotAvailable), findsOneWidget);
        expect(find.text('Episode 2'), findsOneWidget);
        expect(find.text('Episode 3'), findsOneWidget);
      });

      testWidgets('each row as one node that can move, apart from its remove '
          'button', (tester) async {
        answerSave(() async => true);
        final handle = tester.ensureSemantics();
        await pumpList(tester);

        final row = tester.getSemantics(find.text('Video two'));
        expect(
          row.label,
          contains(l10n.videoSeriesEpisodeBadgeSemanticLabel('2')),
        );
        expect(row.getSemanticsData().hasAction(SemanticsAction.tap), isFalse);
        final moves = [
          for (final id in row.getSemanticsData().customSemanticsActionIds!)
            CustomSemanticsAction.getAction(id)!,
        ];
        expect(moves, hasLength(4));
        final remove = tester.getSemantics(removeButton(2));
        expect(remove.id, isNot(row.id));
        expect(
          remove.getSemanticsData().hasAction(SemanticsAction.tap),
          isTrue,
        );
        handle.dispose();
      });

      testWidgets('without overflowing at a large text size', (tester) async {
        await pumpList(tester, textScale: 3, onAdd: () async => null);

        expect(tester.takeException(), isNull);
        expect(find.text('Video one'), findsOneWidget);
      });
    });

    group('dragging', () {
      testWidgets('renumbers the rows as the episode moves, and saves where '
          'it lands', (tester) async {
        answerSave(() async => true);
        final results = await pumpList(tester);

        final gesture = await tester.startGesture(
          tester.getCenter(handle(3)),
        );
        await tester.pump();
        for (var i = 0; i < 8; i++) {
          await gesture.moveBy(const Offset(0, -20));
          await tester.pump(const Duration(milliseconds: 50));
        }
        await tester.pump(const Duration(milliseconds: 400));

        expect(numberOf(tester, 'Video three'), '1');
        expect(numberOf(tester, 'Video one'), '2');
        expect(numberOf(tester, 'Video two'), '3');

        await gesture.up();
        await tester.pumpAndSettle();

        expect(titles(tester), ['Video three', 'Video one', 'Video two']);
        expect(numberOf(tester, 'Video three'), '1');
        expect(numberOf(tester, 'Video two'), '3');

        await tester.tap(saveButton());
        await tester.pumpAndSettle();

        verify(
          () => service.arrangeSeries(
            _seriesId,
            before: ['one', 'two', 'three'].map(_episode).toList(),
            after: ['three', 'one', 'two'].map(_episode).toList(),
            removedAliases: any(named: 'removedAliases'),
          ),
        ).called(1);
        expect(results, [true]);
      });

      testWidgets('back to where it was changes nothing', (tester) async {
        final results = await pumpList(tester);

        final gesture = await tester.startGesture(
          tester.getCenter(handle(1)),
        );
        await tester.pump();
        for (final dy in [40.0, 60.0, -60.0, -40.0]) {
          await gesture.moveBy(Offset(0, dy));
          await tester.pump(const Duration(milliseconds: 300));
        }
        await gesture.up();
        await tester.pumpAndSettle();

        expect(numberOf(tester, 'Video one'), '1');
        expect(numberOf(tester, 'Video two'), '2');
        await tester.tap(closeButton());
        await tester.pumpAndSettle();
        expect(results, [null]);
      });
    });

    group('removing', () {
      testWidgets('takes the row out and renumbers the rest', (tester) async {
        await pumpList(tester);

        await remove(tester, 1);

        expect(titles(tester), ['Video two', 'Video three']);
        expect(numberOf(tester, 'Video two'), '1');
      });

      testWidgets('asks first, and cancelling keeps the episode', (
        tester,
      ) async {
        final results = await pumpList(tester);

        await tester.tap(removeButton(2));
        await tester.pumpAndSettle();

        expect(
          find.text(l10n.seriesRemoveEpisodeConfirmTitle('2')),
          findsOneWidget,
        );
        expect(find.text(l10n.seriesRemoveEpisodeConfirmBody), findsOneWidget);

        await tester.tap(find.text(l10n.commonCancel));
        await tester.pumpAndSettle();

        expect(titles(tester), ['Video one', 'Video two', 'Video three']);
        // Nothing changed, so closing asks nothing either.
        await tester.tap(closeButton());
        await tester.pumpAndSettle();
        expect(results, [null]);
      });

      testWidgets('every episode says none is left', (tester) async {
        items = [_episode('one')];
        await pumpList(tester);

        await remove(tester, 1);

        expect(find.text(l10n.seriesManageEpisodesEmpty), findsOneWidget);
      });
    });

    group('adding', () {
      testWidgets('shows the added episode last, over unsaved changes', (
        tester,
      ) async {
        await pumpList(
          tester,
          onAdd: () async {
            items = [...items, _episode('four')];
            return 1;
          },
        );
        await remove(tester, 1);

        await tester.tap(find.text(l10n.seriesAddEpisodesAction));
        await tester.pumpAndSettle();

        expect(titles(tester), ['Video two', 'Video three', 'Video four']);
        expect(find.text(l10n.seriesAddEpisodesSuccess(1)), findsOneWidget);
      });
    });

    group('saving', () {
      testWidgets('that fails keeps the arrangement and says so', (
        tester,
      ) async {
        answerSave(() async => false);
        final results = await pumpList(tester);
        await remove(tester, 1);

        await tester.tap(saveButton());
        await tester.pumpAndSettle();

        expect(find.text(l10n.seriesManageEpisodesFailure), findsOneWidget);
        expect(titles(tester), ['Video two', 'Video three']);
        expect(results, isEmpty);
      });

      testWidgets('cannot be left midway', (tester) async {
        final answer = Completer<bool>();
        answerSave(() => answer.future);
        final results = await pumpList(tester);
        await remove(tester, 1);

        await tester.tap(saveButton());
        await tester.pump();
        expect(find.byType(DivineCircularProgressIndicator), findsOneWidget);
        await tester.binding.handlePopRoute();
        await tester.pump();
        expect(results, isEmpty);

        answer.complete(true);
        await tester.pumpAndSettle();
        expect(results, [true]);
      });

      testWidgets('nothing just leaves', (tester) async {
        final results = await pumpList(tester);

        await tester.tap(saveButton());
        await tester.pumpAndSettle();

        expect(results, [null]);
      });
    });

    group('leaving with changes', () {
      Future<List<Object?>> removeAndGoBack(WidgetTester tester) async {
        final results = await pumpList(tester);
        await remove(tester, 1);
        await tester.binding.handlePopRoute();
        await tester.pumpAndSettle();
        expect(
          find.text(l10n.profileSetupUnsavedChangesTitle),
          findsOneWidget,
        );
        expect(results, isEmpty);
        return results;
      }

      testWidgets('can discard them', (tester) async {
        final results = await removeAndGoBack(tester);

        await tester.tap(
          find.text(l10n.profileSetupUnsavedChangesDiscardButton),
        );
        await tester.pumpAndSettle();

        expect(results, [null]);
      });

      testWidgets('can save them', (tester) async {
        answerSave(() async => true);
        final results = await removeAndGoBack(tester);

        await tester.tap(
          find.widgetWithText(
            DivineButton,
            l10n.profileSetupUnsavedChangesSaveButton,
          ),
        );
        await tester.pumpAndSettle();

        expect(results, [true]);
      });

      testWidgets('can go on editing', (tester) async {
        final results = await removeAndGoBack(tester);

        await tester.tap(find.text(l10n.profileSetupUnsavedChangesKeepButton));
        await tester.pumpAndSettle();

        expect(titles(tester), ['Video two', 'Video three']);
        expect(results, isEmpty);
      });
    });
  });
}
