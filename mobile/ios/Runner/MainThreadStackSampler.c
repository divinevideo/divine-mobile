// ABOUTME: Reads the main thread's call stack by walking its frame pointers.
// ABOUTME: Dart AOT code keeps the same frame layout, so its frames show too.

#include "MainThreadStackSampler.h"

#include <mach/mach.h>
#include <pthread.h>
#include <stdbool.h>

static thread_t attachedThread = MACH_PORT_NULL;
static uintptr_t stackTop = 0;
static uintptr_t stackBottom = 0;

void MainThreadStackSamplerAttach(void) {
  pthread_t thread = pthread_self();
  attachedThread = pthread_mach_thread_np(thread);
  stackTop = (uintptr_t)pthread_get_stackaddr_np(thread);
  stackBottom = stackTop - pthread_get_stacksize_np(thread);
}

#if defined(__arm64__)
// System libraries sign their return addresses in the bits above the address.
static uintptr_t StripSignature(uintptr_t address) {
  return address & 0x0000000fffffffff;
}

// Whether a frame record (caller's frame pointer, return address) at `frame`
// lies on the attached thread's stack, so that reading it cannot fault.
static bool IsOnStack(uintptr_t frame) {
  return frame % sizeof(uintptr_t) == 0 && frame >= stackBottom &&
         frame <= stackTop - 2 * sizeof(uintptr_t);
}
#endif

int MainThreadStackSamplerCapture(uintptr_t *frames, int capacity) {
#if defined(__arm64__)
  if (attachedThread == MACH_PORT_NULL || capacity < 2 ||
      pthread_mach_thread_np(pthread_self()) == attachedThread) {
    return 0;
  }
  if (thread_suspend(attachedThread) != KERN_SUCCESS) return 0;
  // The thread may hold any lock now, malloc's included. Until it resumes,
  // only read memory: no allocation, no logging, no Swift or Objective-C.
  int count = 0;
  arm_thread_state64_t state;
  mach_msg_type_number_t size = ARM_THREAD_STATE64_COUNT;
  if (thread_get_state(attachedThread, ARM_THREAD_STATE64,
                       (thread_state_t)&state, &size) == KERN_SUCCESS) {
    frames[count++] = StripSignature(arm_thread_state64_get_pc(state));
    // A function that calls nothing has no frame record; only the link
    // register knows its caller. Elsewhere it can repeat a frame.
    frames[count++] = StripSignature(arm_thread_state64_get_lr(state));
    uintptr_t frame = arm_thread_state64_get_fp(state);
    while (count < capacity && IsOnStack(frame)) {
      const uintptr_t *record = (const uintptr_t *)frame;
      uintptr_t caller = StripSignature(record[1]);
      if (caller == 0) break;
      if (count != 2 || caller != frames[1]) frames[count++] = caller;
      // Callers sit higher on the stack. Anything else is a damaged chain.
      if (record[0] <= frame) break;
      frame = record[0];
    }
  }
  thread_resume(attachedThread);
  return count;
#else
  return 0;
#endif
}
