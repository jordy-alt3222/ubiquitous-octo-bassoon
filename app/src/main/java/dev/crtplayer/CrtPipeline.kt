package dev.crtplayer

import android.content.res.AssetManager
import android.opengl.GLES11Ext
import android.opengl.GLES30
import android.util.Log
import kotlin.math.ceil
import kotlin.math.max
import kotlin.math.roundToInt

/**
 * The CRT render graph (GL thread only). Six passes per video frame:
 *
 *   video (OES) --P0 linearize--> A  [cols x lines, RGBA16F]          e.g. 640x360
 *   A --P1 horizontal beam------> B  [tube px x lines]                 e.g. 1920x360
 *   A --blur H, blur V----------> glow [1/2 raster]                    e.g. 320x180
 *   glow --blur H, blur V-------> halo [1/8 raster]                    e.g. 80x45
 *   B + glow + halo --final-----> display (scanlines, mask, curvature, bloom)  2424x1080
 *
 * Only the final pass touches full display resolution, and it writes 8-bit RGBA straight
 * to the window. On the Pixel 10's tile-based PowerVR GPU that keeps memory traffic to
 * roughly one full-screen write per frame; everything else lives in small render targets.
 */
class CrtPipeline(private val assets: AssetManager) {

    private class Program(val id: Int) {
        private val locs = HashMap<String, Int>()
        fun loc(n: String) = locs.getOrPut(n) { GLES30.glGetUniformLocation(id, n) }
        fun f1(n: String, a: Float) = GLES30.glUniform1f(loc(n), a)
        fun f2(n: String, a: Float, b: Float) = GLES30.glUniform2f(loc(n), a, b)
        fun f4(n: String, a: Float, b: Float, c: Float, d: Float) = GLES30.glUniform4f(loc(n), a, b, c, d)
        fun i1(n: String, a: Int) = GLES30.glUniform1i(loc(n), a)
        fun m4(n: String, m: FloatArray) = GLES30.glUniformMatrix4fv(loc(n), 1, false, m, 0)
    }

    private class Target(val name: String) {
        var tex = 0; var fbo = 0; var w = 0; var h = 0

        fun ensure(width: Int, height: Int) {
            val nw = max(width, 1); val nh = max(height, 1)
            if (nw == w && nh == h && tex != 0) return
            release()
            w = nw; h = nh
            val ids = IntArray(1)
            GLES30.glGenTextures(1, ids, 0); tex = ids[0]
            GLES30.glBindTexture(GLES30.GL_TEXTURE_2D, tex)
            GLES30.glTexParameteri(GLES30.GL_TEXTURE_2D, GLES30.GL_TEXTURE_MIN_FILTER, GLES30.GL_LINEAR)
            GLES30.glTexParameteri(GLES30.GL_TEXTURE_2D, GLES30.GL_TEXTURE_MAG_FILTER, GLES30.GL_LINEAR)
            GLES30.glTexParameteri(GLES30.GL_TEXTURE_2D, GLES30.GL_TEXTURE_WRAP_S, GLES30.GL_CLAMP_TO_EDGE)
            GLES30.glTexParameteri(GLES30.GL_TEXTURE_2D, GLES30.GL_TEXTURE_WRAP_T, GLES30.GL_CLAMP_TO_EDGE)
            GLES30.glTexStorage2D(GLES30.GL_TEXTURE_2D, 1, GLES30.GL_RGBA16F, w, h)
            GLES30.glGenFramebuffers(1, ids, 0); fbo = ids[0]
            GLES30.glBindFramebuffer(GLES30.GL_FRAMEBUFFER, fbo)
            GLES30.glFramebufferTexture2D(GLES30.GL_FRAMEBUFFER, GLES30.GL_COLOR_ATTACHMENT0, GLES30.GL_TEXTURE_2D, tex, 0)
            if (GLES30.glCheckFramebufferStatus(GLES30.GL_FRAMEBUFFER) != GLES30.GL_FRAMEBUFFER_COMPLETE) {
                // FP16 targets are core in GLES 3.2, but fall back to 8-bit rather than show nothing.
                Log.w(TAG, "$name: RGBA16F not renderable, falling back to RGBA8")
                GLES30.glDeleteTextures(1, intArrayOf(tex), 0)
                GLES30.glGenTextures(1, ids, 0); tex = ids[0]
                GLES30.glBindTexture(GLES30.GL_TEXTURE_2D, tex)
                GLES30.glTexParameteri(GLES30.GL_TEXTURE_2D, GLES30.GL_TEXTURE_MIN_FILTER, GLES30.GL_LINEAR)
                GLES30.glTexParameteri(GLES30.GL_TEXTURE_2D, GLES30.GL_TEXTURE_MAG_FILTER, GLES30.GL_LINEAR)
                GLES30.glTexParameteri(GLES30.GL_TEXTURE_2D, GLES30.GL_TEXTURE_WRAP_S, GLES30.GL_CLAMP_TO_EDGE)
                GLES30.glTexParameteri(GLES30.GL_TEXTURE_2D, GLES30.GL_TEXTURE_WRAP_T, GLES30.GL_CLAMP_TO_EDGE)
                GLES30.glTexStorage2D(GLES30.GL_TEXTURE_2D, 1, GLES30.GL_RGBA8, w, h)
                GLES30.glFramebufferTexture2D(GLES30.GL_FRAMEBUFFER, GLES30.GL_COLOR_ATTACHMENT0, GLES30.GL_TEXTURE_2D, tex, 0)
            }
        }

