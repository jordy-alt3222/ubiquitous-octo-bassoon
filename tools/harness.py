"""Desktop test harness: runs the app's CRT shader files unchanged on Mesa llvmpipe
(EGL surfaceless, GLES 3) and writes a PNG at Pixel 10 resolution.
Mirrors CrtPipeline.kt's layout maths. Usage: harness.py <image> <preset_id> <out.png> [W H] [--fast]"""
import ctypes as C, json, sys, os, time
import numpy as np, cv2

SH = os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "app/src/main/assets") + "/shaders"
PRESETS = json.load(open(os.path.join(os.path.dirname(os.path.abspath(__file__)), "..", "app/src/main/assets") + "/presets.json"))["presets"]

egl = C.CDLL("libEGL.so.1"); gl = C.CDLL("libGLESv2.so.2")
egl.eglGetProcAddress.restype = C.c_void_p
egl.eglGetProcAddress.argtypes = [C.c_char_p]
getPlat = C.CFUNCTYPE(C.c_void_p, C.c_uint, C.c_void_p, C.c_void_p)(egl.eglGetProcAddress(b"eglGetPlatformDisplayEXT"))
dpy = C.c_void_p(getPlat(0x31DD, None, None))
assert egl.eglInitialize(dpy, None, None)
egl.eglBindAPI(0x30A0)
cfg = C.c_void_p(); n = C.c_int()
attrs = (C.c_int * 7)(0x3040, 0x40, 0x3033, 0, 0x3038, 0, 0x3038)  # RENDERABLE=ES3, SURFACE_TYPE=0
assert egl.eglChooseConfig(dpy, attrs, C.byref(cfg), 1, C.byref(n)) and n.value > 0
egl.eglCreateContext.restype = C.c_void_p
ctx = C.c_void_p(egl.eglCreateContext(dpy, cfg, None, (C.c_int * 3)(0x3098, 3, 0x3038)))
assert ctx.value and egl.eglMakeCurrent(dpy, None, None, ctx)

GL_FRAG, GL_VERT = 0x8B30, 0x8B31
TEX2D, RGBA, RGBA16F, HALF, UBYTE, FLOAT = 0x0DE1, 0x1908, 0x881A, 0x140B, 0x1401, 0x1406
FB = 0x8D40
gl.glGetString.restype = C.c_char_p
print("GL:", gl.glGetString(0x1F01).decode(), "|", gl.glGetString(0x1F02).decode())

def src(*files, oes=False):
    s = "#version 300 es\nprecision highp float;\nprecision highp int;\n"
    return s + "".join(open(os.path.join(SH, f)).read() + "\n" for f in files)

def compile_(kind, text, name):
    sh = gl.glCreateShader(kind)
    b = text.encode(); p = C.c_char_p(b)
    gl.glShaderSource(sh, 1, C.byref(p), None); gl.glCompileShader(sh)
    ok = C.c_int(); gl.glGetShaderiv(sh, 0x8B81, C.byref(ok))
    if not ok.value:
        log = C.create_string_buffer(8192); gl.glGetShaderInfoLog(sh, 8192, None, log)
        raise SystemExit(f"compile {name}: {log.value.decode()}")
    return sh

VS = None
def program(*frag_files):
    global VS
    if VS is None: VS = compile_(GL_VERT, src("fullscreen.vert"), "vert")
    fs = compile_(GL_FRAG, src(*frag_files), frag_files[-1])
    pr = gl.glCreateProgram(); gl.glAttachShader(pr, VS); gl.glAttachShader(pr, fs); gl.glLinkProgram(pr)
    ok = C.c_int(); gl.glGetProgramiv(pr, 0x8B82, C.byref(ok))
    if not ok.value:
        log = C.create_string_buffer(8192); gl.glGetProgramInfoLog(pr, 8192, None, log)
        raise SystemExit("link: " + log.value.decode())
    return pr

