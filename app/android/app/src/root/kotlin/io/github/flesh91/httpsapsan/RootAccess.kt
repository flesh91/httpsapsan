package io.github.flesh91.httpsapsan

import android.content.Context
import java.io.File

/**
 * Whether HttpSapsan may use root, as one of four states:
 *
 * - `absent`: no su binary was found;
 * - `present`: su is there, but HttpSapsan has not asked for it yet;
 * - `granted`: `su -c id` answered uid 0 after the user asked for root;
 * - `denied`: it was refused, timed out or su does not work here (emulators, userdebug builds).
 *
 * Having su is not having root: su only runs after a user action ([request]), since running it
 * makes the root manager ask. The answer is kept in the app's preferences (root managers remember
 * the grant too), and can be asked for again. A kept grant is checked again without a prompt
 * ([verify]): the root manager remembers it, so `su -c id` just answers, or fails once su went
 * away (Magisk removed or not patched after an update, the grant revoked, data moved to another
 * phone). The preferences file is left out of backups for the same reason.
 */
object RootAccess {
    const val ABSENT = "absent"
    const val PRESENT = "present"
    const val GRANTED = "granted"
    const val DENIED = "denied"

    private const val PREFS = "root"
    private const val KEY = "state"

    @Volatile
    private var cached: String? = null

    /** When [verify] last ran su, so coming back to the app does not run it every time. */
    @Volatile
    private var verifiedAt = 0L

    /** How long a kept grant counts as checked. */
    private const val VERIFY_EVERY_MS = 5 * 60_000L

    /** The current state, without running su. */
    fun state(context: Context): String {
        cached?.let { return it }
        val saved = prefs(context).getString(KEY, null)
        val state = when (saved) {
            GRANTED -> GRANTED
            // A refusal stands while su is still there; without it the device has no root now.
            DENIED -> if (suFound()) DENIED else ABSENT
            else -> if (suFound()) PRESENT else ABSENT
        }
        cached = state
        return state
    }

    /**
     * Asks for root with `su -c id`: the root manager may show its prompt, so call this only
     * when the user asked for something that needs root. Also works where no su file is
     * visible (KernelSU, APatch). Returns the new state.
     */
    fun request(context: Context): String = ask(context, 30)

    /**
     * Checks a kept grant again: only when the state is granted, so su never runs for an app the
     * user did not give root to, and the root manager, which remembers the grant, does not ask.
     * [force] runs su even if it was checked a moment ago (after a root call failed). Returns the
     * state, lowered to denied or absent when su no longer answers with uid 0.
     */
    fun verify(context: Context, force: Boolean = false): String {
        val state = state(context)
        if (state != GRANTED) return state
        if (!force && System.currentTimeMillis() - verifiedAt < VERIFY_EVERY_MS) return state
        return ask(context, 10)
    }

    private fun ask(context: Context, timeoutSec: Long): String {
        val (code, out) = SystemCa.runSu("id", timeoutSec)
        val state = stateOf(code, out, suFound())
        if (state == GRANTED) verifiedAt = System.currentTimeMillis()
        prefs(context).edit().putString(KEY, state).apply()
        cached = state
        return state
    }

    /** The state from `su -c id`: its exit code ([SystemCa.runSu], -1 when su cannot run). */
    internal fun stateOf(code: Int, out: String, suFound: Boolean): String = when {
        code == 0 && out.contains("uid=0") -> GRANTED
        code == -1 && !suFound -> ABSENT
        else -> DENIED
    }

    fun granted(context: Context): Boolean = state(context) == GRANTED

    /** Throws unless root was granted: nothing that runs su or opens files to it may go on. */
    fun require(context: Context) {
        if (!granted(context)) throw RootUnavailable()
    }

    class RootUnavailable : Exception("root access was not granted")

    /**
     * Whether an su binary exists. Does not run it: running su makes Magisk/KernelSU ask the user,
     * which should only happen when they press a button that needs root.
     */
    private fun suFound(): Boolean {
        val dirs = (System.getenv("PATH") ?: "").split(':') +
            listOf("/system/bin", "/system/xbin", "/product/bin", "/debug_ramdisk", "/sbin", "/data/adb/ksu/bin", "/data/adb/ap/bin")
        return dirs.any { it.isNotEmpty() && File(it, "su").exists() }
    }

    private fun prefs(context: Context) = context.getSharedPreferences(PREFS, Context.MODE_PRIVATE)
}
