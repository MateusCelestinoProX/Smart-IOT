#include <metal_stdlib>
using namespace metal;

struct Uniforms {
    float uTime;
    float uSpeed;
    float uScale;
    float uBrightness;
    float3 uColor1;
    float uNoiseFreq;
    float3 uColor2;
    float uNoiseAmp;
    float2 uResolution;
    float2 uMouse;
    float uBandHeight;
    float uBandSpread;
    float uOctaveDecay;
    float uLayerOffset;
    float uColorSpeed;
    float uMouseInfluence;
    float uEnableMouse;
    float uPowerMix;
};

struct VertexOut {
    float4 position [[position]];
    float2 uv;
};

vertex VertexOut softAuroraVertex(uint vertexID [[vertex_id]]) {
    float2 positions[4] = {
        float2(-1.0, -1.0),
        float2( 1.0, -1.0),
        float2(-1.0,  1.0),
        float2( 1.0,  1.0)
    };
    float2 uvs[4] = {
        float2(0.0, 0.0),
        float2(1.0, 0.0),
        float2(0.0, 1.0),
        float2(1.0, 1.0)
    };
    VertexOut out;
    out.position = float4(positions[vertexID], 0.0, 1.0);
    out.uv = uvs[vertexID];
    return out;
}

constant float TAU = 6.28318530718;

static float3 gradientHash(float3 p) {
    p = float3(
        dot(p, float3(127.1, 311.7, 234.6)),
        dot(p, float3(269.5, 183.3, 198.3)),
        dot(p, float3(169.5, 283.3, 156.9))
    );
    float3 h = fract(sin(p) * 43758.5453123);
    float phi = acos(clamp(2.0 * h.x - 1.0, -1.0, 1.0));
    float theta = TAU * h.y;
    return float3(cos(theta) * sin(phi), sin(theta) * cos(phi), cos(phi));
}

static float quinticSmooth(float t) {
    float t2 = t * t;
    float t3 = t * t2;
    return 6.0 * t3 * t2 - 15.0 * t2 * t2 + 10.0 * t3;
}

static float3 cosineGradient(float t, float3 a, float3 b, float3 c, float3 d) {
    return a + b * cos(TAU * (c * t + d));
}

static float perlin3D(float amplitude, float frequency, float px, float py, float pz) {
    float x = px * frequency;
    float y = py * frequency;

    float fx = floor(x); float fy = floor(y); float fz = floor(pz);
    float cx = ceil(x);  float cy = ceil(y);  float cz = ceil(pz);

    float3 g000 = gradientHash(float3(fx, fy, fz));
    float3 g100 = gradientHash(float3(cx, fy, fz));
    float3 g010 = gradientHash(float3(fx, cy, fz));
    float3 g110 = gradientHash(float3(cx, cy, fz));
    float3 g001 = gradientHash(float3(fx, fy, cz));
    float3 g101 = gradientHash(float3(cx, fy, cz));
    float3 g011 = gradientHash(float3(fx, cy, cz));
    float3 g111 = gradientHash(float3(cx, cy, cz));

    float d000 = dot(g000, float3(x - fx, y - fy, pz - fz));
    float d100 = dot(g100, float3(x - cx, y - fy, pz - fz));
    float d010 = dot(g010, float3(x - fx, y - cy, pz - fz));
    float d110 = dot(g110, float3(x - cx, y - cy, pz - fz));
    float d001 = dot(g001, float3(x - fx, y - fy, pz - cz));
    float d101 = dot(g101, float3(x - cx, y - fy, pz - cz));
    float d011 = dot(g011, float3(x - fx, y - cy, pz - cz));
    float d111 = dot(g111, float3(x - cx, y - cy, pz - cz));

    float sx = quinticSmooth(x - fx);
    float sy = quinticSmooth(y - fy);
    float sz = quinticSmooth(pz - fz);

    float lx00 = mix(d000, d100, sx);
    float lx10 = mix(d010, d110, sx);
    float lx01 = mix(d001, d101, sx);
    float lx11 = mix(d011, d111, sx);

    float ly0 = mix(lx00, lx10, sy);
    float ly1 = mix(lx01, lx11, sy);

    return amplitude * mix(ly0, ly1, sz);
}

static float auroraGlow(float t, float2 shift, float2 fragCoord, constant Uniforms& u) {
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

    float yBand = uv.y * 10.0 - u.uBandHeight * 10.0;
    return 0.3 * max(exp(u.uBandSpread * (1.0 - 1.1 * abs(noiseVal + yBand))), 0.0);
}

fragment float4 softAuroraFragment(VertexOut in [[stage_in]], constant Uniforms& u [[buffer(0)]]) {
    float2 fragCoord = in.position.xy;
    float2 uv = fragCoord / max(u.uResolution, float2(1.0));
    float t = u.uSpeed * 0.4 * u.uTime;

    float2 shift = float2(0.0);
    if (u.uEnableMouse > 0.5) {
        shift = (u.uMouse - 0.5) * u.uMouseInfluence;
    }

    float glow1 = auroraGlow(t, shift, fragCoord, u);
    float glow2 = auroraGlow(t + u.uLayerOffset, shift, fragCoord, u);

    float3 gradient1 = cosineGradient(
        uv.x + u.uTime * u.uSpeed * 0.2 * u.uColorSpeed,
        float3(0.5), float3(0.5), float3(1.0), float3(0.3, 0.20, 0.20)
    );
    float3 gradient2 = cosineGradient(
        uv.x + u.uTime * u.uSpeed * 0.1 * u.uColorSpeed,
        float3(0.5), float3(0.5), float3(2.0, 1.0, 0.0), float3(0.5, 0.20, 0.25)
    );

    float3 col = 0.99 * glow1 * gradient1 * u.uColor1;
    col += 0.99 * glow2 * gradient2 * u.uColor2;
    col *= u.uBrightness * mix(0.18, 1.0, u.uPowerMix);

    // Binaural Pro deep obsidian base + radial vignette
    float3 baseBg = float3(0.025, 0.015, 0.035);
    float dist = length(uv - float2(0.5, 0.45));
    float vignette = smoothstep(0.95, 0.2, dist);
    float3 finalRGB = mix(baseBg * 0.65, baseBg + col, vignette);

    // Subtle filmic tone mapping
    finalRGB = finalRGB / (1.0 + finalRGB * 0.28);
    return float4(clamp(finalRGB, 0.0, 1.0), 0.94);
}
