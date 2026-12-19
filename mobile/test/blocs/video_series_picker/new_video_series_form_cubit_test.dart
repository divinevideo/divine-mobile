// ABOUTME: Tests the New series form's cubit: a series needs a name, its name
// ABOUTME: and description come back trimmed, and its tags as picked.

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

      test('gives the series the tags it started with', () {
        final form = NewVideoSeriesFormCubit(tags: const ['cooking'])
          ..nameChanged('Kitchen diaries');
        addTearDown(form.close);

        expect(
          form.series,
          const NewVideoSeries(name: 'Kitchen diaries', tags: ['cooking']),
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
          continuous: false,
        ));
        expect(
          form.series,
          const NewVideoSeries(name: 'Road trip', description: 'Day one'),
        );
      });

      test('keeps a series set to play as one video', () {
        final form = NewVideoSeriesFormCubit(
          name: 'Road trip',
          continuous: true,
        );
        addTearDown(form.close);

        expect(
          form.series,
          const NewVideoSeries(name: 'Road trip', continuous: true),
        );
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
          continuous: false,
        ));
        expect(
          form.series,
          const NewVideoSeries(name: 'Road trip', description: 'Day one'),
        );
      });

      test('keeps a series set to play as one video', () {
        final form = NewVideoSeriesFormCubit(
          name: 'Road trip',
          continuous: true,
        );
        addTearDown(form.close);

        expect(
          form.series,
          const NewVideoSeries(name: 'Road trip', continuous: true),
        );
      });
    });

    group('typing', () {
      blocTest<NewVideoSeriesFormCubit, NewVideoSeriesFormState>(
        'keeps what was typed in each field',
        build: NewVideoSeriesFormCubit.new,
        act: (form) => form
          ..nameChanged('Road')
          ..descriptionChanged('About')
          ..tagsChanged(const ['travel'])
          ..nameChanged('Road trip'),
        expect: () => const [
          (name: 'Road', description: '', tags: <String>[]),
          (name: 'Road', description: 'About', tags: <String>[]),
          (name: 'Road', description: 'About', tags: ['travel']),
          (name: 'Road trip', description: 'About', tags: ['travel']),
        ],
      );
    });
  });
}
