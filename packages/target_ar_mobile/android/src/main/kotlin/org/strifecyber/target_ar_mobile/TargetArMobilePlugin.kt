package org.strifecyber.target_ar_mobile

import android.Manifest
import android.app.Activity
import android.app.Application
import android.content.pm.PackageManager
import android.os.Build
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.util.Log
import android.view.Surface
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.embedding.engine.plugins.activity.ActivityAware
import io.flutter.embedding.engine.plugins.activity.ActivityPluginBinding
import io.flutter.view.TextureRegistry
import java.util.concurrent.Executors
import java.util.concurrent.TimeUnit

/**
 * Android side of target_ar: receives the commands Dart sends through [ArHostApi] and runs them on the
 * native engine ([NativeBridge]).
 *
 * What it owns:
 *  - the Flutter [TextureRegistry.SurfaceProducer] the AR picture is drawn into (Filament renders straight into
 *    the producer's Surface, the same way a SurfaceView's is used in the harness project);
 *  - the content Dart asked for (targets, models, torch, focus), applied again to a new render thread;
 *  - the Activity lifecycle: on pause the camera and the window are released and the render thread stays, with its
 *    models; on resume they come back. Everything is torn down when the view goes.
 *
 * Threads: Dart calls arrive on the main thread and every piece of state below is touched there only. Slow
 * native work (starting Vuforia, the render thread) runs on [worker], which also keeps those steps in order.
 * Native callbacks come from native threads and are moved to the main thread before they touch anything.
 *
 * There is one view at a time: Vuforia is one camera and one tracker (multiple views are not supported).
 */
