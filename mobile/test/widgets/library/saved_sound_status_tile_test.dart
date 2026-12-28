// ABOUTME: Tests the row that says a sound is saved on the sound's own page.
// ABOUTME: Covers its details, editing through the sheet, and a failed write.

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/saved_sounds/saved_sound_media_probe.dart';
import 'package:openvine/blocs/saved_sounds/saved_sounds_bloc.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/models/saved_sound.dart';
import 'package:openvine/services/saved_sounds_service.dart';
import 'package:openvine/widgets/library/saved_sound_status_tile.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _NoProbe implements SavedSoundMediaProbe {
  @override
  Future<SavedSoundMediaResult?> probe(AudioEvent sound) async => null;
}

class _FlakyService extends SavedSoundsService {
  _FlakyService(super._preferences);

  bool failsWrites = false;

  @override
  Future<void> replaceSavedSound(SavedSound sound) async {
    if (failsWrites) throw StateError('write failed');
    await super.replaceSavedSound(sound);
  }
}

void main() {
  group(SavedSoundStatusTile, () {
    final l10n = lookupAppLocalizations(const Locale('en'));
    late _FlakyService service;
    late SavedSoundsBloc bloc;

    Future<void> pumpTile(
      WidgetTester tester, {
      String? label,
      List<String> hashtags = const [],
    }) async {
      SharedPreferences.setMockInitialValues({});
      service = _FlakyService(await SharedPreferences.getInstance());
      await service.saveSavedSound(
        SavedSound(
          audio: AudioEvent(
            id: 'sound-id',
            pubkey: 'creator',
            createdAt: 1,
            title: 'Rain',
          ),
          personalLabel: label,
          personalHashtags: hashtags,
          catalogTags: const [],
          waveformSamples: const [],
        ),
      );
      bloc = SavedSoundsBloc(
        service: service,
        mediaProbe: _NoProbe(),
        syncRepositoryStream: const Stream.empty(),
      )..add(const SavedSoundsLoadRequested());
      addTearDown(() async {
        await tester.pumpWidget(const SizedBox.shrink());
        await bloc.close();
      });
      await tester.pumpWidget(
        BlocProvider.value(
          value: bloc,
          child: MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            theme: VineTheme.theme,
            home: Scaffold(
              body: BlocBuilder<SavedSoundsBloc, SavedSoundsState>(
                builder: (_, state) => Column(
                  children: [
                    for (final sound in state.sounds)
                      SavedSoundStatusTile(sound: sound),
                  ],
                ),
              ),
            ),
          ),
        ),
      );
      await tester.pumpAndSettle();
    }

    Future<void> editLabel(WidgetTester tester, String label) async {
      await tester.tap(find.byType(SavedSoundStatusTile));
      await tester.pumpAndSettle();
      await tester.enterText(
        find.byKey(const Key('saved_sound_label_field')),
        label,
      );
      await tester.tap(find.byKey(const Key('saved_sound_details_save')));
      await tester.pumpAndSettle();
    }

    group('renders', () {
      testWidgets('the label and hashtags of the saved sound', (tester) async {
        await pumpTile(
          tester,
          label: 'Christmas song',
          hashtags: ['xmas', 'loop'],
        );

        expect(find.text(l10n.soundsSavedToLibrary), findsOneWidget);
        expect(find.text('Christmas song · #xmas · #loop'), findsOneWidget);
      });

      testWidgets('the edit action when there are no details', (tester) async {
        await pumpTile(tester);

        expect(find.text(l10n.soundsSavedToLibrary), findsOneWidget);
        expect(find.text(l10n.savedSoundEditAction), findsOneWidget);
      });
    });

    group('interactions', () {
      testWidgets('saves a label from the sheet and shows it', (tester) async {
        await pumpTile(tester);

        await editLabel(tester, 'Christmas song');

        expect(find.byType(TextField), findsNothing);
        expect(find.text('Christmas song'), findsOneWidget);
        expect(
          service.loadSavedSounds().single.personalLabel,
          'Christmas song',
        );
      });

      testWidgets('says an edit was not written, and writes it on tap', (
        tester,
      ) async {
        await pumpTile(tester, label: 'Old');
        service.failsWrites = true;

        await editLabel(tester, 'New');

        expect(find.text(l10n.savedSoundDetailsRetry), findsOneWidget);
        expect(service.loadSavedSounds().single.personalLabel, 'Old');

        service.failsWrites = false;
        await tester.tap(find.byType(SavedSoundStatusTile));
        await tester.pumpAndSettle();

        expect(find.text(l10n.savedSoundDetailsRetry), findsNothing);
        expect(find.text('New'), findsOneWidget);
        expect(service.loadSavedSounds().single.personalLabel, 'New');
      });
    });
  });
}
