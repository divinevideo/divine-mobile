// ABOUTME: Regression tests for posting and deleting a comment through a
// ABOUTME: NostrClient whose cached public key has not been filled yet (#8321).

import 'package:comments_repository/comments_repository.dart';
import 'package:mocktail/mocktail.dart';
import 'package:nostr_client/nostr_client.dart';
import 'package:nostr_sdk/nostr_sdk.dart';
import 'package:test/test.dart';

class _MockNostrClient extends Mock implements NostrClient {}

class _FakeEvent extends Fake implements Event {}

/// A point on secp256k1, so it is a key an account can own.
const _ownerPubkey =
    'eeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeeee';
const _rootAuthorPubkey =
    'dddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddddd';
const _rootEventId =
    'aaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa';
const _commentId =
    '1111111111111111111111111111111111111111111111111111111111111111';

void main() {
  group(CommentsRepository, () {
    late _MockNostrClient nostrClient;
    late CommentsRepository repository;

    setUpAll(() {
      registerFallbackValue(_FakeEvent());
      registerFallbackValue(Duration.zero);
    });

    setUp(() {
      nostrClient = _MockNostrClient();
      repository = CommentsRepository(nostrClient: nostrClient);
    });

    /// The window between the app handing this client to its repositories and
    /// the client's `initialize()` filling the key cache: the cached read is
    /// empty, and the signer cannot produce a key yet either.
    void stubOwnerKeyNotYetCached() {
      when(() => nostrClient.publicKey).thenReturn('');
      when(() => nostrClient.hasKeys).thenReturn(false);
      when(() => nostrClient.resolvePublicKey()).thenAnswer((_) async => null);
    }

    void stubOwnerKeyCached() {
      when(() => nostrClient.publicKey).thenReturn(_ownerPubkey);
      when(() => nostrClient.hasKeys).thenReturn(true);
      when(
        () => nostrClient.resolvePublicKey(),
      ).thenAnswer((_) async => _ownerPubkey);
    }

    /// The signer already holds the key, but nothing has refreshed the
    /// client's cache from it yet: only resolving reaches it.
    void stubOwnerKeyOnlyFromSigner() {
      when(() => nostrClient.publicKey).thenReturn('');
      when(() => nostrClient.hasKeys).thenReturn(false);
      when(
        () => nostrClient.resolvePublicKey(),
      ).thenAnswer((_) async => _ownerPubkey);
    }

    Future<Comment> postComment() => repository.postComment(
      content: 'Nice loop',
      rootEventId: _rootEventId,
      rootEventKind: EventKind.videoVertical,
      rootEventAuthorPubkey: _rootAuthorPubkey,
    );

    group('postComment', () {
      setUp(() {
        when(() => nostrClient.publishEvent(any())).thenAnswer(
          (invocation) async => PublishSuccess(
            event: invocation.positionalArguments.first as Event,
          ),
        );
      });

      test(
        'fails with a $CommentsRepositoryException, not a raw ArgumentError, '
        'while the owner key is not cached yet',
        () async {
          stubOwnerKeyNotYetCached();

          await expectLater(
            postComment,
            throwsA(isA<CommentsRepositoryException>()),
          );
          verifyNever(() => nostrClient.publishEvent(any()));
        },
      );

      test(
        'publishes the comment as the owner once the key is cached',
        () async {
          stubOwnerKeyCached();

          final comment = await postComment();

          expect(comment.authorPubkey, equals(_ownerPubkey));
          final published =
              verify(
                    () => nostrClient.publishEvent(captureAny()),
                  ).captured.single
                  as Event;
          expect(published.pubkey, equals(_ownerPubkey));
        },
      );

      test(
        'publishes the comment as the owner the signer resolves '
        'while the key cache is still empty',
        () async {
          stubOwnerKeyOnlyFromSigner();

          final comment = await postComment();

          expect(comment.authorPubkey, equals(_ownerPubkey));
          final published =
              verify(
                    () => nostrClient.publishEvent(captureAny()),
                  ).captured.single
                  as Event;
          expect(published.pubkey, equals(_ownerPubkey));
        },
      );
    });

    group('deleteComment', () {
      setUp(() {
        when(
          () => nostrClient.publishEventAwaitOk(
            any(),
            timeout: any(named: 'timeout'),
          ),
        ).thenAnswer(
          (invocation) async => PublishOutcome(
            eventId: (invocation.positionalArguments.first as Event).id,
            acceptedBy: const ['wss://relay.test'],
            rejectedBy: const {},
            noResponseFrom: const [],
          ),
        );
      });

      test(
        'fails with a $CommentsRepositoryException, not a raw ArgumentError, '
        'while the owner key is not cached yet',
        () async {
          stubOwnerKeyNotYetCached();

          await expectLater(
            () => repository.deleteComment(commentId: _commentId),
            throwsA(isA<CommentsRepositoryException>()),
          );
          verifyNever(
            () => nostrClient.publishEventAwaitOk(
              any(),
              timeout: any(named: 'timeout'),
            ),
          );
        },
      );

      test(
        'publishes the deletion request as the owner once the key is cached',
        () async {
          stubOwnerKeyCached();

          await repository.deleteComment(commentId: _commentId);

          final published =
              verify(
                    () => nostrClient.publishEventAwaitOk(
                      captureAny(),
                      timeout: any(named: 'timeout'),
                    ),
                  ).captured.single
                  as Event;
          expect(published.pubkey, equals(_ownerPubkey));
          expect(published.kind, equals(EventKind.eventDeletion));
        },
      );

      test(
        'publishes the deletion request as the owner the signer resolves '
        'while the key cache is still empty',
        () async {
          stubOwnerKeyOnlyFromSigner();

          await repository.deleteComment(commentId: _commentId);

          final published =
              verify(
                    () => nostrClient.publishEventAwaitOk(
                      captureAny(),
                      timeout: any(named: 'timeout'),
                    ),
                  ).captured.single
                  as Event;
          expect(published.pubkey, equals(_ownerPubkey));
        },
      );
    });
  });
}
