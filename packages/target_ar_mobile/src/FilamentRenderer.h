#ifndef TARGET_AR_FILAMENTRENDERER_H
#define TARGET_AR_FILAMENTRENDERER_H

#include "AnimationClock.h"
#include "GltfLoader.h"
#include "Lighting.h"
#include "ModelGesture.h"
#include "ModelTransform.h"
#include "NativeWindow.h"
#include "VideoBackgroundQuad.h"

#include <gltfio/Animator.h>
#include <math/mat4.h>
#include <utils/Entity.h>

#include <chrono>
#include <cstdint>
#include <deque>
#include <functional>
#include <map>
#include <memory>
#include <string>
#include <vector>

namespace filament
{
class Camera;
class Engine;
class IndexBuffer;
class Material;
class MaterialInstance;
class Renderer;
class Scene;
class SwapChain;
class Texture;
class VertexBuffer;
class View;
} // namespace filament

enum class FilamentInitError
{
    NONE,
    NO_CURRENT_EGL_CONTEXT,
    ENGINE_CREATE_FAILED
};

/// Owns a Filament Engine that shares the EGL context current on the calling thread, plus the
/// scene (the camera image and the glTF models) that is rendered into a window's SwapChain.
///
/// Filament requires its Engine to be used and destroyed on the thread that created it, so
/// every method must be called on the thread that called init().
class FilamentRenderer
{
public:
    FilamentRenderer() = default;
    FilamentRenderer(const FilamentRenderer&) = delete;
    FilamentRenderer& operator=(const FilamentRenderer&) = delete;

    /// Requires an EGL context to be current on this thread.
    /// videoBackgroundMaterial is the compiled video_background.filamat.
    FilamentInitError init(const std::vector<uint8_t>& videoBackgroundMaterial);

    /// Destroys everything init() created. Safe to call when init() never succeeded.
    void deinit();

    /// Renders into the given window from now on, replacing any previous one. The renderer keeps
    /// the window alive until clearSurface() or deinit(). width/height are the surface size in
    /// pixels; a View with an empty viewport draws nothing, without reporting an error.
    void setSurface(NativeWindowPtr window, int width, int height);

    /// Stops rendering and releases the window. Safe to call without a surface.
    void clearSurface();

    /// Renders one frame. Does nothing without a surface.
    void renderFrame();

    /// Makes the next setVideoBackgroundTexture() import the texture even if its id is unchanged.
    void forgetVideoTexture() { mVideoTextureId = 0; }

    /// True while any model's animation is playing.
    bool isAnimating() const;

    /// Shows the given GL texture, owned by someone else (Vuforia), as the video background.
    /// Cheap when called every frame with the same id.
    void setVideoBackgroundTexture(uint32_t glTextureId, uint32_t width, uint32_t height);

    /// Sets where the camera image is drawn. Cheap when called every frame with the same quad.
    void setVideoBackgroundQuad(const VideoBackgroundQuad& quad);

    /// Sets the virtual camera's lens from Vuforia's projection matrix (16 floats, column-major).
    /// The camera stays at the origin; models are placed with setModelPose().
    void setCameraProjection(const float* projection);

    /// Told on the render thread whether the model is now shown.
    using LoadDone = std::function<void(bool loaded)>;

    /// Adds a model, or replaces the one with this name, from GLB bytes. Textures are decoded over
    /// the following updateLoading() calls; until then the old model, if any, stays. It stays too if
    /// the new one cannot be loaded. The model is shown at the target's pose whenever the target is
    /// tracked, see setModelPose().
    void setModel(const std::string& name, std::vector<uint8_t> glb, LoadDone done);

    /// Moves loading forward, one model at a time. Call once per pass while isLoading().
    void updateLoading();

    bool isLoading() const { return !mPending.empty(); }

    /// Destroys the model called name. Returns false if there is none.
    bool removeModel(const std::string& name);

    /// Whether a model with this name exists.
    bool hasModel(const std::string& name) const { return mModels.count(name) != 0; }

    /// Plays one of the model's animations from its start, until it ends or, if loop, until
    /// stopAnimation(). Returns false if there is no such model or animation.
    bool playAnimation(const std::string& name, size_t animationIndex, bool loop);

    /// Stops the model's animation and returns it to its first frame. False if there is no such model.
    bool stopAnimation(const std::string& name);

