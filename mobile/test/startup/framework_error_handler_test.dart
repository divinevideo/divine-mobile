import 'dart:async';
import 'dart:io';

import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/services/crash_reporting_service.dart';
import 'package:openvine/startup/app_bootstrap.dart';

typedef _Report = ({String error, String? reason, String information});

/// Keeps every non-fatal the way the plugin would send it.
class _FakeCrashlytics extends Fake implements FirebaseCrashlytics {
  final nonFatals = <_Report>[];

  @override
  bool get isCrashlyticsCollectionEnabled => false;

  @override
  Future<void> setCrashlyticsCollectionEnabled(bool enabled) async {}

  @override
  Future<void> setCustomKey(String key, Object value) async {}

  @override
  Future<void> log(String message) async {}

  @override
  Future<void> recordError(
    dynamic exception,
    StackTrace? stack, {
    dynamic reason,
    Iterable<Object> information = const [],
    bool? printDetails,
    bool fatal = false,
  }) async => nonFatals.add((
    error: '$exception',
    reason: reason as String?,
    information: information.join('\n'),
  ));
}

void main() {
  group('frameworkErrorHandler', () {
    late _FakeCrashlytics crashlytics;
    late List<FlutterErrorDetails> fatals;
    late FlutterExceptionHandler handler;

    setUp(() async {
      final originalOnError = FlutterError.onError;
      final originalPlatformOnError = PlatformDispatcher.instance.onError;
      final originalPresentError = FlutterError.presentError;
      FlutterError.presentError = (_) {};
      addTearDown(() {
        FlutterError.onError = originalOnError;
        FlutterError.presentError = originalPresentError;
        PlatformDispatcher.instance.onError = originalPlatformOnError;
      });
      crashlytics = _FakeCrashlytics();
      final crashReporting = CrashReportingService(
        initializeFirebase: () async {},
        crashlytics: () => crashlytics,
      );
      await crashReporting.initialize();
      fatals = [];
      handler = frameworkErrorHandler(
        crashReporting: crashReporting,
        previousOnError: fatals.add,
      );
    });

    testWidgets('reports a field Flutter could still draw as a non-fatal that '
        'names the field', (tester) async {
      final controller = TextEditingController(
        text: String.fromCharCode(0xD83D),
      );
      addTearDown(controller.dispose);
      final testOnError = FlutterError.onError;
      FlutterError.onError = handler;
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(body: TextField(controller: controller)),
        ),
      );
      FlutterError.onError = testOnError;
      await tester.pump();

      expect(fatals, isEmpty);
      final report = crashlytics.nonFatals.first;
      expect(report.error, contains('not well-formed UTF-16'));
      expect(report.reason, equals('Recoverable malformed text'));
      expect(
        report.information,
        allOf(contains('malformed text field:'), contains('TextField < ')),
      );
    });

    testWidgets('passes any other error on as fatal, with the state of the '
        'app', (tester) async {
      final error = TypeError();

      handler(FlutterErrorDetails(exception: error));

      expect(crashlytics.nonFatals, isEmpty);
      expect(fatals.single.exception, same(error));
      expect(
        fatals.single.informationCollector!().join('\n'),
        contains('App state: first framework error'),
      );
    });

    testWidgets('does not send the path of a local image that fails', (
      tester,
    ) async {
      final directory = Directory.systemTemp.createTempSync('private_name_');
      addTearDown(() => directory.deleteSync(recursive: true));
      final file = File('${directory.path}/broken.jpg')
        ..writeAsBytesSync([1, 2, 3, 4]);
      final testOnError = FlutterError.onError;
      late final FlutterErrorDetails details;
      await tester.runAsync(() async {
        final failed = Completer<FlutterErrorDetails>();
        FlutterError.onError = failed.complete;
        FileImage(file)
            .resolve(ImageConfiguration.empty)
            .addListener(ImageStreamListener((_, _) {}));
        details = await failed.future;
      });
      FlutterError.onError = testOnError;
      expect(details.informationCollector!().join(), contains(directory.path));

      handler(details);
      await tester.pump();

      final report = crashlytics.nonFatals.single;
      expect(report.information, contains('App state: '));
      expect('$report', isNot(contains('private_name_')));
    });
  });
}
