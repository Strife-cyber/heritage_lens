/*===============================================================================
Copyright (c) 2023 PTC Inc. and/or Its Subsidiary Companies. All Rights Reserved.

Vuforia is a trademark of PTC Inc., registered in the United States and other
countries.
===============================================================================*/

#ifndef __APPCONTROLLER_H__
#define __APPCONTROLLER_H__

#include <VuforiaEngine/VuforiaEngine.h>

#include <chrono>
#include <cstdio>
#include <functional>
#include <memory>
#include <string>


/// The AppController provides a platform-independent encapsulation of the Vuforia lifecycle
/// and Observer operation.
class AppController
{

public:
    // Constants
    static constexpr int IMAGE_TARGET_ID = 0;
    static constexpr int MODEL_TARGET_ID = 1;

    // Type definitions
    using ErrorMessageCallback = std::function<void(const char* errorString)>;
    using VuforiaEngineErrorCallback = std::function<void(VuErrorCode errorCode)>;
    using InitDoneCallback = std::function<void()>;

    /// Struct to group initialization parameters passed to initAR
    class InitConfig
    {
    public:
        VuRenderVBBackendType vbRenderBackend{ VU_RENDER_VB_BACKEND_DEFAULT };
        void* appData{ nullptr };
        /// The Vuforia license key, given by the app at runtime (never compiled in).
        std::string licenseKey{};
        ErrorMessageCallback errorMessageCallback{};
        VuforiaEngineErrorCallback vuforiaEngineErrorCallback{};
        InitDoneCallback initDoneCallback{};
    };


    /// Initialize Vuforia. When the initialization is completed successfully the callback
    /// method initDoneCallback will be invoked.
    /// If initialization fails the error callback errorMessageCallback will be invoked.
    /// On Android the appData pointer should be a pointer to the Activity object.
    void initAR(const InitConfig& initConfig, int target);

    /// Start the AR session
    /// Call this method when the app resumes from paused.
    bool startAR();

    /// Stop the AR session
    /// Call this method when the app is paused.
    bool stopAR();

    /// Clean up and deinitialize Vuforia.
    void deinitAR();

    /// Called on Vuforia's camera thread for each new camera frame; it must not call Vuforia.
    /// Set before initAR.
    void setFrameListener(std::function<void()> listener) { mFrameListener = std::move(listener); }

    /// Request that the camera refocuses in the current position
    void cameraPerformAutoFocus();

    /// Restore the camera to continuous autofocus mode
    void cameraRestoreAutoFocus();

    /// Camera focus modes an app can ask for, besides the two single-purpose functions above.
    enum class CameraFocusMode
    {
        TRIGGER_AUTO,    ///< One autofocus pass, then the camera keeps its focus
        CONTINUOUS_AUTO, ///< The camera keeps refocusing by itself
        INFINITY_FOCUS,  ///< Focus on infinity
        MACRO,           ///< Close-up focus
        FIXED            ///< No focusing at all
    };

    /// Turn the camera's torch (flash light) on or off. Returns false if the device does not
    /// support it (on Android Vuforia needs ARCore 1.45 or newer for this) or AR is not running.
    bool setCameraTorch(bool enabled);

    /// Set the camera's focus mode. Returns false if the device does not support the mode or AR is
    /// not running.
    bool setCameraFocusMode(CameraFocusMode mode);

    /// Replace the tracked Image Target with a target from a Device Database (.xml, with its .dat
    /// beside it). A relative path is looked up in the app's assets, as for the built-in database.
    /// Only for the Image Target mode. On failure returns false and fills errorMessage; the
    /// previous target keeps being tracked.
    bool useDatabaseTarget(const char* databasePath, const char* targetName, std::string& errorMessage);

    /// Replace the tracked Image Target with one made at runtime from an image file (jpg, png or
    /// pgm), targetWidthMeters wide. Only for the Image Target mode. On failure returns false and
    /// fills errorMessage; the previous target keeps being tracked.
    bool useInstantTarget(const char* imagePath, const char* targetName, float targetWidthMeters, std::string& errorMessage);

    /// Stop tracking any Image Target.
    void clearTarget();

    /// Configure Vuforia rendering.
    /// This method must be called after initAR and startAR are complete.
    /// This should be called from the Rendering thread.
    /// The orientation is specified as the platform-specific descriptor, hence the typeless parameter.
    bool configureRendering(int width, int height, void* orientation);

    /// Get the dimensions you should use to create the video background texture
    /// This method can only be called after initAR and startAR are complete.
    bool getVideoBackgroundTextureSize(VuVector2I& textureSize);

    /// Query whether the camera is currently started
    bool isARStarted() { return mARStarted; }

    /// The name given to the Image Target being tracked ("" while there is none)
    const std::string& trackedTargetName() const { return mTargetName; }

    /// Call this method at the start of Vuforia rendering.
    /// Gets the latest video background texture from Vuforia.
    /// Whatever the result of this call finishRender must be called before rendering completes.
    bool prepareToRender(double* viewport, VuRenderVideoBackgroundData* renderData);

    /// Call this method when Vuforia rendering is complete, this should be near the end of the
    /// platform render callback.
    void finishRender();

    /// Get the current RenderState
    /// The returned object is only valid after prepareToRender has been called
    const VuRenderState& getRenderState() { return mCurrentRenderState; }

    /// Index of the camera frame in the current state. Only works between prepareToRender and finishRender.
    bool getCameraFrameIndex(int64_t& index) const;

