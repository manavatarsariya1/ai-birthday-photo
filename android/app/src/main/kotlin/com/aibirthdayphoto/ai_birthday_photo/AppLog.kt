package com.aibirthdayphoto.ai_birthday_photo

import android.util.Log

/**
 * Logcat for our own native code, written in debug builds only.
 * [enabled] is set by MainActivity from the app's debuggable flag, so a
 * release / Play Store build never prints anything from here.
 * (Release builds also strip android.util.Log calls with R8: see
 * proguard-rules.pro.)
 */
object AppLog {
    @Volatile
    var enabled = false

    fun d(tag: String, msg: String) {
        if (enabled) Log.d(tag, msg)
    }

    fun w(tag: String, msg: String) {
        if (enabled) Log.w(tag, msg)
    }

    fun e(tag: String, msg: String) {
        if (enabled) Log.e(tag, msg)
    }
}
