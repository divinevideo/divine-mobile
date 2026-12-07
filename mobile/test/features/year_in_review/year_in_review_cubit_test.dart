import 'dart:async';
import 'dart:io';

import 'package:bloc/bloc.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:openvine/exceptions/video_exceptions.dart';
import 'package:openvine/features/year_in_review/year_in_review_cubit.dart';
import 'package:openvine/features/year_in_review/year_in_review_renderer.dart';
import 'package:openvine/features/year_in_review/year_in_review_repository.dart';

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
  stats: [YearInReviewRenderStat(value: '24', label: 'Divines posted')],
  clips: [],
);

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
          owner: _owner,
          repository: repository,
          render: (_) async => file,
          cancelRender: () async {},
          publish: (output, title, caption, stats) async {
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
        owner: _owner,
        repository: repository,
        render: (_) async => file,
        cancelRender: () async {},
        publish: (_, _, _, _) async => throw failure,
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
      final pending = Completer<File>();
      final repository = _Repository();
      when(() => repository.load(owner: _owner, year: 2026))
          .thenAnswer((_) async => _recap());
      var cancelled = false;
      final cubit = YearInReviewCubit(
        owner: _owner,
        repository: repository,
        render: (_) => pending.future,
        cancelRender: () async => cancelled = true,
        publish: (_, _, _, _) async =>
            throw StateError('unexpected publication'),
      );
      await cubit.load();
      final rendering = cubit.render(_request);
      await cubit.close();
      final file = await File('${directory.path}/recap.mp4').writeAsBytes([0]);
      pending.complete(file);
      await rendering;
      expect(cancelled, isTrue);
      expect(file.existsSync(), isFalse);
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
