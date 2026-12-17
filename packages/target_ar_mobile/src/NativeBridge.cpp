// JNI entry points for org.strifecyber.target_ar_mobile.NativeBridge. Rendering lives in
// RenderPipeline/RenderThread; this file only translates between Kotlin and those objects and the
// Vuforia AppController.
//
// JNI NAMING TRAP: a function name encodes the package, and every underscore in the package or class
// name is written "_1". The package org.strifecyber.target_ar_mobile therefore appears as
// org_strifecyber_target_1ar_1mobile below. A wrong name compiles and fails at runtime with
// UnsatisfiedLinkError, so the `external` functions in NativeBridge.kt and the functions here must be
// changed together.

#include "ArErrorCode.h"
#include "AssetReader.h"
#include "NativeWindow.h"
#include "RenderPipeline.h"
#include "RenderThread.h"

#include <AppController.h>
#include <Log.h>

#include <VuforiaEngine/VuforiaEngine.h>

#include <android/asset_manager_jni.h>
#include <android/native_window_jni.h>
#include <jni.h>

#include <math/quat.h>
#include <math/vec3.h>

#include <cassert>
#include <cstring>
#include <string>
#include <utility>
#include <vector>

/// JVM pointer consumed by the cross-platform AppController.
void* javaVM;

namespace
{
// Destroyed in reverse order, so the render thread stops before the objects it uses go away.
AppController gController;
RenderPipeline gPipeline{ gController };
RenderThread gRenderThread{ gPipeline };

/// What native code needs to call back into Kotlin: the NativeBridge object and its methods.
struct BridgeCallbacks
{
    JavaVM* vm = nullptr;
    jobject bridge = nullptr;
    jmethodID onEngineReady = nullptr;
    jmethodID onEngineFailed = nullptr;
    jmethodID onRequestResult = nullptr;
    jmethodID onTrackingChanged = nullptr;
    jmethodID onPose = nullptr;
    jmethodID onModelTapped = nullptr;
    jmethodID onNativeError = nullptr;
} gBridge;

/// The JNIEnv of the calling thread. Threads that Java does not know about, such as the render
/// thread, are attached for the lifetime of this object.
class ScopedJniEnv
{
public:
    explicit ScopedJniEnv(JavaVM* vm) : mVm(vm)
    {
        if (vm == nullptr)
        {
            return;
        }
        if (vm->GetEnv(reinterpret_cast<void**>(&mEnv), JNI_VERSION_1_6) == JNI_EDETACHED)
        {
            mAttached = vm->AttachCurrentThread(&mEnv, nullptr) == JNI_OK;
            if (!mAttached)
            {
                mEnv = nullptr;
            }
        }
    }
    ~ScopedJniEnv()
    {
        if (mAttached)
        {
            mVm->DetachCurrentThread();
        }
    }
    ScopedJniEnv(const ScopedJniEnv&) = delete;
    ScopedJniEnv& operator=(const ScopedJniEnv&) = delete;

    JNIEnv* get() const { return mEnv; }

private:
    JavaVM* mVm;
    JNIEnv* mEnv = nullptr;
    bool mAttached = false;
};

/// Owns a local reference to a Java string for the length of a callback.
class JavaString
{
public:
    JavaString(JNIEnv* env, const char* text) : mEnv(env), mString(text != nullptr ? env->NewStringUTF(text) : nullptr) {}
    ~JavaString()
    {
        if (mString != nullptr)
        {
            mEnv->DeleteLocalRef(mString);
        }
    }
    JavaString(const JavaString&) = delete;
    JavaString& operator=(const JavaString&) = delete;

