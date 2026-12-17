#ifndef TARGET_AR_RENDERTHREAD_H
#define TARGET_AR_RENDERTHREAD_H

#include "NativeWindow.h"

#include <EGL/egl.h>

#include <chrono>
#include <condition_variable>
#include <functional>
#include <mutex>
#include <optional>
#include <thread>
#include <vector>

class RenderPipeline;

/// Owns the EGL context and the thread that renders through a RenderPipeline: once per camera frame
/// or request, and continuously while an animation plays.
///
/// The thread stays current on a 1x1 pbuffer for its whole life and never creates an EGLSurface
/// for the app's window. Filament's SwapChain must be the only producer connected to that
/// window: a second one fails with "already connected" and nothing reaches the screen.
class RenderThread
{
public:
    explicit RenderThread(RenderPipeline& pipeline);
    ~RenderThread();

    RenderThread(const RenderThread&) = delete;
    RenderThread& operator=(const RenderThread&) = delete;

    /// Starts the thread: creates the EGL context, initialises the pipeline and renders.
    /// Does nothing if already started.
    void start();

    /// Stops the thread and waits until the pipeline and the EGL context are torn down.
    /// Does nothing if not started.
    void stop();

    /// Sets the window to render into (replacing the current one), or clears it when null.
    /// Takes effect on the render thread before its next frame. Safe to call from any thread.
    void setWindow(NativeWindowPtr window, int width, int height);

    /// Clears the window and waits until the render thread has done so: no frame is rendered
    /// after this returns, until a window is set again. The thread and its models stay.
    void releaseWindow();

    /// Queues a call to RenderPipeline::configureRendering() on the render thread, so that it
    /// never runs concurrently with renderFrame(). Safe to call from any thread.
    void configureRendering(int width, int height, int orientation, int rotation);

    /// A piece of work for the render thread, which gets the pipeline to act on.
    using Command = std::function<void(RenderPipeline&)>;

    /// Queues a command to run on the render thread, after the window and configuration requests
    /// and before the next frame, in the order posted. Needed because Filament objects may only be
    /// touched on the thread that created the Engine. Safe to call from any thread.
    ///
    /// Commands still queued when the thread stops are dropped: they were meant for an Engine that
    /// no longer exists, and whatever they would have changed is gone with it.
    void post(Command command);

    /// Wakes the thread to render a new camera frame. Only signals, so it is safe to call from
    /// Vuforia's camera thread.
    void notifyFrame();

private:
    struct WindowRequest
    {
        NativeWindowPtr window;
        int width;
        int height;
    };

    struct ConfigureRequest
    {
        int width;
        int height;
        int orientation;
        int rotation;
    };

    struct PendingRequests
    {
        std::optional<WindowRequest> window;
        std::optional<ConfigureRequest> configure;
        std::vector<Command> commands;
        bool frame = false;
    };

    void run();

    bool createEglContext();
    void destroyEglContext();

    /// Blocks until there is a request or a camera frame, or the timeout passes.
    /// Returns what was taken from the queue, or nothing once stop() was called.
    std::optional<PendingRequests> waitForWork(std::chrono::milliseconds timeout);

    /// Returns whether there is a window to render into afterwards.
    bool applyWindowRequest(WindowRequest request);

    RenderPipeline& mPipeline;
    std::thread mThread;

    EGLDisplay mDisplay = EGL_NO_DISPLAY;
    EGLContext mContext = EGL_NO_CONTEXT;
    EGLSurface mPbufferSurface = EGL_NO_SURFACE;

    std::mutex mMutex;
    std::condition_variable mWake;
    bool mStopRequested = false;
    PendingRequests mPending;
};

#endif // TARGET_AR_RENDERTHREAD_H
