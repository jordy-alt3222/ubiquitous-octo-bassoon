// PASS 1 - horizontal beam profile + static misconvergence, at (tube width px) x (lines).
// crt-royale resolves the beam's horizontal spot with a Gaussian ("beam_horiz_sigma");
// we do the same with a 6-tap Gaussian per scanline, and offset red/blue guns
// horizontally to model convergence error.
uniform sampler2D uSrc;     // pass 0 output (columns x lines), linear light
uniform vec2  uSrcSize;
uniform vec2  uOutSize;
uniform float uSigmaH;      // horizontal spot sigma in CRT columns
uniform float uConverge;    // red/blue horizontal misconvergence in CRT columns
out vec4 fragColor;

vec3 beamAt(float x, int row) {
    float x0 = floor(x);
    float f = x - x0;
    float inv = 1.0 / (2.0 * uSigmaH * uSigmaH);
    int maxX = int(uSrcSize.x) - 1;
    vec3 acc = vec3(0.0);
    float wsum = 0.0;
    for (int k = -2; k <= 3; k++) {
        float d = float(k) - f;
        float w = exp(-d * d * inv);
        int xi = clamp(int(x0) + k, 0, maxX);
        acc += w * texelFetch(uSrc, ivec2(xi, row), 0).rgb;
        wsum += w;
    }
    return acc / wsum;
}

void main() {
    int row = int(gl_FragCoord.y);
    float x = gl_FragCoord.x / uOutSize.x * uSrcSize.x - 0.5;
    vec3 c;
    if (abs(uConverge) < 1e-3) {
        c = beamAt(x, row);
    } else {
        c = vec3(beamAt(x - uConverge, row).r, beamAt(x, row).g, beamAt(x + uConverge, row).b);
    }
    fragColor = vec4(c, 1.0);
}
