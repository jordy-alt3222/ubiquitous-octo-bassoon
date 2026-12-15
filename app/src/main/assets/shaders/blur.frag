// Separable 9-tap Gaussian (sigma = 2 taps). Used twice per axis:
//  * "glow"  at 1/2 raster size  -> post-mask diffusion + bloom (crt-royale: bloom passes)
//  * "halo"  at 1/8 raster size  -> wide halation inside the glass (crt-royale: blur9fast)
uniform sampler2D uSrc;
uniform vec2 uOutSize;
uniform vec2 uDir;          // uv offset between taps
out vec4 fragColor;
void main() {
    vec2 uv = gl_FragCoord.xy / uOutSize;
    float w[5] = float[5](1.0, 0.8825, 0.6065, 0.3247, 0.1353);
    vec3 acc = texture(uSrc, uv).rgb * w[0];
    float s = w[0];
    for (int k = 1; k < 5; k++) {
        vec2 o = uDir * float(k);
        acc += (texture(uSrc, uv + o).rgb + texture(uSrc, uv - o).rgb) * w[k];
        s += 2.0 * w[k];
    }
    fragColor = vec4(acc / s, 1.0);
}
