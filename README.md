# quant-finance

[![CI](https://github.com/sreea05/quant-finance/actions/workflows/ci.yml/badge.svg)](https://github.com/sreea05/quant-finance/actions/workflows/ci.yml)
[![Wheels](https://github.com/sreea05/quant-finance/actions/workflows/wheels.yml/badge.svg)](https://github.com/sreea05/quant-finance/actions/workflows/wheels.yml)
[![Docs](https://github.com/sreea05/quant-finance/actions/workflows/docs.yml/badge.svg)](https://github.com/sreea05/quant-finance/actions/workflows/docs.yml)

A quantitative finance library written in C++ and usable from Python.

- **C++ library** (`cpp/lib`): all the logic.
- **Python package** (`quant_finance`): the same functions, exposed through
  [pybind11](https://github.com/pybind/pybind11).

## Getting started

This project supports **Linux only** (x86_64 and aarch64), for both development
and use.

Install these yourself:

- a C++20 compiler (GCC or Clang)
- git, curl, zip, unzip and tar (needed by vcpkg)
- [uv](https://docs.astral.sh/uv/)
- [just](https://github.com/casey/just#installation)

Only for some commands:

- Doxygen and Graphviz, for `just cpp-docs`
- Docker, for `just py-build-wheels`
- gdb, for debugging C++ (see [docs/vscode.md](docs/vscode.md))

Everything else (CMake, Ninja, clang-format, pytest, …) is installed for you
into `python/.venv`.

```bash
# 1. Install vcpkg at the version this repository pins (any directory works)
tools/install-vcpkg.sh ~/vcpkg
export VCPKG_ROOT=~/vcpkg          # add this to your shell profile

# 2. Install dependencies, build and test
just install
just cpp-test-release
just py-test-release
```

Run `just` on its own to list every available command.

## Usage

Python. Build a wheel, then install it into any environment that uses the same
Python version as `python/.venv`:

```bash
just py-build-pkg
pip install python/dist/quant_finance-*.whl
```

```python
from quant_finance.example import scale_matrix

scale_matrix([[1.0, 2.0], [3.0, 4.0]], 2.0)   # array([[2., 4.], [6., 8.]])
```

C++. Build the package with `just cpp-build-pkg`, then add both `cpp/dist` and
`cpp/vcpkg_installed/<triplet>` (for Eigen and spdlog) to `CMAKE_PREFIX_PATH`:

```cmake
find_package(quant_finance CONFIG REQUIRED)
target_link_libraries(my_app PRIVATE quant_finance::quant_finance)
```

Tested on CPython 3.12–3.14. Packages are not published; build them locally
(see [packaging](docs/tooling.md#packaging)).

## Documentation

| I want to… | Read |
|------------|------|
| Write code in this repository | [docs/developing.md](docs/developing.md) |
| Set up VS Code (tests, debugging) | [docs/vscode.md](docs/vscode.md) |
| Document my code (C++ and Python) | [docs/writing-docs.md](docs/writing-docs.md) |
| Understand the tooling (build, checks, CI) | [docs/tooling.md](docs/tooling.md) |
| Keep the repository healthy (updates, versions) | [docs/maintenance.md](docs/maintenance.md) |
| Know the conventions and versioning rules | [CONTRIBUTING.md](CONTRIBUTING.md) |
| See what changed | [CHANGELOG.md](CHANGELOG.md) |
| Report a security issue | [SECURITY.md](SECURITY.md) |

## License

[MIT](LICENSE)
