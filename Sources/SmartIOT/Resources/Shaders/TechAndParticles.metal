// 8 Shaders: Particles, Ghost Fibers, Dither, Faulty Terminal, Morph Slider, Antigravity, Letter Glitch, Pixel Blast

fragment float4 shader_particles(VertexOut in [[stage_in]], constant Uniforms& u [[buffer(0)]]) {
    float2 p = getCenteredUV(in.position.xy, u) * 5.0;
    float t = u.uTime * u.uSpeed * 0.55;
    float3 col = float3(0.0);
    for (int layer = 0; layer < 3; layer++) {
        float fl = float(layer);
        float2 lp = p * (1.0 + fl * 0.45) + float2(0.0, -t * (0.4 + fl * 0.25));
        float2 id = floor(lp);
        float2 gv = fract(lp) - 0.5;
        float2 rnd = hash22(id + fl * 19.3);
        float2 pos = (rnd - 0.5) * 0.65 + 0.15 * float2(sin(t + rnd.x * TAU), cos(t + rnd.y * TAU));
        float star = 0.018 / (length(gv - pos) + 0.012);
        col += mix(u.uColor1, u.uColor2, rnd.x) * star * 0.32;
    }
    return finalizeShaderColor(col, u);
}

fragment float4 shader_ghostfibers(VertexOut in [[stage_in]], constant Uniforms& u [[buffer(0)]]) {
    float2 p = getCenteredUV(in.position.xy, u) * 2.0;
    float t = u.uTime * u.uSpeed * 0.45;
    float3 col = float3(0.0);
    for (int i = 0; i < 6; i++) {
        float fi = float(i);
        float n = perlin3D(0.55, 1.8, p.x + fi * 0.7, p.y, t + fi * 0.5);
        float fiber = exp(-abs(n) * 18.0);
        col += mix(u.uColor1, u.uColor2, fi / 5.0) * fiber * 0.65;
    }
    return finalizeShaderColor(col, u);
}

fragment float4 shader_dither(VertexOut in [[stage_in]], constant Uniforms& u [[buffer(0)]]) {
    float2 fragCoord = in.position.xy;
    float2 uv = getCenteredUV(fragCoord, u);
    float t = u.uTime * u.uSpeed * 0.5;
    float wave = fbm2D(uv * 2.8 + t * 0.35, 4);
    float2 cell = floor(fragCoord / 5.0);
    float bayer = fract(dot(cell, float2(0.75487766, 0.56984029)));
    float dotMask = step(bayer, wave * 1.15);
    return finalizeShaderColor(mix(u.uColor2 * 0.2, u.uColor1 * 1.25, dotMask), u);
}

fragment float4 shader_faultyterminal(VertexOut in [[stage_in]], constant Uniforms& u [[buffer(0)]]) {
    float2 uv = getNormUV(in.position.xy, u);
    float t = u.uTime * u.uSpeed;
    float glitch = step(0.92, hash12(float2(floor(uv.y * 28.0), floor(t * 7.0)))) * 0.08;
    float2 gUv = float2(uv.x + glitch, uv.y);
    float scanline = 0.72 + 0.28 * sin(gUv.y * 240.0 + t * 8.0);
    float block = hash12(floor(gUv * float2(26.0, 42.0)) + floor(t * 4.0) * 0.1);
    float3 col = mix(u.uColor2 * 0.25, u.uColor1 * 1.2, step(0.65, block)) * scanline;
    return finalizeShaderColor(col, u);
}

fragment float4 shader_morphslider(VertexOut in [[stage_in]], constant Uniforms& u [[buffer(0)]]) {
    float2 p = getCenteredUV(in.position.xy, u);
    float t = u.uTime * u.uSpeed * 0.65;
    float m = 0.5 + 0.5 * sin(t);
    float dCircle = length(p) - 0.34;
    float2 q = abs(p) - float2(0.28);
    float dBox = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0);
    float d = mix(dCircle, dBox, m);
    float glow = exp(-abs(d) * 20.0) + exp(-max(d, 0.0) * 5.0) * 0.45;
    return finalizeShaderColor(mix(u.uColor1, u.uColor2, m) * glow * 1.2, u);
}

fragment float4 shader_antigravity(VertexOut in [[stage_in]], constant Uniforms& u [[buffer(0)]]) {
    float2 p = getCenteredUV(in.position.xy, u);
    float t = u.uTime * u.uSpeed * 0.6;
    float3 col = float3(0.0);
    for (int i = 0; i < 12; i++) {
        float fi = float(i);
        float x = (hash12(float2(fi, 1.0)) - 0.5) * 1.4;
        float y = fract(hash12(float2(fi, 2.0)) + t * (0.18 + 0.08 * hash12(float2(fi, 3.0)))) * 1.4 - 0.7;
        float r = 0.04 + 0.05 * hash12(float2(fi, 4.0));
        float d = length(p - float2(x, y));
        col += mix(u.uColor1, u.uColor2, fi / 11.0) * exp(-abs(d - r) * 35.0) * 0.9;
    }
    return finalizeShaderColor(col, u);
}

fragment float4 shader_letterglitch(VertexOut in [[stage_in]], constant Uniforms& u [[buffer(0)]]) {
    float2 fragCoord = in.position.xy;
    float t = u.uTime * u.uSpeed;
    float2 cell = floor(fragCoord / 18.0);
    float2 f = fract(fragCoord / 18.0);
    float tick = floor(t * (2.5 + 3.0 * hash12(cell)));
    float glyphSeed = hash12(cell + tick * 0.13);
    float sub = step(0.45, hash12(floor(f * 4.0) + glyphSeed * 17.0));
    float mask = step(0.15, f.x) * step(f.x, 0.85) * step(0.15, f.y) * step(f.y, 0.85);
    float activeCell = step(0.45, hash12(cell * 1.7 + floor(t * 0.6) * 0.1));
    return finalizeShaderColor(mix(u.uColor2, u.uColor1, glyphSeed) * sub * mask * activeCell * 1.15, u);
}

fragment float4 shader_pixelblast(VertexOut in [[stage_in]], constant Uniforms& u [[buffer(0)]]) {
    float2 p = getCenteredUV(in.position.xy, u);
    float t = u.uTime * u.uSpeed * 0.85;
    float2 grid = floor(p * 18.0) / 18.0;
    float d = length(grid);
    float pulse = 0.5 + 0.5 * sin(d * 14.0 - t * 3.5);
    float2 f = abs(fract(p * 18.0) - 0.5);
    float pixel = step(max(f.x, f.y), 0.38 * pulse + 0.08);
    return finalizeShaderColor(mix(u.uColor2, u.uColor1, pulse) * pixel * exp(-d * 0.85) * 1.35, u);
}
