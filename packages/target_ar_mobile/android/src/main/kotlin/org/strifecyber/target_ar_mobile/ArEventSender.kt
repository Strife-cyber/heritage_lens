package org.strifecyber.target_ar_mobile

/**
 * Sends events to Dart.
 *
 * [send] may be called from any thread (the render thread, an engine callback). Flutter's event
 * sink must only be touched on the main thread, so every event is handed to [runOnMainThread]
 * first. Events sent while Dart is not listening are dropped, not queued.
 *
 * [runOnMainThread] is a parameter so tests can run the event immediately instead of needing a real
 * Android main looper.
 */
class ArEventSender(
    private val runOnMainThread: (() -> Unit) -> Unit
) : EventsStreamHandler() {
    // Only read and written on the main thread: onListen/onCancel are called there, and send()
    // touches it only from inside runOnMainThread.
    private var sink: PigeonEventSink<PlatformEvent>? = null

    override fun onListen(
        p0: Any?,
        sink: PigeonEventSink<PlatformEvent>
    ) {
        this.sink = sink
    }

    override fun onCancel(p0: Any?) {
        sink = null
    }

    /** Delivers [event] to Dart if it is listening. Safe to call from any thread. */
    fun send(event: PlatformEvent) {
        runOnMainThread { sink?.success(event) }
    }
}
