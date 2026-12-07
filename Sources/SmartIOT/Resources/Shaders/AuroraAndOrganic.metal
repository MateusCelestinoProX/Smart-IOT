// 10 Shaders: Soft Aurora, Aurora, Plasma Wave, Plasma, Dark Veil, Liquid Ether, Ferrofluid, Silk, Molten Metal, Orb

static float auroraBand(float t, float2 shift, float2 fragCoord, constant Uniforms& u) {
    float2 uv = fragCoord / max(u.uResolution.y, 1.0);
    uv.y = 1.0 - uv.y;
    uv += shift;
    float noiseVal = 0.0;
    float freq = u.uNoiseFreq;
    float amp = u.uNoiseAmp;
    float2 samplePos = uv * u.uScale;
    for (int i = 0; i < 3; i++) {
        noiseVal += perlin3D(amp, freq, samplePos.x, samplePos.y, t);
        amp *= u.uOctaveDecay;
        freq *= 2.0;
    }
    float yBand = uv.y * 6.0 - u.uBandHeight * 6.0;
    return 0.48 * max(exp(u.uBandSpread * (1.0 - 0.85 * abs(noiseVal + yBand))), 0.0);
}

fragment float4 shader_softaurora(VertexOut in [[stage_in]], constant Uniforms& u [[buffer(0)]]) {
    float2 fragCoord = in.position.xy;
    float2 uv = getNormUV(fragCoord, u);
    float2 shift = u.uEnableMouse > 0.5 ? (u.uMouse - 0.5) * u.uMouseInfluence : float2(0.0);
    float t = u.uSpeed * 0.45 * u.uTime;
    float glow1 = auroraBand(t, shift, fragCoord, u);
    float glow2 = auroraBand(t + u.uLayerOffset, shift * 1.3, fragCoord, u);
    float3 g1 = cosineGradient(uv.x + u.uTime * u.uSpeed * 0.22 * u.uColorSpeed, float3(0.5), float3(0.5), float3(1.0), float3(0.3, 0.2, 0.2));
    float3 g2 = cosineGradient(uv.y + u.uTime * u.uSpeed * 0.14 * u.uColorSpeed, float3(0.5), float3(0.5), float3(2.0, 1.0, 0.0), float3(0.5, 0.2, 0.25));
    return finalizeShaderColor(1.25 * glow1 * g1 * u.uColor1 + 1.2 * glow2 * g2 * u.uColor2, u);
}

fragment float4 shader_aurora(VertexOut in [[stage_in]], constant Uniforms& u [[buffer(0)]]) {
    float2 uv = getNormUV(in.position.xy, u);
    float t = u.uTime * u.uSpeed * 0.4;
    float3 c = float3(0.0);
    for (int i = 0; i < 4; i++) {
        float fi = float(i);
        float n = fbm2D(float2(uv.x * (2.0 + fi * 0.6) + t * 0.15, uv.y * 1.4 - t * 0.08 + fi * 1.7), 4);
        float ribbon = exp(-pow((uv.y - (0.32 + fi * 0.12 + (n - 0.5) * 0.42)) * 5.2, 2.0));
        float3 col = mix(u.uColor1, u.uColor2, fi / 3.0);
        c += col * ribbon * (0.65 + 0.35 * sin(uv.x * 5.0 + t + fi));
    }
    return finalizeShaderColor(c * 1.15, u);
}

fragment float4 shader_plasmawave(VertexOut in [[stage_in]], constant Uniforms& u [[buffer(0)]]) {
    float2 uv = getCenteredUV(in.position.xy, u) * 3.0;
    float t = u.uTime * u.uSpeed * 0.65;
    float v = sin(uv.x * 1.4 + t) + sin((uv.y * 1.6 + t) * 0.8) + sin((uv.x + uv.y + t) * 0.9);
    float cx = uv.x + 0.5 * sin(t * 0.5), cy = uv.y + 0.5 * cos(t * 0.35);
    v += sin(sqrt(cx * cx + cy * cy + 1.0) * 1.8 - t);
    float wave = 0.5 + 0.5 * sin(v * 1.4);
    return finalizeShaderColor(mix(u.uColor2 * 0.45, u.uColor1 * 1.35, pow(wave, 1.5)) * (0.55 + 0.65 * wave), u);
}

fragment float4 shader_plasma(VertexOut in [[stage_in]], constant Uniforms& u [[buffer(0)]]) {
    float2 p = getCenteredUV(in.position.xy, u) * 4.0;
    float t = u.uTime * u.uSpeed * 0.7;
    float a = sin(p.x + sin(p.y * 1.3 + t)) + cos(p.y * 1.1 - t * 0.8);
    float b = sin(length(p) * 2.2 - t * 1.4);
    float3 col = cosineGradient((a + b) * 0.25 + t * 0.05, float3(0.5), float3(0.5), float3(1.0), float3(0.0, 0.33, 0.67));
    return finalizeShaderColor(col * mix(u.uColor2, u.uColor1, 0.5 + 0.5 * sin(a)) * 1.65, u);
}

