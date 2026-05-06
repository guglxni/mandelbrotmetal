# Mandelbrot Metal

[![License: MIT](https://img.shields.io/badge/License-MIT-yellow.svg)](https://opensource.org/licenses/MIT)
[![Swift](https://img.shields.io/badge/Swift-5.0+-orange.svg)](https://swift.org)
[![Platform](https://img.shields.io/badge/Platform-macOS-lightgrey.svg)](https://www.apple.com/macos)

A high-performance Mandelbrot set visualization tool utilizing Apple's Metal framework to perform parallel computation directly on Apple Silicon GPUs.

## Overview

This project implements a real-time, interactive Mandelbrot set explorer. By taking advantage of the Metal compute shaders, it achieves massive parallelization across thousands of GPU cores. The implementation focuses on high performance, smooth interactions, and aesthetic rendering of the fractal.

## Features

- **GPU-Accelerated Computation:** Uses Metal compute shaders to calculate the Mandelbrot set.
- **Interactive Exploration:** Real-time panning and zooming.
- **Dynamic Color Schemes:** Multiple visual representations including Classic, Fire, Ocean, Grayscale, and Rainbow.
- **Smooth Coloring:** Implements continuous iteration count algorithms to eliminate banding artifacts.
- **Image Export:** Save your discoveries directly to your disk in uncompressed BMP format.
- **Optimized for Apple Silicon:** Fully utilizes the capabilities of modern Mac GPUs, while remaining compatible with Intel Macs.

## Requirements

- **OS:** macOS 11.0+
- **IDE:** Xcode 12.0+
- **Hardware:** Mac with Apple Silicon (highly recommended) or Intel GPU supporting Metal.

## Building and Running

1. **Clone the repository:**
   ```bash
   git clone https://github.com/yourusername/mandelbrotmetal.git
   ```
2. **Open the project in Xcode:**
   ```bash
   cd mandelbrotmetal
   open MandelbrotMetal.xcodeproj
   ```
3. **Select your target device** and hit `Cmd + R` to Build and Run.

## Implementation Details

The core of the application bridges Swift-based UI and window management with low-level Metal operations. 

- **Compute Shaders (`Mandelbrot.metal`):** The Mandelbrot escape-time algorithm is implemented here. It assigns one thread per pixel, efficiently executing in parallel.
- **Renderer (`MandelbrotRenderer.swift`):** Manages the Metal lifecycle, orchestrating buffers and executing the compute commands.
- **UI (`MandelbrotViewController.swift`):** Handles user interactions (pan, zoom, UI controls) and translates them into coordinate updates for the renderer.

## Contributing

Contributions are welcome and appreciated! Please review our [Contributing Guidelines](CONTRIBUTING.md) before getting started.

## License

This project is licensed under the MIT License. See the [LICENSE](LICENSE) file for details.