    jstring get() const { return mString; }

private:
    JNIEnv* mEnv;
    jstring mString;
};

std::string
toString(JNIEnv* env, jstring javaString)
{
    const char* chars = env->GetStringUTFChars(javaString, nullptr);
    std::string result(chars);
    env->ReleaseStringUTFChars(javaString, chars);
    return result;
}

// --- Native -> Kotlin callbacks. Each one may be called from any thread. -----------------------

void
callEngineReady()
{
    ScopedJniEnv env(gBridge.vm);
    if (env.get() != nullptr && gBridge.bridge != nullptr)
    {
        env.get()->CallVoidMethod(gBridge.bridge, gBridge.onEngineReady);
    }
}

void
callEngineFailed(const char* code, const std::string& message)
{
    LOG("Engine failed (%s): %s", code, message.c_str());
    ScopedJniEnv env(gBridge.vm);
    if (env.get() != nullptr && gBridge.bridge != nullptr)
    {
        JavaString javaCode(env.get(), code);
        JavaString javaMessage(env.get(), message.c_str());
        env.get()->CallVoidMethod(gBridge.bridge, gBridge.onEngineFailed, javaCode.get(), javaMessage.get());
    }
}

/// Completes a request. A null code means success.
void
completeRequest(jlong requestId, const char* code, const std::string& message)
{
    ScopedJniEnv env(gBridge.vm);
    if (env.get() != nullptr && gBridge.bridge != nullptr)
    {
        JavaString javaCode(env.get(), code);
        JavaString javaMessage(env.get(), message.c_str());
        env.get()->CallVoidMethod(gBridge.bridge, gBridge.onRequestResult, requestId, javaCode.get(), javaMessage.get());
    }
}

/// Tells the app about a failure that is not the answer to a request.
void
reportError(const char* code, const std::string& message)
{
    LOG("Error %s: %s", code, message.c_str());
    ScopedJniEnv env(gBridge.vm);
    if (env.get() != nullptr && gBridge.bridge != nullptr)
    {
        JavaString javaCode(env.get(), code);
        JavaString javaMessage(env.get(), message.c_str());
        env.get()->CallVoidMethod(gBridge.bridge, gBridge.onNativeError, javaCode.get(), javaMessage.get());
    }
}

void
reportTrackingChanged(const std::string& targetName, bool tracked)
{
    ScopedJniEnv env(gBridge.vm);
    if (env.get() != nullptr && gBridge.bridge != nullptr)
    {
        JavaString javaName(env.get(), targetName.c_str());
        env.get()->CallVoidMethod(gBridge.bridge, gBridge.onTrackingChanged, javaName.get(), tracked ? JNI_TRUE : JNI_FALSE);
    }
}

void
reportPose(const std::string& targetName, const float* modelView)
{
    ScopedJniEnv env(gBridge.vm);
    if (env.get() == nullptr || gBridge.bridge == nullptr)
    {
        return;
    }
    JavaString javaName(env.get(), targetName.c_str());
    jfloatArray matrix = env.get()->NewFloatArray(16);
    env.get()->SetFloatArrayRegion(matrix, 0, 16, modelView);
    env.get()->CallVoidMethod(gBridge.bridge, gBridge.onPose, javaName.get(), matrix);
    env.get()->DeleteLocalRef(matrix);
}

void
reportModelTapped(const std::string& modelName, const std::string& nodeName)
{
    ScopedJniEnv env(gBridge.vm);
    if (env.get() != nullptr && gBridge.bridge != nullptr)
    {
        JavaString javaModel(env.get(), modelName.c_str());
        JavaString javaNode(env.get(), nodeName.c_str());
        env.get()->CallVoidMethod(gBridge.bridge, gBridge.onModelTapped, javaModel.get(), javaNode.get());
    }
}

/// Picks one of the ArErrorCode strings for an engine start-up failure. Vuforia gives only a message.
const char*
classifyInitFailure(const std::string& message)
{
    if (message.find("icense") != std::string::npos)
    {
        return ArErrorCode::LICENSE;
    }
    if (message.find("not supported") != std::string::npos || message.find("unsupported") != std::string::npos ||
        message.find("device") != std::string::npos)
    {
        return ArErrorCode::DEVICE_UNSUPPORTED;
    }
    return ArErrorCode::ENGINE;
}

AppController::InitConfig
makeInitConfig(jobject activity, const std::string& licenseKey)
{
    AppController::InitConfig initConfig;
    initConfig.vbRenderBackend = VuRenderVBBackendType::VU_RENDER_VB_BACKEND_GLES3;
    initConfig.appData = activity;
    initConfig.licenseKey = licenseKey;

    initConfig.errorMessageCallback = [](const char* errorString) { callEngineFailed(classifyInitFailure(errorString), errorString); };
    initConfig.vuforiaEngineErrorCallback = [](VuErrorCode errorCode)
    {
        switch (errorCode)
        {
        case VU_ENGINE_ERROR_INVALID_LICENSE:
            reportError(ArErrorCode::LICENSE, "Invalid license reported");
            break;
        case VU_ENGINE_ERROR_CAMERA_DEVICE_LOST:
            reportError(ArErrorCode::ENGINE, "Camera device lost");
            break;
        default:
            reportError(ArErrorCode::ENGINE, "Vuforia engine error 0x" + std::to_string(static_cast<int>(errorCode)));
            break;
        }
    };
    initConfig.initDoneCallback = []() { callEngineReady(); };
    return initConfig;
}

/// The offset Dart declared: position in meters, rotation as a quaternion (normalised here), uniform scale.
ModelOffset
makeOffset(float px, float py, float pz, float qx, float qy, float qz, float qw, float scale)
{
    ModelOffset offset;
    offset.position = { px, py, pz };
    offset.rotation = normalize(filament::math::quatf(filament::math::float3{ qx, qy, qz }, qw));
    offset.scale = { scale, scale, scale };
    return offset;
}

/// Reads the model file on the calling thread (the plugin's worker), then loads it on the render
/// thread and completes the request with the outcome.
void
postSetModel(jlong requestId, const std::string& name, const std::string& path, const ModelOffset& offset, int animationIndex, bool loop)
{
    std::vector<uint8_t> glb = readFile(path.c_str());
    if (glb.empty())
    {
        completeRequest(requestId, ArErrorCode::ASSET_LOAD, "Could not read the model file " + path);
        return;
    }
    gRenderThread.post(
        [requestId, name, glb = std::move(glb), offset, animationIndex, loop](RenderPipeline& pipeline)
        {
            // A model with this name is replaced, not duplicated: the app declares the content, native applies it.
            pipeline.setModel(
                name, glb,
                [requestId, name, offset, animationIndex, loop, &pipeline](bool loaded)
                {
                    if (!loaded)
                    {
                        completeRequest(requestId, ArErrorCode::ASSET_LOAD, "Could not load the model for '" + name + "' (not a valid .glb?)");
                        return;
                    }
                    pipeline.setModelOffset(name, offset);
                    if (animationIndex < 0)
                    {
                        pipeline.stopAnimation(name);
                    }
                    else if (!pipeline.playAnimation(name, static_cast<size_t>(animationIndex), loop))
                    {
                        completeRequest(requestId, ArErrorCode::ASSET_LOAD,
                                        "The model for '" + name + "' has no animation " + std::to_string(animationIndex));
                        return;
                    }
                    completeRequest(requestId, nullptr, "");
                });
        });
}
} // namespace

