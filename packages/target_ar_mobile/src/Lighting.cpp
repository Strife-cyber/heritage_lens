#include "Lighting.h"

#include <filament/LightManager.h>
#include <math/vec3.h>
#include <utils/EntityManager.h>

using namespace filament;

Lighting::Lighting(Engine& engine, Scene& scene, const LightingSetup& setup) : mEngine(engine), mScene(scene)
{
    // The scene is in camera space (the camera sits at the origin), so "down" here is the phone's.
    mSun = utils::EntityManager::get().create();
    LightManager::Builder(LightManager::Type::SUN)
        .color({ 1.f, 1.f, 0.95f })
        .intensity(setup.sunLux)
        .direction(normalize(setup.sunDirection))
        .castShadows(false)
        .build(engine, mSun);
    scene.addEntity(mSun);

    // One spherical-harmonics band is a constant colour from every direction. Tune to taste.
    const math::float3 flat[] = { { setup.ambient, setup.ambient, setup.ambient } };
    mAmbient = EnginePtr<IndirectLight>(IndirectLight::Builder().irradiance(1, flat).intensity(30000.f).build(engine),
                                        EngineDeleter<IndirectLight>{ &engine });
    scene.setIndirectLight(mAmbient.get());
}

Lighting::~Lighting()
{
    // The scene must stop pointing at the light before mAmbient frees it (member destructors run after this body).
    mScene.setIndirectLight(nullptr);
    mScene.remove(mSun);
    mEngine.getLightManager().destroy(mSun);
    utils::EntityManager::get().destroy(mSun);
}
