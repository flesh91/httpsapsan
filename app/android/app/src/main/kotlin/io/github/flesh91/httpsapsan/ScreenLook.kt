package io.github.flesh91.httpsapsan

import java.nio.IntBuffer

/**
 * Tells when the screen differs from how it was the last time it did. A cursor that blinks is no
 * answer to a request, nor is what ticks in the status bar: the filming itself has a clock there.
 */
internal class ScreenLook {
    companion object {
        /** Every so many pixels of every so many rows are compared. */
        private const val GRID = 4

        /** A word on a button changes twice as many of them, a cursor a third. */
        private const val CHANGED = 24

        /** For [alike]: one in so many may differ. A line of a list that was tapped is one in fifteen. */
        private const val PART = 8

        /**
         * The same app is on both pictures: nearly all of the one is as on the other. Rows of [width]
         * pixels begin [row] apart in both.
         */
        fun alike(one: IntBuffer, other: IntBuffer, width: Int, height: Int, row: Int): Boolean {
            var all = 0
            var different = 0
            for (y in 0 until height step GRID * 4) {
                for (x in 0 until width step GRID * 4) {
                    all++
                    if (one.get(y * row + x) != other.get(y * row + x)) different++
                }
            }
            return different * PART < all
        }
    }

    /** The screen when it last changed, and room for the next look at it. */
    private var known = IntArray(0)
    private var spare = IntArray(0)
    private var knownWidth = 0

    /** Rows of [width] pixels begin [row] apart; those above [top] are left out. */
    fun changed(pixels: IntBuffer, width: Int, height: Int, row: Int, top: Int): Boolean {
        val size = ((height - top + GRID - 1) / GRID) * ((width + GRID - 1) / GRID)
        val now = if (spare.size == size) spare else IntArray(size)
        val same = known.size == size && knownWidth == width
        val line = IntArray(width)
        var different = 0
        var i = 0
        for (y in top until height step GRID) {
            pixels.position(y * row)
            pixels.get(line)
            for (x in 0 until width step GRID) {
                if (same && known[i] != line[x]) different++
                now[i++] = line[x]
            }
        }
        if (same && different < CHANGED) return false
        spare = known
        known = now
        knownWidth = width
        return true
    }
}
