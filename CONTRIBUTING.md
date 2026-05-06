# Contributing to Mandelbrot Metal

First off, thank you for considering contributing to Mandelbrot Metal! It's people like you that make Mandelbrot Metal such a great tool for visualizing fractals on Apple Silicon.

## Where do I go from here?

If you've noticed a bug or have a feature request, make sure to check our [Issues](../../issues) page to see if someone else has already created a ticket. If not, go ahead and [make one](../../issues/new)!

## Fork & create a branch

If this is something you think you can fix, then [fork Mandelbrot Metal](https://docs.github.com/en/get-started/quickstart/fork-a-repo) and create a branch with a descriptive name.

A good branch name would be (where issue #325 is the ticket you're working on):

```sh
git checkout -b 325-add-new-color-scheme
```

## Implementation Guidelines

- Ensure that any new rendering logic is implemented in the Metal shader (`Mandelbrot.metal`).
- Performance is critical. Avoid heavy operations in the Swift rendering loop where possible.
- Code should follow standard Swift style guidelines and conventions.

## Pull Request Process

1. Ensure any install or build dependencies are removed before the end of the layer when doing a build.
2. Update the README.md with details of changes to the interface.
3. Once you're ready, open a Pull Request.

## Licensing

By contributing, you agree that your contributions will be licensed under its MIT License.
