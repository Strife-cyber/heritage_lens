#ifndef TARGET_AR_ORBITCAMERA_H
#define TARGET_AR_ORBITCAMERA_H

#include <algorithm>
#include <array>
#include <cmath>

/// Camera of the 3D viewer: it circles the middle of the model (the origin), looking at it.
/// Plain maths, so it is tested on the host.
class OrbitCamera
{
public:
    /// Stands back far enough for a sphere of this radius to fit the view. fovY is in radians,
    /// aspect is width / height. Also resets the view.
    void frame(float radius, float fovY, float aspect)
    {
        const float halfY = fovY / 2.f;
        const float halfX = std::atan(std::tan(halfY) * aspect);
        mFitDistance = radius / std::sin(std::min(halfX, halfY));
        reset();
    }

    /// Turns around the model, in radians. Stops short of the poles so the picture never flips.
    void orbit(float yaw, float pitch)
    {
        mYaw += yaw;
        mPitch = std::clamp(mPitch + pitch, -MAX_PITCH, MAX_PITCH);
    }

    /// A factor above 1 comes closer.
    void zoom(float factor)
    {
        if (factor > 0.f)
        {
            mZoom = std::clamp(mZoom * factor, MIN_ZOOM, MAX_ZOOM);
        }
    }

    void reset()
    {
        mYaw = 0.f;
        mPitch = 0.f;
        mZoom = 1.f;
    }

    float distance() const { return mFitDistance / mZoom; }

    /// Where the camera is. It starts on +Z.
    std::array<float, 3> eye() const
    {
        const float d = distance();
        return { d * std::cos(mPitch) * std::sin(mYaw), d * std::sin(mPitch), d * std::cos(mPitch) * std::cos(mYaw) };
    }

private:
    static constexpr float MAX_PITCH = 1.5f;
    static constexpr float MIN_ZOOM = 0.5f;
    static constexpr float MAX_ZOOM = 4.f;

    float mFitDistance = 1.f;
    float mYaw = 0.f;
    float mPitch = 0.f;
    float mZoom = 1.f;
};

#endif // TARGET_AR_ORBITCAMERA_H
