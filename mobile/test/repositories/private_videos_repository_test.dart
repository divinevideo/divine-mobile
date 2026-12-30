// ABOUTME: Tests how a posted video and its files are hidden and shown again.
// ABOUTME: Covers the order of the two servers and what a failure leaves behind.

import 'dart:convert';

import 'package:blossom_upload_service/blossom_upload_service.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:funnelcake_api_client/funnelcake_api_client.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:nostr_sdk/event.dart';
import 'package:openvine/repositories/private_videos_repository.dart';
import 'package:openvine/services/nip98_auth_service.dart';
import 'package:videos_repository/videos_repository.dart';

import '../helpers/test_pubkeys.dart';

class _MockApiClient extends Mock implements FunnelcakeApiClient {}

class _MockMediaService extends Mock implements BlossomUploadService {}

class _MockNip98AuthService extends Mock implements Nip98AuthService {}

final String _owner = testPubkeyFromSeed(1);
final String _stranger = testPubkeyFromSeed(2);
final String _videoHash = 'ab' * 32;
final String _thumbnailHash = 'cd' * 32;
const _media = 'https://media.example.com';

Event _event({
  String? pubkey,
  int kind = 34236,
  String dTag = 'clip',
  String? videoUrl,
  String? thumbnailUrl,
}) {
  final event = Event(
    pubkey ?? _owner,
    kind,
    [
      ['d', dTag],
      [
        'imeta',
        'url ${videoUrl ?? '$_media/$_videoHash.mp4'}',
        'm video/mp4',
        'image ${thumbnailUrl ?? '$_media/$_thumbnailHash.jpg'}',
      ],
    ],
    '',
    createdAt: 1798000000,
  )..sig = '12' * 64;
  return event;
}

VideoEvent _video({
  String? pubkey,
  int kind = 34236,
  String? videoUrl,
  String? thumbnailUrl,
}) => VideoEvent.fromNostrEvent(
  _event(
    pubkey: pubkey,
    kind: kind,
    videoUrl: videoUrl,
    thumbnailUrl: thumbnailUrl,
  ),
  permissive: true,
);

PrivateVideo _hidden(VideoEvent video) =>
    PrivateVideo(video: video, hiddenAt: DateTime(2026, 12, 29));

PrivateVideo _unposted() => PrivateVideo(
  video: _video(),
  hiddenAt: DateTime(2026, 12, 29),
  unpostedEvent: _event(),
);

