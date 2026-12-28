// ABOUTME: Resolves configured real Rooms from verified Concord membership.
// ABOUTME: Keeps invalid production configuration visibly closed.
import 'dart:async';
import 'dart:convert';

import 'package:concord_protocol/concord_protocol.dart';
import 'package:concord_repository/concord_repository.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:nostr_sdk/nip19/nip19_tlv.dart';
import 'package:openvine/blocs/chat/chat_cubit.dart';
import 'package:openvine/features/chat/concord_session.dart';
import 'package:openvine/features/chat/concord_store.dart';
import 'package:openvine/providers/account_preferences_provider.dart';
import 'package:openvine/providers/auth_providers.dart';
import 'package:openvine/providers/database_provider.dart';
import 'package:openvine/providers/provider_detached_future.dart';
import 'package:unified_logger/unified_logger.dart';

const concordInviteUrl = String.fromEnvironment('CONCORD_INVITE_URL');

class ConcordRoomCatalog {
  const ConcordRoomCatalog.poc() : session = null;
  ConcordRoomCatalog.real(this.session);
  final ConcordCommunitySession? session;
  bool get isReal => session != null;
  bool get ready => session?.ready ?? true;
  bool get canSend => session?.canPublish ?? true;
  List<ChatCommunity> get communities {
    final real = session;
    if (real == null) return const ChatState().communities;
    if (!real.ready) return const [];
    final channels = real.control!.publicChannels.toList()
      ..sort((a, b) => a.name.compareTo(b.name));
    return [
      ChatCommunity(
        real.bundle!.communityId,
        real.communityName!,
        channels.map((c) => c.id).toList(),
        channelNames: {for (final c in channels) c.id: c.name},
      ),
    ];
  }

  String channelId(String channel) =>
      isReal ? channel : pocChannelIdFor(channel);
  GroupKey stream(String channel) => isReal
      ? publicChannelKey(
          session!.bundle!.communityRoot,
          channel,
          session!.bundle!.rootEpoch,
        )
      : pocStreamKeyFor(channel);
  Map<String, ConcordOutboxReadKey> outboxReadKeys(String channel) {
    final keys = <String, ConcordOutboxReadKey>{};
    for (final held
        in session?.heldMembership ?? const <ConcordInviteBundle>[]) {
      if (held.rootEpoch >= epoch) continue;
      final key = publicChannelKey(held.communityRoot, channel, held.rootEpoch);
      keys[key.pubkey] = (key: key, epoch: held.rootEpoch);
    }
    return Map.unmodifiable(keys);
  }

  int get epoch => session?.bundle?.rootEpoch ?? 0;
  // Rotation changes carrier keys, not the ownership of durable drafts.
  String get scope => session == null
      ? concordRelayUrl
      : '$concordRelayUrl/${session!.bundle?.communityId}';
}

final StreamProvider<ConcordRoomCatalog> concordRoomCatalogProvider =
    StreamProvider.autoDispose<ConcordRoomCatalog>(
      (ref) => concordInviteUrl.isEmpty
          ? Stream.value(const ConcordRoomCatalog.poc())
          : openInvitedCatalog(ref, concordInviteUrl),
      retry: _retryCatalog,
    );

