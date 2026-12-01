#ifndef TARGET_AR_VIDEOBACKGROUNDQUAD_H
#define TARGET_AR_VIDEOBACKGROUNDQUAD_H

#include <array>
#include <cstdint>

/// One vertex of the video background quad. The material (video_background.mat) uses
/// vertexDomain: device, so the position is in clip space, where the screen spans -1..1.
struct VideoQuadVertex
{
    float position[3];
    float uv[2];
};

/// The camera image as it should appear on screen: four corners and two triangles.
struct VideoBackgroundQuad
{
    std::array<VideoQuadVertex, 4> vertices;
    std::array<uint16_t, 6> indices;
};

#endif // TARGET_AR_VIDEOBACKGROUNDQUAD_H
