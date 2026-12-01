#ifndef TARGET_AR_NATIVEWINDOW_H
#define TARGET_AR_NATIVEWINDOW_H

#include <android/native_window.h>

#include <memory>

/// Releases the reference taken by ANativeWindow_fromSurface() or ANativeWindow_acquire().
struct NativeWindowDeleter
{
    void operator()(ANativeWindow* window) const noexcept { ANativeWindow_release(window); }
};

/// Owns exactly one reference on an ANativeWindow, so the window stays valid for as long as
/// the render thread and Filament use it, whatever the Java Surface does in the meantime.
using NativeWindowPtr = std::unique_ptr<ANativeWindow, NativeWindowDeleter>;

#endif // TARGET_AR_NATIVEWINDOW_H