/// Opens the community behind [inviteUrl] for the signed-in account.
///
/// Throws a [StateError] when nobody is signed in and a [FormatException] when
/// [inviteUrl] is not a community invitation.
// Not `async*`: a generator body starts in a microtask after Riverpod listens,
// so it also runs for a provider disposed or rebuilt before then, and its Ref
// use escapes as an unhandled error. Here all Ref use ends before the return.
@visibleForTesting
Stream<ConcordRoomCatalog> openInvitedCatalog(Ref ref, String inviteUrl) {
  ref.watch(currentAuthStateProvider);
  final auth = ref.watch(authServiceProvider);
  final account = auth.currentPublicKeyHex;
  if (!auth.isAuthenticated ||
      account == null ||
      auth.currentIdentity == null) {
    throw StateError('Sign in to open this community');
  }
  final uri = Uri.parse(inviteUrl);
  if (!uri.path.startsWith('/invite/')) {
    throw const FormatException('Invalid community invitation');
  }
  final coordinate = NIP19Tlv.decodeNaddr(
    uri.path.substring('/invite/'.length).replaceFirst(RegExp(r'/$'), ''),
  );
  if (coordinate == null ||
      coordinate.kind != 33301 ||
      coordinate.id.isNotEmpty) {
    throw const FormatException('Invalid community invite coordinate');
  }
  final relay = WebSocketRelayGateway(concordRelayUrl);
  final session = ConcordCommunitySession(
    runWork: runConcordWork,
    relay: relay,
    linkSigner: coordinate.author,
    fragment: ConcordInviteFragment.decode(uri.fragment),
    account: account,
    store: DriftConcordStore(
      dao: ref.watch(databaseProvider).concordStoreDao,
      account: account,
      scope: '$concordRelayUrl/community/${coordinate.author}',
    ),
  );
  final close = ref.read(accountStateWriteBarrierProvider).register(
    account,
    () async {
      await session.close();
      await relay.close();
    },
  );
  ref.onDispose(
    () => runProviderDetached(
      close(),
      'close community membership',
      logName: 'ConcordCommunity',
    ),
  );
  return openConcordCatalog(session);
}

/// Starts [session], then follows its catalog.
Stream<ConcordRoomCatalog> openConcordCatalog(
  ConcordCommunitySession session,
) async* {
  try {
    await session.start();
  } on Object catch (error, stackTrace) {
    // Leaving Rooms while it loads makes the start fail too. Nobody listens
    // then, so this stream never runs: nothing is logged or thrown.
    yield* _openFailure(error, stackTrace);
    return;
  }
  yield* watchConcordCatalog(session);
}

/// Logs why Rooms could not open, then passes [error] on.
///
/// Every failure to open looks the same on screen, so the log is the only
/// record of which check refused.
Stream<ConcordRoomCatalog> _openFailure(
  Object error,
  StackTrace stackTrace,
) async* {
  // A FormatException can quote the decrypted invitation, and in browsers its
  // stack trace does too, so neither is logged.
  final reason = switch (error) {
    StateError(:final message) ||
    TimeoutException(:final message?) ||
    RelayConnectionException(:final message) ||
    RelayRejectedException(:final message) => message,
    FormatException() => 'Community invitation or saved data is invalid',
    _ => '${error.runtimeType}',
  };
  Log.warning(
    'Rooms could not open: $reason',
    name: 'ConcordCommunity',
    category: LogCategory.system,
  );
  yield* Stream.error(error, stackTrace);
}

Duration? _retryCatalog(int retryCount, Object error) {
  // The relay has already exhausted its reconnect budget or refused the
  // subscription. Surface the failure instead of recreating the session.
  if (error is RelayConnectionException || error is RelayRejectedException) {
    return null;
  }
  return ProviderContainer.defaultRetry(retryCount, error);
}

/// POC synchronous callers stay available when no real invite is configured.
/// Configured real Rooms never fall through to deterministic test keys.
ConcordRoomCatalog? resolveConcordCatalog(
  AsyncValue<ConcordRoomCatalog> state,
) =>
    state.asData?.value ??
    (concordInviteUrl.isEmpty ? const ConcordRoomCatalog.poc() : null);

ConcordRoomCatalog? currentConcordCatalog(Ref ref) =>
    ref.watch(concordRoomCatalogProvider.select(resolveConcordCatalog));

/// Keeps the catalog observation alive while missing control history catches up.
Stream<ConcordRoomCatalog> watchConcordCatalog(
  ConcordCommunitySession session,
) async* {
  String signatureOf() => jsonEncode([
    session.communityName,
    for (final channel in session.control!.publicChannels)
      [channel.id, channel.name],
  ]);
  var signature = signatureOf();
  var wasReady = session.ready;
  yield ConcordRoomCatalog.real(session);
  await for (final _ in session.changes) {
    if (session.failure != null) {
      throw StateError(
        'Community authority is unavailable: ${session.failure}',
      );
    }
    final next = signatureOf();
    if (next == signature && session.ready == wasReady) continue;
    signature = next;
    wasReady = session.ready;
    yield ConcordRoomCatalog.real(session);
  }
}
