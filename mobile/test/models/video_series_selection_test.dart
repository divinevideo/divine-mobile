// ABOUTME: Tests the series choice a video draft carries into its publish.
// ABOUTME: Proves both kinds survive JSON and that damaged JSON reads as none.

import 'package:clock/clock.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/models/video_series_selection.dart';

import '../helpers/test_pubkeys.dart';

void main() {
  final creator = testPubkeyFromSeed(1);
  final coordinate = '30005:$creator:9c1d4e2a-series';

  group(VideoSeriesSelection, () {
    group('fromJson', () {
      test('reads back an $ExistingVideoSeries by its full address', () {
        final selection = ExistingVideoSeries(coordinate);

        final restored = VideoSeriesSelection.fromJson(selection.toJson());

        expect(restored, equals(selection));
        expect(
          (restored! as ExistingVideoSeries).coordinate,
          equals(coordinate),
        );
      });

      test('reads back the name an $ExistingVideoSeries was chosen by', () {
        final selection = ExistingVideoSeries(coordinate, name: 'Road trip');

        final restored = VideoSeriesSelection.fromJson(selection.toJson());

        expect(restored, equals(selection));
        expect((restored! as ExistingVideoSeries).name, 'Road trip');
      });

      test('reads back a $NewVideoSeries with its description', () {
        const selection = NewVideoSeries(
          name: 'Meet the neighbors',
          description: 'One neighbor a day until I know everyone.',
        );

        final restored = VideoSeriesSelection.fromJson(selection.toJson());

        expect(restored, equals(selection));
      });

      test('reads back the tags a $NewVideoSeries gives its episodes', () {
        const selection = NewVideoSeries(
          name: 'Kitchen diaries',
          tags: ['cooking', 'recipes'],
        );

        final restored = VideoSeriesSelection.fromJson(selection.toJson());

        expect(restored, equals(selection));
        expect((restored! as NewVideoSeries).tags, ['cooking', 'recipes']);
      });

      test('reads back a $NewVideoSeries without a description', () {
        const selection = NewVideoSeries(name: 'Shower thoughts');

        final json = selection.toJson();
        final restored = VideoSeriesSelection.fromJson(json);

        expect(json, isNot(contains('newDescription')));
        expect(restored, equals(selection));
      });

      test('reads back the address a $NewVideoSeries was sent to', () {
        const selection = NewVideoSeries(
          name: 'Shower thoughts',
          address: (listId: 'shower-d-tag', createdAt: 1798156800),
        );

        final restored = VideoSeriesSelection.fromJson(selection.toJson());

        expect(restored, equals(selection));
        expect(
          (restored! as NewVideoSeries).address,
          equals((listId: 'shower-d-tag', createdAt: 1798156800)),
        );
      });

      test('drops an address it cannot read in full', () {
        final restored = VideoSeriesSelection.fromJson(const {
          'newName': 'Shower thoughts',
          'newListId': 'shower-d-tag',
        });

        expect(restored, equals(const NewVideoSeries(name: 'Shower thoughts')));
      });

      test('drops a blank description', () {
        final restored = VideoSeriesSelection.fromJson(const {
          'newName': 'Shower thoughts',
          'newDescription': '   ',
        });

        expect(restored, equals(const NewVideoSeries(name: 'Shower thoughts')));
      });

      test('returns null for anything but a map', () {
        expect(VideoSeriesSelection.fromJson(null), isNull);
        expect(VideoSeriesSelection.fromJson(coordinate), isNull);
        expect(VideoSeriesSelection.fromJson(const [1, 2]), isNull);
      });

      test('returns null for an address that is not a series address', () {
        final notSeries = [
          '',
          '30005:$creator:',
          '30005:${creator.toUpperCase()}:9c1d4e2a-series',
          // 63 hex digits: one short of a public key.
          '30005:${'f' * 63}:9c1d4e2a-series',
          '34236:$creator:9c1d4e2a-series',
        ];
        for (final address in notSeries) {
          expect(
            VideoSeriesSelection.fromJson({'coordinate': address}),
            isNull,
            reason: address,
          );
        }
      });

      test('returns null for an address that is not a string', () {
        expect(
          VideoSeriesSelection.fromJson(const {
            'coordinate': 30005,
            'newName': 'Road trip',
          }),
          isNull,
        );
      });

      test('returns null for a new series without a usable name', () {
        expect(VideoSeriesSelection.fromJson(const {'newName': ''}), isNull);
        expect(VideoSeriesSelection.fromJson(const {'newName': '  '}), isNull);
        expect(VideoSeriesSelection.fromJson(const {'newName': 7}), isNull);
        expect(VideoSeriesSelection.fromJson(const <String, Object>{}), isNull);
      });
    });

    group('ExistingVideoSeries address parts', () {
      test('reads the owner and the d tag from the address', () {
        final series = ExistingVideoSeries(coordinate);

        expect(series.pubkey, creator);
        expect(series.listId, '9c1d4e2a-series');
      });

      test('keeps the colons a d tag holds', () {
        final series = ExistingVideoSeries('$coordinate:part:two');

        expect(series.pubkey, creator);
        expect(series.listId, '9c1d4e2a-series:part:two');
      });
    });

    group('equality', () {
      test('tells an existing series from a new one', () {
        expect(
          ExistingVideoSeries(coordinate),
          isNot(equals(const NewVideoSeries(name: 'Series'))),
        );
      });

      test('compares an $ExistingVideoSeries by its address and name', () {
        expect(
          ExistingVideoSeries(coordinate),
          ExistingVideoSeries(coordinate),
        );
        expect(
          ExistingVideoSeries(coordinate).hashCode,
          ExistingVideoSeries(coordinate).hashCode,
        );
        expect(
          ExistingVideoSeries(coordinate),
          isNot(equals(ExistingVideoSeries('$coordinate-2'))),
        );
        expect(
          ExistingVideoSeries(coordinate, name: 'Road trip'),
          isNot(equals(ExistingVideoSeries(coordinate))),
        );
      });

      test('compares a $NewVideoSeries by its name, description and tags', () {
        const a = NewVideoSeries(name: 'Series', description: 'About');
        expect(a, const NewVideoSeries(name: 'Series', description: 'About'));
        expect(
          a.hashCode,
          const NewVideoSeries(name: 'Series', description: 'About').hashCode,
        );
        expect(a, isNot(equals(const NewVideoSeries(name: 'Series'))));
        expect(
          a,
          isNot(
            equals(
              const NewVideoSeries(
                name: 'Series',
                description: 'About',
                tags: ['cooking'],
              ),
            ),
          ),
        );
        expect(
          a,
          isNot(
            equals(const NewVideoSeries(name: 'Other', description: 'About')),
          ),
        );
      });
    });

    group('NewVideoSeries.addressedAfter', () {
      const request = NewVideoSeries(name: 'Road trip', tags: ['travel']);
      final firstTry = DateTime.utc(2026, 12, 24, 9, 30);
      int seconds(DateTime time) => time.millisecondsSinceEpoch ~/ 1000;
      NewVideoSeries at(DateTime time, NewVideoSeries? previous) =>
          withClock(Clock.fixed(time), () => request.addressedAfter(previous));

      test('gives each new request an address of its own', () {
        final first = at(firstTry, null);
        final other = at(firstTry, null);

        expect(first.name, equals('Road trip'));
        expect(first.tags, equals(['travel']));
        expect(first.address?.createdAt, equals(seconds(firstTry)));
        expect(first.address?.listId, isNotEmpty);
        expect(other.address?.listId, isNot(first.address?.listId));
      });

      test('repeats the same request unchanged', () {
        final first = at(firstTry, null);

        final retry = at(firstTry.add(const Duration(days: 2)), first);

        expect(first.address, isNotNull);
        expect(retry, equals(first));
      });

      test('sends a renamed request to the same series, as a newer one', () {
        final later = firstTry.add(const Duration(minutes: 1));
        final first = const NewVideoSeries(
          name: 'New series',
        ).addressedAfter(at(firstTry, null));

        final retry = at(later, first);

        expect(retry.name, equals('Road trip'));
        expect(retry.address?.listId, equals(first.address?.listId));
        expect(retry.address?.createdAt, equals(seconds(later)));
      });

      test('takes the time again when the device clock was ahead', () {
        final first = at(firstTry.add(const Duration(days: 1)), null);

        final retry = at(firstTry, first);

        expect(retry.address?.listId, equals(first.address?.listId));
        expect(retry.address?.createdAt, equals(seconds(firstTry)));
      });
    });

    group('NewVideoSeries.forRecording', () {
      test("is named after the first part's trimmed title", () {
        expect(
          NewVideoSeries.forRecording('  Road trip ', untitled: 'New series'),
          const NewVideoSeries(name: 'Road trip'),
        );
      });

      test('falls back to the untitled name for a blank title', () {
        expect(
          NewVideoSeries.forRecording('   ', untitled: 'New series'),
          const NewVideoSeries(name: 'New series'),
        );
      });
    });
  });
}
