import 'dart:async';
import 'dart:io';

import 'package:bloc/bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart'
    show AudioEvent, VineSound, soundCreditLine, soundCreditPrefix;
import 'package:nostr_sdk/nostr_sdk.dart' show Nip19;
import 'package:openvine/exceptions/video_exceptions.dart';
import 'package:openvine/features/year_in_review/year_in_review_cubit.dart';
import 'package:openvine/features/year_in_review/year_in_review_publish.dart';
import 'package:openvine/features/year_in_review/year_in_review_renderer.dart';
import 'package:openvine/features/year_in_review/year_in_review_repository.dart';
import 'package:unified_logger/unified_logger.dart';

import '../../helpers/year_in_review_takedowns.dart';

class _Repository extends Mock implements YearInReviewRepository {}

class _ErrorObserver extends BlocObserver {
  final errors = <Object>[];

  @override
  void onError(BlocBase<dynamic> bloc, Object error, StackTrace stackTrace) {
    errors.add(error);
    super.onError(bloc, error, stackTrace);
  }
}

const _owner =
    'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
const _request = YearInReviewRenderRequest(
  title: '2026 in Loops',
  endTitle: 'Make yours',
  creatorName: 'Jamie Rivers',
  creatorIdentifier: '@jamierivers',
  stats: [YearInReviewRenderStat(value: '24', label: 'Videos I posted')],
  clips: [],
);

Future<Map<String, VineSound>> _noManifest() =>
    throw StateError('unexpected manifest read');

final _yay = VineSound.fromJson(const {
  'id': 'freesound_yay',
  'title': 'YAY!',
  'assetPath': 'assets/sounds/yay.mp3',
  'durationMs': 4762,
  'artist': 'IFartInUrGeneralDirection',
  'license': 'CC BY 4.0',
  'licenseUrl': 'https://creativecommons.org/licenses/by/4.0/',
  'sourceUrl':
      'https://freesound.org/people/IFartInUrGeneralDirection/sounds/61691/',
});

