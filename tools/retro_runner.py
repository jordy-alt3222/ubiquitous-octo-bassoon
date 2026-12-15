"""Desktop mirror of RetroShaderChain.kt: runs a libretro .glslp-derived preset (assets/royale/*.json)
with RetroArch's GLSL conventions on Mesa (EGL surfaceless, GLES 3).
Usage: retro_runner.py <image> <preset.json> <out.png> [--lines=360] [--set name=value ...]"""
import ctypes as C, json, math, os, sys, time
import numpy as np, cv2
sys.path.insert(0, os.environ.get('HARNESS_DIR', os.path.dirname(os.path.abspath(__file__))))
_argv = sys.argv; sys.argv = ['x']
import harness as H
sys.argv = _argv
gl = H.gl
ASSETS = os.environ.get('ASSETS', os.path.join(os.path.dirname(os.path.abspath(__file__)), '..', 'app', 'src', 'main', 'assets'))

RGBA8, SRGB8A8, RGBA16F = 0x8058, 0x8C43, 0x881A
LINEAR, NEAREST, LIN_MIP_LIN = 0x2601, 0x2600, 0x2703
REPEAT, CLAMP_EDGE, CLAMP_BORDER, MIRRORED = 0x2901, 0x812F, 0x812D, 0x8370
WRAP = {'repeat': REPEAT, 'clamp_to_edge': CLAMP_EDGE, 'clamp_to_border': CLAMP_BORDER, 'mirrored_repeat': MIRRORED}
TEX2D, FB = 0x0DE1, 0x8D40


def new_tex(w, h, fmt, levels=1, data=None):
    t = C.c_uint(); gl.glGenTextures(1, C.byref(t)); gl.glBindTexture(TEX2D, t)
    gl.glTexStorage2D(TEX2D, levels, fmt, w, h)
    if data is not None:
        gl.glTexSubImage2D(TEX2D, 0, 0, 0, w, h, 0x1908, 0x1401, data.ctypes.data_as(C.c_void_p))
    return t.value


def set_sampling(tex, linear, mip, wrap):
    gl.glBindTexture(TEX2D, tex)
    gl.glTexParameteri(TEX2D, 0x2801, (LIN_MIP_LIN if mip else LINEAR) if linear else (0x2702 if mip else NEAREST))
    gl.glTexParameteri(TEX2D, 0x2800, LINEAR if linear else NEAREST)
    gl.glTexParameteri(TEX2D, 0x2802, WRAP[wrap]); gl.glTexParameteri(TEX2D, 0x2803, WRAP[wrap])


def fbo_for(tex):
    f = C.c_uint(); gl.glGenFramebuffers(1, C.byref(f)); gl.glBindFramebuffer(FB, f)
    gl.glFramebufferTexture2D(FB, 0x8CE0, TEX2D, tex, 0)
    st = gl.glCheckFramebufferStatus(FB); assert st == 0x8CD5, hex(st)
    return f.value


def program(name):
    vs = H.compile_(H.GL_VERT, '#version 300 es\n' + open(f'{ASSETS}/royale/{name}.vert').read(), name + '.vert')
    fs = H.compile_(H.GL_FRAG, '#version 300 es\n' + open(f'{ASSETS}/royale/{name}.frag').read(), name + '.frag')
    pr = gl.glCreateProgram(); gl.glAttachShader(pr, vs); gl.glAttachShader(pr, fs)
    for i, a in enumerate(('VertexCoord', 'TexCoord', 'COLOR')):
        gl.glBindAttribLocation(pr, i, a.encode())
    gl.glLinkProgram(pr)
    ok = C.c_int(); gl.glGetProgramiv(pr, 0x8B82, C.byref(ok))
    if not ok.value:
        log = C.create_string_buffer(8192); gl.glGetProgramInfoLog(pr, 8192, None, log)
        raise SystemExit(f'link {name}: {log.value.decode()}')
    return pr


def scaled(t, s, src, vp, absolute):
    return max(1, int(round({'source': src, 'viewport': vp, 'absolute': 1.0}[t] * s)))


