package dev.crtplayer

import android.content.Context
import android.content.SharedPreferences
import org.json.JSONObject

/** One CRT look. Values come from assets/presets.json (shared with the desktop shader harness). */
data class CrtPreset(
    val id: String,
    val name: String,
    val lines: Int,
    val tube43: Boolean,
    val overscan: Float,
    val crtGamma: Float,
    val outGamma: Float,
    val saturation: Float,
    val sigmaH: Float,
    val converge: Float,
    val sigmaMin: Float,
    val sigmaMax: Float,
    val sigmaPow: Float,
    val warpX: Float,
    val warpY: Float,
    val corner: Float,
    val maskType: Int,
    val maskScale: Float,
    val maskDark: Float,
    val maskComp: Float,
    val halation: Float,
    val diffusion: Float,
    val bloom: Float,
    val bloomThreshold: Float,
    val brightness: Float,
    val vignette: Float,
    val fast: Boolean,
    val snap: Boolean,
) {
    /** Average light the phosphor mask lets through; used to compensate brightness. */
    fun maskMean(): Float = when (maskType) {
        0, 2 -> (1f + 2f * maskDark) / 3f
        1 -> (1f + 2f * maskDark) / 3f * (0.75f + 0.25f * maskDark)
        3 -> (1f + maskDark) / 2f
        else -> 1f
    }

    fun maskGain(): Float = 1f + (1f / maskMean() - 1f) * maskComp

    companion object {
        fun loadAll(context: Context): List<CrtPreset> {
            val text = context.assets.open("presets.json").bufferedReader().use { it.readText() }
            val arr = JSONObject(text).getJSONArray("presets")
            return (0 until arr.length()).map { i ->
                val o = arr.getJSONObject(i)
                fun f(k: String) = o.getDouble(k).toFloat()
                CrtPreset(
                    id = o.getString("id"), name = o.getString("name"),
                    lines = o.getInt("lines"), tube43 = o.optBoolean("tube43", false),
                    overscan = o.optDouble("overscan", 0.0).toFloat(),
                    crtGamma = f("crtGamma"), outGamma = f("outGamma"), saturation = f("saturation"),
                    sigmaH = f("sigmaH"), converge = f("converge"),
                    sigmaMin = f("sigmaMin"), sigmaMax = f("sigmaMax"), sigmaPow = f("sigmaPow"),
                    warpX = f("warpX"), warpY = f("warpY"), corner = f("corner"),
                    maskType = o.getInt("maskType"), maskScale = f("maskScale"),
                    maskDark = f("maskDark"), maskComp = f("maskComp"),
                    halation = f("halation"), diffusion = f("diffusion"),
                    bloom = f("bloom"), bloomThreshold = f("bloomThreshold"),
                    brightness = f("brightness"), vignette = f("vignette"),
                    fast = o.optBoolean("fast", false), snap = o.optBoolean("snap", true),
                )
            }
        }
    }
}

/** User adjustments layered on top of the selected preset (persisted). */
data class Tuning(
    val linesOverride: Int = 0,        // 0 = use preset
    val maskStrength: Float = -1f,     // -1 = use preset; else 0..1 (1 = real CRT, fully dark gaps)
    val maskSize: Int = 0,             // 0 = preset, else display px per phosphor stripe
    val curvature: Float = 1f,         // multiplier
    val glow: Float = 1f,              // multiplier for halation / diffusion / bloom
    val brightness: Float = 1f,        // multiplier
    val maxScreenBrightness: Boolean = true,
) {
    fun apply(p: CrtPreset): CrtPreset = p.copy(
        lines = if (linesOverride > 0) linesOverride else p.lines,
        maskDark = if (maskStrength >= 0f) 1f - maskStrength else p.maskDark,
        maskScale = if (maskSize > 0) maskSize.toFloat() else p.maskScale,
        warpX = p.warpX * curvature, warpY = p.warpY * curvature, corner = p.corner * curvature.coerceAtMost(1.5f),
        halation = (p.halation * glow).coerceAtMost(0.5f),
        diffusion = (p.diffusion * glow).coerceAtMost(0.5f),
        bloom = p.bloom * glow,
        brightness = p.brightness * brightness,
    )

    fun save(prefs: SharedPreferences) = prefs.edit()
        .putInt("t_lines", linesOverride).putFloat("t_mask", maskStrength).putInt("t_masksize", maskSize)
        .putFloat("t_curv", curvature).putFloat("t_glow", glow).putFloat("t_bright", brightness)
        .putBoolean("t_maxbright", maxScreenBrightness).apply()

    companion object {
        fun load(prefs: SharedPreferences) = Tuning(
            prefs.getInt("t_lines", 0), prefs.getFloat("t_mask", -1f), prefs.getInt("t_masksize", 0),
            prefs.getFloat("t_curv", 1f), prefs.getFloat("t_glow", 1f), prefs.getFloat("t_bright", 1f),
            prefs.getBoolean("t_maxbright", true),
        )
    }
}
