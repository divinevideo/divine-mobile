import 'dart:async';
import 'dart:convert';
import 'dart:io';

import 'package:divine_ui/divine_ui.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:image/image.dart' as img;
import 'package:image_picker/image_picker.dart';
import 'package:material_ui/material_ui.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_app_bridge_repository/nostr_app_bridge_repository.dart';
import 'package:nostr_sdk/event.dart';
import 'package:nostr_sdk/signer/nostr_signer.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/providers/app_providers.dart';
import 'package:openvine/screens/apps/nostr_app_sandbox_bridge.dart';
import 'package:openvine/screens/apps/nostr_app_sandbox_screen.dart';
import 'package:openvine/screens/apps/sandbox_file_panel.dart';
import 'package:openvine/screens/apps/sandbox_image_selection.dart';
import 'package:openvine/widgets/branded_loading_indicator.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';
import 'package:webview_flutter_platform_interface/webview_flutter_platform_interface.dart';
import 'package:webview_flutter_wkwebview/webview_flutter_wkwebview.dart';

import '../../helpers/test_provider_overrides.dart' show MockAuthService;

class _MockImagePicker extends Mock implements ImagePicker {}

void main() {
  group('NostrAppSandboxScreen', () {
    WebViewPlatform? originalWebViewPlatform;

    setUp(() {
      originalWebViewPlatform = WebViewPlatform.instance;
    });

    tearDown(() {
      // WebViewPlatform's setter rejects null, so only restore a non-null
      // original (the local promotes inside the guard, no `!` needed).
      final original = originalWebViewPlatform;
      if (original != null) {
        WebViewPlatform.instance = original;
      }
    });

    testWidgets(
      'does not call setBackgroundColor on macOS WebView initialization',
      (tester) async {
        WebViewPlatform.instance = _ThrowOnBackgroundColorWebViewPlatform();
        debugDefaultTargetPlatformOverride = TargetPlatform.macOS;

        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: NostrAppSandboxScreen(
              app: _fixtureApp(),
              currentUserPubkeyOverride: 'f' * 64,
            ),
          ),
        );
        await tester.pump();
        debugDefaultTargetPlatformOverride = null;

        expect(tester.takeException(), isNull);
      },
    );

    testWidgets(
      'does not load the page when the Apple file panel is unavailable',
      (
        tester,
      ) async {
        final platform = _FilePanelWebViewPlatform();
        WebViewPlatform.instance = platform;
        const channel = MethodChannel(SandboxFilePanel.channelName);
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          channel,
          (call) async {
            if (call.method == 'attach') {
              throw PlatformException(code: 'WEBVIEW_NOT_FOUND');
            }
            return null;
          },
        );
        addTearDown(() {
          tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
            channel,
            null,
          );
        });

        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: NostrAppSandboxScreen(
              app: _fixtureApp(),
              currentUserPubkeyOverride: 'f' * 64,
            ),
          ),
        );
        await tester.pump();

        expect(platform.controller.loadRequestCallCount, 0);
        expect(find.text('Integration unavailable'), findsOneWidget);
      },
      variant: const TargetPlatformVariant({TargetPlatform.macOS}),
    );

    testWidgets(
      'does not load the page on iOS without the open-panel hook',
      (tester) async {
        final platform = _FilePanelWebViewPlatform(
          acceptsBackgroundColor: true,
        );
        WebViewPlatform.instance = platform;
        const channel = MethodChannel(SandboxFilePanel.channelName);
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          channel,
          (call) async => call.method == 'attach' ? 'unsupported' : null,
        );
        addTearDown(() {
          tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
            channel,
            null,
          );
        });

        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: NostrAppSandboxScreen(
              app: _fixtureApp(),
              currentUserPubkeyOverride: 'f' * 64,
            ),
          ),
        );
        await tester.pump();

        expect(platform.controller.loadRequestCallCount, 0);
        expect(
          find.text(
            lookupAppLocalizations(
              const Locale('en'),
            ).appsSandboxUnavailableTitle,
          ),
          findsOneWidget,
        );
      },
      variant: const TargetPlatformVariant({TargetPlatform.iOS}),
    );

    testWidgets(
      'loads the page once the Apple file panel hook is attached',
      (tester) async {
        final platform = _FilePanelWebViewPlatform();
        WebViewPlatform.instance = platform;
        final attachReply = Completer<String>();
        final attachedWebViewIds = <Object?>[];
        const channel = MethodChannel(SandboxFilePanel.channelName);
        tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
          channel,
          (call) async {
            if (call.method != 'attach') return null;
            attachedWebViewIds.add((call.arguments as Map)['webViewId']);
            return attachReply.future;
          },
        );
        addTearDown(() {
          tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
            channel,
            null,
          );
        });

        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: NostrAppSandboxScreen(
              app: _fixtureApp(),
              currentUserPubkeyOverride: 'f' * 64,
            ),
          ),
        );
        await tester.pump();

        expect(attachedWebViewIds, [7]);
        expect(platform.controller.loadRequestCallCount, 0);

        attachReply.complete('picker');
        await tester.pump();

        expect(platform.controller.loadRequestCallCount, 1);
        expect(find.text('Integration unavailable'), findsNothing);
      },
      variant: const TargetPlatformVariant({TargetPlatform.macOS}),
    );

    testWidgets('back button uses browser history before leaving the app', (
      tester,
    ) async {
      final platform = _HistoryAwareWebViewPlatform(canGoBackInitially: true);
      WebViewPlatform.instance = platform;

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: NostrAppSandboxScreen(
            app: _fixtureApp(),
            currentUserPubkeyOverride: 'f' * 64,
          ),
        ),
      );
      await tester.pump();

      await tester.tap(find.byType(DivineAppBarIconButton));
      await tester.pump();

      expect(platform.controller.goBackCallCount, 1);
    });

    testWidgets('bootstraps the initial Android page through injected HTML', (
      tester,
    ) async {
      final platform = _BootstrapAwareWebViewPlatform();
      WebViewPlatform.instance = platform;
      debugDefaultTargetPlatformOverride = TargetPlatform.android;
      final bootstrapClient = MockClient(
        (_) async => http.Response(
          '<!doctype html><html><head><script src="/app.js"></script></head><body></body></html>',
          200,
          request: http.Request('GET', Uri.parse(_fixtureApp().launchUrl)),
          headers: const {'content-type': 'text/html'},
        ),
      );

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: NostrAppSandboxScreen(
            app: _fixtureApp(),
            bootstrapHttpClientOverride: bootstrapClient,
            currentUserPubkeyOverride: 'f' * 64,
          ),
        ),
      );
      await tester.pump();
      debugDefaultTargetPlatformOverride = null;

      expect(platform.controller.loadRequestCallCount, 0);
      expect(platform.controller.loadedHtml, hasLength(1));
    });

    testWidgets(
      'includes the Divine bridge script in the initial Android bootstrap HTML',
      (tester) async {
        final platform = _BootstrapAwareWebViewPlatform();
        WebViewPlatform.instance = platform;
        debugDefaultTargetPlatformOverride = TargetPlatform.android;
        final bootstrapClient = MockClient(
          (_) async => http.Response(
            '<!doctype html><html><head><script src="/app.js"></script></head><body></body></html>',
            200,
            request: http.Request('GET', Uri.parse(_fixtureApp().launchUrl)),
            headers: const {'content-type': 'text/html'},
          ),
        );

        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: NostrAppSandboxScreen(
              app: _fixtureApp(),
              bootstrapHttpClientOverride: bootstrapClient,
              currentUserPubkeyOverride: 'f' * 64,
            ),
          ),
        );
        await tester.pump();
        debugDefaultTargetPlatformOverride = null;

        expect(platform.controller.loadedHtml, hasLength(1));
        expect(
          platform.controller.loadedHtml.single,
          contains('window.__divineNostrBridgeInstalled'),
        );
      },
    );

    testWidgets(
      'bootstraps Android HTML app shells even when the route returns 404',
      (tester) async {
        final platform = _BootstrapAwareWebViewPlatform();
        WebViewPlatform.instance = platform;
        debugDefaultTargetPlatformOverride = TargetPlatform.android;
        final bootstrapClient = MockClient(
          (_) async => http.Response(
            '<!doctype html><html><head></head><body>App shell</body></html>',
            404,
            request: http.Request(
              'GET',
              Uri.parse('https://badges.divine.video/me'),
            ),
            headers: const {'content-type': 'text/html; charset=utf-8'},
          ),
        );

        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: NostrAppSandboxScreen(
              app: _fixtureBadgesApp(),
              bootstrapHttpClientOverride: bootstrapClient,
              currentUserPubkeyOverride: 'f' * 64,
            ),
          ),
        );
        await tester.pump();
        debugDefaultTargetPlatformOverride = null;

        expect(platform.controller.loadRequestCallCount, 0);
        expect(platform.controller.loadedHtml, hasLength(1));
        expect(
          platform.controller.loadedHtml.single,
          contains('window.__divineNostrBridgeInstalled'),
        );
      },
    );

    testWidgets(
      'shows a loading state before the integration finishes booting',
      (tester) async {
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: NostrAppSandboxScreen(
              app: _fixtureApp(),
              sandboxBuilder: (_) => const SizedBox.shrink(),
            ),
          ),
        );

        final l10n = lookupAppLocalizations(const Locale('en'));
        expect(find.byType(BrandedLoadingIndicator), findsOneWidget);
        expect(find.text(l10n.appsSandboxLoadingTitle), findsOneWidget);
        expect(find.text(l10n.appsSandboxLoadingSubtitle), findsOneWidget);
      },
    );

    testWidgets('blocks off-origin navigation for safety', (tester) async {
      void Function(Uri uri)? navigationHandler;

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: NostrAppSandboxScreen(
            app: _fixtureApp(),
            sandboxBuilder: (_) => const SizedBox.shrink(),
            onNavigationHandlerReady: (handler) => navigationHandler = handler,
          ),
        ),
      );

      navigationHandler!(Uri.parse('https://evil.example/phish'));
      await tester.pump();

      final l10n = lookupAppLocalizations(const Locale('en'));
      expect(find.text(l10n.appsSandboxBlockedTitle), findsOneWidget);
      expect(
        find.textContaining(l10n.appsSandboxBlockedSubtitle('').trim()),
        findsOneWidget,
      );
    });

    testWidgets(
      'allows navigation-only origins without showing the safety block',
      (tester) async {
        void Function(Uri uri)? navigationHandler;

        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: NostrAppSandboxScreen(
              app: _fixtureBadgesApp(),
              sandboxBuilder: (_) => const SizedBox.shrink(),
              onNavigationHandlerReady: (handler) =>
                  navigationHandler = handler,
            ),
          ),
        );

        navigationHandler!(
          Uri.parse('https://login.divine.video/api/oauth/authorize'),
        );
        await tester.pump();

        final l10n = lookupAppLocalizations(const Locale('en'));
        expect(find.text(l10n.appsSandboxBlockedTitle), findsNothing);
      },
    );

    group('page completion lifecycle', () {
      testWidgets('ignores page completion after the sandbox is disposed', (
        tester,
      ) async {
        final platform = _BootstrapAwareWebViewPlatform();
        WebViewPlatform.instance = platform;
        debugDefaultTargetPlatformOverride = TargetPlatform.android;
        final auth = MockAuthService();
        when(() => auth.currentPublicKeyHex).thenReturn('f' * 64);
        final injectedScripts = <String>[];
        final bootstrapClient = MockClient((_) async => http.Response('', 200));
        addTearDown(bootstrapClient.close);

        await tester.pumpWidget(
          ProviderScope(
            overrides: [authServiceProvider.overrideWithValue(auth)],
            child: MaterialApp(
              localizationsDelegates: appLocalizationsDelegates,
              supportedLocales: AppLocalizations.supportedLocales,
              home: NostrAppSandboxScreen(
                app: _fixtureApp(),
                bootstrapHttpClientOverride: bootstrapClient,
                bridgeNonceOverride: 'page-completion-nonce',
                javaScriptRunnerOverride: (script) async =>
                    injectedScripts.add(script),
              ),
            ),
          ),
        );
        await tester.pump();
        debugDefaultTargetPlatformOverride = null;
        final onPageFinished = platform.navigationDelegate!.onPageFinished!;

        onPageFinished(_fixtureApp().launchUrl);
        await tester.pump();
        expect(tester.takeException(), isNull);
        expect(injectedScripts, hasLength(1));
        expect(injectedScripts.single, contains("_pubkey: '${'f' * 64}'"));
        expect(injectedScripts.single, contains('page-completion-nonce'));
        expect(find.byType(BrandedLoadingIndicator), findsNothing);

        await tester.pumpWidget(const SizedBox.shrink());
        expect(find.byType(NostrAppSandboxScreen), findsNothing);

        onPageFinished(_fixtureApp().launchUrl);
        await tester.pump();

        expect(tester.takeException(), isNull);
        expect(injectedScripts, hasLength(1));
      });
    });

    group('pages without a web origin', () {
      // What Android WebView reported to onPageFinished in the crash (#10888).
      const dataPageUrl = 'data:text/html;charset=utf-8;base64,';

      Future<_FakeNavigationDelegate> pumpAndroidSandbox(
        WidgetTester tester, {
        required List<String> injectedScripts,
      }) async {
        final platform = _BootstrapAwareWebViewPlatform();
        WebViewPlatform.instance = platform;
        debugDefaultTargetPlatformOverride = TargetPlatform.android;
        final bootstrapClient = MockClient(
          (_) async => http.Response(
            '<!doctype html><html><head></head><body></body></html>',
            200,
            request: http.Request('GET', Uri.parse(_fixtureApp().launchUrl)),
            headers: const {'content-type': 'text/html'},
          ),
        );

        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: NostrAppSandboxScreen(
              app: _fixtureApp(),
              bootstrapHttpClientOverride: bootstrapClient,
              javaScriptRunnerOverride: (script) async =>
                  injectedScripts.add(script),
              currentUserPubkeyOverride: 'f' * 64,
            ),
          ),
        );
        await tester.pump();
        debugDefaultTargetPlatformOverride = null;

        return platform.navigationDelegate!;
      }

      testWidgets('does not inject the bridge into a finished data: page', (
        tester,
      ) async {
        final injectedScripts = <String>[];
        final navigation = await pumpAndroidSandbox(
          tester,
          injectedScripts: injectedScripts,
        );

        navigation.onPageFinished!('https://primal.net/app');
        await tester.pump();
        expect(injectedScripts, hasLength(1));
        expect(
          injectedScripts.single,
          contains('window.__divineNostrBridgeInstalled'),
        );

        navigation.onPageFinished!(dataPageUrl);
        await tester.pump();

        expect(tester.takeException(), isNull);
        expect(injectedScripts, hasLength(1));
      });

      testWidgets('refuses navigation to them without the safety card', (
        tester,
      ) async {
        final navigation = await pumpAndroidSandbox(
          tester,
          injectedScripts: <String>[],
        );

        for (final url in const [
          dataPageUrl,
          'about:blank',
          'blob:https://primal.net/6f0c1f2e-0000-4000-8000-000000000000',
        ]) {
          final decision = await navigation.onNavigationRequest!(
            NavigationRequest(url: url, isMainFrame: true),
          );
          expect(decision, equals(NavigationDecision.prevent), reason: url);
        }
        await tester.pump();

        final l10n = lookupAppLocalizations(const Locale('en'));
        expect(find.text(l10n.appsSandboxBlockedTitle), findsNothing);
      });
    });

    testWidgets('handles bridge messages and emits JavaScript responses', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final sharedPreferences = await SharedPreferences.getInstance();
      final grantStore = NostrAppGrantStore(
        sharedPreferences: sharedPreferences,
      );
      final bridgeService = NostrAppBridgeService(
        authProvider: _FakeAuthProvider(),
        policy: NostrAppBridgePolicy(
          grantStore: grantStore,
          currentUserPubkey: 'f' * 64,
        ),
        signerFactory: _FakeNostrSigner.new,
      );

      Future<void> Function(String message)? bridgeHandler;
      final executedScripts = <String>[];

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: NostrAppSandboxScreen(
            app: _fixtureApp(),
            sandboxBuilder: (_) => const SizedBox.shrink(),
            bridgeServiceOverride: bridgeService,
            javaScriptRunnerOverride: (script) async {
              executedScripts.add(script);
            },
            onBridgeMessageHandlerReady: (handler) => bridgeHandler = handler,
            bridgeNonceOverride: 'test-nonce',
          ),
        ),
      );

      await bridgeHandler!(
        jsonEncode({
          'id': 'req-1',
          'method': 'getPublicKey',
          'args': <String, dynamic>{},
          'nonce': 'test-nonce',
        }),
      );
      await tester.pump();

      expect(executedScripts, hasLength(1));
      expect(executedScripts.single, contains('req-1'));
      expect(executedScripts.single, contains('f' * 64));
    });

    testWidgets('rejects bridge messages with no nonce as unauthorized', (
      tester,
    ) async {
      Future<void> Function(String message)? bridgeHandler;
      final executedScripts = <String>[];

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: NostrAppSandboxScreen(
            app: _fixtureApp(),
            sandboxBuilder: (_) => const SizedBox.shrink(),
            javaScriptRunnerOverride: (script) async {
              executedScripts.add(script);
            },
            onBridgeMessageHandlerReady: (handler) => bridgeHandler = handler,
            bridgeNonceOverride: 'expected-nonce',
            currentUserPubkeyOverride: 'f' * 64,
          ),
        ),
      );

      await bridgeHandler!(
        jsonEncode({
          'id': 'subframe-1',
          'method': 'signEvent',
          'args': <String, dynamic>{
            'event': {'kind': 1},
          },
          // Note: no 'nonce' field — simulates an iframe calling
          // divineSandboxBridge.postMessage directly without the
          // main-frame bootstrap context.
        }),
      );
      await tester.pump();

      expect(executedScripts, hasLength(1));
      expect(executedScripts.single, contains('subframe-1'));
      expect(executedScripts.single, contains('subframe_or_unauthorized'));
      expect(executedScripts.single, isNot(contains('"success":true')));
    });

    testWidgets('keeps static bridge request errors but hides exception text', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      final sharedPreferences = await SharedPreferences.getInstance();
      Future<void> Function(String message)? bridgeHandler;
      final executedScripts = <String>[];

      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: NostrAppSandboxScreen(
            app: _fixtureApp(),
            sandboxBuilder: (_) => const SizedBox.shrink(),
            bridgeServiceOverride: _ThrowingBridgeService(sharedPreferences),
            javaScriptRunnerOverride: (script) async {
              executedScripts.add(script);
            },
            onBridgeMessageHandlerReady: (handler) => bridgeHandler = handler,
            bridgeNonceOverride: 'test-nonce',
            currentUserPubkeyOverride: 'f' * 64,
          ),
        ),
      );

      await bridgeHandler!(
        jsonEncode({
          'id': 'missing-method',
          'args': <String, dynamic>{},
          'nonce': 'test-nonce',
        }),
      );
      await bridgeHandler!(
        jsonEncode({
          'id': 'service-error',
          'method': 'getPublicKey',
          'args': <String, dynamic>{},
          'nonce': 'test-nonce',
        }),
      );
      await bridgeHandler!('{bad json');
      await tester.pump();

      expect(executedScripts, hasLength(3));
      expect(executedScripts[0], contains('missing-method'));
      expect(executedScripts[0], contains('Bridge method is required'));

      expect(executedScripts[1], contains('service-error'));
      expect(executedScripts[1], contains('invalid_request'));
      expect(executedScripts[1], isNot(contains('secret internal failure')));
      expect(executedScripts[1], isNot(contains('"message"')));

      expect(executedScripts[2], contains('unknown'));
      expect(executedScripts[2], contains('invalid_request'));
      expect(executedScripts[2], isNot(contains('FormatException')));
      expect(executedScripts[2], isNot(contains('"message"')));
    });

    testWidgets(
      'rejects bridge messages with a mismatched nonce as unauthorized',
      (tester) async {
        Future<void> Function(String message)? bridgeHandler;
        final executedScripts = <String>[];

        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: NostrAppSandboxScreen(
              app: _fixtureApp(),
              sandboxBuilder: (_) => const SizedBox.shrink(),
              javaScriptRunnerOverride: (script) async {
                executedScripts.add(script);
              },
              onBridgeMessageHandlerReady: (handler) => bridgeHandler = handler,
              bridgeNonceOverride: 'expected-nonce',
              currentUserPubkeyOverride: 'f' * 64,
            ),
          ),
        );

        await bridgeHandler!(
          jsonEncode({
            'id': 'subframe-2',
            'method': 'getPublicKey',
            'args': <String, dynamic>{},
            'nonce': 'attacker-guessed-nonce',
          }),
        );
        await tester.pump();

        expect(executedScripts, hasLength(1));
        expect(executedScripts.single, contains('subframe-2'));
        expect(executedScripts.single, contains('subframe_or_unauthorized'));
      },
    );

    testWidgets(
      'rejects nip44.decrypt bridge messages with a mismatched nonce as unauthorized',
      (tester) async {
        Future<void> Function(String message)? bridgeHandler;
        final executedScripts = <String>[];

        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: NostrAppSandboxScreen(
              app: _fixtureApp(),
              sandboxBuilder: (_) => const SizedBox.shrink(),
              javaScriptRunnerOverride: (script) async {
                executedScripts.add(script);
              },
              onBridgeMessageHandlerReady: (handler) => bridgeHandler = handler,
              bridgeNonceOverride: 'expected-nonce',
              currentUserPubkeyOverride: 'f' * 64,
            ),
          ),
        );

        await bridgeHandler!(
          jsonEncode({
            'id': 'subframe-3',
            'method': 'nip44.decrypt',
            'args': <String, dynamic>{
              'pubkey': 'f' * 64,
              'ciphertext': 'ciphertext',
            },
            'nonce': 'attacker-guessed-nonce',
          }),
        );
        await tester.pump();

        expect(executedScripts, hasLength(1));
        expect(executedScripts.single, contains('subframe-3'));
        expect(executedScripts.single, contains('subframe_or_unauthorized'));
      },
    );

    group('platform frame attestation', () {
      void Function(dynamic event)? attestedEventHandler;
      List<String> capturedScripts = <String>[];

      setUp(() {
        attestedEventHandler = null;
        capturedScripts = <String>[];
      });

      Future<void> pumpSandbox(WidgetTester tester) async {
        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: NostrAppSandboxScreen(
              app: _fixtureApp(),
              sandboxBuilder: (_) => const SizedBox.shrink(),
              javaScriptRunnerOverride: (script) async {
                capturedScripts.add(script);
              },
              onAttestedEventHandlerReady: (handler) {
                attestedEventHandler = handler;
              },
              bridgeNonceOverride: 'test-nonce',
              currentUserPubkeyOverride: 'f' * 64,
            ),
          ),
        );
      }

      testWidgets('rejects non-main-frame events with subframe_rejected', (
        tester,
      ) async {
        await pumpSandbox(tester);

        attestedEventHandler!({
          'message': jsonEncode({
            'id': 'frame-1',
            'method': 'getPublicKey',
            'args': <String, dynamic>{},
            'nonce': 'test-nonce',
          }),
          'isMainFrame': false,
        });
        await tester.pump();

        expect(capturedScripts, hasLength(1));
        expect(capturedScripts.single, contains('frame-1'));
        expect(capturedScripts.single, contains('subframe_rejected'));
        expect(capturedScripts.single, isNot(contains('"success":true')));
      });

      testWidgets('rejects non-main-frame events even when nonce is valid', (
        tester,
      ) async {
        await pumpSandbox(tester);

        attestedEventHandler!({
          'message': jsonEncode({
            'id': 'frame-2',
            'method': 'signEvent',
            'args': <String, dynamic>{
              'event': {'kind': 1},
            },
            'nonce': 'test-nonce',
          }),
          'isMainFrame': false,
        });
        await tester.pump();

        expect(capturedScripts.single, contains('subframe_rejected'));
        expect(capturedScripts.single, isNot(contains('"success":true')));
      });

      testWidgets('forwards main-frame events to _handleBridgeMessage', (
        tester,
      ) async {
        SharedPreferences.setMockInitialValues({});
        final sharedPreferences = await SharedPreferences.getInstance();
        final grantStore = NostrAppGrantStore(
          sharedPreferences: sharedPreferences,
        );
        final bridgeService = NostrAppBridgeService(
          authProvider: _FakeAuthProvider(),
          policy: NostrAppBridgePolicy(
            grantStore: grantStore,
            currentUserPubkey: 'f' * 64,
          ),
          signerFactory: _FakeNostrSigner.new,
        );

        await tester.pumpWidget(
          MaterialApp(
            localizationsDelegates: appLocalizationsDelegates,
            supportedLocales: AppLocalizations.supportedLocales,
            home: NostrAppSandboxScreen(
              app: _fixtureApp(),
              sandboxBuilder: (_) => const SizedBox.shrink(),
              bridgeServiceOverride: bridgeService,
              javaScriptRunnerOverride: (script) async {
                capturedScripts.add(script);
              },
              onAttestedEventHandlerReady: (handler) {
                attestedEventHandler = handler;
              },
              bridgeNonceOverride: 'test-nonce',
              currentUserPubkeyOverride: 'f' * 64,
            ),
          ),
        );

        attestedEventHandler!({
          'message': jsonEncode({
            'id': 'frame-3',
            'method': 'getPublicKey',
            'args': <String, dynamic>{},
            'nonce': 'test-nonce',
          }),
          'isMainFrame': true,
        });
        await tester.pump();

        expect(capturedScripts, hasLength(1));
        expect(capturedScripts.single, contains('frame-3'));
        // getPublicKey succeeds — nonce was valid and main-frame was true
        expect(capturedScripts.single, contains('"success":true'));
        expect(capturedScripts.single, contains('f' * 64));
      });

      testWidgets(
        'main-frame events with wrong nonce still hit the nonce gate',
        (tester) async {
          await pumpSandbox(tester);

          attestedEventHandler!({
            'message': jsonEncode({
              'id': 'frame-4',
              'method': 'getPublicKey',
              'args': <String, dynamic>{},
              'nonce': 'attacker-guessed-nonce',
            }),
            'isMainFrame': true,
          });
          await tester.pump();

          expect(capturedScripts.single, contains('frame-4'));
          expect(capturedScripts.single, contains('subframe_or_unauthorized'));
        },
      );

      testWidgets(
        'non-main-frame event with unparseable message emits subframe_rejected with unknown id',
        (tester) async {
          await pumpSandbox(tester);

          attestedEventHandler!({
            'message': 'not-valid-json',
            'isMainFrame': false,
          });
          await tester.pump();

          expect(capturedScripts.single, contains('unknown'));
          expect(capturedScripts.single, contains('subframe_rejected'));
        },
      );
    });

    group('bridge bootstrap script', () {
      test('includes eager pubkey when provided', () {
        final script = buildBridgeBootstrapScript(nonce: 'n', pubkey: 'abc123');
        expect(script, contains("_pubkey: 'abc123'"));
      });

      test('sets pubkey to null when not provided', () {
        final script = buildBridgeBootstrapScript(nonce: 'n');
        expect(script, contains("_pubkey: '' || null"));
      });

      test('includes provider metadata', () {
        final script = buildBridgeBootstrapScript(nonce: 'n');
        expect(script, contains("name: 'Divine'"));
        expect(script, contains("supports: ['nip44']"));
      });

      test('advertises only capabilities the bridge actually exposes', () {
        // nip04 is intentionally not advertised: the bridge exposes no
        // window.nostr.nip04 object and the host rejects nip04 methods, so
        // claiming support would mislead feature-detecting apps.
        final script = buildBridgeBootstrapScript(nonce: 'n');
        expect(script, isNot(contains('nip04')));
      });

      test('dispatches nostr:ready event', () {
        final script = buildBridgeBootstrapScript(nonce: 'n');
        expect(
          script,
          contains("window.dispatchEvent(new Event('nostr:ready'))"),
        );
      });

      test('dispatches nlAuth event for nostr-login compat', () {
        final script = buildBridgeBootstrapScript(nonce: 'n');
        expect(
          script,
          contains("document.dispatchEvent(new CustomEvent('nlAuth'"),
        );
      });

      test('injects auto-login script with pubkey substituted', () {
        final script = buildBridgeBootstrapScript(
          nonce: 'n',
          pubkey: 'deadbeef',
          autoLoginScript: "localStorage.setItem('pubkey', '{{PUBKEY}}');",
        );
        expect(script, contains("localStorage.setItem('pubkey', 'deadbeef')"));
        expect(script, isNot(contains('{{PUBKEY}}')));
      });

      test('skips auto-login when script is null', () {
        final script = buildBridgeBootstrapScript(nonce: 'n', pubkey: 'abc');
        expect(script, isNot(contains('localStorage.setItem')));
      });

      test('escapes single quotes in pubkey', () {
        final script = buildBridgeBootstrapScript(nonce: 'n', pubkey: "a'b");
        expect(script, contains(r"_pubkey: 'a\'b'"));
      });

      test('escapes backslashes in pubkey', () {
        final script = buildBridgeBootstrapScript(nonce: 'n', pubkey: r'a\b');
        expect(script, contains(r"_pubkey: 'a\\b'"));
      });

      test('escapes backticks in pubkey', () {
        final script = buildBridgeBootstrapScript(nonce: 'n', pubkey: 'a`b');
        expect(script, contains(r"_pubkey: 'a\`b'"));
      });

      test('escapes newlines in pubkey', () {
        final script = buildBridgeBootstrapScript(nonce: 'n', pubkey: 'a\nb');
        expect(script, contains(r"_pubkey: 'a\nb'"));
      });

      test('refuses to install in non-main frames', () {
        final script = buildBridgeBootstrapScript(nonce: 'n');
        expect(script, contains('window.top !== window.self'));
      });

      test('embeds the per-mount nonce in the bootstrap closure', () {
        final script = buildBridgeBootstrapScript(nonce: 'NONCE-XYZ');
        expect(script, contains("const __divineBridgeNonce = 'NONCE-XYZ';"));
      });

      test('includes the nonce on every outgoing bridge request', () {
        final script = buildBridgeBootstrapScript(nonce: 'n');
        expect(script, contains('nonce: __divineBridgeNonce'));
      });

      test('escapes single quotes in the nonce', () {
        final script = buildBridgeBootstrapScript(nonce: "a'b");
        expect(script, contains(r"const __divineBridgeNonce = 'a\'b';"));
      });
    });

    group('injectBridgeBootstrapIntoHtml', () {
      test('inserts bridge after head tag', () {
        final html = injectBridgeBootstrapIntoHtml(
          '<html><head></head><body></body></html>',
          nonce: 'n',
          pubkey: 'abc',
        );
        expect(html, contains('<!-- divine-nostr-bridge -->'));
        expect(html, contains('__divineNostrBridgeInstalled'));
        expect(html, contains("_pubkey: 'abc'"));
      });

      test('includes auto-login in injected HTML', () {
        final html = injectBridgeBootstrapIntoHtml(
          '<html><head></head><body></body></html>',
          nonce: 'n',
          pubkey: 'abc',
          autoLoginScript: "localStorage.setItem('loginType', 'extension');",
        );
        expect(
          html,
          contains("localStorage.setItem('loginType', 'extension')"),
        );
      });

      test('forwards the nonce into the embedded bootstrap script', () {
        final html = injectBridgeBootstrapIntoHtml(
          '<html><head></head><body></body></html>',
          nonce: 'NONCE-XYZ',
          pubkey: 'abc',
        );
        expect(html, contains("const __divineBridgeNonce = 'NONCE-XYZ';"));
      });
    });

    group('webMessageAllowedOriginRules', () {
      test('normalises allowed origins to scheme://host[:port] rules', () {
        expect(
          webMessageAllowedOriginRules(const [
            'https://primal.net',
            'https://app.example.com:8080',
          ]),
          equals(['https://primal.net', 'https://app.example.com:8080']),
        );
      });

      test('strips paths and trailing slashes to the bare origin', () {
        expect(
          webMessageAllowedOriginRules(const ['https://primal.net/app/']),
          equals(['https://primal.net']),
        );
      });

      test('drops entries that cannot form an origin', () {
        expect(
          webMessageAllowedOriginRules(const [
            'https://primal.net',
            'nostrsigner:', // non-http(s) scheme — Uri.origin would throw
            'not a uri at all',
            '', // empty
          ]),
          equals(['https://primal.net']),
        );
      });

      test('drops ws/wss entries without throwing (Uri.origin is http(s) '
          'only)', () {
        // wss:// is valid in remote-sourced allowedOrigins (relay URLs) and
        // passes a naive scheme check, but Uri.origin throws a StateError for
        // any non-http(s) scheme. The rule set must filter these out rather
        // than let the error escape the unawaited attestation chain.
        expect(
          webMessageAllowedOriginRules(const [
            'https://primal.net',
            'wss://relay.example.com',
            'ws://relay.example.com',
          ]),
          equals(['https://primal.net']),
        );
      });

      test('returns empty when no origin can be formed', () {
        expect(
          webMessageAllowedOriginRules(const ['nostrsigner:', 'file:///x']),
          isEmpty,
        );
      });
    });

    group('isAllowedSandboxOrigin', () {
      const allowedOrigins = ['https://primal.net'];

      test('matches a page on an allowed origin', () {
        expect(
          isAllowedSandboxOrigin(
            Uri.parse('https://primal.net/app/feed'),
            allowedOrigins,
          ),
          isTrue,
        );
      });

      test('refuses a page without a web origin instead of throwing', () {
        for (final url in const [
          'data:text/html;charset=utf-8;base64,',
          'about:blank',
          'blob:https://primal.net/6f0c1f2e-0000-4000-8000-000000000000',
          'file:///index.html',
          'https:no-host',
        ]) {
          expect(
            isAllowedSandboxOrigin(Uri.parse(url), allowedOrigins),
            isFalse,
            reason: url,
          );
        }
      });

      test('skips allowed entries without a web origin instead of '
          'throwing', () {
        const mixedOrigins = [
          'wss://relay.example.com',
          'nostrsigner:',
          'https://primal.net',
        ];

        expect(
          isAllowedSandboxOrigin(
            Uri.parse('https://primal.net/app'),
            mixedOrigins,
          ),
          isTrue,
        );
        expect(
          isAllowedSandboxOrigin(
            Uri.parse('wss://relay.example.com'),
            mixedOrigins,
          ),
          isFalse,
        );
      });
    });
  });

  group('sandboxAndroidFileSelector', () {
    late _MockImagePicker picker;

    late Directory pickedDirectory;

    String pickedFile(String name) {
      final file = File('${pickedDirectory.path}/$name')
        ..writeAsStringSync('image bytes');
      return file.path;
    }

    Future<List<String>> selectFiles(
      FileSelectorParams params, {
      SandboxImageMetadataStripper? metadataStripper,
    }) {
      final selection = SandboxImageSelection(
        picker,
        metadataStripper: metadataStripper,
      );
      addTearDown(selection.close);
      return sandboxAndroidFileSelector(params, selection);
    }

    Matcher isUploadCopy(String name) =>
        allOf(endsWith('/$name'), isNot(contains(pickedDirectory.path)));

    setUp(() async {
      picker = _MockImagePicker();
      pickedDirectory = await Directory.systemTemp.createTemp(
        'sandbox_picked_',
      );
      addTearDown(() => pickedDirectory.delete(recursive: true));
    });

    FileSelectorParams params({
      List<String> acceptTypes = const ['image/*'],
      bool isCaptureEnabled = false,
      FileSelectorMode mode = FileSelectorMode.open,
    }) {
      return FileSelectorParams(
        isCaptureEnabled: isCaptureEnabled,
        acceptTypes: acceptTypes,
        mode: mode,
      );
    }

    Future<File> passthroughStripper(File imageFile) async => imageFile;

    for (final mode in [FileSelectorMode.open, FileSelectorMode.openMultiple]) {
      test(
        'returns no URI on native stripping failure in $mode mode',
        () async {
          final directory = await Directory.systemTemp.createTemp(
            'sandbox_image_privacy_',
          );
          const channel = MethodChannel('image_metadata_stripper');
          addTearDown(() async {
            TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
                .setMockMethodCallHandler(channel, null);
            await directory.delete(recursive: true);
          });
          final file = File('${directory.path}/image.jpg');
          final original = img.encodeJpg(img.Image(width: 2, height: 2));
          await file.writeAsBytes(original);
          when(
            () => picker.pickImage(
              source: ImageSource.gallery,
              requestFullMetadata: false,
            ),
          ).thenAnswer((_) async => XFile(file.path));
          when(() => picker.pickMultiImage(requestFullMetadata: false))
              .thenAnswer((_) async => [XFile(file.path)]);
          var nativeCalls = 0;
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
              .setMockMethodCallHandler(channel, (_) async {
                nativeCalls++;
                throw PlatformException(code: 'STRIP_FAILED');
              });

          final result = await selectFiles(
            params(mode: mode),
          );

          expect(nativeCalls, 1);
          expect(result, isEmpty);
          expect(await file.readAsBytes(), original);
        },
      );
    }

    test('returns a file:// URI picked from the gallery', () async {
      when(
        () => picker.pickImage(
          source: ImageSource.gallery,
          requestFullMetadata: false,
        ),
      ).thenAnswer((_) async => XFile(pickedFile('badge.png')));

      final result = await selectFiles(
        params(),
        metadataStripper: passthroughStripper,
      );

      expect(result, [
        allOf(startsWith('file://'), isUploadCopy('image-1.png')),
      ]);
    });

    test('strips image metadata before returning the file URI', () async {
      final strippedPaths = <String>[];
      when(
        () => picker.pickImage(
          source: ImageSource.gallery,
          requestFullMetadata: false,
        ),
      ).thenAnswer((_) async => XFile(pickedFile('badge.png')));

      final result = await selectFiles(
        params(),
        metadataStripper: (imageFile) async {
          strippedPaths.add(imageFile.path);
          return File('/tmp/badge-stripped.jpg');
        },
      );

      expect(strippedPaths, [isUploadCopy('image-1.png')]);
      expect(result, equals(['file:///tmp/badge-stripped.jpg']));
    });

    test('uses the camera when the input requests capture', () async {
      when(
        () => picker.pickImage(
          source: ImageSource.camera,
          requestFullMetadata: false,
        ),
      ).thenAnswer((_) async => XFile(pickedFile('shot.jpg')));

      final result = await selectFiles(
        params(isCaptureEnabled: true),
        metadataStripper: passthroughStripper,
      );

      expect(result, [isUploadCopy('image-1.jpg')]);
      verifyNever(
        () => picker.pickImage(
          source: ImageSource.gallery,
          requestFullMetadata: false,
        ),
      );
    });

    test('returns empty when the user cancels the picker', () async {
      when(
        () => picker.pickImage(
          source: ImageSource.gallery,
          requestFullMetadata: false,
        ),
      ).thenAnswer((_) async => null);

      final result = await selectFiles(
        params(),
        metadataStripper: passthroughStripper,
      );

      expect(result, isEmpty);
    });

    test('picks multiple images in openMultiple mode', () async {
      when(() => picker.pickMultiImage(requestFullMetadata: false)).thenAnswer(
        (_) async => [XFile(pickedFile('a.png')), XFile(pickedFile('b.png'))],
      );

      final result = await selectFiles(
        params(mode: FileSelectorMode.openMultiple),
        metadataStripper: passthroughStripper,
      );

      expect(result, [
        isUploadCopy('image-1.png'),
        isUploadCopy('image-2.png'),
      ]);
    });

    test(
      'uses the camera for openMultiple when capture is requested',
      () async {
        when(
          () => picker.pickImage(
            source: ImageSource.camera,
            requestFullMetadata: false,
          ),
        ).thenAnswer((_) async => XFile(pickedFile('capture.jpg')));

        final result = await selectFiles(
          params(mode: FileSelectorMode.openMultiple, isCaptureEnabled: true),
          metadataStripper: passthroughStripper,
        );

        expect(result, [isUploadCopy('image-1.jpg')]);
        verifyNever(() => picker.pickMultiImage(requestFullMetadata: false));
        verifyNever(
          () => picker.pickImage(
            source: ImageSource.gallery,
            requestFullMetadata: false,
          ),
        );
      },
    );

    test('does not open the picker for save mode', () async {
      final result = await selectFiles(
        params(mode: FileSelectorMode.save),
        metadataStripper: passthroughStripper,
      );

      expect(result, isEmpty);
      verifyNever(
        () => picker.pickImage(
          source: ImageSource.gallery,
          requestFullMetadata: false,
        ),
      );
      verifyNever(
        () => picker.pickImage(
          source: ImageSource.camera,
          requestFullMetadata: false,
        ),
      );
      verifyNever(() => picker.pickMultiImage(requestFullMetadata: false));
    });

    test('does not open the picker for a non-image accept type', () async {
      final result = await selectFiles(
        params(acceptTypes: const ['application/pdf']),
      );

      expect(result, isEmpty);
      verifyNever(
        () => picker.pickImage(
          source: ImageSource.gallery,
          requestFullMetadata: false,
        ),
      );
      verifyNever(
        () => picker.pickImage(
          source: ImageSource.camera,
          requestFullMetadata: false,
        ),
      );
      verifyNever(() => picker.pickMultiImage(requestFullMetadata: false));
    });

    test('falls back to gallery images when no accept type is set', () async {
      when(
        () => picker.pickImage(
          source: ImageSource.gallery,
          requestFullMetadata: false,
        ),
      ).thenAnswer((_) async => XFile(pickedFile('any.webp')));

      final result = await selectFiles(
        params(acceptTypes: const []),
        metadataStripper: passthroughStripper,
      );

      expect(result, [isUploadCopy('image-1.webp')]);
    });

    // Android hands a plain `<input type="file">` (no accept attr) to the
    // selector as `['']`, `['*']`, or `['*/*']` — not `[]`. All mean
    // "accept anything" and must open the picker, not silently no-op.
    for (final anyToken in const ['', '*', '*/*']) {
      test('opens the gallery for the accept-anything token '
          '"$anyToken"', () async {
        when(
          () => picker.pickImage(
            source: ImageSource.gallery,
            requestFullMetadata: false,
          ),
        ).thenAnswer((_) async => XFile(pickedFile('any.png')));

        final result = await selectFiles(
          params(acceptTypes: [anyToken]),
          metadataStripper: passthroughStripper,
        );

        expect(result, [isUploadCopy('image-1.png')]);
      });
    }

    for (final extension in const ['.avif', '.bmp', '.heif', '.tif']) {
      test(
        'opens the gallery for image extension token "$extension"',
        () async {
          when(
            () => picker.pickImage(
              source: ImageSource.gallery,
              requestFullMetadata: false,
            ),
          ).thenAnswer((_) async => XFile(pickedFile('extension-image')));

          final result = await selectFiles(
            params(acceptTypes: [extension]),
            metadataStripper: passthroughStripper,
          );

          expect(result, [isUploadCopy('image-1')]);
        },
      );
    }

    test('returns empty when picking throws', () async {
      when(
        () => picker.pickImage(
          source: ImageSource.gallery,
          requestFullMetadata: false,
        ),
      ).thenThrow(Exception('picker exploded'));

      final result = await selectFiles(
        params(),
        metadataStripper: passthroughStripper,
      );

      expect(result, isEmpty);
    });
  });
}

