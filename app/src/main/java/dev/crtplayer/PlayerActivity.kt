package dev.crtplayer

import android.app.Activity
import android.content.Intent
import android.content.SharedPreferences
import android.graphics.Color
import android.graphics.drawable.GradientDrawable
import android.opengl.GLSurfaceView
import android.os.Bundle
import android.os.Handler
import android.os.Looper
import android.os.PowerManager
import android.view.Gravity
import android.view.Surface
import android.view.View
import android.view.ViewGroup
import android.view.WindowInsets
import android.view.WindowInsetsController
import android.view.WindowManager
import android.widget.Button
import android.widget.FrameLayout
import android.widget.LinearLayout
import android.widget.ScrollView
import android.widget.SeekBar
import android.widget.Switch
import android.widget.TextView
import android.widget.Toast
import androidx.annotation.OptIn
import androidx.media3.common.AudioAttributes
import androidx.media3.common.C
import androidx.media3.common.MediaItem
import androidx.media3.common.MediaMetadata
import androidx.media3.common.MimeTypes
import androidx.media3.common.PlaybackException
import androidx.media3.common.Player
import androidx.media3.common.Tracks
import androidx.media3.common.VideoSize
import androidx.media3.common.text.CueGroup
import androidx.media3.common.util.UnstableApi
import androidx.media3.datasource.DefaultDataSource
import androidx.media3.datasource.DefaultHttpDataSource
import androidx.media3.exoplayer.DefaultLoadControl
import androidx.media3.exoplayer.DefaultRenderersFactory
import androidx.media3.exoplayer.ExoPlayer
import androidx.media3.exoplayer.source.DefaultMediaSourceFactory
import androidx.media3.ui.SubtitleView
import java.util.Locale

/**
 * Full-screen player. Media3 ExoPlayer decodes; CrtRenderer draws every frame through the
 * CRT pipeline; subtitles are drawn crisp on top (not through the CRT), like burned-in
 * text would not be.
 */
@OptIn(UnstableApi::class)
class PlayerActivity : Activity() {

    private lateinit var prefs: SharedPreferences
    private lateinit var presets: List<CrtPreset>
    private var presetIndex = 0
    private var tuning = Tuning()

    private var player: ExoPlayer? = null
    private lateinit var glView: GLSurfaceView
    private lateinit var renderer: CrtRenderer
    private lateinit var subtitleView: SubtitleView
    private lateinit var controls: LinearLayout
    private lateinit var titleText: TextView
    private lateinit var playButton: Button
    private lateinit var seekBar: SeekBar
    private lateinit var timeText: TextView
    private lateinit var presetButton: Button
    private lateinit var fxButton: Button
    private lateinit var tunePanel: ScrollView

    private var request: PlaybackRequest? = null
    private var triedHlsFallback = false
    private var warnedAudio = false
    private var userSeeking = false
    private var thermalListener: PowerManager.OnThermalStatusChangedListener? = null
    private val handler = Handler(Looper.getMainLooper())

    private val progressTick = object : Runnable {
        override fun run() {
            updateProgress()
            handler.postDelayed(this, 500)
        }
    }
    private val hideControls = Runnable { if (player?.isPlaying == true) setControlsVisible(false) }

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        prefs = getSharedPreferences("crt", MODE_PRIVATE)
        presets = CrtPreset.loadAll(this)
        presetIndex = prefs.getInt("preset", 0).coerceIn(0, presets.size - 1)
        tuning = Tuning.load(prefs)

        val req = IntentParser.parse(this, intent)
        if (req == null) {
            toast("Nothing to play")
            finish()
            return
        }
        request = req

        window.addFlags(WindowManager.LayoutParams.FLAG_KEEP_SCREEN_ON)
        window.attributes = window.attributes.apply {
            layoutInDisplayCutoutMode = WindowManager.LayoutParams.LAYOUT_IN_DISPLAY_CUTOUT_MODE_ALWAYS
        }
        window.setDecorFitsSystemWindows(false)

