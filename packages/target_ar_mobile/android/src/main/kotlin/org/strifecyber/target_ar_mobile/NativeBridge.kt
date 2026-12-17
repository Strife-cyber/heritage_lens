package org.strifecyber.target_ar_mobile

import android.app.Activity
import android.content.res.AssetManager
import android.view.Surface
import androidx.annotation.Keep
import java.util.concurrent.ConcurrentHashMap
import java.util.concurrent.atomic.AtomicLong

/**
 * The Kotlin side of the C++ engine (Vuforia tracking and Filament rendering, see `src/`).
 *
 * There is one native engine per process, so there is one NativeBridge. Loading it loads the
 * native library, which is why nothing that runs in a plain JVM unit test may create one.
 *
 * JNI NAMING TRAP: the `external` functions below are bound by name to functions in
 * `src/NativeBridge.cpp`, and every underscore of this package is written "_1" there
 * (`Java_org_strifecyber_target_1ar_1mobile_NativeBridge_...`). A mismatch compiles and fails at runtime
 * with UnsatisfiedLinkError. Change both files together, parameter lists included.
 *
 * Callbacks come from native threads (the render thread, Vuforia's threads), never from the main thread.
 * `@Keep`: C++ finds the callbacks by name, which release builds would otherwise strip or rename.
 */
@Keep
class NativeBridge(private val listener: Listener) {
    /** What native code reports. Every function may be called from any thread. */
    interface Listener {
        fun onEngineReady()

        fun onEngineFailed(code: String, message: String)

        fun onTrackingChanged(targetName: String, tracked: Boolean)

        /** [modelView] is the target's pose in camera space: 16 floats, column-major. */
        fun onPose(targetName: String, modelView: FloatArray)

        fun onModelTapped(modelName: String, nodeName: String)

        /** A failure that is not the answer to a request. [code] is one of the `ArErrorCode` strings. */
        fun onNativeError(code: String, message: String)
    }

    private val nextRequestId = AtomicLong(1)
    private val pending = ConcurrentHashMap<Long, (code: String?, message: String) -> Unit>()

    /**
     * Starts a request: [start] is given its id and must hand it to a native function, which later
     * completes it. [done] gets a null code on success. It runs on a native thread.
     */
    fun request(start: (requestId: Long) -> Unit, done: (code: String?, message: String) -> Unit) {
        val id = nextRequestId.getAndIncrement()
        pending[id] = done
        start(id)
    }

    /**
     * Completes every request still waiting as a success. Native drops its queued commands when the
     * render thread stops; the plugin keeps the content it wants and applies it again on restart.
     */
    fun completeAllPending() {
        for (id in pending.keys.toList()) {
            pending.remove(id)?.invoke(null, "")
        }
    }

    // region Engine lifecycle

    /** Creates Vuforia and blocks until it is ready or has failed: [Listener.onEngineReady] or [Listener.onEngineFailed]. */
    external fun initEngine(activity: Activity, licenseKey: String)

    external fun startEngine(): Boolean

    external fun stopEngine()

    external fun deinitEngine()

    // endregion

    // region Rendering

    /** Starts the render thread. [assets] holds the library's own assets (the video background material). */
    external fun startRendering(assets: AssetManager)

    /** Stops the render thread, and with it Filament. Models and queued commands are gone afterwards. */
    external fun stopRendering()

    external fun setSurface(surface: Surface, width: Int, height: Int)

    external fun clearSurface()

    /** Like [clearSurface], but returns only once the render thread has let go of the window. */
    external fun releaseSurface()

    /** [orientation] is Configuration.ORIENTATION_*, [rotation] is Surface.ROTATION_*. */
    external fun configureRendering(width: Int, height: Int, orientation: Int, rotation: Int)

    // endregion

    // region Content. The request is completed through [request]'s callback.

    external fun useDatabaseTarget(requestId: Long, databasePath: String, targetName: String)

    external fun useInstantTarget(requestId: Long, imagePath: String, targetName: String, widthMeters: Float)

    /** Stops tracking any target. */
    external fun clearTarget(requestId: Long)

    /** Shows (or replaces) the model of a target. [animationIndex] below zero means no animation. */
    external fun setModel(
        requestId: Long,
        name: String,
        path: String,
        px: Float, py: Float, pz: Float,
        qx: Float, qy: Float, qz: Float, qw: Float,
        scale: Float,
        animationIndex: Int,
        loop: Boolean,
    )

    /**
     * Moves, turns and scales a model that is shown, without reloading it (its animation keeps playing). The
     * offset becomes the one [resetModel] returns to. Fails with `engine` if there is no such model.
     */
    external fun setModelTransform(
        requestId: Long,
        name: String,
        px: Float, py: Float, pz: Float,
        qx: Float, qy: Float, qz: Float, qw: Float,
        scale: Float,
    )

    external fun removeModel(requestId: Long, name: String)

    /**
     * One touch step on a model: scale by [scaleBy], turn by [rotateBy] radians about the target's up axis, and
     * follow a finger that moved by ([moveXPixels], [moveYPixels]) view pixels. Not a request: it is sent many
     * times a second, and a step for a model that is not there is dropped.
     */
    external fun adjustModel(name: String, scaleBy: Float, rotateBy: Float, moveXPixels: Float, moveYPixels: Float)

    /** Puts a model back at the offset it was last given by [setModel] or [setModelTransform]. */
    external fun resetModel(name: String)

    // endregion

    /** Asks which model is at a view point (pixels, origin top left); a hit calls [Listener.onModelTapped]. */
    external fun pick(x: Int, y: Int)

    /** 0 = off, 1 = throttled, 2 = every frame. */
    external fun setPoseMode(mode: Int)

    /** Both return whether the device accepted the change. */
    external fun setTorch(enabled: Boolean): Boolean

    /** [mode] is the ordinal of [PlatformFocusMode], in its declared order. */
    external fun setFocusMode(mode: Int): Boolean

    // region Called from native code (by name, see NativeBridge.cpp)

    @Suppress("unused")
    private fun onEngineReady() = listener.onEngineReady()

    @Suppress("unused")
    private fun onEngineFailed(code: String, message: String) = listener.onEngineFailed(code, message)

    @Suppress("unused")
    private fun onRequestResult(requestId: Long, code: String?, message: String?) {
        pending.remove(requestId)?.invoke(code, message ?: "")
    }

    @Suppress("unused")
    private fun onTrackingChanged(targetName: String, tracked: Boolean) = listener.onTrackingChanged(targetName, tracked)

    @Suppress("unused")
    private fun onPose(targetName: String, modelView: FloatArray) = listener.onPose(targetName, modelView)

    @Suppress("unused")
    private fun onModelTapped(modelName: String, nodeName: String) = listener.onModelTapped(modelName, nodeName)

    @Suppress("unused")
    private fun onNativeError(code: String, message: String) = listener.onNativeError(code, message)

    // endregion

    companion object {
        init {
            System.loadLibrary("target_ar_mobile")
        }
    }
}
