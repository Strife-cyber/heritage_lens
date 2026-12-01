package org.strifecyber.target_ar_mobile

/** What it takes to turn the model the engine has into the one the app now wants. */
internal enum class ContentChange {
    /** The engine already has exactly this model. */
    NONE,

    /** Same file and animation, different offset: move the shown model, do not reload it. */
    TRANSFORM_ONLY,

    /** A new or different model: load it (and restart its animation). */
    RELOAD,
}

/**
 * Compares the model the engine has ([applied], null if none) with the one wanted. Reloading restarts the
 * animation and costs a file read, so a changed offset alone must not do it.
 */
internal fun contentChange(applied: PlatformModelSpec?, wanted: PlatformModelSpec): ContentChange =
    when {
        applied == null -> ContentChange.RELOAD
        applied == wanted -> ContentChange.NONE
        applied.filePath == wanted.filePath && applied.animation == wanted.animation -> ContentChange.TRANSFORM_ONLY
        else -> ContentChange.RELOAD
    }
