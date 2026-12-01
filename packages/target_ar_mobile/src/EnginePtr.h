#ifndef TARGET_AR_ENGINEPTR_H
#define TARGET_AR_ENGINEPTR_H

#include <filament/Engine.h>

#include <memory>

/// Deletes a Filament object through the Engine that created it.
template <typename Resource> struct EngineDeleter
{
    filament::Engine* engine = nullptr;

    void operator()(Resource* resource) const { engine->destroy(resource); }
};

/// unique_ptr for Material, IndirectLight, Texture, ... The Engine must outlive it.
template <typename Resource> using EnginePtr = std::unique_ptr<Resource, EngineDeleter<Resource>>;

#endif // TARGET_AR_ENGINEPTR_H
