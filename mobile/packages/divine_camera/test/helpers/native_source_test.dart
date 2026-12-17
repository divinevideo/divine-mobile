// ABOUTME: Tests the source readers the native contract tests rely on: what
// ABOUTME: they say compiles on each platform must not hide any code

import 'package:flutter_test/flutter_test.dart';

import 'native_source.dart';

void main() {
  group('macOnly and iosOnly', () {
    test('split a chain of platforms', () {
      const source = '''
shared
#if os(iOS)
phone
#elseif os(macOS)
mac
#else
other
#endif
''';

      expect(macOnly(source).split('\n'), equals(['shared', 'mac', '', '']));
      expect(iosOnly(source).split('\n'), equals(['shared', 'phone', '', '']));
    });

    test('keep every branch a condition of another kind may leave', () {
      // Whether DEBUG holds is not known here, so the `#else` may compile.
      const source = '''
#if os(iOS)
phone
#elseif DEBUG
debug
#else
release
#endif
''';

      expect(macOnly(source), allOf(contains('debug'), contains('release')));
      expect(macOnly(source), isNot(contains('phone')));
      expect(iosOnly(source).trim(), equals('phone'));
    });

    test('keep both branches of a condition that is no platform', () {
      const source = '''
#if targetEnvironment(simulator)
simulator
#else
device
#endif
''';

      expect(macOnly(source), allOf(contains('simulator'), contains('device')));
    });
  });
}