void main() {
  group(YearInReviewCubit, () {
    test(
      'keeps the preview private until explicit publish and cleans it up',
      () async {
        final folder = await Directory.systemTemp.createTemp();
        addTearDown(() => folder.delete(recursive: true));
        final file = await File('${folder.path}/recap.mp4')
            .writeAsBytes([0, 1, 2]);
        final recap = _recap();
        final repository = _Repository();
        when(() => repository.load(owner: _owner, year: 2026))
            .thenAnswer((_) async => recap);
        var posts = 0;
        final cubit = YearInReviewCubit(
          soundTakedowns: noSoundTakedowns(),
          owner: _owner,
          repository: repository,
          render: (_) async => YearInReviewRender(file: file),
          cancelRender: () async {},
          loadManifestSounds: _noManifest,
          publish: (output, title, caption, stats, _) async {
            expect(output, file);
            expect(stats, recap);
            posts++;
            return Uri.parse('https://divine.video/video/recap');
          },
        );
        await cubit.load();
        await cubit.render(_request);
        expect(cubit.state.file, file);
        expect(posts, 0);
        await cubit.publish(title: '2026 in Loops', caption: '');
        await cubit.publish(title: '2026 in Loops', caption: '');
        expect(posts, 1);
        expect(
          cubit.state.published,
          Uri.parse('https://divine.video/video/recap'),
        );
        await cubit.close();
        expect(file.existsSync(), isFalse);
      },
    );

    test(
      'credits only the sounds of clips the finished recap contains',
      () async {
        final folder = await Directory.systemTemp.createTemp();
        addTearDown(() => folder.delete(recursive: true));
        final file = await File('${folder.path}/recap.mp4').writeAsBytes([0]);
        const kept = '${soundCreditPrefix}Kept – Kept Creator, CC0';
        const dropped = '${soundCreditPrefix}Dropped – Dropped Creator, CC0';
        final reference = 'nostr:${Nip19.encodeNoteId('e' * 64)}';
        final repository = _Repository();
        when(
          () => repository.load(owner: _owner, year: 2026),
        ).thenAnswer((_) async => _recap());
        final captions = <String>[];
        final cubit = YearInReviewCubit(
          soundTakedowns: noSoundTakedowns(),
          owner: _owner,
          repository: repository,
          // The requested clip carrying `dropped` failed to download, so the
          // renderer reports only the retained clip's credits.
          render: (_) async => YearInReviewRender(
            file: file,
            soundCredits: [kept, reference],
          ),
          cancelRender: () async {},
          loadManifestSounds: _noManifest,
          publish: (_, _, caption, _, _) async {
            captions.add(caption);
            return Uri.parse('https://divine.video/video/recap');
          },
        );
        addTearDown(cubit.close);
        await cubit.load();
        await cubit.render(
          YearInReviewRenderRequest(
            title: _request.title,
            endTitle: _request.endTitle,
            creatorName: _request.creatorName,
            creatorIdentifier: _request.creatorIdentifier,
            stats: _request.stats,
            clips: [
              YearInReviewRenderClip(
                audioSources: {recapAudioSource},
                url: Uri.parse('https://media.divine.video/kept.mp4'),
                title: '#1',
                includeAudio: true,
                soundCredits: [kept, reference],
              ),
              YearInReviewRenderClip(
                audioSources: {recapAudioSource},
                url: Uri.parse('https://media.divine.video/dropped.mp4'),
                title: '#2',
                includeAudio: true,
                soundCredits: [dropped],
              ),
            ],
          ),
        );
        expect(cubit.state.soundCredits, [kept, reference]);

        await cubit.publish(title: '2026 in Loops', caption: 'My year');

        expect(captions, ['My year\n\n$reference\n\n$kept']);
        expect(captions.single, isNot(contains(dropped)));
      },
    );

    test(
      'keeps the sound credits for a retry after a failed publish',
      () async {
        final folder = await Directory.systemTemp.createTemp();
        addTearDown(() => folder.delete(recursive: true));
        final file = await File('${folder.path}/recap.mp4').writeAsBytes([0]);
        const credit = '${soundCreditPrefix}Kept – Kept Creator, CC0';
        final repository = _Repository();
        when(
          () => repository.load(owner: _owner, year: 2026),
        ).thenAnswer((_) async => _recap());
        final captions = <String>[];
        final cubit = YearInReviewCubit(
          soundTakedowns: noSoundTakedowns(),
          owner: _owner,
          repository: repository,
          render: (_) async =>
              YearInReviewRender(file: file, soundCredits: const [credit]),
          cancelRender: () async {},
          loadManifestSounds: _noManifest,
          publish: (_, _, caption, _, _) async {
            captions.add(caption);
            if (captions.length == 1) throw Exception('relay rejected');
            return Uri.parse('https://divine.video/video/recap');
          },
        );
        addTearDown(cubit.close);
        await cubit.load();
        await cubit.render(_request);
        await cubit.publish(title: '2026 in Loops', caption: 'My year');
        expect(cubit.state.failure, YearInReviewFailure.publish);

        await cubit.publish(title: '2026 in Loops', caption: 'My year');

        expect(captions, ['My year\n\n$credit', 'My year\n\n$credit']);
        expect(cubit.state.published, isNotNull);
      },
    );

    test('passes only sanitized identity errors to the observer', () async {
      final previousObserver = Bloc.observer;
      final observer = _ErrorObserver();
      Bloc.observer = observer;
      addTearDown(() => Bloc.observer = previousObserver);
      final folder = await Directory.systemTemp.createTemp();
      addTearDown(() => folder.delete(recursive: true));
      final file = await File('${folder.path}/recap.mp4').writeAsBytes([0]);
      final repository = _Repository();
      when(() => repository.load(owner: _owner, year: 2026))
          .thenAnswer((_) async => _recap());
      Object failure = StateError('private test media detail');
      final cubit = YearInReviewCubit(
        soundTakedowns: noSoundTakedowns(),
        owner: _owner,
        repository: repository,
        render: (_) async => YearInReviewRender(file: file),
        cancelRender: () async {},
        loadManifestSounds: _noManifest,
        publish: (_, _, _, _, _) async => throw failure,
      );
      addTearDown(cubit.close);

      await cubit.load();
      await cubit.render(_request);
      await cubit.publish(title: '2026 in Loops', caption: '');
      expect(cubit.state.failure, YearInReviewFailure.publish);
      expect(observer.errors, isEmpty);

      const identityFailure = VideoPublishIdentityException.inactiveOwner();
      failure = identityFailure;
      await cubit.publish(title: '2026 in Loops', caption: '');
      expect(cubit.state.failure, YearInReviewFailure.publish);
      expect(observer.errors, [identityFailure]);
    });

    test('discards a render finishing after the account page closes', () async {
      final directory = await Directory.systemTemp.createTemp();
      addTearDown(() => directory.delete(recursive: true));
      final pending = Completer<YearInReviewRender>();
      final repository = _Repository();
      when(() => repository.load(owner: _owner, year: 2026))
          .thenAnswer((_) async => _recap());
      var cancelled = false;
      final cubit = YearInReviewCubit(
        soundTakedowns: noSoundTakedowns(),
        owner: _owner,
        repository: repository,
        render: (_) => pending.future,
        cancelRender: () async => cancelled = true,
        loadManifestSounds: _noManifest,
        publish: (_, _, _, _, _) async =>
            throw StateError('unexpected publication'),
      );
      await cubit.load();
      final rendering = cubit.render(_request);
      await cubit.close();
      final file = await File('${directory.path}/recap.mp4').writeAsBytes([0]);
      pending.complete(YearInReviewRender(file: file));
      await rendering;
      expect(cancelled, isTrue);
      expect(file.existsSync(), isFalse);
    });

    group('load', () {
      test('recovers on the next load after a failed one', () async {
        final recap = _recap();
        final repository = _Repository();
        var attempts = 0;
        when(() => repository.load(owner: _owner, year: 2026)).thenAnswer((
          _,
        ) async {
          attempts++;
          if (attempts == 1) throw const YearInReviewLoadException(503);
          return recap;
        });
        final cubit = YearInReviewCubit(
          soundTakedowns: noSoundTakedowns(),
          owner: _owner,
          repository: repository,
          render: (_) async => throw StateError('unexpected render'),
          cancelRender: () async {},
          loadManifestSounds: _noManifest,
          publish: (_, _, _, _, _) async =>
              throw StateError('unexpected publication'),
        );
        addTearDown(cubit.close);

        await cubit.load();
        expect(cubit.state.failure, YearInReviewFailure.load);
        expect(cubit.state.recap, isNull);

        await cubit.load();

        expect(attempts, 2);
        expect(cubit.state.recap, same(recap));
        expect(cubit.state.failure, isNull);
      });
    });

    group('render', () {
      test('keeps the recap when the export fails', () async {
        final recap = _recap();
        final repository = _Repository();
        when(
          () => repository.load(owner: _owner, year: 2026),
        ).thenAnswer((_) async => recap);
        final cubit = YearInReviewCubit(
          soundTakedowns: noSoundTakedowns(),
          owner: _owner,
          repository: repository,
          render: (_) async => throw const YearInReviewRenderException(
            YearInReviewRenderFailure.source,
          ),
          cancelRender: () async {},
          loadManifestSounds: _noManifest,
          publish: (_, _, _, _, _) async =>
              throw StateError('unexpected publication'),
        );
        addTearDown(cubit.close);
        await cubit.load();

        await cubit.render(_request);

        expect(cubit.state.recap, same(recap));
        expect(cubit.state.failure, YearInReviewFailure.render);
        expect(cubit.state.file, isNull);
        expect(cubit.state.isBusy, isFalse);
      });

      group('bundled sound credits', () {
        YearInReviewRenderClip clip(
          String url, {
          bool includeAudio = true,
          String? bundledSoundId,
          List<String> soundCredits = const [],
        }) => YearInReviewRenderClip(
          audioSources: {recapAudioSource},
          url: Uri.parse(url),
          title: url,
          includeAudio: includeAudio,
          bundledSoundId: bundledSoundId,
          soundCredits: soundCredits,
        );

        Future<YearInReviewCubit> loaded({
          required Future<Map<String, VineSound>> Function() manifest,
          required List<YearInReviewRenderRequest> renders,
        }) async {
          final repository = _Repository();
          when(
            () => repository.load(owner: _owner, year: 2026),
          ).thenAnswer((_) async => _recap());
          final cubit = YearInReviewCubit(
            soundTakedowns: noSoundTakedowns(),
            owner: _owner,
            repository: repository,
            render: (request) async {
              renders.add(request);
              return YearInReviewRender(
                file: File('${Directory.systemTemp.path}/never_created.mp4'),
              );
            },
            cancelRender: () async {},
            loadManifestSounds: manifest,
            publish: (_, _, _, _, _) async =>
                throw StateError('unexpected publication'),
          );
          addTearDown(cubit.close);
          await cubit.load();
          return cubit;
        }

        test('adds the manifest credit to audible clips only', () async {
          final renders = <YearInReviewRenderRequest>[];
          final cubit = await loaded(
            manifest: () async => {_yay.id: _yay},
            renders: renders,
          );
          final yayLine = soundCreditLine(AudioEvent.fromBundledSound(_yay))!;

          await cubit.render(
            _request.withClips([
              clip('https://a', bundledSoundId: _yay.id),
              clip(
                'https://b',
                bundledSoundId: _yay.id,
                soundCredits: [yayLine],
              ),
              clip('https://c', bundledSoundId: _yay.id, includeAudio: false),
              clip('https://d', bundledSoundId: 'not_in_manifest'),
            ]),
          );

          expect(
            [for (final clip in renders.single.clips) clip.soundCredits],
            [
              [yayLine],
              [yayLine],
              isEmpty,
              isEmpty,
            ],
          );
          expect(renders.single.title, _request.title);
        });

        test('fails the render when the manifest cannot be read', () async {
          final renders = <YearInReviewRenderRequest>[];
          final cubit = await loaded(
            manifest: () async => throw const FormatException('broken'),
            renders: renders,
          );

          await cubit.render(
            _request.withClips([clip('https://a', bundledSoundId: _yay.id)]),
          );

          expect(renders, isEmpty);
          expect(cubit.state.failure, YearInReviewFailure.render);
          expect(cubit.state.isBusy, isFalse);
        });

        test('is busy before reading the manifest', () async {
          final manifest = Completer<Map<String, VineSound>>();
          final renders = <YearInReviewRenderRequest>[];
          final cubit = await loaded(
            manifest: () => manifest.future,
            renders: renders,
          );

          final first = cubit.render(
            _request.withClips([clip('https://a', bundledSoundId: _yay.id)]),
          );
          expect(cubit.state.operation, YearInReviewOperation.rendering);
          await cubit.render(_request);
          manifest.complete({_yay.id: _yay});
          await first;

          expect(renders, hasLength(1));
        });

        test('does not start the render when closed while loading', () async {
          final manifest = Completer<Map<String, VineSound>>();
          final renders = <YearInReviewRenderRequest>[];
          final cubit = await loaded(
            manifest: () => manifest.future,
            renders: renders,
          );

          final pending = cubit.render(
            _request.withClips([clip('https://a', bundledSoundId: _yay.id)]),
          );
          final closing = cubit.close();
          manifest.complete({_yay.id: _yay});
          await pending;
          await closing;

          expect(renders, isEmpty);
        });

        test('does not read the manifest without a bundled sound', () async {
          final renders = <YearInReviewRenderRequest>[];
          final cubit = await loaded(manifest: _noManifest, renders: renders);

          await cubit.render(
            _request.withClips([
              clip('https://a'),
              clip('https://b', bundledSoundId: _yay.id, includeAudio: false),
            ]),
          );

          expect(cubit.state.failure, isNull);
          expect(renders, hasLength(1));
        });
      });
    });

    group('close', () {
      test('keeps the recap file until a running publish settles', () async {
        final folder = await Directory.systemTemp.createTemp();
        addTearDown(() => folder.delete(recursive: true));
        final file = await File('${folder.path}/recap.mp4').writeAsBytes([0]);
        final repository = _Repository();
        when(
          () => repository.load(owner: _owner, year: 2026),
        ).thenAnswer((_) async => _recap());
        final pending = Completer<Uri>();
        final cubit = YearInReviewCubit(
          soundTakedowns: noSoundTakedowns(),
          owner: _owner,
          repository: repository,
          render: (_) async => YearInReviewRender(file: file),
          cancelRender: () async {},
          loadManifestSounds: _noManifest,
          publish: (_, _, _, _, _) => pending.future,
        );
        await cubit.load();
        await cubit.render(_request);
        final publishing = cubit.publish(title: '2026 in Loops', caption: '');

        await cubit.close();
        expect(file.existsSync(), isTrue);

        pending.complete(Uri.parse('https://divine.video/video/recap'));
        await publishing;
        expect(file.existsSync(), isFalse);
      });
    });

    group('failure logging', () {
      late LogCaptureService logs;

      setUp(() async {
        logs = LogCaptureService();
        await logs.clearAllLogs();
      });

      tearDown(() async => logs.clearAllLogs());

      Iterable<LogEntry> cubitWarnings() => logs.getRecentLogs().where(
        (entry) =>
            entry.name == 'YearInReviewCubit' &&
            entry.level == LogLevel.warning,
      );

      test(
        'logs a publish failure that settles after the page closes',
        () async {
          final folder = await Directory.systemTemp.createTemp();
          addTearDown(() => folder.delete(recursive: true));
          final file = await File('${folder.path}/recap.mp4').writeAsBytes([0]);
          final repository = _Repository();
          when(() => repository.load(owner: _owner, year: 2026))
              .thenAnswer((_) async => _recap());
          final pending = Completer<Uri>();
          final cubit = YearInReviewCubit(
            soundTakedowns: noSoundTakedowns(),
            owner: _owner,
            repository: repository,
            render: (_) async => YearInReviewRender(file: file),
            cancelRender: () async {},
            loadManifestSounds: _noManifest,
            publish: (_, _, _, _, _) => pending.future,
          );
          await cubit.load();
          await cubit.render(_request);
          final publishing = cubit.publish(title: '2026 in Loops', caption: '');
          await cubit.close();
          pending.completeError(
            const YearInReviewPublishException(
              YearInReviewPublishFailure.uploadNotReady,
            ),
          );
          await publishing;

          final warning = cubitWarnings().single;
          expect(warning.message, contains('publish failed'));
          expect('${warning.error}', contains('uploadNotReady'));
          expect(file.existsSync(), isFalse);
        },
      );

      test('logs the status of a failed recap load', () async {
        final repository = _Repository();
        when(
          () => repository.load(owner: _owner, year: 2026),
        ).thenThrow(const YearInReviewLoadException(503));
        final cubit = YearInReviewCubit(
          soundTakedowns: noSoundTakedowns(),
          owner: _owner,
          repository: repository,
          render: (_) async => throw StateError('unexpected render'),
          cancelRender: () async {},
          loadManifestSounds: _noManifest,
          publish: (_, _, _, _, _) async =>
              throw StateError('unexpected publication'),
        );
        addTearDown(cubit.close);

        await cubit.load();

        expect(cubit.state.failure, YearInReviewFailure.load);
        final warning = cubitWarnings().single;
        expect(warning.message, contains(_owner));
        expect('${warning.error}', contains('503'));
      });

      test(
        'keeps the message of an unrecognized error out of the log',
        () async {
          final repository = _Repository();
          when(
            () => repository.load(owner: _owner, year: 2026),
          ).thenThrow(StateError('/private/path/recap.mp4'));
          final cubit = YearInReviewCubit(
            soundTakedowns: noSoundTakedowns(),
            owner: _owner,
            repository: repository,
            render: (_) async => throw StateError('unexpected render'),
            cancelRender: () async {},
            loadManifestSounds: _noManifest,
            publish: (_, _, _, _, _) async =>
                throw StateError('unexpected publication'),
          );
          addTearDown(cubit.close);

          await cubit.load();

          final warning = cubitWarnings().single;
          expect('${warning.error}', 'StateError');
          expect(warning.message, isNot(contains('/private/path')));
        },
      );
    });
  });
}

YearInReviewRecap _recap() => YearInReviewRecap(
  lastDay: DateTime.utc(2026, 12, 6),
  posts: 24,
  uniqueViewers: 123,
  comments: 14,
  likes: 124,
  videos: const [],
);
