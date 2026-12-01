// Host test, no Android needed. From packages/target_ar_mobile/src:
//   g++ -std=c++17 -Wall -Wextra -I. -I<filament>/include tests/ModelGestureTest.cpp -o gesture_test
//   ./gesture_test
#include "ModelGesture.h"

#include <cmath>
#include <cstdio>
#include <cstdlib>

using namespace filament::math;

#define CHECK(condition)                                                                                               \
    do                                                                                                                 \
    {                                                                                                                  \
        if (!(condition))                                                                                              \
        {                                                                                                              \
            std::printf("FAILED %s:%d: %s\n", __FILE__, __LINE__, #condition);                                         \
            std::exit(1);                                                                                              \
        }                                                                                                              \
    } while (false)

static bool
near(float a, float b)
{
    return std::fabs(a - b) < 1e-4f;
}

static bool
near(const float3& a, const float3& b)
{
    return near(a.x, b.x) && near(a.y, b.y) && near(a.z, b.z);
}

static float3
apply(const mat4f& matrix, const float3& point)
{
    return (matrix * float4{ point, 1.f }).xyz;
}

/// An OpenGL perspective projection (column-major, like Vuforia's), looking down -Z.
static mat4f
perspective(float verticalFovRadians, float aspect, float nearPlane, float farPlane)
{
    const float f = 1.f / std::tan(verticalFovRadians / 2.f);
    mat4f m(mat4f::NO_INIT);
    m[0] = float4{ f / aspect, 0.f, 0.f, 0.f };
    m[1] = float4{ 0.f, f, 0.f, 0.f };
    m[2] = float4{ 0.f, 0.f, (farPlane + nearPlane) / (nearPlane - farPlane), -1.f };
    m[3] = float4{ 0.f, 0.f, 2.f * farPlane * nearPlane / (nearPlane - farPlane), 0.f };
    return m;
}

/// Where a target-frame point lands on screen, in view pixels with the origin at the top left.
static float2
toPixels(const mat4f& projection, const mat4f& targetPose, const float3& point, float width, float height)
{
    const float4 clip = projection * (targetPose * float4{ point, 1.f });
    return { (clip.x / clip.w + 1.f) * 0.5f * width, (1.f - clip.y / clip.w) * 0.5f * height };
}

int
main()
{
    // --- scaledBy -------------------------------------------------------------------------------
    {
        ModelOffset initial;
        initial.scale = { 0.5f, 0.5f, 0.5f };
        ModelOffset current = initial;

        current = scaledBy(current, initial, 2.f);
        CHECK(near(current.scale, { 1.f, 1.f, 1.f }));      // uniform on all three axes
        current = scaledBy(current, initial, 0.5f);
        CHECK(near(current.scale, { 0.5f, 0.5f, 0.5f }));    // there and back

        current = scaledBy(current, initial, 1000.f);
        CHECK(near(current.scale, { 5.f, 5.f, 5.f }));       // 10x the declared scale at most
        current = scaledBy(current, initial, 0.0001f);
        CHECK(near(current.scale, { 0.05f, 0.05f, 0.05f })); // 0.1x at least

        const ModelOffset before = current;
        CHECK(near(scaledBy(before, initial, 0.f).scale, before.scale));       // not a scale
        CHECK(near(scaledBy(before, initial, -2.f).scale, before.scale));
        CHECK(near(scaledBy(before, initial, NAN).scale, before.scale));
        CHECK(near(scaledBy(before, initial, INFINITY).scale, before.scale));
    }
    {   // Scaling leaves the placement alone.
        ModelOffset initial;
        initial.position = { 0.1f, 0.2f, 0.3f };
        const ModelOffset scaled = scaledBy(initial, initial, 3.f);
        CHECK(near(scaled.position, initial.position));
    }

    // --- rotatedBy ------------------------------------------------------------------------------
    {
        const mat4f identity;
        ModelOffset offset;
        offset = rotatedBy(offset, QUARTER_TURN);
        const mat4f model = modelMatrix(identity, offset);
        CHECK(near(apply(model, { 0.1f, 0.f, 0.f }), { 0.f, 0.1f, 0.f }));  // X turned onto Y, counter-clockwise
        CHECK(near(apply(model, { 0.f, 0.1f, 0.f }), { 0.f, 0.f, 0.1f }));  // up stays up (glTF Y is the target's Z)

        offset = rotatedBy(offset, QUARTER_TURN);
        CHECK(near(apply(modelMatrix(identity, offset), { 0.1f, 0.f, 0.f }), { -0.1f, 0.f, 0.f })); // half a turn
        CHECK(near(length(float4{ offset.rotation.x, offset.rotation.y, offset.rotation.z, offset.rotation.w }), 1.f));
    }
    {   // A model that was turned already keeps that turn, and spins in place about its own origin.
        const mat4f identity;
        ModelOffset offset;
        offset.position = { 0.1f, 0.f, 0.f };
        offset.rotation = quatf::fromAxisAngle(float3{ 0.f, 0.f, 1.f }, QUARTER_TURN);
        offset = rotatedBy(offset, -QUARTER_TURN);
        CHECK(near(apply(modelMatrix(identity, offset), { 0.f, 0.f, 0.f }), { 0.1f, 0.f, 0.f })); // did not orbit
        CHECK(near(apply(modelMatrix(identity, offset), { 0.1f, 0.f, 0.f }), { 0.2f, 0.f, 0.f })); // back to the start
    }
    {   // Many small steps stay a unit quaternion.
        ModelOffset offset;
        for (int i = 0; i < 10000; ++i)
        {
            offset = rotatedBy(offset, 0.013f);
        }
        CHECK(near(length(float4{ offset.rotation.x, offset.rotation.y, offset.rotation.z, offset.rotation.w }), 1.f));
        CHECK(near(rotatedBy(offset, NAN).rotation.w, offset.rotation.w));
    }

    // --- movedPosition --------------------------------------------------------------------------
    const float width = 1000.f;
    const float height = 2000.f;
    const float aspect = width / height;
    const float fov = 1.0f;
    const float f = 1.f / std::tan(fov / 2.f);
    const mat4f projection = perspective(fov, aspect, 0.01f, 100.f);

    {   // A target 0.5 m straight ahead, seen head-on, and a model at its origin.
        const mat4f pose = mat4f::translation(float3{ 0.f, 0.f, -0.5f });
        const float3 position{ 0.f, 0.f, 0.f };

        const auto still = movedPosition(projection, pose, position, width, height, 0.f, 0.f);
        CHECK(still.has_value() && near(*still, position));

        // 100 px to the right is 0.2 of the half width: x = ndc * depth * aspect / f.
        const auto right = movedPosition(projection, pose, position, width, height, 100.f, 0.f);
        CHECK(right.has_value());
        CHECK(near(right->x, 0.2f * 0.5f * aspect / f) && right->x > 0.f);
        CHECK(near(right->y, 0.f) && near(right->z, 0.f));

        // 100 px down the screen is down the image: y falls. The view is twice as tall as wide, so
        // 100 px is 0.1 of the half height: y = ndc * depth / f.
        const auto down = movedPosition(projection, pose, position, width, height, 0.f, 100.f);
        CHECK(down.has_value());
        CHECK(near(down->y, -0.1f * 0.5f / f) && down->y < 0.f);
        CHECK(near(down->x, 0.f) && near(down->z, 0.f));
    }
    {   // The model follows the finger even with the target tilted and turned: after the move, the
        // model's origin is exactly the dragged distance away on screen, and still at its own height.
        const mat4f pose = mat4f::translation(float3{ 0.03f, -0.02f, -0.6f }) * mat4f::rotation(0.7f, float3{ 1.f, 0.f, 0.f }) *
                           mat4f::rotation(0.4f, float3{ 0.f, 0.f, 1.f });
        const float3 position{ 0.02f, 0.01f, 0.05f }; // 5 cm above the target

        const float2 before = toPixels(projection, pose, position, width, height);
        const auto moved = movedPosition(projection, pose, position, width, height, -80.f, 45.f);
        CHECK(moved.has_value());
        CHECK(near(moved->z, position.z)); // slid in the plane parallel to the target
        const float2 after = toPixels(projection, pose, *moved, width, height);
        CHECK(std::fabs(after.x - (before.x - 80.f)) < 0.05f);
        CHECK(std::fabs(after.y - (before.y + 45.f)) < 0.05f);
    }
    {   // Cannot be followed: behind the camera, no view size, a plane seen edge-on.
        const float3 origin{ 0.f, 0.f, 0.f };
        CHECK(!movedPosition(projection, mat4f::translation(float3{ 0.f, 0.f, 0.5f }), origin, width, height, 10.f, 0.f).has_value());
        const mat4f pose = mat4f::translation(float3{ 0.f, 0.f, -0.5f });
        CHECK(!movedPosition(projection, pose, origin, 0.f, height, 10.f, 0.f).has_value());
        CHECK(!movedPosition(projection, pose, origin, width, 0.f, 10.f, 0.f).has_value());

        const mat4f edgeOn = pose * mat4f::rotation(QUARTER_TURN, float3{ 1.f, 0.f, 0.f });
        CHECK(!movedPosition(projection, edgeOn, origin, width, height, 0.f, 0.f).has_value());
    }
    {   // A grazing plane never throws the model far away in one step.
        const mat4f pose = mat4f::translation(float3{ 0.f, 0.f, -0.5f }) * mat4f::rotation(1.56f, float3{ 1.f, 0.f, 0.f });
        const float3 origin{ 0.f, 0.f, 0.f };
        const auto moved = movedPosition(projection, pose, origin, width, height, 0.f, 200.f);
        CHECK(!moved.has_value() || length(*moved - origin) <= MAX_MOVE_STEP_METERS);
    }
    std::printf("ModelGesture: all checks passed\n");
    return 0;
}
