// Host test, no Android needed. From packages/target_ar_mobile:
//   g++ -std=c++17 -Wall -Wextra -Isrc src/tests/FrameStatsTest.cpp -o /tmp/frame_stats_test && /tmp/frame_stats_test
#include "FrameStats.h"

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

int
main()
{
    {   // Step 1: rendered frames are counted, starting from zero.
        FrameStats stats;
        CHECK(stats.renderedFrames() == 0);
        stats.frameRendered();
        stats.frameRendered();
        CHECK(stats.renderedFrames() == 2);
    }
    {   // Step 2: a camera frame counts once, however many times we see its index.
        FrameStats stats;
        CHECK(stats.cameraFrames() == 0);
        stats.cameraFrame(0);
        stats.cameraFrame(0);
        stats.cameraFrame(1);
        stats.cameraFrame(1);
        stats.cameraFrame(4);
        CHECK(stats.cameraFrames() == 3);
    }
    {   // Step 3: nothing until 1 s after the first call, then both rates per second.
        FrameStats stats;
        CHECK(!stats.report(10.0)); // the first call only starts the clock
        stats.frameRendered();
        stats.frameRendered();
        stats.frameRendered();
        stats.frameRendered();
        stats.cameraFrame(0);
        stats.cameraFrame(1);
        CHECK(!stats.report(10.5));
        const auto report = stats.report(12.0);
        CHECK(report.has_value());
        CHECK(report->renderedPerSecond == 2.0); // 4 frames in 2 s
        CHECK(report->cameraPerSecond == 1.0);   // 2 frames in 2 s
    }
    {   // Step 4: a report starts a new window; a camera frame already counted stays counted.
        FrameStats stats;
        stats.report(0.0);
        stats.frameRendered();
        stats.cameraFrame(7);
        CHECK(stats.report(1.0).has_value());
        CHECK(stats.renderedFrames() == 0 && stats.cameraFrames() == 0);
        stats.cameraFrame(7);
        CHECK(stats.cameraFrames() == 0);
        CHECK(!stats.report(1.5));
    }
    std::printf("FrameStats: all checks passed\n");
    return 0;
}
