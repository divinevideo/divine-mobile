// ABOUTME: Verifies local Classics onboarding progress and account isolation.

import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/services/classics_warmup.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:shared_preferences_platform_interface/shared_preferences_platform_interface.dart';

class _RefuseFirstWrite extends InMemorySharedPreferencesStore {
  _RefuseFirstWrite(String key, List<String> values)
    : super.withData({'flutter.$key': values});

  bool _refused = false;

  @override
  Future<bool> setValue(String valueType, String key, Object value) {
    if (!_refused) {
      _refused = true;
      return Future<bool>.value(false);
    }
    return super.setValue(valueType, key, value);
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  final viewer = 'a' * 64;
  final otherViewer = 'b' * 64;
  late SharedPreferences prefs;

  setUp(() async {
    SharedPreferences.setMockInitialValues({});
    prefs = await SharedPreferences.getInstance();
  });

  group('enroll', () {
    test('only a newly enrolled account starts in Classics', () async {
      await ClassicsWarmup.enroll(prefs, viewer);
      expect(ClassicsWarmup.startsInClassics(prefs, viewer), isTrue);
      expect(ClassicsWarmup.startsInClassics(prefs, otherViewer), isFalse);
      expect(ClassicsWarmup.startsInClassics(prefs, null), isFalse);
    });
  });

  group('recordView', () {
    test('keeps the previous progress when completion is refused', () async {
      final key = ClassicsWarmup.storageKey(viewer);
      final views = List.generate(99, (id) => id.toRadixString(16));
      final original = SharedPreferencesStorePlatform.instance;
      final backend = _RefuseFirstWrite(key, views);
      SharedPreferences.setMockInitialValues({});
      SharedPreferencesStorePlatform.instance = backend;
      addTearDown(() {
        SharedPreferences.setMockInitialValues({});
        SharedPreferencesStorePlatform.instance = original;
      });
      final prefs = await SharedPreferences.getInstance();
      final warmup = ClassicsWarmup(prefs, viewer);
      expect(prefs.getStringList(key), views);

      await warmup.recordView('new-video');
      expect(ClassicsWarmup.startsInClassics(prefs, viewer), isTrue);
      expect(prefs.getStringList(key), views);

      await warmup.recordView('new-video');
      await prefs.reload();
      expect(ClassicsWarmup.startsInClassics(prefs, viewer), isFalse);
    });

    test('graduates after 100 distinct views and releases the IDs', () async {
      await ClassicsWarmup.enroll(prefs, viewer);
      final warmup = ClassicsWarmup(prefs, viewer);
      final otherWarmup = ClassicsWarmup(prefs, otherViewer);
      for (var i = 0; i < 99; i++) {
        final videoId = i.toRadixString(16).padLeft(64, '0');
        await warmup.recordView(videoId);
        await warmup.recordView(videoId);
        await otherWarmup.recordView(videoId);
      }

      await prefs.reload();
      expect(ClassicsWarmup.startsInClassics(prefs, viewer), isTrue);
      expect(ClassicsWarmup.isEnrolled(prefs, otherViewer), isFalse);

      await warmup.recordView('f' * 64);
      await prefs.reload();
      expect(ClassicsWarmup.isEnrolled(prefs, viewer), isTrue);
      expect(ClassicsWarmup.startsInClassics(prefs, viewer), isFalse);
      expect(
        prefs.getStringList(ClassicsWarmup.storageKey(viewer)),
        hasLength(1),
      );

      await ClassicsWarmup.enroll(prefs, viewer);
      await warmup.recordView('c' * 64);
      expect(ClassicsWarmup.startsInClassics(prefs, viewer), isFalse);
    });

    test('keeps recording after one view fails with an error', () async {
      final key = ClassicsWarmup.storageKey(viewer);
      SharedPreferences.setMockInitialValues({key: 'not a list'});
      final prefs = await SharedPreferences.getInstance();
      final warmup = ClassicsWarmup(prefs, viewer);

      await expectLater(warmup.recordView('first'), throwsA(isA<TypeError>()));

      await prefs.setStringList(key, []);
      await warmup.recordView('second');
      expect(prefs.getStringList(key), ['second']);
    });
  });

  group('close', () {
    test('completes after a view failed with an error', () async {
      final key = ClassicsWarmup.storageKey(viewer);
      SharedPreferences.setMockInitialValues({key: 'not a list'});
      final prefs = await SharedPreferences.getInstance();
      final warmup = ClassicsWarmup(prefs, viewer);

      final failed = expectLater(
        warmup.recordView('first'),
        throwsA(isA<TypeError>()),
      );

      await expectLater(warmup.close(), completes);
      await failed;
    });
  });
}
