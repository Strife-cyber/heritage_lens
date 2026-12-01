#ifndef TARGET_AR_ARERRORCODE_H
#define TARGET_AR_ARERRORCODE_H

/// Error codes reported to the app. They are the same strings as target_ar's ArErrorCode (Dart), so
/// the plugin can pass them through unchanged and the Dart side turns each into its typed ArError.
namespace ArErrorCode
{
constexpr char LICENSE[] = "license";
constexpr char DEVICE_UNSUPPORTED[] = "deviceUnsupported";
constexpr char CAMERA_PERMISSION[] = "cameraPermission";
constexpr char TARGET_LOAD[] = "targetLoad";
constexpr char ASSET_LOAD[] = "assetLoad";
constexpr char ENGINE[] = "engine";
} // namespace ArErrorCode

#endif // TARGET_AR_ARERRORCODE_H
