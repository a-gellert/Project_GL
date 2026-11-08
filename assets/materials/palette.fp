#version 140

// Balanced Stylized Low-Poly Fragment Shader for Project_GL (Scrap Pit)
// - Calibrated key/ambient ratio to eliminate overexposure and blown-out highlights
// - Sharp geometric faceted normals for crisp Synty POLYGON facets
// - 3-band atmospheric ambient (skylight / horizon dust / sand bounce)
// - Subtle silhouette-separating rim light and metallic glints
// - Natural desert ground contact AO and smooth distance fog

in mediump vec3 var_normal;
in highp vec3 var_world_pos;
in highp vec3 var_view_pos;
in highp float var_depth;

out vec4 out_fragColor;

uniform fs_uniforms
{
    mediump vec4 tint;
    mediump vec4 fog_color;
    mediump vec4 fog_params;
};

void main()
{
    // 1. Faceted low-poly normal reconstruction
    vec3 dFdxPos = dFdx(var_world_pos);
    vec3 dFdyPos = dFdy(var_world_pos);
    vec3 flat_normal = cross(dFdxPos, dFdyPos);
    float flat_len = length(flat_normal);
    vec3 n;
    if (flat_len > 0.0001) {
        flat_normal = flat_normal / flat_len;
        if (dot(flat_normal, var_normal) < 0.0) {
            flat_normal = -flat_normal;
        }
        n = flat_normal;
    } else {
        n = normalize(var_normal);
    }

    vec3 view_dir = normalize(-var_view_pos);
    vec3 sun_dir = normalize(vec3(0.40, 0.82, 0.35));

    // 2. Direct warm sunlight: calibrated key light
    float NdotL = dot(n, sun_dir);
    float diffuse = max(NdotL, 0.0);
    // Subtle wrap only at terminator to preserve crisp facet boundaries without black crush
    float direct_wrap = smoothstep(-0.06, 0.36, NdotL) * 0.18 + diffuse * 0.82;
    vec3 sun_light = vec3(0.84, 0.77, 0.66) * direct_wrap * 0.74;

    // 3. Balanced 3-band atmospheric ambient
    vec3 sky_color = vec3(0.24, 0.28, 0.36);
    vec3 horizon_color = vec3(0.28, 0.23, 0.18);
    vec3 ground_color = vec3(0.20, 0.14, 0.09);

    float sky_weight = clamp(n.y, 0.0, 1.0);
    float ground_weight = clamp(-n.y, 0.0, 1.0);
    float horizon_weight = clamp(1.0 - sky_weight - ground_weight, 0.0, 1.0);
    vec3 ambient = sky_color * sky_weight + horizon_color * horizon_weight + ground_color * ground_weight;

    // 4. Subtle contact AO near the arena floor
    float ground_ao = clamp((var_world_pos.y + 0.18) / 0.85, 0.76, 1.0);

    // 5. Stylized rim accent (subtle, does not wash out surfaces)
    float NdotV = max(dot(n, view_dir), 0.0);
    float rim = pow(1.0 - NdotV, 3.2);
    float sun_backlight = max(dot(view_dir, -sun_dir), 0.0);
    vec3 rim_glow = vec3(0.95, 0.82, 0.65) * rim * (0.035 + 0.055 * sun_backlight);

    // 6. Tight metallic specular glints
    vec3 h = normalize(sun_dir + view_dir);
    float NdotH = max(dot(n, h), 0.0);
    float spec = pow(NdotH, 36.0);
    float glint = pow(NdotH, 80.0);
    vec3 spec_light = mix(vec3(1.0, 0.95, 0.85), tint.rgb, 0.30) * (spec * 0.08 + glint * 0.14);

    // Total light: in direct sun ~0.80 - 0.90, in shadow ~0.24 (crisp 3.5:1 ratio)
    vec3 total_light = (sun_light + ambient) * ground_ao;
    vec3 color = tint.rgb * total_light + rim_glow + spec_light;

    // 7. Distance fog
    float fog_range = max(fog_params.y - fog_params.x, 1.0);
    float fog_dist = max(var_depth - fog_params.x, 0.0);
    float fog_factor = clamp(fog_dist / fog_range, 0.0, 1.0);
    fog_factor = pow(fog_factor, 1.4) * fog_color.a;

    float sun_scatter = pow(max(dot(view_dir, sun_dir), 0.0), 3.0);
    vec3 inscatter_color = mix(fog_color.rgb, vec3(0.85, 0.68, 0.48), sun_scatter * 0.25);
    color = mix(color, inscatter_color, fog_factor);

    // 8. Soft highlight protection (prevents blowouts on high-specular glints)
    color = color / (1.0 + color * 0.06);

    out_fragColor = vec4(color, 1.0);
}
