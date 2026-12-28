// MPL-2.0
import 'dart:async';
import 'dart:convert';

import 'package:concord_protocol/concord_protocol.dart';
import 'package:concord_repository/src/concord_repository.dart';
import 'package:concord_repository/src/sealed_transport.dart';

/// One account's live, verified public-community read session. The invitation
/// opens read material; the signed owner-rooted plane supplies every room.
class ConcordCommunitySession {
  ConcordCommunitySession({
    required this.relay,
    required this.store,
    required this.linkSigner,
    required this.fragment,
    required this.account,
    this.runWork = inlineConcordWork,
    int Function()? nowMs,
  }) : _nowMs = nowMs ?? (() => DateTime.now().millisecondsSinceEpoch);
  final ConcordWork runWork;
  final RelayGateway relay;
  final AccountScopedStore store;
  final String linkSigner;
  final ConcordInviteFragment fragment;
  final String account;
  final int Function() _nowMs;
  final _changes = StreamController<void>.broadcast();
  final _subscriptions = <StreamSubscription<Map<String, dynamic>>>[];
  final _wraps = <String, Map<String, dynamic>>{};
  final _editions = <String, ConcordEdition>{};
  Map<String, ConcordEdition> _acceptedHeads = {};
  final _heldRoots = <int, ConcordInviteBundle>{};
  final _snapshotIds = <String>{};
  Future<void> _work = Future.value();
  Future<void>? _starting;
  Future<void>? _closing;
  ConcordInviteBundle? bundle;
  ConcordControlState? control;
  Object? failure;
  bool _closed = false;
  bool _loaded = false;
  bool _reportedTerminalHistoryLimit = false;
  final _terminalAuthors = <String>{};
  final _controlKeys = <int, GroupKey>{};
  late final String _controlAuthor;
  int _pending = 0;
  bool get canPublish =>
      ready &&
      _pending == 0 &&
      (relay is! RelaySynchronizationStatus ||
          (relay as RelaySynchronizationStatus).synchronized);
  Iterable<ConcordInviteBundle> get heldMembership =>
      List.unmodifiable(_heldRoots.values);
  Stream<void> get changes => _changes.stream;

  /// The name to show for this community, or null while it has none.
  ///
  /// Rooms can be signed before the first metadata edition. Without a signed
  /// name, the invitation's own name stands in, but only while the signed
  /// registry lists the invitation's signer. A signed name stops counting once
  /// its author is banned or may no longer set it.
  String? get communityName {
    final signed = control?.name;
    if (signed != null) return signed;
    if (control?.liveInviteLinks.contains(linkSigner.toLowerCase()) != true) {
      return null;
    }
    final invited = bundle?.raw['name'];
    if (invited is! String ||
        invited.trim().isEmpty ||
        utf8.encode(invited).length > 64) {
      return null;
    }
    return invited;
  }

  bool get ready =>
      _loaded &&
      !_closed &&
      failure == null &&
      control != null &&
      communityName != null &&
      control!.publicChannels.isNotEmpty &&
      control!.incomplete.isEmpty &&
      !_controlHistoryLimited &&
      !_terminalHistoryLimited &&
      !control!.banned.contains(account);

  void _notify() {
    if (!_closed) _changes.add(null);
  }

  void _fail(Object error) {
    failure = error;
    _notify();
  }

  void _enqueue(Future<void> Function() action) {
    _pending++;
    _work = _work.then((_) async {
      try {
        if (!_closed) await action();
      } on Object catch (error) {
        _fail(error);
      } finally {
        _pending--;
      }
    });
  }

  Future<void> start() {
    if (_closed) return Future.error(StateError('Community session is closed'));
    return _starting ??= _start();
  }

