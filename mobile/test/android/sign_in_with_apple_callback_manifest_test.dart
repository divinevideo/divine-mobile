// ABOUTME: Pins the activity Keycast's intent:// redirect opens after Sign in
// ABOUTME: with Apple on Android; without it the Custom Tab never returns.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:xml/xml.dart';

const _androidNamespace = 'http://schemas.android.com/apk/res/android';
const _callbackActivityName =
    'com.aboutyou.dart_packages.sign_in_with_apple.SignInWithAppleCallback';

void main() {
  group('Sign in with Apple callback manifest', () {
    test('registers the plugin activity for the signinwithapple scheme', () {
      final manifest = XmlDocument.parse(
        File('android/app/src/main/AndroidManifest.xml').readAsStringSync(),
      );

      final activities = manifest
          .findAllElements('activity')
          .where(
            (activity) =>
                _androidAttribute(activity, 'name') == _callbackActivityName,
          )
          .toList();
      expect(activities, hasLength(1));
      final activity = activities.single;
      // The browser opens the intent link from outside the app.
      expect(_androidAttribute(activity, 'exported'), 'true');

      final filter = activity.findElements('intent-filter').single;
      expect(_androidNames(filter, 'action'), {'android.intent.action.VIEW'});
      expect(_androidNames(filter, 'category'), {
        'android.intent.category.DEFAULT',
        'android.intent.category.BROWSABLE',
      });
      expect(
        filter
            .findElements('data')
            .map((data) => _androidAttribute(data, 'scheme'))
            .whereType<String>(),
        ['signinwithapple'],
      );
    });
  });
}

String? _androidAttribute(XmlElement element, String name) =>
    element.getAttribute(name, namespace: _androidNamespace);

Set<String?> _androidNames(XmlElement filter, String tag) => filter
    .findElements(tag)
    .map((element) => _androidAttribute(element, 'name'))
    .toSet();
