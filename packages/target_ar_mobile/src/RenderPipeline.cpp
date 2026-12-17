#include "RenderPipeline.h"

#include "AssetReader.h"
#include "Log.h"
#include "VideoBackgroundQuad.h"

#include <GLES3/gl3.h>

#include <vector>

namespace
{
// An asset of this library, merged into the app's assets. In a folder to keep the app's own names clear.
constexpr char VIDEO_BACKGROUND_MATERIAL[] = "target_ar/video_background.filamat";

// With PoseMode::THROTTLED, the shortest time between two pose reports.
constexpr std::chrono::milliseconds POSE_REPORT_INTERVAL{ 100 };

/// Converts Vuforia's video background mesh into the quad Filament draws. Vuforia's positions are a unit
/// quad; the matrix (column-major) maps them onto the screen, including rotation and cropping.
/// Returns false if the mesh is not the 4-vertex, 2-triangle quad this code is written for.
bool
makeVideoBackgroundQuad(const VuMesh& mesh, const VuMatrix44F& matrix, VideoBackgroundQuad& quad)
{
    if (mesh.numVertices != 4 || mesh.numFaces != 2 || mesh.pos == nullptr || mesh.tex == nullptr || mesh.faceIndices == nullptr)
    {
        return false;
    }

    const float* m = matrix.data;
    for (int i = 0; i < 4; ++i)
    {
        const float x = mesh.pos[i * 3];
        const float y = mesh.pos[i * 3 + 1];
        const float z = mesh.pos[i * 3 + 2];
        VideoQuadVertex& vertex = quad.vertices[i];
        vertex.position[0] = m[0] * x + m[4] * y + m[8] * z + m[12];
        vertex.position[1] = m[1] * x + m[5] * y + m[9] * z + m[13];
        vertex.position[2] = m[2] * x + m[6] * y + m[10] * z + m[14];
        vertex.uv[0] = mesh.tex[i * 2];
        vertex.uv[1] = mesh.tex[i * 2 + 1];
    }

    for (int i = 0; i < 6; ++i)
    {
        if (mesh.faceIndices[i] >= 4)
        {
            return false;
        }
        quad.indices[i] = static_cast<uint16_t>(mesh.faceIndices[i]);
    }
    return true;
}
} // namespace

RenderPipeline::RenderPipeline(AppController& controller) : mController(controller) {}

bool
RenderPipeline::init()
{
    const std::vector<uint8_t> videoBackgroundMaterial = readAsset(mAssetManager, VIDEO_BACKGROUND_MATERIAL);
    if (videoBackgroundMaterial.empty())
    {
        LOG("RenderPipeline::init - %s is missing from the assets", VIDEO_BACKGROUND_MATERIAL);
        return false;
    }

    const FilamentInitError error = mFilamentRenderer.init(videoBackgroundMaterial);
    if (error != FilamentInitError::NONE)
    {
        LOG("Error initialising the Filament renderer: %d", static_cast<int>(error));
        return false;
    }
    LOG("Filament renderer initialised, sharing the render thread's EGL context");

    // Models do not survive the render thread restarting (the Engine is rebuilt): the owner of the
    // content, TargetArMobilePlugin, adds them again.
    mWasTracked = false;
    return true;
}

void
RenderPipeline::deinit()
{
    mFilamentRenderer.deinit();
}

bool
RenderPipeline::addModel(const std::string& name, const std::vector<uint8_t>& glb)
{
    return mFilamentRenderer.addModel(name, glb);
}

bool
RenderPipeline::swapModel(const std::string& name, const std::vector<uint8_t>& glb)
{
    return mFilamentRenderer.swapModel(name, glb);
}

bool
RenderPipeline::removeModel(const std::string& name)
{
    return mFilamentRenderer.removeModel(name);
}

bool
RenderPipeline::hasModel(const std::string& name) const
{
    return mFilamentRenderer.hasModel(name);
}

bool
RenderPipeline::playAnimation(const std::string& name, size_t animationIndex, bool loop)
{
    return mFilamentRenderer.playAnimation(name, animationIndex, loop);
}

bool
RenderPipeline::stopAnimation(const std::string& name)
{
    return mFilamentRenderer.stopAnimation(name);
}

bool
RenderPipeline::setModelOffset(const std::string& name, const ModelOffset& offset)
{
    return mFilamentRenderer.setModelOffset(name, offset);
}

bool
RenderPipeline::adjustModel(const std::string& name, const ModelDelta& delta)
{
    return mFilamentRenderer.adjustModel(name, delta);
}

bool
RenderPipeline::resetModel(const std::string& name)
{
    return mFilamentRenderer.resetModel(name);
}

void
RenderPipeline::setTapListener(FilamentRenderer::TapListener listener)
{
    mFilamentRenderer.setTapListener(std::move(listener));
}

void
RenderPipeline::setTrackingListener(TrackingListener listener)
{
    mTrackingListener = std::move(listener);
}

