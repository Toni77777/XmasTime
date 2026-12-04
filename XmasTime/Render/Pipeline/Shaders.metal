#include <metal_stdlib>
using namespace metal;

// Same 24-byte layout as FlakeInstance in FlakeInstance.swift.
struct FlakeInstance {
    float2 center;    // points, origin top-left
    float radius;     // points
    float alpha;      // 0...1
    float rotation;   // radians
    float crystal;    // 1 draws a six-ray crystal, 0 a dot
};

// Same 32-byte layout as FrameUniforms in SnowRenderer.swift.
struct FrameUniforms {
    float2 viewportPoints;
    float shadowStrength;
    float opacity;    // scales the shapes' premultiplied colours; the flakes and the drift ignore it
    float4 flake;     // rgb the flakes' body colour, w 0 for branched crystals and 1 for plates; at offset 16
};

// Same 32-byte layout as DriftVertex in DriftMesh.swift.
struct DriftVertex {
    float2 position;  // points, origin top-left
    float4 color;     // premultiplied RGBA, at offset 16
};

// Same 64-byte layout as ShapeVertex in ShapeVertex.swift.
struct ShapeVertex {
    float2 position;  // points, origin top-left
    float coverage;   // 1 on the shape, 0 on the outer rim of its soft edge
    float kind;       // 0 solid, 1 linear, 2 radial
    float4 colorA;    // premultiplied, at offset 16
    float4 colorB;    // premultiplied, at offset 32
    float4 geometry;  // linear: from, to; radial: center, radius; at offset 48
};

// Same 24-byte layout as TextVertex in SnowRenderer.swift.
struct TextVertex {
    float2 position;  // points, origin top-left
    float2 texCoord;  // 0,0 at the texture's top-left, 1,1 at its bottom-right
    float opacity;    // 0...1
};

struct TextVertexOut {
    float4 position [[position]];
    float2 texCoord;
    float opacity [[flat]];
};

struct ShapeVertexOut {
    float4 position [[position]];
    float2 point;     // points, origin top-left
    float coverage;
    float kind [[flat]];
    float4 colorA [[flat]];
    float4 colorB [[flat]];
    float4 geometry [[flat]];
};

struct DriftVertexOut {
    float4 position [[position]];
    float4 color;
};

struct FlakeVertexOut {
    float4 position [[position]];
    float2 offset;   // points from the flake centre
    float radius [[flat]];
    float alpha [[flat]];
    float rotation [[flat]];
    float crystal [[flat]];
};

constant float shadowWidth = 0.9;     // points
constant float edgeSoftness = 0.75;   // points on each side of an edge
constant float3 shadowColor = float3(70.0, 105.0, 160.0) / 255.0;

/// Clip-space position of a point in the viewport, origin top-left.
static float4 clipPosition(float2 point, float2 viewportPoints) {
    return float4(point.x / viewportPoints.x * 2.0 - 1.0,
                  1.0 - point.y / viewportPoints.y * 2.0,
                  0.0, 1.0);
}

vertex DriftVertexOut driftVertex(uint vertexID [[vertex_id]],
                                  const device DriftVertex *vertices [[buffer(0)]],
                                  constant FrameUniforms &uniforms [[buffer(1)]]) {
    DriftVertex v = vertices[vertexID];
    DriftVertexOut out;
    out.position = clipPosition(v.position, uniforms.viewportPoints);
    out.color = v.color;
    return out;
}

fragment float4 driftFragment(DriftVertexOut in [[stage_in]]) {
    return in.color;
}

vertex ShapeVertexOut shapeVertex(uint vertexID [[vertex_id]],
                                  const device ShapeVertex *vertices [[buffer(0)]],
                                  constant FrameUniforms &uniforms [[buffer(1)]]) {
    ShapeVertex v = vertices[vertexID];
    ShapeVertexOut out;
    out.position = clipPosition(v.position, uniforms.viewportPoints);
    out.point = v.position;
    out.coverage = v.coverage;
    out.kind = v.kind;
    out.colorA = v.colorA * uniforms.opacity;
    out.colorB = v.colorB * uniforms.opacity;
    out.geometry = v.geometry;
    return out;
}

fragment float4 shapeFragment(ShapeVertexOut in [[stage_in]]) {
    float t = 0.0;
    if (in.kind > 1.5) {
        t = clamp(distance(in.point, in.geometry.xy) / in.geometry.z, 0.0, 1.0);
    } else if (in.kind > 0.5) {
        float2 from = in.geometry.xy, to = in.geometry.zw;
        t = clamp(dot(in.point - from, to - from) / dot(to - from, to - from), 0.0, 1.0);
    }
    return mix(in.colorA, in.colorB, t) * in.coverage;
}

vertex TextVertexOut textVertex(uint vertexID [[vertex_id]],
                                constant TextVertex *vertices [[buffer(0)]],
                                constant FrameUniforms &uniforms [[buffer(1)]]) {
    TextVertex v = vertices[vertexID];
    TextVertexOut out;
    out.position = clipPosition(v.position, uniforms.viewportPoints);
    out.texCoord = v.texCoord;
    out.opacity = v.opacity;
    return out;
}

