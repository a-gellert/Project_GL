// Общий свет Scrap Pit. Значения по умолчанию лежат в .material, тему арены
// подставляет render-скрипт (data/themes_db.lua).
uniform fs_light
{
    mediump vec4 sun_dir;       // xyz — направление НА солнце (мир)
    mediump vec4 sun_color;
    mediump vec4 sky_color;     // свет сверху и отражение в металле
    mediump vec4 ground_color;  // отражённый свет снизу
    mediump vec4 rim_color;     // контровой ободок
    mediump vec4 fog_color;
    mediump vec4 fog_params;    // x — начало, y — конец, z — сила
};

// base — цвет в sRGB, n — нормаль, v — к камере; gloss 0..1, metal 0..1
vec3 sp_shade(vec3 base, vec3 n, vec3 v, float metal, float gloss, float wrap)
{
    vec3 l = sun_dir.xyz;
    float ndl = dot(n, l);
    // мягкий «мультяшный» переход света и тени
    float lit = smoothstep(-wrap, 0.55, ndl) * 0.75 + max(ndl, 0.0) * 0.25;
    float up = n.y * 0.5 + 0.5;
    vec3 amb = mix(ground_color.rgb, sky_color.rgb, up);
    vec3 col = base * (amb + sun_color.rgb * lit);

    vec3 h = normalize(l + v);
    float ndh = max(dot(n, h), 0.0);
    if (metal > 0.01) {
        vec3 r = reflect(-v, n);
        vec3 env = mix(ground_color.rgb * 0.9, fog_color.rgb * 1.05, smoothstep(-0.35, 0.02, r.y));
        env = mix(env, sky_color.rgb * 1.7, smoothstep(0.05, 0.75, r.y));
        vec3 m = base * (env * 0.85 + amb * 0.25 + sun_color.rgb * lit * 0.45);
        m += sun_color.rgb * (pow(ndh, 48.0) * 0.75 + pow(ndh, 9.0) * 0.14) * (0.45 + 0.55 * base);
        col = mix(col, m, metal);
    } else {
        col += sun_color.rgb * pow(ndh, 24.0) * gloss;
    }
    float ndv = max(dot(n, v), 0.0);
    float rim = 1.0 - ndv;
    rim = rim * rim * rim;
    col += rim_color.rgb * rim * (0.35 + 0.65 * up) * (0.4 + 0.6 * max(dot(v, -l) + 0.6, 0.0));
    return col;
}

vec3 sp_fog(vec3 col, float dist)
{
    float f = clamp((dist - fog_params.x) / max(fog_params.y - fog_params.x, 1.0), 0.0, 1.0);
    return mix(col, fog_color.rgb, f * fog_params.z);
}

// мягкое сжатие пересветов
vec3 sp_tone(vec3 c)
{
    vec3 over = max(c - 0.82, 0.0);
    return min(c, vec3(0.82)) + over / (1.0 + over * 4.0);
}
