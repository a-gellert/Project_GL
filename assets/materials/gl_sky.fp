#version 140

in mediump vec3 var_dir;

out vec4 out_fragColor;

uniform fs_uniforms
{
    mediump vec4 sun_dir;
    mediump vec4 fog_color;
    mediump vec4 sky_top;
    mediump vec4 sky_mid;
    mediump vec4 sun_disc;   // rgb диска, a — яркость ореола
    mediump vec4 sky_extra;  // x — пыльные полосы, y — звёзды
};

float hash21(vec2 p)
{
    p = fract(p * vec2(123.34, 345.45));
    p += dot(p, p + 34.345);
    return fract(p.x * p.y);
}

float noise(vec2 p)
{
    vec2 i = floor(p);
    vec2 f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    return mix(mix(hash21(i), hash21(i + vec2(1.0, 0.0)), f.x),
               mix(hash21(i + vec2(0.0, 1.0)), hash21(i + vec2(1.0, 1.0)), f.x), f.y);
}

void main()
{
    vec3 d = normalize(var_dir);
    float h = max(d.y, 0.0);
    vec3 col = mix(fog_color.rgb, sky_mid.rgb, smoothstep(0.0, 0.18, h));
    col = mix(col, sky_top.rgb, smoothstep(0.14, 0.65, h));
    // облака и полосы пыли
    vec2 uv = d.xz / (h + 0.16);
    float n = noise(uv * vec2(0.9, 2.3)) * 0.65 + noise(uv * vec2(2.6, 6.1)) * 0.35;
    float cloud = smoothstep(0.50, 0.82, n) * smoothstep(0.02, 0.20, h) * sky_extra.x;
    col = mix(col, fog_color.rgb * 1.12, cloud);
    float s = max(dot(d, sun_dir.xyz), 0.0);
    col += sun_disc.rgb * (pow(s, 8.0) * 0.22 + pow(s, 90.0) * 0.45) * sun_disc.a;
    col = mix(col, sun_disc.rgb * 1.25, smoothstep(0.9990, 0.99935, s));
    if (sky_extra.y > 0.0) {
        vec2 g = floor(d.xz / (h + 0.35) * 90.0);
        col += vec3(step(0.9965, hash21(g))) * sky_extra.y * smoothstep(0.08, 0.3, h);
    }
    out_fragColor = vec4(col, 1.0);
}
