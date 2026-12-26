#version 140

// Коды поверхности (альфа вершины * 7): 0 свечение, 1 акцент, 2 ткань,
// 3 крашеный металл, 4 кожа, 5 волосы, 6 металл, 7 матовая.

in mediump vec3 var_normal;
in highp vec3 var_eye;
in highp vec3 var_local;
in mediump vec4 var_color;

out vec4 out_fragColor;

uniform fs_uniforms
{
    mediump vec4 skin_tint;
    mediump vec4 hair_tint;
    mediump vec4 cloth_tint;
    mediump vec4 accent_tint;
    mediump vec4 flash;      // rgb + сила
    mediump vec4 dissolve;   // x: 0..1
};

#include "/assets/materials/gl_light.glsl"

float hash13(vec3 p)
{
    p = fract(p * 0.1031);
    p += dot(p, p.zyx + 31.32);
    return fract((p.x + p.y) * p.z);
}

void main()
{
    float code = floor(var_color.a * 7.0 + 0.5);
    vec3 base = var_color.rgb;
    float metal = 0.0;
    float gloss = 0.04;
    float wrap = 0.12;

    if (code < 0.5) {
        gloss = 0.0;
    } else if (code < 1.5) {
        base *= accent_tint.rgb;
        gloss = 0.08;
    } else if (code < 2.5) {
        base *= cloth_tint.rgb;
        gloss = 0.02;
        wrap = 0.3;
    } else if (code < 3.5) {
        base *= cloth_tint.rgb;
        metal = 0.45;
    } else if (code < 4.5) {
        base *= skin_tint.rgb;
        gloss = 0.10;
        wrap = 0.35;
    } else if (code < 5.5) {
        base *= hair_tint.rgb;
        gloss = 0.12;
    } else if (code < 6.5) {
        metal = 0.85;
    }

    if (dissolve.x > 0.001) {
        float h = hash13(floor(var_local * 28.0));
        if (h < dissolve.x) {
            discard;
        }
        if (h < dissolve.x + 0.10) {
            out_fragColor = vec4(1.0, 0.55, 0.15, 1.0);
            return;
        }
    }

    float dist = length(var_eye);
    vec3 v = var_eye / dist;
    vec3 n = normalize(var_normal);
    vec3 col;
    if (code < 0.5) {
        col = base * 1.15;
    } else {
        col = sp_shade(base, n, v, metal, gloss, wrap);
    }
    // лёгкое затемнение у самого пола
    col = sp_tone(col);
    col = mix(col, flash.rgb, flash.w);
    out_fragColor = vec4(sp_fog(col, dist), 1.0);
}
