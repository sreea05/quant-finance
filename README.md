# quant-finance

[![CI](https://github.com/sreea05/quant-finance/actions/workflows/ci.yml/badge.svg)](https://github.com/sreea05/quant-finance/actions/workflows/ci.yml)

A C++ quantitative finance library (`quant_finance`) exposed to Python via [pybind11](https://github.com/pybind/pybind11), built with [scikit-build-core](https://scikit-build-core.readthedocs.io) as the Python build backend and [vcpkg](https://vcpkg.io) for C++ package management.

## Table of contents

- [quant-finance](#quant-finance)
  - [Table of contents](#table-of-contents)
  - [Project structure](#project-structure)
  - [Prerequisites](#prerequisites)
  - [Quick start](#quick-start)
  - [Building](#building)
  - [Running tests](#running-tests)
    - [C++ tests (Google Test)](#c-tests-google-test)
    - [Sanitizers](#sanitizers)
    - [Python tests (pytest)](#python-tests-pytest)
  - [Test coverage](#test-coverage)
    - [C++ coverage (gcovr)](#c-coverage-gcovr)
    - [Python coverage (pytest-cov)](#python-coverage-pytest-cov)
  - [Lint and format](#lint-and-format)
    - [Python (ruff)](#python-ruff)
    - [C++ (clang-format, clang-tidy, compiler warnings)](#c-clang-format-clang-tidy-compiler-warnings)
    - [Type checking (mypy)](#type-checking-mypy)
    - [Type stubs](#type-stubs)
    - [Pre-commit hook](#pre-commit-hook)
  - [Documentation](#documentation)
    - [C++ API docs (Doxygen)](#c-api-docs-doxygen)
    - [Python API docs (Sphinx)](#python-api-docs-sphinx)
  - [Building the Python package](#building-the-python-package)
  - [CI/CD](#cicd)
  - [Usage](#usage)
  - [Recipe reference](#recipe-reference)

## Project structure

```
quant-finance/
├── justfile                    # Task runner — `just <recipe>` for all commands
├── README.md, CHANGELOG.md, CONTRIBUTING.md, SECURITY.md
├── .pre-commit-config.yaml     # Git hooks (format + lint), installed by `just install`
├── .github/
│   ├── actions/setup/          # Shared CI setup: uv, just, vcpkg (pinned + cached)
│   ├── workflows/
│   │   ├── ci.yml              # Lint, test matrix, sanitizers
│   │   ├── wheels.yml          # Wheels for all platforms; PyPI release on tags
│   │   └── docs.yml            # Docs build; GitHub Pages deployment
│   └── dependabot.yml
├── docs/index.html             # Landing page of the published docs site
├── tools/
│   └── install-vcpkg.sh        # Install vcpkg at the pinned baseline
│
├── cpp/                        # Standalone C++ project
│   ├── CMakeLists.txt          # Root — version, options, vcpkg toolchain, subdirectories
│   ├── CMakePresets.json       # Presets: release, debug (coverage), asan, tsan
│   ├── vcpkg.json              # C++ dependencies (pinned baseline): eigen3, spdlog (+ gtest via "tests" feature)
│   ├── .clang-format, .clang-tidy
│   ├── cmake/
│   │   ├── CompilerWarnings.cmake        # qf_warnings target
│   │   └── quant_financeConfig.cmake.in  # Installed CMake package config
│   ├── docs/
│   │   ├── Doxyfile            # Doxygen configuration for C++ API docs
│   │   └── WRITING_DOCS.md     # How to write Doxygen comments
│   ├── gcovr/
│   │   ├── gcovr.cfg           # Coverage exclusions
│   │   └── templates/          # Custom gcovr HTML templates (decision coverage)
│   ├── gdb/
│   │   └── eigen_printers.py   # gdb pretty printers for Eigen types
│   ├── lib/
│   │   ├── CMakeLists.txt      # quant_finance static library + install rules
│   │   ├── inc/quant_finance/
│   │   │   ├── example.hpp     # qf::example::scale_matrix
│   │   │   ├── groups.hpp      # Doxygen group definitions
│   │   │   ├── logger.hpp      # qf::logger (spdlog-backed singleton)
│   │   │   ├── math/types.hpp  # qf::math vector/matrix aliases
│   │   │   └── version.hpp.in  # Generated qf::version
│   │   ├── src/
│   │   │   ├── example.cpp
│   │   │   └── logger.cpp
│   │   └── tests/              # Google Test, run through CTest
│   │       ├── unit/           # test_example.cpp, test_logger.cpp, test_version.cpp
│   │       └── integration/    # test_example.cpp
│   ├── bindings/
│   │   ├── CMakeLists.txt      # _core pybind11 module + wheel install rules
│   │   ├── main.cpp            # PYBIND11_MODULE entry point
│   │   ├── inc/                # One header per bound submodule
│   │   └── src/                # root.cpp, example.cpp, logger.cpp
│   └── test_package/           # Downstream project used to test the installed package
│
└── python/                     # Python package (uv src layout)
    ├── pyproject.toml          # scikit-build-core backend, dev tools, cibuildwheel config
    ├── ruff.toml               # Ruff linter / formatter configuration
    ├── mypy.ini                # Mypy strict type-checking configuration
    ├── docs/                   # Sphinx documentation source (Python API)
    ├── src/
    │   └── quant_finance/
    │       ├── __init__.py     # Public API: __version__, example, logger
    │       ├── example.py      # Wrapper around _core.example
    │       ├── logger.py       # Wrapper around _core.logger; logging bridge
    │       ├── py.typed
    │       └── _core/*.pyi     # Generated type stubs for the extension
    └── tests/
        ├── conftest.py         # Fixtures (logger reset)
        ├── unit/
        └── integration/
```

## Prerequisites

| Tool | Purpose | Install |
|------|---------|---------|
| **GCC / Clang** (C++20) | Compile C++ | System package manager |
| **uv** | Python + dev tooling | `curl -LsSf https://astral.sh/uv/install.sh \| sh` |
| **vcpkg** | C++ package manager | See [vcpkg Getting Started](https://vcpkg.io/en/getting-started) |
| **just** | Task runner | `cargo install just` or see [just docs](https://github.com/casey/just#installation) |
| **doxygen** *(optional)* | C++ API docs | System package manager (`apt install doxygen`, `brew install doxygen`) |

> **Note**: cmake, ninja, and pybind11 are **not** required system installs — they are installed into `python/.venv/` by `just install`.

## Quick start

```bash
git clone https://github.com/sreea05/quant-finance
cd quant-finance
```

> **Tip**: Set `VCPKG_ROOT` in your shell profile before running `just install`:
> `export VCPKG_ROOT=/path/to/vcpkg`

Install all dependencies, then build and test:

```bash
just install              # Python venv + C++ vcpkg packages
just cpp-build-release    # compile library + bindings, copy extension to python/
just cpp-test-release     # run C++ unit and integration tests
just py-test-release      # run Python tests (imports the C++ extension)
```

After `just cpp-build-release`, the compiled extension is copied into `python/src/quant_finance/`. pytest, mypy and Sphinx already look in `src/`; for an ad-hoc interpreter, set `PYTHONPATH`:

```bash
cd python && PYTHONPATH=src uv run python -c "import quant_finance.example"
```

> **Note**: The project itself is deliberately not installed into `python/.venv` (`[tool.uv] package = false`). An editable install would compile a separate `_core` at `uv sync` time and shadow the freshly built one in `src/`.

## Building

A single build command compiles the C++ `quant_finance` static library **and** the `_core` pybind11 extension module. The extension is automatically copied into `python/src/quant_finance/` after build.

```bash
just cpp-build-release    # or just cpp-build-debug
```

**What happens**: CMake builds two targets from the `cpp/` tree:

1. `quant_finance` — static library (`cpp/lib/`)
2. `_core` — pybind11 extension module (`cpp/bindings/`), linked against `quant_finance`

A custom `copy_core_binding` target copies the compiled `_core*.so` into `python/src/quant_finance/` on every build, so Python can import it directly during development.

## Running tests

### C++ tests (Google Test)

Tests are registered with CTest (labels `unit` and `integration`) and write JUnit reports to `cpp/build/<preset>/test-results/`.

```bash
just cpp-test-release     # or just cpp-test-debug
just cpp-test-unit-release       # unit tests only
just cpp-test-integration-release # integration tests only
just cpp-test-install     # install the library and build cpp/test_package against it
```

### Sanitizers

```bash
just cpp-test-asan        # AddressSanitizer + UndefinedBehaviorSanitizer
just cpp-test-tsan        # ThreadSanitizer
```

These build the C++ library and tests only (no Python bindings) with the `asan` / `tsan` presets.

### Python tests (pytest)

```bash
just py-test-release      # or just py-test-debug
just py-test-unit-release          # unit tests only
just py-test-integration-release   # integration tests only
```

The `py-test-*` recipes depend on `cpp-build-*`, so the C++ extension is always built (and copied) before running tests.

## Test coverage

### C++ coverage (gcovr)

```bash
just cpp-test-coverage
```

Builds with `--coverage` flags (debug CMake preset includes gcov instrumentation), clears stale coverage data, runs all C++ tests, then produces an HTML report at `cpp/coverage/html/index.html` and a terminal summary. Fails if line, branch, or decision coverage is below 100%.

### Python coverage (pytest-cov)

```bash
just py-test-coverage
```

Runs pytest with branch coverage on the `quant_finance` package. HTML report is written to `python/coverage/html/`. Fails if line or branch coverage is below 100%.

## Lint and format

### Python (ruff)

```bash
just py-format           # auto-format and sort imports
just py-format-check     # check formatting and import order (CI)
just py-lint-fix         # auto-fix lint issues
just py-lint-check       # check lint (CI)
```

### C++ (clang-format, clang-tidy, compiler warnings)

```bash
just cpp-format          # auto-format
just cpp-format-check    # check formatting (CI)
just cpp-tidy            # clang-tidy, findings are errors (CI)
```

Strict warnings (`-Wall -Wextra -Wpedantic -Wconversion -Wshadow ...`, `/W4` on MSVC) apply to all first-party targets. The CMake presets turn them into errors (`QF_WARNINGS_AS_ERRORS=ON`); wheel builds do not, so a newer compiler cannot break installation.

### Type checking (mypy)

```bash
just py-typecheck        # strict type-checking on src/ and tests/
```

Mypy is configured in `python/mypy.ini` with `strict = True`, including the C++ boundary: the `quant_finance._core` extension has generated type stubs in `python/src/quant_finance/_core/`.

### Type stubs

```bash
just py-stubs            # regenerate stubs after changing the bindings
just py-stubs-check      # fail if committed stubs differ from the extension (CI)
```

### Pre-commit hook

`just install` installs a [pre-commit](https://pre-commit.com/) hook (`.pre-commit-config.yaml`) that runs `cpp-format-check`, `py-format-check` and `py-lint-check` when matching files are committed. Run it manually with:

```bash
uv run --project python pre-commit run --all-files
```

## Documentation

### C++ API docs (Doxygen)

C++ headers use Doxygen-style `/** @brief ... */` comments (see `cpp/docs/WRITING_DOCS.md`). [Doxygen](https://www.doxygen.nl/) renders them directly to HTML. Graphs require [Graphviz](https://graphviz.org/) (`dot`):

```bash
just cpp-docs
```

Output is written to `cpp/docs/build/` (git-ignored). Open `cpp/docs/build/index.html` to browse.

### Python API docs (Sphinx)

Python documentation is generated with [Sphinx](https://www.sphinx-doc.org/) using autodoc, Napoleon (Google-style docstrings), and `sphinx-autodoc-typehints`. Source files live in `python/docs/`.

```bash
just py-docs
```

Output is written to `python/docs/build/` (git-ignored). Open `python/docs/build/index.html` to browse.

## Building the Python package

To produce a distributable `.whl` file, the package is built via [scikit-build-core](https://scikit-build-core.readthedocs.io). scikit-build-core invokes CMake internally, pointing at the `cpp/` source tree (configured in `pyproject.toml` via `cmake.source-dir = "../cpp"`), compiles the `_core` extension, and packages everything into a wheel.

```bash
just py-build-pkg
```

The resulting wheel is written to `python/dist/` and can be installed anywhere with `pip install python/dist/quant_finance-*.whl`.

> **Note**: The `--wheel` flag (used internally by `py-build-pkg`) is required because the C++ source tree lives outside `python/` (at `../cpp`). Building a wheel directly from the source tree works because the relative path resolves correctly, whereas an sdist-based build would fail since the sdist doesn't include the `cpp/` directory.

> **Build caching**: `pyproject.toml` sets `build-dir = "build/release"`, so scikit-build-core reuses a persistent build directory. The first `py-build-pkg` runs a full CMake build; subsequent runs are incremental and only recompile changed sources.

## CI/CD

A GitHub Actions workflow (`.github/workflows/ci.yml`) runs on every push to `main` and on pull requests. The pipeline:

1. Installs all dependencies (uv, just, vcpkg)
2. Checks C++ formatting (clang-format)
3. Checks Python formatting and import order (ruff)
4. Checks Python linting (ruff)
5. Runs Python type checking (mypy)
6. Builds the C++ library and bindings (debug + release)
7. Runs C++ tests (release build)
8. Runs C++ tests with coverage (debug build, enforces 100%)
9. Runs Python tests with coverage (enforces 100%)

## Usage

```python
import numpy as np

from quant_finance.example import scale_matrix
from quant_finance.logger import Level, Logger

# Enable C++ library logging (off by default)
Logger.get().set_level(Level.INFO)

mat = np.array([[1.0, 2.0], [3.0, 4.0]], order="F")
print(scale_matrix(mat, 2.0))
# [[2. 4.]
#  [6. 8.]]
```

## Recipe reference

| Recipe | Description |
|--------|-------------|
| `just install` | Install Python venv (uv) and C++ packages (vcpkg) |
| `just cpp-build-release` | Build library + bindings, copy extension to python/ (release) |
| `just cpp-build-debug` | Build library + bindings, copy extension to python/ (debug, with coverage) |
| `just cpp-test-release` | Build and run all C++ tests (release) |
| `just cpp-test-debug` | Build and run all C++ tests (debug) |
| `just cpp-test-unit-release` | Run C++ unit tests only (release) |
| `just cpp-test-unit-debug` | Run C++ unit tests only (debug) |
| `just cpp-test-integration-release` | Run C++ integration tests only (release) |
| `just cpp-test-integration-debug` | Run C++ integration tests only (debug) |
| `just cpp-test-coverage` | Run all C++ tests with debug build, produce gcovr report |
| `just py-test-release` | Build extension and run Python tests (release) |
| `just py-test-debug` | Build extension and run Python tests (debug) |
| `just py-test-unit-release` | Run Python unit tests only (release) |
| `just py-test-unit-debug` | Run Python unit tests only (debug) |
| `just py-test-integration-release` | Run Python integration tests only (release) |
| `just py-test-integration-debug` | Run Python integration tests only (debug) |
| `just py-test-coverage` | Run Python tests with coverage report |
| `just py-build-pkg` | Build a distributable Python wheel (`.whl`) into `python/dist/` |
| `just py-format` | Auto-format Python code and sort imports |
| `just py-format-check` | Check Python formatting and import order |
| `just py-lint-fix` | Auto-fix Python lint issues |
| `just py-lint-check` | Check Python linting |
| `just py-typecheck` | Run mypy strict type checking on Python code |
| `just cpp-format` | Auto-format C++ code |
| `just cpp-format-check` | Check C++ formatting |
| `just cpp-docs` | Generate C++ API documentation (Doxygen) |
| `just py-docs` | Generate Python API documentation (Sphinx) |
| `just clean` | Remove all build artifacts |

Run `just` with no arguments to list all available recipes.