        fun bindForDraw() {
            GLES30.glBindFramebuffer(GLES30.GL_FRAMEBUFFER, fbo)
            GLES30.glViewport(0, 0, w, h)
            // Tells a tile-based GPU not to load old contents from memory.
            GLES30.glClear(GLES30.GL_COLOR_BUFFER_BIT)
        }

        fun release() {
            if (tex != 0) GLES30.glDeleteTextures(1, intArrayOf(tex), 0)
            if (fbo != 0) GLES30.glDeleteFramebuffers(1, intArrayOf(fbo), 0)
            tex = 0; fbo = 0; w = 0; h = 0
        }
    }

    /** Geometry of one frame; must match tools/harness.py layout(). */
    data class Layout(
        val tubeX: Float, val tubeY: Float, val tubeW: Float, val tubeH: Float,
        val lines: Int, val cols: Int,
        val cMinX: Float, val cMinY: Float, val cMaxX: Float, val cMaxY: Float,
    )

    private lateinit var pLinear: Program
    private lateinit var pBeam: Program
    private lateinit var pBlur: Program
    private lateinit var pFinal: Program
    private lateinit var pBypass: Program
    private var vao = 0
    private val tA = Target("raster")
    private val tB = Target("beam")
    private val tG1 = Target("glowH")
    private val tG2 = Target("glow")
    private val tH1 = Target("haloH")
    private val tH2 = Target("halo")
    private val tOrig = Target("royaleOriginal")
    private val chains = HashMap<String, RetroShaderChain>()
    private val failedChains = HashSet<String>()

    /** Called (GL thread) if a CRT-Royale chain cannot be built on this device. */
    var onChainError: ((String) -> Unit)? = null

    fun init() {
        val vs = compile(GLES30.GL_VERTEX_SHADER, source(false, "fullscreen.vert"), "fullscreen.vert")
        pLinear = link(vs, source(true, "color_common.glsl", "pass0_linearize.frag"), "pass0")
        pBeam = link(vs, source(false, "pass1_hbeam.frag"), "pass1")
        pBlur = link(vs, source(false, "blur.frag"), "blur")
        pFinal = link(vs, source(false, "pass_final.frag"), "final")
        pBypass = link(vs, source(true, "color_common.glsl", "bypass.frag"), "bypass")
        GLES30.glDeleteShader(vs)
        val ids = IntArray(1)
        GLES30.glGenVertexArrays(1, ids, 0); vao = ids[0]
        Log.i(TAG, "GL: ${GLES30.glGetString(GLES30.GL_RENDERER)} | ${GLES30.glGetString(GLES30.GL_VERSION)}")
    }

    fun release() {
        listOf(tA, tB, tG1, tG2, tH1, tH2, tOrig).forEach { it.release() }
        chains.values.forEach { it.release() }
        chains.clear()
        listOf(pLinear, pBeam, pBlur, pFinal, pBypass).forEach { GLES30.glDeleteProgram(it.id) }
        if (vao != 0) GLES30.glDeleteVertexArrays(1, intArrayOf(vao), 0)
    }