    /// Get rendering information for the world origin position.
    /// Returns false if the world origin position is not currently available.
    bool getOrigin(VuMatrix44F& projectionMatrix, VuMatrix44F& modelViewMatrix);

    /// Get rendering information for the Image Target.
    /// Returns false if Vuforia isn't currently tracking the Image Target.
    bool getImageTargetResult(VuMatrix44F& projectionMatrix, VuMatrix44F& modelViewMatrix, VuMatrix44F& scaledModelViewMatrix);

    /// Get rendering information for the Model Target.
    /// Returns false if Vuforia isn't currently tracking the Model Target.
    bool getModelTargetResult(VuMatrix44F& projectionMatrix, VuMatrix44F& modelViewMatrix, VuMatrix44F& scaledModelViewMatrix);

    /// Get rendering information for the Model Target Guide View.
    /// Returns false if Guide View rendering isn't required for the current frame.
    bool getModelTargetGuideView(VuMatrix44F& projectionMatrix, VuMatrix44F& modelViewMatrix, VuImageInfo& guideViewImageInfo,
                                 VuBool& guideViewImageHasChanged);

    /// Get the PlatformController handle.
    /// The result is only valid after initAR is called and before deinitAR is called.
    VuController* getPlatformController() { return mPlatformController; }


private: // methods
    /// Used by initAR to prepare and invoke Vuforia initialization.
    bool initVuforiaInternal(void* appData);

    /// Convert a Vuforia initialization error to a string message
    static std::string initErrorToString(VuErrorCode error);

    /// Callback for Vuforia to report a runtime error that must be handled.
    /// clientData points to the AppController instance that is going to handle the error.
    static void onEngineError(VuEngineError errorCode, void* clientData);

    /// Called internally by onEngineError on the AppController instance
    /// pointed to by clientData.
    void handleEngineError(VuEngineError errorCode);

    /// Create the set of Vuforia Observers needed in the application
    bool createObservers();

    /// Clean up Observers created by createObservers
    void destroyObservers();

    /// The camera controller, or nullptr (after logging) while AR is not running
    VuController* getCameraController();

    /// Destroys the current object observer and keeps the given one in its place
    void replaceObjectObserver(VuObserver* observer);

    /// Called in prepareToRender to update the cached device pose information
    void updateDevicePose();

private: // data members
    /// Callback to inform the user of synchronous Vuforia Engine creation errors
    ErrorMessageCallback mErrorMessageCallback;
    /// Callback to inform the platform code of asynchronous runtime errors
    /// that occur on Vuforia Engine threads
    VuforiaEngineErrorCallback mVuforeEngineErrorCallback;
    /// Callback to inform the user that initialization is complete
    InitDoneCallback mInitDoneCallback;

    /// Vuforia Engine instance
    VuEngine* mEngine{ nullptr };

    /// Vuforia render controller object
    VuController* mRenderController{ nullptr };

    /// Vuforia platform controller object
    VuController* mPlatformController{ nullptr };

    /// The rendering backend to use for the Video Background
    VuRenderVBBackendType mVbRenderBackend = VuRenderVBBackendType::VU_RENDER_VB_BACKEND_DEFAULT;
    /// The target to use, either IMAGE_TARGET_ID or MODEL_TARGET_ID
    int mTarget = IMAGE_TARGET_ID;

    /// The Vuforia license key, kept for the engine creation
    std::string mLicenseKey;

    /// Name of the Image Target in mObjectObserver
    std::string mTargetName;

    /// The Vuforia camera video mode to use, either DEFAULT, SPEED or QUALITY.
    VuCameraVideoModePreset mCameraVideoMode = VuCameraVideoModePreset::VU_CAMERA_VIDEO_MODE_PRESET_DEFAULT;

    /// Flag that is true when Vuforia is running
    bool mARStarted = false;

    /// Local copy of current RenderState
    VuRenderState mCurrentRenderState;
    /// Remember the display aspect ratio for later configuration of Guide View rendering
    float mDisplayAspectRatio;

    /// The observer for device poses
    VuObserver* mDevicePoseObserver = nullptr;

    /// Data structure with information about the last known device pose
    struct DevicePoseData
    {
        /// Device pose
        VuMatrix44F pose{};

        /// Device pose status
        VuObservationPoseStatus poseStatus{ VU_OBSERVATION_POSE_STATUS_NO_POSE };

        /// Device pose status info
        VuDevicePoseObservationStatusInfo poseStatusInfo{ VU_DEVICE_POSE_OBSERVATION_STATUS_INFO_UNKNOWN };
    };
    DevicePoseData mLatestDevicePoseData{};

    /// Flag set when the tracker is relocalizing
    bool mTimingRelocalizingState{ false };
    /// The time when the tracker entered the relocalizing state
    std::chrono::steady_clock::time_point mEnteredRelocalizingState;
    /// The maximum length of time in the RELOCALIZING state before tracking is reset
    static constexpr int MAX_RELOCALIZING_SECONDS{ 15 };

    /// The observer for either the Image or Model target depending on which target was specified
    VuObserver* mObjectObserver = nullptr;

    /// Between calls to prepareToRender and finishRender this holds a copy of the Vuforia state.
    VuState* mVuforiaState = nullptr;

    std::function<void()> mFrameListener;

    /// If a Model Target Guide View should be displayed this points to the object providing
    /// details of what the App should render.
    VuGuideView* mGuideViewModelTarget = nullptr;
};

#endif /* __APPCONTROLLER_H__ */
