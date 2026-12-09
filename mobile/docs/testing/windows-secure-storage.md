# Windows recovery storage boundary

The locked `shared_preferences_windows` 2.4.1 backend caches a complete map per
process. Reloading preferences does not reread its file, and an unrelated write
can replace another process's newer values. Pending verification therefore uses
an authoritative secure-storage publication pointer on Windows. The first read
adopts the published legacy preferences pointer, if present; it never selects an
unpublished staged record. Once the secure pointer exists, preferences cannot
override it. Existing immutable records and legacy credential tuples remain
readable during upgrade.

The locked `flutter_secure_storage_windows` 3.1.2 default backend also replaces a
complete map, encrypted with DPAPI, per operation. `WindowsSecureStorage` wraps
the registered platform implementation before the production bootstrap's first
secure-storage call. This covers constant `FlutterSecureStorage` instances,
provider instances, and the key-manager and Keycast package clients because the
facade obtains the platform singleton on every call. The existing encryption,
options, and plugin migration behavior remain in place.

Every platform operation takes the same persistent application-support file
lease. The device-scoped pending-verification queue holds that lease for its
complete save, load, or cleanup operation, including pointer selection,
publication, and retirement. Nested platform calls reuse the lease and retain
their own ordering, so parallel legacy-field deletion cannot overwrite sibling
changes in the encrypted map. Failed publication fences that device queue and
does not retire either record before restart reconciliation. The underlying
plugin still controls file-write durability: this lease does not add atomic
file replacement or power-loss recovery to its encrypted-map backend.
An expired transaction's Zone
context cannot authorize a later callback. Cache recovery preserves both the
encrypted map and the lock file; replacing the lock file could split its identity
between cooperating processes.

This boundary covers current production Windows runners using this bootstrap.
It cannot make an older binary or an independent client honor the lease.
Generated Windows plugin registration precedes `main`; production does not
register a replacement secure-storage plugin later. Current worker isolates
perform media processing, signing/verification with supplied values, or library
backup file/archive operations; they do not call secure storage. The Firebase
background handler is registered only on Android, iOS, and macOS. A future
Windows worker that performs secure I/O must join this boundary before use.
Other platforms retain their existing publication/storage behavior.

Validation uses synthetic values and temporary directories:

```sh
flutter test --no-pub \
  test/services/file_storage_transaction_test.dart \
  test/services/windows_secure_storage_pending_verification_test.dart
```

The first suite uses actual separate Dart processes and the production lease
implementation. The second models the pinned backends' cache and whole-map
semantics while exercising the real recovery service and platform adapter.
These tests on macOS establish local/process and modeled storage evidence, not
Windows native DPAPI behavior.

The existing Windows Desktop CI job additionally runs:

```sh
flutter test --no-pub test/services/windows_secure_storage_native_smoke.dart
```

That explicitly Windows-only smoke test invokes the actual pinned DPAPI plugin
and production installer against an isolated temporary support directory. It
checks parallel writes/deletes, whole recovery operations, late cleanup,
reconstructed backend reads, and preservation of unrelated data. It fails if
invoked on another operating system. Real Windows file-lock and DPAPI evidence
requires this hosted job to finish successfully; compiling or passing modeled
tests alone does not establish it.

Fresh verification entry from Secure Account, sign-up, or sign-in keeps its
attempt available when closed so the PIN can be entered later. Only actual
startup restoration opts into closing as an escape hatch that consumes that
exact attempt. A closed sign-up cubit passes its liveness predicate to storage,
so a late registration result cannot retire a newer pending attempt.