class TargetArMobilePlugin :
    FlutterPlugin,
    ActivityAware,
    ArHostApi,
    NativeBridge.Listener {
    /** Where native code reports events to Dart. Created once the Flutter engine is attached. */
    var eventSender: ArEventSender? = null
        private set

    private var textureRegistry: TextureRegistry? = null
    private val modelViewers = ModelViewers()
    private var activityBinding: ActivityPluginBinding? = null
    private var lifecycleCallbacks: Application.ActivityLifecycleCallbacks? = null

    // Loading NativeBridge loads the native library, which a plain JVM unit test cannot do: so it is created late.
    private val nativeBridge: NativeBridge by lazy { NativeBridge(this) }
    private val worker = Executors.newSingleThreadExecutor { runnable -> Thread(runnable, "TargetArWorker") }
    private val mainHandler by lazy { Handler(Looper.getMainLooper()) }

    private var engineState = EngineState.NOT_INITIALIZED
    private val initializeCallbacks = mutableListOf<(Result<Unit>) -> Unit>()
    private var view: ViewState? = null
    private var nextViewId = 1L

    private enum class EngineState { NOT_INITIALIZED, INITIALIZING, READY }

    /** Everything about the one view. Main thread only. */
    private class ViewState(
        val id: Long,
        val producer: TextureRegistry.SurfaceProducer,
        var geometry: PlatformViewGeometry,
    ) {
        /** True while the camera is on and the engine takes commands. */
        var running = false

        /** True while the render thread is alive, which it stays through a pause. */
        var rendering = false

        // What Dart wants.
        var targets: List<PlatformTargetSpec> = emptyList()
        var content: Map<String, PlatformModelSpec> = emptyMap()
        var torch = false
        var focusMode: PlatformFocusMode? = null
        var poseUpdates = PlatformPoseUpdates.OFF

        // What the engine has. The target lives as long as Vuforia, the models as long as the render thread.
        var appliedTarget: PlatformTargetSpec? = null
        var appliedContent: Map<String, PlatformModelSpec> = emptyMap()
    }

    // region FlutterPlugin

    override fun onAttachedToEngine(flutterPluginBinding: FlutterPlugin.FlutterPluginBinding) {
        textureRegistry = flutterPluginBinding.textureRegistry
        val sender = ArEventSender { runOnMain(it) }
        eventSender = sender
        EventsStreamHandler.register(flutterPluginBinding.binaryMessenger, sender)
        ArHostApi.setUp(flutterPluginBinding.binaryMessenger, this)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        ArHostApi.setUp(binding.binaryMessenger, null)
        view?.let { releaseView(it) }
        modelViewers.disposeAll()
        if (engineState != EngineState.NOT_INITIALIZED) {
            runOnWorkerAndWait { nativeBridge.deinitEngine() }
            engineState = EngineState.NOT_INITIALIZED
        }
        eventSender?.onCancel(null)
        eventSender = null
        textureRegistry = null
    }

    // endregion

    // region ActivityAware

    override fun onAttachedToActivity(binding: ActivityPluginBinding) {
        activityBinding = binding
        val activity = binding.activity

        // ActivityAware does not tell about onPause/onResume, so the Activity lifecycle is observed directly:
        // the camera must be released while the app is in the background.
        val callbacks = object : Application.ActivityLifecycleCallbacks {
            override fun onActivityResumed(resumed: Activity) {
                if (resumed === activity) onResumed()
            }

            override fun onActivityPaused(paused: Activity) {
                if (paused === activity) onPaused()
            }

            override fun onActivityCreated(activity: Activity, savedInstanceState: Bundle?) = Unit

            override fun onActivityStarted(activity: Activity) = Unit

            override fun onActivityStopped(activity: Activity) = Unit

            override fun onActivitySaveInstanceState(activity: Activity, outState: Bundle) = Unit

            override fun onActivityDestroyed(activity: Activity) = Unit
        }
        activity.application.registerActivityLifecycleCallbacks(callbacks)
        lifecycleCallbacks = callbacks
    }

    override fun onDetachedFromActivity() {
        view?.let { stopRunning(it) }
        lifecycleCallbacks?.let { activityBinding?.activity?.application?.unregisterActivityLifecycleCallbacks(it) }
        lifecycleCallbacks = null
        activityBinding = null
    }

    override fun onDetachedFromActivityForConfigChanges() = onDetachedFromActivity()

    override fun onReattachedToActivityForConfigChanges(binding: ActivityPluginBinding) = onAttachedToActivity(binding)

    // endregion

    // region ArHostApi

    override fun initialize(licenseKey: String, callback: (Result<Unit>) -> Unit) {
        when (engineState) {
            EngineState.READY -> return callback(Result.success(Unit))
            EngineState.INITIALIZING -> {
                initializeCallbacks.add(callback)
                return
            }
            EngineState.NOT_INITIALIZED -> Unit
        }
        val binding = activityBinding
            ?: return callback(Result.failure(FlutterError(ErrorCode.ENGINE, "The plugin is not attached to an Activity.")))

        engineState = EngineState.INITIALIZING
        initializeCallbacks.add(callback)
        ensureCameraPermission(binding) { granted ->
            if (!granted) {
                finishInitialize(Result.failure(FlutterError(ErrorCode.CAMERA_PERMISSION, "The camera permission was denied.")))
            } else {
                worker.execute {
                    // Blocks until Vuforia is created. The answer arrives through onEngineReady / onEngineFailed.
                    nativeBridge.initEngine(binding.activity, licenseKey)
                }
            }
        }
    }

    override fun createView(config: PlatformViewConfig, callback: (Result<PlatformViewHandle>) -> Unit) {
        val registry = textureRegistry
        when {
            engineState != EngineState.READY ->
                return callback(Result.failure(FlutterError(ErrorCode.ENGINE, "Call initialize() before creating a view.")))
            view != null ->
                return callback(Result.failure(FlutterError(ErrorCode.ENGINE, "There is a view already; only one is supported.")))
            registry == null || activityBinding == null ->
                return callback(Result.failure(FlutterError(ErrorCode.ENGINE, "The plugin is not attached.")))
        }

        val producer = registry.createSurfaceProducer()
        // The ImageReader-backed producer makes its Surface on the first request, so the size comes first.
        producer.setSize(config.geometry.widthPixels.toInt(), config.geometry.heightPixels.toInt())
        val state = ViewState(nextViewId++, producer, config.geometry)
        producer.setCallback(
            object : TextureRegistry.SurfaceProducer.Callback {
                override fun onSurfaceAvailable() = onSurfaceChanged(state)

                override fun onSurfaceCleanup() {
                    worker.execute { nativeBridge.clearSurface() }
                }
            },
        )
        view = state

        startRunning(state) { result ->
            result.fold(
                onSuccess = { callback(Result.success(PlatformViewHandle(state.id, producer.id()))) },
                onFailure = {
                    releaseView(state)
                    callback(Result.failure(it))
                },
            )
        }
    }

    override fun resizeView(viewId: Long, geometry: PlatformViewGeometry) {
        val state = requireView(viewId)
        state.geometry = geometry
        state.producer.setSize(geometry.widthPixels.toInt(), geometry.heightPixels.toInt())
        // The producer hands out a new Surface after a size change.
        onSurfaceChanged(state)
    }

    override fun setTargets(viewId: Long, targets: List<PlatformTargetSpec>, callback: (Result<Unit>) -> Unit) {
        val state = requireViewOrFail(viewId, callback) ?: return
        state.targets = targets
        if (!state.running) return callback(Result.success(Unit)) // applied when the view runs again
        applyTargets(state, callback)
    }

    override fun setContent(viewId: Long, targetName: String, model: PlatformModelSpec?, callback: (Result<Unit>) -> Unit) {
        val state = requireViewOrFail(viewId, callback) ?: return
        state.content = if (model == null) state.content - targetName else state.content + (targetName to model)
        if (!state.running) return callback(Result.success(Unit))
        applyContent(state, callback)
    }

    override fun adjustModel(viewId: Long, targetName: String, delta: PlatformModelDelta) {
        val state = requireView(viewId)
        if (!state.running) return // a step while paused is dropped; there is no model to move
        nativeBridge.adjustModel(
            targetName,
            delta.scaleBy.toFloat(),
            delta.rotateByRadians.toFloat(),
            delta.moveXPixels.toFloat(),
            delta.moveYPixels.toFloat(),
        )
    }

    override fun resetModel(viewId: Long, targetName: String) {
        val state = requireView(viewId)
        if (state.running) nativeBridge.resetModel(targetName)
    }

    override fun setTorch(viewId: Long, on: Boolean) {
        val state = requireView(viewId)
        state.torch = on
        if (state.running) {
            worker.execute {
                if (!nativeBridge.setTorch(on)) raiseError(state, ErrorCode.ENGINE, "The torch is not supported on this device.")
            }
        }
    }

    override fun setFocusMode(viewId: Long, mode: PlatformFocusMode) {
        val state = requireView(viewId)
        state.focusMode = mode
        if (state.running) {
            worker.execute {
                if (!nativeBridge.setFocusMode(mode.ordinal)) raiseError(state, ErrorCode.ENGINE, "The focus mode $mode is not supported on this device.")
            }
        }
    }

    override fun hitTest(viewId: Long, x: Double, y: Double) {
        val state = requireView(viewId)
        if (state.running) nativeBridge.pick(x.toInt(), y.toInt())
    }

    override fun setPoseUpdates(viewId: Long, mode: PlatformPoseUpdates) {
        val state = requireView(viewId)
        state.poseUpdates = mode
        if (state.running) nativeBridge.setPoseMode(mode.ordinal)
    }

    override fun disposeView(viewId: Long, callback: (Result<Unit>) -> Unit) {
        val state = view
        if (state == null || state.id != viewId) return callback(Result.success(Unit)) // already gone
        releaseView(state)
        callback(Result.success(Unit))
    }

    override fun createModelViewer(widthPixels: Long, heightPixels: Long): PlatformViewHandle {
        val registry = textureRegistry ?: throw FlutterError(ErrorCode.ENGINE, "The plugin is not attached.")
        return modelViewers.create(registry, widthPixels.toInt(), heightPixels.toInt())
    }

    override fun resizeModelViewer(viewerId: Long, widthPixels: Long, heightPixels: Long) =
        modelViewers.resize(viewerId, widthPixels.toInt(), heightPixels.toInt())

    override fun loadViewerModel(viewerId: Long, path: String, callback: (Result<Unit>) -> Unit) =
        modelViewers.load(viewerId, path, callback)

    override fun orbitModelViewer(viewerId: Long, yaw: Double, pitch: Double, zoom: Double) =
        modelViewers.orbit(viewerId, yaw, pitch, zoom)

    override fun resetModelViewer(viewerId: Long) = modelViewers.reset(viewerId)

    override fun disposeModelViewer(viewerId: Long) = modelViewers.dispose(viewerId)

    // endregion

    // region NativeBridge.Listener: called from native threads

    override fun onEngineReady() = runOnMain {
        engineState = EngineState.READY
        finishInitialize(Result.success(Unit))
    }

    override fun onEngineFailed(code: String, message: String) = runOnMain {
        engineState = EngineState.NOT_INITIALIZED
        finishInitialize(Result.failure(FlutterError(code, message)))
    }

    override fun onTrackingChanged(targetName: String, tracked: Boolean) = runOnMain {
        val state = view ?: return@runOnMain
        val status = if (tracked) PlatformTargetStatus.FOUND else PlatformTargetStatus.LOST
        eventSender?.send(PlatformTargetStatusChanged(state.id, targetName, status))
    }

    override fun onPose(targetName: String, modelView: FloatArray) {
        val pose = poseFromModelView(modelView) // the numbers are computed here, off the main thread
        runOnMain {
            val state = view ?: return@runOnMain
            eventSender?.send(PlatformPoseUpdated(state.id, targetName, pose))
        }
    }

    override fun onModelTapped(modelName: String, nodeName: String) = runOnMain {
        val state = view ?: return@runOnMain
        eventSender?.send(PlatformNodeTapped(state.id, modelName, nodeName))
    }

    override fun onNativeError(code: String, message: String) = runOnMain {
        val state = view ?: return@runOnMain
        raiseError(state, code, message)
    }

    // endregion

    // region Running: the camera, the render thread and the content

    /**
     * Starts the engine and the render thread, points them at the view's Surface, then applies everything Dart
     * asked for so far. [done] is called on the main thread, once.
     */
    private fun startRunning(state: ViewState, done: (Result<Unit>) -> Unit) {
        val binding = activityBinding
            ?: return done(Result.failure(FlutterError(ErrorCode.ENGINE, "The plugin is not attached to an Activity.")))
        val activity = binding.activity
        val surface = state.producer.surface
            ?: return done(Result.failure(FlutterError(ErrorCode.ENGINE, "Flutter gave no Surface to draw into.")))
        val geometry = state.geometry
        val rotation = displayRotation(activity)
        val orientation = activity.resources.configuration.orientation

        val newRenderThread = !state.rendering

        worker.execute {
            if (!nativeBridge.startEngine()) {
                runOnMain { done(Result.failure(FlutterError(ErrorCode.ENGINE, "Vuforia could not start. Is another app using the camera?"))) }
                return@execute
            }
            if (newRenderThread) nativeBridge.startRendering(activity.assets)
            nativeBridge.configureRendering(geometry.widthPixels.toInt(), geometry.heightPixels.toInt(), orientation, rotation)
            nativeBridge.setSurface(surface, geometry.widthPixels.toInt(), geometry.heightPixels.toInt())
            runOnMain {
                state.running = true
                state.rendering = true
                if (newRenderThread) state.appliedContent = emptyMap() // a fresh render thread has no models
                applyEverything(state, done)
            }
        }
    }

    /** Releases the camera and the window, keeping the render thread and its models. Blocks briefly. */
    private fun pauseRunning(state: ViewState) {
        if (!state.running) return
        state.running = false
        runOnWorkerAndWait {
            if (state.torch) nativeBridge.setTorch(false) // Vuforia keeps the flash mode across stop/start
            // First, so that no frame is being rendered when Vuforia stops.
            nativeBridge.releaseSurface()
            nativeBridge.stopEngine()
        }
    }

    /** Stops the render thread and the camera. Blocks (briefly) so that the camera is free when this returns. */
    private fun stopRunning(state: ViewState) {
        if (!state.running && !state.rendering) return
        state.running = false
        state.rendering = false
        // Stopping the render thread first lets Filament tear down on its own thread with no frame in flight.
        runOnWorkerAndWait {
            if (state.torch) nativeBridge.setTorch(false) // Vuforia keeps the flash mode across stop/start
            nativeBridge.stopRendering()
            nativeBridge.stopEngine()
        }
        nativeBridge.completeAllPending()
    }

    private fun releaseView(state: ViewState) {
        stopRunning(state)
        state.producer.setCallback(null)
        state.producer.release()
        if (view === state) view = null
    }

    /** The Surface or the view's size changed: draw into the current one. */
    private fun onSurfaceChanged(state: ViewState) {
        if (!state.running) return
        val surface = state.producer.surface ?: return
        val geometry = state.geometry
        val activity = activityBinding?.activity ?: return
        val rotation = displayRotation(activity)
        val orientation = activity.resources.configuration.orientation
        worker.execute {
            nativeBridge.configureRendering(geometry.widthPixels.toInt(), geometry.heightPixels.toInt(), orientation, rotation)
            nativeBridge.setSurface(surface, geometry.widthPixels.toInt(), geometry.heightPixels.toInt())
        }
    }

    private fun onPaused() {
        view?.let { pauseRunning(it) }
    }

    private fun onResumed() {
        val state = view ?: return
        if (state.running) return
        startRunning(state) { result ->
            result.exceptionOrNull()?.let { error ->
                val code = (error as? FlutterError)?.code ?: ErrorCode.ENGINE
                raiseError(state, code, error.message ?: "The view could not be started again.")
            }
        }
    }

    /** Sends the wanted state to a running engine. [done] reports the first failure, if any. */
    private fun applyEverything(state: ViewState, done: (Result<Unit>) -> Unit) {
        nativeBridge.setPoseMode(state.poseUpdates.ordinal)
        val focusMode = state.focusMode
        val torch = state.torch
        worker.execute {
            if (focusMode != null) nativeBridge.setFocusMode(focusMode.ordinal)
            if (torch) nativeBridge.setTorch(true)
        }
        applyTargets(state) { targetsResult ->
            if (targetsResult.isFailure) {
                done(targetsResult)
            } else {
                applyContent(state, done)
            }
        }
    }

    /** Makes the engine track the first wanted target. Native tracks one at a time. */
    private fun applyTargets(state: ViewState, done: (Result<Unit>) -> Unit) {
        if (state.targets.size > 1) {
            return done(Result.failure(FlutterError(ErrorCode.TARGET_LOAD, "Only one target at a time is supported yet; ${state.targets.size} were given.")))
        }
        val wanted = state.targets.firstOrNull()
        if (wanted == state.appliedTarget) return done(Result.success(Unit))

        nativeBridge.request(
            start = { id ->
                when (wanted) {
                    null -> nativeBridge.clearTarget(id)
                    is PlatformDatabaseTarget -> nativeBridge.useDatabaseTarget(id, wanted.databasePath, wanted.name)
                    is PlatformInstantTarget ->
                        nativeBridge.useInstantTarget(id, wanted.imagePath, wanted.name, wanted.widthMeters.toFloat())
                }
            },
            done = { code, message ->
                runOnMain {
                    if (code == null) {
                        state.appliedTarget = wanted
                        done(Result.success(Unit))
                    } else {
                        done(Result.failure(FlutterError(code, message)))
                    }
                }
            },
        )
    }

    /** Brings the models in the engine in line with the wanted content: sets what changed, removes what went. */
    private fun applyContent(state: ViewState, done: (Result<Unit>) -> Unit) {
        val wanted = state.content
        val applied = state.appliedContent
        val changed = wanted.filter { (name, spec) -> contentChange(applied[name], spec) != ContentChange.NONE }
        val removed = applied.keys - wanted.keys
        var remaining = changed.size + removed.size
        if (remaining == 0) return done(Result.success(Unit))

        var firstFailure: FlutterError? = null
        fun oneDone(failure: FlutterError?) {
            if (failure != null && firstFailure == null) firstFailure = failure
            if (--remaining == 0) done(firstFailure?.let { Result.failure(it) } ?: Result.success(Unit))
        }

        for ((name, spec) in changed) {
            val transformOnly = contentChange(applied[name], spec) == ContentChange.TRANSFORM_ONLY
            nativeBridge.request(
                start = { id ->
                    val t = spec.transform
                    if (transformOnly) {
                        // Only the offset changed: keep the loaded model and its animation.
                        nativeBridge.setModelTransform(
                            id, name,
                            t.translationX.toFloat(), t.translationY.toFloat(), t.translationZ.toFloat(),
                            t.rotationX.toFloat(), t.rotationY.toFloat(), t.rotationZ.toFloat(), t.rotationW.toFloat(),
                            t.scale.toFloat(),
                        )
                    } else {
                        // The file is read on the calling thread: not on the main one.
                        worker.execute {
                            nativeBridge.setModel(
                                id, name, spec.filePath,
                                t.translationX.toFloat(), t.translationY.toFloat(), t.translationZ.toFloat(),
                                t.rotationX.toFloat(), t.rotationY.toFloat(), t.rotationZ.toFloat(), t.rotationW.toFloat(),
                                t.scale.toFloat(),
                                spec.animation?.index?.toInt() ?: -1,
                                spec.animation?.loop ?: false,
                            )
                        }
                    }
                },
                done = { code, message ->
                    runOnMain {
                        if (code == null) {
                            state.appliedContent = state.appliedContent + (name to spec)
                            // Loading takes a while: the app may have removed the model meanwhile.
                            if (name !in state.content) {
                                nativeBridge.request(
                                    start = { id -> nativeBridge.removeModel(id, name) },
                                    done = { _, _ -> runOnMain { state.appliedContent = state.appliedContent - name } },
                                )
                            }
                            oneDone(null)
                        } else {
                            oneDone(FlutterError(code, message))
                        }
                    }
                },
            )
        }
        for (name in removed) {
            nativeBridge.request(
                start = { id -> nativeBridge.removeModel(id, name) },
                done = { _, _ ->
                    runOnMain {
                        state.appliedContent = state.appliedContent - name
                        oneDone(null)
                    }
                },
            )
        }
    }

    // endregion

    // region Helpers

    private fun finishInitialize(result: Result<Unit>) {
        val waiting = initializeCallbacks.toList()
        initializeCallbacks.clear()
        waiting.forEach { it(result) }
    }

    private fun raiseError(state: ViewState, code: String, message: String) {
        Log.w(TAG, "$code: $message")
        runOnMain { eventSender?.send(PlatformErrorRaised(state.id, code, message)) }
    }

    private fun requireView(viewId: Long): ViewState =
        view?.takeIf { it.id == viewId } ?: throw FlutterError(ErrorCode.ENGINE, "There is no view $viewId.")

    private fun <T> requireViewOrFail(viewId: Long, callback: (Result<T>) -> Unit): ViewState? {
        val state = view?.takeIf { it.id == viewId }
        if (state == null) callback(Result.failure(FlutterError(ErrorCode.ENGINE, "There is no view $viewId.")))
        return state
    }

    /** Runs [block] on the main thread: now if this already is the main thread. */
    private fun runOnMain(block: () -> Unit) {
        if (Looper.myLooper() == Looper.getMainLooper()) block() else mainHandler.post(block)
    }

    /** Runs [block] on the worker and waits for it, so that it is ordered after the work already queued. */
    private fun runOnWorkerAndWait(block: () -> Unit) {
        val future = worker.submit(block)
        try {
            future.get(WORKER_TIMEOUT_SECONDS, TimeUnit.SECONDS)
        } catch (e: Exception) {
            Log.e(TAG, "Native work did not finish in time", e)
        }
    }

    private fun ensureCameraPermission(binding: ActivityPluginBinding, done: (Boolean) -> Unit) {
        val activity = binding.activity
        if (activity.checkSelfPermission(Manifest.permission.CAMERA) == PackageManager.PERMISSION_GRANTED) {
            return done(true)
        }
        binding.addRequestPermissionsResultListener { requestCode, _, grantResults ->
            if (requestCode != CAMERA_PERMISSION_REQUEST) return@addRequestPermissionsResultListener false
            done(grantResults.isNotEmpty() && grantResults[0] == PackageManager.PERMISSION_GRANTED)
            true
        }
        activity.requestPermissions(arrayOf(Manifest.permission.CAMERA), CAMERA_PERMISSION_REQUEST)
    }

    @Suppress("DEPRECATION")
    private fun displayRotation(activity: Activity): Int =
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            activity.display?.rotation ?: Surface.ROTATION_0
        } else {
            activity.windowManager.defaultDisplay.rotation
        }

    // endregion

    /** The `ArErrorCode` strings of target_ar_platform_interface. */
    private object ErrorCode {
        const val CAMERA_PERMISSION = "cameraPermission"
        const val TARGET_LOAD = "targetLoad"
        const val ENGINE = "engine"
    }

    private companion object {
        const val TAG = "TargetArMobile"
        const val CAMERA_PERMISSION_REQUEST = 0x7A12
        const val WORKER_TIMEOUT_SECONDS = 10L
    }
}
