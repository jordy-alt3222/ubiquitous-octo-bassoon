// PASS 0 - "linearize + resample to the virtual CRT raster".
// Equivalent role to crt-royale's first-pass-linearize-crt-gamma: decode, linearise,
// and resample the decoded video into the CRT's own line structure (e.g. 480 lines).
// Video is downsampled with a 4x4 binomial (Gaussian-like) kernel in LINEAR light,
// so fine detail does not alias into the scanline grid.
#ifdef EXTERNAL_OES
uniform samplerExternalOES uSrc;
#else
uniform sampler2D uSrc;
#endif
uniform mat4  uTexMatrix;   // SurfaceTexture transform (crop / flip / rotation)
uniform vec2  uOutSize;     // virtual raster size: (columns, lines)
uniform vec4  uContentRect; // where the picture sits inside the tube, tube-uv (minX,minY,maxX,maxY)
uniform vec2  uSrcSize;     // decoded video size in pixels
uniform float uSaturation;
uniform float uGain;        // brightness pre-gain (Tune > Brightness for CRT-Royale presets)
uniform float uEncodeGamma; // 0 = output linear light (built-in pipeline);
                            // >0 = re-encode with this gamma (input for CRT-Royale, which linearises itself)
out vec4 fragColor;

vec3 fetchLinear(vec2 c) {
    vec2 tc = (uTexMatrix * vec4(clamp(c, 0.0, 1.0), 0.0, 1.0)).xy;
    return videoToLinear(texture(uSrc, tc).rgb);
}

void main() {
    vec2 t = gl_FragCoord.xy / uOutSize;
    vec2 c = (t - uContentRect.xy) / (uContentRect.zw - uContentRect.xy);
    if (any(lessThan(c, vec2(0.0))) || any(greaterThan(c, vec2(1.0)))) {
        fragColor = vec4(0.0, 0.0, 0.0, 1.0);      // letterbox bars are part of the tube image
        return;
    }
    vec2 rasterPx = uOutSize * (uContentRect.zw - uContentRect.xy);
    vec2 footprint = uSrcSize / rasterPx;                 // source texels per CRT texel
    vec2 stepUv = 0.5 * max(footprint, vec2(1.0)) / uSrcSize;
    float w[4] = float[4](1.0, 3.0, 3.0, 1.0);
    vec3 acc = vec3(0.0);
    for (int j = 0; j < 4; j++) {
        for (int i = 0; i < 4; i++) {
            vec2 off = vec2(float(i) - 1.5, float(j) - 1.5) * stepUv;
            acc += w[i] * w[j] * fetchLinear(c + off);
        }
    }
    acc /= 64.0;
    float l = dot(acc, vec3(0.2126, 0.7152, 0.0722));
    acc = max(mix(vec3(l), acc, uSaturation), 0.0) * uGain;
    if (uEncodeGamma > 0.0) acc = pow(clamp(acc, 0.0, 1.0), vec3(1.0 / uEncodeGamma));
    fragColor = vec4(acc, 1.0);
}
