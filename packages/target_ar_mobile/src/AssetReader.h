#ifndef TARGET_AR_ASSETREADER_H
#define TARGET_AR_ASSETREADER_H

#include <android/asset_manager.h>

#include <cstdint>
#include <vector>

/// Reads a whole asset from the APK. Returns an empty vector if the asset cannot be read.
std::vector<uint8_t> readAsset(AAssetManager* assetManager, const char* name);

/// Reads a whole file from the file system. Returns an empty vector if it cannot be read.
std::vector<uint8_t> readFile(const char* path);

#endif // TARGET_AR_ASSETREADER_H
