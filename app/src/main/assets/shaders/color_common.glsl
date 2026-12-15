// Shared colour helpers: CRT gamma linearisation and HDR (PQ / HLG) -> SDR mapping.
// Licence: GPL-3.0-or-later (see LICENSE). Linearise-first design follows crt-royale
// (TroggleMonkey, GPL-2.0-or-later): all filtering happens in linear light.

uniform int   uTransfer;   // 0 = SDR (BT.709/BT.1886), 1 = PQ (HDR10), 2 = HLG
uniform float uCrtGamma;   // gamma of the virtual CRT (crt-royale default ~2.4-2.5)

const mat3 BT2020_TO_BT709 = mat3(
     1.6605, -0.1246, -0.0182,
    -0.5876,  1.1329, -0.1006,
    -0.0728, -0.0083,  1.1187);

vec3 pqEotf(vec3 e) {               // -> nits / 10000
    const float m1 = 0.1593017578125, m2 = 78.84375;
    const float c1 = 0.8359375, c2 = 18.8515625, c3 = 18.6875;
    vec3 p = pow(clamp(e, 0.0, 1.0), vec3(1.0 / m2));
    return pow(max(p - c1, 0.0) / (c2 - c3 * p), vec3(1.0 / m1));
}

vec3 hlgInverseOetf(vec3 e) {
    const float a = 0.17883277, b = 0.28466892, c = 0.55991073;
    vec3 lo = e * e / 3.0;
    vec3 hi = (exp((e - c) / a) + b) / 12.0;
    return mix(lo, hi, step(vec3(0.5), e));
}

// Luminance tone map, 1.0 == SDR reference white (203 nits). Linear below the knee so
// HDR10 midtones match SDR; extended Reinhard compresses only the highlights above it.
vec3 toneMapToSdr(vec3 rel, float whitePoint) {
    const float knee = 0.75;
    float l = dot(rel, vec3(0.2126, 0.7152, 0.0722));
    if (l <= knee) return max(rel, 0.0);
    float x = (l - knee) / (1.0 - knee);
    float w = (whitePoint - knee) / (1.0 - knee);
    float y = x * (1.0 + x / (w * w)) / (1.0 + x);
    float lm = knee + (1.0 - knee) * y;
    return max(rel * (lm / l), 0.0);
}

// Decoded RGB from the video sampler -> linear light, SDR range [0,1].
vec3 videoToLinear(vec3 v) {
    if (uTransfer == 1) {
        vec3 rel = pqEotf(v) * (10000.0 / 203.0);
        return toneMapToSdr(BT2020_TO_BT709 * rel, 1000.0 / 203.0);
    } else if (uTransfer == 2) {
        vec3 rel = pow(hlgInverseOetf(clamp(v, 0.0, 1.0)), vec3(1.2)) * (1000.0 / 203.0);
        return toneMapToSdr(BT2020_TO_BT709 * rel, 1000.0 / 203.0);
    }
    return pow(clamp(v, 0.0, 1.0), vec3(uCrtGamma));
}
