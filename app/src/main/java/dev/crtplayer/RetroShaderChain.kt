package dev.crtplayer

import android.content.res.AssetManager
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.opengl.GLES30
import android.opengl.GLES32
import android.opengl.GLUtils
import android.util.Log
import org.json.JSONObject
import java.nio.ByteBuffer
import java.nio.ByteOrder
import kotlin.math.log2
import kotlin.math.max
import kotlin.math.roundToInt

/**
 * Runs a libretro shader preset (converted from .glslp by tools/royale_build.py) with
 * RetroArch's GLSL conventions, so CRT-Royale's own pass code executes unchanged:
 *  - attributes VertexCoord / TexCoord / COLOR, uniform MVPMatrix (0..1 ortho)
 *  - Texture / TextureSize / InputSize / OutputSize / FrameCount / FrameDirection
 *  - PassPrevN* and Orig* for earlier passes, LUT samplers by name
 *  - scale_type source / viewport / absolute, sRGB / float framebuffers, mipmap_input,
 *    filter_linear and wrap mode applied to each pass's input, as RetroArch does
 *  - shader parameters (#pragma parameter equivalents) as uniforms
 * GL thread only.
 */
class RetroShaderChain(private val assets: AssetManager, val presetId: String) {

    private class Pass(
        val name: String, val filterLinear: Boolean,
        val scaleTypeX: String, val scaleX: Float, val scaleTypeY: String, val scaleY: Float,
        val srgb: Boolean, val float: Boolean, val mipmapInput: Boolean, val wrap: String,
    ) {
        var program = 0
        val locs = HashMap<String, Int>()
        fun loc(n: String) = locs.getOrPut(n) { GLES30.glGetUniformLocation(program, n) }
        // output target (unused for the last pass)
        var tex = 0; var fbo = 0; var w = 0; var h = 0; var levels = 1
    }

    private class Lut(val name: String, val tex: Int)

    private val passes = ArrayList<Pass>()
    private val luts = ArrayList<Lut>()
    val defaultParams = LinkedHashMap<String, Float>()
    private var vao = 0
    private var vbo = 0
    private var frameCount = 0

    private val mvp = floatArrayOf(2f, 0f, 0f, 0f, 0f, 2f, 0f, 0f, 0f, 0f, -1f, 0f, -1f, -1f, 0f, 1f)

    fun init() {
        val json = JSONObject(assets.open("royale/$presetId.json").bufferedReader().use { it.readText() })
        val pa = json.getJSONArray("passes")
        for (i in 0 until pa.length()) {
            val o = pa.getJSONObject(i)
            val p = Pass(
                o.getString("name"), o.getBoolean("filter_linear"),
                o.getString("scale_type_x"), o.getDouble("scale_x").toFloat(),
                o.getString("scale_type_y"), o.getDouble("scale_y").toFloat(),
                o.getBoolean("srgb"), o.getBoolean("float"), o.getBoolean("mipmap_input"), o.getString("wrap"),
            )
            p.program = buildProgram(p.name)
            passes += p
        }
        val params = json.getJSONObject("params")
        for (k in params.keys()) defaultParams[k] = params.getDouble(k).toFloat()

        val la = json.getJSONArray("luts")
        for (i in 0 until la.length()) {
            val o = la.getJSONObject(i)
            luts += Lut(o.getString("name"),
                loadLut(o.getString("file"), o.getBoolean("linear"), o.getBoolean("mipmap"), o.getString("wrap")))
        }

        // RetroArch quad: per vertex vec4 VertexCoord, vec4 TexCoord, vec4 COLOR (triangle strip).
        val quad = floatArrayOf(
            0f, 0f, 0f, 1f, 0f, 0f, 1f, 1f, 1f, 1f, 1f, 1f,
            1f, 0f, 0f, 1f, 1f, 0f, 1f, 1f, 1f, 1f, 1f, 1f,
            0f, 1f, 0f, 1f, 0f, 1f, 1f, 1f, 1f, 1f, 1f, 1f,
            1f, 1f, 0f, 1f, 1f, 1f, 1f, 1f, 1f, 1f, 1f, 1f,
        )
        val fb = ByteBuffer.allocateDirect(quad.size * 4).order(ByteOrder.nativeOrder()).asFloatBuffer()
        fb.put(quad).position(0)
        val ids = IntArray(1)
        GLES30.glGenVertexArrays(1, ids, 0); vao = ids[0]
        GLES30.glBindVertexArray(vao)
        GLES30.glGenBuffers(1, ids, 0); vbo = ids[0]
        GLES30.glBindBuffer(GLES30.GL_ARRAY_BUFFER, vbo)
        GLES30.glBufferData(GLES30.GL_ARRAY_BUFFER, quad.size * 4, fb, GLES30.GL_STATIC_DRAW)
        for ((loc, off) in listOf(0 to 0, 1 to 16, 2 to 32)) {
            GLES30.glEnableVertexAttribArray(loc)
            GLES30.glVertexAttribPointer(loc, 4, GLES30.GL_FLOAT, false, 48, off)
        }
        GLES30.glBindVertexArray(0)
        Log.i(TAG, "$presetId: ${passes.size} passes, ${luts.size} LUTs ready")
    }

