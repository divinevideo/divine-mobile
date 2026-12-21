// ABOUTME: Quest wiring whose repository appears only once the signer is ready,
// ABOUTME: as it does for a Keycast account, for tests of delayed share credit.

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:mocktail/mocktail.dart';
import 'package:openvine/models/auth_rpc_capability.dart';
import 'package:openvine/providers/auth_providers.dart';
import 'package:openvine/providers/thirty_days_quest_providers.dart';
import 'package:quest_repository/quest_repository.dart';

class _MockQuestRepository extends Mock implements QuestRepository {}

class _Capability extends CurrentAuthRpcCapability {
  @override
  AuthRpcCapability build() => AuthRpcCapability.unavailable;

  void ready() => state = AuthRpcCapability.rpcReady;
}

/// Starts with a signer that cannot sign, so there is no quest repository.
class LateSignerQuests {
  LateSignerQuests() {
    for (final action in QuestAppAction.values) {
      when(() => _repository.reportAppAction(action)).thenAnswer((_) async {
        reported.add(action);
        return null;
      });
    }
  }

  final _repository = _MockQuestRepository();

  /// The actions the repository was asked to report.
  final List<QuestAppAction> reported = [];

  late final List<Override> overrides = [
    currentAuthRpcCapabilityProvider.overrideWith(_Capability.new),
    questRepositoryProvider.overrideWith(
      (ref) =>
          ref.watch(currentAuthRpcCapabilityProvider) ==
              AuthRpcCapability.rpcReady
          ? _repository
          : null,
    ),
  ];

  /// Makes the signer ready, which creates the repository.
  void signerReady(BuildContext context) =>
      (ProviderScope.containerOf(context, listen: false).read(
        currentAuthRpcCapabilityProvider.notifier,
      ) as _Capability).ready();
}
