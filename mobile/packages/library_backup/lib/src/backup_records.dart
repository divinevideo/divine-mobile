// ABOUTME: Record framing inside the encrypted part of a library backup.
// ABOUTME: JSON entries, files under a relative path, and a closing count.

/// Record type of a JSON object, framed as `u32 length` and UTF-8 JSON.
const int backupJsonRecord = 0x01;

/// Record type of a file, framed as `u16 path length`, the UTF-8 path,
/// `u64 size` and the bytes.
const int backupFileRecord = 0x02;

/// Record type that ends the archive, followed by `u64` count of the JSON and
/// file records before it.
const int backupEndRecord = 0xFF;

/// Largest JSON record a reader accepts, which bounds its memory use.
const int maxBackupJsonRecordBytes = 64 * 1024 * 1024;

/// Largest file a reader accepts: 1 TiB, far above any recording, so a size
/// field that is garbage fails before anything is written.
const int maxBackupFileBytes = 1 << 40;