  Future<void> _start() async {
    try {
      final candidates = <Map<String, dynamic>>[];
      _subscriptions.add(
        relay
            .subscribe({
              'kinds': [33301],
              'authors': [linkSigner],
              '#d': [''],
            })
            .listen((event) {
              if (!_loaded) {
                candidates.add(event);
                return;
              }
              _enqueue(() async {
                final refreshed = await _openInvite(event);
                if (refreshed.communityId != bundle!.communityId ||
                    refreshed.communityRoot != bundle!.communityRoot ||
                    refreshed.rootEpoch != bundle!.rootEpoch ||
                    refreshed.controlPubkey != bundle!.controlPubkey) {
                  throw StateError(
                    'Community membership changed; reopen Rooms to refresh',
                  );
                }
              });
            }, onError: _fail),
      );
      if (relay is! RelayHistoryStatus) {
        throw StateError('Community history boundary unavailable');
      }
      await (relay as RelayHistoryStatus).historyReady;
      if (_closed) return;
      if (candidates.isEmpty) {
        throw StateError('Community invitation was not found');
      }
      candidates.sort((a, b) {
        final timestamp = (b['created_at'] as int).compareTo(
          a['created_at'] as int,
        );
        return timestamp == 0
            ? (a['id'] as String).compareTo(b['id'] as String)
            : timestamp;
      });
      bundle = await _openInvite(candidates.first);
      if (_closed) {
        throw StateError('Community session closed during bootstrap');
      }
      final savedRoots = await store.get('community-held-roots');
      if (savedRoots != null) {
        for (final raw in jsonDecode(savedRoots) as List) {
          final held = ConcordInviteBundle.fromJson(
            Map<String, dynamic>.from(raw as Map),
            nowMs: 0,
          );
          if (held.communityId != bundle!.communityId ||
              held.owner != bundle!.owner) {
            throw StateError(
              'Saved community identity does not match invitation',
            );
          }
          if (held.rootEpoch > bundle!.rootEpoch ||
              held.rootEpoch == bundle!.rootEpoch &&
                  (held.communityRoot != bundle!.communityRoot ||
                      held.controlPubkey != bundle!.controlPubkey)) {
            throw StateError(
              'Community invitation would roll back or fork held membership',
            );
          }
          _heldRoots[held.rootEpoch] = held;
        }
      }
      _heldRoots[bundle!.rootEpoch] = bundle!;
      final stopped = await store.get('community-stop');
      if (stopped != null) {
        final stop = jsonDecode(stopped) as Map;
        if (stop['dissolved'] == true || stop['epoch'] == bundle!.rootEpoch) {
          throw StateError(
            'Community membership must be refreshed before continuing',
          );
        }
      }
      final saved = await store.get('community-control-wraps');
      if (saved != null) {
        for (final raw in jsonDecode(saved) as List) {
          if (_closed) return;
          final record = Map<String, dynamic>.from(raw as Map);
          if (record['epoch'] is! int ||
              record['wrap'] is! Map ||
              !_heldRoots.containsKey(record['epoch'])) {
            throw StateError('Saved community carrier lacks its held epoch');
          }
          await _acceptControl(
            Map<String, dynamic>.from(record['wrap'] as Map),
            rootEpoch: record['epoch'] as int,
            persist: false,
          );
        }
        final savedHeads = await store.get('community-control-heads');
        if (savedHeads != null) {
          for (final entry in (jsonDecode(savedHeads) as Map).entries) {
            final edition = _editions[entry.value];
            if (edition == null || edition.entityId != entry.key) {
              throw StateError('Saved community authority is incomplete');
            }
            _acceptedHeads[entry.key as String] = edition;
          }
        }
        _refold();
      }
      final current = bundle!;
      final read = await _readKey(current);
      _controlAuthor = current.controlPubkey ?? read.pubkey;
      final signals = await _signalKeys(current);
      if (_closed) {
        throw StateError('Community session closed during bootstrap');
      }
      _subscriptions.add(
        relay
            .subscribe({
              'kinds': [1059],
              'authors': [_controlAuthor],
              'limit': 10000,
            })
            .listen(
              (wrap) => _enqueue(() => _acceptControl(wrap)),
              onError: _fail,
            ),
      );
      _watchTerminalSignals(signals);
      await (relay as RelayHistoryStatus).historyReady;
      await _work;
      if (_controlHistoryLimited) {
        throw StateError('Community control history is incomplete');
      }
      if (_terminalHistoryLimited) {
        throw StateError('Community lifecycle history is incomplete');
      }
      _refold();
      if (control!.publicChannels.isEmpty) {
        throw StateError('Community has no verified public rooms');
      }
      if (communityName == null) {
        throw StateError('Community has no verified name');
      }
      if (control!.incomplete.isNotEmpty) {
        throw StateError('Community authority history is incomplete');
      }
      if (control!.banned.contains(account)) {
        throw StateError('You cannot access this community');
      }
      await _checkSignals();
      if (failure case final reason?) {
        // A closed community or changed keys already come with a reason.
        throw reason is StateError
            ? reason
            : StateError('Community membership is unavailable');
      }
      _loaded = true;
      _acceptedHeads = {...control!.heads};
      await _persist();
      _notify();
    } on Object catch (error) {
      _fail(error);
      rethrow;
    }
  }

