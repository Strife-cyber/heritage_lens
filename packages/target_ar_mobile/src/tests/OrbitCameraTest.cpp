// Host test, no Android needed. From packages/target_ar_mobile:
//   g++ -std=c++17 -Wall -Wextra -Isrc src/tests/OrbitCameraTest.cpp -o /tmp/orbit_test && /tmp/orbit_test
#include "OrbitCamera.h"

#include <cmath>
#include <cstdio>
#include <cstdlib>

#define CHECK(condition)                                                                                               \
    do                                                                                                                 \
    {                                                                                                                  \
        if (!(condition))                                                                                              \
        {                                                                                                              \
            std::printf("FAILED %s:%d: %s\n", __FILE__, __LINE__, #condition);                                         \
            std::exit(1);                                                                                              \
        }                                                                                                              \
    } while (false)

static bool near(float a, float b) { return std::fabs(a - b) < 1e-4f; }

static constexpr float PI = 3.14159265f;

int
main()
{
    {   // A model of radius 1 just fits a square view: distance = radius / sin(half fov).
        OrbitCamera camera;
        camera.frame(1.f, PI / 2.f, 1.f);
        CHECK(near(camera.distance(), std::sqrt(2.f)));
        const auto eye = camera.eye();
        CHECK(near(eye[0], 0.f) && near(eye[1], 0.f) && near(eye[2], std::sqrt(2.f)));
    }
    {   // A tall, narrow view is limited by its width, so the camera stands further back.
        OrbitCamera wide;
        OrbitCamera narrow;
        wide.frame(1.f, PI / 4.f, 1.f);
        narrow.frame(1.f, PI / 4.f, 0.5f);
        CHECK(narrow.distance() > wide.distance());
    }
    {   // Dragging turns around the model and keeps the distance.
        OrbitCamera camera;
        camera.frame(1.f, PI / 2.f, 1.f);
        camera.orbit(-PI / 2.f, 0.f);
        const auto eye = camera.eye();
        CHECK(near(eye[0], -camera.distance()) && near(eye[2], 0.f));
    }
    {   // The camera never goes over the top.
        OrbitCamera camera;
        camera.frame(1.f, PI / 2.f, 1.f);
        camera.orbit(0.f, 10.f);
        CHECK(camera.eye()[1] < camera.distance());
        CHECK(camera.eye()[2] > 0.f);
    }
    {   // Zoom is limited both ways, and reset() goes back to the start.
        OrbitCamera camera;
        camera.frame(1.f, PI / 2.f, 1.f);
        const float start = camera.distance();
        camera.zoom(100.f);
        CHECK(near(camera.distance(), start / 4.f));
        camera.zoom(0.0001f);
        CHECK(near(camera.distance(), start * 2.f));
        camera.orbit(1.f, 1.f);
        camera.reset();
        CHECK(near(camera.distance(), start) && near(camera.eye()[0], 0.f) && near(camera.eye()[1], 0.f));
    }
    std::printf("OrbitCamera: all checks passed\n");
    return 0;
}