        buildUi()
        setupPlayer(req)
        applyPreset()
        applyScreenBrightness()
        startPlayback(req, null)
        watchThermals()
    }

    // ---------------------------------------------------------------- player

    private fun setupPlayer(req: PlaybackRequest) {
        val http = DefaultHttpDataSource.Factory()
            .setUserAgent("CrtPlayer/1.0 (Linux; Android)")
            .setAllowCrossProtocolRedirects(true)
            .setConnectTimeoutMs(20_000)
            .setReadTimeoutMs(30_000)
            .setDefaultRequestProperties(req.headers)
        val dataSourceFactory = DefaultDataSource.Factory(this, http)
        val renderersFactory = DefaultRenderersFactory(this)
            .setEnableDecoderFallback(true)
            // Picks up the optional FFmpeg audio extension if you add it (DTS/TrueHD), see README.
            .setExtensionRendererMode(DefaultRenderersFactory.EXTENSION_RENDERER_MODE_PREFER)
        val loadControl = DefaultLoadControl.Builder()
            .setBufferDurationsMs(20_000, 120_000, 2_000, 4_000)
            .build()
        val p = ExoPlayer.Builder(this, renderersFactory)
            .setMediaSourceFactory(DefaultMediaSourceFactory(dataSourceFactory))
            .setLoadControl(loadControl)
            .setAudioAttributes(
                AudioAttributes.Builder().setUsage(C.USAGE_MEDIA).setContentType(C.AUDIO_CONTENT_TYPE_MOVIE).build(),
                true,
            )
            .setHandleAudioBecomingNoisy(true)
            .setSeekBackIncrementMs(10_000)
            .setSeekForwardIncrementMs(30_000)
            .build()
        p.addListener(playerListener)
        player = p
    }

    private fun startPlayback(req: PlaybackRequest, forceMime: String?) {
        val p = player ?: return
        val builder = MediaItem.Builder().setUri(req.uri)
        (forceMime ?: req.mimeType)?.let { builder.setMimeType(it) }
        builder.setMediaMetadata(MediaMetadata.Builder().setTitle(req.title).build())
        if (req.subtitles.isNotEmpty()) {
            builder.setSubtitleConfigurations(req.subtitles.map { s ->
                MediaItem.SubtitleConfiguration.Builder(s.uri)
                    .setMimeType(IntentParser.subtitleMime(s.uri))
                    .setLabel(s.name)
                    .setSelectionFlags(if (s.selected) C.SELECTION_FLAG_DEFAULT else 0)
                    .build()
            })
        }
        titleText.text = req.title ?: ""
        p.setMediaItem(builder.build(), req.startPositionMs)
        p.prepare()
        p.playWhenReady = true
    }

    private val playerListener = object : Player.Listener {
        override fun onVideoSizeChanged(videoSize: VideoSize) {
            renderer.setVideoSize(videoSize.width, videoSize.height, videoSize.pixelWidthHeightRatio)
        }

        override fun onTracksChanged(tracks: Tracks) {
            updateVideoFormat()
            if (!warnedAudio && tracks.containsType(C.TRACK_TYPE_AUDIO) && !tracks.isTypeSupported(C.TRACK_TYPE_AUDIO)) {
                warnedAudio = true
                toast("No sound: this stream's audio format (usually DTS or TrueHD) has no decoder on this phone. Pick another stream, or see the README for the FFmpeg add-on.")
            }
        }

        override fun onCues(cueGroup: CueGroup) {
            subtitleView.setCues(cueGroup.cues)
        }

        override fun onIsPlayingChanged(isPlaying: Boolean) {
            playButton.text = if (isPlaying) "Pause" else "Play"
            if (isPlaying) scheduleHide() else setControlsVisible(true)
        }

        override fun onPlaybackStateChanged(playbackState: Int) {
            if (playbackState == Player.STATE_ENDED) {
                publishResult(true)
                finish()
            }
        }

        override fun onPlayerError(error: PlaybackException) {
            val req = request
            val p = player
            // Stream URLs without an extension that are really HLS: retry once as HLS.
            if (req != null && p != null && !triedHlsFallback && req.mimeType == null &&
                error.errorCode == PlaybackException.ERROR_CODE_PARSING_CONTAINER_UNSUPPORTED &&
                req.uri.scheme?.startsWith("http") == true
            ) {
                triedHlsFallback = true
                startPlayback(req.copy(startPositionMs = p.currentPosition.coerceAtLeast(0)), MimeTypes.APPLICATION_M3U8)
                return
            }
            setControlsVisible(true)
            toast("Playback error: ${error.errorCodeName}")
        }
    }

    private fun updateVideoFormat() {
        val f = player?.videoFormat ?: return
        renderer.transfer = when (f.colorInfo?.colorTransfer) {
            C.COLOR_TRANSFER_ST2084 -> 1
            C.COLOR_TRANSFER_HLG -> 2
            else -> 0
        }
        if (f.frameRate > 0f) setDisplayFrameRate(f.frameRate)
        glView.requestRender()
    }

    /** Lets the 60-120 Hz panel pick a rate that divides evenly into the video's (24p -> 120 Hz). */
    private fun setDisplayFrameRate(fps: Float) {
        val s = glView.holder.surface
        if (s != null && s.isValid) {
            runCatching { s.setFrameRate(fps, Surface.FRAME_RATE_COMPATIBILITY_FIXED_SOURCE) }
        }
    }

    // ---------------------------------------------------------------- Stremio / MX / VLC result

    private fun publishResult(completed: Boolean) {
        val p = player ?: return
        val pos = p.currentPosition.coerceAtLeast(0)
        val dur = p.duration.takeIf { it > 0 } ?: 0L
        val data = Intent("com.mxtech.intent.result.VIEW").apply {
            putExtra("position", pos.toInt())                       // MX Player API
            putExtra("duration", dur.toInt())
            putExtra("end_by", if (completed) "playback_completion" else "user")
            putExtra("extra_position", pos)                         // VLC API
            putExtra("extra_duration", dur)
        }
        setResult(RESULT_OK, data)
    }

    // ---------------------------------------------------------------- CRT settings

    private fun applyPreset() {
        val base = presets[presetIndex]
        renderer.preset = tuning.apply(base)
        presetButton.text = base.shortName
        glView.requestRender()
    }

    private fun applyScreenBrightness() {
        window.attributes = window.attributes.apply {
            screenBrightness = if (tuning.maxScreenBrightness) 1f
            else WindowManager.LayoutParams.BRIGHTNESS_OVERRIDE_NONE
        }
    }

    private fun updateTuning(t: Tuning) {
        tuning = t
        t.save(prefs)
        applyPreset()
        applyScreenBrightness()
    }

    private fun watchThermals() {
        val pm = getSystemService(PowerManager::class.java) ?: return
        val l = PowerManager.OnThermalStatusChangedListener { status -> onThermalStatus(status) }
        pm.addThermalStatusListener(mainExecutor, l)
        thermalListener = l
        onThermalStatus(pm.currentThermalStatus)
    }

    private fun onThermalStatus(status: Int) {
        val wasFast = renderer.thermalFast
        if (status >= PowerManager.THERMAL_STATUS_MODERATE) renderer.thermalFast = true
        else if (status <= PowerManager.THERMAL_STATUS_LIGHT) renderer.thermalFast = false
        if (renderer.thermalFast != wasFast) {
            glView.requestRender()
            toast(if (renderer.thermalFast) "Phone is warm: CRT switched to lite mode" else "CRT back to full quality")
        }
    }

    // ---------------------------------------------------------------- UI

    private fun buildUi() {
        val root = FrameLayout(this).apply { setBackgroundColor(Color.BLACK) }

        glView = GLSurfaceView(this)
        glView.setEGLContextClientVersion(3)
        glView.setEGLConfigChooser(8, 8, 8, 8, 0, 0)
        glView.preserveEGLContextOnPause = true
        renderer = CrtRenderer(
            glView,
            { CrtPipeline(assets) },
            { surface -> player?.setVideoSurface(surface) },
            { msg -> toast("CRT shader failed, showing plain video: $msg"); renderer.bypass = true },
            { msg -> toast(msg) },
        )
        glView.setRenderer(renderer)
        glView.renderMode = GLSurfaceView.RENDERMODE_WHEN_DIRTY
        glView.setOnClickListener { setControlsVisible(controls.visibility != View.VISIBLE) }
        root.addView(glView, FrameLayout.LayoutParams(MATCH, MATCH))

        subtitleView = SubtitleView(this).apply {
            setUserDefaultStyle()
            setUserDefaultTextSize()
            setBottomPaddingFraction(0.06f)
        }
        root.addView(subtitleView, FrameLayout.LayoutParams(MATCH, MATCH))

        titleText = TextView(this).apply {
            setTextColor(Color.WHITE); textSize = 16f; maxLines = 1
            setPadding(dp(28), dp(16), dp(28), dp(16))
            background = GradientDrawable(GradientDrawable.Orientation.TOP_BOTTOM, intArrayOf(0xAA000000.toInt(), 0))
        }

        timeText = TextView(this).apply { setTextColor(Color.WHITE); textSize = 13f; text = "0:00 / 0:00" }
        seekBar = SeekBar(this).apply {
            max = 1000
            setOnSeekBarChangeListener(object : SeekBar.OnSeekBarChangeListener {
                override fun onProgressChanged(sb: SeekBar, progress: Int, fromUser: Boolean) {}
                override fun onStartTrackingTouch(sb: SeekBar) { userSeeking = true; handler.removeCallbacks(hideControls) }
                override fun onStopTrackingTouch(sb: SeekBar) {
                    userSeeking = false
                    val p = player ?: return
                    if (p.duration > 0) p.seekTo(p.duration * sb.progress / 1000)
                    scheduleHide()
                }
            })
        }
        val seekRow = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL; gravity = Gravity.CENTER_VERTICAL
            addView(timeText, LinearLayout.LayoutParams(WRAP, WRAP))
            addView(seekBar, LinearLayout.LayoutParams(0, WRAP, 1f))
        }

        playButton = button("Pause") { player?.let { if (it.isPlaying) it.pause() else it.play() } }
        presetButton = button("Preset") {
            presetIndex = (presetIndex + 1) % presets.size
            prefs.edit().putInt("preset", presetIndex).apply()
            applyPreset()
            toast(presets[presetIndex].name)
        }
        fxButton = button("CRT: on") {
            renderer.bypass = !renderer.bypass
            fxButton.text = if (renderer.bypass) "CRT: off" else "CRT: on"
            glView.requestRender()
        }
        val buttonRow = LinearLayout(this).apply {
            orientation = LinearLayout.HORIZONTAL; gravity = Gravity.CENTER_VERTICAL
            addView(playButton)
            addView(button("-10s") { player?.seekBack() })
            addView(button("+30s") { player?.seekForward() })
            addView(View(context), LinearLayout.LayoutParams(0, 1, 1f))
            addView(presetButton)
            addView(fxButton)
            addView(button("Tune") { tunePanel.visibility = if (tunePanel.visibility == View.VISIBLE) View.GONE else View.VISIBLE })
        }

        controls = LinearLayout(this).apply {
            orientation = LinearLayout.VERTICAL
            setPadding(dp(28), dp(8), dp(28), dp(12))
            background = GradientDrawable(GradientDrawable.Orientation.BOTTOM_TOP, intArrayOf(0xCC000000.toInt(), 0))
            addView(seekRow); addView(buttonRow)
        }
        root.addView(titleText, FrameLayout.LayoutParams(MATCH, WRAP, Gravity.TOP))
        root.addView(controls, FrameLayout.LayoutParams(MATCH, WRAP, Gravity.BOTTOM))

        tunePanel = ScrollView(this).apply {
            visibility = View.GONE
            setBackgroundColor(0xE0101418.toInt())
            addView(buildTuneContent())
        }
        root.addView(tunePanel, FrameLayout.LayoutParams(dp(340), MATCH, Gravity.END))

        setContentView(root)
    }

    private fun buildTuneContent(): View {
        val col = LinearLayout(this).apply { orientation = LinearLayout.VERTICAL; setPadding(dp(16), dp(16), dp(16), dp(16)) }
        fun header(t: String) = col.addView(TextView(this).apply { text = t; setTextColor(0xFF39D98A.toInt()); textSize = 15f; setPadding(0, dp(8), 0, dp(4)) })
        fun slider(label: String, max: Int, start: Int, fmt: (Int) -> String, onChange: (Int) -> Unit) {
            val lbl = TextView(this).apply { setTextColor(Color.WHITE); textSize = 13f; text = "$label: ${fmt(start)}" }
            val sb = SeekBar(this).apply {
                this.max = max; progress = start
                setOnSeekBarChangeListener(object : SeekBar.OnSeekBarChangeListener {
                    override fun onProgressChanged(s: SeekBar, v: Int, fromUser: Boolean) {
                        lbl.text = "$label: ${fmt(v)}"
                        if (fromUser) onChange(v)
                    }
                    override fun onStartTrackingTouch(s: SeekBar) {}
                    override fun onStopTrackingTouch(s: SeekBar) {}
                })
            }
            col.addView(lbl); col.addView(sb)
        }
        val base = presets[presetIndex]
        header("CRT tuning (applies to every preset)")

        val lineChoices = intArrayOf(0, 240, 288, 360, 480, 540)
        slider("Scanlines", lineChoices.size - 1, lineChoices.indexOf(tuning.linesOverride).coerceAtLeast(0),
            { if (lineChoices[it] == 0) "preset" else "~${lineChoices[it]} (snapped to whole pixels)" }) {
            updateTuning(tuning.copy(linesOverride = lineChoices[it]))
        }
        val maskStart = ((if (tuning.maskStrength >= 0f) tuning.maskStrength else 1f - base.maskDark) * 100).toInt()
        slider("Mask strength (built-in presets)", 100, maskStart, { "$it%" }) { updateTuning(tuning.copy(maskStrength = it / 100f)) }
        slider("Mask size", 3, tuning.maskSize, { if (it == 0) "preset" else "$it px per stripe" }) {
            updateTuning(tuning.copy(maskSize = it))
        }
        slider("Curvature", 200, (tuning.curvature * 100).toInt(), { "$it%" }) { updateTuning(tuning.copy(curvature = it / 100f)) }
        slider("Glow / bloom", 200, (tuning.glow * 100).toInt(), { "$it%" }) { updateTuning(tuning.copy(glow = it / 100f)) }
        slider("Brightness", 100, ((tuning.brightness - 0.5f) * 100).toInt(), { "${it + 50}%" }) {
            updateTuning(tuning.copy(brightness = 0.5f + it / 100f))
        }
        col.addView(Switch(this).apply {
            text = "Max screen brightness while playing (offsets mask dimming)"
            setTextColor(Color.WHITE)
            isChecked = tuning.maxScreenBrightness
            setOnCheckedChangeListener { _, on -> updateTuning(tuning.copy(maxScreenBrightness = on)) }
        })
        col.addView(button("Reset tuning") {
            updateTuning(Tuning())
            tunePanel.removeAllViews()
            tunePanel.addView(buildTuneContent())
        })
        return col
    }

    private fun button(text: String, onClick: () -> Unit) = Button(this).apply {
        this.text = text
        isAllCaps = false
        textSize = 13f
        setOnClickListener { onClick(); scheduleHide() }
    }

    private fun setControlsVisible(visible: Boolean) {
        val v = if (visible) View.VISIBLE else View.GONE
        controls.visibility = v
        titleText.visibility = v
        if (!visible) tunePanel.visibility = View.GONE
        if (visible) scheduleHide()
    }

    private fun scheduleHide() {
        handler.removeCallbacks(hideControls)
        if (tunePanel.visibility != View.VISIBLE) handler.postDelayed(hideControls, 4000)
    }

    private fun updateProgress() {
        val p = player ?: return
        val dur = p.duration
        val pos = p.currentPosition
        if (dur > 0 && !userSeeking) seekBar.progress = (pos * 1000 / dur).toInt()
        timeText.text = "${fmtTime(pos)} / ${if (dur > 0) fmtTime(dur) else "--:--"}  "
        publishResult(false)
    }

    private fun fmtTime(ms: Long): String {
        val s = (ms / 1000).coerceAtLeast(0)
        return if (s >= 3600) String.format(Locale.US, "%d:%02d:%02d", s / 3600, (s / 60) % 60, s % 60)
        else String.format(Locale.US, "%d:%02d", s / 60, s % 60)
    }

    private fun hideSystemUi() {
        window.insetsController?.let {
            it.hide(WindowInsets.Type.systemBars())
            it.systemBarsBehavior = WindowInsetsController.BEHAVIOR_SHOW_TRANSIENT_BARS_BY_SWIPE
        }
    }

    // ---------------------------------------------------------------- lifecycle

    override fun onWindowFocusChanged(hasFocus: Boolean) {
        super.onWindowFocusChanged(hasFocus)
        if (hasFocus) hideSystemUi()
    }

    override fun onStart() {
        super.onStart()
        if (request != null) handler.post(progressTick)
    }

    override fun onResume() {
        super.onResume()
        if (request == null) return
        glView.onResume()
        hideSystemUi()
    }

    override fun onPause() {
        if (request != null) {
            publishResult(false)
            player?.pause()
            glView.onPause()
        }
        super.onPause()
    }

    override fun onStop() {
        handler.removeCallbacks(progressTick)
        super.onStop()
    }

    override fun onDestroy() {
        handler.removeCallbacksAndMessages(null)
        thermalListener?.let { getSystemService(PowerManager::class.java)?.removeThermalStatusListener(it) }
        player?.release()
        player = null
        if (request != null) renderer.releaseSurfaces()
        super.onDestroy()
    }

    private fun toast(msg: String) = Toast.makeText(this, msg, Toast.LENGTH_LONG).show()
    private fun dp(v: Int) = (v * resources.displayMetrics.density).toInt()

    companion object {
        private const val MATCH = ViewGroup.LayoutParams.MATCH_PARENT
        private const val WRAP = ViewGroup.LayoutParams.WRAP_CONTENT
    }
}