fragment float4 shader_darkveil(VertexOut in [[stage_in]], constant Uniforms& u [[buffer(0)]]) {
    float2 p = getNormUV(in.position.xy, u);
    float t = u.uTime * u.uSpeed * 0.38;
    float n1 = perlin3D(1.0, 2.2, p.x, p.y, t);
    float n2 = perlin3D(0.6, 4.1, p.x + n1 * 0.35, p.y - n1 * 0.25, t * 1.2);
    float fold1 = smoothstep(0.0, 0.75, 0.5 + 0.5 * sin(p.y * 4.0 + n1 * 3.5 + t));
    float fold2 = smoothstep(0.1, 0.9, 0.5 + 0.5 * cos(p.x * 3.2 + n2 * 3.0 - t * 0.8));
    return finalizeShaderColor(u.uColor1 * fold1 * 1.1 + u.uColor2 * fold2 * 0.95, u);
}

fragment float4 shader_liquidether(VertexOut in [[stage_in]], constant Uniforms& u [[buffer(0)]]) {
    float2 p = getCenteredUV(in.position.xy, u) * 2.2;
    float t = u.uTime * u.uSpeed * 0.45;
    float2 q = float2(fbm2D(p + t * 0.2, 4), fbm2D(p + float2(5.2, 1.3) - t * 0.15, 4));
    float2 r = float2(fbm2D(p + 3.5 * q + float2(1.7, 9.2) + t * 0.18, 4), fbm2D(p + 3.5 * q + float2(8.3, 2.8) - t * 0.12, 4));
    float f = fbm2D(p + 2.5 * r, 4);
    float3 col = mix(u.uColor2 * 0.4, u.uColor1 * 1.3, smoothstep(0.15, 0.85, f));
    col += u.uColor2 * pow(clamp(length(r), 0.0, 1.0), 2.0) * 0.7;
    return finalizeShaderColor(col, u);
}

fragment float4 shader_ferrofluid(VertexOut in [[stage_in]], constant Uniforms& u [[buffer(0)]]) {
    float2 p = getCenteredUV(in.position.xy, u) * 2.6;
    float t = u.uTime * u.uSpeed * 0.6;
    float ang = atan2(p.y, p.x);
    float rad = length(p);
    float spikes = 0.28 * sin(ang * 9.0 + t * 2.0) * cos(rad * 6.0 - t * 2.4);
    float blob = fbm2D(p * 1.8 + spikes + float2(cos(t * 0.4), sin(t * 0.5)), 4);
    float ridge = smoothstep(0.42, 0.58, blob + 0.18 * (1.0 - rad));
    float spec = pow(max(0.0, 1.0 - abs(blob - 0.5) * 8.0), 3.0);
    return finalizeShaderColor(mix(u.uColor2 * 0.25, u.uColor1 * 0.9, ridge) + (u.uColor1 + float3(0.4)) * spec * 1.1, u);
}

fragment float4 shader_silk(VertexOut in [[stage_in]], constant Uniforms& u [[buffer(0)]]) {
    float2 uv = getCenteredUV(in.position.xy, u) * 2.4;
    float t = u.uTime * u.uSpeed * 0.5;
    float2 p = rot2d(0.45) * uv;
    float wave = sin(p.x * 3.0 + sin(p.y * 2.2 + t)) + 0.5 * cos(p.y * 4.0 - t * 1.2);
    float sheen = pow(0.5 + 0.5 * sin(wave * 2.5 + t), 2.6);
    float3 col = mix(u.uColor2 * 0.35, u.uColor1 * 1.15, sheen) + float3(0.15) * pow(sheen, 4.0);
    return finalizeShaderColor(col, u);
}

fragment float4 shader_moltenmetal(VertexOut in [[stage_in]], constant Uniforms& u [[buffer(0)]]) {
    float2 p = getCenteredUV(in.position.xy, u) * 2.4;
    float t = u.uTime * u.uSpeed * 0.45;
    float n = fbm2D(p + float2(sin(t * 0.3), cos(t * 0.25)), 5);
    float n2 = fbm2D(p * 2.0 - n * 1.8 + t * 0.2, 4);
    float metallic = pow(clamp(sin(n2 * 9.0 + t), 0.0, 1.0), 2.0);
    float3 col = mix(u.uColor2 * 0.3, u.uColor1 * 1.4, metallic) + float3(0.35) * pow(metallic, 5.0);
    return finalizeShaderColor(col, u);
}

fragment float4 shader_orb(VertexOut in [[stage_in]], constant Uniforms& u [[buffer(0)]]) {
    float2 p = getCenteredUV(in.position.xy, u);
    float t = u.uTime * u.uSpeed * 0.7;
    float d = length(p);
    float ang = atan2(p.y, p.x);
    float ringNoise = 0.05 * sin(ang * 5.0 + t * 2.0) + 0.03 * cos(ang * 8.0 - t * 1.5);
    float core = exp(-pow((d - (0.34 + ringNoise)) * 9.0, 2.0));
    float inner = smoothstep(0.38, 0.0, d) * (0.45 + 0.55 * fbm2D(p * 4.5 + t * 0.5, 4));
    float halo = exp(-d * 3.2) * 0.65;
    return finalizeShaderColor(u.uColor1 * (core * 1.5 + halo) + u.uColor2 * inner * 1.2, u);
}
