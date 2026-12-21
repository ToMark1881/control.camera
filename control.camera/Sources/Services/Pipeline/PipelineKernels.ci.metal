//
//  PipelineKernels.ci.metal
//  control.camera
//
//  Core Image color kernels of the photo pipeline. The math and the
//  constants follow zerocam-pipeline-spec.md and must stay 1:1 with it.
//  Working space: extended linear BT.2020 (D65).
//
//  Built with -fcikernel (Metal compiler) and -cikernel (Metal linker),
//  so the kernels land in default.metallib
//

#include <CoreImage/CoreImage.h>

namespace coreimage {

    // MARK: - Shared helpers

    static inline float3 mul3(float3 r0, float3 r1, float3 r2, float3 v) {
        return float3(dot(r0, v), dot(r1, v), dot(r2, v));
    }

    static inline float3 m709to2020(float3 v) {
        return mul3(float3(0.6274039, 0.329283, 0.04331307),
                    float3(0.06909729, 0.9195404, 0.01136232),
                    float3(0.01639144, 0.08801331, 0.8955953), v);
    }

    static inline float3 m2020to709(float3 v) {
        return mul3(float3(1.6605, -0.5876, -0.0728),
                    float3(-0.1246, 1.1329, -0.0084),
                    float3(-0.0182, -0.1006, 1.1187), v);
    }

    // Not identified in the spec, kept only for 1:1 parity
    static inline float3 mWide(float3 v) {
        return mul3(float3(0.9750429, -0.07685649, 0.1018136),
                    float3(0.000844545, 0.8615375, 0.1376179),
                    float3(0.01987816, 0.04924258, 0.9308792), v);
    }

    // Not identified in the spec, kept only for 1:1 parity
    static inline float3 mLog4(float3 v) {
        return mul3(float3(1.130302, -0.02039285, -0.1099093),
                    float3(-0.02554706, 1.310849, -0.2853023),
                    float3(-0.09259861, -0.164653, 1.257252), v);
    }

    static inline float luma2020(float3 v) {
        return dot(v, float3(0.2627, 0.678, 0.0593));
    }

    static inline float3 srgbToLinear(float3 x) {
        return select(x / 12.92,
                      pow((max(x, 0.0) + 0.055) / 1.055, float3(2.4)),
                      x > 0.04045);
    }

    static inline float3 appleLogEncode(float3 x) {
        const float r0 = -0.05641088;
        const float rt = 0.01;
        const float c = 47.28711;
        const float beta = 0.00964052;
        const float gamma = 0.08550479;
        const float delta = 0.6933695;

        float3 toe = max(x - r0, 0.0);
        float3 code = select(gamma * log2(max(x + beta, 1e-6)) + delta,
                             c * toe * toe,
                             x < rt);

        return clamp(code, 0.0, 1.0);
    }

}

