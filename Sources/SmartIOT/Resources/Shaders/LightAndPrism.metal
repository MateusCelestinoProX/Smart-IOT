// 10 Shaders: Side Rays, Prism, Prismatic Burst, Beams, Lightning, Evil Eye, Magic Rings, Light Tunnel, Liquid Chrome, Balatro

fragment float4 shader_siderays(VertexOut in [[stage_in]], constant Uniforms& u [[buffer(0)]]) {
    float2 p = getNormUV(in.position.xy, u);
    float t = u.uTime * u.uSpeed * 0.55;
    float a1 = atan2(p.y - 0.1, p.x + 0.15);
    float a2 = atan2(1.1 - p.y, 1.15 - p.x);
    float ray1 = pow(max(0.0, 0.55 + 0.45 * sin(a1 * 11.0 + t * 1.3 + sin(p.x * 3.0))), 2.2);
    float ray2 = pow(max(0.0, 0.55 + 0.45 * cos(a2 * 9.0 - t * 1.1 + cos(p.y * 3.0))), 2.2);
    float f1 = exp(-length(p - float2(0.0, 0.15)) * 1.15);
    float f2 = exp(-length(p - float2(1.0, 0.85)) * 1.15);
    return finalizeShaderColor(u.uColor1 * ray1 * f1 * 2.1 + u.uColor2 * ray2 * f2 * 2.1, u);
}

fragment float4 shader_prism(VertexOut in [[stage_in]], constant Uniforms& u [[buffer(0)]]) {
    float2 p = getCenteredUV(in.position.xy, u);
    float t = u.uTime * u.uSpeed * 0.5;
    float2 rp = rot2d(t * 0.35) * p;
    float tri = max(abs(rp.x) * 0.866025 + rp.y * 0.5, -rp.y) - 0.28;
    float edge = exp(-abs(tri) * 24.0);
    float disp = sin(rp.x * 16.0 - t * 2.0) * 0.5 + 0.5;
    float3 spectrum = cosineGradient(disp + atan2(p.y, p.x) / TAU, float3(0.5), float3(0.5), float3(1.0), float3(0.0, 0.33, 0.67));
    float beam = exp(-abs(p.y - p.x * 0.35) * 14.0) * smoothstep(-0.2, 0.5, p.x);
    return finalizeShaderColor((u.uColor1 * edge + spectrum * beam) * 1.4, u);
}

fragment float4 shader_prismaticburst(VertexOut in [[stage_in]], constant Uniforms& u [[buffer(0)]]) {
    float2 p = getCenteredUV(in.position.xy, u);
    float t = u.uTime * u.uSpeed * 0.65;
    float a = atan2(p.y, p.x);
    float d = length(p);
    float rays = pow(0.5 + 0.5 * sin(a * 14.0 + t * 1.8 + sin(d * 6.0 - t)), 3.0);
    float3 spec = cosineGradient(a / TAU + t * 0.12, float3(0.5), float3(0.5), float3(1.0), float3(0.1, 0.4, 0.7));
    float3 col = mix(u.uColor1, spec, 0.65) * rays * exp(-d * 1.4) * 2.0 + u.uColor2 * exp(-d * 3.5) * 0.8;
    return finalizeShaderColor(col, u);
}

fragment float4 shader_beams(VertexOut in [[stage_in]], constant Uniforms& u [[buffer(0)]]) {
    float2 p = getCenteredUV(in.position.xy, u);
    float t = u.uTime * u.uSpeed * 0.55;
    float2 rp = rot2d(0.32) * p;
    float3 col = float3(0.0);
    for (int i = -3; i <= 3; i++) {
        float fi = float(i);
        float offset = fi * 0.22 + 0.08 * sin(t + fi * 1.3);
        float width = 0.04 + 0.02 * sin(t * 0.7 + fi);
        float beam = exp(-pow((rp.x - offset) / width, 2.0));
        col += mix(u.uColor1, u.uColor2, (fi + 3.0) / 6.0) * beam * 0.55;
    }
    return finalizeShaderColor(col * (0.7 + 0.3 * sin(rp.y * 3.0 - t)), u);
}