    fun computeLayout(p: CrtPreset, outW: Int, outH: Int, videoAspect: Float): Layout {
        val tubeAspect = if (p.tube43) 4f / 3f else 16f / 9f
        var th = outH.toFloat()
        var tw = th * tubeAspect
        if (tw > outW) { tw = outW.toFloat(); th = tw / tubeAspect }
        var lines = p.lines
        if (p.snap) lines = (th / ceil(th / lines - 1e-6f)).roundToInt()   // whole pixels per scanline
        lines = lines.coerceIn(120, 1080)
        val cols = (lines * tubeAspect).roundToInt()
        var cw: Float; var ch: Float
        if (videoAspect > tubeAspect) { cw = 1f; ch = tubeAspect / videoAspect } else { cw = videoAspect / tubeAspect; ch = 1f }
        val s = 1f + p.overscan
        cw *= s; ch *= s
        return Layout((outW - tw) / 2f, (outH - th) / 2f, tw, th, lines, cols,
            0.5f - cw / 2f, 0.5f - ch / 2f, 0.5f + cw / 2f, 0.5f + ch / 2f)
    }

    /**
     * @param transfer 0 SDR, 1 PQ, 2 HLG
     */
    fun render(
        oesTex: Int, texMatrix: FloatArray, videoW: Int, videoH: Int, videoAspect: Float, transfer: Int,
        p: CrtPreset, fast: Boolean, bypass: Boolean, outW: Int, outH: Int,
    ) {
        GLES30.glBindVertexArray(vao)
        GLES30.glDisable(GLES30.GL_BLEND)
        GLES30.glDisable(GLES30.GL_DEPTH_TEST)

        if (bypass) {
            GLES30.glBindFramebuffer(GLES30.GL_FRAMEBUFFER, 0)
            GLES30.glViewport(0, 0, outW, outH)
            GLES30.glClear(GLES30.GL_COLOR_BUFFER_BIT)
            var w = outW.toFloat(); var h = w / videoAspect
            if (h > outH) { h = outH.toFloat(); w = h * videoAspect }
            GLES30.glUseProgram(pBypass.id)
            bindOes(0, oesTex); pBypass.i1("uSrc", 0)
            pBypass.m4("uTexMatrix", texMatrix)
            pBypass.f4("uContentRect", (outW - w) / 2f, (outH - h) / 2f, w, h)
            pBypass.f1("uOutGamma", p.outGamma)
            pBypass.i1("uTransfer", transfer); pBypass.f1("uCrtGamma", p.crtGamma)
            draw()
            return
        }

        if (p.isRoyale && renderRoyale(oesTex, texMatrix, videoW, videoH, videoAspect, transfer, p, fast, outW, outH)) return

        val l = computeLayout(p, outW, outH, videoAspect)
        val tubePx = l.tubeW.roundToInt().coerceAtMost(4096)
        tA.ensure(l.cols, l.lines)
        tB.ensure(tubePx, l.lines)
        tG1.ensure(l.cols / 2, l.lines / 2); tG2.ensure(l.cols / 2, l.lines / 2)
        tH1.ensure(l.cols / 8, l.lines / 8); tH2.ensure(l.cols / 8, l.lines / 8)

        // P0: decode, linearise, resample video into the CRT raster.
        tA.bindForDraw()
        GLES30.glUseProgram(pLinear.id)
        bindOes(0, oesTex); pLinear.i1("uSrc", 0)
        pLinear.m4("uTexMatrix", texMatrix)
        pLinear.f2("uOutSize", tA.w.toFloat(), tA.h.toFloat())
        pLinear.f4("uContentRect", l.cMinX, l.cMinY, l.cMaxX, l.cMaxY)
        pLinear.f2("uSrcSize", videoW.toFloat(), videoH.toFloat())
        pLinear.f1("uSaturation", p.saturation)
        pLinear.i1("uTransfer", transfer); pLinear.f1("uCrtGamma", p.crtGamma)
        pLinear.f1("uGain", 1f); pLinear.f1("uEncodeGamma", 0f)
        draw()

        // P1: horizontal beam spot + misconvergence.
        tB.bindForDraw()
        GLES30.glUseProgram(pBeam.id)
        bind2d(0, tA.tex); pBeam.i1("uSrc", 0)
        pBeam.f2("uSrcSize", tA.w.toFloat(), tA.h.toFloat())
        pBeam.f2("uOutSize", tB.w.toFloat(), tB.h.toFloat())
        pBeam.f1("uSigmaH", p.sigmaH.coerceAtLeast(0.3f))
        pBeam.f1("uConverge", if (fast) 0f else p.converge)
        draw()

        // Glow (narrow) and halation (wide) blur chain.
        blur(tA, tG1, 2f, 0f); blur(tG1, tG2, 0f, 1f)
        val halo = if (fast) tG2 else { blur(tG2, tH1, 4f, 0f); blur(tH1, tH2, 0f, 1f); tH2 }

        // Final: scanlines, mask, curvature, bloom -> window.
        GLES30.glBindFramebuffer(GLES30.GL_FRAMEBUFFER, 0)
        GLES30.glViewport(0, 0, outW, outH)
        GLES30.glClear(GLES30.GL_COLOR_BUFFER_BIT)
        GLES30.glUseProgram(pFinal.id)
        bind2d(0, tB.tex); pFinal.i1("uBeam", 0)
        bind2d(1, tG2.tex); pFinal.i1("uGlow", 1)
        bind2d(2, halo.tex); pFinal.i1("uHalo", 2)
        pFinal.f4("uTubeRect", l.tubeX, l.tubeY, l.tubeW, l.tubeH)
        pFinal.f1("uLines", l.lines.toFloat())
        pFinal.f2("uWarp", p.warpX, p.warpY)
        pFinal.f1("uCornerRadius", p.corner)
        pFinal.f1("uSigmaMin", p.sigmaMin); pFinal.f1("uSigmaMax", p.sigmaMax); pFinal.f1("uSigmaPow", p.sigmaPow)
        pFinal.i1("uMaskType", p.maskType); pFinal.f1("uMaskScale", p.maskScale)
        pFinal.f1("uMaskDark", p.maskDark); pFinal.f1("uMaskGain", p.maskGain())
        pFinal.f1("uHalation", p.halation); pFinal.f1("uDiffusion", p.diffusion)
        pFinal.f1("uBloom", p.bloom); pFinal.f1("uBloomThreshold", p.bloomThreshold)
        pFinal.f1("uBrightness", p.brightness); pFinal.f1("uVignette", p.vignette)
        pFinal.f1("uOutGamma", p.outGamma); pFinal.i1("uFast", if (fast) 1 else 0)
        draw()
    }

