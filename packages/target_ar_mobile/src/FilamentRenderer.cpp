#include "FilamentRenderer.h"

#include "Log.h"
#include "RayPicking.h"

#include <EGL/egl.h>
#include <filament/Camera.h>
#include <filament/Engine.h>
#include <filament/IndexBuffer.h>
#include <filament/Material.h>
#include <filament/MaterialInstance.h>
#include <filament/RenderableManager.h>
#include <filament/Renderer.h>
#include <filament/Scene.h>
#include <filament/SwapChain.h>
#include <filament/Texture.h>
#include <filament/TextureSampler.h>
#include <filament/TransformManager.h>
#include <filament/VertexBuffer.h>
#include <filament/View.h>
#include <filament/Viewport.h>
#include <math/mat4.h>
#include <utils/EntityManager.h>

#include <algorithm>
#include <cmath>
#include <cstddef>
#include <cstring>
#include <iterator>

using namespace filament;

namespace
{
constexpr double FIELD_OF_VIEW_DEGREES = 45.0;
// Meters, like Vuforia's units: the target can be held close to the phone.
constexpr double NEAR_PLANE = 0.01;
constexpr double FAR_PLANE = 100.0;
// Used until setSurface() gives the real size.
constexpr double DEFAULT_ASPECT_RATIO = 1.0;

const VideoQuadVertex VIDEO_QUAD_VERTICES[] = {
    { { -1.f, -1.f, 0.f }, { 0.f, 0.f } },
    { { 1.f, -1.f, 0.f }, { 1.f, 0.f } },
    { { 1.f, 1.f, 0.f }, { 1.f, 1.f } },
    { { -1.f, 1.f, 0.f }, { 0.f, 1.f } },
};
const unsigned short VIDEO_QUAD_INDICES[] = { 0, 1, 2, 0, 2, 3 };

template <typename Resource>
void
destroyAndReset(Engine& engine, Resource*& resource)
{
    if (resource != nullptr)
    {
        engine.destroy(resource);
        resource = nullptr;
    }
}
} // namespace

FilamentInitError
FilamentRenderer::init(const std::vector<uint8_t>& videoBackgroundMaterial)
{
    const EGLContext sharedContext = eglGetCurrentContext();
    if (sharedContext == EGL_NO_CONTEXT)
    {
        LOG("FilamentRenderer::init - no current EGL context on this thread");
        return FilamentInitError::NO_CURRENT_EGL_CONTEXT;
    }

    // Filament creates its own context inside the share group of ours; it does not reuse it.
    mFilamentEngine = Engine::create(Engine::Backend::OPENGL, nullptr, sharedContext);
    if (mFilamentEngine == nullptr)
    {
        LOG("FilamentRenderer::init - Engine::create failed");
        return FilamentInitError::ENGINE_CREATE_FAILED;
    }

    createSceneObjects();
    mLighting = std::make_unique<Lighting>(*mFilamentEngine, *mScene);
    mGltfLoader = std::make_unique<GltfLoader>(*mFilamentEngine);
    buildVideoBackground(videoBackgroundMaterial);
    return FilamentInitError::NONE;
}

void
FilamentRenderer::createSceneObjects()
{
    mRenderer = mFilamentEngine->createRenderer();
    mScene = mFilamentEngine->createScene();
    mView = mFilamentEngine->createView();
    mView->setScene(mScene);
    // Tone mapping would alter the camera image, which is already display-ready. Revisit when the
    // lit glTF models arrive; they will want tone mapping (see ColorGrading with a linear mapper).
    mView->setPostProcessingEnabled(false);

    // A new Camera has no projection. It stays at the origin looking down -Z, like Vuforia's camera
    // space; models are placed relative to it (setModelPose()). This projection is only a default
    // until Vuforia's arrives (setCameraProjection()).
    mVirtualCameraEntity = utils::EntityManager::get().create();
    mVirtualCamera = mFilamentEngine->createCamera(mVirtualCameraEntity);
    mVirtualCamera->setProjection(FIELD_OF_VIEW_DEGREES, DEFAULT_ASPECT_RATIO, NEAR_PLANE, FAR_PLANE);
    mView->setCamera(mVirtualCamera);
    mView->setPostProcessingEnabled(false);
}

