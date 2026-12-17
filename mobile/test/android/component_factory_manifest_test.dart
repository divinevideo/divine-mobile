// ABOUTME: Pins the component factory that swaps MainActivity for a native
// ABOUTME: recovery screen when the Flutter engine is missing from an install.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:xml/xml.dart';

const _androidNamespace = 'http://schemas.android.com/apk/res/android';
const _toolsNamespace = 'http://schemas.android.com/tools';
const _factoryName = 'co.openvine.app.DivineComponentFactory';

void main() {
  group('component factory manifest', () {
    late XmlElement application;

    setUp(() {
      final manifest = XmlDocument.parse(
        File('android/app/src/main/AndroidManifest.xml').readAsStringSync(),
      );
      application = manifest.findAllElements('application').single;
    });

    test('names the factory that catches a missing engine', () {
      expect(
        application.getAttribute(
          'appComponentFactory',
          namespace: _androidNamespace,
        ),
        _factoryName,
      );
    });

    test('names a factory class that exists', () {
      // No CI job compiles the Android app, and a missing factory class
      // crashes every launch before any screen is drawn.
      final path = _factoryName.replaceAll('.', '/');
      final className = _factoryName.split('.').last;
      final source = File('android/app/src/main/kotlin/$path.kt');
      expect(source.readAsStringSync(), contains('class $className '));
    });

    test('replaces the AndroidX factory instead of conflicting with it', () {
      final replaced = application
          .getAttribute('replace', namespace: _toolsNamespace)
          ?.split(',')
          .map((name) => name.trim());
      expect(replaced, contains('android:appComponentFactory'));
    });
  });
}
