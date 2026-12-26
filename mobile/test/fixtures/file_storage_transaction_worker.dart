// ABOUTME: Separate-process fixture for the production file transaction runner
// ABOUTME: Uses only temporary synthetic JSON and reports entry before optional blocking

import 'dart:convert';
import 'dart:io';

import 'package:openvine/services/file_storage_transaction.dart';

Future<void> main(List<String> arguments) async {
  final transaction = FileStorageTransaction(File(arguments[0]));
  final state = File(arguments[1]);
  final identity = arguments[2];
  stdout.writeln('started');
  await transaction.run(() async {
    final values = state.existsSync()
        ? jsonDecode(await state.readAsString()) as Map<String, dynamic>
        : <String, dynamic>{};
    stdout.writeln('entered');
    if (arguments[3] == 'hold') await stdin.first;
    if (arguments[3] == 'fail') throw StateError('synthetic operation failure');
    values[identity] = identity;
    await state.writeAsString(jsonEncode(values), flush: true);
  });
  stdout.writeln('finished');
}
