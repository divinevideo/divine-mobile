// ABOUTME: Tests the provenance card of the desktop panel: what it claims about
// ABOUTME: a video, and that it claims nothing without proof

import 'dart:ui' show CheckedState;

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:models/models.dart';
import 'package:openvine/l10n/l10n.dart';
import 'package:openvine/widgets/video_feed_item/metadata/metadata_provenance_card.dart';

import '../../../helpers/test_provider_overrides.dart';
import '../../../helpers/test_pubkeys.dart';

VideoEvent _video([Map<String, String> tags = const {}]) => VideoEvent(
  id: '1' * 64,
  pubkey: testPubkeyFromSeed(1),
  createdAt: 1757385263,
  content: '',
  timestamp: DateTime.fromMillisecondsSinceEpoch(1757385263 * 1000),
  rawTags: tags,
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

    bool isChecked(WidgetTester tester, String label) =>
        tester
            .getSemantics(find.bySemanticsLabel(label))
            .flagsCollection
            .isChecked ==
        CheckedState.isTrue;

    testWidgets('says a video verified on its phone was recorded in Divine', (
      tester,
    ) async {
      await pumpCard(
        tester,
        _video({
          'verification': 'verified_mobile',
          'device_attestation': 'token',
        }),
      );

      expect(find.text(l10n.metadataBadgeHumanMade), findsOneWidget);
      expect(find.text(l10n.desktopProvenanceVerified), findsOneWidget);
      expect(find.text(l10n.desktopProvenanceRecordedInDivine), findsOneWidget);
      expect(isChecked(tester, l10n.metadataDeviceAttestation), isTrue);
      expect(isChecked(tester, l10n.metadataC2paCredentials), isFalse);
      expect(find.text(l10n.desktopProvenanceHowWeVerify), findsOneWidget);
    });

    testWidgets('does not call basic proof verified', (tester) async {
      await pumpCard(
        tester,
        _video({
          'verification': 'basic_proof',
          'c2pa_manifest_id': 'urn:c2pa:1',
        }),
      );

      expect(isChecked(tester, l10n.metadataC2paCredentials), isTrue);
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

    testWidgets('is only as tall as what it says', (tester) async {
      await pumpCard(tester, _video({'verification': 'verified_mobile'}));

      final card = tester.getRect(find.byType(MetadataProvenanceCard));
      final link = tester.getRect(find.text(l10n.desktopProvenanceHowWeVerify));
      expect(card.height, lessThan(300));
      expect(card.bottom - link.bottom, lessThan(40));
    });
  });
}
