// Full-screen triangle (one triangle, no vertex buffers). On a tile-based GPU
// such as the Pixel 10's PowerVR this avoids the diagonal seam of a two-triangle quad.
out vec2 vUv;
void main() {
    vec2 p = vec2(float((gl_VertexID << 1) & 2), float(gl_VertexID & 2));
    vUv = p;
    gl_Position = vec4(p * 2.0 - 1.0, 0.0, 1.0);
}