    /**
     * @param origTex   the "Original" frame (gamma-encoded video at CRT raster size)
     * @param viewport  x, y, w, h of the tube on the window (final pass output)
     */
    fun render(origTex: Int, origW: Int, origH: Int, viewport: IntArray, windowW: Int, windowH: Int, params: Map<String, Float>) {
        ensureTargets(origW, origH, viewport[2], viewport[3])
        GLES30.glBindVertexArray(vao)
        GLES30.glDisable(GLES30.GL_BLEND)
        val n = passes.size
        for (i in 0 until n) {
            val p = passes[i]
            GLES30.glUseProgram(p.program)
            var unit = 0
            fun bind(sampler: String, tex: Int) {
                val loc = p.loc(sampler)
                if (loc < 0) return
                GLES30.glActiveTexture(GLES30.GL_TEXTURE0 + unit)
                GLES30.glBindTexture(GLES30.GL_TEXTURE_2D, tex)
                GLES30.glUniform1i(loc, unit)
                unit++
            }
            fun size(name: String, w: Int, h: Int) {
                val loc = p.loc(name)
                if (loc >= 0) GLES30.glUniform2f(loc, w.toFloat(), h.toFloat())
            }
            fun source(k: Int): Triple<Int, Int, Int> =
                if (k < 0) Triple(origTex, origW, origH) else Triple(passes[k].tex, passes[k].w, passes[k].h)

            val input = source(i - 1)
            bind("Texture", input.first)
            size("TextureSize", input.second, input.third); size("InputSize", input.second, input.third)
            if (i == n - 1) size("OutputSize", viewport[2], viewport[3]) else size("OutputSize", p.w, p.h)
            bind("OrigTexture", origTex); size("OrigTextureSize", origW, origH); size("OrigInputSize", origW, origH)
            for (k in 1..i + 1) {
                val s = source(i - k)
                bind("PassPrev${k}Texture", s.first)
                size("PassPrev${k}TextureSize", s.second, s.third); size("PassPrev${k}InputSize", s.second, s.third)
            }
            for (l in luts) bind(l.name, l.tex)
            val mvpLoc = p.loc("MVPMatrix")
            if (mvpLoc >= 0) GLES30.glUniformMatrix4fv(mvpLoc, 1, false, mvp, 0)
            p.loc("FrameCount").let { if (it >= 0) GLES30.glUniform1i(it, frameCount) }
            p.loc("FrameDirection").let { if (it >= 0) GLES30.glUniform1i(it, 1) }
            for ((k, v) in params) p.loc(k).let { if (it >= 0) GLES30.glUniform1f(it, v) }

            if (i < n - 1) {
                GLES30.glBindFramebuffer(GLES30.GL_FRAMEBUFFER, p.fbo)
                GLES30.glViewport(0, 0, p.w, p.h)
                GLES30.glClear(GLES30.GL_COLOR_BUFFER_BIT)
            } else {
                GLES30.glBindFramebuffer(GLES30.GL_FRAMEBUFFER, 0)
                GLES30.glViewport(0, 0, windowW, windowH)
                GLES30.glClear(GLES30.GL_COLOR_BUFFER_BIT)
                GLES30.glViewport(viewport[0], viewport[1], viewport[2], viewport[3])
            }
            GLES30.glDrawArrays(GLES30.GL_TRIANGLE_STRIP, 0, 4)
            if (i < n - 1 && p.levels > 1) {
                GLES30.glBindTexture(GLES30.GL_TEXTURE_2D, p.tex)
                GLES30.glGenerateMipmap(GLES30.GL_TEXTURE_2D)
            }
        }
        GLES30.glBindVertexArray(0)
        frameCount++
    }

