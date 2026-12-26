import 'package:library_backup/library_backup.dart';
import 'package:test/test.dart';

void main() {
  group(LibraryBackupException, () {
    test('names the problem in toString', () {
      expect(
        const CorruptedLibraryBackupException('chunk failed').toString(),
        equals('LibraryBackupException: chunk failed'),
      );
    });

    test('$UnsupportedLibraryBackupException carries the format version', () {
      const error = UnsupportedLibraryBackupException(3);

      expect(error.version, equals(3));
      expect(error.message, contains('format 3'));
    });

    test('$BackupSourceChangedException carries the changed path', () {
      const error = BackupSourceChangedException('clips/a.mp4');

      expect(error.path, equals('clips/a.mp4'));
      expect(error.message, isNot(contains('clips/a.mp4')));
    });
  });
}
