#include "Lighting.h"

#include <filament/LightManager.h>
#include <math/vec3.h>
#include <utils/EntityManager.h>

using namespace filament;

Lighting::Lighting(Engine& engine, Scene& scene) : mEngine(engine), mScene(scene)
{
    // The scene is in camera space (the camera sits at the origin), so "down" here is the phone's.
    mSun = utils::EntityManager::get().create();
    LightManager::Builder(LightManager::Type::SUN)
        .color({ 1.f, 1.f, 0.95f })
        .intensity(110000.f) // lux, noon sunlight at Filament's default exposure
        .direction(normalize(math::float3{ 0.f, -1.f, -0.5f }))
        .castShadows(false)
        .build(engine, mSun);
    scene.addEntity(mSun);

    // One spherical-harmonics band is a constant colour from every direction. Tune to taste.
    const math::float3 flat[] = { { 0.6f, 0.6f, 0.6f } };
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