NostrAppDirectoryEntry _fixtureApp() {
  return NostrAppDirectoryEntry(
    id: 'primal',
    slug: 'primal',
    name: 'Primal',
    tagline: 'Fast Nostr feeds and messages',
    description: 'A vetted Nostr client for timelines and DMs.',
    iconUrl: 'https://cdn.divine.video/primal.png',
    launchUrl: 'https://primal.net/app',
    allowedOrigins: const ['https://primal.net'],
    allowedMethods: const ['getPublicKey', 'getRelays', 'signEvent'],
    allowedSignEventKinds: const [1],
    promptRequiredFor: const ['signEvent'],
    status: 'approved',
    sortOrder: 1,
    createdAt: DateTime.parse('2026-03-24T08:00:00Z'),
    updatedAt: DateTime.parse('2026-03-25T08:00:00Z'),
  );
}

NostrAppDirectoryEntry _fixtureBadgesApp() {
  return NostrAppDirectoryEntry(
    id: 'bundled-badges',
    slug: 'badges',
    name: 'Divine Badges',
    tagline: 'Manage Nostr badge awards',
    description: 'Accept, reject, and issue Divine badges.',
    iconUrl: 'https://badges.divine.video/favicon.ico',
    launchUrl: 'https://badges.divine.video/me',
    allowedOrigins: const ['https://badges.divine.video'],
    allowedNavigationOrigins: const ['https://login.divine.video'],
    allowedMethods: const ['getPublicKey', 'signEvent'],
    allowedSignEventKinds: const [3, 8, 10002, 10008, 30008, 30009],
    promptRequiredFor: const ['signEvent'],
    status: 'approved',
    sortOrder: 15,
    createdAt: DateTime.parse('2026-05-02T00:00:00Z'),
    updatedAt: DateTime.parse('2026-05-02T00:00:00Z'),
  );
}

