# Infrastructure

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
| **cibuildwheel** | Builds release wheels for Linux, macOS and Windows | `python/pyproject.toml` |
| **GitHub Actions** | CI, wheels, releases, docs publishing | `.github/workflows/` |
| **Dependabot** | Opens weekly PRs to update Actions and Python packages | `.github/dependabot.yml` |

## Checks

Every check below must pass before merging. CI runs all of them, and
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

Compiler warnings are also errors in every local and CI build.

## CI

| Workflow | Runs | Does |
|----------|------|------|
| `ci.yml` | Every PR and push to `main` | All the checks above, with GCC and Clang, on Python 3.12, 3.13 and 3.14 |
| `wheels.yml` | Every PR and push; tags `v*` | Builds and tests wheels on Linux, macOS and Windows. On a tag, also publishes to PyPI and creates a GitHub release. |
| `docs.yml` | Every PR and push to `main` | Builds the docs. On `main`, also publishes them to GitHub Pages. |

## Build configurations

C++ builds use CMake presets. Each writes to `cpp/build/<preset>/`.

| Preset | Used for |
|--------|----------|
| `release` | Normal development and tests |
| `debug` | Debugging and coverage |
| `asan` / `tsan` | Sanitizer runs (C++ only, no Python module) |

## Packaging

| Output | Command | Notes |
|--------|---------|-------|
| Development build | `just cpp-build-release` | Copies the compiled module into `python/src/quant_finance/` so tests use it |
| Wheel for this machine | `just py-build-pkg` | Writes to `python/dist/` |
| Release wheels | `just py-build-wheels` | Writes to `wheelhouse/`. On Linux, needs Docker. |
| C++ package | `cmake --install cpp/build/release --component dev --prefix <dir>` | Lets other CMake projects use `find_package(quant_finance)`. See `cpp/test_package/`. |

No source distribution (sdist) is published, only wheels.

## Editor (VS Code)

Open the repository folder and install the recommended extensions. Then:

- **C++ tests** appear in the Testing panel and can be debugged with one click.
- **C++ called from Python:** use the **Attach to pybind11 extension** launch
  configuration to debug it.
- **Formatting** happens on save.
