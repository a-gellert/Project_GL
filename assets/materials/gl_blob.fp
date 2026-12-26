#version 140

in mediump float var_a;

out vec4 out_fragColor;

uniform fs_uniforms
{
    mediump vec4 shadow_color;
};

void main()
{
    out_fragColor = vec4(shadow_color.rgb, var_a * shadow_color.a);
}