class _ThrowOnBackgroundColorWebViewPlatform extends WebViewPlatform {
  @override
  PlatformWebViewController createPlatformWebViewController(
    PlatformWebViewControllerCreationParams params,
  ) {
    return _ThrowOnBackgroundColorWebViewController(params);
  }

  @override
  PlatformWebViewWidget createPlatformWebViewWidget(
    PlatformWebViewWidgetCreationParams params,
  ) {
    return _FakeWebViewWidget(params);
  }

  @override
  PlatformWebViewCookieManager createPlatformCookieManager(
    PlatformWebViewCookieManagerCreationParams params,
  ) {
    return _FakeCookieManager(params);
  }

  @override
  PlatformNavigationDelegate createPlatformNavigationDelegate(
    PlatformNavigationDelegateCreationParams params,
  ) {
    return _FakeNavigationDelegate(params);
  }
}

class _FilePanelWebViewPlatform extends _ThrowOnBackgroundColorWebViewPlatform {
  /// iOS sets the sandbox background; macOS never does, so only an iOS test
  /// opts in.
  _FilePanelWebViewPlatform({this.acceptsBackgroundColor = false});

  final bool acceptsBackgroundColor;
  late final _FilePanelWebViewController controller;

  @override
  PlatformWebViewController createPlatformWebViewController(
    PlatformWebViewControllerCreationParams params,
  ) => controller = _FilePanelWebViewController(
    params,
    acceptsBackgroundColor: acceptsBackgroundColor,
  );
}

