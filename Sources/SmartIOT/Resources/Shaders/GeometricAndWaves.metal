// 9 Shaders: Strands, Web Threads, Topography, Floating Lines, Line Waves, Ripple Grid, Radar, Grid Scan, Acid Squares

fragment float4 shader_strands(VertexOut in [[stage_in]], constant Uniforms& u [[buffer(0)]]) {
    float2 p = getCenteredUV(in.position.xy, u);
    float t = u.uTime * u.uSpeed * 0.65;
    float3 col = float3(0.0);
    for (int i = 0; i < 7; i++) {
        float fi = float(i);
        float y = 0.22 * sin(p.x * (2.6 + fi * 0.3) + t + fi * 0.85) * cos(p.x * 1.2 - t * 0.4);
        float strand = 0.009 / (abs(p.y - y) + 0.006);
        col += mix(u.uColor1, u.uColor2, fi / 6.0) * strand * 0.34;
    }
    return finalizeShaderColor(col, u);
}

fragment float4 shader_webthreads(VertexOut in [[stage_in]], constant Uniforms& u [[buffer(0)]]) {
    float2 p = getCenteredUV(in.position.xy, u) * 3.2;
    float t = u.uTime * u.uSpeed * 0.45;
    float2 gv = fract(p) - 0.5;
    float2 id = floor(p);
    float minD = 1.0;
    for (int y = -1; y <= 1; y++) {
        for (int x = -1; x <= 1; x++) {
            float2 offs = float2(float(x), float(y));
            float2 n = hash22(id + offs);
            float2 pt = offs + 0.38 * sin(t + TAU * n) - gv;
            minD = min(minD, length(pt));
        }
    }
    float thread = exp(-abs(minD - 0.32) * 28.0) + exp(-minD * 10.0) * 0.7;
    return finalizeShaderColor(mix(u.uColor2, u.uColor1, 0.5 + 0.5 * sin(minD * 8.0)) * thread, u);
}

fragment float4 shader_topography(VertexOut in [[stage_in]], constant Uniforms& u [[buffer(0)]]) {
    float2 p = getCenteredUV(in.position.xy, u) * 2.4;
    float t = u.uTime * u.uSpeed * 0.22;
    float h = fbm2D(p + float2(t, t * 0.6), 4);
    float lines = abs(fract(h * 14.0) - 0.5);
    float contour = 1.0 - smoothstep(0.02, 0.09, lines);
    return finalizeShaderColor(mix(u.uColor2 * 0.35, u.uColor1 * 1.4, h) * (0.25 + contour * 1.25), u);
}

fragment float4 shader_floatinglines(VertexOut in [[stage_in]], constant Uniforms& u [[buffer(0)]]) {
    float2 p = getNormUV(in.position.xy, u);
    float t = u.uTime * u.uSpeed * 0.5;
    float3 col = float3(0.0);
    for (int i = 0; i < 8; i++) {
        float fi = float(i);
        float y = fract(fi * 0.13 + t * (0.04 + 0.01 * fi));
        float wave = 0.03 * sin(p.x * 8.0 + t * 1.4 + fi);
        float line = exp(-abs(p.y - y - wave) * 90.0);
        col += mix(u.uColor1, u.uColor2, fi / 7.0) * line * 0.95;
    }
    return finalizeShaderColor(col, u);
}

fragment float4 shader_linewaves(VertexOut in [[stage_in]], constant Uniforms& u [[buffer(0)]]) {
    float2 p = getCenteredUV(in.position.xy, u);
    float t = u.uTime * u.uSpeed * 0.75;
    float3 col = float3(0.0);
    for (int i = -6; i <= 6; i++) {
        float fi = float(i);
        float base = fi * 0.065;
        float disp = 0.07 * sin(p.x * 5.0 + t + fi * 0.45) * exp(-p.x * p.x * 0.8);
        float w = exp(-abs(p.y - base - disp) * 110.0);
        col += mix(u.uColor1, u.uColor2, (fi + 6.0) / 12.0) * w * 0.75;
    }
    return finalizeShaderColor(col, u);
}

fragment float4 shader_ripplegrid(VertexOut in [[stage_in]], constant Uniforms& u [[buffer(0)]]) {
    float2 p = getCenteredUV(in.position.xy, u) * 8.0;
    float t = u.uTime * u.uSpeed * 1.2;
    float d = length(p);
    float ripple = sin(d * 2.6 - t * 2.5);
    float2 dp = p + normalize(p + 0.001) * ripple * 0.25;
    float2 grid = abs(fract(dp) - 0.5);
    float line = 1.0 - smoothstep(0.03, 0.08, min(grid.x, grid.y));
    return finalizeShaderColor(mix(u.uColor2, u.uColor1, 0.5 + 0.5 * ripple) * line * exp(-d * 0.14) * 1.35, u);
}

fragment float4 shader_radar(VertexOut in [[stage_in]], constant Uniforms& u [[buffer(0)]]) {
    float2 p = getCenteredUV(in.position.xy, u);
    float t = u.uTime * u.uSpeed * 1.3;
    float d = length(p);
    float a = atan2(p.y, p.x);
    float sweep = fract((a - t) / TAU);
    float beam = pow(1.0 - sweep, 6.0) * step(d, 0.48);
    float rings = exp(-abs(fract(d * 8.0) - 0.5) * 35.0) * step(d, 0.48);
    float crossHair = (exp(-abs(p.x) * 180.0) + exp(-abs(p.y) * 180.0)) * step(d, 0.48) * 0.35;
    return finalizeShaderColor(u.uColor1 * beam * 1.35 + u.uColor2 * (rings * 0.55 + crossHair), u);
}

fragment float4 shader_gridscan(VertexOut in [[stage_in]], constant Uniforms& u [[buffer(0)]]) {
    float2 uv = getCenteredUV(in.position.xy, u);
    float t = u.uTime * u.uSpeed * 0.85;
    float z = 1.0 / (abs(uv.y) + 0.16);
    float2 g = float2(uv.x * z, z + t * 2.5);
    float2 f = abs(fract(g * 0.7) - 0.5);
    float lines = 1.0 - smoothstep(0.03, 0.08, min(f.x, f.y));
    float scan = exp(-abs(uv.y - 0.35 * sin(t)) * 18.0);
    return finalizeShaderColor((u.uColor1 * lines * exp(-z * 0.16) + u.uColor2 * scan * 0.9) * 1.25, u);
}

fragment float4 shader_acidsquares(VertexOut in [[stage_in]], constant Uniforms& u [[buffer(0)]]) {
    float2 p = getCenteredUV(in.position.xy, u) * 5.0;
    float t = u.uTime * u.uSpeed * 0.9;
    float2 rp = rot2d(t * 0.18) * p;
    float2 id = floor(rp);
    float2 f = abs(fract(rp) - 0.5);
    float rnd = hash12(id);
    float box = exp(-abs(max(f.x, f.y) - (0.28 + 0.14 * sin(t * 2.0 + rnd * TAU))) * 28.0);
    return finalizeShaderColor(mix(u.uColor1, u.uColor2, rnd) * box * 1.35, u);
}
