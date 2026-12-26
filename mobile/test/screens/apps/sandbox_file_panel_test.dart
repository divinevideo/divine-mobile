import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/screens/apps/sandbox_file_panel.dart';
import 'package:openvine/screens/apps/sandbox_image_selection.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  group(SandboxFilePanel, () {
    const baseChannel = MethodChannel(SandboxFilePanel.channelName);
    const codec = StandardMethodCodec();
    const webViewId = 7;
    late List<MethodCall> nativeCalls;
    late Object? Function(MethodCall call) nativeReply;

    TestDefaultBinaryMessenger messenger() =>
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;

    setUp(() {
      nativeCalls = <MethodCall>[];
      nativeReply = (_) => 'picker';
      messenger().setMockMethodCallHandler(baseChannel, (call) async {
        nativeCalls.add(call);
        return nativeReply(call);
      });
    });

    tearDown(() {
      messenger()
        ..setMockMethodCallHandler(baseChannel, null)
        ..setMockMethodCallHandler(
          const MethodChannel('${SandboxFilePanel.channelName}/$webViewId'),
          null,
        );
    });

    Future<Object?> openPanelFromNative(Map<String, Object?> arguments) async {
      ByteData? reply;
      await messenger().handlePlatformMessage(
        '${SandboxFilePanel.channelName}/$webViewId',
        codec.encodeMethodCall(MethodCall('openPanel', arguments)),
        (data) => reply = data,
      );
      return reply == null ? null : codec.decodeEnvelope(reply!);
    }

    SandboxFilePanel panel({
      Future<List<String>> Function(SandboxOpenPanelRequest request)?
      selectFiles,
    }) => SandboxFilePanel(
      webViewId: webViewId,
      selectFiles: selectFiles ?? (_) async => const <String>[],
    );

    group('attach', () {
      test('asks native to take over its web view file inputs', () async {
        final mode = await panel().attach();

        expect(mode, SandboxFilePanelMode.picker);
        expect(nativeCalls, hasLength(1));
        expect(nativeCalls.single.method, 'attach');
        expect(nativeCalls.single.arguments, {'webViewId': webViewId});
      });

      test('reports unsupported when iOS has no open-panel hook', () async {
        nativeReply = (_) => 'unsupported';

        expect(await panel().attach(), SandboxFilePanelMode.unsupported);
      });

      test('reports unavailable when native finds no web view', () async {
        nativeReply = (_) => throw PlatformException(code: 'WEBVIEW_NOT_FOUND');

        expect(await panel().attach(), SandboxFilePanelMode.unavailable);
      });

      test('reports unavailable when no native handler exists', () async {
        messenger().setMockMethodCallHandler(baseChannel, null);

        expect(await panel().attach(), SandboxFilePanelMode.unavailable);
      });
    });

    group('openPanel', () {
      test('answers native with the selected file paths', () async {
        await panel(
          selectFiles: (_) async => const ['/tmp/a.jpg', '/tmp/b.jpg'],
        ).attach();

        final reply = await openPanelFromNative(const {
          'allowsMultipleSelection': true,
          'allowsDirectories': false,
        });

        expect(reply, equals(['/tmp/a.jpg', '/tmp/b.jpg']));
      });

      test('passes the panel flags to the selector', () async {
        SandboxOpenPanelRequest? received;
        await panel(
          selectFiles: (request) async {
            received = request;
            return const <String>[];
          },
        ).attach();

        await openPanelFromNative(const {
          'allowsMultipleSelection': true,
          'allowsDirectories': true,
        });

        expect(received, isNotNull);
        expect(received!.allowsMultipleSelection, isTrue);
        expect(received!.allowsDirectories, isTrue);
      });

      test('stops answering once detached', () async {
        var selections = 0;
        final filePanel = panel(
          selectFiles: (_) async {
            selections++;
            return const ['/tmp/a.jpg'];
          },
        );
        await filePanel.attach();
        expect(
          await openPanelFromNative(const {}),
          equals(['/tmp/a.jpg']),
        );

        await filePanel.detach();
        final reply = await openPanelFromNative(const {});

        expect(reply, isNull);
        expect(selections, 1);
        expect(nativeCalls.last.method, 'detach');
        expect(nativeCalls.last.arguments, {'webViewId': webViewId});
      });
    });
  });
}
