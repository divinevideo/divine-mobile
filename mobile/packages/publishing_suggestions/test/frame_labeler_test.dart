import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:publishing_suggestions/publishing_suggestions.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  const channel = MethodChannel('publishing_suggestions_labels_test');
  final messenger =
      TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
  final labeler = FrameLabeler(channel: channel);
  final frame = Uint8List.fromList([1, 2, 3]);
  tearDown(() => messenger.setMockMethodCallHandler(channel, null));

  group(FrameLabeler, () {
    test('sends the frames and reads every well-formed label', () async {
      messenger.setMockMethodCallHandler(channel, (call) async {
        expect(call.method, 'labels');
        expect(call.arguments, {
          'frames': [frame],
        });
        return [
          {'label': 'dog', 'confidence': 0.9},
          {'label': 'Pet', 'confidence': 1},
          {'label': 'no confidence'},
          'not a map',
        ];
      });

      final labels = await labeler.label([frame]);

      expect(
        labels.map((label) => (label.label, label.confidence)),
        [('dog', 0.9), ('Pet', 1.0)],
      );
    });

    test('asks nothing for no frames', () async {
      var asked = false;
      messenger.setMockMethodCallHandler(channel, (_) async {
        asked = true;
        return const <Object?>[];
      });

      expect(await labeler.label(const []), isEmpty);
      expect(asked, isFalse);
    });

    test('labels nothing when the platform answers nothing', () async {
      messenger.setMockMethodCallHandler(channel, (_) async => null);

      expect(await labeler.label([frame]), isEmpty);
    });

    test('labels nothing where the platform cannot', () async {
      expect(await labeler.label([frame]), isEmpty);

      messenger.setMockMethodCallHandler(
        channel,
        (_) async => throw PlatformException(code: 'unavailable'),
      );
      expect(await labeler.label([frame]), isEmpty);
    });
  });
}
