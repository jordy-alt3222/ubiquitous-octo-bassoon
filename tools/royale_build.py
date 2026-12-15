#!/usr/bin/env python3
"""Turn libretro crt-royale .glslp presets into app assets:
   assets/royale/<pass>.vert|.frag  (GLES 3.00, see royale_gles.py)
   assets/royale/<preset>.json      (pass graph, scales, LUTs, runtime parameter defaults)
   assets/royale/*.png              (phosphor mask LUTs, copied unchanged)
Usage: royale_build.py <glsl-shaders checkout> <assets/royale dir>"""
import json, os, re, shutil, sys
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from royale_gles import build

# Changes to the stock configuration, applied as exact text substitutions (all passes):
SUBS = [
    # Video is progressive: never treat >288-line input as interlaced fields (would flicker).
    ('static const bool interlace_detect = true;', 'static const bool interlace_detect = false;'),
    # 16:9 tube. Royale's mask-resize scale (0.0625) stays valid: it is aspect independent.
    ('static const float geom_max_aspect_ratio = 4.0/3.0;', 'static const float geom_max_aspect_ratio = 16.0/9.0;'),
]
# RetroArch's runtime-parameter mode: settings become uniforms the app can change live.
DEFINES = ['-DPARAMETER_UNIFORM=1']

# Royale's stock values (user-settings.h *_static constants), as runtime uniform defaults.
PARAMS = {
    'crt_gamma': 2.5, 'lcd_gamma': 2.2, 'levels_contrast': 1.0,
    'halation_weight': 0.0, 'diffusion_weight': 0.075,
    'bloom_underestimate_levels': 0.8, 'bloom_excess': 0.0,
    'beam_min_sigma': 0.02, 'beam_max_sigma': 0.3, 'beam_spot_power': 1.0 / 3.0,
    'beam_min_shape': 2.0, 'beam_max_shape': 4.0, 'beam_shape_power': 0.25,
    'beam_horiz_filter': 0.0, 'beam_horiz_sigma': 0.35, 'beam_horiz_linear_rgb_weight': 1.0,
    'convergence_offset_x_r': 0.1, 'convergence_offset_x_g': 0.3, 'convergence_offset_x_b': 0.5,
    'convergence_offset_y_r': 0.2, 'convergence_offset_y_g': 0.4, 'convergence_offset_y_b': 0.6,
    'mask_type': 1.0, 'mask_sample_mode_desired': 0.0, 'mask_specify_num_triads': 0.0,
    'mask_triad_size_desired': 3.0, 'mask_num_triads_desired': 480.0,
    'aa_subpixel_r_offset_x_runtime': -1.0 / 3.0, 'aa_subpixel_r_offset_y_runtime': 0.0,
    'aa_cubic_c': 0.5, 'aa_gauss_sigma': 0.5,
    'geom_mode_runtime': 0.0, 'geom_radius': 2.0, 'geom_view_dist': 2.0,
    'geom_tilt_angle_x': 0.0, 'geom_tilt_angle_y': 0.0,
    'geom_aspect_ratio_x': 1.313069909, 'geom_aspect_ratio_y': 1.0,
    'geom_overscan_x': 1.0, 'geom_overscan_y': 1.0,
    'border_size': 0.015, 'border_darkness': 2.0, 'border_compress': 2.5,
    'interlace_bff': 0.0, 'interlace_1080i': 0.0,
}

def parse_glslp(path):
    kv = {}
    for line in open(path):
        line = line.split('#', 1)[0].strip()
        m = re.match(r'([A-Za-z_0-9]+)\s*=\s*"?([^"]*)"?', line)
        if m: kv[m.group(1)] = m.group(2).strip()
    return kv

def main(repo, out):
    os.makedirs(out, exist_ok=True)
    built = {}
    for preset_id, glslp in (('royale', 'crt/crt-royale.glslp'), ('royale_fake_bloom', 'crt/crt-royale-fake-bloom.glslp')):
        base = os.path.dirname(os.path.join(repo, glslp))
        kv = parse_glslp(os.path.join(repo, glslp))
        passes = []
        for i in range(int(kv['shaders'])):
            src = os.path.normpath(os.path.join(base, kv[f'shader{i}']))
            if src not in built:
                built[src] = build(src, out, DEFINES, SUBS)
            def st(axis):
                return kv.get(f'scale_type_{axis}{i}', kv.get(f'scale_type{i}', 'source'))
            def sc(axis):
                return float(kv.get(f'scale_{axis}{i}', kv.get(f'scale{i}', '1.0')))
            passes.append({
                'name': built[src], 'alias': kv.get(f'alias{i}', ''),
                'filter_linear': kv.get(f'filter_linear{i}', 'false') == 'true',
                'scale_type_x': st('x'), 'scale_x': sc('x'), 'scale_type_y': st('y'), 'scale_y': sc('y'),
                'srgb': kv.get(f'srgb_framebuffer{i}', 'false') == 'true',
                'float': kv.get(f'float_framebuffer{i}', 'false') == 'true',
                'mipmap_input': kv.get(f'mipmap_input{i}', 'false') == 'true',
                'wrap': kv.get(f'texture_wrap_mode{i}', kv.get(f'wrap_mode{i}', 'clamp_to_border')),
            })
        luts = []
        for name in kv['textures'].split(';'):
            png = os.path.normpath(os.path.join(base, kv[name]))
            shutil.copy(png, os.path.join(out, os.path.basename(png)))
            luts.append({'name': name, 'file': os.path.basename(png),
                         'linear': kv.get(f'{name}_linear', 'false') == 'true',
                         'mipmap': kv.get(f'{name}_mipmap', 'false') == 'true',
                         'wrap': kv.get(f'{name}_wrap_mode', 'clamp_to_border')})
        json.dump({'id': preset_id, 'source': glslp, 'passes': passes, 'luts': luts, 'params': PARAMS},
                  open(os.path.join(out, preset_id + '.json'), 'w'), indent=1)
        print(f'{preset_id}: {len(passes)} passes, {len(luts)} LUTs')

if __name__ == '__main__':
    main(sys.argv[1], sys.argv[2])