extern "C"
{

/// Called by the JVM when the library is loaded.
JNIEXPORT jint JNICALL
JNI_OnLoad(JavaVM* vm, void* /* reserved */)
{
    assert(vm != nullptr);
    javaVM = vm;
    gBridge.vm = vm;
    return JNI_VERSION_1_6;
}

// --- Engine lifecycle ----------------------------------------------------------------------------

/// Blocks until Vuforia is created. Exactly one of onEngineReady / onEngineFailed is called before it returns.
JNIEXPORT void JNICALL
Java_org_strifecyber_target_1ar_1mobile_NativeBridge_initEngine(JNIEnv* env, jobject thiz, jobject activity, jstring licenseKey)
{
    if (gBridge.bridge != nullptr)
    {
        env->DeleteGlobalRef(gBridge.bridge);
    }
    gBridge.bridge = env->NewGlobalRef(thiz);
    jclass bridgeClass = env->GetObjectClass(thiz);
    gBridge.onEngineReady = env->GetMethodID(bridgeClass, "onEngineReady", "()V");
    gBridge.onEngineFailed = env->GetMethodID(bridgeClass, "onEngineFailed", "(Ljava/lang/String;Ljava/lang/String;)V");
    gBridge.onRequestResult = env->GetMethodID(bridgeClass, "onRequestResult", "(JLjava/lang/String;Ljava/lang/String;)V");
    gBridge.onTrackingChanged = env->GetMethodID(bridgeClass, "onTrackingChanged", "(Ljava/lang/String;Z)V");
    gBridge.onPose = env->GetMethodID(bridgeClass, "onPose", "(Ljava/lang/String;[F)V");
    gBridge.onModelTapped = env->GetMethodID(bridgeClass, "onModelTapped", "(Ljava/lang/String;Ljava/lang/String;)V");
    gBridge.onNativeError = env->GetMethodID(bridgeClass, "onNativeError", "(Ljava/lang/String;Ljava/lang/String;)V");
    env->DeleteLocalRef(bridgeClass);

    gController.setFrameListener([] { gRenderThread.notifyFrame(); });
    gController.initAR(makeInitConfig(activity, toString(env, licenseKey)), AppController::IMAGE_TARGET_ID);
}

JNIEXPORT jboolean JNICALL
Java_org_strifecyber_target_1ar_1mobile_NativeBridge_startEngine(JNIEnv* /* env */, jobject /* thiz */)
{
    return gController.startAR() ? JNI_TRUE : JNI_FALSE;
}

JNIEXPORT void JNICALL
Java_org_strifecyber_target_1ar_1mobile_NativeBridge_stopEngine(JNIEnv* /* env */, jobject /* thiz */)
{
    gController.stopAR();
}

JNIEXPORT void JNICALL
Java_org_strifecyber_target_1ar_1mobile_NativeBridge_deinitEngine(JNIEnv* env, jobject /* thiz */)
{
    gController.deinitAR();
    if (gBridge.bridge != nullptr)
    {
        env->DeleteGlobalRef(gBridge.bridge);
        gBridge.bridge = nullptr;
    }
}

// --- Rendering -----------------------------------------------------------------------------------

JNIEXPORT void JNICALL
Java_org_strifecyber_target_1ar_1mobile_NativeBridge_startRendering(JNIEnv* env, jobject /* thiz */, jobject assetManager)
{
    // Must happen before start(): the render thread reads it while initialising.
    gPipeline.setAssetManager(AAssetManager_fromJava(env, assetManager));
    // These run on the render thread once it is up. The listeners live in the renderer, which is rebuilt on every start.
    gRenderThread.post(
        [](RenderPipeline& pipeline)
        {
            pipeline.setTapListener(reportModelTapped);
            pipeline.setTrackingListener(reportTrackingChanged);
            pipeline.setPoseListener(reportPose);
        });
    gRenderThread.start();
}

JNIEXPORT void JNICALL
Java_org_strifecyber_target_1ar_1mobile_NativeBridge_stopRendering(JNIEnv* /* env */, jobject /* thiz */)
{
    gRenderThread.stop();
}

JNIEXPORT void JNICALL
Java_org_strifecyber_target_1ar_1mobile_NativeBridge_setSurface(JNIEnv* env, jobject /* thiz */, jobject surface, jint width, jint height)
{
    // The render thread takes over the reference ANativeWindow_fromSurface() acquires.
    gRenderThread.setWindow(NativeWindowPtr(ANativeWindow_fromSurface(env, surface)), width, height);
}

JNIEXPORT void JNICALL
Java_org_strifecyber_target_1ar_1mobile_NativeBridge_releaseSurface(JNIEnv* /* env */, jobject /* thiz */)
{
    gRenderThread.releaseWindow();
}

JNIEXPORT void JNICALL
Java_org_strifecyber_target_1ar_1mobile_NativeBridge_clearSurface(JNIEnv* /* env */, jobject /* thiz */)
{
    gRenderThread.setWindow(nullptr, 0, 0);
}

JNIEXPORT void JNICALL
Java_org_strifecyber_target_1ar_1mobile_NativeBridge_configureRendering(JNIEnv* /* env */, jobject /* thiz */, jint width, jint height,
                                                                        jint orientation, jint rotation)
{
    gRenderThread.configureRendering(width, height, orientation, rotation);
}

// --- Targets: replace the tracked Image Target. The request is completed when it is done. -------

JNIEXPORT void JNICALL
Java_org_strifecyber_target_1ar_1mobile_NativeBridge_useDatabaseTarget(JNIEnv* env, jobject /* thiz */, jlong requestId,
                                                                       jstring databasePath, jstring targetName)
{
    gRenderThread.post(
        [requestId, path = toString(env, databasePath), name = toString(env, targetName)](RenderPipeline&)
        {
            std::string error;
            if (gController.useDatabaseTarget(path.c_str(), name.c_str(), error))
            {
                completeRequest(requestId, nullptr, "");
            }
            else
            {
                completeRequest(requestId, ArErrorCode::TARGET_LOAD, error);
            }
        });
}

JNIEXPORT void JNICALL
Java_org_strifecyber_target_1ar_1mobile_NativeBridge_useInstantTarget(JNIEnv* env, jobject /* thiz */, jlong requestId, jstring imagePath,
                                                                      jstring targetName, jfloat widthMeters)
{
    gRenderThread.post(
        [requestId, path = toString(env, imagePath), name = toString(env, targetName), widthMeters](RenderPipeline&)
        {
            std::string error;
            if (gController.useInstantTarget(path.c_str(), name.c_str(), widthMeters, error))
            {
                completeRequest(requestId, nullptr, "");
            }
            else
            {
                completeRequest(requestId, ArErrorCode::TARGET_LOAD, error);
            }
        });
}

JNIEXPORT void JNICALL
Java_org_strifecyber_target_1ar_1mobile_NativeBridge_clearTarget(JNIEnv* /* env */, jobject /* thiz */, jlong requestId)
{
    gRenderThread.post(
        [requestId](RenderPipeline&)
        {
            gController.clearTarget();
            completeRequest(requestId, nullptr, "");
        });
}

// --- Models: named after the target they sit on. -------------------------------------------------

/// Shows (or replaces) the model for a target, with its offset in the target's frame and an optional
/// animation (animationIndex < 0 means none).
JNIEXPORT void JNICALL
Java_org_strifecyber_target_1ar_1mobile_NativeBridge_setModel(JNIEnv* env, jobject /* thiz */, jlong requestId, jstring name, jstring path,
                                                              jfloat px, jfloat py, jfloat pz, jfloat qx, jfloat qy, jfloat qz, jfloat qw,
                                                              jfloat scale, jint animationIndex, jboolean loop)
{
    postSetModel(requestId, toString(env, name), toString(env, path), makeOffset(px, py, pz, qx, qy, qz, qw, scale), animationIndex,
                 loop == JNI_TRUE);
}

/// Moves, turns and scales a model that is already shown, without reloading it: its animation keeps playing.
/// The offset becomes the one resetModel returns to.
JNIEXPORT void JNICALL
Java_org_strifecyber_target_1ar_1mobile_NativeBridge_setModelTransform(JNIEnv* env, jobject /* thiz */, jlong requestId, jstring name,
                                                                       jfloat px, jfloat py, jfloat pz, jfloat qx, jfloat qy, jfloat qz,
                                                                       jfloat qw, jfloat scale)
{
    gRenderThread.post(
        [requestId, modelName = toString(env, name), offset = makeOffset(px, py, pz, qx, qy, qz, qw, scale)](RenderPipeline& pipeline)
        {
            if (pipeline.setModelOffset(modelName, offset))
            {
                completeRequest(requestId, nullptr, "");
            }
            else
            {
                completeRequest(requestId, ArErrorCode::ENGINE, "There is no model for '" + modelName + "' to move");
            }
        });
}

/// One touch step on a model: scale by a factor, turn by radians about the target's up axis, and follow a
/// finger that moved by (dx, dy) view pixels. Not a request: it comes many times a second and one that
/// finds no model (not loaded yet, already gone) is simply dropped.
JNIEXPORT void JNICALL
Java_org_strifecyber_target_1ar_1mobile_NativeBridge_adjustModel(JNIEnv* env, jobject /* thiz */, jstring name, jfloat scaleBy,
                                                                 jfloat rotateBy, jfloat moveXPixels, jfloat moveYPixels)
{
    ModelDelta delta;
    delta.scaleBy = scaleBy;
    delta.rotateBy = rotateBy;
    delta.moveXPixels = moveXPixels;
    delta.moveYPixels = moveYPixels;
    gRenderThread.post([modelName = toString(env, name), delta](RenderPipeline& pipeline) { pipeline.adjustModel(modelName, delta); });
}

/// Puts a model back at the offset Dart declared.
JNIEXPORT void JNICALL
Java_org_strifecyber_target_1ar_1mobile_NativeBridge_resetModel(JNIEnv* env, jobject /* thiz */, jstring name)
{
    gRenderThread.post([modelName = toString(env, name)](RenderPipeline& pipeline) { pipeline.resetModel(modelName); });
}

JNIEXPORT void JNICALL
Java_org_strifecyber_target_1ar_1mobile_NativeBridge_removeModel(JNIEnv* env, jobject /* thiz */, jlong requestId, jstring name)
{
    gRenderThread.post(
        [requestId, modelName = toString(env, name)](RenderPipeline& pipeline)
        {
            pipeline.removeModel(modelName); // removing what is not there is fine: the end state is the same
            completeRequest(requestId, nullptr, "");
        });
}

/// A tap at a view point (pixels, origin top left). A hit comes back through onModelTapped.
JNIEXPORT void JNICALL
Java_org_strifecyber_target_1ar_1mobile_NativeBridge_pick(JNIEnv* /* env */, jobject /* thiz */, jint x, jint y)
{
    gRenderThread.post([x, y](RenderPipeline& pipeline) { pipeline.pick(x, y); });
}

/// 0 = off, 1 = throttled, 2 = every frame.
JNIEXPORT void JNICALL
Java_org_strifecyber_target_1ar_1mobile_NativeBridge_setPoseMode(JNIEnv* /* env */, jobject /* thiz */, jint mode)
{
    const PoseMode poseMode = mode == 2 ? PoseMode::EVERY_FRAME : (mode == 1 ? PoseMode::THROTTLED : PoseMode::OFF);
    gRenderThread.post([poseMode](RenderPipeline& pipeline) { pipeline.setPoseMode(poseMode); });
}

// --- Camera. Both return whether the device accepted the change. --------------------------------

JNIEXPORT jboolean JNICALL
Java_org_strifecyber_target_1ar_1mobile_NativeBridge_setTorch(JNIEnv* /* env */, jobject /* thiz */, jboolean enabled)
{
    return gController.setCameraTorch(enabled == JNI_TRUE) ? JNI_TRUE : JNI_FALSE;
}

/// mode is the ordinal of AppController::CameraFocusMode (the same order as PlatformFocusMode).
JNIEXPORT jboolean JNICALL
Java_org_strifecyber_target_1ar_1mobile_NativeBridge_setFocusMode(JNIEnv* /* env */, jobject /* thiz */, jint mode)
{
    constexpr int LAST_MODE = static_cast<int>(AppController::CameraFocusMode::FIXED);
    if (mode < 0 || mode > LAST_MODE)
    {
        return JNI_FALSE;
    }
    return gController.setCameraFocusMode(static_cast<AppController::CameraFocusMode>(mode)) ? JNI_TRUE : JNI_FALSE;
}

} // extern "C"
