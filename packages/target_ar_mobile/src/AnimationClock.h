#ifndef TARGET_AR_ANIMATIONCLOCK_H
#define TARGET_AR_ANIMATIONCLOCK_H

#include <cmath>
#include <utility>

/// Playback state of one glTF animation: where it is in time, and whether it is playing or looping.
/// Knows nothing about Filament, so it can be tested on the host (app/src/test/cpp).
class AnimationClock
{
public:
    /// Starts from the beginning. A zero or negative duration does not play.
    void play(float durationSeconds, bool loop)
    {
        mDuration = durationSeconds;
        mLoop = loop;
        mTime = 0.f;
        mPlaying = durationSeconds > 0.f;
        mChanged = true;
    }

    /// Stops and goes back to the first frame.
    void stop()
    {
        mPlaying = false;
        mTime = 0.f;
        mChanged = true;
    }

    /// Moves time forward. A looping animation wraps; a one-shot one stops on its last frame.
    void advance(float deltaSeconds)
    {
        if (!mPlaying)
        {
            return;
        }
        mTime += deltaSeconds;
        if (mTime >= mDuration)
        {
            if (mLoop)
            {
                mTime = std::fmod(mTime, mDuration);
            }
            else
            {
                mTime = mDuration;
                mPlaying = false;
            }
        }
        mChanged = true;
    }

    bool isPlaying() const { return mPlaying; }
    float time() const { return mTime; }

    /// True once after every change of time. The pose must be applied then, which includes the last
    /// frame of a one-shot animation and the reset caused by stop().
    bool takeChanged() { return std::exchange(mChanged, false); }

private:
    float mDuration = 0.f;
    float mTime = 0.f;
    bool mLoop = false;
    bool mPlaying = false;
    bool mChanged = false;
};

#endif // TARGET_AR_ANIMATIONCLOCK_H
