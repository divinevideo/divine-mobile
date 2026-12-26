// ABOUTME: Tests for copyWalletValue reporting a wallet copy the platform
// ABOUTME: refused, so a bearer token or invoice is never shown as copied

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:openvine/features/wallet/copy_wallet_value.dart';
import 'package:openvine/l10n/l10n.dart';

void main() {
  group('copyWalletValue', () {
    void mockClipboard({required bool accepts}) {
      String? clipboard;
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
          .setMockMethodCallHandler(SystemChannels.platform, (call) async {
            switch (call.method) {
              case 'Clipboard.setData':
                if (accepts) {
                  clipboard = (call.arguments as Map)['text'] as String;
                }
                return null;
              case 'Clipboard.getData':
                return clipboard == null ? null : {'text': clipboard};
            }
            return null;
          });
      addTearDown(
        () => TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
            .setMockMethodCallHandler(SystemChannels.platform, null),
      );
    }

    Future<void> pumpAndCopy(WidgetTester tester) async {
      await tester.pumpWidget(
        MaterialApp(
          localizationsDelegates: appLocalizationsDelegates,
          supportedLocales: AppLocalizations.supportedLocales,
          home: Scaffold(
            body: Builder(
              builder: (context) => TextButton(
                onPressed: () => copyWalletValue(
                  context,
                  'cashuB_token',
                  successMessage: 'Copied',
                ),
                child: const Text('copy'),
              ),
            ),
          ),
        ),
      );
      await tester.tap(find.text('copy'));
      await tester.pumpAndSettle();
    }

    testWidgets('reports a copy the clipboard refused', (tester) async {
      mockClipboard(accepts: false);

      await pumpAndCopy(tester);

      expect(find.text('Copied'), findsNothing);
      expect(find.text('Wallet operation failed'), findsOneWidget);
    });

    testWidgets('confirms a copy the clipboard kept', (tester) async {
      mockClipboard(accepts: true);

      await pumpAndCopy(tester);

      expect(find.text('Copied'), findsOneWidget);
      expect(find.text('Wallet operation failed'), findsNothing);
    });
  });
}
