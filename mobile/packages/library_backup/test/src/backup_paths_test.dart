import 'package:library_backup/library_backup.dart';
import 'package:test/test.dart';

void main() {
  group('isValidBackupPath', () {
    test('accepts a relative path below the backup root', () {
      expect(isValidBackupPath('clips/2026/clip.mp4'), isTrue);
      expect(isValidBackupPath('clip.mp4'), isTrue);
    });

    test('accepts a path of exactly the byte limit', () {
      expect(isValidBackupPath('a' * maxBackupPathBytes), isTrue);
    });

    test('rejects a path longer than the byte limit in UTF-8', () {
      expect(isValidBackupPath('a' * (maxBackupPathBytes + 1)), isFalse);
      expect(isValidBackupPath('ä' * (maxBackupPathBytes ~/ 2 + 1)), isFalse);
    });

    test('rejects paths that could leave the restore directory', () {
      for (final path in [
        '',
        '/etc/passwd',
        '../outside.mp4',
        'clips/../../outside.mp4',
        './clip.mp4',
        'clips//clip.mp4',
        'clips/',
        r'clips\clip.mp4',
        'clip\u0000.mp4',
      ]) {
        expect(isValidBackupPath(path), isFalse, reason: path);
      }
    });
  });
}