    /**
     * CRT-Royale path: our pass 0 turns the video into a gamma-encoded frame at CRT raster size
     * (what a RetroArch core would hand Royale), then libretro's passes run unchanged.
     * Returns false if the chain could not be built, so the caller falls back to built-in shaders.
     */
    /** Compile a Royale chain ahead of playback so the first frames don't stall. */
    fun prewarm(p: CrtPreset) {
        if (!p.isRoyale || p.chain in chains || p.chain in failedChains) return
        try {
            chains[p.chain] = RetroShaderChain(assets, p.chain).also { it.init() }
        } catch (e: RuntimeException) {
            Log.e(TAG, "CRT-Royale chain ${p.chain} failed", e)
            failedChains += p.chain
            onChainError?.invoke(e.message ?: "unknown error")
        }
    }

    private fun renderRoyale(
        oesTex: Int, texMatrix: FloatArray, videoW: Int, videoH: Int, videoAspect: Float, transfer: Int,
        p: CrtPreset, fast: Boolean, outW: Int, outH: Int,
    ): Boolean {
        val chainId = if (fast) "royale_fake_bloom" else p.chain   // thermal fallback keeps the Royale look
        if (chainId in failedChains) return false
        val chain = chains[chainId] ?: try {
            RetroShaderChain(assets, chainId).also { it.init(); chains[chainId] = it }
        } catch (e: RuntimeException) {
            Log.e(TAG, "CRT-Royale chain $chainId failed", e)
            failedChains += chainId
            onChainError?.invoke(e.message ?: "unknown error")
            return false
        }
        val l = computeLayout(p.copy(tube43 = false, overscan = 0f), outW, outH, videoAspect)

        tOrig.ensure(l.cols, l.lines)
        GLES30.glBindVertexArray(vao)
        tOrig.bindForDraw()
        GLES30.glUseProgram(pLinear.id)
        bindOes(0, oesTex); pLinear.i1("uSrc", 0)
        pLinear.m4("uTexMatrix", texMatrix)
        pLinear.f2("uOutSize", tOrig.w.toFloat(), tOrig.h.toFloat())
        pLinear.f4("uContentRect", l.cMinX, l.cMinY, l.cMaxX, l.cMaxY)
        pLinear.f2("uSrcSize", videoW.toFloat(), videoH.toFloat())
        pLinear.f1("uSaturation", 1f)
        pLinear.i1("uTransfer", transfer); pLinear.f1("uCrtGamma", p.crtGamma)
        pLinear.f1("uGain", p.brightness); pLinear.f1("uEncodeGamma", p.crtGamma)
        draw()
        GLES30.glBindTexture(GLES30.GL_TEXTURE_2D, tOrig.tex)
        chain.applyOriginalSampling()

        val params = HashMap(chain.defaultParams)
        params["geom_aspect_ratio_x"] = l.tubeW / l.tubeH
        params["geom_aspect_ratio_y"] = 1f
        params.putAll(p.chainParams)
        val vp = intArrayOf(l.tubeX.roundToInt(), l.tubeY.roundToInt(), l.tubeW.roundToInt(), l.tubeH.roundToInt())
        chain.render(tOrig.tex, tOrig.w, tOrig.h, vp, outW, outH, params)
        return true
    }

