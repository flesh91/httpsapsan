package io.github.flesh91.httpsapsan

import java.nio.IntBuffer
import org.junit.Assert.assertEquals
import org.junit.Test

class ScreenLookTest {
    private val look = ScreenLook()

    /** As the pictures of a phone are: rows with something after them, but for the last one. */
    private class Screen(val width: Int = 576, val height: Int = 1280) {
        val row = width + 64
        val pixels = IntArray(row * (height - 1) + width) { -1 }

        fun draw(x: Int, y: Int, w: Int, h: Int, color: Int) = apply {
            for (r in y until y + h) pixels.fill(color, r * row + x, r * row + x + w)
        }
    }

    private fun changed(s: Screen, top: Int = 0) = look.changed(IntBuffer.wrap(s.pixels), s.width, s.height, s.row, top)

    @Test
    fun `the first look is a change, the same screen is none`() {
        val s = Screen()
        assertEquals(listOf(true, false, false), List(3) { changed(s) })
    }

    @Test
    fun `a cursor that blinks is none, a word on a button is one`() {
        val s = Screen()
        changed(s)
        assertEquals(List(6) { false }, List(6) { changed(s.draw(200, 300, 3, 40, it)) })
        assertEquals(true, changed(s.draw(240, 1180, 60, 16, 0)))
        assertEquals(false, changed(s))
    }

    @Test
    fun `small changes add up until they are one`() {
        val s = Screen()
        changed(s)
        // A line that grows by eight of the compared pixels each time.
        assertEquals(listOf(false, false, true, false, false, true), List(6) { changed(s.draw(32 * it, 640, 32, 4, 0)) })
    }

    @Test
    fun `what ticks above the top is left out`() {
        val s = Screen()
        changed(s, top = 80)
        assertEquals(List(3) { false }, List(3) { changed(s.draw(0, 0, 576, 80, it), top = 80) })
        assertEquals(true, changed(s.draw(0, 80, 576, 80, 0), top = 80))
    }

    @Test
    fun `an app is alike while its clock ticks and a line is tapped, another app is not`() {
        fun alike(a: Screen, b: Screen) = ScreenLook.alike(IntBuffer.wrap(a.pixels), IntBuffer.wrap(b.pixels), a.width, a.height, a.row)
        fun ours() = Screen().draw(0, 0, 576, 120, 1).draw(20, 160, 536, 400, 2)
        assertEquals(true, alike(ours(), ours().draw(420, 180, 100, 24, 3).draw(20, 260, 536, 72, 4)))
        // A window that opens over half of it, and one over all of it but as white where nothing is drawn.
        assertEquals(false, alike(ours(), ours().draw(0, 640, 576, 640, 5)))
        assertEquals(false, alike(ours(), Screen().draw(100, 1100, 376, 100, 6)))
    }

    @Test
    fun `a turned screen is a change`() {
        changed(Screen())
        assertEquals(true, changed(Screen(width = 1280, height = 576)))
        assertEquals(true, changed(Screen()))
    }
}
