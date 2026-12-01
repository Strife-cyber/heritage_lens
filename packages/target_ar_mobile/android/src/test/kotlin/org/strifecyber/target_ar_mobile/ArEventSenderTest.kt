package org.strifecyber.target_ar_mobile

import io.flutter.plugin.common.EventChannel
import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertTrue

internal class ArEventSenderTest {
    /** Records what Flutter's event sink would have delivered to Dart. */
    private class RecordingSink : EventChannel.EventSink {
        val delivered = mutableListOf<Any?>()

        override fun success(event: Any?) {
            delivered.add(event)
        }

        override fun error(
            errorCode: String,
            errorMessage: String?,
            errorDetails: Any?
        ) = Unit

        override fun endOfStream() = Unit
    }

    private fun frameStats() = PlatformFrameStats(viewId = 1, framesPerSecond = 30.0, frameTimeMilliseconds = 6.0)

    @Test
    fun send_deliversTheEventToTheListeningSink() {
        val recording = RecordingSink()
        val sender = ArEventSender { it() }
        sender.onListen(null, PigeonEventSink(recording))
        val event = frameStats()

        sender.send(event)

        assertEquals(listOf<Any?>(event), recording.delivered)
    }

    @Test
    fun send_dropsEventsWhileNobodyListens() {
        val recording = RecordingSink()
        val sender = ArEventSender { it() }

        sender.send(frameStats())
        sender.onListen(null, PigeonEventSink(recording))

        assertTrue(recording.delivered.isEmpty())
    }

    @Test
    fun send_stopsDeliveringAfterTheListenerCancels() {
        val recording = RecordingSink()
        val sender = ArEventSender { it() }
        sender.onListen(null, PigeonEventSink(recording))
        sender.onCancel(null)

        sender.send(frameStats())

        assertTrue(recording.delivered.isEmpty())
    }

    @Test
    fun send_hopsToTheMainThreadBeforeTouchingTheSink() {
        val recording = RecordingSink()
        val pendingOnMainThread = mutableListOf<() -> Unit>()
        val sender = ArEventSender { pendingOnMainThread.add(it) }
        sender.onListen(null, PigeonEventSink(recording))

        sender.send(frameStats())

        assertTrue(recording.delivered.isEmpty(), "the sink must not be touched on the sending thread")
        pendingOnMainThread.single()()
        assertEquals(1, recording.delivered.size)
    }
}
