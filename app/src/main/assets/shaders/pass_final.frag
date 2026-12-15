// FINAL PASS - the only pass that runs at full display resolution.
// Combines what crt-royale spreads across its last six passes:
//   vertical beam (scanlines)  ->  halation  ->  phosphor mask  ->  diffusion/bloom
//   -> curvature (computed analytically, no re-sampling of a flat image) -> encode.
//
// Beam model (after crt-royale): each scanline is a Gaussian whose width grows with
// the brightness of each colour channel (bright lines bloom fat, dark lines go thin),
// and whose energy is conserved, so scanlines do not simply darken the picture.
// We integrate the Gaussian over each output pixel's vertical footprint (erf), which is
// what keeps scanlines free of moire under curvature on a 1080-line panel.
//
// Licence: GPL-3.0-or-later. Algorithms derived from crt-royale (TroggleMonkey,
// GPL-2.0-or-later); shadow-mask pattern after Timothy Lottes' public-domain CRT shader;
// barrel warp after crt-lottes / crt-geom.

uniform sampler2D uBeam;      // pass 1: (tube width px) x (lines), linear
uniform sampler2D uGlow;      // narrow blur of the picture, linear
uniform sampler2D uHalo;      // wide blur of the picture, linear

uniform vec4  uTubeRect;      // x, y, width, height of the tube on screen (px)
uniform float uLines;         // virtual scanline count
uniform vec2  uWarp;          // barrel curvature (x, y)
uniform float uCornerRadius;  // fraction of tube height
uniform float uSigmaMin;      // beam sigma for black (in line spacings)
uniform float uSigmaMax;      // beam sigma for full white
uniform float uSigmaPow;      // how quickly sigma grows with brightness
uniform int   uMaskType;      // 0 aperture grille RGB, 1 slot mask, 2 shadow mask, 3 grille magenta/green, 4 none
uniform float uMaskScale;     // display pixels per phosphor stripe
uniform float uMaskDark;      // light transmitted by the "off" phosphors (0 = real CRT, 1 = no mask)
uniform float uMaskGain;      // brightness compensation for light the mask removes
uniform float uHalation;
uniform float uDiffusion;
uniform float uBloom;
uniform float uBloomThreshold;
uniform float uBrightness;
uniform float uVignette;
uniform float uOutGamma;      // display gamma (2.2 for the Pixel's sRGB panel mode)
uniform int   uFast;          // 1 = thermal fallback: no erf integration, no halation
out vec4 fragColor;

// --- beam ------------------------------------------------------------------------
vec3 erf3(vec3 x) {           // Winitzki approximation, max error ~1e-4
    const float a = 0.147;
    vec3 x2 = x * x;
    vec3 t = x2 * (1.27323954 + a * x2) / (1.0 + a * x2);
    return sign(x) * sqrt(1.0 - exp(-t));
}

vec3 beamSigma(vec3 c) {
    return mix(vec3(uSigmaMin), vec3(uSigmaMax), pow(clamp(c, 0.0, 1.0), vec3(uSigmaPow)));
}

// Average of an energy-normalised Gaussian over [d-h, d+h] (units: line spacings).
vec3 beamWeight(float d, vec3 sigma, float h) {
    if (uFast == 1) {
        vec3 z = d / sigma;
        return exp(-0.5 * z * z) / (sigma * 2.50662827);
    }
    vec3 k = 1.0 / (sigma * 1.41421356);
    return 0.5 * (erf3((d + h) * k) - erf3((d - h) * k)) / (2.0 * h);
}

// --- phosphor mask (screen space, so it never moires against the curvature) -------
vec3 grille(vec2 px, float s, float dark) {
    float i = mod(floor(px.x / s), 3.0);
    return vec3(i < 0.5 ? 1.0 : dark, (i > 0.5 && i < 1.5) ? 1.0 : dark, i > 1.5 ? 1.0 : dark);
}

vec3 phosphorMask(vec2 px) {
    float s = uMaskScale;
    float dark = uMaskDark;
    if (uMaskType == 0) return grille(px, s, dark);
    if (uMaskType == 1) {                         // slot mask: grille + staggered slot gaps
        vec3 m = grille(px, s, dark);
        float period = 4.0 * s;
        float triad = floor(px.x / (3.0 * s));
        float y = px.y + mod(triad, 2.0) * period * 0.5;
        return mod(y, period) < s ? m * dark : m;
    }
    if (uMaskType == 2) {                         // shadow (dot-triad) mask, Lottes-style
        vec2 p = floor(px / s);
        float x = fract((p.x + floor(p.y * 0.5) * 3.0) / 6.0);
        return vec3(x < 0.333 ? 1.0 : dark, (x >= 0.333 && x < 0.666) ? 1.0 : dark, x >= 0.666 ? 1.0 : dark);
    }
    if (uMaskType == 3) {                         // magenta/green 2-stripe grille
        float i = mod(floor(px.x / s), 2.0);
        return i < 0.5 ? vec3(1.0, dark, 1.0) : vec3(dark, 1.0, dark);
    }
    return vec3(1.0);
}

