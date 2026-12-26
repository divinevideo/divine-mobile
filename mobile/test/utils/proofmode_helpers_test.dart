// ABOUTME: Tests for ProofMode helper utilities
// ABOUTME: Validates VideoEvent extension methods for extracting verification levels from Nostr tags

import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:models/models.dart';
import 'package:openvine/extensions/video_event_extensions.dart';
import 'package:openvine/services/video_source_visibility_policy.dart';
import 'package:openvine/utils/proofmode_helpers.dart';

void main() {
  group('ProofMode VideoEvent Extensions', () {
    test('detects verified_mobile level correctly', () {
      final video = VideoEvent(
        id: 'test1',
        pubkey: 'pubkey1',
        createdAt: DateTime.now().millisecondsSinceEpoch,
        content: 'test video',
        timestamp: DateTime.now(),
        rawTags: const {
          'verification': 'verified_mobile',
          'proofmode': '{"test": "data"}',
          'pgp_fingerprint': 'ABC123',
        },
      );

      expect(video.getVerificationLevel(), VerificationLevel.verifiedMobile);
      expect(video.isVerifiedMobile, isTrue);
      expect(video.isVerifiedWeb, isFalse);
      expect(video.hasBasicProof, isFalse);
      expect(video.hasProofMode, isTrue);
      expect(video.shouldShowProofModeBadge, isFalse);
    });

    test('detects verified_web level correctly', () {
      final video = VideoEvent(
        id: 'test2',
        pubkey: 'pubkey2',
        createdAt: DateTime.now().millisecondsSinceEpoch,
        content: 'test video',
        timestamp: DateTime.now(),
        rawTags: const {
          'verification': 'verified_web',
          'proofmode': '{"test": "data"}',
        },
      );

      expect(video.getVerificationLevel(), VerificationLevel.verifiedWeb);
      expect(video.isVerifiedMobile, isFalse);
      expect(video.isVerifiedWeb, isTrue);
      expect(video.hasBasicProof, isFalse);
      expect(video.hasProofMode, isTrue);
      expect(video.shouldShowProofModeBadge, isFalse);
    });

    test('detects basic_proof level correctly', () {
      final video = VideoEvent(
        id: 'test3',
        pubkey: 'pubkey3',
        createdAt: DateTime.now().millisecondsSinceEpoch,
        content: 'test video',
        timestamp: DateTime.now(),
        rawTags: const {
          'verification': 'basic_proof',
          'pgp_fingerprint': 'ABC123',
        },
      );

      expect(video.getVerificationLevel(), VerificationLevel.basicProof);
      expect(video.isVerifiedMobile, isFalse);
      expect(video.isVerifiedWeb, isFalse);
      expect(video.hasBasicProof, isTrue);
      expect(video.hasProofMode, isTrue);
      expect(video.shouldShowProofModeBadge, isFalse);
    });

    test('detects unverified when no proof tags present', () {
      final video = VideoEvent(
        id: 'test4',
        pubkey: 'pubkey4',
        createdAt: DateTime.now().millisecondsSinceEpoch,
        content: 'test video',
        timestamp: DateTime.now(),
      );

      expect(video.getVerificationLevel(), VerificationLevel.unverified);
      expect(video.isVerifiedMobile, isFalse);
      expect(video.isVerifiedWeb, isFalse);
      expect(video.hasBasicProof, isFalse);
      expect(video.hasProofMode, isFalse);
      expect(video.shouldShowProofModeBadge, isFalse);
    });

    test('hasProofMode reflects manifest proof content', () {
      // A proofmode manifest with no proof-signal field is an unverified
      // shell, not proof — tag presence alone is not enough.
      var video = VideoEvent(
        id: 'test5',
        pubkey: 'pubkey5',
        createdAt: DateTime.now().millisecondsSinceEpoch,
        content: 'test video',
        timestamp: DateTime.now(),
        rawTags: const {'proofmode': '{"test": "data"}'},
      );

      expect(video.hasProofMode, isFalse);

      // A manifest carrying a real proof signal (PGP signature) is proof.
      video = VideoEvent(
        id: 'test6',
        pubkey: 'pubkey6',
        createdAt: DateTime.now().millisecondsSinceEpoch,
        content: 'test video',
        timestamp: DateTime.now(),
        rawTags: {
          'proofmode': jsonEncode({'pgpSignature': 'SIG-DATA'}),
        },
      );

      expect(video.hasProofMode, isTrue);
    });

    test('extracts proof manifest correctly', () {
      const manifestJson = '{"sessionId": "test", "frameHashes": []}';
      final video = VideoEvent(
        id: 'test7',
        pubkey: 'pubkey7',
        createdAt: DateTime.now().millisecondsSinceEpoch,
        content: 'test video',
        timestamp: DateTime.now(),
        rawTags: const {'proofmode': manifestJson},
      );

      expect(video.proofModeManifest, manifestJson);
    });

    test('extracts device attestation correctly', () {
      const attestation = 'ATTESTATION_TOKEN_123';
      final video = VideoEvent(
        id: 'test8',
        pubkey: 'pubkey8',
        createdAt: DateTime.now().millisecondsSinceEpoch,
        content: 'test video',
        timestamp: DateTime.now(),
        rawTags: const {'device_attestation': attestation},
      );

      expect(video.proofModeDeviceAttestation, attestation);
    });

    test(
      'extracts PGP signature from proofmode manifest pgpSignature field',
      () {
        const signature = '-----BEGIN PGP SIGNATURE-----\n...\n-----END-----';
        final video = VideoEvent(
          id: 'test9',
          pubkey: 'pubkey9',
          createdAt: DateTime.now().millisecondsSinceEpoch,
          content: 'test video',
          timestamp: DateTime.now(),
          rawTags: {
            'proofmode': jsonEncode({'pgpSignature': signature}),
          },
        );

        expect(video.proofModePgpFingerprint, signature);
      },
    );

    test(
      'returns null when proofmode manifest is missing pgpSignature field',
      () {
        final video = VideoEvent(
          id: 'test10',
          pubkey: 'pubkey10',
          createdAt: DateTime.now().millisecondsSinceEpoch,
          content: 'test video',
          timestamp: DateTime.now(),
          rawTags: const {
            'proofmode': '{"publicKey":"abc"}',
          },
        );

        expect(video.proofModePgpFingerprint, isNull);
      },
    );

    test('returns null when proofmode tag is absent', () {
      final video = VideoEvent(
        id: 'test11',
        pubkey: 'pubkey11',
        createdAt: DateTime.now().millisecondsSinceEpoch,
        content: 'test video',
        timestamp: DateTime.now(),
      );

      expect(video.proofModePgpFingerprint, isNull);
    });

    test('returns null when proofmode manifest is malformed JSON', () {
      final video = VideoEvent(
        id: 'test12',
        pubkey: 'pubkey12',
        createdAt: DateTime.now().millisecondsSinceEpoch,
        content: 'test video',
        timestamp: DateTime.now(),
        rawTags: const {'proofmode': 'not-json'},
      );

      expect(video.proofModePgpFingerprint, isNull);
      expect(video.proofModeManifestJson, isNull);
    });
  });

  group('proof the backend verified', () {
    VideoEvent video({
      Map<String, String> tags = const {},
      ProofVerificationSummary? summary,
    }) => VideoEvent(
      id: 'verified1',
      pubkey: 'pubkey1',
      createdAt: 1757385263,
      content: '',
      timestamp: DateTime.fromMillisecondsSinceEpoch(1757385263 * 1000),
      rawTags: tags,
      proofSummary: summary,
    );

    ProofVerificationSummary summary(String status, String level) =>
        ProofVerificationSummary(status: status, level: level, version: 1);

    test("does not take the video's own verification tag for it", () {
      final tagged = video(tags: const {'verification': 'verified_mobile'});

      // The tag alone still sets the level the publisher claims.
      expect(tagged.isVerifiedMobile, isTrue);
      expect(tagged.hasVerifiedProof, isFalse);
      expect(tagged.hasVerifiedMobileProof, isFalse);
    });

    test('is the mobile level when the backend verified that', () {
      final verified = video(summary: summary('verified', 'verified_mobile'));

      expect(verified.hasVerifiedProof, isTrue);
      expect(verified.hasVerifiedMobileProof, isTrue);
    });

    test('is verified, not mobile, at the web level', () {
      final verified = video(summary: summary('verified', 'verified_web'));

      expect(verified.hasVerifiedProof, isTrue);
      expect(verified.hasVerifiedMobileProof, isFalse);
    });

    test('is not verified while the backend has only seen the proof', () {
      final seen = video(
        tags: const {'verification': 'verified_mobile'},
        summary: summary('present', 'verified_mobile'),
      );

      expect(seen.hasVerifiedProof, isFalse);
      expect(seen.hasVerifiedMobileProof, isFalse);
    });

    test('is not verified below the web level', () {
      final basic = video(summary: summary('verified', 'basic_proof'));

      expect(basic.hasVerifiedProof, isFalse);
    });
  });

  group('what the backend says about the proof', () {
    const proofTags = {
      'verification': 'verified_mobile',
      'device_attestation': 'token',
    };
    const divineUrl = 'https://media.divine.video/clip.mp4';
    const otherUrl = 'https://example.com/clip.mp4';

    ProofVerificationSummary answer(
      String status, [
      Map<String, bool?> checks = const {},
    ]) => ProofVerificationSummary(status: status, version: 1, checks: checks);

    VideoEvent video({
      required ProofVerificationSummary? summary,
      required bool tagged,
      required String url,
      Map<String, String> extraTags = const {},
      bool isVerifiedArchive = false,
      bool isArchiveVerificationUnknown = false,
    }) => VideoEvent(
      id: 'judged',
      pubkey: 'pubkey1',
      createdAt: 1757385263,
      content: '',
      timestamp: DateTime.fromMillisecondsSinceEpoch(1757385263 * 1000),
      videoUrl: url,
      rawTags: {if (tagged) ...proofTags, ...extraTags},
      proofSummary: summary,
      isVerifiedArchive: isVerifiedArchive,
      isArchiveVerificationUnknown: isArchiveVerificationUnknown,
    );

    bool hiddenByVerifiedOnly(VideoEvent video) =>
        VideoSourceVisibilityPolicy.isHiddenBySourcePreferences(
          video,
          divineHostedOnly: false,
          verifiedOnly: true,
          viewerPubkey: null,
        );

    final answers = [
      (name: 'verified', summary: answer('verified'), tagged: true, bare: true),
      (
        name: 'invalid',
        summary: answer('invalid'),
        tagged: false,
        bare: false,
      ),
      (
        name: 'present with a failed check',
        summary: answer('present', const {'device_attestation_valid': false}),
        tagged: false,
        bare: false,
      ),
      (
        name: 'a status this version does not know',
        summary: answer('unverified'),
        tagged: false,
        bare: false,
      ),
      (name: 'present', summary: answer('present'), tagged: false, bare: false),
      (name: 'unknown', summary: answer('unknown'), tagged: false, bare: false),
      (name: 'no answer', summary: null, tagged: false, bare: false),
    ];

    for (final (:name, :summary, tagged: withTags, bare: withoutTags)
        in answers) {
      for (final (tagged, isHumanMade) in [
        (true, withTags),
        (false, withoutTags),
      ]) {
        test('$name, ${tagged ? 'with' : 'without'} proof tags: '
            '${isHumanMade ? 'Human-Made' : 'no Human-Made'}', () {
          final onDivine = video(
            summary: summary,
            tagged: tagged,
            url: divineUrl,
          );
          final elsewhere = video(
            summary: summary,
            tagged: tagged,
            url: otherUrl,
          );

          expect(onDivine.shouldShowProofModeBadge, equals(isHumanMade));
          expect(elsewhere.shouldShowProofModeBadge, equals(isHumanMade));
          // Without the badge only a file hosted elsewhere is Not Divine.
          expect(onDivine.shouldShowNotDivineBadge, isFalse);
          expect(elsewhere.shouldShowNotDivineBadge, equals(!isHumanMade));
          expect(hiddenByVerifiedOnly(onDivine), equals(!isHumanMade));
          expect(hiddenByVerifiedOnly(elsewhere), equals(!isHumanMade));
        });
      }

      test('$name: an archived Vine stays without either badge', () {
        for (final tagged in [true, false]) {
          for (final (isVerifiedArchive, isUnknown) in [
            (true, false),
            (false, true),
          ]) {
            final vine = video(
              summary: summary,
              tagged: tagged,
              url: otherUrl,
              extraTags: const {'platform': 'vine'},
              isVerifiedArchive: isVerifiedArchive,
              isArchiveVerificationUnknown: isUnknown,
            );

            expect(vine.countsAsArchiveVine, isTrue);
            expect(vine.shouldShowProofModeBadge, isFalse);
            expect(vine.shouldShowNotDivineBadge, isFalse);
            expect(hiddenByVerifiedOnly(vine), isFalse);
          }
        }
      });
    }
  });

  group('Original Vine Detection', () {
    test('detects original vine via platform field from Funnelcake', () {
      final video = VideoEvent(
        id: 'vine1',
        pubkey: 'pubkey1',
        createdAt: DateTime.now().millisecondsSinceEpoch,
        content: 'classic vine',
        timestamp: DateTime.now(),
        rawTags: const {'platform': 'vine'},
        originalLoops: 1000000,
      );

      expect(video.isOriginalVine, isTrue);
    });

    test('does not detect as original vine without platform tag', () {
      final video = VideoEvent(
        id: 'vine2',
        pubkey: 'pubkey2',
        createdAt: DateTime.now().millisecondsSinceEpoch,
        content: 'new vine',
        timestamp: DateTime.now(),
      );

      expect(video.isOriginalVine, isFalse);
    });

    test('does not detect as original vine with engagement loops only', () {
      // New video with engagement loops from Funnelcake but no
      // platform: vine — must NOT be classified as archive vine
      final video = VideoEvent(
        id: 'vine3',
        pubkey: 'pubkey3',
        createdAt: DateTime.now().millisecondsSinceEpoch,
        content: 'new office',
        timestamp: DateTime.now(),
        rawTags: const {'client': 'diVine'},
        originalLoops: 10,
      );

      expect(video.isOriginalVine, isFalse);
    });

    test('does not detect non-vine platform as original vine', () {
      final video = VideoEvent(
        id: 'vine4',
        pubkey: 'pubkey4',
        createdAt: DateTime.now().millisecondsSinceEpoch,
        content: 'some video',
        timestamp: DateTime.now(),
        rawTags: const {'platform': 'youtube'},
      );

      expect(video.isOriginalVine, isFalse);
    });

    test('cannot be spoofed with loops tag alone', () {
      // Someone publishes a Nostr event with a loops tag but no
      // server-controlled platform field — must NOT be classified
      final video = VideoEvent(
        id: 'vine5',
        pubkey: 'pubkey5',
        createdAt: DateTime.now().millisecondsSinceEpoch,
        content: 'fake vine attempt',
        timestamp: DateTime.now(),
        rawTags: const {'loops': '999999'},
        originalLoops: 999999,
      );

      expect(video.isOriginalVine, isFalse);
    });
  });

  group('Combined Badge Display Logic', () {
    test('hides the ProofMode badge on verified archive Vines', () {
      final video = VideoEvent(
        id: 'combo1',
        proofSummary: const ProofVerificationSummary(
          status: 'verified',
          level: 'verified_mobile',
          version: 1,
        ),
        pubkey: 'pubkey1',
        createdAt: DateTime.now().millisecondsSinceEpoch,
        content: 'verified original vine',
        timestamp: DateTime.now(),
        rawTags: const {'verification': 'verified_mobile', 'platform': 'vine'},
        originalLoops: 500000,
        isVerifiedArchive: true,
      );

      expect(video.shouldShowProofModeBadge, isFalse);
      expect(video.isOriginalVine, isTrue);
      expect(video.hasProofMode, isTrue);
    });

    test(
      'a self-applied platform=vine tag does not hide the ProofMode badge',
      () {
        final video = VideoEvent(
          id: 'combo1b',
          proofSummary: const ProofVerificationSummary(
            status: 'verified',
            level: 'verified_mobile',
            version: 1,
          ),
          pubkey: 'pubkey1',
          createdAt: DateTime.now().millisecondsSinceEpoch,
          content: 'self-tagged upload with proof',
          timestamp: DateTime.now(),
          rawTags: const {
            'verification': 'verified_mobile',
            'platform': 'vine',
          },
        );

        expect(video.shouldShowProofModeBadge, isTrue);
      },
    );

    test(
      'a platform=vine tag hides the ProofMode badge while funnelcake '
      'cannot check the archive',
      () {
        final video = VideoEvent(
          id: 'combo1c',
          proofSummary: const ProofVerificationSummary(
            status: 'verified',
            level: 'verified_mobile',
            version: 1,
          ),
          pubkey: 'pubkey1',
          createdAt: DateTime.now().millisecondsSinceEpoch,
          content: 'tagged Vine the archive could not check',
          timestamp: DateTime.now(),
          rawTags: const {
            'verification': 'verified_mobile',
            'platform': 'vine',
          },
          isArchiveVerificationUnknown: true,
        );

        expect(video.shouldShowProofModeBadge, isFalse);
      },
    );

    test('shows only ProofMode badge for new verified videos', () {
      final video = VideoEvent(
        id: 'combo2',
        proofSummary: const ProofVerificationSummary(
          status: 'verified',
          level: 'verified_web',
          version: 1,
        ),
        pubkey: 'pubkey2',
        createdAt: DateTime.now().millisecondsSinceEpoch,
        content: 'new verified vine',
        timestamp: DateTime.now(),
        rawTags: const {'verification': 'verified_web'},
      );

      expect(video.shouldShowProofModeBadge, isTrue);
    });

    test('shows no badges for unverified new videos', () {
      final video = VideoEvent(
        id: 'combo4',
        pubkey: 'pubkey4',
        createdAt: DateTime.now().millisecondsSinceEpoch,
        content: 'plain new vine',
        timestamp: DateTime.now(),
      );

      expect(video.shouldShowProofModeBadge, isFalse);
    });

    test(
      'verified archive Vines never show ProofMode, even with proof tags',
      () {
        final video = VideoEvent(
          id: 'combo5',
          pubkey: 'pubkey5',
          createdAt: DateTime.now().millisecondsSinceEpoch,
          content: 'vine with all proof tags',
          timestamp: DateTime.now(),
          rawTags: const {
            'verification': 'verified_mobile',
            'proofmode': '{"test": "data"}',
            'pgp_fingerprint': 'ABC123',
            'device_attestation': 'ATTEST',
            'platform': 'vine',
          },
          originalLoops: 42000,
          isVerifiedArchive: true,
        );

        expect(video.shouldShowProofModeBadge, isFalse);
        expect(video.hasProofMode, isTrue);
        expect(video.isOriginalVine, isTrue);
      },
    );
  });
}
