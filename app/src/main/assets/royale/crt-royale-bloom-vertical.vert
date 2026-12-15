// crt-royale-bloom-vertical (VERTEX) - crt-royale by TroggleMonkey, GPL-2.0-or-later.
// Generated from libretro/glsl-shaders by tools/royale_gles.py: preprocessed for
// GLES 3.00 and 81 file-scope initialisers moved into _royale_init_globals().
// Original, unmodified source: third_party/crt-royale/
precision highp float;
precision highp int;
float crt_gamma_static;
float lcd_gamma_static;
float levels_contrast_static;
float levels_autodim_temp;
float halation_weight_static;
float diffusion_weight_static;
float bloom_underestimate_levels_static;
float bloom_excess_static;
float bloom_approx_filter_static;
float beam_num_scanlines;
bool beam_generalized_gaussian;
float beam_antialias_level;
float beam_min_sigma_static;
float beam_max_sigma_static;
float beam_spot_shape_function;
float beam_spot_power_static;
float beam_min_shape_static;
float beam_max_shape_static;
float beam_shape_power_static;
float beam_horiz_filter_static;
float beam_horiz_sigma_static;
float beam_horiz_linear_rgb_weight_static;
bool beam_misconvergence;
vec2 convergence_offsets_r_static;
vec2 convergence_offsets_g_static;
vec2 convergence_offsets_b_static;
bool interlace_detect;
bool interlace_1080i_static;
bool interlace_bff_static;
float aa_level;
float aa_filter;
bool aa_temporal;
vec2 aa_subpixel_r_offset_static;
float aa_cubic_c_static;
float aa_gauss_sigma_static;
float mask_type_static;
float mask_sample_mode_static;
float mask_specify_num_triads_static;
float mask_triad_size_desired_static;
float mask_num_triads_desired_static;
float mask_sinc_lobes;
float mask_min_allowed_triad_size;
float geom_mode_static;
float geom_radius_static;
float geom_view_dist_static;
vec2 geom_tilt_angle_static;
float geom_aspect_ratio_static;
vec2 geom_overscan_static;
bool geom_force_correct_tangent_matrix;
float border_size_static;
float border_darkness_static;
float border_compress_static;
float bloom_approx_size_x;
float bloom_approx_size_x_for_fake;
vec2 mask_resize_viewport_scale;
float geom_max_aspect_ratio;
vec2 mask_texture_small_size;
vec2 mask_texture_large_size;
float mask_triads_per_tile;
float mask_grille14_avg_color;
float mask_grille15_avg_color;
float mask_slot_avg_color;
float mask_shadow_avg_color;
float max_aa_base_pixel_border;
float mask_resize_num_tiles;
float mask_start_texels;
float pi;
float under_half;
float gba_gamma;
 uniform mediump float crt_gamma;
 uniform mediump float lcd_gamma;
 uniform mediump float levels_contrast;
 uniform mediump float halation_weight;
 uniform mediump float diffusion_weight;
 uniform mediump float bloom_underestimate_levels;
 uniform mediump float bloom_excess;
 uniform mediump float beam_min_sigma;
 uniform mediump float beam_max_sigma;
 uniform mediump float beam_spot_power;
 uniform mediump float beam_min_shape;
 uniform mediump float beam_max_shape;
 uniform mediump float beam_shape_power;
 uniform mediump float beam_horiz_sigma;
  uniform mediump float beam_horiz_filter;
  uniform mediump float beam_horiz_linear_rgb_weight;
 uniform mediump float convergence_offset_x_r;
 uniform mediump float convergence_offset_x_g;
 uniform mediump float convergence_offset_x_b;
 uniform mediump float convergence_offset_y_r;
 uniform mediump float convergence_offset_y_g;
 uniform mediump float convergence_offset_y_b;
        uniform mediump float mask_type;
 uniform mediump float mask_specify_num_triads;
    uniform mediump float mask_triad_size_desired;
 uniform mediump float mask_sample_mode_desired;
 uniform mediump float mask_num_triads_desired;
 uniform mediump float aa_subpixel_r_offset_x_runtime;
 uniform mediump float aa_subpixel_r_offset_y_runtime;
  uniform mediump float aa_cubic_c;
  uniform mediump float aa_gauss_sigma;
 uniform mediump float geom_mode_runtime;
 uniform mediump float geom_radius;
 uniform mediump float geom_view_dist;
 uniform mediump float geom_tilt_angle_x;
 uniform mediump float geom_tilt_angle_y;
 uniform mediump float geom_aspect_ratio_x;
 uniform mediump float geom_aspect_ratio_y;
 uniform mediump float geom_overscan_x;
 uniform mediump float geom_overscan_y;
 uniform mediump float border_size;
 uniform mediump float border_darkness;
 uniform mediump float border_compress;
 uniform mediump float interlace_bff;
 uniform mediump float interlace_1080i;
 vec2 get_aspect_vector( float geom_aspect_ratio)
{
    float geom_clamped_aspect_ratio =
        min(geom_aspect_ratio, geom_max_aspect_ratio);
    vec2 geom_aspect =
        normalize(vec2(geom_clamped_aspect_ratio, 1.0));
    return geom_aspect;
}
 vec2 get_geom_overscan_vector()
{
    return vec2(geom_overscan_x, geom_overscan_y);
}
 vec2 get_geom_tilt_angle_vector()
{
    return vec2(geom_tilt_angle_x, geom_tilt_angle_y);
}
 vec3 get_convergence_offsets_x_vector()
{
    return vec3(convergence_offset_x_r, convergence_offset_x_g,
        convergence_offset_x_b);
}
 vec3 get_convergence_offsets_y_vector()
{
    return vec3(convergence_offset_y_r, convergence_offset_y_g,
        convergence_offset_y_b);
}
 vec2 get_convergence_offsets_r_vector()
{
    return vec2(convergence_offset_x_r, convergence_offset_y_r);
}
 vec2 get_convergence_offsets_g_vector()
{
    return vec2(convergence_offset_x_g, convergence_offset_y_g);
}
 vec2 get_convergence_offsets_b_vector()
{
    return vec2(convergence_offset_x_b, convergence_offset_y_b);
}
 vec2 get_aa_subpixel_r_offset()
{
            return aa_subpixel_r_offset_static;
}
 float get_mask_amplify()
{
    float mask_grille_amplify = 1.0/float(mask_grille15_avg_color);
    float mask_slot_amplify = 1.0/mask_slot_avg_color;
    float mask_shadow_amplify = 1.0/mask_shadow_avg_color;
    return mask_type < 0.5 ? mask_grille_amplify :
        mask_type < 1.5 ? mask_slot_amplify :
        mask_shadow_amplify;
}
 float get_mask_sample_mode()
{
            return mask_sample_mode_desired;
}
float ntsc_gamma;
float pal_gamma;
float crt_reference_gamma_high;
float crt_reference_gamma_low;
float lcd_reference_gamma;
float crt_office_gamma;
float lcd_office_gamma;
bool assume_opaque_alpha;
    float get_crt_gamma() { return crt_gamma; }
    float get_gba_gamma() { return gba_gamma; }
    float get_lcd_gamma() { return lcd_gamma; }
    float get_intermediate_gamma() { return ntsc_gamma; }
        float get_input_gamma() { return get_crt_gamma(); }
        float get_output_gamma() { return get_lcd_gamma(); }
