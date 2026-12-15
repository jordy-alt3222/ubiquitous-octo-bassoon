#!/usr/bin/env python3
"""Build GLSL ES 3.00 versions of libretro's crt-royale passes (vertex + fragment).

Why: crt-royale's GLSL port targets desktop GLSL 1.30, which allows file-scope variables
with non-constant initialisers. GLSL ES forbids them, so the original files do not compile
on Android GPUs (it is why RetroArch on Android runs Royale through Vulkan/slang instead).

What this does - mechanically, no hand edits:
  1. Runs the original file through the C preprocessor once per stage, with the same macros
     a GLES 3 RetroArch build would see (VERTEX or FRAGMENT, GL_ES, __VERSION__=300,
     GL_FRAGMENT_PRECISION_HIGH for fragments). This yields exactly the code the GPU compiles.
  2. In that flat code, each file-scope `TYPE name = expr;` becomes `TYPE name;` and
     `name = expr;` is replayed, in order, in `_royale_init_globals()`, which `main()` calls
     first. Every other token is untouched.

Usage: royale_gles.py <original.glsl> <out_dir>   -> <out_dir>/<name>.vert, <name>.frag
"""
import os, re, subprocess, sys

TYPE = r'(?:float|int|uint|bool|vec[234]|ivec[234]|bvec[234]|mat[234](?:x[234])?)'
PREC = r'(?:(?:highp|mediump|lowp)\s+)?'
DECL = re.compile(r'^\s*(' + PREC + TYPE + r')\s+([A-Za-z_]\w*)\s*(\[[^\]]*\])?\s*=\s*(.*?);\s*$', re.S)


def preprocess(src, stage, extra=()):
    defines = ['-DGL_ES=1', '-U__VERSION__', '-D__VERSION__=300', f'-D{stage}=1'] + list(extra)
    if stage == 'FRAGMENT':
        defines.append('-DGL_FRAGMENT_PRECISION_HIGH=1')
    # #extension/#pragma lines pass through cpp unchanged; keep #version out of cpp.
    r = subprocess.run(['cpp', '-P', '-undef', '-nostdinc', '-x', 'c', '-w'] + defines,
                       input=src, capture_output=True, text=True)
    if r.returncode != 0:
        raise SystemExit(f'cpp failed ({stage}): {r.stderr[:2000]}')
    return r.stdout


def split_top_level(code):
    """Yield (text, is_top_level_statement) chunks, splitting depth-0 code at ';' and at
    the end of top-level {...} blocks (functions, struct bodies)."""
    chunks, buf, depth, paren = [], [], 0, 0
    i = 0
    while i < len(code):
        ch = code[i]
        buf.append(ch)
        if ch == '{':
            depth += 1
        elif ch == '}':
            depth -= 1
            if depth == 0:
                # a function body or struct; struct declarations end with ';' - absorb it
                j = i + 1
                while j < len(code) and code[j] in ' \t\r\n':
                    j += 1
                if j < len(code) and code[j] == ';':
                    buf.append(code[i + 1:j + 1]); i = j
                chunks.append((''.join(buf), False)); buf = []
        elif ch == '(':
            paren += 1
        elif ch == ')':
            paren -= 1
        elif ch == ';' and depth == 0 and paren == 0:
            chunks.append((''.join(buf), True)); buf = []
        elif ch == '\n' and depth == 0 and ''.join(buf).lstrip().startswith('#'):
            chunks.append((''.join(buf), False)); buf = []   # #extension / #pragma lines
        i += 1
    if buf:
        chunks.append((''.join(buf), False))
    return chunks


def hoist_initialisers(code):
    out, inits = [], []
    for text, is_stmt in split_top_level(code):
        m = DECL.match(text) if is_stmt else None
        if m and not re.search(r'\b(const|uniform|in|out|attribute|varying)\b', text.split('=')[0]):
            typ, name, arr, expr = m.groups()
            out.append(f'\n{typ} {name}{arr or ""};')
            inits.append(f'    {name} = {expr.strip()};')
        else:
            out.append(text)
    code = ''.join(out)
    fn = 'void _royale_init_globals()\n{\n' + '\n'.join(inits) + '\n}\n'
    m = re.search(r'\bvoid\s+main\s*\(\s*(?:void)?\s*\)\s*\{', code)
    if not m:
        raise SystemExit('no main()')
    code = code[:m.start()] + fn + code[m.start():m.end()] + '\n    _royale_init_globals();' + code[m.end():]
    return code, len(inits)


def build(path, out_dir, extra=(), subs=()):
    src = open(path).read()
    for old, new in subs:
        if old not in src:
            if 'crt-royale' in os.path.basename(path):     # helper blurs don't include these settings
                raise SystemExit(f'override target not found in {path}: {old}')
            continue
        src = src.replace(old, new)
    src = re.sub(r'^\s*#version[^\n]*\n', '', src, count=1)
    name = os.path.splitext(os.path.basename(path))[0]
    report = []
    for stage, ext in (('VERTEX', 'vert'), ('FRAGMENT', 'frag')):
        flat = preprocess(src, stage, extra)
        flat = re.sub(r'\n\s*\n+', '\n', flat)
        code, n = hoist_initialisers(flat)
        header = (f'// {name} ({stage}) - crt-royale by TroggleMonkey, GPL-2.0-or-later.\n'
                  '// Generated from libretro/glsl-shaders by tools/royale_gles.py: preprocessed for\n'
                  f'// GLES 3.00 and {n} file-scope initialisers moved into _royale_init_globals().\n'
                  '// Original, unmodified source: third_party/crt-royale/\n')
        open(os.path.join(out_dir, f'{name}.{ext}'), 'w').write(header + code)
        report.append(f'{stage.lower()}:{n}')
    print(f'{name}: ' + ' '.join(report))
    return name


if __name__ == '__main__':
    build(sys.argv[1], sys.argv[2])
