# Contributing to Mandelbrot Metal

Thank you for your interest in contributing! This document outlines the process and guidelines for making this project better.

## 🐛 Reporting Issues

Before opening a new issue, please search [existing issues](../../issues) to avoid duplicates. When reporting bugs, include:

- **macOS version** and **hardware** (e.g., MacBook Pro M3 Pro, macOS 14.4)
- **Xcode version**
- Steps to reproduce
- Expected vs. actual behavior
- Screenshots or crash logs if applicable

## 🛠️ Development Workflow

1. **Fork** the repository and clone your fork
2. **Create a branch** from `master` with a descriptive name:
   ```bash
   git checkout -b feature/smooth-coloring-improvement
   git checkout -b fix/bmp-export-alignment
   ```
3. **Make your changes** with clear, focused commits
4. **Test** your changes locally with `xcodebuild` (see README)
5. **Open a Pull Request** with a detailed description

## 📋 Commit Message Convention

We follow [Conventional Commits](https://www.conventionalcommits.org/):

```
<type>(<scope>): <short summary>

<body — optional but encouraged>
```

Types: `feat`, `fix`, `docs`, `style`, `refactor`, `perf`, `test`, `chore`, `ci`

Scopes: `shader`, `renderer`, `ui`, `export`, `build`, `docs`

Examples:
```
feat(shader): add ocean-wave animated palette
fix(export): correct BITMAPFILEHEADER bfSize calculation
perf(renderer): coalesce buffer updates into single write
```

## 🎨 Code Style

- **Swift**: Follow [Swift API Design Guidelines](https://swift.org/documentation/api-design-guidelines/)
- **Metal**: Keep shader code well-commented; match struct field ordering exactly between `.metal` and `.swift`
- **Access Control**: Prefer `private` / `internal` where appropriate; `device` and `commandQueue` remain `internal` for testability
- **Performance**: Avoid heavy allocations in the render loop; pre-allocate buffers where possible

## 🧪 Testing

While the project does not currently have a formal test target, verify your changes by:

1. Building successfully with `xcodebuild`
2. Confirming the app launches and renders correctly
3. Testing interaction (pan, zoom, save) across different window sizes
4. Checking that exported BMP files open correctly in an image viewer

## 📝 Documentation

If your change affects user-facing behavior, update the README accordingly.

## 📜 License

By contributing, you agree that your contributions will be licensed under the project's [MIT License](LICENSE).