    private var lastKey = ""

    private fun ensureTargets(origW: Int, origH: Int, vpW: Int, vpH: Int) {
        val key = "$origW,$origH,$vpW,$vpH"
        if (key == lastKey) return
        lastKey = key
        var srcW = origW; var srcH = origH
        val n = passes.size
        for (i in 0 until n) {
            val p = passes[i]
            fun dim(type: String, scale: Float, src: Int, vp: Int) = max(1, when (type) {
                "viewport" -> (vp * scale).roundToInt()
                "absolute" -> scale.roundToInt()
                else -> (src * scale).roundToInt()
            })
            val w: Int; val h: Int
            if (i == n - 1) { w = vpW; h = vpH } else {
                w = dim(p.scaleTypeX, p.scaleX, srcW, vpW); h = dim(p.scaleTypeY, p.scaleY, srcH, vpH)
            }
            if (p.tex != 0) { GLES30.glDeleteTextures(1, intArrayOf(p.tex), 0); p.tex = 0 }
            if (p.fbo != 0) { GLES30.glDeleteFramebuffers(1, intArrayOf(p.fbo), 0); p.fbo = 0 }
            p.w = w; p.h = h
            if (i < n - 1) {
                val next = passes[i + 1]
                val fmt = when { p.float -> GLES30.GL_RGBA16F; p.srgb -> GLES30.GL_SRGB8_ALPHA8; else -> GLES30.GL_RGBA8 }
                p.levels = if (next.mipmapInput) log2(max(w, h).toFloat()).toInt() + 1 else 1
                val ids = IntArray(1)
                GLES30.glGenTextures(1, ids, 0); p.tex = ids[0]
                GLES30.glBindTexture(GLES30.GL_TEXTURE_2D, p.tex)
                GLES30.glTexStorage2D(GLES30.GL_TEXTURE_2D, p.levels, fmt, w, h)
                sampling(next.filterLinear, next.mipmapInput, next.wrap)
                GLES30.glGenFramebuffers(1, ids, 0); p.fbo = ids[0]
                GLES30.glBindFramebuffer(GLES30.GL_FRAMEBUFFER, p.fbo)
                GLES30.glFramebufferTexture2D(GLES30.GL_FRAMEBUFFER, GLES30.GL_COLOR_ATTACHMENT0, GLES30.GL_TEXTURE_2D, p.tex, 0)
                val st = GLES30.glCheckFramebufferStatus(GLES30.GL_FRAMEBUFFER)
                if (st != GLES30.GL_FRAMEBUFFER_COMPLETE) Log.e(TAG, "pass $i (${p.name}) FBO incomplete: $st")
            }
            srcW = w; srcH = h
        }
    }

    /** Sampling state of the Original texture as pass 0 expects it (call with it bound). */
    fun applyOriginalSampling() = sampling(passes[0].filterLinear, false, passes[0].wrap)