void
FilamentRenderer::buildVideoBackground(const std::vector<uint8_t>& materialPackage)
{
    // Both attributes live in one interleaved buffer: Filament needs each one's offset inside a
    // vertex and the size of a whole vertex.
    constexpr uint8_t stride = sizeof(VideoQuadVertex);
    mVideoVertexBuffer =
        VertexBuffer::Builder()
            .vertexCount(std::size(VIDEO_QUAD_VERTICES))
            .bufferCount(1)
            .attribute(VertexAttribute::POSITION, 0, VertexBuffer::AttributeType::FLOAT3, offsetof(VideoQuadVertex, position), stride)
            .attribute(VertexAttribute::UV0, 0, VertexBuffer::AttributeType::FLOAT2, offsetof(VideoQuadVertex, uv), stride)
            .build(*mFilamentEngine);
    mVideoVertexBuffer->setBufferAt(*mFilamentEngine, 0, VertexBuffer::BufferDescriptor(VIDEO_QUAD_VERTICES, sizeof(VIDEO_QUAD_VERTICES)));

    mVideoIndexBuffer =
        IndexBuffer::Builder().indexCount(std::size(VIDEO_QUAD_INDICES)).bufferType(IndexBuffer::IndexType::USHORT).build(*mFilamentEngine);
    mVideoIndexBuffer->setBuffer(*mFilamentEngine, IndexBuffer::BufferDescriptor(VIDEO_QUAD_INDICES, sizeof(VIDEO_QUAD_INDICES)));

    mVideoMaterial = Material::Builder().package(materialPackage.data(), materialPackage.size()).build(*mFilamentEngine);

    if (mVideoMaterial == nullptr)
    {
        LOG("FilamentRenderer::buildVideoBackground - Filament rejected the video background material");
        return;
    }

    mVideoMaterialInstance = mVideoMaterial->createInstance();

    LOG("FilamentRenderer::buildVideoBackground - material %s, has videoTexture: %d", mVideoMaterial->getName(),
        mVideoMaterial->hasParameter("videoTexture"));

    mVideoEntity = utils::EntityManager::get().create();
    const auto result = RenderableManager::Builder(1)
                            .boundingBox({ { -1.f, -1.f, -1.f }, { 1.f, 1.f, 1.f } })
                            .material(0, mVideoMaterialInstance)
                            .geometry(0, RenderableManager::PrimitiveType::TRIANGLES, mVideoVertexBuffer, mVideoIndexBuffer)
                            .culling(false)
                            .receiveShadows(false)
                            .castShadows(false)
                            .priority(0)
                            .build(*mFilamentEngine, mVideoEntity);

    LOG("FilamentRenderer::buildVideoBackground - renderable built: %d", result == RenderableManager::Builder::Result::Success);

    mScene->addEntity(mVideoEntity);
}

void
FilamentRenderer::setSurface(NativeWindowPtr window, int width, int height)
{
    clearSurface();

    if (mFilamentEngine == nullptr)
    {
        LOG("FilamentRenderer::setSurface - called before init(), ignoring the window");
        return;
    }

    mWindow = std::move(window);
    mViewportWidth = static_cast<uint32_t>(width);
    mViewportHeight = static_cast<uint32_t>(height);
    mSwapChain = mFilamentEngine->createSwapChain(mWindow.get());
    mView->setViewport({ 0, 0, static_cast<uint32_t>(width), static_cast<uint32_t>(height) });
    if (height > 0)
    {
        mVirtualCamera->setProjection(FIELD_OF_VIEW_DEGREES, static_cast<double>(width) / height, NEAR_PLANE, FAR_PLANE);
    }
    LOG("FilamentRenderer::setSurface - SwapChain created, viewport %dx%d", width, height);
}

