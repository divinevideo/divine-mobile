// ABOUTME: Tests the detector behind check_repository_dependencies.sh (#12167).
// ABOUTME: Covers package edges, app repositories, and what stays allowed.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

// Scripts live outside lib/ and cannot be imported through package:openvine.
// ignore: avoid_relative_lib_imports
import '../../scripts/lib/repository_dependency_detector.dart';

void main() {
  late Directory mobile;

  void write(String path, String contents) => File('${mobile.path}/$path')
    ..createSync(recursive: true)
    ..writeAsStringSync(contents);

  void writePackage(
    String name, {
    List<String> dependencies = const [],
    List<String> devDependencies = const [],
  }) => write(
    'packages/$name/pubspec.yaml',
    [
      'name: $name',
      if (dependencies.isNotEmpty) 'dependencies:',
      for (final dependency in dependencies) '  $dependency:',
      if (devDependencies.isNotEmpty) 'dev_dependencies:',
      for (final dependency in devDependencies) '  $dependency:',
    ].join('\n'),
  );

  List<String> keys() => [
    for (final edge in findRepositoryDependencies(mobile)) edge.key,
  ];

  setUp(() {
    mobile = Directory.systemTemp.createTempSync('repository_dependency_');
    Directory('${mobile.path}/lib').createSync();
    Directory('${mobile.path}/packages').createSync();
  });

  tearDown(() => mobile.deleteSync(recursive: true));

  group('package edges', () {
    test('reports a repository package that depends on another', () {
      writePackage('likes_repository');
      writePackage('reposts_repository', dependencies: ['likes_repository']);

      expect(keys(), equals(['reposts_repository:likes_repository']));
    });

    test('reports an import that the pubspec does not declare', () {
      writePackage('likes_repository');
      writePackage('reposts_repository');
      write(
        'packages/reposts_repository/lib/src/edge.dart',
        "import 'package:likes_repository/likes_repository.dart';\n",
      );

      expect(keys(), equals(['reposts_repository:likes_repository']));
    });

    test('reports conditional imports and exports on every platform', () {
      writePackage('reposts_repository');
      write('packages/reposts_repository/lib/src/edge.dart', '''
import 'stub.dart'
    if (dart.library.io) 'package:likes_repository/likes_repository.dart'
    if (dart.library.js_interop) 'package:profile_repository/profile_repository.dart';
export 'stub.dart'
    if (dart.library.js_interop) 'package:comments_repository/comments_repository.dart';
''');

      expect(
        keys(),
        equals([
          'reposts_repository:comments_repository',
          'reposts_repository:likes_repository',
          'reposts_repository:profile_repository',
        ]),
      );
    });

    test('reports a re-export and counts one pair once', () {
      writePackage('likes_repository');
      writePackage('reposts_repository', dependencies: ['likes_repository']);
      write(
        'packages/reposts_repository/lib/reposts_repository.dart',
        "export 'package:likes_repository/likes_repository.dart';\n",
      );

      expect(keys(), equals(['reposts_repository:likes_repository']));
    });

    test('allows clients, other packages, and dev dependencies', () {
      writePackage('likes_repository');
      writePackage('nostr_client');
      writePackage('analytics', dependencies: ['likes_repository']);
      writePackage(
        'reposts_repository',
        dependencies: ['nostr_client'],
        devDependencies: ['likes_repository'],
      );
      write(
        'packages/reposts_repository/lib/reposts_repository.dart',
        "// import 'package:likes_repository/likes_repository.dart';\n"
            "import 'package:reposts_repository/src/own.dart';\n",
      );

      expect(keys(), isEmpty);
    });

    test('fails on a pubspec it cannot read', () {
      write('packages/likes_repository/pubspec.yaml', '# empty\n');

      expect(keys, throwsFormatException);
    });
  });

  group('app repositories', () {
    test('reports a field, a parameter, and a type argument once per type', () {
      write('lib/repositories/week_repository.dart', '''
class WeekRepository {
  WeekRepository({required ConsentRepository? consent, required this.videos});
  final VideosRepository Function() videos;
  final rooms = <String, RoomRepository>{};
  final Map<String, RoomRepository> others = {};
}
''');

      expect(
        keys(),
        equals([
          'lib/repositories/week_repository.dart:ConsentRepository',
          'lib/repositories/week_repository.dart:RoomRepository',
          'lib/repositories/week_repository.dart:VideosRepository',
        ]),
      );
    });

    test('reports a repository built inside another', () {
      write('lib/repositories/week_repository.dart', '''
class WeekRepository {
  void load() {
    LikesRepository().load();
  }
}
''');

      expect(
        keys(),
        equals(['lib/repositories/week_repository.dart:LikesRepository']),
      );
    });

    test('reports a primary constructor and a prefixed construction', () {
      write('lib/repositories/week_repository.dart', '''
class WeekRepository(final VideosRepository videos) {
  final _likes = likes.LikesRepository();
}
''');

      expect(
        keys(),
        equals([
          'lib/repositories/week_repository.dart:LikesRepository',
          'lib/repositories/week_repository.dart:VideosRepository',
        ]),
      );
    });

    test('reports the interface a repository package gives its repository', () {
      writePackage('profile_repository');
      write('packages/profile_repository/lib/src/profile_reader.dart', '''
abstract interface class ProfileReader {}
''');
      write('packages/profile_repository/lib/src/profile_repository.dart', '''
class ProfileRepository implements ProfileReader {}
''');
      write('lib/repositories/consent_repository.dart', '''
class ConsentRepository {
  ConsentRepository(this._profiles);
  final ProfileReader _profiles;
}
''');

      expect(
        keys(),
        equals(['lib/repositories/consent_repository.dart:ProfileReader']),
      );
    });

    test('allows an interface that lives outside the repository', () {
      write('lib/repositories/visit_history.dart', '''
abstract interface class VisitHistory {}
''');
      write('lib/repositories/visits_repository.dart', '''
class VisitsRepository implements VisitHistory {}
''');
      write('lib/repositories/new_videos_repository.dart', '''
class NewVideosRepository {
  NewVideosRepository(this._history);
  final VisitHistory _history;
}
''');

      expect(keys(), isEmpty);
    });

    test('allows shared types, constants, and injected functions', () {
      write('lib/repositories/week_repository.dart', '''
import 'package:profile_repository/profile_repository.dart';

/// Reads what [ProfileRepository] holds.
class WeekRepository {
  WeekRepository(this._lookup);
  final Future<UsernameLookup> Function(String pubkey) _lookup;
  final limit = ProfileRepository.maxBatch;
  final note = 'ProfileRepository';
}
''');

      expect(keys(), isEmpty);
    });

    test('allows a repository to wrap one with the same interface', () {
      write('packages/feed_repository/lib/feed_repository.dart', '''
abstract interface class FeedRepository {}
class StaticFeedRepository implements FeedRepository {}
''');
      writePackage('feed_repository');
      write('lib/repositories/ranked_feed_repository.dart', '''
class RankedFeedRepository implements FeedRepository {
  RankedFeedRepository(this._source);
  final FeedRepository _source;
  final _fallback = StaticFeedRepository();
}
''');

      expect(keys(), isEmpty);
    });

    test('allows its own methods and its own implementation', () {
      write('lib/repositories/week_repository.dart', '''
abstract class WeekRepository {
  factory WeekRepository() = WeekRepositoryImpl;
}
class WeekRepositoryImpl implements WeekRepository {
  void load() => openRepository();
  void openRepository() {}
}
''');

      expect(keys(), isEmpty);
    });

    test('ignores other classes, itself, and generated files', () {
      write('lib/blocs/week_cubit.dart', '''
class WeekCubit {
  WeekCubit(this._week);
  final WeekRepository _week;
}
''');
      write('lib/repositories/week_repository.dart', '''
class WeekRepository {
  static WeekRepository? instance;
}
''');
      write('lib/repositories/week_repository.g.dart', '''
class OtherRepository {
  final WeekRepository? week = null;
}
''');

      expect(keys(), isEmpty);
    });
  });

  group('check_repository_dependencies.sh', () {
    const baseline = 'mobile/scripts/baseline/repository_dependencies.txt';
    late Directory repo;
    late File report;

    void git(List<String> arguments) {
      final result = Process.runSync('git', ['-C', repo.path, ...arguments]);
      expect(result.exitCode, 0, reason: '${result.stderr}');
    }

    void writeBaseline(List<String> entries) => File('${repo.path}/$baseline')
      ..createSync(recursive: true)
      ..writeAsStringSync('# fixture\n${entries.join('\n')}\n');

    ProcessResult runGuard({String? dart}) => Process.runSync(
      'bash',
      ['${repo.path}/mobile/scripts/check_repository_dependencies.sh'],
      environment: {
        'REPOSITORY_DEPENDENCIES_BASELINE_BASE_REF': 'HEAD',
        'REPOSITORY_DEPENDENCIES_DART': dart ?? '${mobile.path}/stub_dart',
      },
    );

    setUp(() {
      repo = Directory('${mobile.path}/repo');
      for (final script in const [
        'scripts/check_repository_dependencies.sh',
        'scripts/lib/list_ratchet.sh',
        'scripts/lib/repository_dependency_detector.dart',
      ]) {
        File(script).copySync(
          (File(
            '${repo.path}/mobile/$script',
          )..createSync(recursive: true)).path,
        );
      }
      File('.dart_tool/package_config.json').copySync(
        (File(
          '${repo.path}/mobile/.dart_tool/package_config.json',
        )..createSync(recursive: true)).path,
      );
      report = File('${mobile.path}/report.txt')
        ..writeAsStringSync('a_repository:b_repository\n');
      final stub = File('${mobile.path}/stub_dart')
        ..writeAsStringSync('#!/usr/bin/env bash\ncat "${report.path}"\n');
      expect(Process.runSync('chmod', ['+x', stub.path]).exitCode, 0);

      writeBaseline(['a_repository:b_repository # leaves with #1']);
      git(['init', '-q']);
      git(['add', '-A']);
      git([
        '-c',
        'user.email=repository-test@example.invalid',
        '-c',
        'user.name=Repository Test',
        '-c',
        'commit.gpgsign=false',
        'commit',
        '-q',
        '-m',
        'base',
      ]);
    });

    test('passes when only baselined dependencies remain', () {
      final result = runGuard();

      expect(result.exitCode, 0, reason: '${result.stdout}${result.stderr}');
      expect(result.stdout, contains('OK [repository_dependencies]'));
    });

    test('fails on a new dependency, also once it is baselined', () {
      report.writeAsStringSync(
        'a_repository:b_repository\nc_repository:b_repository\n',
      );

      final added = runGuard();
      expect(added.exitCode, 1);
      expect(added.stdout, contains('NEW entr(y/ies)'));
      expect(added.stdout, contains('c_repository:b_repository'));

      writeBaseline([
        'a_repository:b_repository # leaves with #1',
        'c_repository:b_repository # please',
      ]);
      final baselined = runGuard();
      expect(baselined.exitCode, 1);
      expect(baselined.stdout, contains('baseline GREW'));
    });

    test('fails until a removed dependency leaves the baseline', () {
      report.writeAsStringSync('');
      expect(runGuard().exitCode, 1);

      writeBaseline(const []);
      expect(runGuard().exitCode, 0);
    });

    test('runs the real detector over packages and the app', () {
      File('${repo.path}/mobile/lib/week_repository.dart')
        ..createSync(recursive: true)
        ..writeAsStringSync(
          'class WeekRepository { final LikesRepository? likes = null; }\n',
        );
      File('${repo.path}/mobile/packages/a_repository/pubspec.yaml')
        ..createSync(recursive: true)
        ..writeAsStringSync(
          'name: a_repository\ndependencies:\n  b_repository:\n',
        );

      final result = runGuard(dart: 'dart');

      expect(result.exitCode, 1, reason: '${result.stderr}');
      expect(
        result.stdout,
        allOf(
          contains('\n  lib/week_repository.dart:LikesRepository\n'),
          isNot(contains('\n  a_repository:b_repository\n')),
        ),
      );
    });

    test('fails closed when the detector fails', () {
      File('${mobile.path}/stub_dart').writeAsStringSync('exit 2\n');

      expect(runGuard().exitCode, isNot(0));
    });
  });
}
