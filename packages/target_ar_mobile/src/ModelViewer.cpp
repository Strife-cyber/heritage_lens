#include "ModelViewer.h"

#include "AssetReader.h"
#include "GltfLoader.h"
#include "Lighting.h"
#include "Log.h"

#include <filament/Box.h>
#include <filament/Camera.h>
#include <filament/ColorGrading.h>
#include <filament/Engine.h>
#include <filament/Renderer.h>
#include <filament/Scene.h>
#include <filament/SwapChain.h>
#include <filament/ToneMapper.h>
#include <filament/TransformManager.h>
#include <filament/View.h>
#include <filament/Viewport.h>
#include <math/mat4.h>
#include <utils/EntityManager.h>

#include <chrono>
#include <future>
#include <memory>
#include <utility>

using namespace filament;

namespace
{
constexpr double FIELD_OF_VIEW_DEGREES = 30.0; // narrow, like a product photo
constexpr float DEGREES_TO_RADIANS = 3.14159265F / 180.F;
// How long between frames while loading, or while Filament asks to skip one.
constexpr std::chrono::milliseconds FRAME_DELAY{ 16 };
// Drawn after a change: textures reach the screen a few frames after they are uploaded.
constexpr int FRAMES_AFTER_CHANGE = 4;
} // namespace

struct ModelViewer::State
{
    Engine* engine = Engine::create(Engine::Backend::OPENGL);
    Renderer* renderer = nullptr;
    Scene* scene = nullptr;
    View* view = nullptr;
    Camera* camera = nullptr;
    ColorGrading* colorGrading = nullptr;
    utils::Entity cameraEntity;
    SwapChain* swapChain = nullptr;
    NativeWindowPtr window;
    int width = 0;
    int height = 0;

    std::unique_ptr<Lighting> lighting;
    std::unique_ptr<GltfLoader> loader;
    AssetPtr asset;
    LoadListener loading; // set while a model is loading
    float radius = 1.F;
    OrbitCamera orbit;
    int framesToDraw = 0;

    bool init()
    {
        if (engine == nullptr)
        {
            LOG("ModelViewer: Engine::create failed");
            return false;
        }
        renderer = engine->createRenderer();
        Renderer::ClearOptions clear;
        clear.clearColor = { 0.F, 0.F, 0.F, 0.F };
        clear.clear = true;
        renderer->setClearOptions(clear);

        scene = engine->createScene();
        view = engine->createView();
        view->setScene(scene);
        view->setBlendMode(View::BlendMode::TRANSLUCENT);
        // The same tone mapping as <model-viewer>'s "neutral", so colours stay close to what it showed.
        PBRNeutralToneMapper toneMapper;
        colorGrading = ColorGrading::Builder().toneMapper(&toneMapper).build(*engine);
        view->setColorGrading(colorGrading);

        cameraEntity = utils::EntityManager::get().create();
        camera = engine->createCamera(cameraEntity);
        view->setCamera(camera);

        // Mostly even light, like <model-viewer>'s neutral environment, with a soft sun from the
        // upper front to give the faces some shape.
        lighting = std::make_unique<Lighting>(*engine, *scene, LightingSetup{ 45000.F, 1.4F, { -0.3F, -0.6F, -1.F } });
        loader = std::make_unique<GltfLoader>(*engine);
        return true;
    }

    void destroy()
    {
        if (engine == nullptr)
        {
            return;
        }
        clearSurface();
        dropModel("The viewer was closed.");
        loader.reset();
        lighting.reset();
        engine->destroyCameraComponent(cameraEntity);
        utils::EntityManager::get().destroy(cameraEntity);
        engine->destroy(view);
        engine->destroy(scene);
        engine->destroy(renderer);
        engine->destroy(colorGrading);
        Engine::destroy(&engine);
    }

    void setSurface(NativeWindowPtr newWindow, int newWidth, int newHeight)
    {
        clearSurface();
        window = std::move(newWindow);
        width = newWidth;
        height = newHeight;
        if (window == nullptr || width <= 0 || height <= 0)
        {
            return;
        }
        swapChain = engine->createSwapChain(window.get(), SwapChain::CONFIG_TRANSPARENT);
        view->setViewport({ 0, 0, static_cast<uint32_t>(width), static_cast<uint32_t>(height) });
        frameModel();
    }

    void clearSurface()
    {
        if (swapChain != nullptr)
        {
            engine->destroy(swapChain);
            engine->flushAndWait();
            swapChain = nullptr;
        }
        window.reset();
    }

    void dropModel(const std::string& reason)
    {
        if (loading)
        {
            loader->cancelLoad();
            std::exchange(loading, nullptr)(reason);
        }
        asset.reset();
    }