void
FilamentRenderer::clearSurface()
{
    if (mSwapChain != nullptr)
    {
        mFilamentEngine->destroy(mSwapChain);
        // GPU commands that still reference the destroyed SwapChain may be in flight, and going on
        // to tear down the Engine with them pending hangs or crashes. Filament documents
        // flushAndWait() for exactly this case (SurfaceHolder.Callback.surfaceDestroyed).
        mFilamentEngine->flushAndWait();
        mSwapChain = nullptr;
    }
    mWindow.reset();
}

void
FilamentRenderer::renderFrame()
{
    if (mSwapChain == nullptr)
    {
        return;
    }

    updateAnimations();

    // beginFrame() returns false when Filament wants this frame skipped, e.g. because no
    // buffer is available yet. That is normal and the next frame retries.
    if (mRenderer->beginFrame(mSwapChain))
    {
        mRenderer->render(mView);
        mRenderer->endFrame();
    }
}

void
FilamentRenderer::setVideoBackgroundTexture(uint32_t glTextureId, uint32_t width, uint32_t height)
{
    if (mVideoMaterialInstance == nullptr || glTextureId == mVideoTextureId)
    {
        return;
    }

    // import() wraps a GL texture that someone else created; Filament will not delete it.
    Texture* previousTexture = mVideoTexture;
    mVideoTexture = Texture::Builder()
                        .width(width)
                        .height(height)
                        .sampler(Texture::Sampler::SAMPLER_2D)
                        .format(Texture::InternalFormat::RGBA8)
                        .import(glTextureId)
                        .build(*mFilamentEngine);
    mVideoTextureId = glTextureId;

    // A camera image has no mipmaps, so the minification filter must not be a mipmap one.
    const TextureSampler sampler(TextureSampler::MinFilter::LINEAR, TextureSampler::MagFilter::LINEAR);

    mVideoMaterialInstance->setParameter("videoTexture", mVideoTexture, sampler);

    // Only after the material points at the new texture is it safe to destroy the old one.
    if (previousTexture != nullptr)
    {
        mFilamentEngine->destroy(previousTexture);
    }

    LOG("FilamentRenderer::setVideoBackgroundTexture - imported GL texture %u (%ux%u)", glTextureId, width, height);
}

void
FilamentRenderer::setVideoBackgroundQuad(const VideoBackgroundQuad& quad)
{
    if (mVideoVertexBuffer == nullptr || std::memcmp(&quad, &mVideoQuad, sizeof(quad)) == 0)
    {
        return;
    }
    mVideoQuad = quad;

    // Filament reads the data later, on its own schedule, so each upload gets its own copy
    // that Filament frees through the callback once it is done with it.
    auto* vertices = new VideoQuadVertex[quad.vertices.size()];
    std::copy(quad.vertices.begin(), quad.vertices.end(), vertices);
    mVideoVertexBuffer->setBufferAt(*mFilamentEngine, 0,
                                    VertexBuffer::BufferDescriptor(vertices, sizeof(quad.vertices), [](void* buffer, size_t, void*)
                                                                   { delete[] static_cast<VideoQuadVertex*>(buffer); }));

    auto* indices = new uint16_t[quad.indices.size()];
    std::copy(quad.indices.begin(), quad.indices.end(), indices);
    mVideoIndexBuffer->setBuffer(*mFilamentEngine,
                                 IndexBuffer::BufferDescriptor(indices, sizeof(quad.indices), [](void* buffer, size_t, void*)
                                                               { delete[] static_cast<uint16_t*>(buffer); }));
}