bool linearize_input;
        float get_pass_input_gamma() { return 1.0; }
bool gamma_encode_output;
        float get_pass_output_gamma() { return 1.0; }
 vec4 encode_output( vec4 color)
{
    if(gamma_encode_output)
    {
        if(assume_opaque_alpha)
        {
            return vec4(pow(color.rgb, vec3(1.0/get_pass_output_gamma())), 1.0);
        }
        else
        {
            return vec4(pow(color.rgb, vec3(1.0/get_pass_output_gamma())), color.a);
        }
    }
    else
    {
        return color;
    }
}
 vec4 decode_input( vec4 color)
{
    if(linearize_input)
    {
        if(assume_opaque_alpha)
        {
            return vec4(pow(color.rgb, vec3(get_pass_input_gamma())), 1.0);
        }
        else
        {
            return vec4(pow(color.rgb, vec3(get_pass_input_gamma())), color.a);
        }
    }
    else
    {
        return color;
    }
}
 vec4 decode_gamma_input( vec4 color, vec3 gamma)
{
    if(assume_opaque_alpha)
    {
        return vec4(pow(color.rgb, gamma), 1.0);
    }
    else
    {
        return vec4(pow(color.rgb, gamma), color.a);
    }
}
 vec4 tex2D_linearize( sampler2D tex, vec2 tex_coords)
{ return decode_input(texture(tex, tex_coords)); }
 vec4 tex2D_linearize( sampler2D tex, vec3 tex_coords)
{ return decode_input(texture(tex, tex_coords.xy)); }
 vec4 tex2D_linearize( sampler2D tex, vec2 tex_coords, int texel_off)
{ return decode_input(textureLod(tex, tex_coords, float(texel_off))); }
 vec4 tex2D_linearize( sampler2D tex, vec3 tex_coords, int texel_off)
{ return decode_input(textureLod(tex, tex_coords.xy, float(texel_off))); }
 vec4 tex2Dlod_linearize( sampler2D tex, vec4 tex_coords)
{ return decode_input(textureLod(tex, tex_coords.xy, 0.0)); }
 vec4 tex2Dlod_linearize( sampler2D tex, vec4 tex_coords, int texel_off)
{ return decode_input(textureLod(tex, tex_coords.xy, float(texel_off))); }
 vec4 tex2Dlod_linearize_gamma( sampler2D tex, vec4 tex_coords, vec3 gamma)
{ return decode_gamma_input(textureLod(tex, tex_coords.xy, 0.0), gamma); }
 vec4 tex2Dlod_linearize_gamma( sampler2D tex, vec4 tex_coords, int texel_off, vec3 gamma)
{ return decode_gamma_input(textureLod(tex, tex_coords.xy, float(texel_off)), gamma); }
 float get_dynamic_loop_size( float magnification_scale)
{
    float min_samples_float = 2.0 * mask_sinc_lobes / magnification_scale;
    float min_samples_m4 = ceil(min_samples_float * 0.25) * 4.0;
        float max_samples_m4 = min(128.0, float(ceil( float(2.0 * mask_sinc_lobes * vec2(mask_texture_small_size).x/float(float(ceil( mask_min_allowed_triad_size * mask_triads_per_tile)))) * 0.25) * 4.0));
    return min(min_samples_m4, max_samples_m4);
}
vec2 get_first_texel_tile_uv_and_dist( vec2 tex_uv,
    vec2 tex_size, float dr,
    float input_tiles_per_texture_r, float samples,
    bool vertical)
{
    vec2 curr_texel = tex_uv * tex_size;
    vec2 prev_texel =
        floor(curr_texel - vec2(under_half)) + vec2(0.5);
    vec2 first_texel = prev_texel - vec2(samples/2.0 - 1.0);
    vec2 first_texel_uv_wrap_2D = first_texel * dr;
    vec2 first_texel_dist_2D = curr_texel - first_texel;
    vec2 first_texel_tile_uv_wrap_2D =
        first_texel_uv_wrap_2D * input_tiles_per_texture_r;
    vec2 coord_negative =
        vec2((first_texel_tile_uv_wrap_2D.x < 0.),(first_texel_tile_uv_wrap_2D.y < 0.));
    vec2 first_texel_tile_uv_2D =
        (fract(first_texel_tile_uv_wrap_2D)) + coord_negative;
    vec2 tile_u_and_dist =
        vec2(first_texel_tile_uv_2D.x, first_texel_dist_2D.x);
    vec2 tile_v_and_dist =
        vec2(first_texel_tile_uv_2D.y, first_texel_dist_2D.y);
    return vertical ? tile_v_and_dist : tile_u_and_dist;
}
 vec4 tex2Dlod0try( sampler2D tex, vec2 tex_uv)
{
            return texture(tex, tex_uv);
}
vec3 downsample_vertical_sinc_tiled( sampler2D tex,
    vec2 tex_uv, vec2 tex_size, float dr,
    float magnification_scale, float tile_size_uv_r)
{
        int samples = int(float(ceil( float(2.0 * mask_sinc_lobes * vec2(mask_texture_small_size).x/float(float(ceil( mask_min_allowed_triad_size * mask_triads_per_tile)))) * 0.25) * 4.0));
    float input_tiles_per_texture_r = 1.0/tile_size_uv_r;
    vec2 first_texel_tile_r_and_dist = get_first_texel_tile_uv_and_dist(
        tex_uv, tex_size, dr, input_tiles_per_texture_r, float(samples), true);
    vec4 first_texel_tile_uv_rrrr = first_texel_tile_r_and_dist.xxxx;
    vec4 first_dist_unscaled = first_texel_tile_r_and_dist.yyyy;
    float tile_dr = dr * input_tiles_per_texture_r;
    int i_base = 0;
    vec4 weight_sum = vec4(0.0);
    vec3 pixel_color = vec3(0.0);
    int i_step = 4;
        for(int i = 0; i < samples; i += i_step)
        {
            vec4 true_i = vec4(i_base + i) + vec4(0.0, 1.0, 2.0, 3.0); vec4 tile_uv_r = (fract(first_texel_tile_uv_rrrr + true_i * tile_dr)); vec4 tex_uv_r = tile_uv_r * tile_size_uv_r;; vec3 new_sample0 = tex2Dlod0try(tex, vec2(tex_uv.x, tex_uv_r.x)).rgb; vec3 new_sample1 = tex2Dlod0try(tex, vec2(tex_uv.x, tex_uv_r.y)).rgb; vec3 new_sample2 = tex2Dlod0try(tex, vec2(tex_uv.x, tex_uv_r.z)).rgb; vec3 new_sample3 = tex2Dlod0try(tex, vec2(tex_uv.x, tex_uv_r.w)).rgb; vec4 dist = magnification_scale * abs(first_dist_unscaled - true_i); vec4 pi_dist = pi * dist; vec4 pi_dist_over_lobes = float(pi/mask_sinc_lobes) * dist; vec4 weights = min(sin(pi_dist) * sin(pi_dist_over_lobes) / (pi_dist*pi_dist_over_lobes), vec4(1.0));; pixel_color += new_sample0 * weights.xxx; pixel_color += new_sample1 * weights.yyy; pixel_color += new_sample2 * weights.zzz; pixel_color += new_sample3 * weights.www; weight_sum += weights;;;
        }
    vec2 weight_sum_reduce = weight_sum.xy + weight_sum.zw;
    vec3 scalar_weight_sum = vec3(weight_sum_reduce.x +
        weight_sum_reduce.y);
    return (pixel_color/scalar_weight_sum);
}
vec3 downsample_horizontal_sinc_tiled( sampler2D tex,
    vec2 tex_uv, vec2 tex_size, float dr,
    float magnification_scale, float tile_size_uv_r)
{
        int samples = int(float(ceil( float(2.0 * mask_sinc_lobes * vec2(mask_texture_small_size).x/float(float(ceil( mask_min_allowed_triad_size * mask_triads_per_tile)))) * 0.25) * 4.0));
    float input_tiles_per_texture_r = 1.0/tile_size_uv_r;
    vec2 first_texel_tile_r_and_dist = get_first_texel_tile_uv_and_dist(
        tex_uv, tex_size, dr, input_tiles_per_texture_r, float(samples), false);
    vec4 first_texel_tile_uv_rrrr = first_texel_tile_r_and_dist.xxxx;
    vec4 first_dist_unscaled = first_texel_tile_r_and_dist.yyyy;
    float tile_dr = dr * input_tiles_per_texture_r;
    int i_base = 0;
    vec4 weight_sum = vec4(0.0);
    vec3 pixel_color = vec3(0.0);
    int i_step = 4;
        for(int i = 0; i < samples; i += i_step)
        {
            vec4 true_i = vec4(i_base + i) + vec4(0.0, 1.0, 2.0, 3.0); vec4 tile_uv_r = (fract(first_texel_tile_uv_rrrr + true_i * tile_dr)); vec4 tex_uv_r = tile_uv_r * tile_size_uv_r;; vec3 new_sample0 = tex2Dlod0try(tex, vec2(tex_uv_r.x, tex_uv.y)).rgb; vec3 new_sample1 = tex2Dlod0try(tex, vec2(tex_uv_r.y, tex_uv.y)).rgb; vec3 new_sample2 = tex2Dlod0try(tex, vec2(tex_uv_r.z, tex_uv.y)).rgb; vec3 new_sample3 = tex2Dlod0try(tex, vec2(tex_uv_r.w, tex_uv.y)).rgb; vec4 dist = magnification_scale * abs(first_dist_unscaled - true_i); vec4 pi_dist = pi * dist; vec4 pi_dist_over_lobes = float(pi/mask_sinc_lobes) * dist; vec4 weights = min(sin(pi_dist) * sin(pi_dist_over_lobes) / (pi_dist*pi_dist_over_lobes), vec4(1.0));; pixel_color += new_sample0 * weights.xxx; pixel_color += new_sample1 * weights.yyy; pixel_color += new_sample2 * weights.zzz; pixel_color += new_sample3 * weights.www; weight_sum += weights;;;
        }
    vec2 weight_sum_reduce = weight_sum.xy + weight_sum.zw;
    vec3 scalar_weight_sum = vec3(weight_sum_reduce.x +
        weight_sum_reduce.y);
    return (pixel_color/scalar_weight_sum);
}
vec2 get_resized_mask_tile_size( vec2 estimated_viewport_size,
    vec2 estimated_mask_resize_output_size,
    bool solemnly_swear_same_inputs_for_every_pass)
{
    float tile_aspect_ratio_inv =
        vec2(mask_texture_small_size).y/vec2(mask_texture_small_size).x;
    float tile_aspect_ratio = 1.0/tile_aspect_ratio_inv;
    vec2 tile_aspect = vec2(1.0, tile_aspect_ratio_inv);
    float desired_tile_size_x = mask_triads_per_tile * mix(mask_triad_size_desired,estimated_viewport_size.x / mask_num_triads_desired,mask_specify_num_triads);
    if(get_mask_sample_mode() > 0.5)
    {
        return desired_tile_size_x * tile_aspect;
    }
    float temp_tile_size_x =
        min(desired_tile_size_x, vec2(mask_texture_small_size).x);
    vec2 temp_tile_size = temp_tile_size_x * tile_aspect;
    vec2 min_tile_size =
        float(ceil( mask_min_allowed_triad_size * mask_triads_per_tile)) * tile_aspect;
    vec2 max_tile_size =
        estimated_mask_resize_output_size / mask_resize_num_tiles;
    vec2 clamped_tile_size =
        clamp(temp_tile_size, min_tile_size, max_tile_size);
    float x_tile_size_from_y =
        clamped_tile_size.y * tile_aspect_ratio;
    float y_tile_size_from_x = mix(clamped_tile_size.y,clamped_tile_size.x * tile_aspect_ratio_inv,float(solemnly_swear_same_inputs_for_every_pass));
    vec2 reclamped_tile_size = vec2(
        min(clamped_tile_size.x, x_tile_size_from_y),
        min(clamped_tile_size.y, y_tile_size_from_x));
    vec2 final_resized_tile_size =
        floor(reclamped_tile_size + vec2((max(abs(0.0), 0.0000152587890625))));
    return final_resized_tile_size;
}
vec4 get_mask_sampling_parameters( vec2 mask_resize_texture_size,
    vec2 mask_resize_video_size, vec2 true_viewport_size,
    out vec2 mask_tiles_per_screen)
{
    float mask_sample_mode = get_mask_sample_mode();
    vec2 mask_resize_tile_size = get_resized_mask_tile_size(
        true_viewport_size, mask_resize_video_size, false);
    if(mask_sample_mode < 0.5)
    {
        vec2 mask_tile_uv_size = mask_resize_tile_size /
            mask_resize_texture_size;
        vec2 skipped_tiles = mask_start_texels/mask_resize_tile_size;
        vec2 mask_tile_start_uv = skipped_tiles * mask_tile_uv_size;
        mask_tiles_per_screen = true_viewport_size / mask_resize_tile_size;
        return vec4(mask_tile_start_uv, mask_tile_uv_size);
    }
    else
    {
        vec2 mask_tile_uv_size = vec2(1.0);
        vec2 mask_tile_start_uv = vec2(0.0);
        if(mask_sample_mode > 1.5)
        {
            mask_tiles_per_screen = true_viewport_size/mask_texture_large_size;
        }
        else
        {
            mask_tiles_per_screen = true_viewport_size / mask_resize_tile_size;
        }
        return vec4(mask_tile_start_uv, mask_tile_uv_size);
    }
}
vec2 convert_phosphor_tile_uv_wrap_to_tex_uv( vec2 tile_uv_wrap,
    vec4 mask_tile_start_uv_and_size)
{
    if(get_mask_sample_mode() < 0.5)
    {
            vec2 tile_uv = (fract(tile_uv_wrap * 0.5)) * 2.0;
        vec2 mask_tex_uv = mask_tile_start_uv_and_size.xy +
            tile_uv * mask_tile_start_uv_and_size.zw;
        return mask_tex_uv;
    }
    else
    {
        return tile_uv_wrap;
    }
}
in vec4 VertexCoord;
in vec4 COLOR;
in vec4 TexCoord;
out vec4 COL0;
out vec4 TEX0;
out vec2 tex_uv;
out vec2 bloom_dxdy;
out float bloom_sigma_runtime;
vec4 _oPosition1;
uniform mat4 MVPMatrix;
uniform mediump int FrameDirection;
uniform mediump int FrameCount;
uniform mediump vec2 OutputSize;
uniform mediump vec2 TextureSize;
uniform mediump vec2 InputSize;
float max_viewport_size_x;
float bloom_diff_thresh_;
 float get_min_sigma_to_blur_triad( float triad_size,
    float thresh)
{
    return -0.05168 + 0.6113*triad_size -
        1.122*triad_size*sqrt(0.000416 + thresh);
}
void _royale_init_globals()
{
    crt_gamma_static = 2.5;
    lcd_gamma_static = 2.2;
    levels_contrast_static = 1.0;
    levels_autodim_temp = 0.5;
    halation_weight_static = 0.0;
    diffusion_weight_static = 0.075;
    bloom_underestimate_levels_static = 0.8;
    bloom_excess_static = 0.0;
    bloom_approx_filter_static = 2.0;
    beam_num_scanlines = 3.0;
    beam_generalized_gaussian = true;
    beam_antialias_level = 1.0;
    beam_min_sigma_static = 0.02;
    beam_max_sigma_static = 0.3;
    beam_spot_shape_function = 0.0;
    beam_spot_power_static = 1.0/3.0;
    beam_min_shape_static = 2.0;
    beam_max_shape_static = 4.0;
    beam_shape_power_static = 1.0/4.0;
    beam_horiz_filter_static = 0.0;
    beam_horiz_sigma_static = 0.35;
    beam_horiz_linear_rgb_weight_static = 1.0;
    beam_misconvergence = true;
    convergence_offsets_r_static = vec2(0.1, 0.2);
    convergence_offsets_g_static = vec2(0.3, 0.4);
    convergence_offsets_b_static = vec2(0.5, 0.6);
    interlace_detect = false;
    interlace_1080i_static = false;
    interlace_bff_static = false;
    aa_level = 12.0;
    aa_filter = 6.0;
    aa_temporal = false;
    aa_subpixel_r_offset_static = vec2(-1.0/3.0, 0.0);
    aa_cubic_c_static = 0.5;
    aa_gauss_sigma_static = 0.5;
    mask_type_static = 1.0;
    mask_sample_mode_static = 0.0;
    mask_specify_num_triads_static = 0.0;
    mask_triad_size_desired_static = 24.0 / 8.0;
    mask_num_triads_desired_static = 480.0;
    mask_sinc_lobes = 3.0;
    mask_min_allowed_triad_size = 2.0;
    geom_mode_static = 0.0;
    geom_radius_static = 2.0;
    geom_view_dist_static = 2.0;
    geom_tilt_angle_static = vec2(0.0, 0.0);
    geom_aspect_ratio_static = 1.313069909;
    geom_overscan_static = vec2(1.0, 1.0);
    geom_force_correct_tangent_matrix = true;
    border_size_static = 0.015;
    border_darkness_static = 2.0;
    border_compress_static = 2.5;
    bloom_approx_size_x = 320.0;
    bloom_approx_size_x_for_fake = 400.0;
    mask_resize_viewport_scale = vec2(0.0625, 0.0625);
    geom_max_aspect_ratio = 16.0/9.0;
    mask_texture_small_size = vec2(64.0, 64.0);
    mask_texture_large_size = vec2(512.0, 512.0);
    mask_triads_per_tile = 8.0;
    mask_grille14_avg_color = 50.6666666/255.0;
    mask_grille15_avg_color = 53.0/255.0;
    mask_slot_avg_color = 46.0/255.0;
    mask_shadow_avg_color = 41.0/255.0;
    max_aa_base_pixel_border = 0.0;
    mask_resize_num_tiles = 1.0 + 1.0;
    mask_start_texels = 0.0;
    pi = 3.141592653589;
    under_half = 0.4995;
    gba_gamma = 3.5;
    ntsc_gamma = 2.2;
    pal_gamma = 2.8;
    crt_reference_gamma_high = 2.5;
    crt_reference_gamma_low = 2.35;
    lcd_reference_gamma = 2.5;
    crt_office_gamma = 2.2;
    lcd_office_gamma = 2.2;
    assume_opaque_alpha = false;
    linearize_input = false;
    gamma_encode_output = false;
    max_viewport_size_x = 1080.0*1024.0*(4.0/3.0);
    bloom_diff_thresh_ = 1.0/256.0;
}
void main()
{
    _royale_init_globals();
    gl_Position = MVPMatrix * VertexCoord;
    TEX0.xy = TexCoord.xy;
 tex_uv = TEX0.xy * 1.0001;
    vec2 dxdy_scale = InputSize.xy/OutputSize.xy;
    vec2 dxdy = dxdy_scale/TextureSize.xy;
    bloom_dxdy = vec2(0.0, dxdy.y);
    float mask_tile_size_x = get_resized_mask_tile_size(
        OutputSize.xy, OutputSize.xy * mask_resize_viewport_scale, false).x;
    bloom_sigma_runtime = get_min_sigma_to_blur_triad(
        mask_tile_size_x / mask_triads_per_tile, bloom_diff_thresh_);
}
