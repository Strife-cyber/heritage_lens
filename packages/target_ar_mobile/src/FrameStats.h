#ifndef TARGET_AR_FRAMESTATS_H
#define TARGET_AR_FRAMESTATS_H

#include <cstdint>
#include <optional>

struct FrameReport
{
    double renderedPerSecond;
    double cameraPerSecond;
};

/// Counts rendered frames against new camera frames, to show how much the render loop redoes.
/// Time is passed in, so it can be tested on the host.
class FrameStats
{
public:
    void frameRendered() { ++mRenderedFrames; }

    /// Counts a camera frame once, however many times its index is seen in a row.
    void cameraFrame(int64_t index)
    {
        if (index != mLastCameraIndex)
        {
            ++mCameraFrames;
            mLastCameraIndex = index;
        }
    }

    /// Both rates since the last report, once at least 1 s has passed; then counting starts again.
    /// The first call only starts the clock.
    std::optional<FrameReport> report(double nowSeconds)
    {
        if (!mWindowStart)
        {
            mWindowStart = nowSeconds;
            return std::nullopt;
        }
        const double elapsed = nowSeconds - *mWindowStart;
        if (elapsed < 1.0)
        {
            return std::nullopt;
        }
        const FrameReport result{mRenderedFrames / elapsed, mCameraFrames / elapsed};
        mWindowStart = nowSeconds;
        mRenderedFrames = 0;
        mCameraFrames = 0;
        return result;
    }

    int renderedFrames() const { return mRenderedFrames; }
    int cameraFrames() const { return mCameraFrames; }

private:
    int mRenderedFrames = 0;
    int mCameraFrames = 0;
    int64_t mLastCameraIndex = -1;
    std::optional<double> mWindowStart;
};

#endif // TARGET_AR_FRAMESTATS_H
