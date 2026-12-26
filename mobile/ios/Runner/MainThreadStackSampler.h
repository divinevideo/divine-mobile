// ABOUTME: Reads the main thread's call stack from another thread.
// ABOUTME: Lets the hang log say what the app was stuck in.

#ifndef MainThreadStackSampler_h
#define MainThreadStackSampler_h

#include <stdint.h>

/// Remembers the calling thread as the one to sample. Call on the main thread.
void MainThreadStackSamplerAttach(void);

/// Writes the attached thread's return addresses to `frames`, innermost first,
/// and returns how many there are. Call on any other thread.
///
/// Returns 0 when nothing is attached, on the attached thread itself, and on
/// architectures other than arm64.
int MainThreadStackSamplerCapture(uintptr_t *frames, int capacity);

#endif