void
FilamentRenderer::setCameraProjection(const float* projection)
{
    if (mVirtualCamera == nullptr)
    {
        return;
    }
    // Both are column-major; Filament's camera takes doubles.
    math::mat4f floatMatrix;
    std::memcpy(&floatMatrix, projection, sizeof(floatMatrix));
    mVirtualCamera->setCustomProjection(math::mat4(floatMatrix), NEAR_PLANE, FAR_PLANE);
    mProjection = floatMatrix;
}

void
FilamentRenderer::setModel(const std::string& name, std::vector<uint8_t> glb, LoadDone done)
{
    if (mGltfLoader == nullptr)
    {
        done(false);
        return;
    }
    mPending.push_back(PendingModel{ name, std::move(glb), std::move(done), Model{}, {} });
}

void
FilamentRenderer::updateLoading()
{
    if (mPending.empty())
    {
        return;
    }
    PendingModel& pending = mPending.front();
    if (pending.model.asset == nullptr)
    {
        pending.started = std::chrono::steady_clock::now();
        pending.model.asset = mGltfLoader->beginLoad(pending.glb, *mScene);
        pending.glb = {};
        if (pending.model.asset == nullptr)
        {
            LOG("FilamentRenderer::updateLoading - could not load '%s'", pending.name.c_str());
            const LoadDone done = std::move(pending.done);
            mPending.pop_front();
            done(false);
        }
        return; // at least one pass between parsing and showing
    }
    if (mGltfLoader->updateLoad() < 1.F)
    {
        return;
    }

    gltfio::FilamentInstance* instance = pending.model.asset->getInstance();
    pending.model.animator = instance != nullptr ? instance->getAnimator() : nullptr;
    const std::chrono::duration<float, std::milli> took = std::chrono::steady_clock::now() - pending.started;
    LOG("FilamentRenderer: loaded '%s' in %.0f ms", pending.name.c_str(), took.count());

    Model& model = mModels[pending.name];
    model = std::move(pending.model); // destroys the replaced asset
    if (mTargetTracked)
    {
        placeModel(model);
    }
    const LoadDone done = std::move(pending.done);
    mPending.pop_front();
    done(true);
}

bool
FilamentRenderer::removeModel(const std::string& name)
{
    bool removed = mModels.erase(name) != 0; // the asset's deleter takes it out of the scene
    for (size_t i = 0; i < mPending.size();)
    {
        if (mPending[i].name != name)
        {
            ++i;
            continue;
        }
        if (mPending[i].model.asset != nullptr)
        {
            mGltfLoader->cancelLoad();
        }
        const LoadDone done = std::move(mPending[i].done);
        mPending.erase(mPending.begin() + static_cast<std::ptrdiff_t>(i));
        done(false);
        removed = true;
    }
    return removed;
}

bool
FilamentRenderer::playAnimation(const std::string& name, size_t animationIndex, bool loop)
{
    const auto found = mModels.find(name);
    if (found == mModels.end())
    {
        LOG("FilamentRenderer::playAnimation - there is no model called '%s'", name.c_str());
        return false;
    }
    Model& model = found->second;
    if (model.animator == nullptr || animationIndex >= model.animator->getAnimationCount())
    {
        LOG("FilamentRenderer::playAnimation - '%s' has no animation %zu", name.c_str(), animationIndex);
        return false;
    }
    model.animationIndex = animationIndex;
    model.clock.play(model.animator->getAnimationDuration(animationIndex), loop);
    return true;
}

bool
FilamentRenderer::stopAnimation(const std::string& name)
{
    const auto found = mModels.find(name);
    if (found == mModels.end())
    {
        return false;
    }
    found->second.clock.stop();
    return true;
}

bool
FilamentRenderer::setModelOffset(const std::string& name, const ModelOffset& offset)
{
    const auto found = mModels.find(name);
    if (found == mModels.end())
    {
        LOG("FilamentRenderer::setModelOffset - there is no model called '%s'", name.c_str());
        return false;
    }
    found->second.offset = offset;
    found->second.initialOffset = offset;
    if (mTargetTracked)
    {
        placeModel(found->second);
    }
    return true;
}

