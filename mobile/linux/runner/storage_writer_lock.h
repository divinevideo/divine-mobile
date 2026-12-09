// One Linux process owns the application's user-scoped secure-storage backend.
#ifndef STORAGE_WRITER_LOCK_H_
#define STORAGE_WRITER_LOCK_H_

// Held until process exit, including plugin shutdown. Never unlink the lock
// file: a replacement inode could admit another writer while this one runs.
bool acquire_storage_writer_lock(const char* application_id);

#endif  // STORAGE_WRITER_LOCK_H_