void main() {
  setUpAll(() {
    registerFallbackValue(Uri());
    registerFallbackValue(HttpMethod.get);
    registerFallbackValue(BlobVisibility.owner);
  });

  group(PrivateVideosRepository, () {
    late _MockApiClient api;
    late _MockMediaService media;
    late _MockNip98AuthService nip98;
    late PrivateVideosRepository repository;
    late PostUnpostedVideo postVideo;
    late ReadPostedVideo readPostedVideo;

    /// Every request in the order it was sent.
    late List<String> sent;

    void answerFile(String sha256, BlobVisibilityResult result) =>
        when(
          () => media.setBlobVisibility(
            sha256: sha256,
            visibility: any(named: 'visibility'),
          ),
        ).thenAnswer((invocation) async {
          final visibility =
              invocation.namedArguments[#visibility] as BlobVisibility;
          sent.add('${sha256.substring(0, 2)} ${visibility.name}');
          return result;
        });

    void answerPost(Future<Duration> Function() answer) =>
        when(
          () => api.setPrivateVideo(
            requestUri: any(named: 'requestUri'),
            body: any(named: 'body'),
            authHeaders: any(named: 'authHeaders'),
          ),
        ).thenAnswer((invocation) {
          sent.add(invocation.namedArguments[#body] as String);
          return answer();
        });

    void signAs(String pubkey) =>
        when(
          () => nip98.createAuthToken(
            url: any(named: 'url'),
            method: any(named: 'method'),
            payload: any(named: 'payload'),
            reuseCached: any(named: 'reuseCached'),
            allowUserInteraction: any(named: 'allowUserInteraction'),
          ),
        ).thenAnswer(
          (_) async => Nip98Token(
            token: 'token',
            signedEvent: Event(pubkey, 27235, const [], ''),
            createdAt: DateTime(2026),
            expiresAt: DateTime(2027),
          ),
        );

    setUp(() {
      sent = [];
      api = _MockApiClient();
      media = _MockMediaService();
      nip98 = _MockNip98AuthService();
      when(
        () => api.privateVideosUri(
          pubkey: any(named: 'pubkey'),
          limit: any(named: 'limit'),
          cursor: any(named: 'cursor'),
        ),
      ).thenReturn(Uri.parse('https://api.example.com/private-videos'));
      signAs(_owner);
      answerPost(() async => const Duration(seconds: 10));
      answerFile(_videoHash, BlobVisibilityResult.changed);
      answerFile(_thumbnailHash, BlobVisibilityResult.changed);
      repository = PrivateVideosRepository(
        apiClient: api,
        mediaService: media,
        nip98AuthService: nip98,
        ownerPubkey: _owner,
        mediaServerUrl: _media,
        postVideo: (event) => postVideo(event),
        readPostedVideo: (address) => readPostedVideo(address),
      );
      readPostedVideo = (_) async => fail('asked for a video that was posted');
      postVideo = (_) async => fail('posted a video that was hidden before');
    });

    tearDown(() => repository.dispose());

    group('canHide', () {
      test("accepts the account's own short videos only", () {
        expect(repository.canHide(_video()), isTrue);
        expect(repository.canHide(_video(pubkey: _stranger)), isFalse);
        expect(repository.canHide(_video(kind: 34235)), isFalse);
        expect(repository.canHide(_video(kind: 22)), isFalse);
      });
    });

    group('hide', () {
      test('hides the post first, then the video and its thumbnail', () async {
        final changed = expectLater(repository.changes, emits(anything));

        expect(
          await repository.hide(_video()),
          equals(HiddenFilesAccess.ownerOnly),
        );

        expect(
          sent,
          equals(['{"d_tag":"clip","private":true}', 'ab owner', 'cd owner']),
        );
        await changed;
      });

      test('leaves the files alone when the post stays public', () async {
        answerPost(
          () async => throw const FunnelcakeApiException(
            message: 'full',
            statusCode: 409,
          ),
        );

        await expectLater(
          repository.hide(_video()),
          throwsA(
            isA<PrivateVideoException>().having(
              (e) => e.failure,
              'failure',
              PrivateVideoFailure.limitReached,
            ),
          ),
        );
        expect(sent, equals(['{"d_tag":"clip","private":true}']));
      });

      test(
        'maps 409 revision_limit to unavailable instead of limitReached',
        () async {
          answerPost(
            () async => throw const FunnelcakeApiException(
              message: 'too many revisions',
              statusCode: 409,
              responseBody: '{"code":"revision_limit"}',
            ),
          );

          await expectLater(
            repository.hide(_video()),
            throwsA(
              isA<PrivateVideoException>().having(
                (e) => e.failure,
                'failure',
                PrivateVideoFailure.unavailable,
              ),
            ),
          );
        },
      );

      test(
        'hideFiles locks files without re-sending the post switch',
        () async {
          expect(
            await repository.hideFiles(_video()),
            equals(HiddenFilesAccess.ownerOnly),
          );
          expect(sent, equals(['ab owner', 'cd owner']));
        },
      );

      for (final result in [
        BlobVisibilityResult.failed,
        BlobVisibilityResult.pendingPurge,
      ]) {
        test('says a file may still be open after ${result.name}', () async {
          answerFile(_videoHash, result);
          expect(
            await repository.hide(_video()),
            equals(HiddenFilesAccess.notSwitched),
          );
        });
      }

      test('says when the link keeps working for good', () async {
        answerFile(_videoHash, BlobVisibilityResult.shared);
        expect(
          await repository.hide(_video()),
          equals(HiddenFilesAccess.linkStillWorks),
        );
        expect(
          await repository.hide(
            _video(videoUrl: 'https://other.example.com/$_videoHash.mp4'),
          ),
          equals(HiddenFilesAccess.linkStillWorks),
        );
        // The video on the other server is not ours to switch.
        expect(sent.last, equals('cd owner'));
        expect(sent.where((entry) => entry == 'ab owner'), hasLength(1));
      });

      test('counts a file the server no longer has as hidden', () async {
        answerFile(_thumbnailHash, BlobVisibilityResult.notFound);
        expect(
          await repository.hide(_video()),
          equals(HiddenFilesAccess.ownerOnly),
        );
      });

      test("sends nothing for another account's video", () async {
        await expectLater(
          repository.hide(_video(pubkey: _stranger)),
          throwsA(isA<PrivateVideoException>()),
        );
        expect(sent, isEmpty);
      });

      test('sends nothing signed by another account', () async {
        signAs(_stranger);
        await expectLater(
          repository.hide(_video()),
          throwsA(isA<PrivateVideoException>()),
        );
        expect(sent, isEmpty);
      });
    });

    group('show', () {
      test('opens the files first, then the post', () async {
        await repository.show(_hidden(_video()));
        expect(
          sent,
          equals([
            'ab public',
            'cd public',
            '{"d_tag":"clip","private":false}',
          ]),
        );
      });

      test('keeps the post hidden while its video is still locked', () async {
        answerFile(_videoHash, BlobVisibilityResult.failed);
        await expectLater(
          repository.show(_hidden(_video())),
          throwsA(
            isA<PrivateVideoException>().having(
              (e) => e.failure,
              'failure',
              PrivateVideoFailure.unavailable,
            ),
          ),
        );
        expect(sent, equals(['ab public']));
      });

      test('rolls back a 503-pendingPurge file when show fails', () async {
        answerFile(_videoHash, BlobVisibilityResult.pendingPurge);
        await expectLater(
          repository.show(_hidden(_video())),
          throwsA(
            isA<PrivateVideoException>().having(
              (e) => e.failure,
              'failure',
              PrivateVideoFailure.notFullyHidden,
            ),
          ),
        );
        expect(sent, equals(['ab public', 'ab owner']));
      });

      test(
        're-hides the post before closing opened files when showing the post '
        'fails',
        () async {
          var postCalls = 0;
          answerPost(() async {
            postCalls++;
            if (postCalls == 1) {
              throw const FunnelcakeApiException(
                message: 'server error',
                statusCode: 500,
              );
            }
            return const Duration(seconds: 600);
          });

          await expectLater(
            repository.show(_hidden(_video())),
            throwsA(
              isA<PrivateVideoException>().having(
                (e) => e.failure,
                'failure',
                PrivateVideoFailure.unavailable,
              ),
            ),
          );
          expect(
            sent,
            equals([
              'ab public',
              'cd public',
              '{"d_tag":"clip","private":false}',
              '{"d_tag":"clip","private":true}',
              'ab owner',
              'cd owner',
            ]),
          );
        },
      );

      test(
        'leaves files open and warns if re-hiding the post also fails after '
        'an ambiguous show failure',
        () async {
          answerPost(
            () async => throw const FunnelcakeApiException(
              message: 'server error',
              statusCode: 500,
            ),
          );

          await expectLater(
            repository.show(_hidden(_video())),
            throwsA(
              isA<PrivateVideoException>().having(
                (e) => e.failure,
                'failure',
                PrivateVideoFailure.notFullyHidden,
              ),
            ),
          );
          expect(
            sent,
            equals([
              'ab public',
              'cd public',
              '{"d_tag":"clip","private":false}',
              '{"d_tag":"clip","private":true}',
            ]),
          );
        },
      );

      test('opens the post of a file another account uploaded too', () async {
        answerFile(_videoHash, BlobVisibilityResult.shared);

        await repository.show(_hidden(_video()));

        expect(sent.last, equals('{"d_tag":"clip","private":false}'));
      });

      test('warns after a lost answer even if it opened no file', () async {
        answerFile(_videoHash, BlobVisibilityResult.shared);
        answerFile(_thumbnailHash, BlobVisibilityResult.shared);
        answerPost(
          () async => throw const FunnelcakeTimeoutException(),
        );

        await expectLater(
          repository.show(_hidden(_video())),
          throwsA(
            isA<PrivateVideoException>().having(
              (e) => e.failure,
              'failure',
              PrivateVideoFailure.notFullyHidden,
            ),
          ),
        );
      });

      test(
        'reports notFullyHidden when re-hide succeeds but closing opened files '
        'fails',
        () async {
          when(
            () => media.setBlobVisibility(
              sha256: _videoHash,
              visibility: BlobVisibility.owner,
            ),
          ).thenAnswer((_) async {
            sent.add('ab owner');
            return BlobVisibilityResult.failed;
          });
          var postCalls = 0;
          answerPost(() async {
            postCalls++;
            if (postCalls == 1) {
              throw const FunnelcakeApiException(
                message: 'server error',
                statusCode: 500,
              );
            }
            return const Duration(seconds: 600);
          });

          await expectLater(
            repository.show(_hidden(_video())),
            throwsA(
              isA<PrivateVideoException>().having(
                (e) => e.failure,
                'failure',
                PrivateVideoFailure.notFullyHidden,
              ),
            ),
          );
          expect(
            sent,
            equals([
              'ab public',
              'cd public',
              '{"d_tag":"clip","private":false}',
              '{"d_tag":"clip","private":true}',
              'ab owner',
              'cd owner',
            ]),
          );
        },
      );
    });

    group('a video that was never posted', () {
      /// What Divine's relay answers when it is asked for the video.
      void answerRelay(LatestVideoRevision revision) =>
          readPostedVideo = (address) async {
            expect(address, equals('34236:$_owner:clip'));
            sent.add('read');
            return revision;
          };

      setUp(() => answerRelay(const LatestVideoRevisionAbsent()));

      void answerNoPost() => answerPost(
        () async => throw const FunnelcakeApiException(
          message: 'not found',
          statusCode: 404,
        ),
      );

      void answerDelete() =>
          when(
            () => media.deleteBlob(sha256: any(named: 'sha256')),
          ).thenAnswer((invocation) async {
            final sha256 = invocation.namedArguments[#sha256] as String;
            sent.add('delete ${sha256.substring(0, 2)}');
            return true;
          });

      void answerKeep({int? failure}) {
        final answer = failure == null
            ? null
            : FunnelcakeApiException(message: 'refused', statusCode: failure);
        when(
          () => api.privatePostsUri(
            pubkey: any(named: 'pubkey'),
            dTag: any(named: 'dTag'),
          ),
        ).thenReturn(Uri.parse('https://api.example.com/private-posts'));
        when(
          () => api.keepPrivatePost(
            requestUri: any(named: 'requestUri'),
            body: any(named: 'body'),
            authHeaders: any(named: 'authHeaders'),
          ),
        ).thenAnswer((invocation) async {
          sent.add('keep ${invocation.namedArguments[#body]}');
          if (answer != null) throw answer;
        });
        when(
          () => api.forgetPrivatePost(
            requestUri: any(named: 'requestUri'),
            authHeaders: any(named: 'authHeaders'),
          ),
        ).thenAnswer((_) async {
          sent.add('forget');
          if (answer != null) throw answer;
        });
      }

      Matcher failsWith(PrivateVideoFailure failure) => throwsA(
        isA<PrivateVideoException>().having(
          (e) => e.failure,
          'failure',
          failure,
        ),
      );

      test('closes the files before the server keeps the post', () async {
        answerKeep();
        final changed = expectLater(repository.changes, emits(anything));
        final event = _event();

        expect(
          await repository.keepUnposted(event),
          equals(HiddenFilesAccess.ownerOnly),
        );

        expect(
          sent,
          equals([
            'ab owner',
            'cd owner',
            'keep ${jsonEncode(event.toJson())}',
          ]),
        );
        await changed;
      });

      test('is not kept while a file is still open', () async {
        answerKeep();
        answerFile(_videoHash, BlobVisibilityResult.failed);

        await expectLater(
          repository.keepUnposted(_event()),
          failsWith(PrivateVideoFailure.unavailable),
        );
        expect(sent, equals(['ab owner']));
      });

      test('says when the account keeps too many', () async {
        answerKeep(failure: 409);
        await expectLater(
          repository.keepUnposted(_event()),
          failsWith(PrivateVideoFailure.limitReached),
        );
      });

      test('is posted once its files are open, then forgotten', () async {
        answerKeep();
        postVideo = (event) async {
          expect(event.dTagValue, equals('clip'));
          sent.add('post');
          return true;
        };

        await repository.show(_unposted());

        expect(sent, equals(['ab public', 'cd public', 'post', 'forget']));
      });

      test('counts as public even if forgetting it fails', () async {
        answerKeep(failure: 500);
        postVideo = (_) async => true;

        await repository.show(_unposted());

        expect(sent, equals(['ab public', 'cd public', 'forget']));
      });

      for (final (name, attempt) in <(String, PostUnpostedVideo)>[
        ('no relay takes it', (_) async => false),
        ('posting throws', (_) async => throw Exception('signer gone')),
      ]) {
        test('stays private when $name', () async {
          answerKeep();
          postVideo = attempt;
          // The server knows no post to hide, which is what must not count as
          // a failed rollback.
          answerNoPost();

          await expectLater(
            repository.show(_unposted()),
            failsWith(PrivateVideoFailure.unavailable),
          );
          expect(
            sent,
            equals([
              'ab public',
              'cd public',
              '{"d_tag":"clip","private":true}',
              'read',
              'ab owner',
              'cd owner',
            ]),
          );
        });
      }

      for (final (name, revision) in [
        ('has the post', LatestVideoRevisionFound(_event())),
        ('does not answer', const LatestVideoRevisionUnknown()),
      ]) {
        test('keeps its files open while the relay $name', () async {
          answerKeep();
          answerNoPost();
          answerRelay(revision);
          postVideo = (_) async => false;

          await expectLater(
            repository.show(_unposted()),
            failsWith(PrivateVideoFailure.notFullyHidden),
          );
          await expectLater(
            repository.hideAgain(_unposted()),
            failsWith(PrivateVideoFailure.unavailable),
          );

          expect(sent, isNot(contains('ab owner')));
          expect(await repository.mayBePosted(_unposted()), isTrue);
        });
      }

      test('is not out once the relay answered that it has none', () async {
        expect(await repository.mayBePosted(_unposted()), isFalse);
        expect(sent, equals(['read']));
        // A posted video is hidden or not, whatever the relay still serves.
        expect(await repository.mayBePosted(_hidden(_video())), isFalse);
        expect(sent, equals(['read']));
      });

      test('is hidden again although the server knows no post', () async {
        answerNoPost();
        expect(
          await repository.hideAgain(_unposted()),
          equals(HiddenFilesAccess.ownerOnly),
        );
        await expectLater(
          repository.hideAgain(_hidden(_video())),
          failsWith(PrivateVideoFailure.notFound),
        );
      });

      test('is deleted with its files', () async {
        answerKeep();
        answerDelete();

        expect(await repository.deleteUnposted(_unposted()), isNull);

        expect(sent, equals(['read', 'forget', 'delete ab', 'delete cd']));
      });

      test('is handed over for a deletion request when it went out', () async {
        answerKeep();
        final post = _event();
        answerRelay(LatestVideoRevisionFound(post));

        final posted = await repository.deleteUnposted(_unposted());

        expect(posted?.video.id, equals(post.id));
        expect(posted?.wasPosted, isTrue);
        expect(sent, equals(['read', 'forget']));
      });

      test('is not deleted while the relay does not answer', () async {
        answerKeep();
        answerRelay(const LatestVideoRevisionUnknown());

        await expectLater(
          repository.deleteUnposted(_unposted()),
          failsWith(PrivateVideoFailure.unavailable),
        );
        expect(sent, equals(['read']));
      });

      test('keeps its files when it could not be deleted', () async {
        answerKeep(failure: 500);
        await expectLater(
          repository.deleteUnposted(_unposted()),
          failsWith(PrivateVideoFailure.unavailable),
        );
        verifyNever(() => media.deleteBlob(sha256: any(named: 'sha256')));
      });
    });

    void answerOpen(String sha256, {required bool isOpen}) => when(
      () => media.isBlobPublic(sha256),
    ).thenAnswer((_) async => isOpen);

    group('openFiles', () {
      const captionEvent = '39307:author:subtitles:clip';
      final urls = [
        '$_media/$_videoHash.mp4',
        '$_media/$_thumbnailHash.jpg',
        captionEvent,
        null,
      ];

      test('opens only what is closed', () async {
        answerOpen(_videoHash, isOpen: false);
        answerOpen(_thumbnailHash, isOpen: true);

        await repository.openFiles(urls);

        expect(sent, equals(['ab public']));
      });

      for (final (result, stops) in [
        (BlobVisibilityResult.failed, true),
        // Stored, while cached copies are still being cleared.
        (BlobVisibilityResult.pendingPurge, false),
        (BlobVisibilityResult.shared, false),
      ]) {
        test('${stops ? 'stops' : 'goes on'} after ${result.name}', () async {
          answerOpen(_videoHash, isOpen: false);
          answerOpen(_thumbnailHash, isOpen: true);
          answerFile(_videoHash, result);

          await expectLater(
            repository.openFiles(urls),
            stops ? throwsA(isA<PrivateVideoException>()) : completes,
          );
        });
      }
    });

    group('hasOpenFiles', () {
      test('finds a cover that is still open', () async {
        answerOpen(_videoHash, isOpen: false);
        answerOpen(_thumbnailHash, isOpen: true);

        expect(await repository.hasOpenFiles(_video()), isTrue);
      });

      test('ignores files on another server', () async {
        answerOpen(_thumbnailHash, isOpen: false);

        expect(
          await repository.hasOpenFiles(
            _video(videoUrl: 'https://other.example.com/$_videoHash.mp4'),
          ),
          isFalse,
        );
        verifyNever(() => media.isBlobPublic(_videoHash));
      });
    });

    group('fetchPage', () {
      void answerPages(List<PrivateVideosResponse> pages) => when(
        () => api.getPrivateVideos(
          requestUri: any(named: 'requestUri'),
          authHeaders: any(named: 'authHeaders'),
        ),
      ).thenAnswer((_) async => pages.removeAt(0));

      PrivateVideoEntry entry(String dTag) => PrivateVideoEntry(
        event: _event(dTag: dTag).toJson(),
        hiddenAt: 1798500000,
        stats: const PrivateVideoStats(
          reactions: 12,
          comments: 3,
          reposts: 1,
          views: 480,
        ),
      );

      test('maps the videos with what they kept', () async {
        answerPages([
          PrivateVideosResponse(
            videos: [
              entry('clip'),
              const PrivateVideoEntry(event: {'id': 'broken'}, hiddenAt: 0),
            ],
            nextCursor: '7',
          ),
        ]);

        final page = await repository.fetchPage();

        expect(page.nextCursor, equals('7'));
        final video = page.videos.single;
        expect(video.video.stableId, equals('clip'));
        expect(
          (video.likes, video.comments, video.reposts, video.loops),
          equals((12, 3, 1, 480)),
        );
      });

      test('reports an unreachable server', () async {
        when(
          () => api.getPrivateVideos(
            requestUri: any(named: 'requestUri'),
            authHeaders: any(named: 'authHeaders'),
          ),
        ).thenThrow(const FunnelcakeTimeoutException('url'));
        await expectLater(
          repository.fetchPage(),
          throwsA(
            isA<PrivateVideoException>().having(
              (e) => e.failure,
              'failure',
              PrivateVideoFailure.unavailable,
            ),
          ),
        );
      });

      test('fetchAll reads every page and repeats no video', () async {
        answerPages([
          PrivateVideosResponse(
            videos: [entry('a'), entry('b')],
            nextCursor: '7',
          ),
          PrivateVideosResponse(videos: [entry('b'), entry('c')]),
        ]);
        final videos = await repository.fetchAll();
        expect(
          [for (final video in videos) video.video.stableId],
          equals(['a', 'b', 'c']),
        );
      });

      test('fetchAll signs without asking when it is told to', () async {
        answerPages([
          PrivateVideosResponse(videos: [entry('a')]),
        ]);
        await repository.fetchAll(allowUserInteraction: false);
        verify(
          () => nip98.createAuthToken(
            url: any(named: 'url'),
            method: HttpMethod.get,
            payload: any(named: 'payload'),
            reuseCached: any(named: 'reuseCached'),
            allowUserInteraction: false,
          ),
        ).called(1);
      });

      test('find reads on until it has the video', () async {
        answerPages([
          PrivateVideosResponse(videos: [entry('first')], nextCursor: '7'),
          PrivateVideosResponse(videos: [entry('clip')]),
        ]);
        expect((await repository.find('clip'))?.video.stableId, 'clip');
      });

      test('find ends after the last page', () async {
        answerPages([
          PrivateVideosResponse(videos: [entry('first')]),
        ]);
        expect(await repository.find('clip'), isNull);
      });
    });
  });
}
