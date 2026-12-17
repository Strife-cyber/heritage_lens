#include "RenderThread.h"

#include "Log.h"
#include "RenderPipeline.h"

#include <EGL/eglext.h>

#include <chrono>
#include <future>
#include <memory>
#include <utility>

namespace
{
// EGL attribute lists are key/value pairs, so one pair per line reads best.
// clang-format off
constexpr EGLint CONFIG_ATTRIBUTES[] = {
    EGL_RENDERABLE_TYPE, EGL_OPENGL_ES3_BIT_KHR,
    EGL_SURFACE_TYPE, EGL_WINDOW_BIT | EGL_PBUFFER_BIT,
    EGL_RED_SIZE, 8,
    EGL_GREEN_SIZE, 8,
    EGL_BLUE_SIZE, 8,
    EGL_ALPHA_SIZE, 8,
    EGL_DEPTH_SIZE, 16,
    EGL_NONE
};
constexpr EGLint CONTEXT_ATTRIBUTES[] = { EGL_CONTEXT_CLIENT_VERSION, 3, EGL_NONE };
constexpr EGLint PBUFFER_ATTRIBUTES[] = { EGL_WIDTH, 1, EGL_HEIGHT, 1, EGL_NONE };
// clang-format on

// Animations are redrawn at this interval even without a new camera frame.
constexpr std::chrono::milliseconds ANIMATION_FRAME_DELAY{ 16 };

// Safety net: render now and then even if no camera frame is announced.
constexpr std::chrono::milliseconds IDLE_FRAME_DELAY{ 100 };

constexpr std::chrono::seconds RELEASE_TIMEOUT{ 2 };

bool
logEglFailure(const char* call)
{
    LOG("RenderThread: %s failed, EGL error 0x%04x", call, eglGetError());
    return false;
}
} // namespace

RenderThread::RenderThread(RenderPipeline& pipeline) : mPipeline(pipeline) {}

RenderThread::~RenderThread() { stop(); }

void
RenderThread::start()
{
    if (mThread.joinable())
    {
        return;
    }
    {
        std::lock_guard<std::mutex> lock(mMutex);
        mStopRequested = false;
    }
    mThread = std::thread(&RenderThread::run, this);
}

void
RenderThread::stop()
{
    if (!mThread.joinable())
    {
        return;
    }
    {
        std::lock_guard<std::mutex> lock(mMutex);
        mStopRequested = true;
    }
    mWake.notify_all();
    mThread.join();

    std::lock_guard<std::mutex> lock(mMutex);
    mPending.commands.clear();
}

void
RenderThread::setWindow(NativeWindowPtr window, int width, int height)
{
    {
        std::lock_guard<std::mutex> lock(mMutex);
        mPending.window = WindowRequest{ std::move(window), width, height };
    }
    mWake.notify_all();
}

void
RenderThread::releaseWindow()
{
    if (!mThread.joinable())
    {
        return;
    }
    setWindow(nullptr, 0, 0);

    // Commands run after window requests, so this one running means the window is gone.
    auto done = std::make_shared<std::promise<void>>();
    std::future<void> released = done->get_future();
    post(
        [done](RenderPipeline& pipeline)
        {
            pipeline.forgetCameraTexture();
            done->set_value();
        });
    // Bounded: a thread that failed to start would never answer.
    if (released.wait_for(RELEASE_TIMEOUT) != std::future_status::ready)
    {
        LOG("RenderThread: the window was not released in time");
    }
}

void
RenderThread::configureRendering(int width, int height, int orientation, int rotation)
{
    {
        std::lock_guard<std::mutex> lock(mMutex);
        mPending.configure = ConfigureRequest{ width, height, orientation, rotation };
    }
    mWake.notify_all();
}

void
RenderThread::post(Command command)
{
    {
        std::lock_guard<std::mutex> lock(mMutex);
        mPending.commands.push_back(std::move(command));
    }
    mWake.notify_all();
}

void
RenderThread::notifyFrame()
{
    {
        std::lock_guard<std::mutex> lock(mMutex);
        mPending.frame = true;
    }
    mWake.notify_all();
}

