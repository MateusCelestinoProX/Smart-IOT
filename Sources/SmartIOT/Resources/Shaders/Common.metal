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
    int uShaderMode;
};

struct VertexOut {
    float4 position [[position]];
    float2 uv;
};

vertex VertexOut binauralVertex(uint vertexID [[vertex_id]]) {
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
constant float PI = 3.14159265359;

static inline float2x2 rot2d(float a) {
    float s = sin(a), c = cos(a);
    return float2x2(c, -s, s, c);
}

static inline float hash12(float2 p) {
    float3 p3 = fract(float3(p.xyx) * 0.1031);
    p3 += dot(p3, p3.yzx + 33.33);
    return fract((p3.x + p3.y) * p3.z);
}

static inline float2 hash22(float2 p) {
    float3 p3 = fract(float3(p.xyx) * float3(0.1031, 0.1030, 0.0973));
    p3 += dot(p3, p3.yzx + 33.33);
    return fract((p3.xx + p3.yz) * p3.zy);
}

static inline float3 gradientHash(float3 p) {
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

static inline float quinticSmooth(float t) {
    float t2 = t * t;
    float t3 = t * t2;
    return 6.0 * t3 * t2 - 15.0 * t2 * t2 + 10.0 * t3;
}

static inline float noise2D(float2 p) {
    float2 i = floor(p);
    float2 f = fract(p);
    float2 u = f * f * (3.0 - 2.0 * f);
    float a = hash12(i);
    float b = hash12(i + float2(1.0, 0.0));
    float c = hash12(i + float2(0.0, 1.0));
    float d = hash12(i + float2(1.0, 1.0));
    return mix(mix(a, b, u.x), mix(c, d, u.x), u.y);
}

static inline float fbm2D(float2 p, int octaves) {
    float v = 0.0;
    float a = 0.5;
    for (int i = 0; i < octaves; i++) {
        v += a * noise2D(p);
        p = rot2d(0.5) * p * 2.02 + float2(17.1, 31.7);
        a *= 0.5;
    }
    return v;
}

static inline float perlin3D(float amplitude, float frequency, float px, float py, float pz) {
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

    return amplitude * mix(mix(lx00, lx10, sy), mix(lx01, lx11, sy), sz);
}

static inline float3 cosineGradient(float t, float3 a, float3 b, float3 c, float3 d) {
    return a + b * cos(TAU * (c * t + d));
}

static inline float2 getCenteredUV(float2 fragCoord, constant Uniforms& u) {
    float2 uv = (fragCoord - 0.5 * u.uResolution) / max(u.uResolution.y, 1.0);
    uv.y = -uv.y;
    if (u.uEnableMouse > 0.5) {
        uv += (u.uMouse - 0.5) * u.uMouseInfluence * 0.6;
    }
    return uv;
}

static inline float2 getNormUV(float2 fragCoord, constant Uniforms& u) {
    float2 uv = fragCoord / max(u.uResolution, float2(1.0));
    uv.y = 1.0 - uv.y;
    return uv;
}

static inline float4 finalizeShaderColor(float3 col, constant Uniforms& u) {
    col *= u.uBrightness * mix(0.24, 1.0, u.uPowerMix);
    float3 baseBg = float3(0.025, 0.018, 0.04);
    float3 finalRGB = baseBg + col;
    finalRGB = finalRGB / (1.0 + finalRGB * 0.25);
    return float4(clamp(finalRGB, 0.0, 1.0), 1.0);
}
