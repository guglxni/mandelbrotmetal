#include <metal_stdlib>
using namespace metal;

// Parameters structure — must match MandelbrotParams in Swift exactly.
// Each field is naturally aligned: float (4 bytes), uint (4 bytes).
struct MandelbrotParams {
    float viewportX;
    float viewportY;
    float viewportScale;
    uint maxIterations;
    uint width;
    uint height;
    uint colorTableSize;
    uint useSmoothing;
};

// Mandelbrot escape-time kernel.
// One thread = one pixel. Threads that fall outside the image bounds return early.
// Memory writes are naturally coalesced because adjacent threads write adjacent pixels.
kernel void mandelbrotKernel(
    constant MandelbrotParams &params [[buffer(0)]],
    constant float4 *colorTable [[buffer(1)]],
    texture2d<float, access::write> output [[texture(0)]],
    uint2 gid [[thread_position_in_grid]]
)
{
    // Guard against out-of-bounds threads (relevant when width/height
    // are not exact multiples of the threadgroup size).
    if (gid.x >= params.width || gid.y >= params.height) {
        return;
    }

    // Map pixel to complex plane.
    float aspect = float(params.width) / float(params.height);
    float nx = (float(gid.x) / float(params.width)) * 2.0f - 1.0f;
    float ny = (float(gid.y) / float(params.height)) * 2.0f - 1.0f;
    nx *= aspect;

    float cx = params.viewportX + nx * params.viewportScale * 0.5f;
    float cy = params.viewportY + ny * params.viewportScale * 0.5f;

    // Mandelbrot iteration: z = z^2 + c, starting at z = 0.
    float x = 0.0f;
    float y = 0.0f;
    float x2 = 0.0f;
    float y2 = 0.0f;
    uint iteration = 0;

    while (x2 + y2 <= 4.0f && iteration < params.maxIterations) {
        y = 2.0f * x * y + cy;
        x = x2 - y2 + cx;
        x2 = x * x;
        y2 = y * y;
        iteration++;
    }

    float4 color;

    if (iteration >= params.maxIterations) {
        // Point is inside the set.
        color = float4(0.0f, 0.0f, 0.0f, 1.0f);
    } else {
        float mu = float(iteration);

        // Continuous (smooth) iteration count.
        // Standard formula: mu = n + 1 - log(log(|z|)) / log(2)
        if (params.useSmoothing != 0) {
            float logZn = 0.5f * log(x2 + y2);   // log(|z|)
            mu = float(iteration) + 1.0f - log(logZn) / log(2.0f);
        }

        // Map to color table.
        float t = mu / float(params.maxIterations);
        uint idx = min(uint(t * float(params.colorTableSize - 1)), params.colorTableSize - 1);
        color = colorTable[idx];
    }

    output.write(color, gid);
}