class _FilePanelWebViewController
    extends _ThrowOnBackgroundColorWebViewController
    implements WebKitWebViewController {
  _FilePanelWebViewController(
    super.params, {
    required this.acceptsBackgroundColor,
  });

  final bool acceptsBackgroundColor;
  int loadRequestCallCount = 0;

  @override
  Future<void> setBackgroundColor(Color color) async {
    if (!acceptsBackgroundColor) await super.setBackgroundColor(color);
  }

  @override
  int get webViewIdentifier => 7;

  @override
  Future<void> loadRequest(LoadRequestParams params) async {
    loadRequestCallCount++;
  }

  @override
  dynamic noSuchMethod(Invocation invocation) => super.noSuchMethod(invocation);
}

class _HistoryAwareWebViewPlatform extends WebViewPlatform {
  _HistoryAwareWebViewPlatform({required this.canGoBackInitially});

  final bool canGoBackInitially;
  late final _HistoryAwareWebViewController controller;

  @override
  PlatformWebViewController createPlatformWebViewController(
    PlatformWebViewControllerCreationParams params,
  ) {
    return controller = _HistoryAwareWebViewController(
      params,
      canGoBackInitially: canGoBackInitially,
    );
  }

  @override
  PlatformWebViewWidget createPlatformWebViewWidget(
    PlatformWebViewWidgetCreationParams params,
  ) {
    return _FakeWebViewWidget(params);
  }

