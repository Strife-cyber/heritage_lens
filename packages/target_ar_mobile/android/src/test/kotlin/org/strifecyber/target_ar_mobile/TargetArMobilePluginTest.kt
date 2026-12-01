package org.strifecyber.target_ar_mobile

import kotlin.test.Test
import kotlin.test.assertEquals
import kotlin.test.assertFailsWith
import kotlin.test.assertNotNull

/** Only what needs neither Android nor the native library: the plugin without an Activity or a view. */
internal class TargetArMobilePluginTest {
    private val plugin = TargetArMobilePlugin()

    private fun assertEngineError(error: Throwable?) {
        assertEquals("engine", (assertNotNull(error) as FlutterError).code)
    }

    @Test
    fun initialize_failsWithTheEngineCodeWithoutAnActivity() {
        var outcome: Result<Unit>? = null

        plugin.initialize("any-key") { outcome = it }

        assertEngineError(outcome?.exceptionOrNull())
    }

    @Test
    fun createView_failsBeforeInitializeAndCallsBackOnce() {
        val outcomes = mutableListOf<Result<PlatformViewHandle>>()
        val geometry = PlatformViewGeometry(1080, 2400, 3.0, 0)

        plugin.createView(PlatformViewConfig(geometry)) { outcomes.add(it) }

        assertEquals(1, outcomes.size)
        assertEngineError(outcomes.single().exceptionOrNull())
    }

    @Test
    fun commandsOnAViewThatDoesNotExist_failWithTheEngineCode() {
        assertEquals("engine", assertFailsWith<FlutterError> { plugin.setTorch(1, true) }.code)
        assertEquals("engine", assertFailsWith<FlutterError> { plugin.hitTest(1, 0.0, 0.0) }.code)
        assertEquals("engine", assertFailsWith<FlutterError> { plugin.resetModel(1, "stones") }.code)
        assertEquals(
            "engine",
            assertFailsWith<FlutterError> { plugin.adjustModel(1, "stones", PlatformModelDelta(1.0, 0.0, 0.0, 0.0)) }.code,
        )

        var outcome: Result<Unit>? = null
        plugin.setTargets(1, emptyList()) { outcome = it }
        assertEngineError(outcome?.exceptionOrNull())
    }

    @Test
    fun disposeView_ofAViewThatIsGone_succeeds() {
        var outcome: Result<Unit>? = null

        plugin.disposeView(1) { outcome = it }

        assertEquals(true, outcome?.isSuccess)
    }
}
