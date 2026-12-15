import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/observability/crash_reporter.dart';
import 'package:openvine/observability/reportable_error.dart';
import 'package:openvine/utils/watermark_text_resolver.dart';
import 'package:profile_repository/profile_repository.dart';

class _MockProfileReader extends Mock implements ProfileReader {}

class _MockCrashReporter extends Mock implements CrashReporter {}

void main() {
  UserProfile buildProfile({String? displayName, String? name, String? nip05}) {
    return UserProfile(
      pubkey: 'a' * 64,
      rawData: const {},
      createdAt: DateTime(2026),
      eventId: 'event-id',
      displayName: displayName,
      name: name,
      nip05: nip05,
    );
  }

  group('resolveWatermarkText', () {
    test('prefers displayed divine.video NIP-05', () {
      final profile = buildProfile(
        displayName: 'Jack and Jack',
        nip05: '_@jackandjackofficial.divine.video',
      );

      expect(
        resolveWatermarkText(profile: profile),
        '@jackandjackofficial.divine.video',
      );
    });

    test('preserves external NIP-05 exactly', () {
      final profile = buildProfile(
        displayName: 'Alice',
        nip05: 'alice@example.com',
      );

      expect(resolveWatermarkText(profile: profile), 'alice@example.com');
    });

    test('falls back to profile display name with a leading at-sign', () {
      final profile = buildProfile(displayName: 'Jack and Jack');

      expect(resolveWatermarkText(profile: profile), '@Jack and Jack');
    });

    test('falls back to author name when profile has no usable identity', () {
      final profile = buildProfile();

      expect(
        resolveWatermarkText(
          profile: profile,
          fallbackAuthorName: 'Creator Name',
        ),
        '@Creator Name',
      );
    });

    test('falls back to Divine when no profile or author name exists', () {
      expect(resolveWatermarkText(), '@Divine');
    });
  });

  group('resolveCreatorWatermarkText', () {
    const pubkey =
        'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
    late _MockProfileReader profileReader;
    late _MockCrashReporter reporter;

    setUp(() {
      profileReader = _MockProfileReader();
      reporter = _MockCrashReporter();
      when(
        () => reporter.recordError(any(), any(), reason: any(named: 'reason')),
      ).thenAnswer((_) async {});
    });

    Future<String> resolve() => resolveCreatorWatermarkText(
      profileReader: profileReader,
      pubkey: pubkey,
      fallbackAuthorName: 'Fixture Creator',
      reporter: reporter,
    );

    test("uses the creator's cached profile", () async {
      when(
        () => profileReader.getCachedProfile(pubkey: pubkey),
      ).thenAnswer((_) async => buildProfile(nip05: '_@carol.divine.video'));

      expect(await resolve(), equals('@carol.divine.video'));
    });

    test('falls back to the author name and reports a programming error '
        'from the lookup', () async {
      when(
        () => profileReader.getCachedProfile(pubkey: pubkey),
      ).thenThrow(StateError('Profile cache closed'));

      expect(await resolve(), equals('@Fixture Creator'));
      final reported = verify(
        () => reporter.recordError(
          captureAny(),
          any(),
          reason: any(named: 'reason'),
        ),
      ).captured.single;
      expect(
        reported,
        isA<Reportable<Object>>().having(
          (r) => r.unwrap(),
          'unwrap',
          isA<StateError>(),
        ),
      );
    });

    test('falls back to the author name without reporting a lookup that '
        'timed out', () async {
      when(
        () => profileReader.getCachedProfile(pubkey: pubkey),
      ).thenThrow(TimeoutException('profile cache'));

      expect(await resolve(), equals('@Fixture Creator'));
      verifyNever(
        () => reporter.recordError(any(), any(), reason: any(named: 'reason')),
      );
    });
  });
}
