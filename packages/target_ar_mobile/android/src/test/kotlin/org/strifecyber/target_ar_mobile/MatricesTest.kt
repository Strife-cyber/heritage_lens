package org.strifecyber.target_ar_mobile

import kotlin.math.abs
import kotlin.math.cos
import kotlin.math.sin
import kotlin.test.Test
import kotlin.test.assertTrue

internal class MatricesTest {
    private fun assertNear(expected: Double, actual: Double, message: String) {
        assertTrue(abs(expected - actual) < 1e-5, "$message: expected $expected, was $actual")
    }

    /** Column-major, as Vuforia gives it. */
    private fun matrix(
        c0: List<Float>,
        c1: List<Float>,
        c2: List<Float>,
        c3: List<Float>,
    ) = (c0 + c1 + c2 + c3).toFloatArray()

    @Test
    fun identity_isNoRotationAtTheOrigin() {
        val pose = poseFromModelView(matrix(listOf(1f, 0f, 0f, 0f), listOf(0f, 1f, 0f, 0f), listOf(0f, 0f, 1f, 0f), listOf(0f, 0f, 0f, 1f)))

        assertNear(0.0, pose.translationX, "x")
        assertNear(0.0, pose.rotationX, "qx")
        assertNear(0.0, pose.rotationY, "qy")
        assertNear(0.0, pose.rotationZ, "qz")
        assertNear(1.0, pose.rotationW, "qw")
        assertNear(1.0, pose.scale, "scale")
    }

    @Test
    fun translation_isTheLastColumn() {
        val pose = poseFromModelView(matrix(listOf(1f, 0f, 0f, 0f), listOf(0f, 1f, 0f, 0f), listOf(0f, 0f, 1f, 0f), listOf(0.1f, -0.2f, -0.5f, 1f)))

        assertNear(0.1, pose.translationX, "x")
        assertNear(-0.2, pose.translationY, "y")
        assertNear(-0.5, pose.translationZ, "z")
    }

    @Test
    fun aQuarterTurnAboutZ_isTheRightQuaternion() {
        val c = cos(Math.PI / 2).toFloat()
        val s = sin(Math.PI / 2).toFloat()
        val pose = poseFromModelView(matrix(listOf(c, s, 0f, 0f), listOf(-s, c, 0f, 0f), listOf(0f, 0f, 1f, 0f), listOf(0f, 0f, 0f, 1f)))

        assertNear(0.0, pose.rotationX, "qx")
        assertNear(0.0, pose.rotationY, "qy")
        assertNear(sin(Math.PI / 4), pose.rotationZ, "qz")
        assertNear(cos(Math.PI / 4), pose.rotationW, "qw")
    }

    @Test
    fun aHalfTurnAboutX_usesTheLargestDiagonalBranch() {
        // R = diag(1, -1, -1): the trace is negative, so the quaternion is (1, 0, 0, 0).
        val pose = poseFromModelView(matrix(listOf(1f, 0f, 0f, 0f), listOf(0f, -1f, 0f, 0f), listOf(0f, 0f, -1f, 0f), listOf(0f, 0f, 0f, 1f)))

        assertNear(1.0, abs(pose.rotationX), "qx")
        assertNear(0.0, pose.rotationW, "qw")
    }

    @Test
    fun scale_isTakenOutOfTheRotation() {
        val pose = poseFromModelView(matrix(listOf(2f, 0f, 0f, 0f), listOf(0f, 2f, 0f, 0f), listOf(0f, 0f, 2f, 0f), listOf(0f, 0f, 0f, 1f)))

        assertNear(2.0, pose.scale, "scale")
        assertNear(1.0, pose.rotationW, "qw")
    }
}