  @override
  PlatformWebViewCookieManager createPlatformCookieManager(
    PlatformWebViewCookieManagerCreationParams params,
  ) {
    return _FakeCookieManager(params);
  }

  @override
  PlatformNavigationDelegate createPlatformNavigationDelegate(
    PlatformNavigationDelegateCreationParams params,
  ) {
    return _FakeNavigationDelegate(params);
  }
}

class _BootstrapAwareWebViewPlatform extends WebViewPlatform {
  late final _BootstrapAwareWebViewController controller;
  _FakeNavigationDelegate? navigationDelegate;

  @override
  PlatformWebViewController createPlatformWebViewController(
    PlatformWebViewControllerCreationParams params,
  ) {
    return controller = _BootstrapAwareWebViewController(params);
  }

  @override
  PlatformWebViewWidget createPlatformWebViewWidget(
    PlatformWebViewWidgetCreationParams params,
  ) {
    return _FakeWebViewWidget(params);
  }

  @override
  PlatformWebViewCookieManager createPlatformCookieManager(
    PlatformWebViewCookieManagerCreationParams params,
  ) {
    return _FakeCookieManager(params);
  }

  @override
  PlatformNavigationDelegate createPlatformNavigationDelegate(
    PlatformNavigationDelegateCreationParams params,
  ) {
    return navigationDelegate = _FakeNavigationDelegate(params);
  }
}