  final _signals = <Map<String, dynamic>>[];
  Future<List<GroupKey>> _signalKeys(ConcordInviteBundle held) =>
      runWork(() async {
        final dissolved = groupKey(
          'concord/dissolved',
          held.communityId,
          '00' * 32,
        );
        final rekey = groupKey(
          'concord/base-rekey-pseudonym',
          held.communityRoot,
          held.communityId,
          epoch: held.rootEpoch + 1,
        );
        return [dissolved, rekey];
      });

  void _watchTerminalSignals(List<GroupKey> signals) {
    for (final group in signals) {
      _terminalAuthors.add(group.pubkey);
      _subscriptions.add(
        relay
            .subscribe({
              'kinds': [1059, 21059],
              'authors': [group.pubkey],
              'limit': 10000,
            })
            .listen(
              (wrap) {
                // A raw history limit can be reached by a carrier that does not
                // open. Observers must still see readiness close on replay.
                if (_loaded &&
                    !_reportedTerminalHistoryLimit &&
                    _terminalHistoryLimited) {
                  _reportedTerminalHistoryLimit = true;
                  _notify();
                }
                _enqueue(() async {
                  try {
                    _signals.add(
                      await _openSignal(wrap, group),
                    );
                  } on FormatException {
                    return;
                  }
                  if (_loaded) await _checkSignals();
                });
              },
              onError: _fail,
            ),
      );
    }
  }

  bool get _controlHistoryLimited => switch (relay) {
    final RelayScopedHistoryStatus status => status.historyLimitedForAuthor(
      _controlAuthor,
    ),
    final RelayHistoryStatus status => status.historyLimited,
    _ => true,
  };

  // A full terminal window cannot prove that an older lifecycle signal is
  // absent. Limit checks are scoped to the terminal streams we subscribe to.
  bool get _terminalHistoryLimited => switch (relay) {
    final RelayScopedHistoryStatus status => _terminalAuthors.any(
      status.historyLimitedForAuthor,
    ),
    final RelayHistoryStatus status => status.historyLimited,
    _ => true,
  };

