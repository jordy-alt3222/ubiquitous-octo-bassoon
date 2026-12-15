// A/B bypass: plain letterboxed video, same colour path (HDR tone-mapped), no CRT effects.
#ifdef EXTERNAL_OES
uniform samplerExternalOES uSrc;
#else
uniform sampler2D uSrc;
#endif
uniform mat4  uTexMatrix;
uniform vec4  uContentRect;   // picture rectangle on screen in px (x, y, w, h)
uniform float uOutGamma;
out vec4 fragColor;
void main() {
    vec2 c = (gl_FragCoord.xy - uContentRect.xy) / uContentRect.zw;
    if (any(lessThan(c, vec2(0.0))) || any(greaterThan(c, vec2(1.0)))) {
        fragColor = vec4(0.0, 0.0, 0.0, 1.0);
        return;
    }
    vec3 lin = videoToLinear(texture(uSrc, (uTexMatrix * vec4(c, 0.0, 1.0)).xy).rgb);
    fragColor = vec4(pow(lin, vec3(1.0 / uOutGamma)), 1.0);
}
