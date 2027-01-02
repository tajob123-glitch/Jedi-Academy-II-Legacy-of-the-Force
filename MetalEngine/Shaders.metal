#include <metal_stdlib>
using namespace metal;

struct VertexIn {
    float3 position [[attribute(0)]];
    float4 color [[attribute(1)]];
};

struct Uniforms {
    float4x4 viewProjection;
};

struct VertexOut {
    float4 position [[position]];
    float4 color;
};

vertex VertexOut vertex_main(const device VertexIn *vertices [[buffer(0)]],
                             constant Uniforms &uniforms [[buffer(1)]],
                             uint id [[vertex_id]]) {
    VertexOut out;
    out.position = uniforms.viewProjection * float4(vertices[id].position, 1.0);
    out.color = vertices[id].color;
    return out;
}


struct SkinnedVertexIn {
    float3 position [[attribute(0)]];
    float4 color [[attribute(1)]];
    ushort4 joints [[attribute(2)]];
    float4 weights [[attribute(3)]];
};

struct SkinningUniforms {
    float4x4 viewProjection;
    float4x4 jointMatrices[96];
    uint jointCount;
};

vertex VertexOut skinned_vertex_main(const device SkinnedVertexIn *vertices [[buffer(0)]],
                                     constant SkinningUniforms &uniforms [[buffer(1)]],
                                     uint id [[vertex_id]]) {
    SkinnedVertexIn skinnedInput = vertices[id];
    float4 localPosition = float4(skinnedInput.position, 1.0);
    float4 skinnedPosition = float4(0.0);
    float totalWeight = 0.0;

    for (uint influence = 0; influence < 4; ++influence) {
        float weight = max(0.0, skinnedInput.weights[influence]);
        uint joint = uint(skinnedInput.joints[influence]);
        if (weight > 0.0001 && joint < min(uniforms.jointCount, 96u)) {
            skinnedPosition += (uniforms.jointMatrices[joint] * localPosition) * weight;
            totalWeight += weight;
        }
    }

    if (totalWeight <= 0.0001) {
        skinnedPosition = localPosition;
    } else {
        skinnedPosition /= totalWeight;
    }

    VertexOut out;
    out.position = uniforms.viewProjection * skinnedPosition;
    out.color = skinnedInput.color;
    return out;
}


struct ModelVertexIn {
    float3 position [[attribute(0)]];
};

struct ModelUniforms {
    float4x4 viewProjection;
    float4x4 modelMatrix;
    float4 color;
};

vertex VertexOut model_vertex_main(const device ModelVertexIn *vertices [[buffer(0)]],
                                  constant ModelUniforms &uniforms [[buffer(1)]],
                                  uint id [[vertex_id]]) {
    VertexOut out;
    float4 worldPosition = uniforms.modelMatrix * float4(vertices[id].position, 1.0);
    out.position = uniforms.viewProjection * worldPosition;
    out.color = uniforms.color;
    return out;
}

fragment float4 fragment_main(VertexOut in [[stage_in]]) {
    return float4(in.color.rgb, in.color.a);
}
