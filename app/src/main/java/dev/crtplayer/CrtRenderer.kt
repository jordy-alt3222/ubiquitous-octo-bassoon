package dev.crtplayer

import android.graphics.SurfaceTexture
import android.opengl.EGL14
import android.opengl.EGLExt
import android.opengl.GLES11Ext
import android.opengl.GLES30
import android.opengl.GLSurfaceView
import android.util.Log
import android.view.Surface
import java.util.concurrent.atomic.AtomicInteger
import javax.microedition.khronos.egl.EGLConfig
import javax.microedition.khronos.opengles.GL10

/**
 * Zero-copy video path: ExoPlayer decodes (hardware MediaCodec) into a SurfaceTexture whose
 * buffers are sampled directly as a GL_TEXTURE_EXTERNAL_OES - no CPU copies, no YUV upload.
 *
 * Frame pacing: we draw once per decoded frame (RENDERMODE_WHEN_DIRTY), never on a timer,
 * so the GPU idles between film frames. Each decoded frame carries ExoPlayer's vsync-aligned
 * release time; we pass it on with eglPresentationTimeANDROID so SurfaceFlinger shows the
 * CRT-processed frame on exactly the vsync ExoPlayer chose. Combined with
 * Surface.setFrameRate (in PlayerActivity) that gives even 24p cadence on the 120 Hz panel.
 */
class CrtRenderer(
    private val view: GLSurfaceView,
    private val pipelineFactory: () -> CrtPipeline,
    private val onVideoSurface: (Surface) -> Unit,
    private val onError: (String) -> Unit,
    private val onNotice: (String) -> Unit,
) : GLSurfaceView.Renderer, SurfaceTexture.OnFrameAvailableListener {

    @Volatile var preset: CrtPreset? = null
    @Volatile var bypass = false
    @Volatile var thermalFast = false
    @Volatile var transfer = 0               // 0 SDR, 1 PQ, 2 HLG
    @Volatile private var videoW = 0
    @Volatile private var videoH = 0
    @Volatile private var videoAspect = 16f / 9f

    private var pipeline: CrtPipeline? = null
    private var surfaceTexture: SurfaceTexture? = null
    private var videoSurface: Surface? = null
    private var oesTex = 0
    private var outW = 1
    private var outH = 1
    private var hasFrame = false
    private val pendingFrames = AtomicInteger(0)
    private val texMatrix = FloatArray(16)
    private var failed = false

    fun setVideoSize(width: Int, height: Int, pixelAspect: Float) {
        if (width <= 0 || height <= 0) return
        videoW = width; videoH = height
        videoAspect = width * (if (pixelAspect > 0f) pixelAspect else 1f) / height
        view.requestRender()
    }

    override fun onSurfaceCreated(unused: GL10?, config: EGLConfig?) {
        try {
            pipeline?.let { /* context was lost; old GL objects are already gone */ }
            pipeline = pipelineFactory().also { pipe ->
                pipe.init()
                pipe.onChainError = { msg ->
                    view.post { onNotice("CRT-Royale couldn't start on this phone, using the built-in CRT shader instead. ($msg)") }
                }
                preset?.let { pipe.prewarm(it) }
            }
            failed = false
        } catch (e: RuntimeException) {
            Log.e(TAG, "pipeline init failed", e)
            failed = true
            view.post { onError(e.message ?: "Shader error") }
        }
        val ids = IntArray(1)
        GLES30.glGenTextures(1, ids, 0)
        oesTex = ids[0]
        GLES30.glBindTexture(GLES11Ext.GL_TEXTURE_EXTERNAL_OES, oesTex)
        GLES30.glTexParameteri(GLES11Ext.GL_TEXTURE_EXTERNAL_OES, GLES30.GL_TEXTURE_MIN_FILTER, GLES30.GL_LINEAR)
        GLES30.glTexParameteri(GLES11Ext.GL_TEXTURE_EXTERNAL_OES, GLES30.GL_TEXTURE_MAG_FILTER, GLES30.GL_LINEAR)
        GLES30.glTexParameteri(GLES11Ext.GL_TEXTURE_EXTERNAL_OES, GLES30.GL_TEXTURE_WRAP_S, GLES30.GL_CLAMP_TO_EDGE)
        GLES30.glTexParameteri(GLES11Ext.GL_TEXTURE_EXTERNAL_OES, GLES30.GL_TEXTURE_WRAP_T, GLES30.GL_CLAMP_TO_EDGE)

        val oldSt = surfaceTexture
        val oldSurface = videoSurface
        val st = SurfaceTexture(oesTex)
        st.setOnFrameAvailableListener(this)
        val surface = Surface(st)
        surfaceTexture = st
        videoSurface = surface
        pendingFrames.set(0)
        hasFrame = false
        view.post {
            onVideoSurface(surface)
            oldSurface?.release()
            oldSt?.release()
        }
    }

    override fun onSurfaceChanged(unused: GL10?, width: Int, height: Int) {
        outW = width; outH = height
    }

    override fun onFrameAvailable(st: SurfaceTexture) {
        pendingFrames.incrementAndGet()
        view.requestRender()
    }

    override fun onDrawFrame(unused: GL10?) {
        val st = surfaceTexture ?: return
        var latched = false
        if (pendingFrames.get() > 0) {
            pendingFrames.decrementAndGet()
            try {
                st.updateTexImage()
                st.getTransformMatrix(texMatrix)
                hasFrame = true
                latched = true
            } catch (e: RuntimeException) {
                Log.w(TAG, "updateTexImage failed", e)
            }
            if (pendingFrames.get() > 0) view.requestRender()   // one draw per decoded frame
        }

        val p = preset
        val pipe = pipeline
        if (!hasFrame || p == null || pipe == null || failed || videoW == 0) {
            GLES30.glBindFramebuffer(GLES30.GL_FRAMEBUFFER, 0)
            GLES30.glClearColor(0f, 0f, 0f, 1f)
            GLES30.glClear(GLES30.GL_COLOR_BUFFER_BIT)
            return
        }

        if (latched) schedulePresentation(st.timestamp)
        pipe.render(oesTex, texMatrix, videoW, videoH, videoAspect, transfer, p,
            fast = p.fast || thermalFast, bypass = bypass, outW = outW, outH = outH)
    }

    /** Forward ExoPlayer's chosen display time for this frame to SurfaceFlinger. */
    private fun schedulePresentation(frameTimeNs: Long) {
        val now = System.nanoTime()
        // Only trust timestamps that look like vsync-aligned release times in the nanoTime base.
        if (frameTimeNs <= 0 || frameTimeNs < now - 20_000_000L || frameTimeNs > now + 100_000_000L) return
        val display = EGL14.eglGetCurrentDisplay()
        val surface = EGL14.eglGetCurrentSurface(EGL14.EGL_DRAW)
        if (display != EGL14.EGL_NO_DISPLAY && surface != EGL14.EGL_NO_SURFACE) {
            EGLExt.eglPresentationTimeANDROID(display, surface, frameTimeNs)
        }
    }

    /**
     * Main thread, on destroy. GL objects are freed with the EGL context when the view
     * detaches; only the Java-side SurfaceTexture/Surface need explicit release.
     */
    fun releaseSurfaces() {
        surfaceTexture?.setOnFrameAvailableListener(null)
        surfaceTexture?.release()
        surfaceTexture = null
        videoSurface?.release()
        videoSurface = null
    }

    companion object { private const val TAG = "CrtRenderer" }
}
