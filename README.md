# quant-finance

[![CI](https://github.com/sreea05/quant-finance/actions/workflows/ci.yml/badge.svg)](https://github.com/sreea05/quant-finance/actions/workflows/ci.yml)
[![Wheels](https://github.com/sreea05/quant-finance/actions/workflows/wheels.yml/badge.svg)](https://github.com/sreea05/quant-finance/actions/workflows/wheels.yml)
[![Docs](https://github.com/sreea05/quant-finance/actions/workflows/docs.yml/badge.svg)](https://github.com/sreea05/quant-finance/actions/workflows/docs.yml)

A quantitative finance library written in C++ and usable from Python.

- **C++ library** (`cpp/lib`): all the logic.
- **Python package** (`quant_finance`): the same functions, exposed through
  [pybind11](https://github.com/pybind/pybind11).

```python
import numpy as np
from quant_finance.example import scale_matrix

scale_matrix(np.array([[1.0, 2.0], [3.0, 4.0]]), 2.0)   # array([[2., 4.], [6., 8.]])
```

## Getting started

This project supports **Linux only** (x86_64 and aarch64).

Install these yourself:

- a C++20 compiler (GCC or Clang)
- git, curl, zip, unzip and tar (needed by vcpkg)
- [uv](https://docs.astral.sh/uv/)
- [just](https://github.com/casey/just#installation)
- Doxygen and Graphviz (`sudo apt install doxygen graphviz` on Debian/Ubuntu)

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

# 3. Try it
cd python && PYTHONPATH=src uv run python
```

Using VS Code? Continue with [docs/vscode.md](docs/vscode.md#setup).

## Documentation

**New here? Read these in order:**

1. [docs/architecture.md](docs/architecture.md): how the code fits together.
2. [docs/adding-a-feature.md](docs/adding-a-feature.md): a walkthrough, from
   the C++ function to the pull request.
3. [CONTRIBUTING.md](CONTRIBUTING.md): the rules every change follows, and how
   it gets merged.

**Look up when you need them:**

| I want to… | Read |
|------------|------|
| Find a command, or see what CI checks | [docs/tooling.md](docs/tooling.md) |
| Fix something that failed | [docs/troubleshooting.md](docs/troubleshooting.md) |
| Use VS Code: build, test, debug | [docs/vscode.md](docs/vscode.md) |
| Write doc comments (C++ and Python) | [docs/writing-docs.md](docs/writing-docs.md) |
| Build the packages and use them from another project | [docs/packages.md](docs/packages.md) |
| See what changed | [CHANGELOG.md](CHANGELOG.md) |
| Report a security issue | [SECURITY.md](SECURITY.md) |
| Maintain the repository (maintainers) | [docs/maintenance.md](docs/maintenance.md) |

## License

[MIT](LICENSE)