class _ThrowOnBackgroundColorWebViewController
    extends PlatformWebViewController {
  _ThrowOnBackgroundColorWebViewController(super.params)
    : super.implementation();

  @override
  Future<void> setJavaScriptMode(JavaScriptMode javaScriptMode) async {}

  @override
  Future<void> setBackgroundColor(Color color) async {
    throw UnimplementedError('opaque is not implemented on macOS');
  }

  @override
  Future<void> setPlatformNavigationDelegate(
    PlatformNavigationDelegate handler,
  ) async {}

  @override
  Future<void> addJavaScriptChannel(
    JavaScriptChannelParams javaScriptChannelParams,
  ) async {}

  @override
  Future<void> loadRequest(LoadRequestParams params) async {}

  @override
  Future<String?> currentUrl() async => 'https://primal.net/app';
}

class _HistoryAwareWebViewController extends PlatformWebViewController {
  _HistoryAwareWebViewController(
    super.params, {
    required this.canGoBackInitially,
  }) : super.implementation();

  final bool canGoBackInitially;
  int goBackCallCount = 0;

  @override
  Future<void> setJavaScriptMode(JavaScriptMode javaScriptMode) async {}

  @override
  Future<void> setBackgroundColor(Color color) async {}

  @override
  Future<void> setPlatformNavigationDelegate(
    PlatformNavigationDelegate handler,
  ) async {}