bool
FilamentRenderer::adjustModel(const std::string& name, const ModelDelta& delta)
{
    const auto found = mModels.find(name);
    if (found == mModels.end())
    {
        LOG("FilamentRenderer::adjustModel - there is no model called '%s'", name.c_str());
        return false;
    }
    Model& model = found->second;
    model.offset = scaledBy(model.offset, model.initialOffset, delta.scaleBy);
    model.offset = rotatedBy(model.offset, delta.rotateBy);
    if (mTargetTracked && (delta.moveXPixels != 0.f || delta.moveYPixels != 0.f))
    {
        const auto moved = movedPosition(mProjection, mModelPose, model.offset.position, static_cast<float>(mViewportWidth),
                                         static_cast<float>(mViewportHeight), delta.moveXPixels, delta.moveYPixels);
        if (moved)
        {
            model.offset.position = *moved;
        }
    }
    if (mTargetTracked)
    {
        placeModel(model);
    }
    return true;
}

bool
FilamentRenderer::resetModel(const std::string& name)
{
    const auto found = mModels.find(name);
    if (found == mModels.end())
    {
        LOG("FilamentRenderer::resetModel - there is no model called '%s'", name.c_str());
        return false;
    }
    found->second.offset = found->second.initialOffset;
    if (mTargetTracked)
    {
        placeModel(found->second);
    }
    return true;
}

void
FilamentRenderer::setTapListener(TapListener listener)
{
    mTapListener = std::move(listener);
}

void
FilamentRenderer::pick(int x, int y)
{
    if (!mTapListener || !mTargetTracked || mViewportWidth == 0 || mViewportHeight == 0)
    {
        // Models are hidden while the target is not tracked.
        LOG("FilamentRenderer::pick (%d,%d) ignored: listener %d, tracked %d", x, y, mTapListener ? 1 : 0, mTargetTracked ? 1 : 0);
        return;
    }
    const Ray ray = rayFromScreen(mProjection, 2.f * static_cast<float>(x) / static_cast<float>(mViewportWidth) - 1.f,
                                  1.f - 2.f * static_cast<float>(y) / static_cast<float>(mViewportHeight));

    auto& renderables = mFilamentEngine->getRenderableManager();
    auto& transforms = mFilamentEngine->getTransformManager();

    const std::string* hitModel = nullptr;
    const char* hitNode = nullptr;
    float hitDistance = 0.f;
    for (const auto& entry : mModels)
    {
        const Model& model = entry.second;
        if (!model.visible)
        {
            continue;
        }
        const utils::Entity* entities = model.asset->getEntities();
        for (size_t i = 0; i < model.asset->getEntityCount(); ++i)
        {
            if (!renderables.hasComponent(entities[i]) || !transforms.hasComponent(entities[i]))
            {
                continue;
            }
            const Box box = renderables.getAxisAlignedBoundingBox(renderables.getInstance(entities[i]));
            const math::mat4f localToCamera = transforms.getWorldTransform(transforms.getInstance(entities[i]));
            float distance = 0.f;
            if (intersectBox(localToCamera, box.center, box.halfExtent, ray, distance) && (hitModel == nullptr || distance < hitDistance))
            {
                hitModel = &entry.first;
                hitNode = model.asset->getName(entities[i]);
                hitDistance = distance;
            }
        }
    }
    LOG("FilamentRenderer::pick (%d,%d) -> %s", x, y, hitModel != nullptr ? hitModel->c_str() : "no model");
    if (hitModel != nullptr)
    {
        mTapListener(*hitModel, hitNode != nullptr ? hitNode : "");
    }
}

void
FilamentRenderer::setModelPose(const float* modelView)
{
    mModelPose = matrixFromColumnMajor(modelView);
    mTargetTracked = true;
    for (auto& entry : mModels)
    {
        placeModel(entry.second);
    }
}

