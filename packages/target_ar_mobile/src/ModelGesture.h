#ifndef TARGET_AR_MODELGESTURE_H
#define TARGET_AR_MODELGESTURE_H

#include "ModelTransform.h"
#include "RayPicking.h"

#include <math/mat4.h>
#include <math/quat.h>
#include <math/vec3.h>
#include <math/vec4.h>

#include <algorithm>
#include <cmath>
#include <optional>

/// What a touch gesture changes about a model, as one step. Dart sends these small steps and native
/// keeps the current offset, so a reset is a native command and late steps cannot reorder. Header-only
/// and free of Android, so it is tested on the host (src/tests/ModelGestureTest.cpp).
struct ModelDelta
{
    float scaleBy = 1.f;           ///< multiplies the scale; 1 changes nothing
    float rotateBy = 0.f;          ///< radians about the target's up axis (counter-clockwise seen from above)
    float moveXPixels = 0.f;       ///< where the model's origin goes on screen, in view pixels, +X to the right
    float moveYPixels = 0.f;       ///< +Y down, like every view pixel
};

/// How far a gesture may scale a model, relative to the scale the app declared.
constexpr float MIN_SCALE_FACTOR = 0.1f;
constexpr float MAX_SCALE_FACTOR = 10.f;

/// The most a single move step may shift a model, in meters. A ray at a grazing angle meets the target's
/// plane very far away; that is a gesture the plane cannot follow, not a move.
constexpr float MAX_MOVE_STEP_METERS = 1.f;

/// The offset after scaling uniformly by factor, kept within [MIN, MAX]_SCALE_FACTOR times the initial
/// scale. A factor that is not a positive number changes nothing.
inline ModelOffset
scaledBy(const ModelOffset& current, const ModelOffset& initial, float factor)
{
    if (!(factor > 0.f) || !std::isfinite(factor))
    {
        return current;
    }
    ModelOffset result = current;
    const float wanted = current.scale.x * factor;
    const float scale = std::clamp(wanted, initial.scale.x * MIN_SCALE_FACTOR, initial.scale.x * MAX_SCALE_FACTOR);
    result.scale = { scale, scale, scale };
    return result;
}

/// The offset after turning by radians about the target's up axis (its Z, out of the image), in place.
inline ModelOffset
rotatedBy(const ModelOffset& current, float radians)
{
    if (!std::isfinite(radians))
    {
        return current;
    }
    using namespace filament::math;
    ModelOffset result = current;
    // The offset rotation is applied in the target's frame, so the turn goes on the left.
    result.rotation = normalize(quatf::fromAxisAngle(float3{ 0.f, 0.f, 1.f }, radians) * current.rotation);
    return result;
}

/// Where a model's origin goes if it follows a finger that moved by (dxPixels, dyPixels) on screen: the
/// model slides in the plane parallel to the target, so it stays at the same height above it.
///
/// position is the model's offset position in the target's frame; targetPose takes the target's frame
/// to camera space; projection is the OpenGL projection used for rendering; view* is the surface size.
/// Empty when the move cannot be followed: the model is behind the camera, the view has no size, or
/// the ray misses the plane.
inline std::optional<filament::math::float3>
movedPosition(const filament::math::mat4f& projection, const filament::math::mat4f& targetPose,
              const filament::math::float3& position, float viewWidth, float viewHeight, float dxPixels, float dyPixels)
{
    using namespace filament::math;
    if (!(viewWidth > 0.f) || !(viewHeight > 0.f))
    {
        return std::nullopt;
    }
    const float4 camera = targetPose * float4{ position, 1.f };
    const float4 clip = projection * camera;
    if (camera.z >= 0.f || !(clip.w > 0.f))
    {
        return std::nullopt; // at or behind the camera (it looks down -Z)
    }
    const float ndcX = clip.x / clip.w + 2.f * dxPixels / viewWidth;
    const float ndcY = clip.y / clip.w - 2.f * dyPixels / viewHeight; // pixels grow downwards, NDC upwards

    const Ray ray = rayFromScreen(projection, ndcX, ndcY);
    const mat4f toTarget = inverse(targetPose);
    const float3 origin = (toTarget * float4{ ray.origin, 1.f }).xyz;
    const float3 direction = (toTarget * float4{ ray.direction, 0.f }).xyz;
    if (std::fabs(direction.z) < 1e-6f)
    {
        return std::nullopt; // parallel to the target's plane
    }
    const float t = (position.z - origin.z) / direction.z;
    if (t < 0.f)
    {
        return std::nullopt;
    }
    const float3 moved{ origin.x + t * direction.x, origin.y + t * direction.y, position.z };
    if (length(moved - position) > MAX_MOVE_STEP_METERS)
    {
        return std::nullopt;
    }
    return moved;
}

#endif // TARGET_AR_MODELGESTURE_H
