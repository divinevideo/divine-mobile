import 'package:android_intent_plus/android_intent.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/services/support_email_composer.dart';

/// An intent on an Android phone with or without an email app.
///
/// Without one, Android rejects a direct launch, but still opens an empty
/// chooser and reports nothing back (#12655).
class _FakeAndroidIntent extends Fake implements AndroidIntent {
  _FakeAndroidIntent({required this.hasEmailApp});

  final bool hasEmailApp;
  bool launched = false;

  @override
  Future<void> launch() async {
    if (!hasEmailApp) {
      throw PlatformException(
        code: 'error',
        message: 'No Activity found to handle Intent',
      );
    }
    launched = true;
  }

  // Not called, but needed: without it, `Fake` throws like a refused launch,
  // and going back to the chooser would still reach the share sheet here.
  @override
  Future<void> launchChooser(String title) async => launched = true;
}

void main() {
  const toEmail = 'support@divine.video';
  const subject = 'Subject Line';
  const body = 'Body text here';

  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
  });

  group('compose', () {
    test('opens the draft in an email app on Android', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;

      final intent = _FakeAndroidIntent(hasEmailApp: true);
      String? launchedAction;
      Uri? launchedUri;
      var externalLaunchCalled = false;
      var shareCalled = false;

      final composer = SupportEmailComposer(
        androidIntentFactory: ({required action, required data}) {
          launchedAction = action;
          launchedUri = Uri.parse(data);
          return intent;
        },
        externalUriLauncher: (_) async {
          externalLaunchCalled = true;
          return true;
        },
        shareTextLauncher: (text, {subject, sharePositionOrigin}) async {
          shareCalled = true;
        },
      );

      await composer.compose(toEmail: toEmail, subject: subject, body: body);

      expect(intent.launched, isTrue);
      expect(launchedAction, 'android.intent.action.SENDTO');
      expect(launchedUri, isNotNull);
      expect(launchedUri!.scheme, 'mailto');
      expect(launchedUri!.path, toEmail);
      expect(launchedUri!.queryParameters['subject'], subject);
      expect(launchedUri!.queryParameters['body'], body);
      expect(launchedUri.toString(), isNot(contains('+')));
      expect(externalLaunchCalled, isFalse);
      expect(shareCalled, isFalse);
    });

    test('uses external mailto launcher on iOS', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.iOS;

      Uri? launchedUri;
      var shareCalled = false;

      final composer = SupportEmailComposer(
        externalUriLauncher: (uri) async {
          launchedUri = uri;
          return true;
        },
        shareTextLauncher: (text, {subject, sharePositionOrigin}) async {
          shareCalled = true;
        },
      );

      await composer.compose(toEmail: toEmail, subject: subject, body: body);

      expect(launchedUri, isNotNull);
      expect(launchedUri!.scheme, 'mailto');
      expect(launchedUri!.path, toEmail);
      expect(launchedUri!.queryParameters['subject'], subject);
      expect(launchedUri!.queryParameters['body'], body);
      expect(launchedUri.toString(), isNot(contains('+')));
      expect(shareCalled, isFalse);
    });

    test(
      'falls back to share sheet when external launch returns false',
      () async {
        debugDefaultTargetPlatformOverride = TargetPlatform.iOS;

        String? sharedText;
        String? sharedSubject;
        Rect? sharedOrigin;

        final composer = SupportEmailComposer(
          externalUriLauncher: (_) async => false,
          shareTextLauncher: (text, {subject, sharePositionOrigin}) async {
            sharedText = text;
            sharedSubject = subject;
            sharedOrigin = sharePositionOrigin;
          },
        );

        await composer.compose(
          toEmail: toEmail,
          subject: subject,
          body: body,
          sharePositionOrigin: const Rect.fromLTWH(8, 16, 32, 64),
        );

        expect(sharedText, contains(toEmail));
        expect(sharedText, contains(subject));
        expect(sharedText, contains(body));
        expect(sharedSubject, subject);
        // iPad refuses the fallback share without the popover anchor (#7506).
        expect(sharedOrigin, const Rect.fromLTWH(8, 16, 32, 64));
      },
    );

    test('falls back to share sheet when no Android app takes email', () async {
      debugDefaultTargetPlatformOverride = TargetPlatform.android;

      String? sharedText;

      final composer = SupportEmailComposer(
        androidIntentFactory: ({required action, required data}) =>
            _FakeAndroidIntent(hasEmailApp: false),
        shareTextLauncher: (text, {subject, sharePositionOrigin}) async {
          sharedText = text;
        },
      );

      await composer.compose(toEmail: toEmail, subject: subject, body: body);

      expect(sharedText, contains(toEmail));
      expect(sharedText, contains(subject));
      expect(sharedText, contains(body));
    });
  });
}
