import 'dart:io';

import 'package:dm_repository/dm_repository.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/models/divine_video_clip.dart';
import 'package:openvine/models/divine_video_draft.dart';
import 'package:openvine/services/dm_video_encryption.dart';
import 'package:openvine/services/draft_dm_sender.dart';
import 'package:openvine/services/video_dm_outbox.dart';
import 'package:path/path.dart' as path;
import 'package:pro_video_editor/pro_video_editor.dart';

import '../helpers/test_pubkeys.dart';

class _MockOutbox extends Mock implements VideoDmOutbox {}

const _draftId = 'saved-draft';

void main() {
  final sender = testPubkeyFromSeed(1);
  final recipient = testPubkeyFromSeed(2);
  final conversationId = DmRepository.computeConversationId([
    sender,
    recipient,
  ]);

  late Directory directory;
  late File source;
  late File output;
  late _MockOutbox outbox;
  late DraftDmSender draftSender;
  late DivineVideoDraft? draft;
  late bool ownsSession;
  late bool exported;
  late Future<File> Function() export;
  late Future<void> Function() sign;
  late List<String> steps;
  late DmSendPolicyDecision policy;
  late bool blocked;
  late String? coverBlurhash;

  DivineVideoClip clip(File file) => DivineVideoClip(
    id: path.basenameWithoutExtension(file.path),
    video: EditorVideo.file(file.path),
    duration: const Duration(seconds: 3),
    recordedAt: DateTime.utc(2026),
    originalAspectRatio: 9 / 16,
    targetAspectRatio: AspectRatio.vertical,
  );

  setUpAll(() => registerFallbackValue(File('project.divinedraft')));

  setUp(() async {
    directory = await Directory.systemTemp.createTemp('draft-sender-test-');
    addTearDown(() => directory.delete(recursive: true));

    source = await File(path.join(directory.path, 'source.mp4')).writeAsString(
      'source',
    );
    output = File(path.join(directory.path, 'project.divinedraft'));
    draft = DivineVideoDraft.create(
      id: _draftId,
      clips: [clip(source)],
      title: 'Feedback draft',
      description: '',
      hashtags: const {},
      selectedApproach: 'default',
    );
    ownsSession = true;
    exported = false;
    policy = DmSendPolicyDecision.allowed;
    blocked = false;
    coverBlurhash = 'LEHV6nWB2yk8pyo0adR*.7kCMdnj';
    steps = [];
    sign = () async {};
    export = () {
      steps.add('export');
      return output.writeAsString('export');
    };
    outbox = _MockOutbox();
    draftSender = DraftDmSender(
      senderPubkey: sender,
      recipientPubkeys: [recipient],
      loadDraft: (id) async => id == _draftId ? draft : null,
      signDraft: (draftToSign) {
        expect(draftToSign, same(draft));
        steps.add('sign');
        return sign();
      },
      exportDraft: (draftToExport) {
        expect(draftToExport, same(draft));
        exported = true;
        return export();
      },
      readCoverBlurhash: (draftToRead) async {
        expect(draftToRead, same(draft));
        return coverBlurhash;
      },
      ownsSession: () => ownsSession,
      sendPolicy: (_) async => policy,
      isBlocked: (pubkey) => pubkey == recipient && blocked,
      outbox: outbox,
    );
  });

  group(DraftDmSender, () {
    group('send', () {
      test("queues the export with the draft's title and blurhash", () async {
        final outcome = await draftSender.send(_draftId);

        expect(outcome, DraftDmSendOutcome.queued);
        verify(
          () => outbox.sendDraft(
            conversationId: conversationId,
            recipientPubkeys: [recipient],
            file: output,
            title: 'Feedback draft',
            blurhash: 'LEHV6nWB2yk8pyo0adR*.7kCMdnj',
          ),
        ).called(1);
        expect(await source.readAsString(), 'source');
        expect(output.existsSync(), isTrue);
      });

      test("hands the outbox the draft's cover image for this device's "
          'card', () async {
        draft = draft!.copyWith(customThumbnailPath: '/drafts/cover.jpg');

        await draftSender.send(_draftId);

        verify(
          () => outbox.sendDraft(
            conversationId: conversationId,
            recipientPubkeys: [recipient],
            file: output,
            title: 'Feedback draft',
            blurhash: 'LEHV6nWB2yk8pyo0adR*.7kCMdnj',
            coverPath: '/drafts/cover.jpg',
          ),
        ).called(1);
      });

      test('still sends when the cover cannot be read', () async {
        coverBlurhash = null;

        final outcome = await draftSender.send(_draftId);

        expect(outcome, DraftDmSendOutcome.queued);
        verify(
          () => outbox.sendDraft(
            conversationId: conversationId,
            recipientPubkeys: [recipient],
            file: output,
            title: 'Feedback draft',
          ),
        ).called(1);
      });

      test('does not sign, export or send a local draft picked before its audience changed', () async {
        draft = draft!.copyWith(publishStatus: PublishStatus.localOnly);
        expect(await draftSender.send(_draftId), DraftDmSendOutcome.failed);
        expect(steps, isEmpty);
        expect(exported, isFalse);
        verifyZeroInteractions(outbox);
      });

      test('signs the draft before exporting it', () async {
        await draftSender.send(_draftId);

        expect(steps, ['sign', 'export']);
      });

      test('fails without exporting a draft that cannot be read', () async {
        draft = null;

        final outcome = await draftSender.send(_draftId);

        expect(outcome, DraftDmSendOutcome.failed);
        expect(exported, isFalse);
        verifyZeroInteractions(outbox);
      });

      test('exports nothing if the account switches while signing', () async {
        sign = () async => ownsSession = false;

        final outcome = await draftSender.send(_draftId);

        expect(outcome, DraftDmSendOutcome.accountChanged);
        expect(steps, ['sign']);
        verifyZeroInteractions(outbox);
      });

      test('reports an export failure without sending the source', () async {
        export = () async => throw StateError('export failed');

        final outcome = await draftSender.send(_draftId);

        expect(outcome, DraftDmSendOutcome.failed);
        verifyZeroInteractions(outbox);
        expect(source.existsSync(), isTrue);
      });

      test('reports a draft too large to send', () async {
        export = () async => throw const DmVideoTooLargeException(1);

        final outcome = await draftSender.send(_draftId);

        expect(outcome, DraftDmSendOutcome.tooLarge);
        verifyZeroInteractions(outbox);
      });

      test('cleans up if the account switches while exporting', () async {
        export = () async {
          ownsSession = false;
          return output.writeAsString('abandoned export');
        };

        final outcome = await draftSender.send(_draftId);

        expect(outcome, DraftDmSendOutcome.accountChanged);
        expect(output.existsSync(), isFalse);
        verifyZeroInteractions(outbox);
      });

      test('rechecks recipient permissions after exporting', () async {
        export = () async {
          policy = DmSendPolicyDecision.temporarilyBlocked;
          return output.writeAsString('blocked export');
        };

        final outcome = await draftSender.send(_draftId);

        expect(outcome, DraftDmSendOutcome.blocked);
        expect(output.existsSync(), isFalse);
        verifyZeroInteractions(outbox);
      });

      test('refuses a retired recipient before exporting', () async {
        policy = DmSendPolicyDecision.terminallyBlockedRetain;

        final outcome = await draftSender.send(_draftId);

        expect(outcome, DraftDmSendOutcome.retiredRecipient);
        expect(exported, isFalse);
        verifyZeroInteractions(outbox);
      });

      test(
        'does not export or send for a recipient the user has blocked',
        () async {
          blocked = true;

          final outcome = await draftSender.send(_draftId);

          expect(outcome, DraftDmSendOutcome.recipientBlockedByUs);
          expect(exported, isFalse);
          verifyZeroInteractions(outbox);
        },
      );
    });

    group('to a group', () {
      final secondMember = testPubkeyFromSeed(3);
      late Map<String, DmSendPolicyDecision> policies;
      late Set<String> blockedMembers;

      DraftDmSender groupSender() => DraftDmSender(
        senderPubkey: sender,
        recipientPubkeys: [recipient, secondMember],
        loadDraft: (id) async => id == _draftId ? draft : null,
        signDraft: (_) async {},
        exportDraft: (_) => output.writeAsString('export'),
        readCoverBlurhash: (_) async => coverBlurhash,
        ownsSession: () => ownsSession,
        sendPolicy: (pubkey) async =>
            policies[pubkey] ?? DmSendPolicyDecision.allowed,
        isBlocked: blockedMembers.contains,
        outbox: outbox,
      );

      setUp(() {
        policies = {};
        blockedMembers = {};
      });

      test('queues the draft for every member in the group thread', () async {
        final outcome = await groupSender().send(_draftId);

        expect(outcome, DraftDmSendOutcome.queued);
        verify(
          () => outbox.sendDraft(
            conversationId: DmRepository.computeConversationId([
              sender,
              recipient,
              secondMember,
            ]),
            recipientPubkeys: [recipient, secondMember],
            file: output,
            title: 'Feedback draft',
            blurhash: 'LEHV6nWB2yk8pyo0adR*.7kCMdnj',
          ),
        ).called(1);
      });

      test('refuses the group when one member may not be messaged', () async {
        policies[secondMember] = DmSendPolicyDecision.temporarilyBlocked;

        final outcome = await groupSender().send(_draftId);

        expect(outcome, DraftDmSendOutcome.blocked);
        verifyZeroInteractions(outbox);
      });

      test('still sends when the user blocked only some members', () async {
        blockedMembers.add(secondMember);

        final outcome = await groupSender().send(_draftId);

        expect(outcome, DraftDmSendOutcome.queued);
      });

      test('refuses when the user blocked every member', () async {
        blockedMembers.addAll([recipient, secondMember]);

        final outcome = await groupSender().send(_draftId);

        expect(outcome, DraftDmSendOutcome.recipientBlockedByUs);
        verifyZeroInteractions(outbox);
      });
    });
  });
}