extern "C" { namespace coreimage {

    // MARK: - Stage 1: input decoding

    float4 decodeCodes(sample_t p, float transfer) {
        float4 u = unpremultiply(p);
        float3 x = max(u.rgb, 0.0);

        if (transfer > 3.5) {
            float3 lin = select(x * 0.09574629,
                                exp2(x * 13.64396 - 7.0) - 0.0075,
                                x > 0.02740668);
            return premultiply(float4(mLog4(lin), u.a));
        }

        if (transfer < 0.5) {
            x = select(x / 12.92,
                       pow((x + 0.055) / 1.055, float3(2.4)),
                       x > 0.04045);
        } else if (transfer < 1.5) {
            x = select(x / 4.5,
                       pow((x + 0.099) / 1.099, float3(1.0 / 0.45)),
                       x >= 0.081);
        } else if (transfer < 2.5) {
            x = pow(x, float3(2.4));
        }

        return premultiply(float4(m709to2020(x), u.a));
    }

    float4 displayToWorking(sample_t p) {
        float4 u = unpremultiply(p);
        return premultiply(float4(m709to2020(srgbToLinear(u.rgb)), u.a));
    }

    // MARK: - Stage 2: scene tone

    float4 liveScene(sample_t p, float exposure, float gamma, float shoulder) {
        float4 u = unpremultiply(p);
        float3 x = max(u.rgb, 0.0);
        float3 c = min(x, 0.97);
        float3 c2 = c * c;
        float3 s = pow(max(1.0 - 0.95 * c2 * c2, 0.05), float3(-shoulder));

        return premultiply(float4(pow(x, float3(gamma)) * s * exp2(exposure), u.a));
    }

    float4 zeroLift(sample_t p, float k) {
        float4 u = unpremultiply(p);
        float3 x = max(u.rgb, 0.0);

        return premultiply(float4(k * x / ((k - 1.0) * x + 1.0), u.a));
    }

    float4 recipeTone(sample_t p, float highlights, float shadows, float chrome) {
        float4 u = unpremultiply(p);
        float3 c = u.rgb;

        // Both masks read the luma of the input pixel, not of the changed one
        float y0 = max(luma2020(c), 0.0);
        float ev = 0.65 * highlights * smoothstep(0.18, 0.85, y0)
                 - 0.85 * shadows * (1.0 - smoothstep(0.02, 0.30, y0));
        float3 c1 = c * exp2(ev);

        float mx = max(c1.r, max(c1.g, c1.b));
        float mn = min(c1.r, min(c1.g, c1.b));
        float sat = (mx - mn) / max(mx, 1e-4);
        float mc = smoothstep(0.12, 0.65, sat) * (1.0 - smoothstep(0.6, 1.2, y0));

        return premultiply(float4(c1 * exp2(-0.45 * chrome * mc), u.a));
    }

    // MARK: - Stage 3: log encoding and look

    float4 appleLogCodes(sample_t p, float wide) {
        float4 u = unpremultiply(p);
        float3 x = u.rgb;

        if (wide > 0.5) {
            x = mWide(x);
        }

        return premultiply(float4(appleLogEncode(x), u.a));
    }

    float4 appleLogTIFF(sample_t p) {
        float4 u = unpremultiply(p);
        return premultiply(float4(appleLogEncode(u.rgb), u.a));
    }

    float4 appleLogToLinear(sample_t p) {
        const float r0 = -0.05641088;
        const float rt = 0.01;
        const float c = 47.28711;
        const float beta = 0.00964052;
        const float gamma = 0.08550479;
        const float delta = 0.6933695;
        const float pt = c * (rt - r0) * (rt - r0);

        float4 u = unpremultiply(p);
        float3 code = clamp(u.rgb, 0.0, 1.0);
        float3 x = select(sqrt(code / c) + r0,
                          exp2((code - delta) / gamma) - beta,
                          code >= pt);

        return premultiply(float4(x, u.a));
    }

    float4 zeroLogV1(sample_t p) {
        float4 u = unpremultiply(p);
        float3 x = u.rgb;
        float3 y = clamp((sign(x) * log2(1.0 + 100.0 * abs(x)) + 2.0) / 14.0, 0.0, 1.0);

        return premultiply(float4(y, u.a));
    }

    // Works on premultiplied pixels, alpha included
    float4 blend(sample_t a, sample_t b, float amount) {
        return mix(a, b, amount);
    }

    // MARK: - Stage 4: bloom, halation and grain

    float4 highlights(sample_t p, float threshold) {
        float4 u = unpremultiply(p);
        float m = smoothstep(threshold, threshold + 0.2, luma2020(u.rgb));

        return float4(m * u.rgb, 1.0);
    }

    float4 ring(sample_t blurred, sample_t original) {
        return float4(max(blurred.rgb - original.rgb, 0.0), 1.0);
    }

    float4 finish(sample_t p, sample_t glow, sample_t halo,
                  float glowAmount, float haloAmount,
                  float grainAmount, float grainSize, destination d) {
        float4 u = unpremultiply(p);
        float3 c = u.rgb
                 + glowAmount * glow.rgb
                 + haloAmount * halo.rgb * float3(1.0, 0.16, 0.025);

        float2 q = floor(d.coord() / grainSize);
        float n = fract(sin(dot(q, float2(12.9898, 78.233))) * 43758.55) - 0.5;
        float y = clamp(max(luma2020(c), 0.0), 0.0, 1.0);
        c += 0.15 * grainAmount * n * sqrt(y + 0.02);

        return premultiply(float4(c, u.a));
    }

    // MARK: - Stage 5: output encoding

    float4 srgbCodes(sample_t p) {
        float4 u = unpremultiply(p);
        float3 l = max(m2020to709(u.rgb), 0.0);
        float3 v = select(12.92 * l,
                          1.055 * pow(l, float3(1.0 / 2.4)) - 0.055,
                          l > 0.0031308);

        return premultiply(float4(v, u.a));
    }

    float4 linearSRGBCodes(sample_t p) {
        float4 u = unpremultiply(p);
        return premultiply(float4(m2020to709(u.rgb), u.a));
    }

}}
