// ABOUTME: Preview state retires reveals on filter, label and account changes.
import 'dart:async';

import 'package:flutter_test/flutter_test.dart';
import 'package:follow_repository/follow_repository.dart';
import 'package:mocktail/mocktail.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/find_people/find_people_preview_cubit.dart';
import 'package:openvine/models/content_label.dart';
import 'package:openvine/services/age_verification_service.dart';
import 'package:openvine/services/content_filter_service.dart';
import 'package:openvine/services/moderation_label_service.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _Labels extends Mock implements ModerationLabelService {}

class _Follows extends Mock implements FollowRepository {}

void main() {
  group('FindPeoplePreviewCubit', () {
    late ContentFilterService filters;
    late _Labels labels;
    late _Follows follows;
    late StreamController<int> labelChanges;
    late StreamController<List<String>> followChanges;
    late FindPeoplePreviewCubit cubit;
    var ready = true;
    var current = true;
    var confirmed = true;
    const author =
        '2222222222222222222222222222222222222222222222222222222222222222';
    const eventId =
        '3333333333333333333333333333333333333333333333333333333333333333';
    const hash =
        '4444444444444444444444444444444444444444444444444444444444444444';
    const suggestion = FollowSuggestion(
      pubkey: author,
      profile: UserProfileData(pubkey: author),
      reason: 'popular',
      isClassic: false,
      videoPreview: FollowSuggestionVideoPreview(
        id: eventId,
        thumbnailUrl: 'https://media.example/preview.jpg',
        sha256: hash,
        kind: 34236,
        dTag: 'preview',
        contentWarningLabels: [],
        moderationLabels: [],
      ),
    );
    setUp(() async {
      SharedPreferences.setMockInitialValues({});
      final age = AgeVerificationService(
        hasProtectedMinorClearance: () => true,
        preferences: await SharedPreferences.getInstance(),
        currentPubkeyHex: () => '11' * 32,
      );
      await age.initialize();
      await age.setAdultContentVerified(true);
      filters = ContentFilterService(ageVerificationService: age);
      await filters.initialize();
      labels = _Labels();
      follows = _Follows();
      ready = true;
      current = true;
      confirmed = true;
      labelChanges = StreamController<int>.broadcast(sync: true);
      followChanges = StreamController<List<String>>.broadcast(sync: true);
      when(() => labels.previewChanges).thenAnswer((_) => labelChanges.stream);
      when(() => labels.ensureLoaded()).thenAnswer((_) async {});
      when(
        () => labels.previewLabelsReady(
          confirmedFollowedPubkeys: any(named: 'confirmedFollowedPubkeys'),
        ),
      ).thenAnswer(
        (call) =>
            ready && call.namedArguments[#confirmedFollowedPubkeys] != null,
      );
      when(() => follows.confirmedFollowingSnapshot).thenAnswer(
        (_) => confirmed
            ? ConfirmedFollowingSnapshot(
                ownerPubkey: '11' * 32,
                eventId: '66' * 32,
                createdAt: 1,
                pubkeys: [],
              )
            : null,
      );
      when(() => follows.confirmedFollowingStream)
          .thenAnswer((_) => const Stream<ConfirmedFollowingSnapshot?>.empty());
      when(() => follows.followingPubkeys).thenReturn([]);
      when(() => follows.followingStream)
          .thenAnswer((_) => followChanges.stream);
      when(() => labels.getContentWarnings(any())).thenReturn([]);
      when(() => labels.getContentWarningsByAddressableId(any()))
          .thenReturn([]);
      when(() => labels.getContentWarningsByHash(any())).thenReturn([]);
      when(() => labels.getLabelsForPubkey(any())).thenReturn([]);
      cubit = FindPeoplePreviewCubit(
        filters: filters,
        labels: labels,
        followRepository: follows,
        viewerPubkey: '11' * 32,
        isCurrent: () => current,
      );
      await pumpEventQueue();
    });
    tearDown(() async {
      await cubit.close();
      filters.dispose();
      await labelChanges.close();
      await followChanges.close();
    });
    test(
      'unchanged preference reload retires and restores preview readiness',
      () async {
        expect(cubit.state.ready, isTrue);
        final readiness = <bool>[];
        final subscription = cubit.stream.listen(
          (state) => readiness.add(state.ready),
        );
        addTearDown(subscription.cancel);
        await filters.reloadFromStorage();
        await pumpEventQueue();
        expect(readiness, [false, true]);
        expect(cubit.state.ready, isTrue);
      },
    );
    test('default complete labels allow a preview', () {
      expect(cubit.state.ready, isTrue);
      expect(
        cubit.decisionFor(suggestion).preference,
        ContentFilterPreference.show,
      );
    });
    test('merges warnings from every personal trusted target scope', () async {
      await filters.setPreference(
        ContentLabel.profanity,
        ContentFilterPreference.warn,
      );
      final warning = ModerationLabel(
        labelerPubkey: '55' * 32,
        labelValue: 'profanity',
        targetEventId: null,
      );
      for (final scope in ['event', 'address', 'hash', 'author']) {
        when(() => labels.getContentWarnings(any()))
            .thenReturn(scope == 'event' ? [warning] : []);
        when(() => labels.getContentWarningsByAddressableId(any()))
            .thenReturn(scope == 'address' ? [warning] : []);
        when(() => labels.getContentWarningsByHash(any()))
            .thenReturn(scope == 'hash' ? [warning] : []);
        when(() => labels.getLabelsForPubkey(any()))
            .thenReturn(scope == 'author' ? [warning] : []);
        labelChanges.add(1);
        expect(
          cubit.decisionFor(suggestion).preference,
          ContentFilterPreference.warn,
          reason: scope,
        );
      }
      verify(
        () => labels.getContentWarningsByAddressableId('34236:$author:preview'),
      ).called(greaterThan(0));
      verify(() => labels.getContentWarningsByHash(hash))
          .called(greaterThan(0));
    });
    test('increments revisions and blocks previews when state is incomplete or retired', () async {
      final first = cubit.state.revision;
      expect(cubit.state.ready, isTrue);
      await filters.setPreference(
        ContentLabel.profanity,
        ContentFilterPreference.hide,
      );
      expect(cubit.state.revision, greaterThan(first));
      ready = false;
      labelChanges.add(1);
      expect(cubit.state.ready, isFalse);
      expect(
        cubit.decisionFor(suggestion).preference,
        ContentFilterPreference.hide,
      );
      ready = true;
      confirmed = false;
      followChanges.add([]);
      expect(cubit.state.ready, isFalse);
      confirmed = true;
      current = false;
      followChanges.add([]);
      expect(cubit.state.ready, isFalse);
    });
    test('failed preference loading never authorizes preview media', () async {
      await cubit.close();
      filters.dispose();
      SharedPreferences.setMockInitialValues({
        ContentFilterService.filterPrefsStorageKey:
            '{"profanity":42,"flashing-lights":"hide"}',
        ContentFilterService.filterMigratedStorageKey: true,
      });
      final age = AgeVerificationService(
        hasProtectedMinorClearance: () => true,
        preferences: await SharedPreferences.getInstance(),
        currentPubkeyHex: () => '11' * 32,
      );
      filters = ContentFilterService(ageVerificationService: age);
      cubit = FindPeoplePreviewCubit(
        filters: filters,
        labels: labels,
        followRepository: follows,
        viewerPubkey: '11' * 32,
        isCurrent: () => current,
      );
      await pumpEventQueue();
      expect(cubit.state.ready, isFalse);
      expect(
        cubit.decisionFor(suggestion).preference,
        ContentFilterPreference.hide,
      );
    });
    test('closing during initialization ignores its late completion', () async {
      await cubit.close();
      final loaded = Completer<void>();
      when(() => labels.ensureLoaded()).thenAnswer((_) => loaded.future);
      cubit = FindPeoplePreviewCubit(
        filters: filters,
        labels: labels,
        followRepository: follows,
        viewerPubkey: '11' * 32,
        isCurrent: () => current,
      );
      await pumpEventQueue();
      await cubit.close();
      loaded.complete();
      await pumpEventQueue();
      expect(cubit.isClosed, isTrue);
    });
    test('unsubscribes cleanly before a late dependency event', () async {
      await cubit.close();
      labelChanges.add(1);
      followChanges.add([]);
      expect(cubit.isClosed, isTrue);
    });
  });
}