  // CORD-06 groups by rotator/scope/new epoch/previous commitment. Missing
  // chunks are never a removal; every held chunk must also cite one authority.
  bool _completeRotation(Map<String, dynamic> candidate) {
    String? field(Map<String, dynamic> event, String name) =>
        (event['tags'] as List)
            .cast<List<String>>()
            .where((t) => t.isNotEmpty && t[0] == name)
            .firstOrNull
            ?.elementAtOrNull(1);
    List<String>? chunk(Map<String, dynamic> event) => (event['tags'] as List)
        .cast<List<String>>()
        .where((t) => t.isNotEmpty && t[0] == 'chunk')
        .firstOrNull;
    final decimal = RegExp(r'^(0|[1-9][0-9]*)$');
    final firstChunk = chunk(candidate);
    final countText = firstChunk?.elementAtOrNull(2) ?? '1';
    if (!decimal.hasMatch(countText)) return false;
    final count = int.tryParse(countText);
    if (count == null || count < 1) return false;
    int? groupCount;
    final chunks = <int, List<Map<String, dynamic>>>{};
    final citation = ConcordCitation.fromTags(
      (candidate['tags'] as List).cast<List<String>>(),
    );
    String citationKey(ConcordCitation? value) =>
        value == null ? '' : '${value.entityId}:${value.version}:${value.hash}';
    for (final event in _signals) {
      if (event['kind'] != 3303 ||
          event['sealKind'] != 20013 ||
          event['author'] != candidate['author'] ||
          field(event, 'scope') != field(candidate, 'scope') ||
          field(event, 'newepoch') != field(candidate, 'newepoch') ||
          field(event, 'prevcommit')?.toLowerCase() !=
              field(candidate, 'prevcommit')?.toLowerCase()) {
        continue;
      }
      if (!decimal.hasMatch(field(event, 'prevepoch') ?? '')) continue;
      final coordinate = chunk(event);
      final indexText = coordinate?.elementAtOrNull(1) ?? '1';
      final totalText = coordinate?.elementAtOrNull(2) ?? '1';
      if (!decimal.hasMatch(indexText) || !decimal.hasMatch(totalText)) {
        continue;
      }
      final index = int.tryParse(indexText);
      final total = int.tryParse(totalText);
      if (total == null ||
          total < 1 ||
          index == null ||
          index < 1 ||
          index > total) {
        continue;
      }
      final List<Map<String, dynamic>> blobs;
      try {
        final decoded = jsonDecode(event['content'] as String);
        blobs = decoded is List
            ? decoded
                  .whereType<Map<String, dynamic>>()
                  .where(
                    (blob) =>
                        blob['locator'] is String && blob['wrapped'] is String,
                  )
                  .map(Map<String, dynamic>.from)
                  .toList()
            : [];
      } on FormatException {
        continue;
      }
      // The kernel takes the count from the first parsed chunk in a group;
      // a later one-chunk event cannot complete an earlier two-chunk set.
      groupCount ??= total;
      if (groupCount != count) return false;
      if (total != groupCount) continue;
      if (field(event, 'prevepoch') != field(candidate, 'prevepoch') ||
          citationKey(
                ConcordCitation.fromTags(
                  (event['tags'] as List).cast<List<String>>(),
                ),
              ) !=
              citationKey(citation)) {
        return false;
      }
      chunks[index] = blobs;
    }
    if (chunks.length != count) return false;
    final actor = candidate['author'] as String;
    // This only stops publication; an owner may retire its own epoch without
    // recipients. Delegated rotation cannot remove anyone the actor cannot ban.
    if (actor == bundle!.owner) return true;
    final locators = chunks.values
        .expand((blobs) => blobs)
        .map((blob) => blob['locator'])
        .toSet();
    final protected = {bundle!.owner, ...control!.grants.keys}.where(
      (member) => !control!.canActOnMember(actor, member, 16),
    );
    return protected.every(
      (member) => locators.contains(
        recipientLocator(
          actor,
          member,
          '00' * 32,
          bundle!.rootEpoch + 1,
        ),
      ),
    );
  }

  Future<void> _checkSignals() async {
    if (control == null || control!.incomplete.isNotEmpty) return;
    for (final signal in _signals) {
      final tags = (signal['tags'] as List).cast<List<String>>();
      String? tag(String n) => tags
          .where((t) => t.isNotEmpty && t[0] == n)
          .firstOrNull
          ?.elementAtOrNull(1);
      final author = signal['author'] as String;
      final dissolved =
          signal['kind'] == 3308 &&
          signal['sealKind'] == 20014 &&
          author == bundle!.owner &&
          tag('vsk') == '10' &&
          tag('eid') == bundle!.communityId;
      final citation = ConcordCitation.fromTags(tags);
      final rotation =
          signal['kind'] == 3303 &&
          signal['sealKind'] == 20013 &&
          tag('scope') == '00' * 32 &&
          tag('prevepoch') == '${bundle!.rootEpoch}' &&
          tag('newepoch') == '${bundle!.rootEpoch + 1}' &&
          tag('prevcommit')?.toLowerCase() ==
              epochKeyCommitment(bundle!.rootEpoch, bundle!.communityRoot) &&
          !control!.banned.contains(author) &&
          control!.permits(author, 16) &&
          control!.citationSatisfied(author, citation) &&
          _completeRotation(signal);
      if (!dissolved && !rotation) continue;
      await store.put(
        'community-stop',
        jsonEncode({'dissolved': dissolved, 'epoch': bundle!.rootEpoch}),
      );
      _fail(
        StateError(
          dissolved
              ? 'This community has closed'
              : 'Community keys changed; reopen Rooms to refresh membership',
        ),
      );
    }
  }

