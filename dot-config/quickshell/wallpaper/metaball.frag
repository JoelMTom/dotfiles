#version 440
// Compile: qsb --qt6 -o metaball.qsb metaball.frag
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;

layout(std140, binding = 0) uniform buf {
    mat4 qt_Matrix;
    float qt_Opacity;
    float uTime;
    vec2 uResolution;
    vec4 uBase;
    vec4 uSurface;
    vec4 uText;
    vec4 uBlue;
    vec4 uPurple;
    vec4 uCyan;
    vec4 uGreen;
    vec4 uGold;
    vec4 uLine;
};

float blob(vec2 p, vec2 c, float r) {
    vec2 d = p - c;
    return (r * r) / (dot(d, d) + r * r * 0.10);
}

void add(inout float field, inout vec3 tint, vec2 p, vec2 c, float r, float w, vec3 color) {
    float v = blob(p, c, r) * w;
    field += v;
    tint += color * v;
}

void main() {
    vec2 uv = qt_TexCoord0;
    float aspect = uResolution.x / max(uResolution.y, 1.0);
    vec2 p = vec2(uv.x * aspect, uv.y);
    float t = uTime;

    // Slow liquid distortion
    p += vec2(sin(p.y * 6.0 + t * 0.30), cos(p.x * 8.0 - t * 0.26)) * 0.016;

    float field = 0.0;
    vec3 tint = vec3(0.0);

    add(field, tint, p,
        vec2(aspect * (0.50 + 0.33 * sin(t * 0.23)), 0.48 + 0.25 * cos(t * 0.19)),
        0.235, 1.00, uBlue.rgb);
    add(field, tint, p,
        vec2(aspect * (0.50 + 0.29 * cos(t * 0.17 + 1.1)), 0.52 + 0.27 * sin(t * 0.21 + 0.6)),
        0.215, 0.95, uPurple.rgb);
    add(field, tint, p,
        vec2(aspect * (0.50 + 0.38 * sin(t * 0.13 + 3.2)), 0.50 + 0.20 * sin(t * 0.29 + 0.4)),
        0.195, 0.85, uCyan.rgb);
    add(field, tint, p,
        vec2(aspect * (0.50 + 0.22 * sin(t * 0.31 + 2.4)), 0.50 + 0.33 * cos(t * 0.25 + 1.8)),
        0.175, 0.80, uGreen.rgb);
    add(field, tint, p,
        vec2(aspect * (0.50 + 0.17 * cos(t * 0.27 + 0.9)), 0.50 + 0.36 * sin(t * 0.23 + 2.7)),
        0.160, 0.72, uGold.rgb);
    add(field, tint, p,
        vec2(aspect * (0.50 + 0.41 * cos(t * 0.11 + 2.0)), 0.50 + 0.13 * sin(t * 0.37 + 1.3)),
        0.150, 0.64, uBlue.rgb);
    add(field, tint, p,
        vec2(aspect * (0.50 + 0.10 * sin(t * 0.41 + 4.2)), 0.50 + 0.41 * cos(t * 0.15 + 0.3)),
        0.145, 0.58, uPurple.rgb);

    float vig = smoothstep(1.30, 0.20, length((uv - 0.5) * vec2(aspect, 1.0)));
    vec3 base = mix(uBase.rgb, uSurface.rgb,
        0.20 * smoothstep(0.15, 1.0, length(uv - 0.5) * 1.7));
    vec3 col = base * (0.82 + 0.18 * vig);

    vec3 liquidColor = tint / max(field, 0.0001);
    float liquid = smoothstep(0.88, 1.18, field);
    vec3 liquidFill = mix(uBase.rgb, liquidColor, 0.78);
    col = mix(col, liquidFill, liquid * 0.82);

    float rim = smoothstep(0.78, 1.00, field) * (1.0 - smoothstep(1.00, 1.20, field));
    col += mix(liquidColor, uText.rgb, 0.45) * rim * 0.85;

    float aura = smoothstep(0.12, 0.86, field) * (1.0 - smoothstep(0.86, 1.12, field));
    col += liquidColor * aura * 0.22;
    col += uLine.rgb * 0.030 * smoothstep(0.0, 0.15, abs(uv.x - 0.5) - 0.38);

    fragColor = vec4(col, 1.0) * qt_Opacity;
}
