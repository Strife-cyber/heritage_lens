package org.strifecyber.target_ar_mobile

import kotlin.test.Test
import kotlin.test.assertEquals

internal class ContentChangeTest {
    private fun transform(scale: Double = 1.0, x: Double = 0.0) =
        PlatformTransform(x, 0.0, 0.0, 0.0, 0.0, 0.0, 1.0, scale)

    private fun model(
        path: String = "/cache/figure.glb",
        transform: PlatformTransform = transform(),
        animation: PlatformAnimation? = null,
    ) = PlatformModelSpec(path, transform, animation)

    @Test
    fun aModelTheEngineDoesNotHave_isLoaded() {
        assertEquals(ContentChange.RELOAD, contentChange(null, model()))
    }

    @Test
    fun theSameModel_needsNothing() {
        val spec = model(animation = PlatformAnimation(0, true))

        assertEquals(ContentChange.NONE, contentChange(spec, spec.copy()))
    }

    @Test
    fun aNewOffset_movesTheShownModelInsteadOfReloadingIt() {
        val applied = model(animation = PlatformAnimation(0, true))

        assertEquals(ContentChange.TRANSFORM_ONLY, contentChange(applied, applied.copy(transform = transform(scale = 2.0))))
        assertEquals(ContentChange.TRANSFORM_ONLY, contentChange(applied, applied.copy(transform = transform(x = 0.1))))
    }

    @Test
    fun aDifferentFile_isReloaded() {
        assertEquals(ContentChange.RELOAD, contentChange(model(), model(path = "/cache/other.glb")))
    }

    @Test
    fun aDifferentAnimation_isReloaded_evenWithANewOffsetToo() {
        val applied = model(animation = PlatformAnimation(0, true))

        assertEquals(ContentChange.RELOAD, contentChange(applied, applied.copy(animation = PlatformAnimation(1, true))))
        assertEquals(ContentChange.RELOAD, contentChange(applied, applied.copy(animation = PlatformAnimation(0, false))))
        assertEquals(ContentChange.RELOAD, contentChange(applied, applied.copy(animation = null, transform = transform(scale = 3.0))))
    }
}
