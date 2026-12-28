// ABOUTME: Tests the provenance card of the desktop panel: what it claims about
// ABOUTME: a video, and that it claims nothing without proof

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:models/models.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/widgets/video_feed_item/metadata/metadata_provenance_card.dart';

import '../../../helpers/test_provider_overrides.dart';
import '../../../helpers/test_pubkeys.dart';

VideoEvent _video([
  Map<String, String> tags = const {},
  ProofVerificationSummary? proofSummary,
]) => VideoEvent(
  id: '1' * 64,
  pubkey: testPubkeyFromSeed(1),
  createdAt: 1757385263,
  content: '',
  timestamp: DateTime.fromMillisecondsSinceEpoch(1757385263 * 1000),
  rawTags: tags,
  proofSummary: proofSummary,
);

/// What the backend says of a proof it looked at.
ProofVerificationSummary _summary({
  required String status,
  required String level,
}) => ProofVerificationSummary(
  status: status,
  level: level,
  version: 1,
  checks: const {
    'device_attestation_present': true,
    'device_attestation_valid': true,
  },
);

void main() {
  final l10n = lookupAppLocalizations(const Locale('en'));

  group(MetadataProvenanceCard, () {
    Future<void> pumpCard(WidgetTester tester, VideoEvent video) =>
        tester.pumpWidget(
          testMaterialApp(
            home: Align(
              alignment: Alignment.bottomCenter,
              child: MetadataProvenanceCard(video: video),
            ),
          ),
        );

    /// Whether a screen reader hears [label] as passed. It fails unless
    /// the row is announced as exactly one of passed or unconfirmed.
    bool isChecked(WidgetTester tester, String label) {
      final passed = find.bySemanticsLabel(
        l10n.metadataVerificationCheckPassedSemanticsLabel(label),
      );
      final unconfirmed = find.bySemanticsLabel(
        l10n.metadataVerificationCheckUnconfirmedSemanticsLabel(label),
      );
      final heardPassed = passed.evaluate().length;
      final heardUnconfirmed = unconfirmed.evaluate().length;
      expect(heardPassed + heardUnconfirmed, 1, reason: label);
      return heardPassed == 1;
    }

    testWidgets('says a video the backend verified on its phone was recorded '
        'in Divine', (tester) async {
      await pumpCard(
        tester,
        _video(
          const {},
          _summary(status: 'verified', level: 'verified_mobile'),
        ),
      );

      expect(find.text(l10n.metadataBadgeHumanMade), findsOneWidget);
      expect(find.text(l10n.desktopProvenanceVerified), findsOneWidget);
      expect(find.text(l10n.desktopProvenanceRecordedInDivine), findsOneWidget);
      expect(isChecked(tester, l10n.metadataDeviceAttestation), isTrue);
      expect(isChecked(tester, l10n.metadataC2paCredentials), isFalse);
      expect(find.text(l10n.desktopProvenanceHowWeVerify), findsOneWidget);
    });

    testWidgets('checks only components the backend confirmed', (tester) async {
      await pumpCard(
        tester,
        _video(
          const {
            'c2pa_manifest_id': 'urn:c2pa:1',
            'pgp_fingerprint': 'claimed',
            'proofmode': '{"pgpSignature":"claimed"}',
          },
          const ProofVerificationSummary(
            status: 'verified',
            version: 1,
            checks: {
              'device_attestation_valid': true,
              'pgp_signature_present': true,
              'c2pa_manifest_present': true,
              'proofmode_present': true,
            },
          ),
        ),
      );

      expect(isChecked(tester, l10n.metadataDeviceAttestation), isTrue);
      expect(isChecked(tester, l10n.metadataPgpSignature), isFalse);
      expect(isChecked(tester, l10n.metadataC2paCredentials), isFalse);
      expect(isChecked(tester, l10n.metadataProofManifest), isFalse);
    });

    testWidgets("does not call a video verified on its publisher's word", (
      tester,
    ) async {
      await pumpCard(
        tester,
        _video({
          'verification': 'verified_mobile',
          'device_attestation': 'token',
        }),
      );

      expect(find.text(l10n.metadataBadgeHumanMade), findsNothing);
      expect(find.text(l10n.metadataDeviceAttestation), findsNothing);
      expect(find.text(l10n.desktopProvenanceVerified), findsNothing);
      expect(find.text(l10n.desktopProvenanceRecordedInDivine), findsNothing);
    });

    testWidgets('does not call a proof verified that the backend has only '
        'seen', (tester) async {
      await pumpCard(
        tester,
        _video(
          const {'verification': 'verified_mobile'},
          _summary(status: 'present', level: 'verified_mobile'),
        ),
      );

      expect(find.text(l10n.metadataDeviceAttestation), findsNothing);
      expect(find.text(l10n.desktopProvenanceVerified), findsNothing);
      expect(find.text(l10n.desktopProvenanceRecordedInDivine), findsNothing);
    });

    testWidgets('calls a proof verified on the web Verified, without the '
        'sentence about the camera', (tester) async {
      await pumpCard(
        tester,
        _video(
          const {},
          _summary(status: 'verified', level: 'verified_web'),
        ),
      );

      expect(find.text(l10n.desktopProvenanceVerified), findsOneWidget);
      expect(find.text(l10n.desktopProvenanceRecordedInDivine), findsNothing);
    });

    testWidgets('does not call basic proof verified', (tester) async {
      await pumpCard(
        tester,
        _video({
          'verification': 'basic_proof',
          'c2pa_manifest_id': 'urn:c2pa:1',
        }),
      );

      expect(find.text(l10n.metadataC2paCredentials), findsNothing);
      expect(find.text(l10n.desktopProvenanceVerified), findsNothing);
      expect(find.text(l10n.desktopProvenanceRecordedInDivine), findsNothing);
    });

    testWidgets('shows nothing for a video without proof', (tester) async {
      await pumpCard(tester, _video());

      expect(
        tester.getSize(find.byType(MetadataProvenanceCard)),
        equals(Size.zero),
      );
      expect(find.text(l10n.desktopProvenanceHowWeVerify), findsNothing);
    });

    testWidgets('shows nothing for a proof the backend rejected', (
      tester,
    ) async {
      await pumpCard(
        tester,
        _video(
          const {'verification': 'verified_mobile'},
          _summary(status: 'invalid', level: 'verified_mobile'),
        ),
      );

      expect(
        tester.getSize(find.byType(MetadataProvenanceCard)),
        equals(Size.zero),
      );
      expect(find.text(l10n.metadataBadgeHumanMade), findsNothing);
    });

    testWidgets('is only as tall as what it says', (tester) async {
      await pumpCard(
        tester,
        _video(
          const {},
          _summary(status: 'verified', level: 'verified_mobile'),
        ),
      );

      final card = tester.getRect(find.byType(MetadataProvenanceCard));
      final link = tester.getRect(find.text(l10n.desktopProvenanceHowWeVerify));
      expect(card.height, lessThan(300));
      expect(card.bottom - link.bottom, lessThan(40));
    });
  });
}
