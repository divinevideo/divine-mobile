import 'dart:async';

import 'package:account_state_repository/account_state_repository.dart';
import 'package:mocktail/mocktail.dart';

/// Deterministic repository boundary for app adapter tests. The reusable
/// package separately exercises encrypted relay transport and durable journals.
class FakeAccountState extends Fake implements AccountStateRepository {
  FakeAccountState(this.pubkey, [Map<String, Object?> initial = const {}])
    : data = Map.of(initial);

  @override
  final String pubkey;
  final Map<String, Object?> data;
  final _changes = StreamController<Map<String, Object?>>.broadcast(sync: true);
  int localWrites = 0;
  int synchronizations = 0;
  Completer<void>? pendingWrite;

  @override
  bool get hasReadableLocalState => true;

  /// False for an account whose first relay read is still out.
  @override
  bool hasReadAccount = true;
  @override
  int accountReads = 0;
  @override
  Set<String> keysAtFirstRead = const {};
  @override
  Map<String, Object?> get values => Map.unmodifiable(data);
  @override
  Object? value(String key) => data[key];
  @override
  bool contains(String key) => data.containsKey(key);
  @override
  Stream<Map<String, Object?>> get changes => _changes.stream;
  @override
  Future<void> setValue(String key, Object? value) => setValues({key: value});
  @override
  Future<void> setValues(Map<String, Object?> values) async {
    await pendingWrite?.future;
    ++localWrites;
    data.addAll(values);
    _changes.add(this.values);
  }

  @override
  Future<void> seed(Map<String, Object?> values) async {
    await pendingWrite?.future;
    final known = data.length;
    for (final entry in values.entries) {
      data.putIfAbsent(entry.key, () => entry.value);
    }
    if (data.length != known) _changes.add(this.values);
  }

  @override
  Future<void> synchronize({
    Future<void> Function()? beforeMerge,
    void Function()? onReconciled,
  }) async {
    ++synchronizations;
  }

  void receive(Map<String, Object?> values) {
    data.addAll(values);
    _changes.add(this.values);
  }

  /// A relay read answers with [values].
  void answer([Map<String, Object?> values = const {}]) {
    if (accountReads == 0) keysAtFirstRead = values.keys.toSet();
    hasReadAccount = true;
    ++accountReads;
    receive(values);
  }

  @override
  Future<void> close() => _changes.close();
}
