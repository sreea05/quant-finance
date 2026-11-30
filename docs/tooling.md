# Tooling

The tooling in this repository: what each tool is for and how to run it.

Every command goes through [just](https://github.com/casey/just). Run `just` to
list them all. Each recipe is defined in the `justfile` at the repository root.

## Tools

| Tool | What it does here | Configured in |
|------|-------------------|---------------|
| **CMake** + Ninja | Builds the C++ library, tests and Python extension | `cpp/CMakeLists.txt`, `cpp/CMakePresets.json` |
| **vcpkg** | Downloads and builds the C++ libraries (Eigen, spdlog, gtest) | `cpp/vcpkg.json` |
| **uv** | Creates `python/.venv` with Python and every dev tool | `python/pyproject.toml`, `python/uv.lock` |
| **pybind11** | Turns the C++ library into the Python module `quant_finance._core` | `cpp/bindings/` |
| **scikit-build-core** | Builds the Python wheel by running CMake | `python/pyproject.toml` |
| **Google Test**, **pytest** | C++ and Python tests | `cpp/lib/tests/`, `python/tests/` |
| **gcovr**, **pytest-cov** | Test coverage (100% required) | `justfile`, `cpp/gcovr/gcovr.cfg` |
| **clang-format**, **ruff** | Formatting (C++, Python) | `cpp/.clang-format`, `python/ruff.toml` |
| **clang-tidy**, **ruff**, **mypy** | Static analysis (C++, Python lint, Python types) | `cpp/.clang-tidy`, `python/ruff.toml`, `python/mypy.ini` |
| **Sanitizers** (ASan, UBSan, TSan) | Find memory errors, undefined behaviour and data races in C++ | `cpp/CMakePresets.json` |
| **pybind11-stubgen** | Generates Python type hints (`.pyi`) for the C++ module | `justfile` |
| **Doxygen**, **Sphinx** | API documentation (C++, Python) | `cpp/docs/Doxyfile`, `python/docs/` |
| **pre-commit** | Checks formatting and lint on every `git commit` | `.pre-commit-config.yaml` |
| **cibuildwheel** | Builds portable Linux wheels (manylinux) | `python/pyproject.toml` |
| **GitHub Actions** | CI, wheel tests, docs site | `.github/workflows/` |
| **Dependabot** | Opens weekly PRs to update Actions and Python packages | `.github/dependabot.yml` |

## Checks

Every check below should pass before merging. CI runs all of them, and
pre-commit runs the ✓ ones on each commit.

| Check | Command | pre-commit |
|-------|---------|:----------:|
| C++ formatting | `just cpp-format-check` (fix: `just cpp-format`) | ✓ |
| Python formatting | `just py-format-check` (fix: `just py-format`) | ✓ |
| Python lint | `just py-lint-check` (fix: `just py-lint-fix`) | ✓ |
| Python types | `just py-typecheck` | |
| C++ static analysis | `just cpp-tidy` | |
| Type stubs up to date | `just py-stubs-check` (fix: `just py-stubs`) | |
| C++ tests | `just cpp-test-release` | |
| Python tests | `just py-test-release` | |
| C++ coverage 100% | `just cpp-test-coverage` | |
| Python coverage 100% | `just py-test-coverage` | |
| Sanitizers | `just cpp-test-asan`, `just cpp-test-tsan` | |
| C++ package installs and links | `just cpp-test-install` | |
| Docs build without warnings | `just cpp-docs`, `just py-docs` | |

Compiler warnings are also errors in every `just` build and in `ci.yml`. Wheel
builds (`just py-build-pkg`, `just py-build-wheels`, `wheels.yml`) keep them as
warnings, so a newer compiler cannot break a package build.

## CI

| Workflow | Runs | Does |
|----------|------|------|
| `ci.yml` | Every PR and push to `main` | Formatting, lint, types, clang-tidy and stubs once; tests and the package check with GCC and Clang on Python 3.12, 3.13 and 3.14; coverage once (GCC, Python 3.13); both sanitizers |
| `wheels.yml` | Every PR and push to `main` | Builds manylinux wheels (x86_64, aarch64) and runs the Python tests against each one |
| `docs.yml` | Every PR and push to `main` | Builds the C++ and Python docs (warnings fail the build). On `main`, also publishes them to GitHub Pages. |

## Build configurations

C++ builds use CMake presets. Each writes to `cpp/build/<preset>/`.

| Preset | Used for |
|--------|----------|
| `release` | Normal development and tests |
| `debug` | Debugging and coverage |
| `asan` / `tsan` | Sanitizer runs (C++ only, no Python module) |

## Packaging

Packages can be built locally for testing. Nothing is published to PyPI or any
other repository.

| Package | Command | Output |
|---------|---------|--------|
| C++ (headers, static library, CMake config) | `just cpp-build-pkg` | `cpp/dist/` |
| Python wheel for this machine | `just py-build-pkg` | `python/dist/` |
| Portable Python wheels (manylinux etc.) | `just py-build-wheels` (on Linux, needs Docker) | `wheelhouse/` |

`just cpp-test-install` checks that the C++ package works, by building
`cpp/test_package/` against it.

## Editor (VS Code)

Open the repository folder and install the recommended extensions. Then:

- **C++ tests** appear in the Testing panel and can be debugged with one click.
- **C++ called from Python:** use the **Attach to pybind11 extension** launch
  configuration to debug it.
- **Formatting** happens on save.
