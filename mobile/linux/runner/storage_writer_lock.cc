#include "storage_writer_lock.h"

#include <errno.h>
#include <fcntl.h>
#include <pwd.h>
#include <sys/file.h>
#include <sys/stat.h>
#include <unistd.h>

#include <glib.h>
#include <glib/gstdio.h>

namespace {
// This descriptor deliberately lives until the OS closes it at process exit.
// Releasing it during GObject disposal could overlap plugin shutdown writes.
int writer_lock_fd = -1;
}

bool acquire_storage_writer_lock(const char* application_id) {
  if (writer_lock_fd >= 0) return true;

  // The keyring namespace is per OS user/application, not per D-Bus session or
  // XDG profile. Resolve the OS account home so those launch environments all
  // contend on the same inode, including when no session bus is available.
  const struct passwd* account = getpwuid(geteuid());
  if (account == nullptr || account->pw_dir == nullptr) {
    g_warning("Could not resolve the Linux storage owner");
    return false;
  }
  g_autofree gchar* directory = g_build_filename(
      account->pw_dir, ".local", "share", application_id, nullptr);
  if (g_mkdir_with_parents(directory, 0700) != 0) {
    g_warning("Could not prepare the Linux storage lock (%d)", errno);
    return false;
  }
  g_autofree gchar* path = g_build_filename(directory, "storage-writer.lock", nullptr);
  const int descriptor = open(path, O_RDWR | O_CREAT | O_CLOEXEC | O_NOFOLLOW, 0600);
  struct stat status;
  if (descriptor < 0) {
    g_warning("Could not open the Linux storage lock (%d)", errno);
    return false;
  }
  if (fstat(descriptor, &status) != 0 || !S_ISREG(status.st_mode) ||
      status.st_uid != geteuid()) {
    close(descriptor);
    g_warning("The Linux storage lock is not owned by this account");
    return false;
  }
  if (flock(descriptor, LOCK_EX | LOCK_NB) != 0) {
    close(descriptor);
    g_warning("Divine is already running in another desktop session, or its "
              "storage lock is unavailable. Use the existing window.");
    return false;
  }
  writer_lock_fd = descriptor;
  return true;
}
