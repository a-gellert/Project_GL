#version 140

in mediump float var_age;
in mediump float var_g;
in mediump vec2 var_fade;

out vec4 out_fragColor;

uniform fs_uniforms
{
    mediump vec4 tint;
};

void main()
{
    if (var_age < 0.0 || var_age > var_fade.x) {
        discard;
    }
    float k = 1.0 - var_age / var_fade.x;
    float edge = smoothstep(0.35, 1.0, var_g);
    float a = k * k * (0.15 + 0.85 * edge * edge) * var_fade.y * tint.a;
    out_fragColor = vec4(mix(tint.rgb, vec3(1.0), k * k * edge * 0.6), a);
}
