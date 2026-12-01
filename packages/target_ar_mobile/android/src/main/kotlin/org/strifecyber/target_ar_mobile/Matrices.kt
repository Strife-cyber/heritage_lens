package org.strifecyber.target_ar_mobile

import kotlin.math.sqrt

/**
 * Turns a 4x4 pose matrix into the translation, rotation and scale Dart works with.
 *
 * [modelView] is what Vuforia gives: 16 floats, column-major (the translation is the last four), the
 * target's pose in camera space. Distances are meters and the rotation is a unit quaternion
 * (x, y, z, w). A pose has one scale; the length of the first column stands for it.
 */
internal fun poseFromModelView(modelView: FloatArray): PlatformTransform {
    require(modelView.size == 16) { "A pose matrix has 16 floats, not ${modelView.size}" }

    val scale = columnLength(modelView, 0)
    val inverseScale = if (scale > 0f) 1f / scale else 1f

    // r[row][column] of the rotation part, with the scale taken out.
    fun r(row: Int, column: Int) = modelView[column * 4 + row] * inverseScale

    val trace = r(0, 0) + r(1, 1) + r(2, 2)
    val x: Float
    val y: Float
    val z: Float
    val w: Float
    when {
        trace > 0f -> {
            val s = sqrt(trace + 1f) * 2f
            w = 0.25f * s
            x = (r(2, 1) - r(1, 2)) / s
            y = (r(0, 2) - r(2, 0)) / s
            z = (r(1, 0) - r(0, 1)) / s
        }
        r(0, 0) > r(1, 1) && r(0, 0) > r(2, 2) -> {
            val s = sqrt(1f + r(0, 0) - r(1, 1) - r(2, 2)) * 2f
            w = (r(2, 1) - r(1, 2)) / s
            x = 0.25f * s
            y = (r(0, 1) + r(1, 0)) / s
            z = (r(0, 2) + r(2, 0)) / s
        }
        r(1, 1) > r(2, 2) -> {
            val s = sqrt(1f + r(1, 1) - r(0, 0) - r(2, 2)) * 2f
            w = (r(0, 2) - r(2, 0)) / s
            x = (r(0, 1) + r(1, 0)) / s
            y = 0.25f * s
            z = (r(1, 2) + r(2, 1)) / s
        }
        else -> {
            val s = sqrt(1f + r(2, 2) - r(0, 0) - r(1, 1)) * 2f
            w = (r(1, 0) - r(0, 1)) / s
            x = (r(0, 2) + r(2, 0)) / s
            y = (r(1, 2) + r(2, 1)) / s
            z = 0.25f * s
        }
    }

    return PlatformTransform(
        translationX = modelView[12].toDouble(),
        translationY = modelView[13].toDouble(),
        translationZ = modelView[14].toDouble(),
        rotationX = x.toDouble(),
        rotationY = y.toDouble(),
        rotationZ = z.toDouble(),
        rotationW = w.toDouble(),
        scale = scale.toDouble(),
    )
}

private fun columnLength(matrix: FloatArray, column: Int): Float {
    val x = matrix[column * 4]
    val y = matrix[column * 4 + 1]
    val z = matrix[column * 4 + 2]
    return sqrt(x * x + y * y + z * z)
}
