#version 140

in highp vec2 var_local_pos;
in highp float var_depth;

out vec4 out_fragColor;

uniform fs_uniforms
{
    mediump vec4 tint;
};

void main()
{
    // The disc geometry has radius 0.5 in local coordinates.
    // Normalized distance from center [0.0 .. 1.0]
    float dist = length(var_local_pos) * 2.0;
    if (dist > 1.0) {
        discard;
    }

    // Two-tier soft contact shadow profile:
    // 1. Umbra (contact core) directly beneath the unit/prop base
    float umbra = smoothstep(0.45, 0.0, dist);
    // 2. Penumbra (soft natural falloff towards the edge)
    float penumbra = smoothstep(1.0, 0.15, dist);

    float shape = umbra * 0.40 + penumbra * 0.60;
    shape = pow(shape, 1.4);

    // Warm desert shadow tone: naturally darkens sand without harsh pitch-black blobs
    vec3 base_shadow = mix(vec3(0.18, 0.12, 0.08), tint.rgb * 0.4, 0.5);

    float alpha = shape * tint.a * 0.58;
    out_fragColor = vec4(base_shadow, alpha);
}
