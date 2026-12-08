// ABOUTME: Recap estimates and exact-one headings respect each locale's grammar.

import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/intl.dart' show NumberFormat;
import 'package:openvine/l10n/l10n.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  group('recap localization', () {
    test('every locale owns the estimate marker and formatted count', () {
      for (final file in Directory('lib/l10n').listSync().whereType<File>()) {
        if (!file.path.endsWith('.arb')) continue;
        final arb = jsonDecode(file.readAsStringSync()) as Map<String, dynamic>;
        expect(
          arb['yearInReviewApproximateValue'],
          contains('{count}'),
          reason: file.path,
        );
      }
    });

    for (final locale in ['en', 'ar', 'ur']) {
      test('$locale keeps the approximation marker, including for zero', () {
        final l10n = lookupAppLocalizations(Locale(locale));
        for (final count in ['400', '0']) {
          expect(
            l10n.yearInReviewApproximateValue(count),
            locale == 'en' ? '≈$count' : '$count≈',
          );
        }
      });
    }

    for (final locale in ['ar', 'ur']) {
      test(
        '$locale paints the approximation marker before the numeric run',
        () {
          const count = '400';
          final l10n = lookupAppLocalizations(Locale(locale));
          final text = l10n.yearInReviewApproximateValue(count);
          final painter = TextPainter(
            text: TextSpan(text: text, style: const TextStyle(fontSize: 20)),
            textDirection: TextDirection.rtl,
          )..layout();
          addTearDown(painter.dispose);
          final marker = painter
              .getBoxesForSelection(
                const TextSelection(
                  baseOffset: count.length,
                  extentOffset: count.length + 1,
                ),
              )
              .single;
          final number = painter
              .getBoxesForSelection(
                const TextSelection(baseOffset: 0, extentOffset: count.length),
              )
              .single;
          expect(marker.left, lessThan(number.left));
        },
      );
    }

    const singulars = {
      'fr': 'Ma vidéo avec le plus de J’aime',
      'es': 'Mi video con más me gusta',
      'it': 'Il mio video con più Mi piace',
      'pt': 'Meu vídeo com mais curtidas',
      'ro': 'Clipul meu cu cele mai multe aprecieri',
      'pl': 'Mój film z największą liczbą polubień',
      'ar': 'الفيديو الأكثر إعجابًا من فيديوهاتي',
    };
    test('Filipino retains its numbered noun for every count', () {
      final l10n = lookupAppLocalizations(const Locale('fil'));
      for (final count in [0, 1, 2, 3, 10]) {
        expect(l10n.yearInReviewTopVideos(count), contains('$count'));
      }
    });

    for (final entry in singulars.entries) {
      test(
        '${entry.key} has an exact-one heading and retains other counts',
        () {
          final l10n = lookupAppLocalizations(Locale(entry.key));
          expect(l10n.yearInReviewTopVideos(1), entry.value);
          for (final count in [0, 2, 10]) {
            expect(
              l10n.yearInReviewTopVideos(count),
              contains(NumberFormat.decimalPattern(entry.key).format(count)),
            );
          }
        },
      );
    }
  });
}