void
RenderPipeline::setPoseListener(PoseListener listener)
{
    mPoseListener = std::move(listener);
}

void
RenderPipeline::setPoseMode(PoseMode mode)
{
    mPoseMode = mode;
}

void
RenderPipeline::pick(int x, int y)
{
    mFilamentRenderer.pick(x, y);
}

void
RenderPipeline::setSurface(NativeWindowPtr window, int width, int height)
{
    mFilamentRenderer.setSurface(std::move(window), width, height);
}

void
RenderPipeline::clearSurface()
{
    mFilamentRenderer.clearSurface();
}

void
RenderPipeline::setAssetManager(AAssetManager* assetManager)
{
    mAssetManager = assetManager;
}

void
RenderPipeline::configureRendering(int width, int height, int orientation, int rotation)
{
    std::vector<int> androidOrientation{ orientation, rotation };
    if (!mController.configureRendering(width, height, androidOrientation.data()))
    {
        LOG("RenderPipeline::configureRendering - Vuforia rejected the rendering configuration");
    }
}

bool
RenderPipeline::renderFrame()
{
    if (!mController.isARStarted())
    {
        return false;
    }

    // prepareToRender() acquires the latest Vuforia state and finishRender() releases it, so the
    // pair has to run every frame. prepareToRender() returns false until the first camera frame.
    int videoBackgroundTextureUnit = 0;
    VuRenderVideoBackgroundData videoBackground{};
    videoBackground.textureUnitData = &videoBackgroundTextureUnit;
    double viewport[6];

    if (mController.prepareToRender(viewport, &videoBackground))
    {
        updateVideoBackground(videoBackgroundTextureUnit);
        updateAugmentation();

        int64_t cameraFrameIndex = 0;
        if (mController.getCameraFrameIndex(cameraFrameIndex))
        {
            mFrameStats.cameraFrame(cameraFrameIndex);
        }
    }

    mFilamentRenderer.renderFrame();
    mFrameStats.frameRendered();
    logFrameStats();
    mController.finishRender();
    return true;
}

void
RenderPipeline::logFrameStats()
{
    const std::chrono::duration<double> now = std::chrono::steady_clock::now().time_since_epoch();
    if (const auto report = mFrameStats.report(now.count()))
    {
        LOG("FrameStats: %.1f render passes/s, %.1f camera frames/s", report->renderedPerSecond, report->cameraPerSecond);
    }
}

void
RenderPipeline::updateVideoBackground(int textureUnit)
{
    VuVector2I textureSize;
    if (!mController.getVideoBackgroundTextureSize(textureSize))
    {
        return;
    }

    // Vuforia does not return the texture's id; it binds the texture to the unit we gave it.
    GLint textureId = 0;
    glActiveTexture(GL_TEXTURE0 + textureUnit);
    glGetIntegerv(GL_TEXTURE_BINDING_2D, &textureId);

    // Filament reads this texture through its own GL context, and changes made in ours are
    // only guaranteed visible to another context once they have finished. Without this the
    // camera image can be stale or torn.
    glFinish();

    mFilamentRenderer.setVideoBackgroundTexture(textureId, textureSize.data[0], textureSize.data[1]);

    const VuRenderState& renderState = mController.getRenderState();
    VideoBackgroundQuad quad{};
    if (renderState.vbMesh != nullptr && makeVideoBackgroundQuad(*renderState.vbMesh, renderState.vbProjectionMatrix, quad))
    {
        mFilamentRenderer.setVideoBackgroundQuad(quad);
    }
    else if (!mWarnedAboutVideoMesh)
    {
        mWarnedAboutVideoMesh = true;
        LOG("RenderPipeline: Vuforia's video background mesh is not the expected 4-vertex quad, keeping the previous one");
    }
}

void
RenderPipeline::updateAugmentation()
{
    VuMatrix44F projection{};
    VuMatrix44F modelView{};
    VuMatrix44F scaledModelView{}; // unused: the sample used it to draw a target-sized box
    const bool tracked = mController.getImageTargetResult(projection, modelView, scaledModelView);

    if (tracked)
    {
        mFilamentRenderer.setCameraProjection(projection.data);
        mFilamentRenderer.setModelPose(modelView.data);
        mLastTrackedName = mController.trackedTargetName();

        if (mPoseListener && mPoseMode != PoseMode::OFF)
        {
            const auto now = std::chrono::steady_clock::now();
            if (mPoseMode == PoseMode::EVERY_FRAME || now - mLastPoseReport >= POSE_REPORT_INTERVAL)
            {
                mLastPoseReport = now;
                mPoseListener(mLastTrackedName, modelView.data);
            }
        }
    }
    else
    {
        mFilamentRenderer.hideModels();
    }

    if (tracked != mWasTracked)
    {
        mWasTracked = tracked;
        if (mTrackingListener)
        {
            mTrackingListener(mLastTrackedName, tracked);
        }
    }
}
