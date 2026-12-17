#ifndef TARGET_AR_LIGHTING_H
#define TARGET_AR_LIGHTING_H

#include "EnginePtr.h"

#include <filament/IndirectLight.h>
#include <filament/Scene.h>
#include <utils/Entity.h>
#include <math/vec3.h>

/// A sun and a flat ambient light for the scene. Both are removed when this object is destroyed.
/// How bright the two lights are, and where the sun shines to.
struct LightingSetup
{
    float sunLux = 110000.f; // noon sunlight at Filament's default exposure
    float ambient = 0.6f;    // the same from every direction, 1 is white
    filament::math::float3 sunDirection{ 0.f, -1.f, -0.5f };
};

class Lighting
{
public:
    Lighting(filament::Engine& engine, filament::Scene& scene, const LightingSetup& setup = {});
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
