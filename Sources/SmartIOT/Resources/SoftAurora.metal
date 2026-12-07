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
    int uShaderMode; // 0: SoftAurora, 1: PlasmaWave, 2: DarkVeil, 3: SideRays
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

    float yBand = uv.y * 6.0 - u.uBandHeight * 6.0;
    return 0.48 * max(exp(u.uBandSpread * (1.0 - 0.85 * abs(noiseVal + yBand))), 0.0);
}

static float3 renderSoftAurora(float2 uv, float2 fragCoord, float2 shift, constant Uniforms& u) {
    float t = u.uSpeed * 0.45 * u.uTime;
    float glow1 = auroraGlow(t, shift, fragCoord, u);
    float glow2 = auroraGlow(t + u.uLayerOffset, shift * 1.3, fragCoord, u);

    float3 gradient1 = cosineGradient(
        uv.x + u.uTime * u.uSpeed * 0.22 * u.uColorSpeed,
        float3(0.5), float3(0.5), float3(1.0), float3(0.3, 0.20, 0.20)
    );
    float3 gradient2 = cosineGradient(
        uv.y + u.uTime * u.uSpeed * 0.14 * u.uColorSpeed,
        float3(0.5), float3(0.5), float3(2.0, 1.0, 0.0), float3(0.5, 0.20, 0.25)
    );

    float3 col = 1.25 * glow1 * gradient1 * u.uColor1;
    col += 1.20 * glow2 * gradient2 * u.uColor2;
    return col;
}

static float3 renderPlasmaWave(float2 uv, float2 shift, constant Uniforms& u) {
    float2 p = (uv - 0.5 + shift * 0.5) * 3.2;
    float t = u.uTime * u.uSpeed * 0.65;
    float v = 0.0;
    v += sin(p.x * 1.4 + t);
    v += sin((p.y * 1.6 + t) * 0.8);
    v += sin((p.x + p.y + t) * 0.9);
    float cx = p.x + 0.5 * sin(t * 0.5);
    float cy = p.y + 0.5 * cos(t * 0.35);
    v += sin(sqrt(cx * cx + cy * cy + 1.0) * 1.8 - t);
    float wave = 0.5 + 0.5 * sin(v * 1.4);
    float ridge = pow(wave, 1.5);
    return mix(u.uColor2 * 0.45, u.uColor1 * 1.35, ridge) * (0.55 + 0.65 * wave);
}

static float3 renderDarkVeil(float2 uv, float2 shift, constant Uniforms& u) {
    float2 p = uv + shift * 0.4;
    float t = u.uTime * u.uSpeed * 0.38;
    float n1 = perlin3D(1.0, 2.2, p.x, p.y, t);
    float n2 = perlin3D(0.6, 4.1, p.x + n1 * 0.35, p.y - n1 * 0.25, t * 1.2);
    float fold1 = smoothstep(0.0, 0.75, 0.5 + 0.5 * sin((p.y * 4.0 + n1 * 3.5 + t)));
    float fold2 = smoothstep(0.1, 0.9, 0.5 + 0.5 * cos((p.x * 3.2 + n2 * 3.0 - t * 0.8)));
    return u.uColor1 * fold1 * 1.1 + u.uColor2 * fold2 * 0.95;
}

static float3 renderSideRays(float2 uv, float2 shift, constant Uniforms& u) {
    float2 p = uv + shift * 0.3;
    float t = u.uTime * u.uSpeed * 0.5;
    float angle1 = atan2(p.y - 0.1, p.x + 0.15);
    float angle2 = atan2(1.1 - p.y, 1.15 - p.x);
    float ray1 = pow(max(0.0, 0.55 + 0.45 * sin(angle1 * 11.0 + t * 1.3 + sin(p.x * 3.0))), 2.2);
    float ray2 = pow(max(0.0, 0.55 + 0.45 * cos(angle2 * 9.0 - t * 1.1 + cos(p.y * 3.0))), 2.2);
    float falloff1 = exp(-length(p - float2(0.0, 0.15)) * 1.15);
    float falloff2 = exp(-length(p - float2(1.0, 0.85)) * 1.15);
    return u.uColor1 * ray1 * falloff1 * 2.1 + u.uColor2 * ray2 * falloff2 * 2.1;
}

fragment float4 softAuroraFragment(VertexOut in [[stage_in]], constant Uniforms& u [[buffer(0)]]) {
    float2 fragCoord = in.position.xy;
    float2 uv = fragCoord / max(u.uResolution, float2(1.0));

    float2 shift = float2(0.0);
    if (u.uEnableMouse > 0.5) {
        shift = (u.uMouse - 0.5) * u.uMouseInfluence;
    }

    float3 col;
    if (u.uShaderMode == 1) {
        col = renderPlasmaWave(uv, shift, u);
    } else if (u.uShaderMode == 2) {
        col = renderDarkVeil(uv, shift, u);
    } else if (u.uShaderMode == 3) {
        col = renderSideRays(uv, shift, u);
    } else {
        col = renderSoftAurora(uv, fragCoord, shift, u);
    }

    col *= u.uBrightness * mix(0.22, 1.0, u.uPowerMix);

    float3 baseBg = float3(0.03, 0.02, 0.045);
    float3 finalRGB = baseBg + col;
    finalRGB = finalRGB / (1.0 + finalRGB * 0.24);
    return float4(clamp(finalRGB, 0.0, 1.0), 1.0);
}
