package dev.crtplayer

import android.content.Context
import android.content.SharedPreferences
import org.json.JSONObject

/**
 * One CRT look. Values come from assets/presets.json (shared with the desktop shader harness).
 * engine = "builtin" uses CrtPipeline's own shaders; engine = "royale" runs libretro's
 * CRT-Royale passes through RetroShaderChain, with [chainParams] overriding Royale's defaults.
 */
data class CrtPreset(
    val id: String,
    val name: String,
    val shortName: String,
    val engine: String,
    val chain: String,
    val chainParams: Map<String, Float>,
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
    val isRoyale get() = engine == "royale"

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
                // Defaults = the Trinitron preset, so Royale entries only list what they need.
                fun f(k: String, d: Double) = o.optDouble(k, d).toFloat()
                val cp = LinkedHashMap<String, Float>()
                o.optJSONObject("chainParams")?.let { j -> for (k in j.keys()) cp[k] = j.getDouble(k).toFloat() }
                CrtPreset(
                    id = o.getString("id"), name = o.getString("name"),
                    shortName = o.optString("short", o.getString("name").substringBefore(" (")),
                    engine = o.optString("engine", "builtin"), chain = o.optString("chain", ""), chainParams = cp,
                    lines = o.optInt("lines", 480), tube43 = o.optBoolean("tube43", false),
                    overscan = f("overscan", 0.0),
                    crtGamma = f("crtGamma", 2.4), outGamma = f("outGamma", 2.2), saturation = f("saturation", 1.05),
                    sigmaH = f("sigmaH", 0.55), converge = f("converge", 0.12),
                    sigmaMin = f("sigmaMin", 0.06), sigmaMax = f("sigmaMax", 0.34), sigmaPow = f("sigmaPow", 0.55),
                    warpX = f("warpX", 0.025), warpY = f("warpY", 0.035), corner = f("corner", 0.025),
                    maskType = o.optInt("maskType", 0), maskScale = f("maskScale", 1.0),
                    maskDark = f("maskDark", 0.10), maskComp = f("maskComp", 0.85),
                    halation = f("halation", 0.07), diffusion = f("diffusion", 0.06),
                    bloom = f("bloom", 0.30), bloomThreshold = f("bloomThreshold", 0.25),
                    brightness = f("brightness", 1.10), vignette = f("vignette", 0.25),
                    fast = o.optBoolean("fast", false), snap = o.optBoolean("snap", true),
                )
            }
        }
    }
}

/** User adjustments layered on top of the selected preset (persisted). */
data class Tuning(
    val linesOverride: Int = 0,        // 0 = use preset
    val maskStrength: Float = -1f,     // -1 = use preset; else 0..1 (built-in presets only)
    val maskSize: Int = 0,             // 0 = preset, else display px per phosphor stripe
    val curvature: Float = 1f,         // multiplier
    val glow: Float = 1f,              // multiplier for halation / diffusion / bloom
    val brightness: Float = 1f,        // multiplier
    val maxScreenBrightness: Boolean = true,
) {
    fun apply(p: CrtPreset): CrtPreset {
        val base = p.copy(
            lines = if (linesOverride > 0) linesOverride else p.lines,
            brightness = p.brightness * brightness,
        )
        if (p.isRoyale) {
            // Map the same sliders onto CRT-Royale's own shader parameters.
            val cp = LinkedHashMap(p.chainParams)
            val curvedMode = cp["geom_mode_runtime"] ?: 0f
            if (curvedMode > 0f) {
                if (curvature < 0.05f) cp["geom_mode_runtime"] = 0f
                else cp["geom_radius"] = (cp["geom_radius"] ?: 2f) / curvature
            }
            cp["diffusion_weight"] = ((cp["diffusion_weight"] ?: 0.075f) * glow).coerceIn(0f, 1f)
            cp["halation_weight"] = ((cp["halation_weight"] ?: 0f) + (glow - 1f).coerceAtLeast(0f) * 0.1f).coerceIn(0f, 1f)
            if (maskSize > 0) cp["mask_triad_size_desired"] = 3f * maskSize
            return base.copy(chainParams = cp)
        }
        return base.copy(
            maskDark = if (maskStrength >= 0f) 1f - maskStrength else p.maskDark,
            maskScale = if (maskSize > 0) maskSize.toFloat() else p.maskScale,
            warpX = p.warpX * curvature, warpY = p.warpY * curvature, corner = p.corner * curvature.coerceAtMost(1.5f),
            halation = (p.halation * glow).coerceAtMost(0.5f),
            diffusion = (p.diffusion * glow).coerceAtMost(0.5f),
            bloom = p.bloom * glow,
        )
    }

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