fragment float4 shader_lightning(VertexOut in [[stage_in]], constant Uniforms& u [[buffer(0)]]) {
    float2 p = getCenteredUV(in.position.xy, u);
    float t = u.uTime * u.uSpeed * 1.4;
    float3 col = float3(0.0);
    for (int i = 0; i < 3; i++) {
        float fi = float(i);
        float n = fbm2D(float2(p.y * 3.2 + fi * 4.0, floor(t * 3.0) * 0.7 + t * 0.35), 4) - 0.5;
        float dist = abs(p.x - n * (0.75 + fi * 0.15));
        float bolt = 0.014 / (dist + 0.008);
        col += mix(u.uColor1, u.uColor2, fi / 2.0) * bolt * 0.42;
    }
    return finalizeShaderColor(col, u);
}

fragment float4 shader_evileye(VertexOut in [[stage_in]], constant Uniforms& u [[buffer(0)]]) {
    float2 p = getCenteredUV(in.position.xy, u);
    float t = u.uTime * u.uSpeed * 0.6;
    float d = length(p);
    float a = atan2(p.y, p.x);
    float iris = smoothstep(0.36, 0.34, d) * smoothstep(0.11, 0.14, d);
    float fibers = 0.5 + 0.5 * sin(a * 32.0 + fbm2D(float2(d * 8.0 - t, a * 2.0), 3) * 6.0);
    float sclera = exp(-pow((abs(p.y) - 0.28 * max(0.0, 1.0 - p.x * p.x * 2.5)) * 12.0, 2.0));
    float3 col = u.uColor1 * iris * (0.5 + fibers) * 1.3 + u.uColor2 * sclera * 0.9;
    return finalizeShaderColor(col, u);
}

fragment float4 shader_magicrings(VertexOut in [[stage_in]], constant Uniforms& u [[buffer(0)]]) {
    float2 p = getCenteredUV(in.position.xy, u);
    float t = u.uTime * u.uSpeed * 0.75;
    float d = length(p);
    float a = atan2(p.y, p.x);
    float3 col = float3(0.0);
    for (int i = 1; i <= 5; i++) {
        float fi = float(i);
        float r = fi * 0.11 + 0.015 * sin(a * (fi + 2.0) + t * (i % 2 == 0 ? 1.5 : -1.5));
        float ring = exp(-abs(d - r) * 55.0);
        col += mix(u.uColor1, u.uColor2, fi / 5.0) * ring * 1.1;
    }
    return finalizeShaderColor(col, u);
}

fragment float4 shader_lighttunnel(VertexOut in [[stage_in]], constant Uniforms& u [[buffer(0)]]) {
    float2 p = getCenteredUV(in.position.xy, u);
    float t = u.uTime * u.uSpeed * 0.9;
    float d = max(length(p), 0.04);
    float a = atan2(p.y, p.x) / TAU + 0.5;
    float z = 0.45 / d + t;
    float grid = smoothstep(0.85, 0.98, abs(sin(z * PI * 2.0))) + smoothstep(0.88, 0.99, abs(sin(a * PI * 12.0)));
    float3 col = mix(u.uColor2, u.uColor1, fract(z * 0.25)) * grid * smoothstep(0.03, 0.25, d) * 1.15;
    return finalizeShaderColor(col, u);
}

fragment float4 shader_liquidchrome(VertexOut in [[stage_in]], constant Uniforms& u [[buffer(0)]]) {
    float2 p = getCenteredUV(in.position.xy, u) * 2.2;
    float t = u.uTime * u.uSpeed * 0.45;
    float n1 = fbm2D(p + t * 0.25, 4);
    float n2 = fbm2D(p * 1.7 - float2(n1 * 1.4, t * 0.2), 4);
    float2 grad = float2(sin(n2 * 10.0), cos(n1 * 10.0));
    float spec = pow(max(0.0, dot(normalize(grad), normalize(float2(0.7, 0.7)))), 3.0);
    float3 col = mix(u.uColor2 * 0.4, u.uColor1 * 1.1, n2) + float3(0.65) * spec;
    return finalizeShaderColor(col, u);
}

fragment float4 shader_balatro(VertexOut in [[stage_in]], constant Uniforms& u [[buffer(0)]]) {
    float2 uv = getCenteredUV(in.position.xy, u) * 2.5;
    float t = u.uTime * u.uSpeed * 0.55;
    float d = length(uv);
    float2 p = uv;
    for (int i = 0; i < 4; i++) {
        p = float2(sin(p.y * 1.8 + t), cos(p.x * 1.8 - t * 0.8)) + uv * 0.45;
    }
    float swirl = 0.5 + 0.5 * sin(length(p) * 3.0 - d * 2.5 + t);
    float3 col = mix(u.uColor2 * 0.5, u.uColor1 * 1.35, smoothstep(0.2, 0.85, swirl));
    return finalizeShaderColor(col, u);
}
