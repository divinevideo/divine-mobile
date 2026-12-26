// ABOUTME: Stands in for the dart binary a ratchet guard runs its detector with.
// ABOUTME: Lets baseline tests choose the detector's report without compiling it.

import 'dart:io';

/// A fake `dart` for a guard's `*_DART` override that prints a chosen report.
///
/// Starting a real detector compiles `package:analyzer` first, about six
/// seconds per call on the CI runner. A test about the baseline only needs the
/// counts, so it takes them from here. Every guard keeps one test that runs
/// its real detector, which is what pins the command and the report format.
class StubDetector {
  StubDetector(Directory directory)
    : _report = File('${directory.path}/stub_detector_report.txt'),
      _executable = File('${directory.path}/stub_detector_dart') {
    _executable.writeAsStringSync(
      '#!/usr/bin/env bash\ncat "${_report.path}"\n',
    );
    final chmod = Process.runSync('chmod', ['+x', _executable.path]);
    if (chmod.exitCode != 0) throw StateError('chmod: ${chmod.stderr}');
    report(const {});
  }

  final File _report;
  final File _executable;

  String get path => _executable.path;

  /// Makes the following guard runs see [counts], keyed by relative path.
  void report(Map<String, int> counts) => _report.writeAsStringSync(
    [
      for (final MapEntry(key: path, value: count) in counts.entries)
        '$path\t$count\n',
    ].join(),
  );
}