    /// Moves, turns and scales a model relative to the target, in the target's frame (meters). A
    /// model starts with no offset. This is the offset the app declared: it also becomes the one
    /// resetModel() returns to. Returns false if there is no such model.
    bool setModelOffset(const std::string& name, const ModelOffset& offset);

    /// Applies one touch step to the model's current offset: scale, then turn, then move (see
    /// ModelGesture.h). The move is ignored while the target is not tracked, since there is no plane to
    /// slide on. Returns false if there is no such model.
    bool adjustModel(const std::string& name, const ModelDelta& delta);

    /// Puts the model back at the offset last given to setModelOffset(). False if there is no such model.
    bool resetModel(const std::string& name);

    /// Called when a tap lands on a model: the model's name and the glTF node's name (empty for an
    /// unnamed node). Runs on the render thread. Replaces any previous listener.
    using TapListener = std::function<void(const std::string& modelName, const std::string& nodeName)>;
    void setTapListener(TapListener listener);

    /// Finds which model is under a screen point, in pixels with the origin at the top left, and calls
    /// the tap listener with it and the node that was hit. Does nothing if no model is shown there.
    /// Answered on the CPU against each node's bounding box (see RayPicking.h).
    void pick(int x, int y);

    /// Shows every model at the given model-view matrix (16 floats, column-major): the target's pose
    /// in camera space. Models added later appear at the same pose until hideModels().
    void setModelPose(const float* modelView);

    /// Hides every model, e.g. while the target is not tracked.
    void hideModels();

private:
    /// One loaded glTF model and its playback state.
    struct Model
    {
        AssetPtr asset;
        filament::gltfio::Animator* animator = nullptr; // owned by the asset, null without animations
        size_t animationIndex = 0;
        AnimationClock clock;
        ModelOffset offset;        // where it is now, after any touch steps
        ModelOffset initialOffset; // what the app declared, for resetModel() and the scale limits
        bool visible = false;
    };

    /// A model asked for and not yet shown. The first one in the queue is being loaded.
    struct PendingModel
    {
        std::string name;
        std::vector<uint8_t> glb;
        LoadDone done;
        Model model;
        std::chrono::steady_clock::time_point started;
    };

    void placeModel(Model& model);
    void hideModel(Model& model);
    void updateAnimations();

    void createSceneObjects();
    void buildVideoBackground(const std::vector<uint8_t>& materialPackage);
    void destroyVideoBackground();

    /// Filament's engine, not Vuforia's (AppController has its own mEngine). It creates and owns
    /// every other Filament object below.
    filament::Engine* mFilamentEngine = nullptr;
    filament::Renderer* mRenderer = nullptr;
    filament::Scene* mScene = nullptr;
    filament::View* mView = nullptr;

    /// The virtual camera the 3D scene is seen through, not the device camera Vuforia reads.
    filament::Camera* mVirtualCamera = nullptr;
    utils::Entity mVirtualCameraEntity;

    /// Full-screen quad that will show Vuforia's camera image behind the scene.
    filament::VertexBuffer* mVideoVertexBuffer = nullptr;
    filament::IndexBuffer* mVideoIndexBuffer = nullptr;

    filament::Material* mVideoMaterial = nullptr;
    filament::MaterialInstance* mVideoMaterialInstance = nullptr;
    utils::Entity mVideoEntity;

    filament::Texture* mVideoTexture = nullptr;
    uint32_t mVideoTextureId = 0;

    VideoBackgroundQuad mVideoQuad{}; // what the GPU buffers currently hold, zero until the first quad

    filament::SwapChain* mSwapChain = nullptr;
    NativeWindowPtr mWindow;

    // Owned through RAII, but deinit() resets them explicitly BEFORE the Engine is destroyed:
    // the loader must outlive the model, and both must be gone before the Engine.
    std::unique_ptr<Lighting> mLighting;
    std::unique_ptr<GltfLoader> mGltfLoader;
    std::map<std::string, Model> mModels;
    std::deque<PendingModel> mPending;
    filament::math::mat4f mModelPose; // the target's pose, valid while mTargetTracked
    bool mTargetTracked = false;
    uint32_t mViewportWidth = 0;
    uint32_t mViewportHeight = 0;
    filament::math::mat4f mProjection; // Vuforia's, as given to the virtual camera
    TapListener mTapListener;
    std::chrono::steady_clock::time_point mLastFrame;
};

#endif // TARGET_AR_FILAMENTRENDERER_H