def run(img_path, preset_path, out, W=2424, H_=1080, lines=360, overrides=None, frames=1):
    P = json.load(open(preset_path))
    params = dict(P['params']); params.update(overrides or {})
    tube_aspect = 16 / 9
    th = H_; tw = th * tube_aspect
    if tw > W: tw = W; th = tw / tube_aspect
    vp = (int(round((W - tw) / 2)), int(round((H_ - th) / 2)), int(round(tw)), int(round(th)))
    L = int(round(th / math.ceil(th / lines - 1e-6)))
    Wc = int(round(L * tube_aspect))
    params['geom_aspect_ratio_x'] = tube_aspect; params['geom_aspect_ratio_y'] = 1.0   # as CrtPipeline.renderRoyale
    params.update(overrides or {})

    # --- prep: video -> gamma-encoded CRT raster (the "Original" RetroArch would get from a core)
    img = cv2.cvtColor(cv2.imread(img_path), cv2.COLOR_BGR2RGBA); vh, vw = img.shape[:2]
    srcT = H.tex(vw, vh, np.ascontiguousarray(img[::-1]))[0]
    origT = new_tex(Wc, L, RGBA8); origF = fbo_for(origT)
    p0 = H.program('color_common.glsl', 'pass0_linearize.frag')
    ca = vw / vh
    cw, ch = (1.0, tube_aspect / ca) if ca > tube_aspect else (ca / tube_aspect, 1.0)
    gl.glUseProgram(p0); gl.glActiveTexture(0x84C0); gl.glBindTexture(TEX2D, srcT); H.U(p0, 'uSrc', 0)
    ident = (C.c_float * 16)(*[1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1, 0, 0, 0, 0, 1])
    gl.glUniformMatrix4fv(gl.glGetUniformLocation(p0, b'uTexMatrix'), 1, 0, ident)
    H.U(p0, 'uOutSize', Wc, L); H.U(p0, 'uContentRect', 0.5 - cw / 2, 0.5 - ch / 2, 0.5 + cw / 2, 0.5 + ch / 2)
    H.U(p0, 'uSrcSize', vw, vh); H.U(p0, 'uSaturation', 1.0); H.U(p0, 'uTransfer', 0); H.U(p0, 'uCrtGamma', 2.4)
    H.U(p0, 'uEncodeGamma', 2.4); H.U(p0, 'uGain', 1.0)
    H.draw(p0, origF, Wc, L)

    # --- LUTs
    luts = {}
    for lut in P['luts']:
        im = cv2.cvtColor(cv2.imread(f"{ASSETS}/royale/{lut['file']}"), cv2.COLOR_BGR2RGBA)
        h, w = im.shape[:2]
        levels = int(math.log2(max(w, h))) + 1 if lut['mipmap'] else 1
        t = new_tex(w, h, RGBA8, levels, np.ascontiguousarray(im[::-1]))
        if lut['mipmap']: gl.glGenerateMipmap(TEX2D)
        set_sampling(t, lut['linear'], lut['mipmap'], lut['wrap'])
        luts[lut['name']] = (t, w, h)

    # --- quad: VertexCoord / TexCoord / COLOR (RetroArch layout)
    vao = C.c_uint(); gl.glGenVertexArrays(1, C.byref(vao)); gl.glBindVertexArray(vao)
    quad = np.array([0, 0, 0, 1, 0, 0, 1, 1, 1, 1, 1, 1,
                     1, 0, 0, 1, 1, 0, 1, 1, 1, 1, 1, 1,
                     0, 1, 0, 1, 0, 1, 1, 1, 1, 1, 1, 1,
                     1, 1, 0, 1, 1, 1, 1, 1, 1, 1, 1, 1], np.float32)
    vbo = C.c_uint(); gl.glGenBuffers(1, C.byref(vbo)); gl.glBindBuffer(0x8892, vbo)
    gl.glBufferData(0x8892, quad.nbytes, quad.ctypes.data_as(C.c_void_p), 0x88E4)
    for loc, off in ((0, 0), (1, 16), (2, 32)):
        gl.glEnableVertexAttribArray(loc)
        gl.glVertexAttribPointer(loc, 4, 0x1406, 0, 48, C.c_void_p(off))
    mvp = (C.c_float * 16)(2, 0, 0, 0, 0, 2, 0, 0, 0, 0, -1, 0, -1, -1, 0, 1)

    # --- pass sizes and targets
    passes = P['passes']; n = len(passes)
    sizes = []; src = (Wc, L)
    for i, p in enumerate(passes):
        if i == n - 1: sz = (vp[2], vp[3])
        else:
            sz = (scaled(p['scale_type_x'], p['scale_x'], src[0], vp[2], True),
                  scaled(p['scale_type_y'], p['scale_y'], src[1], vp[3], True))
        sizes.append(sz); src = sz
    outs = []
    for i in range(n - 1):
        nxt = passes[i + 1]
        fmt = RGBA16F if passes[i]['float'] else (SRGB8A8 if passes[i]['srgb'] else RGBA8)
        w, h = sizes[i]
        levels = int(math.log2(max(w, h))) + 1 if nxt['mipmap_input'] else 1
        t = new_tex(w, h, fmt, levels); set_sampling(t, nxt['filter_linear'], nxt['mipmap_input'], nxt['wrap'])
        outs.append((t, fbo_for(t), w, h, levels > 1))
    set_sampling(origT, passes[0]['filter_linear'], False, passes[0]['wrap'])
    screenT = H.tex(W, H_, fmt=RGBA8)
    progs = [program(p['name']) for p in passes]

    t0 = time.time()
    for frame in range(frames):
        for i, p in enumerate(passes):
            pr = progs[i]; gl.glUseProgram(pr)
            def u2(name, v):
                loc = gl.glGetUniformLocation(pr, name.encode())
                if loc >= 0: gl.glUniform2f(loc, C.c_float(v[0]), C.c_float(v[1]))
            def tex_of(k):  # output index k; -1 = Original
                return (origT, Wc, L) if k < 0 else (outs[k][0], outs[k][2], outs[k][3])
            unit = [0]
            def bind(sampler, tex):
                loc = gl.glGetUniformLocation(pr, sampler.encode())
                if loc < 0: return
                gl.glActiveTexture(0x84C0 + unit[0]); gl.glBindTexture(TEX2D, tex); gl.glUniform1i(loc, unit[0]); unit[0] += 1
            inp = tex_of(i - 1)
            bind('Texture', inp[0]); u2('TextureSize', inp[1:]); u2('InputSize', inp[1:])
            u2('OutputSize', sizes[i])
            o = tex_of(-1); bind('OrigTexture', o[0]); u2('OrigTextureSize', o[1:]); u2('OrigInputSize', o[1:])
            for k in range(1, i + 2):
                t = tex_of(i - k)
                bind(f'PassPrev{k}Texture', t[0]); u2(f'PassPrev{k}TextureSize', t[1:]); u2(f'PassPrev{k}InputSize', t[1:])
            for name, (t, w, h) in luts.items(): bind(name, t)
            gl.glUniformMatrix4fv(gl.glGetUniformLocation(pr, b'MVPMatrix'), 1, 0, mvp)
            for k, v in (('FrameCount', frame), ('FrameDirection', 1)):
                loc = gl.glGetUniformLocation(pr, k.encode())
                if loc >= 0: gl.glUniform1i(loc, v)
            for k, v in params.items():
                loc = gl.glGetUniformLocation(pr, k.encode())
                if loc >= 0: gl.glUniform1f(loc, C.c_float(v))
            if i < n - 1:
                gl.glBindFramebuffer(FB, outs[i][1]); gl.glViewport(0, 0, *sizes[i])
                gl.glClearColor(C.c_float(0), C.c_float(0), C.c_float(0), C.c_float(1)); gl.glClear(0x4000)
            else:
                gl.glBindFramebuffer(FB, screenT[1]); gl.glViewport(0, 0, W, H_); gl.glClear(0x4000)
                gl.glViewport(*vp)
            gl.glDrawArrays(5, 0, 4)
            if i < n - 1 and outs[i][4]:
                gl.glBindTexture(TEX2D, outs[i][0]); gl.glGenerateMipmap(TEX2D)
    gl.glFinish()
    dt = (time.time() - t0) / frames
    buf = np.zeros((H_, W, 4), np.uint8)
    gl.glReadPixels(0, 0, W, H_, 0x1908, 0x1401, buf.ctypes.data_as(C.c_void_p))
    err = gl.glGetError(); assert err == 0, hex(err)
    cv2.imwrite(out, cv2.cvtColor(buf[::-1], cv2.COLOR_RGBA2BGR))
    print(f"{P['id']}: {n} passes, raster {Wc}x{L}, viewport {vp[2]}x{vp[3]}, {dt:.2f}s/frame on llvmpipe; sizes={sizes}")


if __name__ == '__main__':
    a = [x for x in sys.argv[1:] if not x.startswith('--')]
    lines = 360; ov = {}
    for x in sys.argv[1:]:
        if x.startswith('--lines='): lines = int(x[8:])
        if x.startswith('--set='):
            k, v = x[6:].split('='); ov[k] = float(v)
    run(a[0], a[1], a[2], lines=lines, overrides=ov)
