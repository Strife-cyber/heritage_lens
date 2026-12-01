// Host test, no Android needed. From the repository root:
//   g++ -std=c++17 -Wall -Wextra -Iapp/src/main/cpp -I<filament>/include app/src/test/cpp/RayPickingTest.cpp -o ray_test
//   ./ray_test
#include "RayPicking.h"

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

int
main()
{
    const mat4f projection = perspective(1.0f, 0.5f, 0.01f, 100.f);

    {   // The screen center looks straight down -Z; the right edge leans to +X, the top to +Y.
        const Ray center = rayFromScreen(projection, 0.f, 0.f);
        CHECK(near(center.direction.x, 0.f) && near(center.direction.y, 0.f) && near(center.direction.z, -1.f));
        CHECK(rayFromScreen(projection, 1.f, 0.f).direction.x > 0.f);
        CHECK(rayFromScreen(projection, 0.f, 1.f).direction.y > 0.f);
        CHECK(near(length(center.direction), 1.f));
    }
    {   // A 20 cm cube one meter ahead: the center ray hits its front face at z = -0.9.
        const mat4f cubeAtOneMeter = mat4f::translation(float3{ 0.f, 0.f, -1.f });
        float distance = 0.f;
        const Ray center = rayFromScreen(projection, 0.f, 0.f);
        CHECK(intersectBox(cubeAtOneMeter, float3{ 0.f }, float3{ 0.1f }, center, distance));
        CHECK(near(distance, 0.9f - 0.01f)); // the ray starts on the near plane, 1 cm in front of the origin
    }
    {   // A ray that passes beside the cube misses; a box behind the camera is not a hit.
        float distance = 0.f;
        const mat4f cubeAtOneMeter = mat4f::translation(float3{ 0.f, 0.f, -1.f });
        CHECK(!intersectBox(cubeAtOneMeter, float3{ 0.f }, float3{ 0.1f }, rayFromScreen(projection, 0.9f, 0.9f), distance));
        const mat4f behind = mat4f::translation(float3{ 0.f, 0.f, 1.f });
        CHECK(!intersectBox(behind, float3{ 0.f }, float3{ 0.1f }, rayFromScreen(projection, 0.f, 0.f), distance));
    }
    {   // The box's own center is not at its origin, and its matrix scales and turns it.
        float distance = 0.f;
        // Local box: center (1,0,0), half size 0.5. Matrix: scale 0.1, then 90 degrees about Y, then 1 m ahead.
        // That puts the box center at (0, 0, -1 + -0.1) = 10 cm in front of the 1 m mark (a turn of +90 degrees about Y sends +X to -Z).
        const mat4f matrix = mat4f::translation(float3{ 0.f, 0.f, -1.f }) * mat4f::rotation(1.57079632679f, float3{ 0.f, 1.f, 0.f }) *
                             mat4f::scaling(0.1f);
        CHECK(intersectBox(matrix, float3{ 1.f, 0.f, 0.f }, float3{ 0.5f, 0.5f, 0.5f }, rayFromScreen(projection, 0.f, 0.f), distance));
        // Its box spans z from -1.15 to -1.05 (0.1 deep, 0.05 half), so the front face is 1.05 - 0.01 from the near plane.
        CHECK(near(distance, 1.05f - 0.01f));
    }
    std::printf("RayPicking: all checks passed\n");
    return 0;
}