    private fun blur(src: Target, dst: Target, dx: Float, dy: Float) {
        dst.bindForDraw()
        GLES30.glUseProgram(pBlur.id)
        bind2d(0, src.tex); pBlur.i1("uSrc", 0)
        pBlur.f2("uOutSize", dst.w.toFloat(), dst.h.toFloat())
        pBlur.f2("uDir", dx / src.w, dy / src.h)
        draw()
    }

    private fun draw() = GLES30.glDrawArrays(GLES30.GL_TRIANGLES, 0, 3)

    private fun bindOes(unit: Int, tex: Int) {
        GLES30.glActiveTexture(GLES30.GL_TEXTURE0 + unit)
        GLES30.glBindTexture(GLES11Ext.GL_TEXTURE_EXTERNAL_OES, tex)
    }

    private fun bind2d(unit: Int, tex: Int) {
        GLES30.glActiveTexture(GLES30.GL_TEXTURE0 + unit)
        GLES30.glBindTexture(GLES30.GL_TEXTURE_2D, tex)
    }

    private fun source(oes: Boolean, vararg files: String): String {
        val sb = StringBuilder("#version 300 es\n")
        if (oes) sb.append("#extension GL_OES_EGL_image_external_essl3 : require\n#define EXTERNAL_OES\n")
        sb.append("precision highp float;\nprecision highp int;\n")
        for (f in files) sb.append(assets.open("shaders/$f").bufferedReader().use { it.readText() }).append('\n')
        return sb.toString()
    }

    private fun compile(type: Int, src: String, name: String): Int {
        val s = GLES30.glCreateShader(type)
        GLES30.glShaderSource(s, src)
        GLES30.glCompileShader(s)
        val ok = IntArray(1)
        GLES30.glGetShaderiv(s, GLES30.GL_COMPILE_STATUS, ok, 0)
        if (ok[0] == 0) {
            val log = GLES30.glGetShaderInfoLog(s)
            GLES30.glDeleteShader(s)
            throw RuntimeException("Shader $name failed: $log")
        }
        return s
    }

    private fun link(vs: Int, fragSrc: String, name: String): Program {
        val fs = compile(GLES30.GL_FRAGMENT_SHADER, fragSrc, name)
        val prog = GLES30.glCreateProgram()
        GLES30.glAttachShader(prog, vs)
        GLES30.glAttachShader(prog, fs)
        GLES30.glLinkProgram(prog)
        GLES30.glDeleteShader(fs)
        val ok = IntArray(1)
        GLES30.glGetProgramiv(prog, GLES30.GL_LINK_STATUS, ok, 0)
        if (ok[0] == 0) throw RuntimeException("Link $name failed: ${GLES30.glGetProgramInfoLog(prog)}")
        return Program(prog)
    }

    companion object { private const val TAG = "CrtPipeline" }
}