def tex(w, h, data=None, fmt=RGBA16F):
    t = C.c_uint(); gl.glGenTextures(1, C.byref(t)); gl.glBindTexture(TEX2D, t)
    for pn in (0x2801, 0x2800): gl.glTexParameteri(TEX2D, pn, 0x2601)  # LINEAR
    for pn in (0x2802, 0x2803): gl.glTexParameteri(TEX2D, pn, 0x812F)  # CLAMP
    if data is None: gl.glTexImage2D(TEX2D, 0, fmt, w, h, 0, RGBA, HALF if fmt == RGBA16F else UBYTE, None)
    else: gl.glTexImage2D(TEX2D, 0, 0x8058, w, h, 0, RGBA, UBYTE, data.ctypes.data_as(C.c_void_p))
    f = C.c_uint(); gl.glGenFramebuffers(1, C.byref(f)); gl.glBindFramebuffer(FB, f)
    gl.glFramebufferTexture2D(FB, 0x8CE0, TEX2D, t, 0)
    st = gl.glCheckFramebufferStatus(FB); assert st == 0x8CD5, hex(st)
    return t.value, f.value, w, h

def U(pr, name, *v):
    loc = gl.glGetUniformLocation(pr, name.encode())
    if loc < 0: return
    if isinstance(v[0], int) and len(v) == 1: gl.glUniform1i(loc, v[0]); return
    fv = [C.c_float(x) for x in v]
    [gl.glUniform1f, gl.glUniform2f, gl.glUniform3f, gl.glUniform4f][len(v) - 1](loc, *fv)

def bind(unit, t, pr, name):
    gl.glActiveTexture(0x84C0 + unit); gl.glBindTexture(TEX2D, t); U(pr, name, unit)

def draw(pr, target, w, h):
    gl.glBindFramebuffer(FB, target); gl.glViewport(0, 0, w, h)
    gl.glUseProgram(pr); gl.glDrawArrays(4, 0, 3)

def layout(P, W, H, vw, vh):
    """Must match CrtPipeline.computeLayout()."""
    tubeAspect = 4 / 3 if P["tube43"] else 16 / 9
    th = H; tw = th * tubeAspect
    if tw > W: tw = W; th = tw / tubeAspect
    tube = ((W - tw) / 2, (H - th) / 2, tw, th)
    L = P["lines"]
    if P.get("snap", True):                      # whole display pixels per scanline
        import math
        L = int(round(th / math.ceil(th / L - 1e-6)))
    Wc = int(round(L * tubeAspect))
    ca = vw / vh
    if ca > tubeAspect: cw, ch = 1.0, tubeAspect / ca
    else: cw, ch = ca / tubeAspect, 1.0
    s = 1 + P.get("overscan", 0.0); cw *= s; ch *= s
    content = (0.5 - cw / 2, 0.5 - ch / 2, 0.5 + cw / 2, 0.5 + ch / 2)
    return tube, L, Wc, content

def mask_mean(P):
    d, t = P["maskDark"], P["maskType"]
    if t in (0, 2): return (1 + 2 * d) / 3
    if t == 1: return (1 + 2 * d) / 3 * (0.75 + 0.25 * d)
    if t == 3: return (1 + d) / 2
    return 1.0