void
FilamentRenderer::hideModels()
{
    mTargetTracked = false;
    for (auto& entry : mModels)
    {
        hideModel(entry.second);
    }
}

void
FilamentRenderer::placeModel(Model& model)
{
    const math::mat4f matrix = modelMatrix(mModelPose, model.offset);

    auto& transforms = mFilamentEngine->getTransformManager();
    const utils::Entity root = model.asset->getRoot();
    if (transforms.hasComponent(root))
    {
        transforms.setTransform(transforms.getInstance(root), matrix);
    }
    else
    {
        transforms.create(root, {}, matrix);
    }

    if (!model.visible)
    {
        mScene->addEntities(model.asset->getEntities(), model.asset->getEntityCount());
        model.visible = true;
    }
}

void
FilamentRenderer::hideModel(Model& model)
{
    if (model.visible)
    {
        mScene->removeEntities(model.asset->getEntities(), model.asset->getEntityCount());
        model.visible = false;
    }
}

bool
FilamentRenderer::isAnimating() const
{
    for (const auto& entry : mModels)
    {
        if (entry.second.clock.isPlaying())
        {
            return true;
        }
    }
    return false;
}

void
FilamentRenderer::updateAnimations()
{
    // After a pause the gap can be long; do not let the animation jump by all of it.
    constexpr float MAX_FRAME_SECONDS = 0.1F;

    const auto now = std::chrono::steady_clock::now();
    const float elapsed = std::chrono::duration<float>(now - mLastFrame).count();
    mLastFrame = now;
    const float deltaSeconds = std::min(elapsed, MAX_FRAME_SECONDS);

    for (auto& entry : mModels)
    {
        Model& model = entry.second;
        if (model.animator == nullptr)
        {
            continue;
        }
        model.clock.advance(deltaSeconds);
        if (model.clock.takeChanged())
        {
            model.animator->applyAnimation(model.animationIndex, model.clock.time());
            model.animator->updateBoneMatrices();
        }
    }
}

void
FilamentRenderer::deinit()
{
    if (mFilamentEngine == nullptr)
    {
        return;
    }
    LOG("FilamentRenderer::deinit");

    // Order matters: the SwapChain first (clearSurface() waits for the GPU), then everything
    // that hangs off the scene, and the Engine itself last.
    clearSurface();
    if (!mPending.empty() && mPending.front().model.asset != nullptr)
    {
        mGltfLoader->cancelLoad();
    }
    mPending.clear(); // their callers are completed by whoever stops the thread
    mModels.clear(); // destroys every asset, which needs the loader and the Engine alive
    mGltfLoader.reset();
    mLighting.reset();
    destroyVideoBackground();

    mFilamentEngine->destroyCameraComponent(mVirtualCameraEntity);
    utils::EntityManager::get().destroy(mVirtualCameraEntity);
    mVirtualCamera = nullptr;

    destroyAndReset(*mFilamentEngine, mView);
    destroyAndReset(*mFilamentEngine, mScene);
    destroyAndReset(*mFilamentEngine, mRenderer);
    Engine::destroy(&mFilamentEngine);
}

void
FilamentRenderer::destroyVideoBackground()
{
    if (mVideoEntity)
    {
        mScene->remove(mVideoEntity);
        mFilamentEngine->destroy(mVideoEntity);
        utils::EntityManager::get().destroy(mVideoEntity);
    }
    destroyAndReset(*mFilamentEngine, mVideoMaterialInstance);
    destroyAndReset(*mFilamentEngine, mVideoMaterial);

    destroyAndReset(*mFilamentEngine, mVideoTexture);
    mVideoTextureId = 0;
    mVideoQuad = VideoBackgroundQuad{};

    destroyAndReset(*mFilamentEngine, mVideoIndexBuffer);
    destroyAndReset(*mFilamentEngine, mVideoVertexBuffer);
}
