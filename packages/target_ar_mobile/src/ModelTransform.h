#ifndef TARGET_AR_MODELTRANSFORM_H
#define TARGET_AR_MODELTRANSFORM_H

#include <math/mat4.h>
#include <math/quat.h>
#include <math/vec3.h>


/// A quarter turn in radians (M_PI_2 is not defined everywhere).
constexpr float QUARTER_TURN = 1.57079632679f;

/// Where a model sits relative to the target it is anchored to, in the target's own frame:
/// X to the right, Y up the image and Z out of the image, in meters. Header-only and free of
/// Android, so it is tested on the host (app/src/test/cpp/ModelTransformTest.cpp).
struct ModelOffset
{
    filament::math::float3 position{ 0.f, 0.f, 0.f };
    filament::math::quatf rotation{ filament::math::quatf::fromAxisAngle(filament::math::float3{ 0.f, 0.f, 1.f }, 0.f) };
    filament::math::float3 scale{ 1.f, 1.f, 1.f };
};

/// Vuforia's matrices are 16 floats, column-major, which is also Filament's layout: a copy is the
/// whole conversion.
inline filament::math::mat4f
matrixFromColumnMajor(const float* columnMajor)
{
    using filament::math::float4;
    return filament::math::mat4f(float4{ columnMajor[0], columnMajor[1], columnMajor[2], columnMajor[3] },
                                 float4{ columnMajor[4], columnMajor[5], columnMajor[6], columnMajor[7] },
                                 float4{ columnMajor[8], columnMajor[9], columnMajor[10], columnMajor[11] },
                                 float4{ columnMajor[12], columnMajor[13], columnMajor[14], columnMajor[15] });
}

/// The model-to-camera matrix for a model: the target's pose, then the offset in the target's frame,
/// then the turn from glTF's Y-up to the target's Z-up (the target's normal points out of the image).
inline filament::math::mat4f
modelMatrix(const filament::math::mat4f& targetPose, const ModelOffset& offset)
{
    using namespace filament::math;
    const mat4f yUpToZUp = mat4f::rotation(QUARTER_TURN, float3{ 1.f, 0.f, 0.f });
    return targetPose * mat4f::translation(offset.position) * mat4f(offset.rotation) * mat4f::scaling(offset.scale) * yUpToZUp;
}

#endif // TARGET_AR_MODELTRANSFORM_H
