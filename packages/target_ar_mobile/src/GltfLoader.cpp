#include "GltfLoader.h"

#include "Log.h"

#include <filament/Engine.h>
#include <filament/Scene.h>
#include <gltfio/materials/uberarchive.h>
#include <utils/EntityManager.h>

using namespace filament;
using namespace filament::gltfio;

namespace
{
ResourceConfiguration
makeResourceConfiguration(Engine& engine)
{
    ResourceConfiguration config{}; // leaves the deprecated gltfPath empty: a GLB has no relative files
    config.engine = &engine;
    config.normalizeSkinningWeights = true;
    return config;
}
} // namespace

void
AssetDeleter::operator()(FilamentAsset* asset) const
{
    scene->removeEntities(asset->getEntities(), asset->getEntityCount());
    loader->destroyAsset(asset);
}

GltfLoader::GltfLoader(Engine& engine)
    : mNames(std::make_unique<utils::NameComponentManager>(utils::EntityManager::get())),
      mMaterials(createUbershaderProvider(&engine, UBERARCHIVE_DEFAULT_DATA, UBERARCHIVE_DEFAULT_SIZE)),
      mTextureDecoder(createStbProvider(&engine)), mAssetLoader(AssetLoader::create({ &engine, mMaterials.get(), mNames.get() })),
      mResourceLoader(makeResourceConfiguration(engine))
{
    mResourceLoader.addTextureProvider("image/png", mTextureDecoder.get());
    mResourceLoader.addTextureProvider("image/jpeg", mTextureDecoder.get());
}

AssetPtr
GltfLoader::load(const std::vector<uint8_t>& glb, Scene& scene)
{
    FilamentAsset* raw = mAssetLoader->createAsset(glb.data(), static_cast<uint32_t>(glb.size()));
    if (raw == nullptr)
    {
        LOG("GltfLoader::load - could not parse the GLB (%zu bytes)", glb.size());
        return {};
    }

    // From here on, any early return destroys the asset by itself.
    AssetPtr asset(raw, AssetDeleter{ mAssetLoader.get(), &scene });

    if (!mResourceLoader.loadResources(raw))
    {
        LOG("GltfLoader::load - loading buffers and textures failed");
        return {};
    }
    raw->releaseSourceData(); // the CPU copy of the file is no longer needed
    return asset;
}

AssetPtr
GltfLoader::beginLoad(const std::vector<uint8_t>& glb, Scene& scene)
{
    FilamentAsset* raw = glb.empty() ? nullptr : mAssetLoader->createAsset(glb.data(), static_cast<uint32_t>(glb.size()));
    if (raw == nullptr)
    {
        LOG("GltfLoader::beginLoad - could not parse the GLB (%zu bytes)", glb.size());
        return {};
    }
    AssetPtr asset(raw, AssetDeleter{ mAssetLoader.get(), &scene });
    if (!mResourceLoader.asyncBeginLoad(raw))
    {
        LOG("GltfLoader::beginLoad - loading buffers and textures failed");
        return {};
    }
    raw->releaseSourceData();
    return asset;
}

float
GltfLoader::updateLoad()
{
    mResourceLoader.asyncUpdateLoad();
    return mResourceLoader.asyncGetLoadProgress();
}
