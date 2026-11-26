# quant-finance

[![CI](https://github.com/sreea05/quant-finance/actions/workflows/ci.yml/badge.svg)](https://github.com/sreea05/quant-finance/actions/workflows/ci.yml)
[![Wheels](https://github.com/sreea05/quant-finance/actions/workflows/wheels.yml/badge.svg)](https://github.com/sreea05/quant-finance/actions/workflows/wheels.yml)
[![Docs](https://github.com/sreea05/quant-finance/actions/workflows/docs.yml/badge.svg)](https://github.com/sreea05/quant-finance/actions/workflows/docs.yml)

A C++ quantitative finance library (`quant_finance`) exposed to Python via [pybind11](https://github.com/pybind/pybind11), built with [scikit-build-core](https://scikit-build-core.readthedocs.io) as the Python build backend and [vcpkg](https://vcpkg.io) for C++ package management.

## For developers

| Guide | Covers |
|-------|--------|
| [Development guide](docs/developing.md) | Architecture, daily workflow, step-by-step walkthrough of adding a feature (C++ → bindings → Python), testing numerical code, debugging |
| [Infrastructure reference](docs/infrastructure.md) | Every tool and check in the repo: presets, options, dependency pinning, quality gates, CI workflows, editor setup |
| [Maintenance guide](docs/maintenance.md) | Routine upkeep: Dependabot reviews, releases, vcpkg and tool bumps, Python version support, CI troubleshooting |
| [CONTRIBUTING.md](CONTRIBUTING.md) | Conventions, versioning and deprecation policy |

## Table of contents

- [quant-finance](#quant-finance)
  - [For developers](#for-developers)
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
  - [Supported platforms](#supported-platforms)
  - [Using the C++ library](#using-the-c-library)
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
├── docs/
│   ├── developing.md           # Development guide (start here to write code)
│   ├── infrastructure.md       # Tooling reference
│   ├── maintenance.md          # Routine maintenance tasks
│   └── index.html              # Landing page of the published docs site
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
| **graphviz** *(optional)* | Diagrams in C++ API docs | System package manager (`apt install graphviz`, `brew install graphviz`) |
| **Docker** *(optional)* | Building manylinux wheels locally | See [Docker docs](https://docs.docker.com/get-docker/) |

> **Note**: cmake, ninja, pybind11, clang-format and clang-tidy are **not** required system installs — they are installed into `python/.venv/` by `just install`.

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

### Development wheel

[scikit-build-core](https://scikit-build-core.readthedocs.io) invokes CMake on the `cpp/` tree (`cmake.source-dir = "../cpp"`), compiles `_core`, and packages it with the Python sources and type stubs, which are installed through CMake's `python` component.

```bash
just py-build-pkg         # wheel for this machine's Python, into python/dist/
```

### Release wheels

[cibuildwheel](https://cibuildwheel.pypa.io) builds portable wheels (manylinux on Linux) and tests each one against the installed wheel:

```bash
just py-build-wheels                      # all wheels for this platform, into wheelhouse/
just py-build-wheels --only cp313-manylinux_x86_64
```

On Linux this needs Docker; vcpkg is installed inside the build container at the pinned baseline. On macOS and Windows, set `VCPKG_ROOT` first (e.g. `tools/install-vcpkg.sh ~/vcpkg`).

> **Wheels only**: no source distribution (sdist) is published. The C++ sources live outside `python/`, so an sdist built from `python/` would not contain them. Install from a wheel, or build from a git checkout.

## Supported platforms

| Platform | Architectures | Wheels | Tested in CI |
|----------|---------------|--------|--------------|
| Linux (glibc 2.28+, manylinux_2_28) | x86_64, aarch64 | Yes | GCC and Clang, Python 3.12–3.14, sanitizers |
| macOS 11+ | arm64, x86_64 | Yes | Wheel tests |
| Windows | x64 | Yes | Wheel tests |

Python: CPython 3.12, 3.13 and 3.14. C++: a C++20 compiler; CI uses the GCC and Clang of `ubuntu-latest`, GCC 14 in manylinux_2_28, Apple Clang on macOS and MSVC 2022 on Windows. musllinux, 32-bit and PyPy are not supported.

## Using the C++ library

The library can be installed and consumed as a CMake package:

```bash
cd cpp
cmake --preset release && cmake --build --preset release
cmake --install build/release --component dev --prefix /path/to/prefix
```

```cmake
find_package(quant_finance 0 CONFIG REQUIRED)   # needs Eigen3 and spdlog findable too
target_link_libraries(my_app PRIVATE quant_finance::quant_finance)
```

`cpp/test_package/` is a complete example (`just cpp-test-install` builds it against a fresh install).

## CI/CD

All workflows run on pull requests and pushes to `main`. Every action is pinned to a commit SHA, and Dependabot proposes updates after a 14-day cooldown.

- **`ci.yml`**:
  - lint: uv lockfile, clang-format, ruff, mypy, clang-tidy, stub check
  - test: GCC/Clang × Python 3.12–3.14, release tests, 100% coverage, installed CMake package check
  - sanitizers: ASan+UBSan and TSan
- **`wheels.yml`**: builds and tests wheels on Linux (x86_64, aarch64), macOS (arm64, x86_64) and Windows. Pushing a `vX.Y.Z` tag that matches the project version publishes them to PyPI (trusted publishing) and creates a GitHub release.
- **`docs.yml`**: builds the C++ and Python docs (warnings are errors) and deploys them to GitHub Pages from `main`.

vcpkg binary packages and uv downloads are cached between runs. The release process and one-time repository setup are described in [docs/maintenance.md](docs/maintenance.md#cut-a-release).

## Usage

```python
import logging

import numpy as np

import quant_finance
from quant_finance.example import scale_matrix
from quant_finance.logger import Level, Logger

print(quant_finance.__version__)

# C++ log messages go to the standard logging module (logger "quant_finance").
# The C++ level (OFF by default) decides what is emitted at all.
logging.basicConfig(level=logging.INFO)
Logger.get().set_level(Level.INFO)

print(scale_matrix([[1.0, 2.0], [3.0, 4.0]], 2.0))
# [[2. 4.]
#  [6. 8.]]

scale_matrix(np.arange(3.0), 2.0)  # ValueError: mat must be 2-D, ...
```

## Recipe reference

| Recipe | Description |
|--------|-------------|
| `just install` | Install Python venv (uv), C++ packages (vcpkg) and the pre-commit hook |
| `just cpp-build-release` | Build library + bindings, copy extension to python/ (release) |
| `just cpp-build-debug` | Build library + bindings, copy extension to python/ (debug, with coverage) |
| `just cpp-test-release` | Build and run all C++ tests (release) |
| `just cpp-test-debug` | Build and run all C++ tests (debug) |
| `just cpp-test-unit-release` | Run C++ unit tests only (release) |
| `just cpp-test-unit-debug` | Run C++ unit tests only (debug) |
| `just cpp-test-integration-release` | Run C++ integration tests only (release) |
| `just cpp-test-integration-debug` | Run C++ integration tests only (debug) |
| `just cpp-test-coverage` | Run all C++ tests with debug build, produce gcovr report |
| `just cpp-test-asan` | Run C++ tests under AddressSanitizer + UBSan |
| `just cpp-test-tsan` | Run C++ tests under ThreadSanitizer |
| `just cpp-test-install` | Install the C++ package and build `cpp/test_package` against it |
| `just py-test-release` | Build extension and run Python tests (release) |
| `just py-test-debug` | Build extension and run Python tests (debug) |
| `just py-test-unit-release` | Run Python unit tests only (release) |
| `just py-test-unit-debug` | Run Python unit tests only (debug) |
| `just py-test-integration-release` | Run Python integration tests only (release) |
| `just py-test-integration-debug` | Run Python integration tests only (debug) |
| `just py-test-coverage` | Run Python tests with coverage report |
| `just py-build-pkg` | Build a wheel for this machine into `python/dist/` |
| `just py-build-wheels` | Build portable release wheels with cibuildwheel into `wheelhouse/` |
| `just py-stubs` | Regenerate the `_core` type stubs |
| `just py-stubs-check` | Check the committed stubs match the extension |
| `just py-format` | Auto-format Python code and sort imports |
| `just py-format-check` | Check Python formatting and import order |
| `just py-lint-fix` | Auto-fix Python lint issues |
| `just py-lint-check` | Check Python linting |
| `just py-typecheck` | Run mypy strict type checking on Python code |
| `just cpp-format` | Auto-format C++ code |
| `just cpp-format-check` | Check C++ formatting |
| `just cpp-tidy` | Run clang-tidy |
| `just cpp-docs` | Generate C++ API documentation (Doxygen) |
| `just py-docs` | Generate Python API documentation (Sphinx) |
| `just clean` | Remove all build artifacts |

Run `just` with no arguments to list all available recipes.


