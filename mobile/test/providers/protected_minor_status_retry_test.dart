// ABOUTME: When the app asks Keycast again after an answer it could not get,
// ABOUTME: and when it must not.

import 'dart:async';

import 'package:fake_async/fake_async.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:openvine/providers/app_foreground_provider.dart';
import 'package:openvine/providers/protected_minor_providers.dart';
import 'package:openvine/services/auth_service.dart';

import '../helpers/account_status_viewer.dart';

const String _pubkey = AccountStatusViewer.pubkey;
const _otherPubkey =
    '2222222222222222222222222222222222222222222222222222222222222222';

final http.Response _unavailable = http.Response('unavailable', 503);

/// Keycast answering each check with the next of [answers], then the last one.
class _Keycast {
  _Keycast(this.answers);

  final List<http.Response> answers;
  int checks = 0;

  Future<http.Response> call(http.Request _) async {
    final answer =
        answers[checks < answers.length ? checks : answers.length - 1];
    checks++;
    return answer;
  }
}

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  T run<T>(FakeAsync time, Future<T> work) {
    late T result;
    var done = false;
    unawaited(
      work.then((value) {
        result = value;
        done = true;
      }),
    );
    for (var i = 0; i < 100 && !done; i++) {
      time.elapse(Duration.zero);
    }
    expect(done, isTrue, reason: 'the work did not finish without waiting');
    return result;
  }

  AccountStatusViewer open(
    FakeAsync time,
    _Keycast keycast, {
    AuthenticationSource source = AuthenticationSource.divineOAuth,
    Map<String, Object> preferences = const {},
  }) {
    final viewer = run(
      time,
      openAccountStatusViewer(
        platform: TargetPlatform.iOS,
        keycast: keycast.call,
        source: source,
        preferences: preferences,
      ),
    );
    run(time, viewer.loadAccountSettings());
    viewer.startAgeVerification();
    run(time, viewer.settle());
    return viewer;
  }

  void setForeground(AccountStatusViewer viewer, {required bool foreground}) =>
      viewer.container
          .read(appForegroundProvider.notifier)
          .setForeground(foreground);

  group('an account status Keycast could not give', () {
    test('is asked for again, and unlocks a verified adult', () {
      fakeAsync((time) {
        final keycast = _Keycast([_unavailable, notProtectedMinorResponse()]);
        final viewer = open(time, keycast);
        expect(keycast.checks, 1);
        expect(viewer.age.isAdultContentVerified, isFalse);

        time.elapse(const Duration(seconds: 9));
        expect(keycast.checks, 1);
        time.elapse(const Duration(seconds: 2));

        expect(keycast.checks, 2);
        expect(viewer.age.isAdultContentVerified, isTrue);

        time.elapse(const Duration(hours: 2));
        expect(keycast.checks, 2);
      });
    });

    test('is asked for again when it was unknown before anything needed '
        'it', () {
      fakeAsync((time) {
        final keycast = _Keycast([_unavailable, notProtectedMinorResponse()]);
        final viewer = run(
          time,
          openAccountStatusViewer(
            platform: TargetPlatform.iOS,
            keycast: keycast.call,
          ),
        );
        run(time, viewer.loadAccountSettings());
        viewer.container.listen(protectedMinorStatusProvider, (_, _) {});
        run(time, viewer.settle());
        expect(keycast.checks, 1);

        viewer.startAgeVerification();
        time.elapse(const Duration(seconds: 11));

        expect(keycast.checks, 2);
        expect(viewer.age.isAdultContentVerified, isTrue);
      });
    });

    test('is not asked for again while a check is still running', () {
      fakeAsync((time) {
        var checks = 0;
        final viewer = run(
          time,
          openAccountStatusViewer(
            platform: TargetPlatform.iOS,
            keycast: (_) {
              checks++;
              return Completer<http.Response>().future;
            },
          ),
        );
        run(time, viewer.loadAccountSettings());
        viewer.startAgeVerification();
        run(time, viewer.settle());

        time.elapse(const Duration(seconds: 12));

        expect(checks, 1);
      });
    });

    test('is asked for once, even if the retry is rebuilt', () {
      fakeAsync((time) {
        final keycast = _Keycast([_unavailable]);
        final viewer = open(time, keycast);
        expect(keycast.checks, 1);

        viewer.container.invalidate(protectedMinorStatusRetryProvider);
        viewer.container.read(protectedMinorStatusRetryProvider);
        setForeground(viewer, foreground: false);
        setForeground(viewer, foreground: true);

        // A second copy would fire alongside the first and move the schedule
        // on twice, so the next check would come later than a minute.
        time.elapse(const Duration(seconds: 11));
        expect(keycast.checks, 2);
        time.elapse(const Duration(minutes: 1));
        expect(keycast.checks, 3);
      });
    });

    test('is asked for a few times, further apart each time', () {
      fakeAsync((time) {
        final keycast = _Keycast([_unavailable]);
        final viewer = open(time, keycast);
        final start = time.elapsed;
        final askedAt = <int>[];
        var seen = keycast.checks;
        while (time.elapsed - start < const Duration(hours: 3)) {
          time.elapse(const Duration(seconds: 1));
          if (keycast.checks == seen) continue;
          seen = keycast.checks;
          askedAt.add((time.elapsed - start).inSeconds);
        }

        expect(askedAt, [
          closeTo(10, 1),
          closeTo(70, 2),
          closeTo(370, 3),
        ]);
        expect(viewer.age.isAwaitingAccountStatus, isTrue);
      });
    });

    test('is not asked for again once the account is a protected minor', () {
      fakeAsync((time) {
        final keycast = _Keycast([_unavailable, protectedMinorResponse()]);
        final viewer = open(time, keycast);

        time.elapse(const Duration(hours: 2));

        expect(keycast.checks, 2);
        expect(viewer.age.isProtectedMinor, isTrue);
        expect(viewer.age.isAdultContentVerified, isFalse);
      });
    });

    for (final (name, source, preferences) in [
      (
        'this device already knows it is not a protected minor',
        AuthenticationSource.divineOAuth,
        {'protected_minor_sticky_$_pubkey': false},
      ),
      (
        'this device already knows it is a protected minor',
        AuthenticationSource.divineOAuth,
        {'protected_minor_sticky_$_pubkey': true},
      ),
      (
        'Keycast has no answer for the sign-in',
        AuthenticationSource.importedKeys,
        <String, Object>{},
      ),
    ]) {
      test('is left alone when $name', () {
        fakeAsync((time) {
          final keycast = _Keycast([_unavailable]);
          open(time, keycast, source: source, preferences: preferences);

          time.elapse(const Duration(hours: 2));

          expect(keycast.checks, 1);
        });
      });
    }

    test('is not asked for after sign-out', () {
      fakeAsync((time) {
        final keycast = _Keycast([_unavailable]);
        final viewer = open(time, keycast);

        viewer.setAuthState(AuthState.unauthenticated);
        run(time, viewer.settle());
        expect(time.pendingTimers, isEmpty);
        time.elapse(const Duration(hours: 2));

        expect(keycast.checks, 1);
      });
    });

    test('starts over for the next account', () {
      fakeAsync((time) {
        final keycast = _Keycast([_unavailable]);
        final viewer = open(time, keycast);
        time.elapse(const Duration(hours: 2));
        expect(keycast.checks, 4);

        run(time, viewer.switchTo(_otherPubkey));
        expect(keycast.checks, 5);
        time.elapse(const Duration(seconds: 11));

        expect(keycast.checks, 6);
      });
    });

    test('does not carry a pending check over to an account that needs '
        'none', () {
      fakeAsync((time) {
        final keycast = _Keycast([_unavailable, notProtectedMinorResponse()]);
        final viewer = open(time, keycast);
        time.elapse(const Duration(seconds: 5));

        run(time, viewer.switchTo(_otherPubkey));
        expect(keycast.checks, 2);
        time.elapse(const Duration(hours: 2));

        expect(keycast.checks, 2);
      });
    });

    test('waits while the app is in the background', () {
      fakeAsync((time) {
        final keycast = _Keycast([_unavailable, notProtectedMinorResponse()]);
        final viewer = open(time, keycast);

        setForeground(viewer, foreground: false);
        time.elapse(const Duration(hours: 2));
        expect(keycast.checks, 1);

        setForeground(viewer, foreground: true);
        time.elapse(const Duration(seconds: 11));
        expect(keycast.checks, 2);
        expect(viewer.age.isAdultContentVerified, isTrue);
      });
    });

    test('is asked for again after coming back, even if it was given up '
        'on', () {
      fakeAsync((time) {
        final keycast = _Keycast([_unavailable]);
        final viewer = open(time, keycast);
        time.elapse(const Duration(hours: 2));
        expect(keycast.checks, 4);

        setForeground(viewer, foreground: false);
        setForeground(viewer, foreground: true);
        time.elapse(const Duration(hours: 2));

        expect(keycast.checks, 7);
      });
    });

    test('is not asked for once the app is torn down', () {
      fakeAsync((time) {
        final keycast = _Keycast([_unavailable]);
        final viewer = open(time, keycast);

        viewer.container.dispose();
        time.elapse(const Duration(hours: 2));

        expect(keycast.checks, 1);
      });
    });
  });

  group('asking right away', () {
    test('gets the answer without waiting for the next check', () {
      fakeAsync((time) {
        final keycast = _Keycast([_unavailable, notProtectedMinorResponse()]);
        final viewer = open(time, keycast);

        run(
          time,
          viewer.container.read(protectedMinorStatusRetryProvider).askNow(),
        );

        expect(keycast.checks, 2);
        expect(viewer.age.isAdultContentVerified, isTrue);
        time.elapse(const Duration(hours: 2));
        expect(keycast.checks, 2);
      });
    });

    test('shares a check that is already running', () {
      fakeAsync((time) {
        final answer = Completer<http.Response>();
        var checks = 0;
        final viewer = run(
          time,
          openAccountStatusViewer(
            platform: TargetPlatform.iOS,
            keycast: (_) {
              checks++;
              return answer.future;
            },
          ),
        );
        run(time, viewer.loadAccountSettings());
        viewer.startAgeVerification();
        run(time, viewer.settle());
        final retry = viewer.container.read(protectedMinorStatusRetryProvider);

        final asked = Future.wait([retry.askNow(), retry.askNow()]);
        run(time, viewer.settle());
        answer.complete(notProtectedMinorResponse());
        run(time, asked);

        expect(checks, 1);
        expect(viewer.age.isAdultContentVerified, isTrue);
      });
    });

    test('waits for the next account, not the answer of the last one', () {
      fakeAsync((time) {
        final answer = Completer<http.Response>();
        var checks = 0;
        final viewer = run(
          time,
          openAccountStatusViewer(
            platform: TargetPlatform.iOS,
            keycast: (_) async =>
                checks++ == 0 ? notProtectedMinorResponse() : answer.future,
          ),
        );
        run(time, viewer.loadAccountSettings());
        viewer.startAgeVerification();
        run(time, viewer.settle());
        run(time, viewer.switchTo(_otherPubkey));
        expect(checks, 2);

        var answered = false;
        unawaited(
          viewer.container
              .read(protectedMinorStatusRetryProvider)
              .askNow()
              .then((_) => answered = true),
        );
        run(time, viewer.settle());
        expect(answered, isFalse);

        answer.complete(notProtectedMinorResponse());
        run(time, viewer.settle());
        expect(answered, isTrue);
        expect(checks, 2);
      });
    });

    test('does nothing once the answer is known', () {
      fakeAsync((time) {
        final keycast = _Keycast([notProtectedMinorResponse()]);
        final viewer = open(time, keycast);

        run(
          time,
          viewer.container.read(protectedMinorStatusRetryProvider).askNow(),
        );

        expect(keycast.checks, 1);
      });
    });
  });

  group('the fresh answer needed after a minor review', () {
    bool confirmed(AccountStatusViewer viewer) =>
        viewer.container.read(confirmedNotProtectedMinorProvider);

    test('is not asked for again when this device has an earlier answer', () {
      fakeAsync((time) {
        final keycast = _Keycast([notProtectedMinorResponse(), _unavailable]);
        final viewer = open(time, keycast);
        expect(confirmed(viewer), isTrue);

        viewer.container
            .read(protectedMinorRecheckProvider.notifier)
            .requireFreshAnswer();
        time.elapse(const Duration(hours: 2));

        expect(keycast.checks, 2);
        expect(confirmed(viewer), isFalse);
      });
    });

    test('keeps the gate closed until a repeated check gives it', () {
      fakeAsync((time) {
        final keycast = _Keycast([
          _unavailable,
          _unavailable,
          _unavailable,
          notProtectedMinorResponse(),
        ]);
        final viewer = open(time, keycast);
        time.elapse(const Duration(seconds: 5));

        viewer.container
            .read(protectedMinorRecheckProvider.notifier)
            .requireFreshAnswer();
        run(time, viewer.settle());
        expect(keycast.checks, 2);
        // The check that was pending does not fire on top of the fresh one.
        time.elapse(const Duration(seconds: 6));
        expect(keycast.checks, 2);
        expect(confirmed(viewer), isFalse);

        time.elapse(const Duration(seconds: 5));
        expect(keycast.checks, 3);
        expect(confirmed(viewer), isFalse);

        time.elapse(const Duration(seconds: 61));
        expect(keycast.checks, 4);
        expect(confirmed(viewer), isTrue);
      });
    });
  });
}
