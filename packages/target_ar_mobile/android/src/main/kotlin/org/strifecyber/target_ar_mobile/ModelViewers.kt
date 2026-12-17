package org.strifecyber.target_ar_mobile

import android.os.Handler
import android.os.Looper
import io.flutter.view.TextureRegistry

/** The 3D viewers on screen, each drawing into its own Flutter texture. Main thread only. */
internal class ModelViewers {
    private class Viewer(val native: NativeViewer, val producer: TextureRegistry.SurfaceProducer) {
        var width = 0
        var height = 0
        val loads = mutableMapOf<Long, (Result<Unit>) -> Unit>()

        fun attach() {
            native.setSurface(producer.surface, width, height)
        }
    }

    private val viewers = mutableMapOf<Long, Viewer>()
    private val mainHandler by lazy { Handler(Looper.getMainLooper()) }
    private var nextId = 1L
    private var nextRequest = 1L

    fun create(registry: TextureRegistry, width: Int, height: Int): PlatformViewHandle {
        val id = nextId++
        val producer = registry.createSurfaceProducer()
        val native = NativeViewer { requestId, error -> mainHandler.post { finishLoad(id, requestId, error) } }
        val viewer = Viewer(native, producer)
        viewers[id] = viewer
        producer.setCallback(
            object : TextureRegistry.SurfaceProducer.Callback {
                override fun onSurfaceAvailable() = viewer.attach()

                override fun onSurfaceCleanup() = viewer.native.releaseSurface()
            },
        )
        resize(id, width, height)
        return PlatformViewHandle(id, producer.id())
    }

    fun resize(id: Long, width: Int, height: Int) {
        val viewer = viewers[id] ?: return
        viewer.width = width
        viewer.height = height
        viewer.producer.setSize(width, height)
        viewer.attach()
    }

    fun load(id: Long, path: String, callback: (Result<Unit>) -> Unit) {
        val viewer = viewers[id] ?: return callback(Result.success(Unit)) // already gone
        val request = nextRequest++
        viewer.loads[request] = callback
        viewer.native.load(request, path)
    }

    fun orbit(id: Long, yaw: Double, pitch: Double, zoom: Double) {
        viewers[id]?.native?.orbit(yaw.toFloat(), pitch.toFloat(), zoom.toFloat())
    }

    fun reset(id: Long) {
        viewers[id]?.native?.resetView()
    }

    fun dispose(id: Long) {
        val viewer = viewers.remove(id) ?: return
        viewer.producer.setCallback(null)
        viewer.native.destroy()
        viewer.producer.release()
        viewer.loads.values.forEach { it(Result.success(Unit)) }
        viewer.loads.clear()
    }

    fun disposeAll() = viewers.keys.toList().forEach(::dispose)

    private fun finishLoad(id: Long, requestId: Long, error: String?) {
        val callback = viewers[id]?.loads?.remove(requestId) ?: return
        callback(if (error == null) Result.success(Unit) else Result.failure(FlutterError("assetLoad", error)))
    }
}
