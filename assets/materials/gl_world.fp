#version 140

// Коды поверхности как у бойца (см. ART_CONTRACT): 0 свечение, 1 акцент,
// 2 ткань, 3 крашеный металл, 6 металл, остальное матовое.

in mediump vec3 var_normal;
in highp vec3 var_eye;
in mediump vec4 var_color;

out vec4 out_fragColor;

uniform fs_uniforms
{
    mediump vec4 cloth_tint;
    mediump vec4 accent_tint;
};

#include "/assets/materials/gl_light.glsl"

void main()
{
    float code = floor(var_color.a * 7.0 + 0.5);
    vec3 base = var_color.rgb;
    float dist = length(var_eye);
    if (code < 0.5) {
        // огни и горны светят сквозь дымку
        out_fragColor = vec4(sp_fog(base * 1.12, dist * 0.5), 1.0);
        return;
    }
    float metal = 0.0;
    float gloss = 0.02;
    if (code < 1.5) {
        base *= accent_tint.rgb;
    } else if (code < 2.5) {
        base *= cloth_tint.rgb;
    } else if (code < 3.5) {
        base *= cloth_tint.rgb;
        metal = 0.35;
    } else if (code > 5.5 && code < 6.5) {
        metal = 0.6;
    }
    vec3 v = var_eye / dist;
    vec3 n = normalize(var_normal);
    vec3 col = sp_shade(base, n, v, metal, gloss, 0.1);
    out_fragColor = vec4(sp_fog(sp_tone(col), dist), 1.0);
}
