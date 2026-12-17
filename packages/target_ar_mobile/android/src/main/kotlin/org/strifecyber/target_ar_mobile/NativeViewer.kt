package org.strifecyber.target_ar_mobile

import android.view.Surface
import androidx.annotation.Keep

/**
 * One native 3D viewer (ModelViewer.h). Call from the main thread; [destroy] is the last call.
 * [loaded] is told the result of [load] from a native thread.
 */
@Keep
internal class NativeViewer(private val loaded: (requestId: Long, error: String?) -> Unit) {
    private var handle: Long

    init {
        System.loadLibrary("target_ar_mobile")
        handle = create()
    }

    fun setSurface(surface: Surface, width: Int, height: Int) = setSurface(handle, surface, width, height)

    fun releaseSurface() = releaseSurface(handle)

    fun load(requestId: Long, path: String) = load(handle, requestId, path)

    fun orbit(yaw: Float, pitch: Float, zoom: Float) = orbit(handle, yaw, pitch, zoom)

    fun resetView() = resetView(handle)

    fun destroy() {
        destroy(handle)
        handle = 0
    }

    @Suppress("unused") // called from native code
    private fun onLoaded(requestId: Long, error: String?) = loaded(requestId, error)

    private external fun create(): Long
    private external fun destroy(handle: Long)
    private external fun setSurface(handle: Long, surface: Surface, width: Int, height: Int)
    private external fun releaseSurface(handle: Long)
    private external fun load(handle: Long, requestId: Long, path: String)
    private external fun orbit(handle: Long, yaw: Float, pitch: Float, zoom: Float)
    private external fun resetView(handle: Long)
}
