// ABOUTME: Tests classifyPublishErrorMessage + the drift guard that every
// ABOUTME: upload error category maps to a stable kind.

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:openvine/exceptions/video_exceptions.dart';
import 'package:openvine/repositories/private_videos_repository.dart';
import 'package:openvine/services/video_editor/draft_render_parameters_service.dart'
    show DraftOverlayRestoreException;
import 'package:openvine/services/video_publish/publish_error_classification.dart';
import 'package:openvine/services/video_publish/publish_error_kind.dart';
import 'package:rsvp_repository/rsvp_repository.dart'
    show RsvpRestrictedException;
import 'package:sqlite3/common.dart' show SqliteException;
import 'package:upload_repository/upload_repository.dart'
    show UploadConnectivity, UploadProgressReporter;

void main() {
  group('classifyPublishErrorObject', () {
    test('maps an authoritative account restriction to its own kind', () {
      expect(
        classifyPublishErrorObject(
          const AccountRestrictedPublishException(
            reason: 'blocked: pubkey is suspended',
            source: AccountRestrictionSource.rest,
          ),
        ),
        PublishErrorKind.accountRestricted,
      );
    });

    test('tells the private video limit from a failed attempt', () {
      expect(
        classifyPublishErrorObject(
          const PrivateVideoException(PrivateVideoFailure.limitReached),
        ),
        PublishErrorKind.privateLimitReached,
      );
      expect(
        classifyPublishErrorObject(
          const PrivateVideoException(PrivateVideoFailure.unavailable),
        ),
        PublishErrorKind.nostrPublishFailed,
      );
    });

    test('maps a withheld-sound refusal to its own kind', () {
      expect(
        classifyPublishErrorObject(
          AudioReuseNotPermittedException('b' * 64),
        ),
        PublishErrorKind.audioReuseNotPermitted,
      );
    });

    test('maps a calendar event refused for a protected minor to the RSVP '
        'sticker kind', () {
      expect(
        classifyPublishErrorObject(
          const RsvpRestrictedException('may not plan an event'),
        ),
        PublishErrorKind.rsvpStickerRestricted,
      );
    });

    test('maps overlays that cannot be rebuilt to their own kind', () {
      expect(
        classifyPublishErrorObject(
          const DraftOverlayRestoreException('history unreadable'),
        ),
        PublishErrorKind.overlaysUnavailable,
      );
    });

    // An iPhone path holds a random container id, so its digits can read as an
    // HTTP status. The type has to be checked before the text.
    test('maps a file that no longer fits on the phone to low storage, '
        'whatever digits its path has', () {
      const error = FileSystemException(
        'writeFrom failed',
        '/Application/9D1B7A52-1C3E-4040-8B2D-0A1B2C3D4E5F/uploads.hive',
        OSError('No space left on device', 28),
      );

      expect(
        classifyPublishErrorMessage(error.toString()),
        PublishErrorKind.serverNotFound,
        reason: 'the text alone reads the 404 in the path',
      );
      expect(classifyPublishErrorObject(error), PublishErrorKind.lowStorage);
    });

    test('maps a database that no longer fits on the phone to low '
        'storage', () {
      expect(
        classifyPublishErrorObject(
          SqliteException(
            extendedResultCode: 13,
            message: 'database or disk is full',
          ),
        ),
        PublishErrorKind.lowStorage,
      );
    });

    test('returns null for a file error other than a full phone', () {
      expect(
        classifyPublishErrorObject(
          const FileSystemException(
            'open failed',
            '/video.mp4',
            OSError('No such file or directory', 2),
          ),
        ),
        isNull,
      );
    });

    test('returns null for an untyped error', () {
      expect(
        classifyPublishErrorObject(
          Exception('Failed to publish Nostr event'),
        ),
        isNull,
      );
    });

    // Why the type branch has to run first: the refusal's message carries a
    // 64-hex Nostr id, and hex digits cover every HTTP status the substring
    // matcher looks for. Roughly one id in nine contains one of them.
    // `video_publish_service_test.dart` pins the resulting precedence through
    // the full publish path.
    test('substring matcher reads an HTTP status out of a hex audio id', () {
      const collisions = <String, PublishErrorKind>{
        '404': PublishErrorKind.serverNotFound,
        '500': PublishErrorKind.serverInternalError,
        '502': PublishErrorKind.serverDown,
        '503': PublishErrorKind.serverDown,
        '401': PublishErrorKind.notSignedIn,
        '403': PublishErrorKind.forbidden,
        '413': PublishErrorKind.fileTooLarge,
        '429': PublishErrorKind.rateLimited,
      };

      for (final MapEntry(key: digits, value: kind) in collisions.entries) {
        final refusal = AudioReuseNotPermittedException('$digits${'b' * 61}');
        expect(
          classifyPublishErrorMessage(refusal.toString()),
          kind,
          reason: 'an audio id containing $digits must be caught by type first',
        );
        expect(
          classifyPublishErrorObject(refusal),
          PublishErrorKind.audioReuseNotPermitted,
        );
      }
    });
  });

  group('classifyPublishErrorMessage', () {
    test('maps raw technical exceptions to their kind', () {
      const cases = <String, PublishErrorKind>{
        'SocketException: Network is unreachable': PublishErrorKind.noInternet,
        'Connection refused': PublishErrorKind.serverUnreachable,
        'Connection timed out': PublishErrorKind.timeout,
        'HandshakeException: certificate verify failed': PublishErrorKind.tls,
        '404 not_found': PublishErrorKind.serverNotFound,
        '413 payload too large': PublishErrorKind.fileTooLarge,
        '500 internal server error': PublishErrorKind.serverInternalError,
        '502 bad gateway': PublishErrorKind.serverDown,
        '401 unauthorized': PublishErrorKind.notSignedIn,
        '403 forbidden': PublishErrorKind.forbidden,
        'PathNotFoundException: no such file': PublishErrorKind.fileNotFound,
        'No space left on device': PublishErrorKind.lowStorage,
        'Thumbnail upload failed': PublishErrorKind.thumbnailFailed,
        'Failed to publish nostr event': PublishErrorKind.nostrPublishFailed,
        '429 too many requests': PublishErrorKind.rateLimited,
        'Upload session expired': PublishErrorKind.uploadSessionExpired,
        'Permission denied': PublishErrorKind.permissionDenied,
        'Out of memory': PublishErrorKind.outOfMemory,
      };
      cases.forEach((input, expected) {
        expect(
          classifyPublishErrorMessage(input),
          expected,
          reason: '"$input" should classify as $expected',
        );
      });
    });

    test('returns null for genuinely unknown user-friendly text', () {
      expect(
        classifyPublishErrorMessage(
          'A brand new upstream message we do not recognize yet.',
        ),
        isNull,
      );
    });

    test('returns null for an opaque stack/class dump', () {
      expect(
        classifyPublishErrorMessage(
          '#0      _SomeClass.method (package:foo/foo.dart:12:3)',
        ),
        isNull,
      );
    });

    test('HTTP status wins over an app-permission substring', () {
      // A 403 from the server is server-forbidden, even if the body text
      // mentions "permission denied" — the status branch runs first.
      expect(
        classifyPublishErrorMessage(
          '403 forbidden: permission denied',
        ),
        PublishErrorKind.forbidden,
      );
    });
  });

  group('upload error-message drift guard', () {
    // If UploadProgressReporter.userFriendlyErrorMessage copy ever drifts, these
    // assertions fail loudly — closing the window where an upload failure
    // would silently fall back to verbatim English instead of re-localizing.
    const expectations = <(String, PublishErrorKind)>[
      ('NO_INTERNET', PublishErrorKind.noInternet),
      ('SLOW_CONNECTION', PublishErrorKind.timeout),
      ('TIMEOUT', PublishErrorKind.timeout),
      ('NETWORK_ERROR', PublishErrorKind.serverUnreachable),
      ('DNS_ERROR', PublishErrorKind.serverUnreachable),
      ('FILE_NOT_FOUND', PublishErrorKind.fileNotFound),
      ('FILE_TOO_LARGE', PublishErrorKind.fileTooLarge),
      ('OUT_OF_MEMORY', PublishErrorKind.outOfMemory),
      ('PERMISSION_DENIED', PublishErrorKind.permissionDenied),
      ('AUTHENTICATION', PublishErrorKind.notSignedIn),
      ('UPLOAD_SESSION_EXPIRED', PublishErrorKind.uploadSessionExpired),
      ('RATE_LIMITED', PublishErrorKind.rateLimited),
      ('SERVER_UNAVAILABLE', PublishErrorKind.serverDown),
      ('SERVER_ERROR', PublishErrorKind.serverInternalError),
      ('CLIENT_ERROR', PublishErrorKind.generic),
      (
        UploadProgressReporter.thumbnailExtractionFailedCategory,
        PublishErrorKind.thumbnailFailed,
      ),
    ];

    for (final (category, expected) in expectations) {
      test('$category renders to a sentence that classifies as $expected', () {
        final message = UploadProgressReporter.userFriendlyErrorMessage(
          category,
          UploadConnectivity.wifi,
        );
        expect(
          classifyPublishErrorMessage(message),
          expected,
          reason: 'category $category -> "$message"',
        );
      });
    }

    test('the default (unknown category) message classifies as generic', () {
      final message = UploadProgressReporter.userFriendlyErrorMessage(
        'SOME_FUTURE_CATEGORY',
        UploadConnectivity.wifi,
      );
      expect(
        classifyPublishErrorMessage(message),
        PublishErrorKind.generic,
      );
    });

    test('NETWORK_ERROR maps regardless of the interpolated network type', () {
      for (final connectivity in [
        UploadConnectivity.wifi,
        UploadConnectivity.mobile,
        UploadConnectivity.ethernet,
      ]) {
        final message = UploadProgressReporter.userFriendlyErrorMessage(
          'NETWORK_ERROR',
          connectivity,
        );
        expect(
          classifyPublishErrorMessage(message),
          PublishErrorKind.serverUnreachable,
          reason: 'NETWORK_ERROR on $connectivity -> "$message"',
        );
      }
    });
  });
}