  @override
  Future<void> addJavaScriptChannel(
    JavaScriptChannelParams javaScriptChannelParams,
  ) async {}

  @override
  Future<void> loadRequest(LoadRequestParams params) async {}

  @override
  Future<String?> currentUrl() async => 'https://primal.net/app';

  @override
  Future<bool> canGoBack() async => canGoBackInitially;

  @override
  Future<void> goBack() async {
    goBackCallCount += 1;
  }
}

class _BootstrapAwareWebViewController extends PlatformWebViewController {
  _BootstrapAwareWebViewController(super.params) : super.implementation();

  int loadRequestCallCount = 0;
  final loadedHtml = <String>[];

  @override
  Future<void> setJavaScriptMode(JavaScriptMode javaScriptMode) async {}

  @override
  Future<void> setBackgroundColor(Color color) async {}

  @override
  Future<void> setPlatformNavigationDelegate(
    PlatformNavigationDelegate handler,
  ) async {}

  @override
  Future<void> addJavaScriptChannel(
    JavaScriptChannelParams javaScriptChannelParams,
  ) async {}

  @override
  Future<void> loadRequest(LoadRequestParams params) async {
    loadRequestCallCount += 1;
  }

  @override
  Future<void> loadHtmlString(String html, {String? baseUrl}) async {
    loadedHtml.add(html);
  }