// The label's texture holds premultiplied colour, so fading it scales all four channels.
fragment float4 textFragment(TextVertexOut in [[stage_in]],
                             texture2d<float> label [[texture(0)]],
                             sampler labelSampler [[sampler(0)]]) {
    return label.sample(labelSampler, in.texCoord) * in.opacity;
}

vertex FlakeVertexOut flakeVertex(uint vertexID [[vertex_id]],
                                  uint instanceID [[instance_id]],
                                  const device FlakeInstance *instances [[buffer(0)]],
                                  constant FrameUniforms &uniforms [[buffer(1)]]) {
    FlakeInstance flake = instances[instanceID];
    // Triangle strip corners: (-1,-1), (1,-1), (-1,1), (1,1).
    float2 corner = float2((vertexID & 1) ? 1.0 : -1.0, (vertexID & 2) ? 1.0 : -1.0);
    float halfSize = (flake.crystal > 0.5 ? 1.65 * flake.radius : flake.radius) + 1.9;
    float2 offset = corner * halfSize;
    float2 point = flake.center + offset;

    FlakeVertexOut out;
    out.position = clipPosition(point, uniforms.viewportPoints);
    out.offset = offset;
    out.radius = flake.radius;
    out.alpha = flake.alpha;
    out.rotation = flake.rotation;
    out.crystal = flake.crystal;
    return out;
}

/// Distance from `p` to the segment from `a` to `b`.
static float segmentDistance(float2 p, float2 a, float2 b) {
    float2 ab = b - a;
    float t = clamp(dot(p - a, ab) / dot(ab, ab), 0.0, 1.0);
    return length(p - (a + ab * t));
}

/// Distance from `offset` to the centre line of a six-ray crystal of `radius` turned by `rotation`.
static float crystalDistance(float2 offset, float radius, float rotation) {
    // Into the flake's own frame.
    float c = cos(rotation), s = sin(rotation);
    float2 q = float2(c * offset.x + s * offset.y, -s * offset.x + c * offset.y);
    // Fold into the 60-degree sector centred on the ray along +x, mirrored onto y >= 0.
    float sector = M_PI_F / 3.0;
    float angle = atan2(q.y, q.x);
    angle -= round(angle / sector) * sector;
    float2 p = length(q) * float2(cos(angle), abs(sin(angle)));

    float rayDistance = segmentDistance(p, float2(0.0), float2(1.5 * radius, 0.0));
    float2 branchStart = float2(0.9 * radius, 0.0);
    float2 branchEnd = branchStart + 0.5 * radius * float2(cos(0.9), sin(0.9));
    return min(rayDistance, segmentDistance(p, branchStart, branchEnd));
}

/// Signed distance from `offset` to a stellar plate of `radius` turned by `rotation`: a hexagon with its corners on the
/// rays at 0.8 r, and six arms tapering from 0.14 r to 0.05 r wide out to 1.6 r. Negative inside.
static float plateDistance(float2 offset, float radius, float rotation) {
    float c = cos(rotation), s = sin(rotation);
    float2 q = float2(c * offset.x + s * offset.y, -s * offset.x + c * offset.y);
    float sector = M_PI_F / 3.0;
    float angle = atan2(q.y, q.x);
    angle -= round(angle / sector) * sector;
    float2 p = length(q) * float2(cos(angle), abs(sin(angle)));
    float hexagon = dot(p, float2(0.8660254, 0.5)) - 0.8 * radius * 0.8660254;
    float t = clamp(p.x / (1.6 * radius), 0.0, 1.0);
    float arm = segmentDistance(p, float2(0.0), float2(1.6 * radius, 0.0)) - mix(0.14, 0.05, t) * radius;
    return min(hexagon, arm);
}

/// Antialiased coverage of a shape whose edge lies at `edge` along the distance field.
static float coverage(float distance, float edge) {
    return 1.0 - smoothstep(edge - edgeSoftness, edge + edgeSoftness, distance);
}

fragment float4 flakeFragment(FlakeVertexOut in [[stage_in]],
                              constant FrameUniforms &uniforms [[buffer(0)]]) {
    float distance, edge;
    if (in.crystal > 0.5 && uniforms.flake.w > 0.5) {
        distance = plateDistance(in.offset, in.radius, in.rotation);
        edge = 0.0;
    } else if (in.crystal > 0.5) {
        distance = crystalDistance(in.offset, in.radius, in.rotation);
        edge = 0.15 * in.radius;
    } else {
        distance = length(in.offset);
        edge = in.radius;
    }
    float cw = coverage(distance, edge) * in.alpha;
    float cs = coverage(distance, edge + shadowWidth) * in.alpha * uniforms.shadowStrength;
    // The premultiplied body colour over a premultiplied cool shadow.
    float3 rgb = uniforms.flake.rgb * cw + shadowColor * cs * (1.0 - cw);
    return float4(rgb, cw + cs * (1.0 - cw));
}
