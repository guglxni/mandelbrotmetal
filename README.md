<div align="center">

# 🔥 Mandelbrot Metal

**High-Performance Fractal Exploration on Apple Silicon GPUs**

[![License: MIT](https://img.shields.io/badge/License-MIT-blue.svg)](https://opensource.org/licenses/MIT)
[![Swift](https://img.shields.io/badge/Swift-5.0%2B-orange.svg?logo=swift)](https://swift.org)
[![Platform](https://img.shields.io/badge/Platform-macOS%2011.0%2B-black?logo=apple)](https://www.apple.com/macos)
[![Metal](https://img.shields.io/badge/GPU-Metal%203-red?logo=apple)](https://developer.apple.com/metal/)
[![Xcode](https://img.shields.io/badge/Xcode-12.0%2B-blue?logo=xcode)](https://developer.apple.com/xcode/)

<img src="assets/mandelbrot-render.png" alt="Mandelbrot Set Render — Fire Palette" width="90%">

*A 3024×1898 pixel-perfect Mandelbrot render exported in raw 32-bit BMP format via the app's built-in exporter.*

</div>

---

## 📸 In Action

<div align="center">
<img src="assets/app-screenshot.png" alt="Mandelbrot Metal App Screenshot" width="95%">
</div>

The application runs a native macOS UI built in **AppKit** with a **MetalKit** rendering surface. The control panel (lower-left) exposes:

- **Iteration Slider** — Dynamically adjust the escape-time threshold
- **Color Scheme Picker** — Classic, Fire, Ocean, Grayscale, Rainbow
- **Smoothing Toggle** — Enable continuous iteration coloring to eliminate banding
- **Save Image** — Export the current viewport as an uncompressed 32-bit BMP
- **Performance Overlay** — Real-time GPU frame time, resolution, and threadgroup telemetry

> 📊 *In the screenshot above: 3024×1898 resolution, 189×119 threadgroups dispatched, GPU frame time ≈ 2.48 ms*

---

## 🚀 Features

| Feature | Description |
|---------|-------------|
| **GPU Compute** | Mandelbrot escape-time algorithm executed entirely on the GPU via Metal compute shaders |
| **Real-Time Interaction** | Pan and zoom at 60 FPS with immediate visual feedback |
| **Smooth Coloring** | Implements the continuous iteration formula `μ = n + 1 − log(log|z|) / log(2)` to remove color banding |
| **5 Color Palettes** | Classic, Fire, Ocean, Grayscale, Rainbow — color tables generated on the CPU and uploaded as Metal buffers |
| **BMP Export** | Saves raw 32-bit BGRA bottom-up DIB files conforming to the Windows BMP standard (report requirement) |
| **Performance Telemetry** | Live GPU timing overlay showing frame latency and dispatch grid dimensions |
| **Universal Binary** | Builds natively for both **Apple Silicon (arm64)** and **Intel (x86_64)** |

---

## 🏗️ Architecture

The codebase is organized around a clean separation between **GPU compute**, **rendering orchestration**, and **UI interaction**. A graphify structural analysis revealed **7 communities** clustering into the following domains:

```
┌─────────────────────────────────────────────────────────────┐
│                        App Entry Point                        │
│                      (main.swift → NSApp)                     │
└──────────────────────────┬──────────────────────────────────┘
                           │
┌──────────────────────────▼──────────────────────────────────┐
│                  MandelbrotViewController                     │
│              (Cross-Community Bridge — 19 edges)              │
│  ┌──────────────┬──────────────┬──────────────┬────────────┐ │
│  │ Interaction  │   Metal View │   Renderer   │  Image     │ │
│  │ & Gestures   │   Setup      │   Pipeline   │  Export    │ │
│  └──────────────┴──────────────┴──────────────┴────────────┘ │
└─────────────────────────────────────────────────────────────┘
                           │
        ┌──────────────────┼──────────────────┐
        ▼                  ▼                  ▼
┌───────────────┐  ┌───────────────┐  ┌───────────────────────┐
│ Color Palette │  │  Renderer     │  │    Mandelbrot.metal   │
│   System      │  │ (MTKViewDelegate)  │  (Compute Kernel)     │
│  (1024-entry  │  │               │  │ 1 thread = 1 pixel    │
│   lookup tbl) │  │ • Parameters  │  │ 16×16 threadgroups    │
└───────────────┘  │ • Color buf   │  │ Escape-time + smooth  │
                   │ • Blit encode │  │                       │
                   └───────────────┘  └───────────────────────┘
```

### Key Files

| File | Role |
|------|------|
| `Shaders/Mandelbrot.metal` | Compute kernel — one thread per pixel, escape-time with optional continuous coloring |
| `Renderer/MandelbrotRenderer.swift` | `MTKViewDelegate` — manages pipeline state, parameter/color buffers, dispatch, and blit-to-drawable |
| `UI/MandelbrotViewController.swift` | Hosts `MTKView`, control panel, gesture recognizers, and BMP export logic |
| `Renderer/ColorScheme.swift` | Generates 1024-entry `float4` color tables on the CPU for GPU lookup |

---

## 🎓 Academic Context

This project was originally developed as part of the **PADP (Parallel & Distributed Programming)** coursework at **RV College of Engineering**. The implementation aligns with the following report requirements:

- ✅ **Escape-time algorithm** with bounded iteration
- ✅ **Grid-Block-Thread hierarchy** mapped to Metal threadgroups (16×16 threads per group)
- ✅ **Memory coalescing** — adjacent threads write adjacent pixels in row-major order
- ✅ **BMP file output** — uncompressed 32-bit DIB with correct `BITMAPFILEHEADER` + `BITMAPINFOHEADER`
- ✅ **Smooth color interpolation** using the standard continuous potential method

The Metal compute pipeline mirrors the CUDA grid-block-thread paradigm discussed in the course material, substituting Metal's `threadgroups` and `threadsPerThreadgroup` abstractions for CUDA's grid/block dimensions.

---

## ⚙️ Requirements

- **macOS** 11.0+ (Big Sur)
- **Xcode** 12.0+ or newer
- **GPU** supporting Metal — Apple Silicon recommended; Intel Iris/AMD works
- **Swift** 5.0+

---

## 🔧 Build & Run

### Option A: Xcode (Recommended)

```bash
git clone https://github.com/guglxni/mandelbrotmetal.git
cd mandelbrotmetal
open MandelbrotMetal/MandelbrotMetal.xcodeproj
```

Select **My Mac** as the target and press `Cmd + R`.

### Option B: Command Line (`xcodebuild`)

```bash
cd MandelbrotMetal
xcodebuild -project MandelbrotMetal.xcodeproj \
  -target MandelbrotMetal \
  -sdk macosx \
  -configuration Release \
  build
```

The universal binary will be emitted to:
```
build/Release/MandelbrotMetal.app
```

You can launch it directly:
```bash
open build/Release/MandelbrotMetal.app
```

---

## 🖱️ Controls

| Action | Behavior |
|--------|----------|
| **Click & Drag** | Pan the viewport |
| **Scroll Wheel** | Zoom in/out centered on cursor |
| **Double Click** | Reset to default view (center −0.5+0.0i, scale 2.5) |
| **Slider** | Change max iterations (10–1000) |
| **Color Scheme** | Switch palettes instantly |
| **Smoothing Toggle** | Enable/disable continuous iteration coloring |
| **Save Image** | Export current viewport as `.bmp` |

---

## 📐 Technical Deep Dive

### Threadgroup Layout

The kernel dispatches work in **16×16 threadgroups**, which aligns with the SIMD-group width of Apple GPUs (32-wide) and ensures coherent memory access patterns:

```metal
// In Mandelbrot.metal
let threadGroupSize = MTLSize(width: 16, height: 16, depth: 1)
let tgX = (width  + 15) / 16
let tgY = (height + 15) / 16
```

For a 3024×1898 viewport, this produces **189×119 = 22,491 threadgroups**, totaling **5.76 million threads** — one per pixel.

### Smooth Coloring Formula

When smoothing is enabled, the shader computes the continuous escape count:

```
μ = n + 1 − log(log(|zₙ|)) / log(2)
```

where `|zₙ|² = x² + y²` at the first iteration that exceeds the boundary `|z|² > 4`. This fractional iteration count is then normalized and used to index into the 1024-entry color lookup table, eliminating the discrete banding artifacts visible in naive integer-iteration renders.

### BMP Export Pipeline

The export path is a zero-copy pipeline (GPU → CPU → Disk):

1. **Blit** the drawable texture to a CPU-shared `MTLTexture` (`storageMode: .shared`)
2. **Read** raw BGRA bytes via `getBytes(_:bytesPerRow:from:mipmapLevel:)`
3. **Swap** R ↔ B channels in-place (Metal stores BGRA; BMP requires BGRA natively, but the blit gives us RGBA-like ordering depending on pixel format — we handle the shuffle in Swift)
4. **Write** a little-endian `BITMAPFILEHEADER` + `BITMAPINFOHEADER`
5. **Emit** pixel rows in bottom-up order (standard positive-height DIB)

---

## 🧪 Performance

Typical frame times on Apple Silicon (M-series) GPUs at native Retina resolution:

| Resolution | Threadgroups | GPU Time | Throughput |
|------------|-------------|----------|------------|
| 1512×982 | 95×62 | ~0.8 ms | ~1.9 Gpixels/s |
| 3024×1898 | 189×119 | ~2.5 ms | ~2.3 Gpixels/s |

*Note: Times include compute kernel dispatch, blit to drawable, and presentation overhead.*

---

## 🤝 Contributing

We welcome contributions! Whether it's a bug fix, new color scheme, or performance optimization, please check our [Contributing Guidelines](CONTRIBUTING.md) before opening a pull request.

Quick start:
```bash
git checkout -b feature/your-feature-name
# ... make changes ...
git commit -m "feat: add <description>"
git push origin feature/your-feature-name
# Open a PR
```

This project follows the [Conventional Commits](https://www.conventionalcommits.org/) specification.

---

## 📄 License

This project is licensed under the **MIT License**. See [LICENSE](LICENSE) for full details.

---

<div align="center">

Built with ❤️ and ☕️ using **Swift**, **Metal**, and **AppKit**.

*RV College of Engineering — PADP Coursework*

</div>
