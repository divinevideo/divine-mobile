// ABOUTME: Tests the New series form's cubit: a series needs a name, and its
// ABOUTME: name and description are handed back trimmed.

import 'package:bloc_test/bloc_test.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/blocs/video_series_picker/new_video_series_form_cubit.dart';
import 'package:openvine/models/video_series_selection.dart';

void main() {
  group(NewVideoSeriesFormCubit, () {
    group('series', () {
      test('is null while the name is blank', () {
        final form = NewVideoSeriesFormCubit()..descriptionChanged('About');
        addTearDown(form.close);

        expect(form.series, isNull);

        form.nameChanged('   ');

        expect(form.series, isNull);
      });

      test('hands back the trimmed name and description', () {
        final form = NewVideoSeriesFormCubit()
          ..nameChanged(' Road trip ')
          ..descriptionChanged('  Six seconds a day.  ');
        addTearDown(form.close);

        expect(
          form.series,
          const NewVideoSeries(
            name: 'Road trip',
            description: 'Six seconds a day.',
          ),
        );
      });

      test('leaves out a blank description', () {
        final form = NewVideoSeriesFormCubit()
          ..nameChanged('Road trip')
          ..descriptionChanged('   ');
        addTearDown(form.close);

        expect(form.series, const NewVideoSeries(name: 'Road trip'));
      });
    });

    group('initial', () {
      test('starts from the name and description it is given', () {
        final form = NewVideoSeriesFormCubit(
          name: 'Road trip',
          description: 'Day one',
        );
        addTearDown(form.close);

        expect(form.state, (
          name: 'Road trip',
          description: 'Day one',
        ));
        expect(
          form.series,
          const NewVideoSeries(name: 'Road trip', description: 'Day one'),
        );
      });
    });

    group('typing', () {
      blocTest<NewVideoSeriesFormCubit, ({String name, String description})>(
        'keeps what was typed in each field',
        build: NewVideoSeriesFormCubit.new,
        act: (form) => form
          ..nameChanged('Road')
          ..descriptionChanged('About')
          ..nameChanged('Road trip'),
        expect: () => const [
          (name: 'Road', description: ''),
          (name: 'Road', description: 'About'),
          (name: 'Road trip', description: 'About'),
        ],
      );
    });
  });
}
