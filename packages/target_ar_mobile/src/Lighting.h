#ifndef TARGET_AR_LIGHTING_H
#define TARGET_AR_LIGHTING_H

#include "EnginePtr.h"

#include <filament/IndirectLight.h>
#include <filament/Scene.h>
#include <utils/Entity.h>

/// A sun and a flat ambient light for the scene. Both are removed when this object is destroyed.
class Lighting
{
public:
    Lighting(filament::Engine& engine, filament::Scene& scene);
    ~Lighting();

    Lighting(const Lighting&) = delete;
    Lighting& operator=(const Lighting&) = delete;

private:
    filament::Engine& mEngine;
    filament::Scene& mScene;
    utils::Entity mSun;
    EnginePtr<filament::IndirectLight> mAmbient;
};

#endif // TARGET_AR_LIGHTING_H
