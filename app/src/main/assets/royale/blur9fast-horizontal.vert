// blur9fast-horizontal (VERTEX) - crt-royale by TroggleMonkey, GPL-2.0-or-later.
// Generated from libretro/glsl-shaders by tools/royale_gles.py: preprocessed for
// GLES 3.00 and 25 file-scope initialisers moved into _royale_init_globals().
// Original, unmodified source: third_party/crt-royale/
precision highp float;
precision highp int;
float ntsc_gamma;
float pal_gamma;
float crt_reference_gamma_high;
float crt_reference_gamma_low;
float lcd_reference_gamma;
float crt_office_gamma;
float lcd_office_gamma;
bool assume_opaque_alpha;
    float get_crt_gamma() { return crt_reference_gamma_high; }
    float get_gba_gamma() { return 3.5; }
    float get_lcd_gamma() { return lcd_office_gamma; }
    float get_intermediate_gamma() { return ntsc_gamma; }
        float get_input_gamma() { return ntsc_gamma; }
        float get_output_gamma() { return ntsc_gamma; }
bool linearize_input;
        float get_pass_input_gamma() { return 1.0; }
bool gamma_encode_output;
        float get_pass_output_gamma() { return 1.0; }
vec4 decode_input(vec4 color)
{
    if(linearize_input = true)
    {
        if(assume_opaque_alpha = true)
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
vec4 encode_output(vec4 color)
{
    if(gamma_encode_output = true)
    {
        if(assume_opaque_alpha = true)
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
float blur3_std_dev;
float blur4_std_dev;
float blur5_std_dev;
float blur6_std_dev;
float blur7_std_dev;
float blur8_std_dev;
float blur9_std_dev;
float blur10_std_dev;
float blur11_std_dev;
float blur12_std_dev;
float blur17_std_dev;
float blur25_std_dev;
float blur31_std_dev;
float blur43_std_dev;
float error_blurring;
vec4 erf6(vec4 x)
{
 vec4 one = vec4(1.0);
 vec4 sign_x = sign(x);
 vec4 t = one/(one + 0.47047*abs(x));
 vec4 result = one - t*(0.3480242 + t*(-0.0958798 + t*0.7478556))*
  exp(-(x*x));
 return result * sign_x;
}
vec3 erf6(vec3 x)
{
 vec3 one = vec3(1.0);
 vec3 sign_x = sign(x);
 vec3 t = one/(one + 0.47047*abs(x));
 vec3 result = one - t*(0.3480242 + t*(-0.0958798 + t*0.7478556))*
  exp(-(x*x));
 return result * sign_x;
}
vec2 erf6(vec2 x)
{
 vec2 one = vec2(1.0);
 vec2 sign_x = sign(x);
 vec2 t = one/(one + 0.47047*abs(x));
 vec2 result = one - t*(0.3480242 + t*(-0.0958798 + t*0.7478556))*
  exp(-(x*x));
 return result * sign_x;
}
float erf6(float x)
{
 float sign_x = sign(x);
 float t = 1.0/(1.0 + 0.47047*abs(x));
 float result = 1.0 - t*(0.3480242 + t*(-0.0958798 + t*0.7478556))*
  exp(-(x*x));
 return result * sign_x;
}
vec4 erft(vec4 x)
{
 return tanh(1.202760580 * x);
}
vec3 erft(vec3 x)
{
 return tanh(1.202760580 * x);
}
vec2 erft(vec2 x)
{
 return tanh(1.202760580 * x);
}
float erft(float x)
{
 return tanh(1.202760580 * x);
}
vec4 erf(vec4 x)
{
  return erf6(x);
}
vec3 erf(vec3 x)
{
  return erf6(x);
}
vec2 erf(vec2 x)
{
  return erf6(x);
}
float erf(float x)
{
  return erf6(x);
}
vec4 gamma_impl(vec4 s, vec4 s_inv)
{
 vec4 g = vec4(1.12906830989);
 vec4 c0 = vec4(0.8109119309638332633713423362694399653724431);
 vec4 c1 = vec4(0.4808354605142681877121661197951496120000040);
 vec4 e = vec4(2.71828182845904523536028747135266249775724709);
 vec4 sph = s + vec4(0.5);
 vec4 lanczos_sum = c0 + c1/(s + vec4(1.0));
 vec4 base = (sph + g)/e;
 return (pow(base, sph) * lanczos_sum) * s_inv;
}
vec3 gamma_impl(vec3 s, vec3 s_inv)
{
 vec3 g = vec3(1.12906830989);
 vec3 c0 = vec3(0.8109119309638332633713423362694399653724431);
 vec3 c1 = vec3(0.4808354605142681877121661197951496120000040);
 vec3 e = vec3(2.71828182845904523536028747135266249775724709);
 vec3 sph = s + vec3(0.5);
 vec3 lanczos_sum = c0 + c1/(s + vec3(1.0));
 vec3 base = (sph + g)/e;
 return (pow(base, sph) * lanczos_sum) * s_inv;
}
vec2 gamma_impl(vec2 s, vec2 s_inv)
{
 vec2 g = vec2(1.12906830989);
 vec2 c0 = vec2(0.8109119309638332633713423362694399653724431);
 vec2 c1 = vec2(0.4808354605142681877121661197951496120000040);
 vec2 e = vec2(2.71828182845904523536028747135266249775724709);
 vec2 sph = s + vec2(0.5);
 vec2 lanczos_sum = c0 + c1/(s + vec2(1.0));
 vec2 base = (sph + g)/e;
 return (pow(base, sph) * lanczos_sum) * s_inv;
}
float gamma_impl(float s, float s_inv)
{
 float g = 1.12906830989;
 float c0 = 0.8109119309638332633713423362694399653724431;
 float c1 = 0.4808354605142681877121661197951496120000040;
 float e = 2.71828182845904523536028747135266249775724709;
 float sph = s + 0.5;
 float lanczos_sum = c0 + c1/(s + 1.0);
 float base = (sph + g)/e;
 return (pow(base, sph) * lanczos_sum) * s_inv;
}
vec4 gamma(vec4 s)
{
 return gamma_impl(s, vec4(1.0)/s);
}
vec3 gamma(vec3 s)
{
 return gamma_impl(s, vec3(1.0)/s);
}
vec2 gamma(vec2 s)
{
 return gamma_impl(s, vec2(1.0)/s);
}
float gamma(float s)
{
 return gamma_impl(s, 1.0/s);
}
vec4 ligamma_small_z_impl(vec4 s, vec4 z, vec4 s_inv)
{
 vec4 scale = pow(z, s);
 vec4 sum = s_inv;
 vec4 z_sq = z*z;
 vec4 denom1 = s + vec4(1.0);
 vec4 denom2 = 2.0*s + vec4(4.0);
 vec4 denom3 = 6.0*s + vec4(18.0);
 sum -= z/denom1;
 sum += z_sq/denom2;
 sum -= z * z_sq/denom3;
 return scale * sum;
}
vec3 ligamma_small_z_impl(vec3 s, vec3 z, vec3 s_inv)
{
 vec3 scale = pow(z, s);
 vec3 sum = s_inv;
 vec3 z_sq = z*z;
 vec3 denom1 = s + vec3(1.0);
 vec3 denom2 = 2.0*s + vec3(4.0);
 vec3 denom3 = 6.0*s + vec3(18.0);
 sum -= z/denom1;
 sum += z_sq/denom2;
 sum -= z * z_sq/denom3;
 return scale * sum;
}
vec2 ligamma_small_z_impl(vec2 s, vec2 z, vec2 s_inv)
{
 vec2 scale = pow(z, s);
 vec2 sum = s_inv;
 vec2 z_sq = z*z;
 vec2 denom1 = s + vec2(1.0);
 vec2 denom2 = 2.0*s + vec2(4.0);
 vec2 denom3 = 6.0*s + vec2(18.0);
 sum -= z/denom1;
 sum += z_sq/denom2;
 sum -= z * z_sq/denom3;
 return scale * sum;
}
float ligamma_small_z_impl(float s, float z, float s_inv)
{
 float scale = pow(z, s);
 float sum = s_inv;
 float z_sq = z*z;
 float denom1 = s + 1.0;
 float denom2 = 2.0*s + 4.0;
 float denom3 = 6.0*s + 18.0;
 sum -= z/denom1;
 sum += z_sq/denom2;
 sum -= z * z_sq/denom3;
 return scale * sum;
}
vec4 uigamma_large_z_impl(vec4 s, vec4 z)
{
 vec4 numerator = pow(z, s) * exp(-z);
 vec4 denom = vec4(7.0) + z - s;
 denom = vec4(5.0) + z - s + (3.0*s - vec4(9.0))/denom;
 denom = vec4(3.0) + z - s + (2.0*s - vec4(4.0))/denom;
 denom = vec4(1.0) + z - s + (s - vec4(1.0))/denom;
 return numerator / denom;
}
vec3 uigamma_large_z_impl(vec3 s, vec3 z)
{
 vec3 numerator = pow(z, s) * exp(-z);
 vec3 denom = vec3(7.0) + z - s;
 denom = vec3(5.0) + z - s + (3.0*s - vec3(9.0))/denom;
 denom = vec3(3.0) + z - s + (2.0*s - vec3(4.0))/denom;
 denom = vec3(1.0) + z - s + (s - vec3(1.0))/denom;
 return numerator / denom;
}
vec2 uigamma_large_z_impl(vec2 s, vec2 z)
{
 vec2 numerator = pow(z, s) * exp(-z);
 vec2 denom = vec2(7.0) + z - s;
 denom = vec2(5.0) + z - s + (3.0*s - vec2(9.0))/denom;
 denom = vec2(3.0) + z - s + (2.0*s - vec2(4.0))/denom;
 denom = vec2(1.0) + z - s + (s - vec2(1.0))/denom;
 return numerator / denom;
}
float uigamma_large_z_impl(float s, float z)
{
 float numerator = pow(z, s) * exp(-z);
 float denom = 7.0 + z - s;
 denom = 5.0 + z - s + (3.0*s - 9.0)/denom;
 denom = 3.0 + z - s + (2.0*s - 4.0)/denom;
 denom = 1.0 + z - s + (s - 1.0)/denom;
 return numerator / denom;
}
vec4 normalized_ligamma_impl(vec4 s, vec4 z,
    vec4 s_inv, vec4 gamma_s_inv)
{
 vec4 thresh = vec4(0.775075);
 bvec4 z_is_large = greaterThan(z , thresh);
 vec4 z_size_check = vec4(z_is_large.x ? 1.0 : 0.0, z_is_large.y ? 1.0 : 0.0, z_is_large.z ? 1.0 : 0.0, z_is_large.w ? 1.0 : 0.0);
 vec4 large_z = vec4(1.0) - uigamma_large_z_impl(s, z) * gamma_s_inv;
 vec4 small_z = ligamma_small_z_impl(s, z, s_inv) * gamma_s_inv;
 return large_z * vec4(z_size_check) + small_z * vec4(z_size_check);
}
vec3 normalized_ligamma_impl(vec3 s, vec3 z,
    vec3 s_inv, vec3 gamma_s_inv)
{
 vec3 thresh = vec3(0.775075);
 bvec3 z_is_large = greaterThan(z , thresh);
 vec3 z_size_check = vec3(z_is_large.x ? 1.0 : 0.0, z_is_large.y ? 1.0 : 0.0, z_is_large.z ? 1.0 : 0.0);
 vec3 large_z = vec3(1.0) - uigamma_large_z_impl(s, z) * gamma_s_inv;
 vec3 small_z = ligamma_small_z_impl(s, z, s_inv) * gamma_s_inv;
 return large_z * vec3(z_size_check) + small_z * vec3(z_size_check);
}
vec2 normalized_ligamma_impl(vec2 s, vec2 z,
    vec2 s_inv, vec2 gamma_s_inv)
{
 vec2 thresh = vec2(0.775075);
 bvec2 z_is_large = greaterThan(z , thresh);
 vec2 z_size_check = vec2(z_is_large.x ? 1.0 : 0.0, z_is_large.y ? 1.0 : 0.0);
 vec2 large_z = vec2(1.0) - uigamma_large_z_impl(s, z) * gamma_s_inv;
 vec2 small_z = ligamma_small_z_impl(s, z, s_inv) * gamma_s_inv;
 return large_z * vec2(z_size_check) + small_z * vec2(z_size_check);
}
float normalized_ligamma_impl(float s, float z,
    float s_inv, float gamma_s_inv)
{
 float thresh = 0.775075;
 float z_size_check = 0.0;
 if (z > thresh) z_size_check = 1.0;
 float large_z = 1.0 - uigamma_large_z_impl(s, z) * gamma_s_inv;
 float small_z = ligamma_small_z_impl(s, z, s_inv) * gamma_s_inv;
 return large_z * float(z_size_check) + small_z * float(z_size_check);
}
vec4 normalized_ligamma(vec4 s, vec4 z)
{
 vec4 s_inv = vec4(1.0)/s;
 vec4 gamma_s_inv = vec4(1.0)/gamma_impl(s, s_inv);
 return normalized_ligamma_impl(s, z, s_inv, gamma_s_inv);
}
vec3 normalized_ligamma(vec3 s, vec3 z)
{
 vec3 s_inv = vec3(1.0)/s;
 vec3 gamma_s_inv = vec3(1.0)/gamma_impl(s, s_inv);
 return normalized_ligamma_impl(s, z, s_inv, gamma_s_inv);
}
vec2 normalized_ligamma(vec2 s, vec2 z)
{
 vec2 s_inv = vec2(1.0)/s;
 vec2 gamma_s_inv = vec2(1.0)/gamma_impl(s, s_inv);
 return normalized_ligamma_impl(s, z, s_inv, gamma_s_inv);
}
float normalized_ligamma(float s, float z)
{
 float s_inv = 1.0/s;
 float gamma_s_inv = 1.0/gamma_impl(s, s_inv);
 return normalized_ligamma_impl(s, z, s_inv, gamma_s_inv);
}
vec4 uv2_to_uv4(vec2 tex_uv)
{
    return vec4(tex_uv, 0.0, 0.0);
}
float get_fast_gaussian_weight_sum_inv(float sigma)
{
    return min(exp(exp(0.348348412457428/
        (sigma - 0.0860587260734721))), 0.399334576340352/sigma);
}
vec3 tex2Dblur11resize(sampler2D tex, vec2 tex_uv,
    vec2 dxdy, float sigma)
{
    float denom_inv = 0.5/(sigma*sigma);
    float w0 = 1.0;
    float w1 = exp(-1.0 * denom_inv);
    float w2 = exp(-4.0 * denom_inv);
    float w3 = exp(-9.0 * denom_inv);
    float w4 = exp(-16.0 * denom_inv);
    float w5 = exp(-25.0 * denom_inv);
    float weight_sum_inv = 1.0 /
        (w0 + 2.0 * (w1 + w2 + w3 + w4 + w5));
    vec3 sum = vec3(0.0);
    sum += w5 * decode_input(vec4(texture(tex, tex_uv - 5.0 * dxdy))).rgb;
    sum += w4 * decode_input(vec4(texture(tex, tex_uv - 4.0 * dxdy))).rgb;
    sum += w3 * decode_input(vec4(texture(tex, tex_uv - 3.0 * dxdy))).rgb;
    sum += w2 * decode_input(vec4(texture(tex, tex_uv - 2.0 * dxdy))).rgb;
    sum += w1 * decode_input(vec4(texture(tex, tex_uv - 1.0 * dxdy))).rgb;
    sum += w0 * decode_input(vec4(texture(tex, tex_uv))).rgb;
    sum += w1 * decode_input(vec4(texture(tex, tex_uv + 1.0 * dxdy))).rgb;
    sum += w2 * decode_input(vec4(texture(tex, tex_uv + 2.0 * dxdy))).rgb;
    sum += w3 * decode_input(vec4(texture(tex, tex_uv + 3.0 * dxdy))).rgb;
    sum += w4 * decode_input(vec4(texture(tex, tex_uv + 4.0 * dxdy))).rgb;
    sum += w5 * decode_input(vec4(texture(tex, tex_uv + 5.0 * dxdy))).rgb;
    return sum * weight_sum_inv;
}
vec3 tex2Dblur9resize(sampler2D tex, vec2 tex_uv,
    vec2 dxdy, float sigma)
{
    float denom_inv = 0.5/(sigma*sigma);
    float w0 = 1.0;
    float w1 = exp(-1.0 * denom_inv);
    float w2 = exp(-4.0 * denom_inv);
    float w3 = exp(-9.0 * denom_inv);
    float w4 = exp(-16.0 * denom_inv);
    float weight_sum_inv = 1.0 / (w0 + 2.0 * (w1 + w2 + w3 + w4));
    vec3 sum = vec3(0.0);
    sum += w4 * decode_input(vec4(texture(tex, tex_uv - 4.0 * dxdy))).rgb;
    sum += w3 * decode_input(vec4(texture(tex, tex_uv - 3.0 * dxdy))).rgb;
    sum += w2 * decode_input(vec4(texture(tex, tex_uv - 2.0 * dxdy))).rgb;
    sum += w1 * decode_input(vec4(texture(tex, tex_uv - 1.0 * dxdy))).rgb;
    sum += w0 * decode_input(vec4(texture(tex, tex_uv))).rgb;
    sum += w1 * decode_input(vec4(texture(tex, tex_uv + 1.0 * dxdy))).rgb;
    sum += w2 * decode_input(vec4(texture(tex, tex_uv + 2.0 * dxdy))).rgb;
    sum += w3 * decode_input(vec4(texture(tex, tex_uv + 3.0 * dxdy))).rgb;
    sum += w4 * decode_input(vec4(texture(tex, tex_uv + 4.0 * dxdy))).rgb;
    return sum * weight_sum_inv;
}
vec3 tex2Dblur7resize(sampler2D tex, vec2 tex_uv,
    vec2 dxdy, float sigma)
{
    float denom_inv = 0.5/(sigma*sigma);
    float w0 = 1.0;
    float w1 = exp(-1.0 * denom_inv);
    float w2 = exp(-4.0 * denom_inv);
    float w3 = exp(-9.0 * denom_inv);
    float weight_sum_inv = 1.0 / (w0 + 2.0 * (w1 + w2 + w3));
    vec3 sum = vec3(0.0);
    sum += w3 * decode_input(vec4(texture(tex, tex_uv - 3.0 * dxdy))).rgb;
    sum += w2 * decode_input(vec4(texture(tex, tex_uv - 2.0 * dxdy))).rgb;
    sum += w1 * decode_input(vec4(texture(tex, tex_uv - 1.0 * dxdy))).rgb;
    sum += w0 * decode_input(vec4(texture(tex, tex_uv))).rgb;
    sum += w1 * decode_input(vec4(texture(tex, tex_uv + 1.0 * dxdy))).rgb;
    sum += w2 * decode_input(vec4(texture(tex, tex_uv + 2.0 * dxdy))).rgb;
    sum += w3 * decode_input(vec4(texture(tex, tex_uv + 3.0 * dxdy))).rgb;
    return sum * weight_sum_inv;
}
vec3 tex2Dblur5resize(sampler2D tex, vec2 tex_uv,
    vec2 dxdy, float sigma)
{
    float denom_inv = 0.5/(sigma*sigma);
    float w0 = 1.0;
    float w1 = exp(-1.0 * denom_inv);
    float w2 = exp(-4.0 * denom_inv);
    float weight_sum_inv = 1.0 / (w0 + 2.0 * (w1 + w2));
    vec3 sum = vec3(0.0);
    sum += w2 * decode_input(vec4(texture(tex, tex_uv - 2.0 * dxdy))).rgb;
    sum += w1 * decode_input(vec4(texture(tex, tex_uv - 1.0 * dxdy))).rgb;
    sum += w0 * decode_input(vec4(texture(tex, tex_uv))).rgb;
    sum += w1 * decode_input(vec4(texture(tex, tex_uv + 1.0 * dxdy))).rgb;
    sum += w2 * decode_input(vec4(texture(tex, tex_uv + 2.0 * dxdy))).rgb;
    return sum * weight_sum_inv;
}
vec3 tex2Dblur3resize(sampler2D tex, vec2 tex_uv,
    vec2 dxdy, float sigma)
{
    float denom_inv = 0.5/(sigma*sigma);
    float w0 = 1.0;
    float w1 = exp(-1.0 * denom_inv);
    float weight_sum_inv = 1.0 / (w0 + 2.0 * w1);
    vec3 sum = vec3(0.0);
    sum += w1 * decode_input(vec4(texture(tex, tex_uv - 1.0 * dxdy))).rgb;
    sum += w0 * decode_input(vec4(texture(tex, tex_uv))).rgb;
    sum += w1 * decode_input(vec4(texture(tex, tex_uv + 1.0 * dxdy))).rgb;
    return sum * weight_sum_inv;
}
vec3 tex2Dblur11fast(sampler2D tex, vec2 tex_uv,
    vec2 dxdy, float sigma)
{
    float denom_inv = 0.5/(sigma*sigma);
    float w0 = 1.0;
    float w1 = exp(-1.0 * denom_inv);
    float w2 = exp(-4.0 * denom_inv);
    float w3 = exp(-9.0 * denom_inv);
    float w4 = exp(-16.0 * denom_inv);
    float w5 = exp(-25.0 * denom_inv);
    float weight_sum_inv = 1.0 /
        (w0 + 2.0 * (w1 + w2 + w3 + w4 + w5));
    float w01 = w0 * 0.5 + w1;
    float w23 = w2 + w3;
    float w45 = w4 + w5;
    float w01_ratio = w1/w01;
    float w23_ratio = w3/w23;
    float w45_ratio = w5/w45;
    vec3 sum = vec3(0.0);
    sum += w45 * decode_input(vec4(texture(tex, tex_uv - (4.0 + w45_ratio) * dxdy))).rgb;
    sum += w23 * decode_input(vec4(texture(tex, tex_uv - (2.0 + w23_ratio) * dxdy))).rgb;
    sum += w01 * decode_input(vec4(texture(tex, tex_uv - w01_ratio * dxdy))).rgb;
    sum += w01 * decode_input(vec4(texture(tex, tex_uv + w01_ratio * dxdy))).rgb;
    sum += w23 * decode_input(vec4(texture(tex, tex_uv + (2.0 + w23_ratio) * dxdy))).rgb;
    sum += w45 * decode_input(vec4(texture(tex, tex_uv + (4.0 + w45_ratio) * dxdy))).rgb;
    return sum * weight_sum_inv;
}
vec3 tex2Dblur17fast(sampler2D tex, vec2 tex_uv,
    vec2 dxdy, float sigma)
{
    float denom_inv = 0.5/(sigma*sigma);
    float w0 = 1.0;
    float w1 = exp(-1.0 * denom_inv);
    float w2 = exp(-4.0 * denom_inv);
    float w3 = exp(-9.0 * denom_inv);
    float w4 = exp(-16.0 * denom_inv);
    float w5 = exp(-25.0 * denom_inv);
    float w6 = exp(-36.0 * denom_inv);
    float w7 = exp(-49.0 * denom_inv);
    float w8 = exp(-64.0 * denom_inv);
    float weight_sum_inv = get_fast_gaussian_weight_sum_inv(sigma);
    float w1_2 = w1 + w2;
    float w3_4 = w3 + w4;
    float w5_6 = w5 + w6;
    float w7_8 = w7 + w8;
    float w1_2_ratio = w2/w1_2;
    float w3_4_ratio = w4/w3_4;
    float w5_6_ratio = w6/w5_6;
    float w7_8_ratio = w8/w7_8;
    vec3 sum = vec3(0.0);
    sum += w7_8 * decode_input(vec4(texture(tex, tex_uv - (7.0 + w7_8_ratio) * dxdy))).rgb;
    sum += w5_6 * decode_input(vec4(texture(tex, tex_uv - (5.0 + w5_6_ratio) * dxdy))).rgb;
    sum += w3_4 * decode_input(vec4(texture(tex, tex_uv - (3.0 + w3_4_ratio) * dxdy))).rgb;
    sum += w1_2 * decode_input(vec4(texture(tex, tex_uv - (1.0 + w1_2_ratio) * dxdy))).rgb;
    sum += w0 * decode_input(vec4(texture(tex, tex_uv))).rgb;
    sum += w1_2 * decode_input(vec4(texture(tex, tex_uv + (1.0 + w1_2_ratio) * dxdy))).rgb;
    sum += w3_4 * decode_input(vec4(texture(tex, tex_uv + (3.0 + w3_4_ratio) * dxdy))).rgb;
    sum += w5_6 * decode_input(vec4(texture(tex, tex_uv + (5.0 + w5_6_ratio) * dxdy))).rgb;
    sum += w7_8 * decode_input(vec4(texture(tex, tex_uv + (7.0 + w7_8_ratio) * dxdy))).rgb;
    return sum * weight_sum_inv;
}
vec3 tex2Dblur25fast(sampler2D tex, vec2 tex_uv,
    vec2 dxdy, float sigma)
{
    float denom_inv = 0.5/(sigma*sigma);
    float w0 = 1.0;
    float w1 = exp(-1.0 * denom_inv);
    float w2 = exp(-4.0 * denom_inv);
    float w3 = exp(-9.0 * denom_inv);
    float w4 = exp(-16.0 * denom_inv);
    float w5 = exp(-25.0 * denom_inv);
    float w6 = exp(-36.0 * denom_inv);
    float w7 = exp(-49.0 * denom_inv);
    float w8 = exp(-64.0 * denom_inv);
    float w9 = exp(-81.0 * denom_inv);
    float w10 = exp(-100.0 * denom_inv);
    float w11 = exp(-121.0 * denom_inv);
    float w12 = exp(-144.0 * denom_inv);
    float weight_sum_inv = get_fast_gaussian_weight_sum_inv(sigma);
    float w1_2 = w1 + w2;
    float w3_4 = w3 + w4;
    float w5_6 = w5 + w6;
    float w7_8 = w7 + w8;
    float w9_10 = w9 + w10;
    float w11_12 = w11 + w12;
    float w1_2_ratio = w2/w1_2;
    float w3_4_ratio = w4/w3_4;
    float w5_6_ratio = w6/w5_6;
    float w7_8_ratio = w8/w7_8;
    float w9_10_ratio = w10/w9_10;
    float w11_12_ratio = w12/w11_12;
    vec3 sum = vec3(0.0);
    sum += w11_12 * decode_input(vec4(texture(tex, tex_uv - (11.0 + w11_12_ratio) * dxdy))).rgb;
    sum += w9_10 * decode_input(vec4(texture(tex, tex_uv - (9.0 + w9_10_ratio) * dxdy))).rgb;
    sum += w7_8 * decode_input(vec4(texture(tex, tex_uv - (7.0 + w7_8_ratio) * dxdy))).rgb;
    sum += w5_6 * decode_input(vec4(texture(tex, tex_uv - (5.0 + w5_6_ratio) * dxdy))).rgb;
    sum += w3_4 * decode_input(vec4(texture(tex, tex_uv - (3.0 + w3_4_ratio) * dxdy))).rgb;
    sum += w1_2 * decode_input(vec4(texture(tex, tex_uv - (1.0 + w1_2_ratio) * dxdy))).rgb;
    sum += w0 * decode_input(vec4(texture(tex, tex_uv))).rgb;
    sum += w1_2 * decode_input(vec4(texture(tex, tex_uv + (1.0 + w1_2_ratio) * dxdy))).rgb;
    sum += w3_4 * decode_input(vec4(texture(tex, tex_uv + (3.0 + w3_4_ratio) * dxdy))).rgb;
    sum += w5_6 * decode_input(vec4(texture(tex, tex_uv + (5.0 + w5_6_ratio) * dxdy))).rgb;
    sum += w7_8 * decode_input(vec4(texture(tex, tex_uv + (7.0 + w7_8_ratio) * dxdy))).rgb;
    sum += w9_10 * decode_input(vec4(texture(tex, tex_uv + (9.0 + w9_10_ratio) * dxdy))).rgb;
    sum += w11_12 * decode_input(vec4(texture(tex, tex_uv + (11.0 + w11_12_ratio) * dxdy))).rgb;
    return sum * weight_sum_inv;
}
vec3 tex2Dblur31fast(sampler2D tex, vec2 tex_uv,
    vec2 dxdy, float sigma)
{
    float denom_inv = 0.5/(sigma*sigma);
    float w0 = 1.0;
    float w1 = exp(-1.0 * denom_inv);
    float w2 = exp(-4.0 * denom_inv);
    float w3 = exp(-9.0 * denom_inv);
    float w4 = exp(-16.0 * denom_inv);
    float w5 = exp(-25.0 * denom_inv);
    float w6 = exp(-36.0 * denom_inv);
    float w7 = exp(-49.0 * denom_inv);
    float w8 = exp(-64.0 * denom_inv);
    float w9 = exp(-81.0 * denom_inv);
    float w10 = exp(-100.0 * denom_inv);
    float w11 = exp(-121.0 * denom_inv);
    float w12 = exp(-144.0 * denom_inv);
    float w13 = exp(-169.0 * denom_inv);
    float w14 = exp(-196.0 * denom_inv);
    float w15 = exp(-225.0 * denom_inv);
    float weight_sum_inv = get_fast_gaussian_weight_sum_inv(sigma);
    float w0_1 = w0 * 0.5 + w1;
    float w2_3 = w2 + w3;
    float w4_5 = w4 + w5;
    float w6_7 = w6 + w7;
    float w8_9 = w8 + w9;
    float w10_11 = w10 + w11;
    float w12_13 = w12 + w13;
    float w14_15 = w14 + w15;
    float w0_1_ratio = w1/w0_1;
    float w2_3_ratio = w3/w2_3;
    float w4_5_ratio = w5/w4_5;
    float w6_7_ratio = w7/w6_7;
    float w8_9_ratio = w9/w8_9;
    float w10_11_ratio = w11/w10_11;
    float w12_13_ratio = w13/w12_13;
    float w14_15_ratio = w15/w14_15;
    vec3 sum = vec3(0.0);
    sum += w14_15 * decode_input(vec4(texture(tex, tex_uv - (14.0 + w14_15_ratio) * dxdy))).rgb;
    sum += w12_13 * decode_input(vec4(texture(tex, tex_uv - (12.0 + w12_13_ratio) * dxdy))).rgb;
    sum += w10_11 * decode_input(vec4(texture(tex, tex_uv - (10.0 + w10_11_ratio) * dxdy))).rgb;
    sum += w8_9 * decode_input(vec4(texture(tex, tex_uv - (8.0 + w8_9_ratio) * dxdy))).rgb;
    sum += w6_7 * decode_input(vec4(texture(tex, tex_uv - (6.0 + w6_7_ratio) * dxdy))).rgb;
    sum += w4_5 * decode_input(vec4(texture(tex, tex_uv - (4.0 + w4_5_ratio) * dxdy))).rgb;
    sum += w2_3 * decode_input(vec4(texture(tex, tex_uv - (2.0 + w2_3_ratio) * dxdy))).rgb;
    sum += w0_1 * decode_input(vec4(texture(tex, tex_uv - w0_1_ratio * dxdy))).rgb;
    sum += w0_1 * decode_input(vec4(texture(tex, tex_uv + w0_1_ratio * dxdy))).rgb;
    sum += w2_3 * decode_input(vec4(texture(tex, tex_uv + (2.0 + w2_3_ratio) * dxdy))).rgb;
    sum += w4_5 * decode_input(vec4(texture(tex, tex_uv + (4.0 + w4_5_ratio) * dxdy))).rgb;
    sum += w6_7 * decode_input(vec4(texture(tex, tex_uv + (6.0 + w6_7_ratio) * dxdy))).rgb;
    sum += w8_9 * decode_input(vec4(texture(tex, tex_uv + (8.0 + w8_9_ratio) * dxdy))).rgb;
    sum += w10_11 * decode_input(vec4(texture(tex, tex_uv + (10.0 + w10_11_ratio) * dxdy))).rgb;
    sum += w12_13 * decode_input(vec4(texture(tex, tex_uv + (12.0 + w12_13_ratio) * dxdy))).rgb;
    sum += w14_15 * decode_input(vec4(texture(tex, tex_uv + (14.0 + w14_15_ratio) * dxdy))).rgb;
    return sum * weight_sum_inv;
}
vec3 tex2Dblur43fast(sampler2D tex, vec2 tex_uv,
    vec2 dxdy, float sigma)
{
    float denom_inv = 0.5/(sigma*sigma);
    float w0 = 1.0;
    float w1 = exp(-1.0 * denom_inv);
    float w2 = exp(-4.0 * denom_inv);
    float w3 = exp(-9.0 * denom_inv);
    float w4 = exp(-16.0 * denom_inv);
    float w5 = exp(-25.0 * denom_inv);
    float w6 = exp(-36.0 * denom_inv);
    float w7 = exp(-49.0 * denom_inv);
    float w8 = exp(-64.0 * denom_inv);
    float w9 = exp(-81.0 * denom_inv);
    float w10 = exp(-100.0 * denom_inv);
    float w11 = exp(-121.0 * denom_inv);
    float w12 = exp(-144.0 * denom_inv);
    float w13 = exp(-169.0 * denom_inv);
    float w14 = exp(-196.0 * denom_inv);
    float w15 = exp(-225.0 * denom_inv);
    float w16 = exp(-256.0 * denom_inv);
    float w17 = exp(-289.0 * denom_inv);
    float w18 = exp(-324.0 * denom_inv);
    float w19 = exp(-361.0 * denom_inv);
    float w20 = exp(-400.0 * denom_inv);
    float w21 = exp(-441.0 * denom_inv);
    float weight_sum_inv = get_fast_gaussian_weight_sum_inv(sigma);
    float w0_1 = w0 * 0.5 + w1;
    float w2_3 = w2 + w3;
    float w4_5 = w4 + w5;
    float w6_7 = w6 + w7;
    float w8_9 = w8 + w9;
    float w10_11 = w10 + w11;
    float w12_13 = w12 + w13;
    float w14_15 = w14 + w15;
    float w16_17 = w16 + w17;
    float w18_19 = w18 + w19;
    float w20_21 = w20 + w21;
    float w0_1_ratio = w1/w0_1;
    float w2_3_ratio = w3/w2_3;
    float w4_5_ratio = w5/w4_5;
    float w6_7_ratio = w7/w6_7;
    float w8_9_ratio = w9/w8_9;
    float w10_11_ratio = w11/w10_11;
    float w12_13_ratio = w13/w12_13;
    float w14_15_ratio = w15/w14_15;
    float w16_17_ratio = w17/w16_17;
    float w18_19_ratio = w19/w18_19;
    float w20_21_ratio = w21/w20_21;
    vec3 sum = vec3(0.0);
    sum += w20_21 * decode_input(vec4(texture(tex, tex_uv - (20.0 + w20_21_ratio) * dxdy))).rgb;
    sum += w18_19 * decode_input(vec4(texture(tex, tex_uv - (18.0 + w18_19_ratio) * dxdy))).rgb;
    sum += w16_17 * decode_input(vec4(texture(tex, tex_uv - (16.0 + w16_17_ratio) * dxdy))).rgb;
    sum += w14_15 * decode_input(vec4(texture(tex, tex_uv - (14.0 + w14_15_ratio) * dxdy))).rgb;
    sum += w12_13 * decode_input(vec4(texture(tex, tex_uv - (12.0 + w12_13_ratio) * dxdy))).rgb;
    sum += w10_11 * decode_input(vec4(texture(tex, tex_uv - (10.0 + w10_11_ratio) * dxdy))).rgb;
    sum += w8_9 * decode_input(vec4(texture(tex, tex_uv - (8.0 + w8_9_ratio) * dxdy))).rgb;
    sum += w6_7 * decode_input(vec4(texture(tex, tex_uv - (6.0 + w6_7_ratio) * dxdy))).rgb;
    sum += w4_5 * decode_input(vec4(texture(tex, tex_uv - (4.0 + w4_5_ratio) * dxdy))).rgb;
    sum += w2_3 * decode_input(vec4(texture(tex, tex_uv - (2.0 + w2_3_ratio) * dxdy))).rgb;
    sum += w0_1 * decode_input(vec4(texture(tex, tex_uv - w0_1_ratio * dxdy))).rgb;
    sum += w0_1 * decode_input(vec4(texture(tex, tex_uv + w0_1_ratio * dxdy))).rgb;
    sum += w2_3 * decode_input(vec4(texture(tex, tex_uv + (2.0 + w2_3_ratio) * dxdy))).rgb;
    sum += w4_5 * decode_input(vec4(texture(tex, tex_uv + (4.0 + w4_5_ratio) * dxdy))).rgb;
    sum += w6_7 * decode_input(vec4(texture(tex, tex_uv + (6.0 + w6_7_ratio) * dxdy))).rgb;
    sum += w8_9 * decode_input(vec4(texture(tex, tex_uv + (8.0 + w8_9_ratio) * dxdy))).rgb;
    sum += w10_11 * decode_input(vec4(texture(tex, tex_uv + (10.0 + w10_11_ratio) * dxdy))).rgb;
    sum += w12_13 * decode_input(vec4(texture(tex, tex_uv + (12.0 + w12_13_ratio) * dxdy))).rgb;
    sum += w14_15 * decode_input(vec4(texture(tex, tex_uv + (14.0 + w14_15_ratio) * dxdy))).rgb;
    sum += w16_17 * decode_input(vec4(texture(tex, tex_uv + (16.0 + w16_17_ratio) * dxdy))).rgb;
    sum += w18_19 * decode_input(vec4(texture(tex, tex_uv + (18.0 + w18_19_ratio) * dxdy))).rgb;
    sum += w20_21 * decode_input(vec4(texture(tex, tex_uv + (20.0 + w20_21_ratio) * dxdy))).rgb;
    return sum * weight_sum_inv;
}
vec3 tex2Dblur3fast(sampler2D tex, vec2 tex_uv,
    vec2 dxdy, float sigma)
{
    float denom_inv = 0.5/(sigma*sigma);
    float w0 = 1.0;
    float w1 = exp(-1.0 * denom_inv);
    float weight_sum_inv = 1.0 / (w0 + 2.0 * w1);
    float w01 = w0 * 0.5 + w1;
    float w01_ratio = w1/w01;
    return 0.5 * (
        decode_input(vec4(texture(tex, tex_uv - w01_ratio * dxdy))).rgb +
        decode_input(vec4(texture(tex, tex_uv + w01_ratio * dxdy))).rgb);
}
vec3 tex2Dblur5fast(sampler2D tex, vec2 tex_uv,
    vec2 dxdy, float sigma)
{
    float denom_inv = 0.5/(sigma*sigma);
    float w0 = 1.0;
    float w1 = exp(-1.0 * denom_inv);
    float w2 = exp(-4.0 * denom_inv);
    float weight_sum_inv = 1.0 / (w0 + 2.0 * (w1 + w2));
    float w12 = w1 + w2;
    float w12_ratio = w2/w12;
    vec3 sum = vec3(0.0);
    sum += w12 * decode_input(vec4(texture(tex, tex_uv - (1.0 + w12_ratio) * dxdy))).rgb;
    sum += w0 * decode_input(vec4(texture(tex, tex_uv))).rgb;
    sum += w12 * decode_input(vec4(texture(tex, tex_uv + (1.0 + w12_ratio) * dxdy))).rgb;
    return sum * weight_sum_inv;
}
vec3 tex2Dblur7fast(sampler2D tex, vec2 tex_uv,
    vec2 dxdy, float sigma)
{
    float denom_inv = 0.5/(sigma*sigma);
    float w0 = 1.0;
    float w1 = exp(-1.0 * denom_inv);
    float w2 = exp(-4.0 * denom_inv);
    float w3 = exp(-9.0 * denom_inv);
    float weight_sum_inv = 1.0 / (w0 + 2.0 * (w1 + w2 + w3));
    float w01 = w0 * 0.5 + w1;
    float w23 = w2 + w3;
    float w01_ratio = w1/w01;
    float w23_ratio = w3/w23;
    vec3 sum = vec3(0.0);
    sum += w23 * decode_input(vec4(texture(tex, tex_uv - (2.0 + w23_ratio) * dxdy))).rgb;
    sum += w01 * decode_input(vec4(texture(tex, tex_uv - w01_ratio * dxdy))).rgb;
    sum += w01 * decode_input(vec4(texture(tex, tex_uv + w01_ratio * dxdy))).rgb;
    sum += w23 * decode_input(vec4(texture(tex, tex_uv + (2.0 + w23_ratio) * dxdy))).rgb;
    return sum * weight_sum_inv;
}
vec3 tex2Dblur3x3resize(sampler2D tex, vec2 tex_uv,
    vec2 dxdy, float sigma)
{
    float denom_inv = 0.5/(sigma*sigma);
    vec2 sample4_uv = tex_uv;
    vec2 dx = vec2(dxdy.x, 0.0);
    vec2 dy = vec2(0.0, dxdy.y);
    vec2 sample1_uv = sample4_uv - dy;
    vec2 sample7_uv = sample4_uv + dy;
    vec3 sample0 = decode_input(vec4(texture(tex, sample1_uv - dx))).rgb;
    vec3 sample1 = decode_input(vec4(texture(tex, sample1_uv))).rgb;
    vec3 sample2 = decode_input(vec4(texture(tex, sample1_uv + dx))).rgb;
    vec3 sample3 = decode_input(vec4(texture(tex, sample4_uv - dx))).rgb;
    vec3 sample4 = decode_input(vec4(texture(tex, sample4_uv))).rgb;
    vec3 sample5 = decode_input(vec4(texture(tex, sample4_uv + dx))).rgb;
    vec3 sample6 = decode_input(vec4(texture(tex, sample7_uv - dx))).rgb;
    vec3 sample7 = decode_input(vec4(texture(tex, sample7_uv))).rgb;
    vec3 sample8 = decode_input(vec4(texture(tex, sample7_uv + dx))).rgb;
    float w4 = 1.0;
    float w1_3_5_7 = exp(-(dot(vec2(1.0, 0.0), vec2(1.0, 0.0))) * denom_inv);
    float w0_2_6_8 = exp(-(dot(vec2(1.0, 1.0), vec2(1.0, 1.0))) * denom_inv);
    float weight_sum_inv = 1.0/(w4 + 4.0 * (w1_3_5_7 + w0_2_6_8));
    vec3 sum = w4 * sample4 +
        w1_3_5_7 * (sample1 + sample3 + sample5 + sample7) +
        w0_2_6_8 * (sample0 + sample2 + sample6 + sample8);
    return sum * weight_sum_inv;
}
vec3 tex2Dblur3x3resize(sampler2D texture, vec2 tex_uv,
    vec2 dxdy)
{
    return tex2Dblur3x3resize(texture, tex_uv, dxdy, blur3_std_dev);
}
vec3 tex2Dblur9fast(sampler2D tex, vec2 tex_uv,
    vec2 dxdy, float sigma)
{
    float denom_inv = 0.5/(sigma*sigma);
    float w0 = 1.0;
    float w1 = exp(-1.0 * denom_inv);
    float w2 = exp(-4.0 * denom_inv);
    float w3 = exp(-9.0 * denom_inv);
    float w4 = exp(-16.0 * denom_inv);
    float weight_sum_inv = 1.0 / (w0 + 2.0 * (w1 + w2 + w3 + w4));
    float w12 = w1 + w2;
    float w34 = w3 + w4;
    float w12_ratio = w2/w12;
    float w34_ratio = w4/w34;
    vec3 sum = vec3(0.0);
    sum += w34 * decode_input(vec4(texture(tex, tex_uv - (3.0 + w34_ratio) * dxdy))).rgb;
    sum += w12 * decode_input(vec4(texture(tex, tex_uv - (1.0 + w12_ratio) * dxdy))).rgb;
    sum += w0 * decode_input(vec4(texture(tex, tex_uv))).rgb;
    sum += w12 * decode_input(vec4(texture(tex, tex_uv + (1.0 + w12_ratio) * dxdy))).rgb;
    sum += w34 * decode_input(vec4(texture(tex, tex_uv + (3.0 + w34_ratio) * dxdy))).rgb;
    return sum * weight_sum_inv;
}
vec3 tex2Dblur9x9(sampler2D tex, vec2 tex_uv,
    vec2 dxdy, float sigma)
{
    float denom_inv = 0.5/(sigma*sigma);
    float w1off = exp(-1.0 * denom_inv);
    float w2off = exp(-4.0 * denom_inv);
    float w3off = exp(-9.0 * denom_inv);
    float w4off = exp(-16.0 * denom_inv);
    float texel1to2ratio = w2off/(w1off + w2off);
    float texel3to4ratio = w4off/(w3off + w4off);
    vec2 sample1R_texel_offset = vec2(1.0, 0.0) + vec2(texel1to2ratio, 0.0);
    vec2 sample2R_texel_offset = vec2(3.0, 0.0) + vec2(texel3to4ratio, 0.0);
    vec2 sample3d_texel_offset = vec2(1.0, 1.0) + vec2(texel1to2ratio, texel1to2ratio);
    vec2 sample4d_texel_offset = vec2(3.0, 1.0) + vec2(texel3to4ratio, texel1to2ratio);
    vec2 sample5d_texel_offset = vec2(1.0, 3.0) + vec2(texel1to2ratio, texel3to4ratio);
    vec2 sample6d_texel_offset = vec2(3.0, 3.0) + vec2(texel3to4ratio, texel3to4ratio);
    float w1R1 = w1off;
    float w1R2 = w2off;
    float w2R1 = w3off;
    float w2R2 = w4off;
    float w3d1 = exp(-(dot(vec2(1.0, 1.0), vec2(1.0, 1.0))) * denom_inv);
    float w3d2_3d3 = exp(-(dot(vec2(2.0, 1.0), vec2(2.0, 1.0))) * denom_inv);
    float w3d4 = exp(-(dot(vec2(2.0, 2.0), vec2(2.0, 2.0))) * denom_inv);
    float w4d1_5d1 = exp(-(dot(vec2(3.0, 1.0), vec2(3.0, 1.0))) * denom_inv);
    float w4d2_5d3 = exp(-(dot(vec2(4.0, 1.0), vec2(4.0, 1.0))) * denom_inv);
    float w4d3_5d2 = exp(-(dot(vec2(3.0, 2.0), vec2(3.0, 2.0))) * denom_inv);
    float w4d4_5d4 = exp(-(dot(vec2(4.0, 2.0), vec2(4.0, 2.0))) * denom_inv);
    float w6d1 = exp(-(dot(vec2(3.0, 3.0), vec2(3.0, 3.0))) * denom_inv);
    float w6d2_6d3 = exp(-(dot(vec2(4.0, 3.0), vec2(4.0, 3.0))) * denom_inv);
    float w6d4 = exp(-(dot(vec2(4.0, 4.0), vec2(4.0, 4.0))) * denom_inv);
    float w0 = 1.0;
    float w1 = w1R1 + w1R2;
    float w2 = w2R1 + w2R2;
    float w3 = w3d1 + 2.0 * w3d2_3d3 + w3d4;
    float w4 = w4d1_5d1 + w4d2_5d3 + w4d3_5d2 + w4d4_5d4;
    float w5 = w4;
    float w6 = w6d1 + 2.0 * w6d2_6d3 + w6d4;
    float weight_sum_inv =
        1.0/(w0 + 4.0 * (w1 + w2 + w3 + w4 + w5 + w6));
    vec2 mirror_x = vec2(-1.0, 1.0);
    vec2 mirror_y = vec2(1.0, -1.0);
    vec2 mirror_xy = vec2(-1.0, -1.0);
    vec2 dxdy_mirror_x = dxdy * mirror_x;
    vec2 dxdy_mirror_y = dxdy * mirror_y;
    vec2 dxdy_mirror_xy = dxdy * mirror_xy;
    vec3 sample0C = decode_input(vec4(texture(tex, tex_uv))).rgb;
    vec3 sample1R = decode_input(vec4(texture(tex, tex_uv + dxdy * sample1R_texel_offset))).rgb;
    vec3 sample1D = decode_input(vec4(texture(tex, tex_uv + dxdy * sample1R_texel_offset.yx))).rgb;
    vec3 sample1L = decode_input(vec4(texture(tex, tex_uv - dxdy * sample1R_texel_offset))).rgb;
    vec3 sample1U = decode_input(vec4(texture(tex, tex_uv - dxdy * sample1R_texel_offset.yx))).rgb;
    vec3 sample2R = decode_input(vec4(texture(tex, tex_uv + dxdy * sample2R_texel_offset))).rgb;
    vec3 sample2D = decode_input(vec4(texture(tex, tex_uv + dxdy * sample2R_texel_offset.yx))).rgb;
    vec3 sample2L = decode_input(vec4(texture(tex, tex_uv - dxdy * sample2R_texel_offset))).rgb;
    vec3 sample2U = decode_input(vec4(texture(tex, tex_uv - dxdy * sample2R_texel_offset.yx))).rgb;
    vec3 sample3d = decode_input(vec4(texture(tex, tex_uv + dxdy * sample3d_texel_offset))).rgb;
    vec3 sample3c = decode_input(vec4(texture(tex, tex_uv + dxdy_mirror_x * sample3d_texel_offset))).rgb;
    vec3 sample3b = decode_input(vec4(texture(tex, tex_uv + dxdy_mirror_y * sample3d_texel_offset))).rgb;
    vec3 sample3a = decode_input(vec4(texture(tex, tex_uv + dxdy_mirror_xy * sample3d_texel_offset))).rgb;
    vec3 sample4d = decode_input(vec4(texture(tex, tex_uv + dxdy * sample4d_texel_offset))).rgb;
    vec3 sample4c = decode_input(vec4(texture(tex, tex_uv + dxdy_mirror_x * sample4d_texel_offset))).rgb;
    vec3 sample4b = decode_input(vec4(texture(tex, tex_uv + dxdy_mirror_y * sample4d_texel_offset))).rgb;
    vec3 sample4a = decode_input(vec4(texture(tex, tex_uv + dxdy_mirror_xy * sample4d_texel_offset))).rgb;
    vec3 sample5d = decode_input(vec4(texture(tex, tex_uv + dxdy * sample5d_texel_offset))).rgb;
    vec3 sample5c = decode_input(vec4(texture(tex, tex_uv + dxdy_mirror_x * sample5d_texel_offset))).rgb;
    vec3 sample5b = decode_input(vec4(texture(tex, tex_uv + dxdy_mirror_y * sample5d_texel_offset))).rgb;
    vec3 sample5a = decode_input(vec4(texture(tex, tex_uv + dxdy_mirror_xy * sample5d_texel_offset))).rgb;
    vec3 sample6d = decode_input(vec4(texture(tex, tex_uv + dxdy * sample6d_texel_offset))).rgb;
    vec3 sample6c = decode_input(vec4(texture(tex, tex_uv + dxdy_mirror_x * sample6d_texel_offset))).rgb;
    vec3 sample6b = decode_input(vec4(texture(tex, tex_uv + dxdy_mirror_y * sample6d_texel_offset))).rgb;
    vec3 sample6a = decode_input(vec4(texture(tex, tex_uv + dxdy_mirror_xy * sample6d_texel_offset))).rgb;
    vec3 sum = w0 * sample0C;
    sum += w1 * (sample1R + sample1D + sample1L + sample1U);
    sum += w2 * (sample2R + sample2D + sample2L + sample2U);
    sum += w3 * (sample3d + sample3c + sample3b + sample3a);
    sum += w4 * (sample4d + sample4c + sample4b + sample4a);
    sum += w5 * (sample5d + sample5c + sample5b + sample5a);
    sum += w6 * (sample6d + sample6c + sample6b + sample6a);
    return sum * weight_sum_inv;
}
vec3 tex2Dblur7x7(sampler2D tex, vec2 tex_uv,
    vec2 dxdy, float sigma)
{
    float denom_inv = 0.5/(sigma*sigma);
    float w0off = 1.0;
    float w1off = exp(-1.0 * denom_inv);
    float w2off = exp(-4.0 * denom_inv);
    float w3off = exp(-9.0 * denom_inv);
    float texel0to1ratio = w1off/(w0off * 0.5 + w1off);
    float texel2to3ratio = w3off/(w2off + w3off);
    vec2 sample1d_texel_offset = vec2(texel0to1ratio, texel0to1ratio);
    vec2 sample2d_texel_offset = vec2(2.0, 0.0) + vec2(texel2to3ratio, texel0to1ratio);
    vec2 sample3d_texel_offset = vec2(0.0, 2.0) + vec2(texel0to1ratio, texel2to3ratio);
    vec2 sample4d_texel_offset = vec2(2.0, 2.0) + vec2(texel2to3ratio, texel2to3ratio);
    float w1abcd = 1.0;
    float w1bd2_1cd3 = exp(-(dot(vec2(1.0, 0.0), vec2(1.0, 0.0))) * denom_inv);
    float w2bd1_3cd1 = exp(-(dot(vec2(2.0, 0.0), vec2(2.0, 0.0))) * denom_inv);
    float w2bd2_3cd2 = exp(-(dot(vec2(3.0, 0.0), vec2(3.0, 0.0))) * denom_inv);
    float w1d4 = exp(-(dot(vec2(1.0, 1.0), vec2(1.0, 1.0))) * denom_inv);
    float w2d3_3d2 = exp(-(dot(vec2(2.0, 1.0), vec2(2.0, 1.0))) * denom_inv);
    float w2d4_3d4 = exp(-(dot(vec2(3.0, 1.0), vec2(3.0, 1.0))) * denom_inv);
    float w4d1 = exp(-(dot(vec2(2.0, 2.0), vec2(2.0, 2.0))) * denom_inv);
    float w4d2_4d3 = exp(-(dot(vec2(3.0, 2.0), vec2(3.0, 2.0))) * denom_inv);
    float w4d4 = exp(-(dot(vec2(3.0, 3.0), vec2(3.0, 3.0))) * denom_inv);
    float w1 = w1abcd * 0.25 + w1bd2_1cd3 + w1d4;
    float w2_3 = (w2bd1_3cd1 + w2bd2_3cd2) * 0.5 + w2d3_3d2 + w2d4_3d4;
    float w4 = w4d1 + 2.0 * w4d2_4d3 + w4d4;
    float weight_sum_inv =
        1.0/(4.0 * (w1 + 2.0 * w2_3 + w4));
    vec2 mirror_x = vec2(-1.0, 1.0);
    vec2 mirror_y = vec2(1.0, -1.0);
    vec2 mirror_xy = vec2(-1.0, -1.0);
    vec2 dxdy_mirror_x = dxdy * mirror_x;
    vec2 dxdy_mirror_y = dxdy * mirror_y;
    vec2 dxdy_mirror_xy = dxdy * mirror_xy;
    vec3 sample1a = decode_input(vec4(texture(tex, tex_uv + dxdy_mirror_xy * sample1d_texel_offset))).rgb;
    vec3 sample2a = decode_input(vec4(texture(tex, tex_uv + dxdy_mirror_xy * sample2d_texel_offset))).rgb;
    vec3 sample3a = decode_input(vec4(texture(tex, tex_uv + dxdy_mirror_xy * sample3d_texel_offset))).rgb;
    vec3 sample4a = decode_input(vec4(texture(tex, tex_uv + dxdy_mirror_xy * sample4d_texel_offset))).rgb;
    vec3 sample1b = decode_input(vec4(texture(tex, tex_uv + dxdy_mirror_y * sample1d_texel_offset))).rgb;
    vec3 sample2b = decode_input(vec4(texture(tex, tex_uv + dxdy_mirror_y * sample2d_texel_offset))).rgb;
    vec3 sample3b = decode_input(vec4(texture(tex, tex_uv + dxdy_mirror_y * sample3d_texel_offset))).rgb;
    vec3 sample4b = decode_input(vec4(texture(tex, tex_uv + dxdy_mirror_y * sample4d_texel_offset))).rgb;
    vec3 sample1c = decode_input(vec4(texture(tex, tex_uv + dxdy_mirror_x * sample1d_texel_offset))).rgb;
    vec3 sample2c = decode_input(vec4(texture(tex, tex_uv + dxdy_mirror_x * sample2d_texel_offset))).rgb;
    vec3 sample3c = decode_input(vec4(texture(tex, tex_uv + dxdy_mirror_x * sample3d_texel_offset))).rgb;
    vec3 sample4c = decode_input(vec4(texture(tex, tex_uv + dxdy_mirror_x * sample4d_texel_offset))).rgb;
    vec3 sample1d = decode_input(vec4(texture(tex, tex_uv + dxdy * sample1d_texel_offset))).rgb;
    vec3 sample2d = decode_input(vec4(texture(tex, tex_uv + dxdy * sample2d_texel_offset))).rgb;
    vec3 sample3d = decode_input(vec4(texture(tex, tex_uv + dxdy * sample3d_texel_offset))).rgb;
    vec3 sample4d = decode_input(vec4(texture(tex, tex_uv + dxdy * sample4d_texel_offset))).rgb;
    vec3 sum = vec3(0.0);
    sum += w1 * (sample1a + sample1b + sample1c + sample1d);
    sum += w2_3 * (sample2a + sample2b + sample2c + sample2d);
    sum += w2_3 * (sample3a + sample3b + sample3c + sample3d);
    sum += w4 * (sample4a + sample4b + sample4c + sample4d);
    return sum * weight_sum_inv;
}
vec3 tex2Dblur5x5(sampler2D tex, vec2 tex_uv,
    vec2 dxdy, float sigma)
{
    float denom_inv = 0.5/(sigma*sigma);
    float w1off = exp(-1.0 * denom_inv);
    float w2off = exp(-4.0 * denom_inv);
    float texel1to2ratio = w2off/(w1off + w2off);
    vec2 sample1R_texel_offset = vec2(1.0, 0.0) + vec2(texel1to2ratio, 0.0);
    vec2 sample2d_texel_offset = vec2(1.0, 1.0) + vec2(texel1to2ratio, texel1to2ratio);
    float w1R1 = w1off;
    float w1R2 = w2off;
    float w2d1 = exp(-(dot(vec2(1.0, 1.0), vec2(1.0, 1.0))) * denom_inv);
    float w2d2_3 = exp(-(dot(vec2(2.0, 1.0), vec2(2.0, 1.0))) * denom_inv);
    float w2d4 = exp(-(dot(vec2(2.0, 2.0), vec2(2.0, 2.0))) * denom_inv);
    float w0 = 1.0;
    float w1 = w1R1 + w1R2;
    float w2 = w2d1 + 2.0 * w2d2_3 + w2d4;
    float weight_sum_inv = 1.0/(w0 + 4.0 * (w1 + w2));
    vec2 mirror_x = vec2(-1.0, 1.0);
    vec2 mirror_y = vec2(1.0, -1.0);
    vec2 mirror_xy = vec2(-1.0, -1.0);
    vec2 dxdy_mirror_x = dxdy * mirror_x;
    vec2 dxdy_mirror_y = dxdy * mirror_y;
    vec2 dxdy_mirror_xy = dxdy * mirror_xy;
    vec3 sample0C = decode_input(vec4(texture(tex, tex_uv))).rgb;
    vec3 sample1R = decode_input(vec4(texture(tex, tex_uv + dxdy * sample1R_texel_offset))).rgb;
    vec3 sample1D = decode_input(vec4(texture(tex, tex_uv + dxdy * sample1R_texel_offset.yx))).rgb;
    vec3 sample1L = decode_input(vec4(texture(tex, tex_uv - dxdy * sample1R_texel_offset))).rgb;
    vec3 sample1U = decode_input(vec4(texture(tex, tex_uv - dxdy * sample1R_texel_offset.yx))).rgb;
    vec3 sample2d = decode_input(vec4(texture(tex, tex_uv + dxdy * sample2d_texel_offset))).rgb;
    vec3 sample2c = decode_input(vec4(texture(tex, tex_uv + dxdy_mirror_x * sample2d_texel_offset))).rgb;
    vec3 sample2b = decode_input(vec4(texture(tex, tex_uv + dxdy_mirror_y * sample2d_texel_offset))).rgb;
    vec3 sample2a = decode_input(vec4(texture(tex, tex_uv + dxdy_mirror_xy * sample2d_texel_offset))).rgb;
    vec3 sum = w0 * sample0C;
    sum += w1 * (sample1R + sample1D + sample1L + sample1U);
    sum += w2 * (sample2a + sample2b + sample2c + sample2d);
    return sum * weight_sum_inv;
}
vec3 tex2Dblur3x3(sampler2D tex, vec2 tex_uv,
    vec2 dxdy, float sigma)
{
    float denom_inv = 0.5/(sigma*sigma);
    float w0off = 1.0;
    float w1off = exp(-1.0 * denom_inv);
    float texel0to1ratio = w1off/(w0off * 0.5 + w1off);
    vec2 sample0d_texel_offset = vec2(texel0to1ratio, texel0to1ratio);
    vec2 mirror_x = vec2(-1.0, 1.0);
    vec2 mirror_y = vec2(1.0, -1.0);
    vec2 mirror_xy = vec2(-1.0, -1.0);
    vec2 dxdy_mirror_x = dxdy * mirror_x;
    vec2 dxdy_mirror_y = dxdy * mirror_y;
    vec2 dxdy_mirror_xy = dxdy * mirror_xy;
    vec3 sample0a = decode_input(vec4(texture(tex, tex_uv + dxdy_mirror_xy * sample0d_texel_offset))).rgb;
    vec3 sample0b = decode_input(vec4(texture(tex, tex_uv + dxdy_mirror_y * sample0d_texel_offset))).rgb;
    vec3 sample0c = decode_input(vec4(texture(tex, tex_uv + dxdy_mirror_x * sample0d_texel_offset))).rgb;
    vec3 sample0d = decode_input(vec4(texture(tex, tex_uv + dxdy * sample0d_texel_offset))).rgb;
    return 0.25 * (sample0a + sample0b + sample0c + sample0d);
}
vec3 tex2Dblur9fast(sampler2D tex, vec2 tex_uv,
    vec2 dxdy)
{
    return tex2Dblur9fast(tex, tex_uv, dxdy, blur9_std_dev);
}
vec3 tex2Dblur17fast(sampler2D texture, vec2 tex_uv,
    vec2 dxdy)
{
    return tex2Dblur17fast(texture, tex_uv, dxdy, blur17_std_dev);
}
vec3 tex2Dblur25fast(sampler2D texture, vec2 tex_uv,
    vec2 dxdy)
{
    return tex2Dblur25fast(texture, tex_uv, dxdy, blur25_std_dev);
}
vec3 tex2Dblur43fast(sampler2D texture, vec2 tex_uv,
    vec2 dxdy)
{
    return tex2Dblur43fast(texture, tex_uv, dxdy, blur43_std_dev);
}
vec3 tex2Dblur31fast(sampler2D texture, vec2 tex_uv,
    vec2 dxdy)
{
    return tex2Dblur31fast(texture, tex_uv, dxdy, blur31_std_dev);
}
vec3 tex2Dblur3fast(sampler2D texture, vec2 tex_uv,
    vec2 dxdy)
{
    return tex2Dblur3fast(texture, tex_uv, dxdy, blur3_std_dev);
}
vec3 tex2Dblur3x3(sampler2D texture, vec2 tex_uv,
    vec2 dxdy)
{
    return tex2Dblur3x3(texture, tex_uv, dxdy, blur3_std_dev);
}
vec3 tex2Dblur5fast(sampler2D texture, vec2 tex_uv,
    vec2 dxdy)
{
    return tex2Dblur5fast(texture, tex_uv, dxdy, blur5_std_dev);
}
vec3 tex2Dblur5resize(sampler2D texture, vec2 tex_uv,
    vec2 dxdy)
{
    return tex2Dblur5resize(texture, tex_uv, dxdy, blur5_std_dev);
}
vec3 tex2Dblur3resize(sampler2D texture, vec2 tex_uv,
    vec2 dxdy)
{
    return tex2Dblur3resize(texture, tex_uv, dxdy, blur3_std_dev);
}
vec3 tex2Dblur5x5(sampler2D texture, vec2 tex_uv,
    vec2 dxdy)
{
    return tex2Dblur5x5(texture, tex_uv, dxdy, blur5_std_dev);
}
vec3 tex2Dblur7resize(sampler2D texture, vec2 tex_uv,
    vec2 dxdy)
{
    return tex2Dblur7resize(texture, tex_uv, dxdy, blur7_std_dev);
}
vec3 tex2Dblur7fast(sampler2D texture, vec2 tex_uv,
    vec2 dxdy)
{
    return tex2Dblur7fast(texture, tex_uv, dxdy, blur7_std_dev);
}
vec3 tex2Dblur7x7(sampler2D texture, vec2 tex_uv,
    vec2 dxdy)
{
    return tex2Dblur7x7(texture, tex_uv, dxdy, blur7_std_dev);
}
vec3 tex2Dblur9resize(sampler2D texture, vec2 tex_uv,
    vec2 dxdy)
{
    return tex2Dblur9resize(texture, tex_uv, dxdy, blur9_std_dev);
}
vec3 tex2Dblur9x9(sampler2D texture, vec2 tex_uv,
    vec2 dxdy)
{
    return tex2Dblur9x9(texture, tex_uv, dxdy, blur9_std_dev);
}
vec3 tex2Dblur11resize(sampler2D texture, vec2 tex_uv,
    vec2 dxdy)
{
    return tex2Dblur11resize(texture, tex_uv, dxdy, blur11_std_dev);
}
vec3 tex2Dblur11fast(sampler2D texture, vec2 tex_uv,
    vec2 dxdy)
{
    return tex2Dblur11fast(texture, tex_uv, dxdy, blur11_std_dev);
}
in vec4 VertexCoord;
in vec4 COLOR;
in vec4 TexCoord;
out vec4 COL0;
out vec4 TEX0;
out vec2 blur_dxdy;
vec4 _oPosition1;
uniform mat4 MVPMatrix;
uniform mediump int FrameDirection;
uniform mediump int FrameCount;
uniform mediump vec2 OutputSize;
uniform mediump vec2 TextureSize;
uniform mediump vec2 InputSize;
void _royale_init_globals()
{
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
    blur3_std_dev = 0.62666015625;
    blur4_std_dev = 0.66171875;
    blur5_std_dev = 0.9845703125;
    blur6_std_dev = 1.02626953125;
    blur7_std_dev = 1.36103515625;
    blur8_std_dev = 1.4080078125;
    blur9_std_dev = 1.7533203125;
    blur10_std_dev = 1.80478515625;
    blur11_std_dev = 2.15986328125;
    blur12_std_dev = 2.215234375;
    blur17_std_dev = 3.45535583496;
    blur25_std_dev = 5.3409576416;
    blur31_std_dev = 6.86488037109;
    blur43_std_dev = 10.1852050781;
    error_blurring = 0.5;
}
void main()
{
    _royale_init_globals();
    gl_Position = MVPMatrix * VertexCoord;
    TEX0.xy = TexCoord.xy;
    vec2 dxdy_scale = InputSize.xy/OutputSize.xy;
 vec2 dxdy = dxdy_scale/TextureSize.xy;
 blur_dxdy = vec2(dxdy.x, 0.0);
}
