// ABOUTME: Owns readiness and revisions for content-filtered discovery previews.
// ABOUTME: Keeps media hidden until current filter and trusted-label state is ready.
import 'dart:async';

import 'package:equatable/equatable.dart';
import 'package:flutter_bloc/flutter_bloc.dart';
import 'package:follow_repository/follow_repository.dart';
import 'package:models/models.dart';
import 'package:openvine/blocs/close_guard.dart';
import 'package:openvine/models/find_people_preview_decision.dart';
import 'package:openvine/services/content_filter_service.dart';
import 'package:openvine/services/find_people_preview_policy.dart';
import 'package:openvine/services/moderation_label_service.dart';
import 'package:openvine/utils/detached_future.dart';

class FindPeoplePreviewState extends Equatable {
  const FindPeoplePreviewState({this.ready = false, this.revision = 0});
  final bool ready;
  final int revision;
  @override
  List<Object> get props => [ready, revision];
}

class FindPeoplePreviewCubit extends Cubit<FindPeoplePreviewState>
    with CloseGuardedEmit<FindPeoplePreviewState> {
  FindPeoplePreviewCubit({
    required ContentFilterService filters,
    required ModerationLabelService labels,
    required FollowRepository followRepository,
    required bool Function() isCurrent,
    String? viewerPubkey,
  }) : _filters = filters,
       _labels = labels,
       _follows = followRepository,
       _isCurrent = isCurrent,
       _viewerPubkey = viewerPubkey,
       super(const FindPeoplePreviewState()) {
    _filters.addListener(_refresh);
    _filterReadiness = _filters.preferenceReadinessChanges.listen(
      (_) => _refresh(),
      onDone: _refresh,
    );
    _labelChanges = _labels.previewChanges.listen((_) => _refresh());
    _followChanges = _follows.followingStream.listen((_) => _refresh());
    _confirmations = _follows.confirmedFollowingStream.listen(
      (_) => _refresh(),
    );
    runDetached(
      _initialize(),
      'initialize discovery preview policy',
      logName: 'FindPeoplePreviewCubit',
      category: LogCategory.system,
    );
  }
  final ContentFilterService _filters;
  final ModerationLabelService _labels;
  final FollowRepository _follows;
  final bool Function() _isCurrent;
  final String? _viewerPubkey;
  late final StreamSubscription<bool> _filterReadiness;
  late final StreamSubscription<int> _labelChanges;
  late final StreamSubscription<List<String>> _followChanges;
  late final StreamSubscription<ConfirmedFollowingSnapshot?> _confirmations;
  bool _closing = false;

  bool get _ready =>
      !_closing &&
      !isClosed &&
      _isCurrent() &&
      _filters.hasLoadedPreferences &&
      _labels.previewLabelsReady(
        confirmedFollowedPubkeys:
            _follows.confirmedFollowingSnapshot?.ownerPubkey == _viewerPubkey
            ? _follows.confirmedFollowingSnapshot?.pubkeys.toSet()
            : null,
      );

  Future<void> _initialize() async {
    await _filters.initialize();
    if (_closing || isClosed || !_isCurrent()) return;
    await _labels.ensureLoaded();
    _refresh();
  }

  void _refresh() {
    if (_closing || isClosed) return;
    emitIfOpen(
      FindPeoplePreviewState(ready: _ready, revision: state.revision + 1),
    );
  }

  FindPeoplePreviewDecision decisionFor(FollowSuggestion suggestion) {
    final preview = suggestion.videoPreview;
    if (!_ready || preview == null) {
      return (
        preference: ContentFilterPreference.hide,
        warnLabels: const [],
        rawWarnLabels: const [],
      );
    }
    final trusted = {
      ..._labels.getContentWarnings(preview.id),
      ..._labels.getContentWarningsByAddressableId(
        preview.addressableId(suggestion.pubkey),
      ),
      ..._labels.getContentWarningsByHash(preview.sha256),
      ..._labels.getLabelsForPubkey(suggestion.pubkey),
    };
    return evaluateFindPeoplePreviewLabels(
      creatorLabels: preview.contentWarningLabels,
      trustedLabels: trusted.map((label) => label.labelValue),
      moderationLabels: preview.moderationLabels,
      filters: _filters,
      isOwner: suggestion.pubkey == _viewerPubkey,
    );
  }

  @override
  Future<void> close() async {
    if (isClosed) return;
    _closing = true;
    _filters.removeListener(_refresh);
    await Future.wait([
      _filterReadiness.cancel(),
      _labelChanges.cancel(),
      _followChanges.cancel(),
      _confirmations.cancel(),
    ]);
    await super.close();
  }
}