  // Only capture plain input data in worker closures. The session also owns
  // sockets, listeners and a store that cannot travel between isolates.
  Future<ConcordInviteBundle> _openInvite(Map<String, dynamic> event) {
    final signer = linkSigner;
    final token = fragment.token;
    final now = _nowMs();
    return runWork(
      () => openInviteBundle(
        event: event,
        expectedSigner: signer,
        token: token,
        nowMs: now,
      ),
    );
  }

  Future<Map<String, dynamic>> _openSignal(
    Map<String, dynamic> wrap,
    GroupKey group,
  ) => runWork(
    () => openVerifiedStreamWrap(
      wrap: wrap,
      readKey: group,
      streamPubkey: group.pubkey,
    ),
  );

  // Held roots are fixed for this session. Reuse the same read key for all
  // events in an epoch and for the corresponding relay subscription.
  Future<GroupKey> _readKey(ConcordInviteBundle held) async {
    final cached = _controlKeys[held.rootEpoch];
    if (cached != null) return cached;
    final key = await runWork(
      () async => controlReadKey(
        held.communityRoot,
        held.communityId,
        held.rootEpoch,
      ),
    );
    return _controlKeys[held.rootEpoch] = key;
  }

  Future<void> _acceptControl(
    Map<String, dynamic> wrap, {
    bool persist = true,
    int? rootEpoch,
  }) async {
    final held = _heldRoots[rootEpoch ?? bundle!.rootEpoch]!;
    final prior = _wraps[wrap['id']];
    if (prior != null &&
        prior['epoch'] == held.rootEpoch &&
        jsonEncode(prior['wrap']) == jsonEncode(wrap)) {
      // A replay can change the relay's history-limit status. Preserve the
      // ordered readiness notification without refolding or rewriting data.
      if (_loaded) _notify();
      return;
    }
    ConcordEdition edition;
    try {
      final read = await _readKey(held);
      final author = held.controlPubkey ?? read.pubkey;
      final opened = await runWork(
        () => openControlWrap(
          wrap: wrap,
          readKey: read,
          streamPubkey: author,
        ),
      );
      edition = ConcordEdition.parse(opened);
    } on FormatException {
      return;
    }
    _wraps[wrap['id'] as String] = {'epoch': held.rootEpoch, 'wrap': wrap};
    _editions[edition.rumorId] = edition;
    if (held.rootEpoch == bundle!.rootEpoch) _snapshotIds.add(edition.rumorId);
    if (_loaded) {
      _refold();
      if (persist) await _persist();
    }
  }

  Future<void> _persist() async {
    if (_closed) return;
    await store.writeBatch({
      'community-held-roots': jsonEncode([
        for (final held in _heldRoots.values)
          {
            'community_id': held.communityId,
            'owner': held.owner,
            'owner_salt': held.ownerSalt,
            'community_root': held.communityRoot,
            'root_epoch': held.rootEpoch,
            if (held.controlPubkey != null) 'control_pk': held.controlPubkey,
            'channels': <dynamic>[],
            'relays': <String>[],
          },
      ]),
      'community-control-wraps': jsonEncode(_wraps.values.toList()),
      'community-control-heads': jsonEncode({
        for (final entry in _acceptedHeads.entries)
          entry.key: entry.value.rumorId,
      }),
    });
  }

  void _refold() {
    control = foldCommunityControl(
      _editions.values.toList(),
      communityId: bundle!.communityId,
      owner: bundle!.owner,
      priorHeads: _acceptedHeads,
      snapshotIds: bundle!.rootEpoch > 0 ? _snapshotIds : const {},
    );
    // Replay can deliver a newer head before its predecessor. Readiness closes
    // publication while the fold is incomplete, without poisoning later replay.
    if (_loaded) _acceptedHeads = {...control!.heads};
    if (_loaded && _signals.isNotEmpty) _enqueue(_checkSignals);
    _notify();
  }

  Future<void> close() => _closing ??= _close();

  Future<void> _close() async {
    _closed = true;
    for (final subscription in _subscriptions) {
      await subscription.cancel();
    }
    await _work;
    try {
      await _starting;
    } on Object {
      /* A cancelled bootstrap has still drained. */
    }
    await _changes.close();
  }
}
