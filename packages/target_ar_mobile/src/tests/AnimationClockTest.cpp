// Host test, no Android needed. From the repository root:
//   g++ -std=c++17 -Wall -Wextra -Iapp/src/main/cpp app/src/test/cpp/AnimationClockTest.cpp -o clock_test && ./clock_test
#include "AnimationClock.h"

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

static bool near(float a, float b) { return std::fabs(a - b) < 1e-5f; }

int
main()
{
    {   // Never played: nothing to apply.
        AnimationClock clock;
        CHECK(!clock.isPlaying());
        clock.advance(1.f);
        CHECK(!clock.takeChanged());
    }
    {   // A looping animation wraps around.
        AnimationClock clock;
        clock.play(4.f, true);
        CHECK(clock.takeChanged());
        clock.advance(3.f);
        CHECK(near(clock.time(), 3.f) && clock.isPlaying());
        clock.advance(2.5f);
        CHECK(near(clock.time(), 1.5f) && clock.isPlaying());
        CHECK(clock.takeChanged());
        CHECK(!clock.takeChanged()); // reported once
    }
    {   // A one-shot animation holds its last frame and reports it once.
        AnimationClock clock;
        clock.play(2.f, false);
        clock.takeChanged();
        clock.advance(5.f);
        CHECK(near(clock.time(), 2.f) && !clock.isPlaying());
        CHECK(clock.takeChanged());
        clock.advance(1.f);
        CHECK(near(clock.time(), 2.f) && !clock.takeChanged());
    }
    {   // stop() goes back to the first frame and says so.
        AnimationClock clock;
        clock.play(4.f, true);
        clock.advance(1.f);
        clock.takeChanged();
        clock.stop();
        CHECK(near(clock.time(), 0.f) && !clock.isPlaying() && clock.takeChanged());
        clock.advance(1.f);
        CHECK(near(clock.time(), 0.f));
    }
    {   // play() again restarts; an empty animation does not play.
        AnimationClock clock;
        clock.play(4.f, false);
        clock.advance(3.f);
        clock.play(4.f, true);
        CHECK(near(clock.time(), 0.f) && clock.isPlaying());
        clock.play(0.f, true);
        CHECK(!clock.isPlaying());
    }
    std::printf("AnimationClock: all checks passed\n");
    return 0;
}