  @override
  Future<String?> currentUrl() async => 'https://primal.net/app';
}

class _FakeCookieManager extends PlatformWebViewCookieManager {
  _FakeCookieManager(super.params) : super.implementation();
}

class _FakeWebViewWidget extends PlatformWebViewWidget {
  _FakeWebViewWidget(super.params) : super.implementation();

  @override
  Widget build(BuildContext context) => const SizedBox.shrink();
}

class _FakeNavigationDelegate extends PlatformNavigationDelegate {
  _FakeNavigationDelegate(super.params) : super.implementation();

  NavigationRequestCallback? onNavigationRequest;
  PageEventCallback? onPageFinished;

  @override
  Future<void> setOnNavigationRequest(
    NavigationRequestCallback onNavigationRequest,
  ) async {
    this.onNavigationRequest = onNavigationRequest;
  }

  @override
  Future<void> setOnPageFinished(PageEventCallback onPageFinished) async {
    this.onPageFinished = onPageFinished;
  }

  @override
  Future<void> setOnPageStarted(PageEventCallback onPageStarted) async {}

  @override
  Future<void> setOnProgress(ProgressCallback onProgress) async {}

  @override
  Future<void> setOnWebResourceError(
    WebResourceErrorCallback onWebResourceError,
  ) async {}

  @override
  Future<void> setOnUrlChange(UrlChangeCallback onUrlChange) async {}

  @override
  Future<void> setOnHttpAuthRequest(HttpAuthRequestCallback handler) async {}
}

class _FakeAuthProvider implements BridgeAuthProvider {
  @override
  String? get currentPublicKeyHex => 'f' * 64;

  @override
  List<BridgeRelay> get userRelays => const [];

  @override
  Future<BridgeSignedEvent?> createAndSignEvent({
    required int kind,
    required String content,
    required List<List<String>> tags,
    int? createdAt,
  }) async {
    final event = Event('f' * 64, kind, tags, content, createdAt: createdAt);
    return BridgeSignedEvent(json: event.toJson());
  }
}

class _ThrowingBridgeService extends NostrAppBridgeService {
  _ThrowingBridgeService(SharedPreferences sharedPreferences)
    : super(
        authProvider: _FakeAuthProvider(),
        policy: NostrAppBridgePolicy(
          grantStore: NostrAppGrantStore(sharedPreferences: sharedPreferences),
          currentUserPubkey: 'f' * 64,
        ),
        signerFactory: _FakeNostrSigner.new,
      );

  @override
  Future<BridgeResult> handleRequest({
    required NostrAppDirectoryEntry app,
    required Uri origin,
    required String method,
    required Map<String, dynamic> args,
    BridgePermissionPrompter? promptForPermission,
  }) async {
    throw StateError('secret internal failure');
  }
}

class _FakeNostrSigner implements NostrSigner {
  @override
  void close() {}

  @override
  Future<String?> decrypt(String pubkey, String ciphertext) async => null;

  @override
  Future<String?> encrypt(String pubkey, String plaintext) async => null;

  @override
  Future<String?> getPublicKey() async => 'f' * 64;

  @override
  Future<Map<dynamic, dynamic>?> getRelays() async => null;

  @override
  Future<String?> nip44Decrypt(String pubkey, String ciphertext) async => null;

  @override
  Future<String?> nip44Encrypt(String pubkey, String plaintext) async => null;

  @override
  Future<Event?> signEvent(Event event) async => event;
}
