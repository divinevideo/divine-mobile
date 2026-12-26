import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/models/video_editor/date_stamp.dart';
import 'package:openvine/models/video_editor/effect_setting.dart';

void main() {
  group(EffectSliderSetting, () {
    const share = EffectSliderSetting(
      key: 'size',
      label: EffectSettingLabel.size,
      group: EffectSettingGroup.look,
      defaultValue: 0.5,
      min: 0.2,
    );

    group('read', () {
      test('falls back to the default for a missing or unreadable '
          'param', () {
        expect(share.read(null), 0.5);
        expect(share.read('big'), 0.5);
      });

      test('brings a param into range', () {
        expect(share.read(9), 1.0);
        expect(share.read(0), 0.2);
      });
    });

    group('unit', () {
      test('stores a count as a whole number', () {
        const count = EffectSliderSetting(
          key: 'count',
          label: EffectSettingLabel.count,
          group: EffectSettingGroup.look,
          defaultValue: 3,
          min: 1,
          max: 5,
          unit: EffectSliderUnit.count,
        );

        expect(count.paramOf(3.6), 4);
        expect(count.valueOf(2), 2.0);
      });

      test('stores seconds as whole microseconds', () {
        const seconds = EffectSliderSetting(
          key: 'hitUs',
          label: EffectSettingLabel.duration,
          group: EffectSettingGroup.timing,
          defaultValue: 0.5,
          min: 0.2,
          max: 3,
          unit: EffectSliderUnit.seconds,
        );

        expect(seconds.defaultParam, 500000);
        expect(seconds.paramOf(0.2 + 3 * 0.1), 500000);
        expect(seconds.valueOf(1200000), 1.2);
        expect(seconds.read(10000000), 3000000);
      });
    });
  });

  group(EffectColorSetting, () {
    const color = EffectColorSetting(
      key: 'color',
      label: EffectSettingLabel.color,
      group: EffectSettingGroup.look,
      defaultColor: 0xFF4CBFFF,
    );

    test('reads a colour, or its own for anything else', () {
      expect(color.read(0xFF00FF00), 0xFF00FF00);
      expect(color.read(null), 0xFF4CBFFF);
      expect(color.read('green'), 0xFF4CBFFF);
    });
  });

  group(EffectToggleSetting, () {
    const toggle = EffectToggleSetting(
      key: 'repeat',
      label: EffectSettingLabel.repeat,
      group: EffectSettingGroup.timing,
      defaultValue: true,
    );

    test('reads a switch, or its default for anything else', () {
      expect(toggle.read(false), isFalse);
      expect(toggle.read(0), isTrue);
    });
  });

  group(EffectChoiceSetting, () {
    const choice = EffectChoiceSetting(
      key: 'tiles',
      label: EffectSettingLabel.count,
      group: EffectSettingGroup.look,
      choices: [
        (value: 2, label: EffectSettingLabel.count),
        (value: 3, label: EffectSettingLabel.count),
      ],
      defaultValue: 2,
    );

    test('reads one of its options, or its default for any other', () {
      expect(choice.read(3), 3);
      expect(choice.read(3.2), 3);
      expect(choice.read(7), 2);
    });
  });

  group(EffectShuffleSetting, () {
    const shuffle = EffectShuffleSetting(
      key: 'seed',
      label: EffectSettingLabel.shuffle,
      group: EffectSettingGroup.look,
    );

    test('reads a seed, with the default arrangement for none', () {
      expect(shuffle.read(42), 42);
      expect(shuffle.read(null), 0);
    });
  });

  group(EffectDateSetting, () {
    const date = EffectDateSetting(
      key: 'date',
      label: EffectSettingLabel.date,
      group: EffectSettingGroup.look,
    );

    test('reads a day, with none for anything that is not one', () {
      expect(date.read(20261202), 20261202);
      expect(date.read(19981224.0), 19981224);
      expect(date.read(20260230), 0);
      expect(date.read(18991231), 0);
      expect(date.read('20261202'), 0);
      expect(date.read(null), 0);
      expect(date.defaultParam, 0);
    });
  });

  group(EffectDateFormatSetting, () {
    const format = EffectDateFormatSetting(
      key: 'dateFormat',
      label: EffectSettingLabel.dateFormat,
      group: EffectSettingGroup.look,
    );

    test('reads a layout, or the first for any other', () {
      expect(format.read(DateStampLayout.monthDayYearSlashes.index), 3);
      expect(format.read(DateStampLayout.values.length), 0);
      expect(format.read(-1), 0);
      expect(format.read(null), 0);
    });
  });

  group(EffectTimeSetting, () {
    const time = EffectTimeSetting(
      key: 'time',
      label: EffectSettingLabel.time,
      group: EffectSettingGroup.look,
    );

    test('reads a time of day in whole seconds, with midnight for anything '
        'that is not one', () {
      expect(time.read(51785), 51785);
      expect(time.read(3600.4), 3600);
      expect(time.read(86399), 86399);
      expect(time.read(86400), 0);
      expect(time.read(-1), 0);
      expect(time.read(double.nan), 0);
      expect(time.read('3600'), 0);
      expect(time.read(null), 0);
      expect(time.defaultParam, 0);
    });
  });

  group(EffectEmojiSetting, () {
    const emoji = EffectEmojiSetting(
      key: 'emoji',
      label: EffectSettingLabel.emoji,
    );

    test('reads an emoji and its picture, as JSON gives them back', () {
      expect(
        emoji.read(<String, dynamic>{'text': '🍕', 'image': 'iVBORw0KGgo='}),
        {'text': '🍕', 'image': 'iVBORw0KGgo='},
      );
    });

    test('drops an empty or unreadable picture but keeps the emoji', () {
      expect(emoji.read({'text': '🍕', 'image': ''}), {'text': '🍕'});
      expect(emoji.read({'text': '🍕', 'image': 12}), {'text': '🍕'});
    });

    test('falls back to the default for a value without an emoji', () {
      for (final param in [
        null,
        '🍕',
        42,
        <String, Object>{'image': 'iVBORw0KGgo='},
        <String, Object>{'text': ''},
      ]) {
        expect(emoji.read(param), emoji.defaultParam, reason: '$param');
      }
    });

    test('reads the text of a stored value, or the default emoji', () {
      expect(
        EffectEmojiSetting.textOf(EffectEmojiSetting.valueOf('🌸')),
        '🌸',
      );
      expect(
        EffectEmojiSetting.textOf(<String, dynamic>{'text': '🔥'}),
        '🔥',
      );
      expect(EffectEmojiSetting.textOf(7), EffectEmojiSetting.defaultEmoji);
    });
  });

  group('isShown', () {
    test('shows always without a condition, and otherwise as it says', () {
      const always = EffectShuffleSetting(
        key: 'seed',
        label: EffectSettingLabel.shuffle,
        group: EffectSettingGroup.look,
      );
      const offBeat = EffectToggleSetting(
        key: 'repeat',
        label: EffectSettingLabel.repeat,
        group: EffectSettingGroup.timing,
        defaultValue: true,
        shownWhen: _whenNotOnBeat,
      );

      expect(always.isShown(const {}, onBeat: true), isTrue);
      expect(offBeat.isShown(const {}, onBeat: false), isTrue);
      expect(offBeat.isShown(const {}, onBeat: true), isFalse);
    });
  });
}

bool _whenNotOnBeat(EffectSettingValues values, {required bool onBeat}) =>
    !onBeat;