    private fun sampling(linear: Boolean, mip: Boolean, wrap: String) {
        val t = GLES30.GL_TEXTURE_2D
        val min = if (linear) (if (mip) GLES30.GL_LINEAR_MIPMAP_LINEAR else GLES30.GL_LINEAR)
        else (if (mip) GLES30.GL_NEAREST_MIPMAP_NEAREST else GLES30.GL_NEAREST)
        GLES30.glTexParameteri(t, GLES30.GL_TEXTURE_MIN_FILTER, min)
        GLES30.glTexParameteri(t, GLES30.GL_TEXTURE_MAG_FILTER, if (linear) GLES30.GL_LINEAR else GLES30.GL_NEAREST)
        val w = when (wrap) {
            "repeat" -> GLES30.GL_REPEAT
            "mirrored_repeat" -> GLES30.GL_MIRRORED_REPEAT
            "clamp_to_edge" -> GLES30.GL_CLAMP_TO_EDGE
            else -> GLES32.GL_CLAMP_TO_BORDER          // RetroArch default; core in GLES 3.2 (border = black)
        }
        GLES30.glTexParameteri(t, GLES30.GL_TEXTURE_WRAP_S, w)
        GLES30.glTexParameteri(t, GLES30.GL_TEXTURE_WRAP_T, w)
    }

    private fun loadLut(file: String, linear: Boolean, mip: Boolean, wrap: String): Int {
        val opts = BitmapFactory.Options().apply { inScaled = false; inPremultiplied = false; inPreferredConfig = Bitmap.Config.ARGB_8888 }
        val bmp = assets.open("royale/$file").use { BitmapFactory.decodeStream(it, null, opts) }
            ?: throw RuntimeException("Cannot decode LUT $file")
        val ids = IntArray(1)
        GLES30.glGenTextures(1, ids, 0)
        GLES30.glBindTexture(GLES30.GL_TEXTURE_2D, ids[0])
        GLUtils.texImage2D(GLES30.GL_TEXTURE_2D, 0, bmp, 0)
        bmp.recycle()
        if (mip) GLES30.glGenerateMipmap(GLES30.GL_TEXTURE_2D)
        sampling(linear, mip, wrap)
        return ids[0]
    }

    private fun buildProgram(name: String): Int {
        fun compile(type: Int, file: String): Int {
            val src = "#version 300 es\n" + assets.open("royale/$file").bufferedReader().use { it.readText() }
            val s = GLES30.glCreateShader(type)
            GLES30.glShaderSource(s, src)
            GLES30.glCompileShader(s)
            val ok = IntArray(1)
            GLES30.glGetShaderiv(s, GLES30.GL_COMPILE_STATUS, ok, 0)
            if (ok[0] == 0) throw RuntimeException("$file: ${GLES30.glGetShaderInfoLog(s)}")
            return s
        }
        val vs = compile(GLES30.GL_VERTEX_SHADER, "$name.vert")
        val fs = compile(GLES30.GL_FRAGMENT_SHADER, "$name.frag")
        val prog = GLES30.glCreateProgram()
        GLES30.glAttachShader(prog, vs)
        GLES30.glAttachShader(prog, fs)
        GLES30.glBindAttribLocation(prog, 0, "VertexCoord")
        GLES30.glBindAttribLocation(prog, 1, "TexCoord")
        GLES30.glBindAttribLocation(prog, 2, "COLOR")
        GLES30.glLinkProgram(prog)
        GLES30.glDeleteShader(vs)
        GLES30.glDeleteShader(fs)
        val ok = IntArray(1)
        GLES30.glGetProgramiv(prog, GLES30.GL_LINK_STATUS, ok, 0)
        if (ok[0] == 0) throw RuntimeException("link $name: ${GLES30.glGetProgramInfoLog(prog)}")
        return prog
    }

    fun release() {
        for (p in passes) {
            GLES30.glDeleteProgram(p.program)
            if (p.tex != 0) GLES30.glDeleteTextures(1, intArrayOf(p.tex), 0)
            if (p.fbo != 0) GLES30.glDeleteFramebuffers(1, intArrayOf(p.fbo), 0)
        }
        for (l in luts) GLES30.glDeleteTextures(1, intArrayOf(l.tex), 0)
        if (vbo != 0) GLES30.glDeleteBuffers(1, intArrayOf(vbo), 0)
        if (vao != 0) GLES30.glDeleteVertexArrays(1, intArrayOf(vao), 0)
        passes.clear(); luts.clear(); lastKey = ""
    }

    companion object { private const val TAG = "RetroShaderChain" }
}