def run(img_path, pid, out, W=2424, H=1080, fast=False):
    P = dict(next(p for p in PRESETS if p["id"] == pid))
    for a in sys.argv:
        if a.startswith("--lines="): P["lines"] = int(a[8:])
    fast = fast or P.get("fast", False)
    img = cv2.cvtColor(cv2.imread(img_path), cv2.COLOR_BGR2RGBA)
    vh, vw = img.shape[:2]
    srcT = tex(vw, vh, np.ascontiguousarray(img[::-1]))[0]
    tube, L, Wc, content = layout(P, W, H, vw, vh)
    Wo = int(round(tube[2]))
    A = tex(Wc, L); B = tex(Wo, L)
    g1 = tex(Wc // 2, L // 2); g2 = tex(Wc // 2, L // 2)
    h1 = tex(max(Wc // 8, 1), max(L // 8, 1)); h2 = tex(max(Wc // 8, 1), max(L // 8, 1))
    outF = tex(W, H, fmt=0x8058)  # RGBA8 like the display
    p0 = program("color_common.glsl", "pass0_linearize.frag"); p1 = program("pass1_hbeam.frag")
    pb = program("blur.frag"); pf = program("pass_final.frag")
    t0 = time.time()
    gl.glUseProgram(p0); bind(0, srcT, p0, "uSrc")
    ident = (C.c_float * 16)(*[1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1])
    gl.glUniformMatrix4fv(gl.glGetUniformLocation(p0, b"uTexMatrix"), 1, 0, ident)
    U(p0, "uOutSize", Wc, L); U(p0, "uContentRect", *content); U(p0, "uSrcSize", vw, vh)
    U(p0, "uSaturation", P["saturation"]); U(p0, "uTransfer", 1 if "--pq" in sys.argv else 0); U(p0, "uCrtGamma", P["crtGamma"])
    U(p0, "uGain", 1.0); U(p0, "uEncodeGamma", 0.0)
    draw(p0, A[1], Wc, L)
    gl.glUseProgram(p1); bind(0, A[0], p1, "uSrc"); U(p1, "uSrcSize", Wc, L); U(p1, "uOutSize", Wo, L)
    U(p1, "uSigmaH", P["sigmaH"]); U(p1, "uConverge", 0.0 if fast else P["converge"])
    draw(p1, B[1], Wo, L)
    def blur(srcT, srcW, srcH, dst, dx, dy):
        gl.glUseProgram(pb); bind(0, srcT, pb, "uSrc"); U(pb, "uOutSize", dst[2], dst[3])
        U(pb, "uDir", dx / srcW, dy / srcH); draw(pb, dst[1], dst[2], dst[3])
    blur(A[0], Wc, L, g1, 2.0, 0.0); blur(g1[0], g1[2], g1[3], g2, 0.0, 1.0)
    if not fast:
        blur(g2[0], g2[2], g2[3], h1, 4.0, 0.0); blur(h1[0], h1[2], h1[3], h2, 0.0, 1.0)
    gl.glUseProgram(pf)
    bind(0, B[0], pf, "uBeam"); bind(1, g2[0], pf, "uGlow"); bind(2, (g2 if fast else h2)[0], pf, "uHalo")
    U(pf, "uTubeRect", *tube); U(pf, "uLines", float(L)); U(pf, "uWarp", P["warpX"], P["warpY"])
    U(pf, "uCornerRadius", P["corner"]); U(pf, "uSigmaMin", P["sigmaMin"]); U(pf, "uSigmaMax", P["sigmaMax"])
    U(pf, "uSigmaPow", P["sigmaPow"]); U(pf, "uMaskType", P["maskType"]); U(pf, "uMaskScale", P["maskScale"])
    U(pf, "uMaskDark", P["maskDark"])
    U(pf, "uMaskGain", 1 + (1 / mask_mean(P) - 1) * P["maskComp"])
    U(pf, "uHalation", P["halation"]); U(pf, "uDiffusion", P["diffusion"]); U(pf, "uBloom", P["bloom"])
    U(pf, "uBloomThreshold", P["bloomThreshold"]); U(pf, "uBrightness", P["brightness"])
    U(pf, "uVignette", P["vignette"]); U(pf, "uOutGamma", P["outGamma"]); U(pf, "uFast", 1 if fast else 0)
    draw(pf, outF[1], W, H)
    buf = np.zeros((H, W, 4), np.uint8)
    gl.glReadPixels(0, 0, W, H, RGBA, UBYTE, buf.ctypes.data_as(C.c_void_p))
    err = gl.glGetError(); assert err == 0, hex(err)
    print(f"{pid}: {time.time() - t0:.2f}s on llvmpipe, tube={tuple(round(x) for x in tube)} raster={Wc}x{L}")
    cv2.imwrite(out, cv2.cvtColor(buf[::-1], cv2.COLOR_RGBA2BGR))

if __name__ == "__main__":
    a = [x for x in sys.argv[1:] if not x.startswith("--")]
    W, H = (int(a[3]), int(a[4])) if len(a) >= 5 else (2424, 1080)
    run(a[0], a[1], a[2], W, H, "--fast" in sys.argv)