void
RenderThread::run()
{
    if (!createEglContext() || !mPipeline.init())
    {
        destroyEglContext();
        return;
    }

    bool hasWindow = false;
    while (std::optional<PendingRequests> pending =
               waitForWork((hasWindow && mPipeline.isAnimating()) || mPipeline.isLoading() ? ANIMATION_FRAME_DELAY : IDLE_FRAME_DELAY))
    {
        if (pending->window)
        {
            hasWindow = applyWindowRequest(std::move(*pending->window));
        }
        if (pending->configure)
        {
            const ConfigureRequest& request = *pending->configure;
            mPipeline.configureRendering(request.width, request.height, request.orientation, request.rotation);
        }
        for (const Command& command : pending->commands)
        {
            command(mPipeline);
        }
        mPipeline.updateLoading();
        if (hasWindow)
        {
            mPipeline.renderFrame();
        }
    }

    // The pipeline must be torn down while the context is still current.
    mPipeline.deinit();
    destroyEglContext();
}

std::optional<RenderThread::PendingRequests>
RenderThread::waitForWork(std::chrono::milliseconds timeout)
{
    std::unique_lock<std::mutex> lock(mMutex);
    mWake.wait_for(lock, timeout, [&] {
        return mStopRequested || mPending.frame || mPending.window || mPending.configure || !mPending.commands.empty();
    });
    if (mStopRequested)
    {
        return std::nullopt;
    }
    return std::exchange(mPending, PendingRequests{});
}

bool
RenderThread::applyWindowRequest(WindowRequest request)
{
    if (!request.window)
    {
        mPipeline.clearSurface();
        return false;
    }
    mPipeline.setSurface(std::move(request.window), request.width, request.height);
    return true;
}

bool
RenderThread::createEglContext()
{
    mDisplay = eglGetDisplay(EGL_DEFAULT_DISPLAY);
    if (mDisplay == EGL_NO_DISPLAY)
    {
        return logEglFailure("eglGetDisplay");
    }

    EGLint majorVersion = 0;
    EGLint minorVersion = 0;
    if (!eglInitialize(mDisplay, &majorVersion, &minorVersion))
    {
        return logEglFailure("eglInitialize");
    }

    EGLConfig config = nullptr;
    EGLint configCount = 0;
    if (!eglChooseConfig(mDisplay, CONFIG_ATTRIBUTES, &config, 1, &configCount) || configCount == 0)
    {
        return logEglFailure("eglChooseConfig");
    }

    mContext = eglCreateContext(mDisplay, config, EGL_NO_CONTEXT, CONTEXT_ATTRIBUTES);
    if (mContext == EGL_NO_CONTEXT)
    {
        return logEglFailure("eglCreateContext");
    }

    // A context can only be made current together with a surface, and no window exists yet.
    mPbufferSurface = eglCreatePbufferSurface(mDisplay, config, PBUFFER_ATTRIBUTES);
    if (mPbufferSurface == EGL_NO_SURFACE)
    {
        return logEglFailure("eglCreatePbufferSurface");
    }

    if (!eglMakeCurrent(mDisplay, mPbufferSurface, mPbufferSurface, mContext))
    {
        return logEglFailure("eglMakeCurrent");
    }
    return true;
}

void
RenderThread::destroyEglContext()
{
    if (mDisplay == EGL_NO_DISPLAY)
    {
        return;
    }

    eglMakeCurrent(mDisplay, EGL_NO_SURFACE, EGL_NO_SURFACE, EGL_NO_CONTEXT);
    if (mPbufferSurface != EGL_NO_SURFACE)
    {
        eglDestroySurface(mDisplay, mPbufferSurface);
    }
    if (mContext != EGL_NO_CONTEXT)
    {
        eglDestroyContext(mDisplay, mContext);
    }
    eglTerminate(mDisplay);

    mPbufferSurface = EGL_NO_SURFACE;
    mContext = EGL_NO_CONTEXT;
    mDisplay = EGL_NO_DISPLAY;
}
