// ABOUTME: Tests for the sentence that marks a group rename. The name comes
// ABOUTME: from any member's client, so it must show as plain one-line text.

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/screens/inbox/dm_display_text.dart';
import 'package:openvine/screens/inbox/widgets/dm_group_rename_notice.dart';

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));

  String renamedByYou(String name) =>
      dmGroupRenameText(l10n, name: name, isMine: true);

  group('dmGroupRenameText', () {
    group('an ordinary name', () {
      test('shows "Pier crew" as it is', () {
        expect(
          renamedByYou('Pier crew'),
          equals(l10n.inboxGroupRenamedByYou('Pier crew')),
        );
      });

      test('keeps accents and an emoji joined by zero-width joiners', () {
        const name = 'Café 👩\u200D👩\u200D👧';

        expect(renamedByYou(name), equals(l10n.inboxGroupRenamedByYou(name)));
      });
    });

    group('line breaks', () {
      test('cannot start a second line that reads as your own rename', () {
        final forged = 'x”\n${l10n.inboxGroupRenamedByYou('Pier crew')}';

        final text = dmGroupRenameText(
          l10n,
          name: forged,
          isMine: false,
          senderName: 'Bob',
        );

        expect(text, isNot(contains('\n')));
        expect(
          text,
          equals(
            l10n.inboxGroupRenamedBy(
              'Bob',
              'x” ${l10n.inboxGroupRenamedByYou('Pier crew')}',
            ),
          ),
        );
      });

      for (final (label, lineBreak) in const [
        ('CR LF', '\r\n'),
        ('LF', '\n'),
        ('CR', '\r'),
        ('a vertical tab', '\u000B'),
        ('a form feed', '\u000C'),
        ('NEL', '\u0085'),
        ('a line separator', '\u2028'),
        ('a paragraph separator', '\u2029'),
      ]) {
        test('turns $label into one space', () {
          expect(
            renamedByYou('Pier${lineBreak}crew'),
            equals(l10n.inboxGroupRenamedByYou('Pier crew')),
          );
        });
      }

      test('turns a run of line breaks into one space', () {
        expect(
          renamedByYou('Pier\n\r\n\u2028crew'),
          equals(l10n.inboxGroupRenamedByYou('Pier crew')),
        );
      });
    });

    group('bidi controls', () {
      // An unclosed override reverses the sentence's text after the name.
      for (final control in const [
        0x202A,
        0x202B,
        0x202C,
        0x202D,
        0x202E,
        0x2066,
        0x2067,
        0x2068,
        0x2069,
        0x200E,
        0x200F,
        0x061C,
      ]) {
        final code = control.toRadixString(16).toUpperCase().padLeft(4, '0');
        test('drops U+$code', () {
          final text = renamedByYou(
            'Pier${String.fromCharCode(control)} crew',
          );

          expect(text, isNot(contains(String.fromCharCode(control))));
          expect(text, equals(l10n.inboxGroupRenamedByYou('Pier crew')));
        });
      }
    });

    group('combining marks', () {
      test('keeps at most two on a letter', () {
        final zalgo = 'P${'\u0301' * 40}ier crew';

        expect(
          renamedByYou(zalgo),
          equals(l10n.inboxGroupRenamedByYou('P\u0301\u0301ier crew')),
        );
      });

      // Each control the name loses would otherwise have let two more through.
      test('keeps the cap when bidi controls split the marks', () {
        final split = 'P${'\u0301\u0301\u202C' * 20}ier crew';

        expect(
          renamedByYou(split),
          equals(l10n.inboxGroupRenamedByYou('P\u0301\u0301ier crew')),
        );
      });
    });

    group('length', () {
      test('shows no more of a long name than an inbox preview shows', () {
        final prefix = 'a' * dmPreviewDisplayCodeUnits;

        expect(
          renamedByYou('${prefix}hidden suffix'),
          equals(l10n.inboxGroupRenamedByYou(prefix)),
        );
      });
    });

    group('malformed text', () {
      // An unpaired surrogate crashes the paragraph builder during layout.
      test('replaces an unpaired surrogate', () {
        final name = 'Pier${String.fromCharCode(0xD83D)} crew';

        expect(
          renamedByYou(name),
          equals(l10n.inboxGroupRenamedByYou('Pier\uFFFD crew')),
        );
      });
    });

    // A display name is whatever its owner chose, like the group name.
    group("the sender's name", () {
      String renamedBy(String senderName) => dmGroupRenameText(
        l10n,
        name: 'Pier crew',
        isMine: false,
        senderName: senderName,
      );

      test('cannot start a second line that reads as your own rename', () {
        final forged = '${l10n.inboxGroupRenamedBy('Eve', 'Support')}\nYou';

        final text = renamedBy(forged);

        expect(text, isNot(contains('\n')));
        expect(
          text,
          equals(
            l10n.inboxGroupRenamedBy(
              '${l10n.inboxGroupRenamedBy('Eve', 'Support')} You',
              'Pier crew',
            ),
          ),
        );
      });

      test('drops U+202E', () {
        final text = renamedBy('Eve\u202E');

        expect(text, isNot(contains('\u202E')));
        expect(text, equals(l10n.inboxGroupRenamedBy('Eve', 'Pier crew')));
      });

      for (final (label, senderName) in const [
        ('bidi controls', '\u202E\u2067\u200F'),
        ('line breaks', '\r\n\u2028\u0085'),
      ]) {
        test('names no sender when it is only $label', () {
          expect(
            renamedBy(senderName),
            equals(l10n.inboxGroupRenamed('Pier crew')),
          );
        });
      }
    });
  });
}
