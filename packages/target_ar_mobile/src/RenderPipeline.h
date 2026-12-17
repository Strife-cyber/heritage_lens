#ifndef TARGET_AR_RENDERPIPELINE_H
#define TARGET_AR_RENDERPIPELINE_H

#include "FilamentRenderer.h"
#include "FrameStats.h"
#include "NativeWindow.h"

#include <AppController.h>
#include <android/asset_manager.h>

#include <chrono>
#include <functional>
#include <string>
#include <vector>

/// How often the pose of the tracked target is reported (see RenderPipeline::setPoseMode).
enum class PoseMode
{
    OFF,
    THROTTLED,
    EVERY_FRAME
};

/// One frame of the Vuforia -> Filament pipeline: acquires Vuforia's state, renders the scene
/// with Filament, releases the state.
///
/// Not thread-safe. All methods must be called from the render thread that owns the EGL
/// context (see RenderThread).
class RenderPipeline
{
public:
    /// Called when the tracked target is found or lost. Runs on the render thread.
    using TrackingListener = std::function<void(const std::string& targetName, bool tracked)>;

    /// Called with the target's model-view matrix (16 floats, column-major, camera space) while it is
    /// tracked, as often as the pose mode says. Runs on the render thread.
    using PoseListener = std::function<void(const std::string& targetName, const float* modelView)>;

    explicit RenderPipeline(AppController& controller);

    /// Returns false when rendering cannot work (no EGL context, Engine creation failed).
    bool init();
    void deinit();

    void setSurface(NativeWindowPtr window, int width, int height);
    void clearSurface();

    /// Must be called before init(), from the thread that starts the render thread.
    void setAssetManager(AAssetManager* assetManager);

    /// Vuforia may recreate its camera texture when it restarts: import it again on the next frame.
    void forgetCameraTexture() { mFilamentRenderer.forgetVideoTexture(); }

    /// Passes the surface size and orientation to Vuforia.
    void configureRendering(int width, int height, int orientation, int rotation);

    /// Model commands, see the same-named FilamentRenderer methods. They only log on failure and
    /// return whether they worked.
    void setModel(const std::string& name, std::vector<uint8_t> glb, FilamentRenderer::LoadDone done);
    void updateLoading() { mFilamentRenderer.updateLoading(); }
    bool isLoading() const { return mFilamentRenderer.isLoading(); }
    bool removeModel(const std::string& name);
    bool playAnimation(const std::string& name, size_t animationIndex, bool loop);
    bool stopAnimation(const std::string& name);
    bool setModelOffset(const std::string& name, const ModelOffset& offset);
    bool adjustModel(const std::string& name, const ModelDelta& delta);
    bool resetModel(const std::string& name);

    /// The listeners run on the render thread.
    void setTapListener(FilamentRenderer::TapListener listener);
    void setTrackingListener(TrackingListener listener);
    void setPoseListener(PoseListener listener);
    void setPoseMode(PoseMode mode);

    /// Finds which model is under a screen point (pixels, origin top left). See FilamentRenderer::pick().
    void pick(int x, int y);

    /// Renders one frame. Returns false, without rendering, while Vuforia is not running.
    bool renderFrame();

    /// True while a model animation plays, so frames are needed between camera frames.
    bool isAnimating() const { return mFilamentRenderer.isAnimating(); }

private:
    /// Hands Vuforia's camera texture and video background mesh to Filament. Call after a
    /// successful prepareToRender(); textureUnit is the unit given to it.
    void updateVideoBackground(int textureUnit);

    /// Places the 3D content from Vuforia's tracking result for this frame and reports it. Call
    /// after a successful prepareToRender().
    void updateAugmentation();

    /// Logs render passes against new camera frames, once a second.
    void logFrameStats();

    AppController& mController;
    FilamentRenderer mFilamentRenderer;
    FrameStats mFrameStats;
    AAssetManager* mAssetManager = nullptr;
    bool mWarnedAboutVideoMesh = false;

    TrackingListener mTrackingListener;
    PoseListener mPoseListener;
    PoseMode mPoseMode = PoseMode::OFF;
    bool mWasTracked = false;
    std::string mLastTrackedName;
    std::chrono::steady_clock::time_point mLastPoseReport;
};

#endif // TARGET_AR_RENDERPIPELINE_H