vec3 softClip(vec3 x) {       // keeps hue in highlights instead of hard clipping
    const float k = 0.8;
    vec3 over = max(x - k, 0.0);
    return min(x, vec3(k)) + (1.0 - k) * (1.0 - exp(-over / (1.0 - k)));
}

float hash12(vec2 p) {
    vec3 p3 = fract(vec3(p.xyx) * 0.1031);
    p3 += dot(p3, p3.yzx + 33.33);
    return fract((p3.x + p3.y) * p3.z);
}

void main() {
    vec2 frag = gl_FragCoord.xy;
    vec2 p = (frag - uTubeRect.xy) / uTubeRect.zw;     // 0..1 across the tube's bounding box
    if (p.x < -0.01 || p.y < -0.01 || p.x > 1.01 || p.y > 1.01) {
        fragColor = vec4(0.0, 0.0, 0.0, 1.0);
        return;
    }

    // Barrel curvature: centre stays put, corners pull in.
    vec2 q = p * 2.0 - 1.0;
    q *= vec2(1.0 + q.y * q.y * uWarp.x, 1.0 + q.x * q.x * uWarp.y);
    vec2 t = q * 0.5 + 0.5;

    // Rounded, anti-aliased tube edge.
    vec2 pp = (t - 0.5) * uTubeRect.zw;
    vec2 halfSize = 0.5 * uTubeRect.zw;
    float r = uCornerRadius * uTubeRect.w;
    float dEdge = length(max(abs(pp) - halfSize + r, 0.0)) + min(max(abs(pp).x - halfSize.x + r, abs(pp).y - halfSize.y + r), 0.0) - r;
    float edgeAlpha = clamp(0.5 - dEdge / max(fwidth(dEdge), 1e-4), 0.0, 1.0);
    if (edgeAlpha <= 0.0) {
        fragColor = vec4(0.0, 0.0, 0.0, 1.0);
        return;
    }
    vec2 tc = clamp(t, 0.0, 1.0);

    // Vertical beam: the two nearest scanlines, energy-normalised and pixel-integrated.
    float yl = tc.y * uLines - 0.5;
    float l0 = floor(yl);
    float d = yl - l0;
    float h = max(0.5 * fwidth(yl), 1e-3);
    float r0 = clamp(l0, 0.0, uLines - 1.0);
    float r1 = clamp(l0 + 1.0, 0.0, uLines - 1.0);
    vec3 c0 = texture(uBeam, vec2(tc.x, (r0 + 0.5) / uLines)).rgb;
    vec3 c1 = texture(uBeam, vec2(tc.x, (r1 + 0.5) / uLines)).rgb;
    vec3 col = c0 * beamWeight(d, beamSigma(c0), h) + c1 * beamWeight(1.0 - d, beamSigma(c1), h);

    // Halation: electrons/light scattering inside the tube, before the mask.
    if (uFast == 0) {
        col = mix(col, texture(uHalo, tc).rgb, uHalation);
    }

    // Phosphor mask + brightness compensation.
    col *= phosphorMask(frag) * uMaskGain;

    // Diffusion through the faceplate glass + bloom of bright areas (fills the mask gaps).
    vec3 glow = texture(uGlow, tc).rgb;
    col = mix(col, glow, uDiffusion);
    float gl = dot(glow, vec3(0.2126, 0.7152, 0.0722));
    col += glow * uBloom * smoothstep(uBloomThreshold, 1.0, gl);

    // Corner falloff of a real tube.
    float v = clamp(16.0 * tc.x * tc.y * (1.0 - tc.x) * (1.0 - tc.y), 0.0, 1.0);
    col *= mix(1.0, pow(v, 0.25), uVignette);

    col = softClip(col * uBrightness);
    col = pow(col, vec3(1.0 / uOutGamma));
    col += (hash12(frag) - 0.5) / 255.0;            // dither: no banding in dark gradients on OLED
    fragColor = vec4(col * edgeAlpha, 1.0);
}
