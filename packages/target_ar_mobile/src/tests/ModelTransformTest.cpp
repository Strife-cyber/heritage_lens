// Host test, no Android needed. From the repository root:
//   g++ -std=c++17 -Wall -Wextra -Iapp/src/main/cpp -I<filament>/include app/src/test/cpp/ModelTransformTest.cpp -o transform_test
//   ./transform_test
#include "ModelTransform.h"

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
near(const float3& a, const float3& b)
{
    return std::fabs(a.x - b.x) < 1e-5f && std::fabs(a.y - b.y) < 1e-5f && std::fabs(a.z - b.z) < 1e-5f;
}

static float3
apply(const mat4f& matrix, const float3& point)
{
    return (matrix * float4{ point, 1.f }).xyz;
}

int
main()
{
    const mat4f identity;
    const float quarterTurn = QUARTER_TURN;

    {   // The three glTF axes (a 10 cm marker) on a target seen head-on.
        const mat4f model = modelMatrix(identity, ModelOffset{});
        CHECK(near(apply(model, { 0.f, 0.f, 0.f }), { 0.f, 0.f, 0.f }));
        CHECK(near(apply(model, { 0.1f, 0.f, 0.f }), { 0.1f, 0.f, 0.f }));  // red: along the target's X
        CHECK(near(apply(model, { 0.f, 0.1f, 0.f }), { 0.f, 0.f, 0.1f }));  // green: up out of the image
        CHECK(near(apply(model, { 0.f, 0.f, 0.1f }), { 0.f, -0.1f, 0.f })); // blue: glTF's +Z faces down the image
    }
    {   // Units stay meters: a 10 cm bar is still 10 cm after the turn.
        const mat4f model = modelMatrix(identity, ModelOffset{});
        CHECK(std::fabs(length(apply(model, { 0.f, 0.1f, 0.f })) - 0.1f) < 1e-6f);
    }
    {   // Column-major data from Vuforia: the translation is the last four floats.
        const float vuforia[16] = { 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 1.f, 2.f, 3.f, 1 };
        const mat4f pose = matrixFromColumnMajor(vuforia);
        CHECK(near(apply(pose, { 0.f, 0.f, 0.f }), { 1.f, 2.f, 3.f }));
        CHECK(near(apply(modelMatrix(pose, ModelOffset{}), { 0.f, 0.1f, 0.f }), { 1.f, 2.f, 3.1f }));
    }
    {   // Offset: scaled, then turned 90 degrees about the target's Z, then moved.
        ModelOffset offset;
        offset.position = { 0.05f, 0.f, 0.f };
        offset.rotation = quatf::fromAxisAngle(float3{ 0.f, 0.f, 1.f }, quarterTurn);
        offset.scale = { 2.f, 2.f, 2.f };
        const mat4f model = modelMatrix(identity, offset);
        CHECK(near(apply(model, { 0.f, 0.1f, 0.f }), { 0.05f, 0.f, 0.2f }));  // up stays up
        CHECK(near(apply(model, { 0.1f, 0.f, 0.f }), { 0.05f, 0.2f, 0.f })); // X turned onto Y
    }
    {   // The offset is in the target's frame, so it follows the target's pose.
        const mat4f pose = mat4f::rotation(quarterTurn, float3{ 0.f, 0.f, 1.f }); // target turned 90 degrees
        ModelOffset offset;
        offset.position = { 0.1f, 0.f, 0.f };
        CHECK(near(apply(modelMatrix(pose, offset), { 0.f, 0.f, 0.f }), { 0.f, 0.1f, 0.f }));
    }
    std::printf("ModelTransform: all checks passed\n");
    return 0;
}
