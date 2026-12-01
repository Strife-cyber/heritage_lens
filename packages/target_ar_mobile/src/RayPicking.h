#ifndef TARGET_AR_RAYPICKING_H
#define TARGET_AR_RAYPICKING_H

#include <math/mat4.h>
#include <math/vec3.h>
#include <math/vec4.h>

#include <algorithm>
#include <cmath>
#include <utility>

/// Which model did a tap land on? Answered on the CPU, with a ray against each renderable's bounding
/// box, instead of Filament's GPU picking: that one also sees the video background quad, which covers
/// the whole screen. Header-only and free of Android, so it is tested on the host
/// (app/src/test/cpp/RayPickingTest.cpp).
struct Ray
{
    filament::math::float3 origin;
    filament::math::float3 direction; ///< unit length
};

/// The ray through a screen point, in camera space (the camera sits at the origin looking down -Z).
/// ndcX and ndcY run from -1 to 1, with +Y up; projection is the OpenGL projection used for rendering.
inline Ray
rayFromScreen(const filament::math::mat4f& projection, float ndcX, float ndcY)
{
    using namespace filament::math;
    const mat4f inverseProjection = inverse(projection);
    auto unproject = [&](float ndcZ)
    {
        const float4 point = inverseProjection * float4{ ndcX, ndcY, ndcZ, 1.f };
        return point.xyz / point.w;
    };
    const float3 nearPoint = unproject(-1.f);
    const float3 farPoint = unproject(1.f);
    return { nearPoint, normalize(farPoint - nearPoint) };
}

/// Intersects a ray with a box given in a local space: its center, half size, and the matrix taking
/// that local space to the ray's. Works for rotated and scaled boxes. On a hit, distance is how far
/// along the ray (a negative one means the box is behind the origin and is not a hit).
inline bool
intersectBox(const filament::math::mat4f& localToRay, const filament::math::float3& center, const filament::math::float3& halfExtent,
             const Ray& ray, float& distance)
{
    using namespace filament::math;
    // Bring the ray into the box's space; the same parameter t then applies in both.
    const mat4f rayToLocal = inverse(localToRay);
    const float3 origin = (rayToLocal * float4{ ray.origin, 1.f }).xyz;
    const float3 direction = (rayToLocal * float4{ ray.direction, 0.f }).xyz;

    float tNear = -INFINITY;
    float tFar = INFINITY;
    for (int axis = 0; axis < 3; ++axis)
    {
        const float low = center[axis] - halfExtent[axis];
        const float high = center[axis] + halfExtent[axis];
        if (std::fabs(direction[axis]) < 1e-9f)
        {
            if (origin[axis] < low || origin[axis] > high)
            {
                return false; // parallel to this slab and outside it
            }
            continue;
        }
        float t0 = (low - origin[axis]) / direction[axis];
        float t1 = (high - origin[axis]) / direction[axis];
        if (t0 > t1)
        {
            std::swap(t0, t1);
        }
        tNear = std::max(tNear, t0);
        tFar = std::min(tFar, t1);
        if (tNear > tFar)
        {
            return false;
        }
    }
    if (tFar < 0.f)
    {
        return false;
    }
    distance = std::max(tNear, 0.f);
    return true;
}

#endif // TARGET_AR_RAYPICKING_H
