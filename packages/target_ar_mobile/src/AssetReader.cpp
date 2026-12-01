#include "AssetReader.h"

#include "Log.h"

#include <fstream>

std::vector<uint8_t>
readAsset(AAssetManager* assetManager, const char* name)
{
    // AAssetManager_open() crashes on a null manager instead of failing, so check it here.
    if (assetManager == nullptr)
    {
        LOG("readAsset(%s) - no AAssetManager", name);
        return {};
    }

    AAsset* asset = AAssetManager_open(assetManager, name, AASSET_MODE_BUFFER);
    if (asset == nullptr)
    {
        LOG("readAsset(%s) - asset not found", name);
        return {};
    }

    const auto* begin = static_cast<const uint8_t*>(AAsset_getBuffer(asset));
    if (begin == nullptr)
    {
        LOG("readAsset(%s) - could not read the asset", name);
        AAsset_close(asset);
        return {};
    }

    std::vector<uint8_t> data(begin, begin + AAsset_getLength(asset));
    AAsset_close(asset);
    return data;
}

std::vector<uint8_t>
readFile(const char* path)
{
    std::ifstream file(path, std::ios::binary | std::ios::ate);
    if (!file)
    {
        LOG("readFile: cannot open %s", path);
        return {};
    }
    std::vector<uint8_t> bytes(static_cast<size_t>(file.tellg()));
    file.seekg(0);
    if (!file.read(reinterpret_cast<char*>(bytes.data()), static_cast<std::streamsize>(bytes.size())))
    {
        LOG("readFile: cannot read %s", path);
        return {};
    }
    return bytes;
}
