#include "ModelViewer.h"

#include <android/native_window_jni.h>
#include <jni.h>

#include <memory>
#include <string>

// JNI of NativeViewer.kt. The handle is the ModelViewer's address, owned by the Kotlin object.
namespace
{
ModelViewer*
viewerOf(jlong handle)
{
    return reinterpret_cast<ModelViewer*>(handle);
}

/// Keeps the Kotlin object alive until it has been told the result of a load.
struct KotlinCallback
{
    JavaVM* vm = nullptr;
    jobject target = nullptr;
    jlong requestId = 0;

    void operator()(const std::string& error) const
    {
        JNIEnv* env = nullptr;
        const bool attach = vm->GetEnv(reinterpret_cast<void**>(&env), JNI_VERSION_1_6) != JNI_OK;
        if (attach && vm->AttachCurrentThread(&env, nullptr) != JNI_OK)
        {
            return;
        }
        jclass type = env->GetObjectClass(target);
        jmethodID method = env->GetMethodID(type, "onLoaded", "(JLjava/lang/String;)V");
        jstring message = error.empty() ? nullptr : env->NewStringUTF(error.c_str());
        env->CallVoidMethod(target, method, requestId, message);
        env->DeleteLocalRef(type);
        env->DeleteGlobalRef(target);
        if (attach)
        {
            vm->DetachCurrentThread();
        }
    }
};
} // namespace

extern "C"
{
JNIEXPORT jlong JNICALL
Java_org_strifecyber_target_1ar_1mobile_NativeViewer_create(JNIEnv* /* env */, jobject /* thiz */)
{
    return reinterpret_cast<jlong>(new ModelViewer());
}

JNIEXPORT void JNICALL
Java_org_strifecyber_target_1ar_1mobile_NativeViewer_destroy(JNIEnv* /* env */, jobject /* thiz */, jlong handle)
{
    delete viewerOf(handle);
}

JNIEXPORT void JNICALL
Java_org_strifecyber_target_1ar_1mobile_NativeViewer_setSurface(JNIEnv* env, jobject /* thiz */, jlong handle, jobject surface,
                                                                 jint width, jint height)
{
    viewerOf(handle)->setSurface(NativeWindowPtr(ANativeWindow_fromSurface(env, surface)), width, height);
}

JNIEXPORT void JNICALL
Java_org_strifecyber_target_1ar_1mobile_NativeViewer_releaseSurface(JNIEnv* /* env */, jobject /* thiz */, jlong handle)
{
    viewerOf(handle)->releaseSurface();
}

JNIEXPORT void JNICALL
Java_org_strifecyber_target_1ar_1mobile_NativeViewer_load(JNIEnv* env, jobject thiz, jlong handle, jlong requestId, jstring path)
{
    KotlinCallback callback;
    env->GetJavaVM(&callback.vm);
    callback.target = env->NewGlobalRef(thiz);
    callback.requestId = requestId;
    const char* chars = env->GetStringUTFChars(path, nullptr);
    std::string file = chars != nullptr ? chars : "";
    env->ReleaseStringUTFChars(path, chars);
    viewerOf(handle)->load(std::move(file), callback);
}

JNIEXPORT void JNICALL
Java_org_strifecyber_target_1ar_1mobile_NativeViewer_orbit(JNIEnv* /* env */, jobject /* thiz */, jlong handle, jfloat yaw, jfloat pitch,
                                                            jfloat zoom)
{
    viewerOf(handle)->orbit(yaw, pitch, zoom);
}

JNIEXPORT void JNICALL
Java_org_strifecyber_target_1ar_1mobile_NativeViewer_resetView(JNIEnv* /* env */, jobject /* thiz */, jlong handle)
{
    viewerOf(handle)->resetView();
}
}
