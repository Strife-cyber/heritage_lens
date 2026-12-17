#ifndef TARGET_AR_GLTFLOADER_H
#define TARGET_AR_GLTFLOADER_H

#include <gltfio/AssetLoader.h>
#include <gltfio/FilamentAsset.h>
#include <gltfio/MaterialProvider.h>
#include <gltfio/ResourceLoader.h>
#include <gltfio/TextureProvider.h>
#include <utils/NameComponentManager.h>
#include <utils/NameComponentManager.h>

#include <cstdint>
#include <memory>
#include <vector>

namespace filament
{
class Engine;
class Scene;
} // namespace filament

/// Destroys a glTF asset: takes its entities out of the scene, then gives it back to the loader.
struct AssetDeleter
{
    filament::gltfio::AssetLoader* loader = nullptr;
    filament::Scene* scene = nullptr;

    void operator()(filament::gltfio::FilamentAsset* asset) const;
};

using AssetPtr = std::unique_ptr<filament::gltfio::FilamentAsset, AssetDeleter>;

struct AssetLoaderDeleter
{
    void operator()(filament::gltfio::AssetLoader* loader) const { filament::gltfio::AssetLoader::destroy(&loader); }
};

/// Everything gltfio needs to turn GLB bytes into renderables. Assets it returns must be destroyed
/// before the loader, and the loader before the Engine.
class GltfLoader
{
public:
    explicit GltfLoader(filament::Engine& engine);

    GltfLoader(const GltfLoader&) = delete;
    GltfLoader& operator=(const GltfLoader&) = delete;

    /// Parses a GLB and loads its textures and buffers. Returns an empty pointer on failure.
    /// The entities are NOT in the scene yet: the caller decides when to show them.
    AssetPtr load(const std::vector<uint8_t>& glb, filament::Scene& scene);

    /// Like load(), but textures are decoded in the background: call updateLoad() once per frame
    /// until it returns 1. One load at a time.
    AssetPtr beginLoad(const std::vector<uint8_t>& glb, filament::Scene& scene);

    /// Moves a load started by beginLoad() forward and returns how far it is, 0 to 1.
    float updateLoad();

    /// Stops a load in progress. Call before destroying its asset.
    void cancelLoad() { mResourceLoader.asyncCancelLoad(); }

private:
    // Declaration order is the reverse of destruction order: the ResourceLoader goes first, the
    // material provider and the names last, as the gltfio documentation requires. Without the names,
    // gltfio keeps no node names and FilamentAsset::getName() has nothing to return.
    std::unique_ptr<utils::NameComponentManager> mNames;
    std::unique_ptr<filament::gltfio::MaterialProvider> mMaterials;
    std::unique_ptr<filament::gltfio::TextureProvider> mTextureDecoder;
    std::unique_ptr<filament::gltfio::AssetLoader, AssetLoaderDeleter> mAssetLoader;
    filament::gltfio::ResourceLoader mResourceLoader;
};

#endif // TARGET_AR_GLTFLOADER_H