    void load(const std::string& path, LoadListener listener)
    {
        dropModel("Another model was asked for.");
        asset = loader->beginLoad(readFile(path.c_str()), *scene);
        if (asset == nullptr)
        {
            listener("The file is not a model that can be shown.");
            framesToDraw = FRAMES_AFTER_CHANGE;
            return;
        }
        loading = std::move(listener);
    }

    /// Advances a load in progress and shows the model once it is complete.
    void updateLoad()
    {
        if (!loading || loader->updateLoad() < 1.F)
        {
            return;
        }
        const Aabb box = asset->getBoundingBox();
        radius = length(box.extent());
        // The camera circles the origin, so the model's middle goes there.
        auto& transforms = engine->getTransformManager();
        transforms.setTransform(transforms.getInstance(asset->getRoot()), math::mat4f::translation(-box.center()));
        scene->addEntities(asset->getEntities(), asset->getEntityCount());
        frameModel();
        std::exchange(loading, nullptr)("");
    }

    void frameModel()
    {
        if (width > 0 && height > 0)
        {
            orbit.frame(radius, static_cast<float>(FIELD_OF_VIEW_DEGREES) * DEGREES_TO_RADIANS,
                        static_cast<float>(width) / static_cast<float>(height));
        }
        updateCamera();
    }

    void updateCamera()
    {
        if (width <= 0 || height <= 0)
        {
            return;
        }
        const double distance = orbit.distance();
        camera->setProjection(FIELD_OF_VIEW_DEGREES, static_cast<double>(width) / height, distance * 0.01, distance + 4.0 * radius);
        const auto eye = orbit.eye();
        camera->lookAt({ eye[0], eye[1], eye[2] }, { 0.0, 0.0, 0.0 }, { 0.0, 1.0, 0.0 });
        framesToDraw = FRAMES_AFTER_CHANGE;
    }

    void draw()
    {
        if (swapChain != nullptr && renderer->beginFrame(swapChain))
        {
            renderer->render(view);
            renderer->endFrame();
            --framesToDraw;
        }
    }
};

ModelViewer::ModelViewer() : mThread(&ModelViewer::run, this) {}

ModelViewer::~ModelViewer()
{
    {
        std::lock_guard<std::mutex> lock(mMutex);
        mStopRequested = true;
    }
    mWake.notify_all();
    mThread.join();
}

void
ModelViewer::post(Command command)
{
    {
        std::lock_guard<std::mutex> lock(mMutex);
        mCommands.push_back(std::move(command));
    }
    mWake.notify_all();
}

void
ModelViewer::run()
{
    State state;
    const bool ready = state.init();
    while (true)
    {
        std::deque<Command> commands;
        {
            std::unique_lock<std::mutex> lock(mMutex);
            const auto hasWork = [&] { return mStopRequested || !mCommands.empty(); };
            if (ready && (state.loading || (state.framesToDraw > 0 && state.swapChain != nullptr)))
            {
                mWake.wait_for(lock, FRAME_DELAY, hasWork);
            }
            else
            {
                mWake.wait(lock, hasWork);
            }
            if (mStopRequested)
            {
                break;
            }
            commands.swap(mCommands);
        }
        if (!ready)
        {
            continue;
        }
        for (const Command& command : commands)
        {
            command(state);
        }
        state.updateLoad();
        if (state.framesToDraw > 0)
        {
            state.draw();
        }
    }
    state.destroy();
}

void
ModelViewer::setSurface(NativeWindowPtr window, int width, int height)
{
    // std::function needs a copyable lambda, and the window can only be moved.
    auto held = std::make_shared<NativeWindowPtr>(std::move(window));
    post([held, width, height](State& state) { state.setSurface(std::move(*held), width, height); });
}

void
ModelViewer::releaseSurface()
{
    auto done = std::make_shared<std::promise<void>>();
    std::future<void> released = done->get_future();
    post(
        [done](State& state)
        {
            state.clearSurface();
            done->set_value();
        });
    // Bounded: a viewer whose Engine failed to start never answers.
    released.wait_for(std::chrono::seconds(2));
}

void
ModelViewer::load(std::string path, LoadListener listener)
{
    post([path = std::move(path), listener = std::move(listener)](State& state) { state.load(path, listener); });
}

void
ModelViewer::orbit(float yaw, float pitch, float zoom)
{
    post(
        [yaw, pitch, zoom](State& state)
        {
            state.orbit.orbit(yaw, pitch);
            state.orbit.zoom(zoom);
            state.updateCamera();
        });
}

void
ModelViewer::resetView()
{
    post(
        [](State& state)
        {
            state.orbit.reset();
            state.updateCamera();
        });
}
