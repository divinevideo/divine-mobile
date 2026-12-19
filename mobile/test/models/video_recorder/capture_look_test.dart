import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/models/video_editor/editor_filter_category.dart';
import 'package:openvine/models/video_recorder/capture_look.dart';

void main() {
  group(CaptureLook, () {
    group('fromJson', () {
      test('restores the values toJson wrote', () {
        const look = CaptureLook(
          contrast: 0.1,
          saturation: -0.25,
          sharpness: 0.4,
        );

        expect(CaptureLook.fromJson(look.toJson()), look);
      });

      test('restores the filter toJson wrote', () {
        const look = CaptureLook(filter: 'Clarendon', contrast: 0.2);

        expect(look.toJson()[CaptureLook.filterKey], 'Clarendon');
        expect(CaptureLook.fromJson(look.toJson()), look);
      });

      test('drops a filter the picker does not offer', () {
        expect(
          CaptureLook.fromJson(const {
            CaptureLook.filterKey: 'Gone',
            'contrast': 0.1,
          }),
          const CaptureLook(contrast: 0.1),
        );
        expect(
          CaptureLook.fromJson(const {CaptureLook.filterKey: 'Gone'}),
          isNull,
        );
      });

      test('reads a look that changes nothing as none', () {
        expect(CaptureLook.fromJson(const CaptureLook().toJson()), isNull);
        expect(CaptureLook.fromJson('not-a-map'), isNull);
      });

      test('reads whole numbers and skips values of another type', () {
        expect(
          CaptureLook.fromJson(const {'contrast': 1, 'saturation': 'high'}),
          const CaptureLook(contrast: 1),
        );
      });
    });

    group('adjustValues', () {
      test('lists only the values that are set, as Adjust kinds', () {
        const look = CaptureLook(sharpness: 0.5, contrast: -0.1);

        expect(look.adjustValues, {
          CaptureLook.contrastKind: -0.1,
          CaptureLook.sharpnessKind: 0.5,
        });
      });

      test('names a kind the editor Adjust sliders know', () {
        for (final kind in [
          CaptureLook.contrastKind,
          CaptureLook.saturationKind,
          CaptureLook.sharpnessKind,
        ]) {
          expect(CaptureLook.adjustmentOf(kind).id, kind);
        }
      });
    });

    group('isNeutral', () {
      test('is false for a look with only a filter', () {
        expect(const CaptureLook().isNeutral, isTrue);
        expect(const CaptureLook(filter: 'Clarendon').isNeutral, isFalse);
      });
    });

    group('adjustLook', () {
      test('is the look without its filter', () {
        const look = CaptureLook(filter: 'Clarendon', saturation: 0.2);

        expect(look.adjustLook, const CaptureLook(saturation: 0.2));
      });

      test('is null when the look sets nothing but a filter', () {
        expect(const CaptureLook(filter: 'Clarendon').adjustLook, isNull);
      });
    });

    group('previewMatrix', () {
      test('is null while no filter, contrast or saturation is set', () {
        expect(const CaptureLook().previewMatrix, isNull);
        expect(const CaptureLook(sharpness: 1).previewMatrix, isNull);
      });

      test('turns the picture grey for a black and white filter', () {
        final name = EditorFilterCategory.blackAndWhite.filters.first.name;
        final matrix = CaptureLook(filter: name).previewMatrix!;

        final (r, g, b) = _apply(matrix, (255, 0, 0));

        expect(g, closeTo(r, 1));
        expect(b, closeTo(r, 1));
      });

      test('composes a filter with an Adjust value', () {
        final name = EditorFilterCategory.blackAndWhite.filters.first.name;
        final filtered = CaptureLook(filter: name).previewMatrix!;
        final brighter = CaptureLook(
          filter: name,
          contrast: 0.5,
        ).previewMatrix!;

        expect(
          _apply(brighter, (200, 200, 200)).$1,
          greaterThan(_apply(filtered, (200, 200, 200)).$1),
        );
      });

      test('lowering saturation pulls a pure red towards grey', () {
        final matrix = const CaptureLook(saturation: -0.3).previewMatrix!;

        final (r, g, b) = _apply(matrix, (255, 0, 0));

        expect(r, lessThan(255));
        expect(g, greaterThan(0));
        expect(b, greaterThan(0));
      });

      test('raising contrast spreads light and dark greys apart', () {
        final matrix = const CaptureLook(contrast: 0.3).previewMatrix!;

        expect(_apply(matrix, (200, 200, 200)).$1, greaterThan(200));
        expect(_apply(matrix, (50, 50, 50)).$1, lessThan(50));
      });
    });

    group('withFilter', () {
      test('sets and clears the filter and keeps the Adjust values', () {
        const look = CaptureLook(contrast: 0.1);

        final filtered = look.withFilter('Clarendon');

        expect(filtered, const CaptureLook(filter: 'Clarendon', contrast: 0.1));
        expect(filtered.withFilter(null), look);
      });

      test('keeps the filter through copyWith', () {
        expect(
          const CaptureLook(filter: 'Clarendon').copyWith(contrast: 0.3),
          const CaptureLook(filter: 'Clarendon', contrast: 0.3),
        );
      });
    });

    group('filterChoices', () {
      test('offers no filter first, then every filter most used first', () {
        expect(CaptureLook.filterChoices, [
          null,
          for (final filter in EditorFilterCategory.byPopularity) filter.name,
        ]);
      });
    });

    group('withFilterStep', () {
      final filters = EditorFilterCategory.byPopularity;

      test('moves to the next and the previous filter, most used first', () {
        final second = CaptureLook(filter: filters[1].name);

        expect(second.withFilterStep(1).filter, filters[2].name);
        expect(second.withFilterStep(-1).filter, filters.first.name);
        expect(filters.first.name, 'Clarendon');
      });

      test('runs round through no filter at both ends', () {
        const none = CaptureLook(contrast: 0.1);

        expect(none.withFilterStep(1).filter, filters.first.name);
        expect(none.withFilterStep(-1).filter, filters.last.name);
        expect(
          CaptureLook(filter: filters.last.name).withFilterStep(1).filter,
          isNull,
        );
        expect(none.withFilterStep(1).contrast, 0.1);
      });
    });

    group('withValue', () {
      test('sets the value of one Adjust kind', () {
        const look = CaptureLook(contrast: 0.1);

        final changed = look.withValue(CaptureLook.saturationKind, -0.2);

        expect(changed, const CaptureLook(contrast: 0.1, saturation: -0.2));
        expect(changed.valueOf(CaptureLook.saturationKind), -0.2);
      });

      test('leaves the look alone for a kind it cannot set', () {
        const look = CaptureLook(contrast: 0.1);

        expect(look.withValue('brightness', 0.3), look);
        expect(look.valueOf('brightness'), 0);
      });
    });
  });
}

/// [rgb] through a 4x5 colour [matrix] whose offsets are in 0-255, as
/// `ColorFilter.matrix` applies it.
(double, double, double) _apply(List<double> matrix, (int, int, int) rgb) {
  final (r, g, b) = rgb;
  double row(int i) =>
      matrix[i * 5] * r +
      matrix[i * 5 + 1] * g +
      matrix[i * 5 + 2] * b +
      matrix[i * 5 + 3] * 255 +
      matrix[i * 5 + 4];
  return (row(0), row(1), row(2));
}
