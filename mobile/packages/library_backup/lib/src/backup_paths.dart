// ABOUTME: Validates the relative paths files are stored under in a backup,
// ABOUTME: so a restore can never write outside the folder it restores into.

import 'dart:convert';

/// Longest archive path in UTF-8 bytes.
const int maxBackupPathBytes = 1024;

/// Whether [path] may name a file in a backup.
///
/// An archive path is relative, uses `/` between segments, and has no empty,
/// `.` or `..` segment, so joining it onto the restore folder stays inside
/// that folder on every platform. Backslashes and NUL are refused outright:
/// Windows reads a backslash as a separator, and NUL ends a path in C.
bool isValidBackupPath(String path) {
  if (path.isEmpty || utf8.encode(path).length > maxBackupPathBytes) {
    return false;
  }
  if (path.contains(r'\') || path.contains('\u0000')) return false;
  if (path.startsWith('/')) return false;
  for (final segment in path.split('/')) {
    if (segment.isEmpty || segment == '.' || segment == '..') return false;
  }
  return true;
}
