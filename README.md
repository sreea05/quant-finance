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
- Doxygen and Graphviz (`sudo apt install doxygen graphviz` on Debian/Ubuntu),
  for the C++ docs build in `just check`

Only for some commands:

- Docker, for `just py-build-wheels`
- gdb, for debugging C++ (see [docs/vscode.md](docs/vscode.md))

Everything else (CMake, Ninja, clang-format, pytest, …) is installed for you
into `python/.venv`.

```bash
git clone https://github.com/sreea05/quant-finance.git
cd quant-finance

# 1. Install vcpkg at the version this repository pins (any directory works)
tools/install-vcpkg.sh ~/vcpkg
export VCPKG_ROOT=~/vcpkg          # also add this line to ~/.profile

# 2. Install dependencies, build and test
just install
just cpp-test-release
just py-test-release
```

Run `just` on its own to list every available command.

### New here? Read these next, in order

1. [docs/developing.md](docs/developing.md): how the repository is laid out
   and how to add a feature.
2. [CONTRIBUTING.md](CONTRIBUTING.md): the rules every change follows, and how
   to open a pull request.
3. [docs/tooling.md](docs/tooling.md): what each tool does, and what to do when
   something fails.
4. [docs/vscode.md](docs/vscode.md), if you use VS Code.

The [Documentation](#documentation) table below is for looking things up later.

## Usage

Packages are not published; build them locally (see
[packaging](docs/tooling.md#packaging)).

Python (CPython 3.12–3.14). Build a wheel, then install it into any environment
that uses the same Python version as `python/.venv`:

```bash
just py-build-pkg
pip install python/dist/quant_finance-*.whl
```

```python
import numpy as np
from quant_finance.example import scale_matrix

scale_matrix(np.array([[1.0, 2.0], [3.0, 4.0]]), 2.0)   # array([[2., 4.], [6., 8.]])
```

Matrices pass between Python and C++ without being copied, so functions take
C-contiguous `float64` numpy arrays (numpy's default) and reject anything else.

C++. Build the package with `just cpp-build-pkg`, then add both `cpp/dist` and
`cpp/vcpkg_installed/<triplet>` (for Eigen and spdlog) to `CMAKE_PREFIX_PATH`:

```cmake
find_package(quant_finance CONFIG REQUIRED)
target_link_libraries(my_app PRIVATE quant_finance::quant_finance)
```

## Documentation

| I want to… | Read |
|------------|------|
| Write code in this repository | [docs/developing.md](docs/developing.md) |
| Know the rules a change must follow, and open a pull request | [CONTRIBUTING.md](CONTRIBUTING.md) |
| Document my code (C++ and Python) | [docs/writing-docs.md](docs/writing-docs.md) |
| Set up VS Code (tests, debugging) | [docs/vscode.md](docs/vscode.md) |
| Understand the tooling (build, checks, CI) | [docs/tooling.md](docs/tooling.md) |
| See what changed | [CHANGELOG.md](CHANGELOG.md) |
| Report a security issue | [SECURITY.md](SECURITY.md) |
| Maintain the repository: updates, releases, GitHub settings (maintainers) | [docs/maintenance.md](docs/maintenance.md) |

## License

[MIT](LICENSE)
