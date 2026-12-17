#ifndef TARGET_AR_MODELVIEWER_H
#define TARGET_AR_MODELVIEWER_H

#include "NativeWindow.h"
#include "OrbitCamera.h"

#include <condition_variable>
#include <deque>
#include <functional>
#include <mutex>
#include <string>
#include <thread>

/// The 3D viewer: one glTF model on a transparent background, seen through an orbit camera.
/// No Vuforia and no camera. It owns a thread on which its Filament Engine lives, and renders only
/// when something changed. The public methods are safe to call from any thread.
class ModelViewer
{
public:
    /// Called once per load(), on the viewer's thread, with an empty string on success.
    using LoadListener = std::function<void(const std::string& error)>;

    ModelViewer();
    ~ModelViewer();
    ModelViewer(const ModelViewer&) = delete;
    ModelViewer& operator=(const ModelViewer&) = delete;

    void setSurface(NativeWindowPtr window, int width, int height);

    /// Returns once nothing renders into the window any more.
    void releaseSurface();

    /// Reads and loads a GLB file without blocking the caller, replacing any previous model.
    void load(std::string path, LoadListener listener);

    void orbit(float yaw, float pitch, float zoom);
    void resetView();

private:
    struct State; // the Filament objects, only touched on the viewer's thread
    using Command = std::function<void(State&)>;

    void post(Command command);
    void run();

    std::mutex mMutex;
    std::condition_variable mWake;
    std::deque<Command> mCommands;
    bool mStopRequested = false;
    std::thread mThread; // last: it uses the members above
};

#endif // TARGET_AR_MODELVIEWER_H
